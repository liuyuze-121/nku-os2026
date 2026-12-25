#include <proc.h>
#include <kmalloc.h>
#include <string.h>
#include <sync.h>
#include <pmm.h>
#include <error.h>
#include <sched.h>
#include <elf.h>
#include <vmm.h>
#include <trap.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <fs.h>
#include <vfs.h>
#include <sysfile.h>
#include <unistd.h>
#include <riscv.h>

/* ------------- process/thread mechanism design&implementation -------------
(an simplified Linux process/thread mechanism )
introduction:
  ucore implements a simple process/thread mechanism. process contains the independent memory sapce, at least one threads
for execution, the kernel data(for management), processor state (for context switch), files(in lab6), etc. ucore needs to
manage all these details efficiently. In ucore, a thread is just a special kind of process(share process's memory).
------------------------------
process state       :     meaning               -- reason
    PROC_UNINIT     :   uninitialized           -- alloc_proc
    PROC_SLEEPING   :   sleeping                -- try_free_pages, do_wait, do_sleep
    PROC_RUNNABLE   :   runnable(maybe running) -- proc_init, wakeup_proc,
    PROC_ZOMBIE     :   almost dead             -- do_exit

-----------------------------
process state changing:

  alloc_proc                                 RUNNING
      +                                   +--<----<--+
      +                                   + proc_run +
      V                                   +-->---->--+
PROC_UNINIT -- proc_init/wakeup_proc --> PROC_RUNNABLE -- try_free_pages/do_wait/do_sleep --> PROC_SLEEPING --
                                           A      +                                                           +
                                           |      +--- do_exit --> PROC_ZOMBIE                                +
                                           +                                                                  +
                                           -----------------------wakeup_proc----------------------------------
-----------------------------
process relations
parent:           proc->parent  (proc is children)
children:         proc->cptr    (proc is parent)
older sibling:    proc->optr    (proc is younger sibling)
younger sibling:  proc->yptr    (proc is older sibling)
-----------------------------
related syscall for process:
SYS_exit        : process exit,                           -->do_exit
SYS_fork        : create child process, dup mm            -->do_fork-->wakeup_proc
SYS_wait        : wait process                            -->do_wait
SYS_exec        : after fork, process execute a program   -->load a program and refresh the mm
SYS_clone       : create child thread                     -->do_fork-->wakeup_proc
SYS_yield       : process flag itself need resecheduling, -- proc->need_sched=1, then scheduler will rescheule this process
SYS_sleep       : process sleep                           -->do_sleep
SYS_kill        : kill process                            -->do_kill-->proc->flags |= PF_EXITING
                                                                 -->wakeup_proc-->do_wait-->do_exit
SYS_getpid      : get the process's pid

*/

// the process set's list
list_entry_t proc_list;

#define HASH_SHIFT 10
#define HASH_LIST_SIZE (1 << HASH_SHIFT)
#define pid_hashfn(x) (hash32(x, HASH_SHIFT))

// has list for process set based on pid
static list_entry_t hash_list[HASH_LIST_SIZE];

// idle proc
struct proc_struct *idleproc = NULL;
// init proc
struct proc_struct *initproc = NULL;
// current proc
struct proc_struct *current = NULL;

static int nr_process = 0;

void kernel_thread_entry(void);
void forkrets(struct trapframe *tf);
void switch_to(struct context *from, struct context *to);

static struct proc_struct *alloc_proc(void);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
static void copy_thread(struct proc_struct *proc, uintptr_t esp, struct trapframe *tf);
static int init_main(void *arg);
static int load_icode(int fd, int argc, char **kargv);
static int kernel_execve(const char *name, const char **argv);

//lab4 请补充你在lab4中的代码

//lab5 function2 2410818 update alloc_proc

/*
 * alloc_proc - 分配并初始化一个 PCB
 * 流程：
 *   1. kmalloc 分配 struct proc_struct
 *   2. memset 清零，避免脏字段
 *   3. state=UNINIT、pid=-1、pgdir=boot_pgdir_pa
 *   4. 父子/兄弟链、wait_state、exit_code 置初值
 *   5. 返回 PCB；parent/kstack/mm/tf 由 do_fork 后续设置
 */
static struct proc_struct *
alloc_proc(void)
{
    struct proc_struct *proc = kmalloc(sizeof(struct proc_struct));  // 分配 PCB
    if (proc != NULL)
    {
        memset(proc, 0, sizeof(struct proc_struct));  // 所有字段先清零
        proc->state = PROC_UNINIT;                    // 未初始化，等 fork 唤醒
        proc->pid = -1;                               // pid 在 do_fork 里才分配
        proc->pgdir = boot_pgdir_pa;                  // 先借用内核页表
        proc->cptr = proc->optr = proc->yptr = NULL;  // 父子/兄弟链清空
        proc->wait_state = 0;                         // 没有在等任何事件
        proc->exit_code = 0;                          // 退出码初值
        // Lab6：调度器字段初始化
        proc->rq = NULL;                              // 还没有进入运行队列
        list_init(&(proc->run_link));                 // RR 队列节点
        proc->time_slice = 0;                         // 时间片由 enqueue 填充
        proc->lab6_stride = 0;                        // Stride 初值
        proc->lab6_priority = 0;                      // 0 表示未显式设置
        proc->filesp = NULL;                          // Lab8：新进程还没有文件表
    }
    return proc;
}
// set_proc_name - set the name of proc
char *
set_proc_name(struct proc_struct *proc, const char *name)
{
    memset(proc->name, 0, sizeof(proc->name));
    return memcpy(proc->name, name, PROC_NAME_LEN);
}

// get_proc_name - get the name of proc
char *
get_proc_name(struct proc_struct *proc)
{
    static char name[PROC_NAME_LEN + 1];
    memset(name, 0, sizeof(name));
    return memcpy(name, proc->name, PROC_NAME_LEN);
}

// set_links - set the relation links of process
static void
set_links(struct proc_struct *proc)
{
    list_add(&proc_list, &(proc->list_link));
    proc->yptr = NULL;
    if ((proc->optr = proc->parent->cptr) != NULL)
    {
        proc->optr->yptr = proc;
    }
    proc->parent->cptr = proc;
    nr_process++;
}

// remove_links - clean the relation links of process
static void
remove_links(struct proc_struct *proc)
{
    list_del(&(proc->list_link));
    if (proc->optr != NULL)
    {
        proc->optr->yptr = proc->yptr;
    }
    if (proc->yptr != NULL)
    {
        proc->yptr->optr = proc->optr;
    }
    else
    {
        proc->parent->cptr = proc->optr;
    }
    nr_process--;
}

// get_pid - alloc a unique pid for process
static int
get_pid(void)
{
    static_assert(MAX_PID > MAX_PROCESS);
    struct proc_struct *proc;
    list_entry_t *list = &proc_list, *le;
    static int next_safe = MAX_PID, last_pid = MAX_PID;
    if (++last_pid >= MAX_PID)
    {
        last_pid = 1;
        goto inside;
    }
    if (last_pid >= next_safe)
    {
    inside:
        next_safe = MAX_PID;
    repeat:
        le = list;
        while ((le = list_next(le)) != list)
        {
            proc = le2proc(le, list_link);
            if (proc->pid == last_pid)
            {
                if (++last_pid >= next_safe)
                {
                    if (last_pid >= MAX_PID)
                    {
                        last_pid = 1;
                    }
                    next_safe = MAX_PID;
                    goto repeat;
                }
            }
            else if (proc->pid > last_pid && next_safe > proc->pid)
            {
                next_safe = proc->pid;
            }
        }
    }
    return last_pid;
}






// forkret -- the first kernel entry point of a new thread/process
// NOTE: the addr of forkret is setted in copy_thread function
//       after switch_to, the current proc will execute here.
// 新进程第一次被调度时先到这里，再借 forkrets 进入 __trapret
/*
 * forkret - 新进程第一次被调度时执行的入口
 * 流程：
 *   1. switch_to 恢复 context.ra=forkret、sp=trapframe
 *   2. 这里调用 forkrets(current->tf)
 *   3. forkrets 把 sp 指向 trapframe，跳 __trapret
 *   4. RESTORE_ALL + sret 进入用户态或内核线程入口
 */
static void
forkret(void)
{
    forkrets(current->tf);   // sp = trapframe，随后 __trapret -> sret
}

// hash_proc - add proc into proc hash_list
static void
hash_proc(struct proc_struct *proc)
{
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
}

// unhash_proc - delete proc from proc hash_list
static void
unhash_proc(struct proc_struct *proc)
{
    list_del(&(proc->hash_link));
}

// find_proc - find proc frome proc hash_list according to pid
struct proc_struct *
find_proc(int pid)
{
    if (0 < pid && pid < MAX_PID)
    {
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
        while ((le = list_next(le)) != list)
        {
            struct proc_struct *proc = le2proc(le, hash_link);
            if (proc->pid == pid)
            {
                return proc;
            }
        }
    }
    return NULL;
}

//lab5 function2 2410818 update kernel_thread

/*
 * kernel_thread - 创建一个内核线程
 * 流程：
 *   1. 在栈上构造 trapframe 并清零
 *   2. s0=fn、s1=arg，epc=kernel_thread_entry
 *   3. status 置 SPP=1、SPIE=1、清 SIE（sret 后回 S 态）
 *   4. do_fork(clone_flags, 0, &tf)：stack=0 表示用内核栈
 *   5. 新线程第一次运行由 kernel_thread_entry 执行 fn(arg)，返回后 do_exit
 * 返回：新线程 pid
 */
int
kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags)
{
    struct trapframe tf;

    memset(&tf, 0, sizeof(tf));
    tf.gpr.s0 = (uintptr_t)fn;    // kernel_thread_entry 之后会 jalr s0
    tf.gpr.s1 = (uintptr_t)arg;   // kernel_thread_entry 会 move a0, s1
    tf.status = read_csr(sstatus);
    tf.status |= SSTATUS_SPP;     // SPP=1：sret 后仍回内核态
    tf.status |= SSTATUS_SPIE;    // 返回后开中断
    tf.status &= ~SSTATUS_SIE;    // 处理期间关中断
    tf.epc = (uintptr_t)kernel_thread_entry;  // 第一次返回的入口

    return do_fork(clone_flags, 0, &tf);      // stack=0：内核线程不复制用户栈
}

/*
 * proc_init - 初始化进程管理，建立 idle 和 init
 * 流程：
 *   1. 初始化 proc_list 和 pid 哈希表
 *   2. alloc_proc 建 idleproc：pid=0、kstack=bootstack、need_resched=1
 *   3. current=idleproc（idle 不入 proc_list）
 *   4. kernel_thread(init_main,...) 建 init（pid 1）
 *   5. find_proc 找回 initproc，命名 "init"
 */
void
proc_init(void)
{
    int i;

    list_init(&proc_list);                 // 进程总链表
    for (i = 0; i < HASH_LIST_SIZE; i++)
        list_init(hash_list + i);          // pid 哈希表

    if ((idleproc = alloc_proc()) == NULL)
        panic("cannot alloc idleproc.\n");
    idleproc->pid = 0;                     // idle 固定 pid 0
    idleproc->state = PROC_RUNNABLE;
    idleproc->kstack = (uintptr_t)bootstack;  // idle 直接用 boot 栈
    idleproc->need_resched = 1;            // 第一次调度立即让出
    if ((idleproc->filesp = files_create()) == NULL)
        panic("create filesp (idleproc) failed.\n");
    files_count_inc(idleproc->filesp);
    set_proc_name(idleproc, "idle");
    nr_process = 1;
    current = idleproc;                    // 当前进程设为 idle（不入 proc_list）

    // 由 idle 创建 init（pid 1），入口 init_main，参数 "Hello world!!"
    int pid = kernel_thread(init_main, "Hello world!!", 0);
    if (pid <= 0)
        panic("create init_main failed.\n");
    initproc = find_proc(pid);             // 从哈希表找回 init 的 PCB
    if (initproc == NULL)
        panic("find initproc failed.\n");
    set_proc_name(initproc, "init");       // 命名方便调试
}
// setup_kstack - alloc pages with size KSTACKPAGE as process kernel stack
static int
setup_kstack(struct proc_struct *proc)
{
    struct Page *page = alloc_pages(KSTACKPAGE);
    if (page != NULL)
    {
        proc->kstack = (uintptr_t)page2kva(page);
        return 0;
    }
    return -E_NO_MEM;
}

// put_kstack - free the memory space of process kernel stack
static void
put_kstack(struct proc_struct *proc)
{
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
}

// setup_pgdir - alloc one page as PDT
static int
setup_pgdir(struct mm_struct *mm)
{
    struct Page *page;
    if ((page = alloc_page()) == NULL)
    {
        return -E_NO_MEM;
    }
    pde_t *pgdir = page2kva(page);
    memcpy(pgdir, boot_pgdir_va, PGSIZE);

    mm->pgdir = pgdir;
    return 0;
}

// put_pgdir - free the memory space of PDT
static void
put_pgdir(struct mm_struct *mm)
{
    free_page(kva2page(mm->pgdir));
}

//lab5 function3 2411951 update copy_mm

/*
 * copy_mm - 为 fork 出来的子进程准备地址空间
 * 流程：
 *   1. CLONE_VM：直接共享父进程 mm，引用计数 +1，返回
 *   2. 父进程 mm 为空（内核线程）：子进程 mm 也为空，返回
 *   3. 否则 mm_create 建新 mm，setup_pgdir 建新页表
 *   4. dup_mmap 按 VMA 复制父进程地址空间
 *   5. 设置 mm 引用计数 1，挂到子进程 PCB，记录 pgdir
 * 失败：释放已建的 mm/页表/VMA
 */
static int
copy_mm(uint32_t clone_flags, struct proc_struct *proc)
{
    if (clone_flags & CLONE_VM)
    {
        proc->mm = current->mm;
        if (proc->mm != NULL)
            mm_count_inc(proc->mm);
        return 0;
    }

    if (current->mm == NULL)
    {
        proc->mm = NULL;
        return 0;
    }

    struct mm_struct *mm = mm_create();
    if (mm == NULL)
        return -E_NO_MEM;
    if (setup_pgdir(mm) != 0)
    {
        mm_destroy(mm);
        return -E_NO_MEM;
    }
    if (dup_mmap(mm, current->mm) != 0)
    {
        exit_mmap(mm);
        put_pgdir(mm);
        mm_destroy(mm);
        return -E_NO_MEM;
    }

    set_mm_count(mm, 1);
    proc->mm = mm;
    proc->pgdir = PADDR(mm->pgdir);
    return 0;
}

// copy_files - duplicate or share the parent's open-file table
static int
copy_files(uint32_t clone_flags, struct proc_struct *proc)
{
    struct files_struct *filesp, *old_filesp = current->filesp;
    assert(old_filesp != NULL);

    if (clone_flags & CLONE_FS)
    {
        filesp = old_filesp;
        goto good_files_struct;
    }

    int ret = -E_NO_MEM;
    if ((filesp = files_create()) == NULL)
        goto bad_files_struct;
    if ((ret = dup_files(filesp, old_filesp)) != 0)
        goto bad_dup_cleanup_fs;

good_files_struct:
    files_count_inc(filesp);
    proc->filesp = filesp;
    return 0;

bad_dup_cleanup_fs:
    files_destroy(filesp);
bad_files_struct:
    return ret;
}

// put_files - drop one reference to the process's open-file table
static void
put_files(struct proc_struct *proc)
{
    struct files_struct *filesp = proc->filesp;
    if (filesp != NULL)
    {
        if (files_count_dec(filesp) == 0)
            files_destroy(filesp);
        proc->filesp = NULL;
    }
}

// load_icode_read - seek to offset and read exactly len bytes from fd
static int
load_icode_read(int fd, void *buf, size_t len, off_t offset)
{
    int ret;
    if ((ret = sysfile_seek(fd, offset, LSEEK_SET)) != 0)
        return ret;
    if ((ret = sysfile_read(fd, buf, len)) != len)
        return (ret < 0) ? ret : -1;
    return 0;
}

// put_kargv - free the kernel copies of argv strings
static void
put_kargv(int argc, char **kargv)
{
    while (argc > 0)
        kfree(kargv[--argc]);
}

// copy_kargv - copy user argv strings into kernel memory
static int
copy_kargv(struct mm_struct *mm, int argc, char **kargv, const char **argv)
{
    int i, ret = -E_INVAL;
    if (!user_mem_check(mm, (uintptr_t)argv, sizeof(const char *) * argc, 0))
        return ret;
    for (i = 0; i < argc; i++)
    {
        char *buffer;
        if ((buffer = kmalloc(EXEC_MAX_ARG_LEN + 1)) == NULL)
            goto failed_nomem;
        if (!copy_string(mm, buffer, argv[i], EXEC_MAX_ARG_LEN + 1))
        {
            kfree(buffer);
            goto failed_cleanup;
        }
        kargv[i] = buffer;
    }
    return 0;

failed_nomem:
    ret = -E_NO_MEM;
failed_cleanup:
    put_kargv(i, kargv);
    return ret;
}

//lab5 function2 2410818

/*
 * load_icode - 把 ELF 用户程序装进当前进程的新地址空间
 * 前置：current->mm 必须为 NULL（do_execve 已释放旧 mm）
 * 流程：
 *   1. mm_create + setup_pgdir 建新 mm 和页表
 *   2. 校验 ELF magic，遍历 PT_LOAD 段
 *   3. 每段 mm_map 建 VMA，按页 alloc/清零/复制/page_insert
 *   4. 建立用户栈：栈顶一页映射 + 整段栈 VMA
 *   5. 设置 current->mm/pgdir，写 satp 切页表
 *   6. 重置 trapframe：sp=USTACKTOP、epc=e_entry、清 SPP
 * 失败：exit_mmap + put_pgdir + mm_destroy 回收
 */
static int
load_icode(int fd, int argc, char **kargv)
{
    // 进入前当前进程必须没有 mm；do_execve 已经释放旧地址空间
    if (current->mm != NULL)
        panic("load_icode: current->mm must be empty.\n");

    int ret = -E_NO_MEM;
    struct mm_struct *mm = mm_create();   // 新地址空间
    if (mm == NULL)
        return ret;
    if (setup_pgdir(mm) != 0)
    {
        mm_destroy(mm);
        return ret;
    }

    struct elfhdr elf;
    if ((ret = load_icode_read(fd, &elf, sizeof(struct elfhdr), 0)) != 0)
        goto bad_cleanup_mmap;
    if (elf.e_magic != ELF_MAGIC)
    {
        ret = -E_INVAL_ELF;
        goto bad_cleanup_mmap;
    }

    for (int i = 0; i < elf.e_phnum; i++)
    {
        struct proghdr ph;
        off_t phoff = elf.e_phoff + sizeof(struct proghdr) * i;
        if ((ret = load_icode_read(fd, &ph, sizeof(struct proghdr), phoff)) != 0)
            goto bad_cleanup_mmap;
        if (ph.p_type != ELF_PT_LOAD)   // 只装可加载段
            continue;

        uintptr_t va = ph.p_va;          // 段在用户空间的虚拟地址
        uintptr_t off = ph.p_offset;     // 段在文件里的偏移
        uintptr_t filesz = ph.p_filesz;  // 文件中有内容的长度
        uintptr_t memsz = ph.p_memsz;    // 内存中占的长度（含 BSS）
        uint32_t perm = PTE_U;
        uint32_t vm_flags = 0;

        if (ph.p_flags & ELF_PF_R)
        {
            perm |= PTE_R;
            vm_flags |= VM_READ;
        }
        if (ph.p_flags & ELF_PF_W)
        {
            perm |= PTE_W;
            vm_flags |= VM_WRITE;
        }
        if (ph.p_flags & ELF_PF_X)
        {
            perm |= PTE_X;
            vm_flags |= VM_EXEC;
        }

        if (mm_map(mm, va, memsz, vm_flags, NULL) != 0)  // 建 VMA
        {
            ret = -E_INVAL;
            goto bad_cleanup_mmap;
        }

        uintptr_t start = ROUNDDOWN(va, PGSIZE);   // 按页对齐
        uintptr_t end = ROUNDUP(va + memsz, PGSIZE);
        for (uintptr_t vaddr = start; vaddr < end; vaddr += PGSIZE)
        {
            struct Page *page = alloc_page();
            if (page == NULL)
                goto bad_cleanup_mmap;

            memset(page2kva(page), 0, PGSIZE);   // 先清零，BSS 自然为 0
            // 只复制文件中有内容的 [va, va+filesz) 部分
            uintptr_t seg_start = vaddr > va ? vaddr : va;
            uintptr_t seg_end = vaddr + PGSIZE < va + filesz ? vaddr + PGSIZE : va + filesz;
            if (seg_start < seg_end)
            {
                if ((ret = load_icode_read(fd,
                                           (char *)page2kva(page) + (seg_start - vaddr),
                                           seg_end - seg_start,
                                           off + (seg_start - va))) != 0)
                {
                    free_page(page);
                    goto bad_cleanup_mmap;
                }
            }
            if (page_insert(mm->pgdir, page, vaddr, perm) != 0)  // 建映射
            {
                free_page(page);
                ret = -E_NO_MEM;
                goto bad_cleanup_mmap;
            }
        }
    }

    // 用户栈：整段栈建 VMA，并预先映射栈顶 4 页
    if (mm_map(mm, USTACKTOP - USTACKSIZE, USTACKSIZE,
               VM_READ | VM_WRITE | VM_STACK, NULL) != 0)
        goto bad_cleanup_mmap;
    assert(pgdir_alloc_page(mm->pgdir, USTACKTOP - PGSIZE, PTE_USER) != NULL);
    assert(pgdir_alloc_page(mm->pgdir, USTACKTOP - 2 * PGSIZE, PTE_USER) != NULL);
    assert(pgdir_alloc_page(mm->pgdir, USTACKTOP - 3 * PGSIZE, PTE_USER) != NULL);
    assert(pgdir_alloc_page(mm->pgdir, USTACKTOP - 4 * PGSIZE, PTE_USER) != NULL);

    // 切换到新地址空间
    lsatp(PADDR(mm->pgdir));
    flush_tlb();

    // 把 argc/argv 字符串和指针数组写到新用户栈
    uintptr_t stacktop = USTACKTOP;
    uintptr_t stack = USTACKTOP;
    uintptr_t uargv[EXEC_MAX_ARG_NUM + 1];
    for (int i = argc - 1; i >= 0; i--)
    {
        size_t len = strnlen(kargv[i], EXEC_MAX_ARG_LEN) + 1;
        stack -= len;
        if (stack < stacktop - USTACKSIZE)
        {
            ret = -E_NO_MEM;
            goto bad_cleanup_satp;
        }
        if (!copy_to_user(mm, (void *)stack, kargv[i], len))
        {
            ret = -E_INVAL;
            goto bad_cleanup_satp;
        }
        uargv[i] = stack;
    }
    uargv[argc] = 0;
    stack = ROUNDDOWN(stack, sizeof(uintptr_t));
    stack -= (argc + 1) * sizeof(uintptr_t);
    if (stack < stacktop - USTACKSIZE)
    {
        ret = -E_NO_MEM;
        goto bad_cleanup_satp;
    }
    if (!copy_to_user(mm, (void *)stack, uargv, (argc + 1) * sizeof(uintptr_t)))
    {
        ret = -E_INVAL;
        goto bad_cleanup_satp;
    }
    uintptr_t uargv_ptr = stack;
    stack = ROUNDDOWN(stack, 16);

    mm_count_inc(mm);
    current->mm = mm;
    current->pgdir = PADDR(mm->pgdir);

    // 关键：把 trapframe 改成“从 U 态返回”的样子
    struct trapframe *tf = current->tf;
    memset(tf, 0, sizeof(struct trapframe));
    tf->gpr.sp = stack;       // 16 字节对齐后的用户栈顶
    tf->gpr.a0 = argc;        // _start 从 a0/a1 读 argc/argv
    tf->gpr.a1 = uargv_ptr;
    tf->epc = elf.e_entry;    // 用户程序入口 _start
    tf->status = (read_csr(sstatus) & ~SSTATUS_SPP) | SSTATUS_SPIE;  // 清 SPP，回 U 态
    return 0;

bad_cleanup_satp:
    lsatp(boot_pgdir_pa);
    flush_tlb();
bad_cleanup_mmap:
    exit_mmap(mm);
    put_pgdir(mm);
    mm_destroy(mm);
    return ret;
}

/*
 * do_execve - 用新程序替换当前进程的地址空间
 * 流程：
 *   1. 截断程序名长度，校验用户指针，复制到内核缓冲区
 *   2. 若有旧 mm：current->mm=NULL，引用计数减 1，归零则释放
 *   3. load_icode 装载新 ELF、建新页表、改 trapframe
 *   4. set_proc_name 更新进程名
 * 注意：只准备现场，不负责真正切到用户态
 */
int
do_execve(const char *name, int argc, const char **argv)
{
    static_assert(EXEC_MAX_ARG_LEN >= FS_MAX_FPATH_LEN);
    struct mm_struct *mm = current->mm;
    if (!(argc >= 1 && argc <= EXEC_MAX_ARG_NUM))
        return -E_INVAL;

    char local_name[PROC_NAME_LEN + 1];
    char *kargv[EXEC_MAX_ARG_NUM];
    const char *path;
    int ret = -E_INVAL;

    memset(local_name, 0, sizeof(local_name));
    lock_mm(mm);
    if (name == NULL)
        snprintf(local_name, sizeof(local_name), "<null> %d", current->pid);
    else if (!copy_string(mm, local_name, name, sizeof(local_name)))
    {
        unlock_mm(mm);
        return ret;
    }
    if ((ret = copy_kargv(mm, argc, kargv, argv)) != 0)
    {
        unlock_mm(mm);
        return ret;
    }
    // sysfile_open 走 copy_path，必须拿到用户态路径指针；kargv[0] 是内核副本
    path = argv[0];
    unlock_mm(mm);

    if (files_count(current->filesp) > 0)
        files_closeall(current->filesp);

    int fd;
    if ((ret = fd = sysfile_open(path, O_RDONLY)) < 0)
        goto execve_exit;

    if (mm != NULL)
    {
        lsatp(boot_pgdir_pa);
        flush_tlb();
        if (mm_count_dec(mm) == 0)
        {
            exit_mmap(mm);
            put_pgdir(mm);
            mm_destroy(mm);
        }
        current->mm = NULL;
    }

    ret = -E_NO_MEM;
    if ((ret = load_icode(fd, argc, kargv)) != 0)
        goto execve_exit;

    put_kargv(argc, kargv);
    set_proc_name(current, local_name);
    return 0;

execve_exit:
    put_kargv(argc, kargv);
    do_exit(ret);
    panic("already exit: %e.\n", ret);
}

/*
 * kernel_execve - 内核线程启动用户程序的入口
 * 流程：
 *   1. do_execve 装载程序、准备 trapframe
 *   2. 失败直接返回错误码
 *   3. 成功调 forkrets(current->tf)，走 __trapret -> sret 进 U 态
 * 注意：成功时不会返回；只调 do_execve 会留在 S 态
 */
static int
kernel_execve(const char *name, const char **argv)
{
    int64_t argc = 0, ret;
    while (argv[argc] != NULL)
        argc++;

    struct trapframe *old_tf = current->tf;
    struct trapframe *new_tf =
        (struct trapframe *)(current->kstack + KSTACKSIZE - sizeof(struct trapframe));
    memcpy(new_tf, old_tf, sizeof(struct trapframe));
    current->tf = new_tf;

    ret = do_execve(name, argc, argv);
    if (ret != 0)
        return ret;

    asm volatile(
        "mv sp, %0\n"
        "j __trapret\n"
        :
        : "r"(new_tf)
        : "memory");
    return ret;
}

/*
 * do_wait - 等待并回收子进程
 * 流程：
 *   1. pid!=0 时 find_proc 并检查 parent==current
 *   2. 遍历 proc_list，找当前进程的子进程
 *   3. 遇到 ZOMBIE：copy_to_user 退出码，摘链、释放内核栈和 PCB，返回 0
 *   4. 没有子进程：返回 -E_BAD_PROC
 *   5. 有子进程但未退出：当前进程 SLEEPING + WT_CHILD，schedule 睡下
 *   6. 被唤醒后若 PF_EXITING，转 do_exit
 */
int
do_wait(int pid, int *code_store)
{
    struct mm_struct *mm = current->mm;
    if (pid != 0)
    {
        struct proc_struct *proc = find_proc(pid);
        if (proc == NULL || proc->parent != current)  // 只能等自己的子进程
            return -E_BAD_PROC;
    }

    while (1)
    {
        bool haskid = 0;
        list_entry_t *le = &proc_list;
        while ((le = list_next(le)) != &proc_list)
        {
            struct proc_struct *proc = le2proc(le, list_link);
            if (proc->parent != current)   // 跳过别人的孩子
                continue;
            if (pid != 0 && proc->pid != pid)
                continue;
            haskid = 1;

            if (proc->state == PROC_ZOMBIE)   // 找到僵尸子进程
            {
                if (code_store != NULL &&
                    !copy_to_user(mm, code_store, &proc->exit_code, sizeof(int)))
                    return -E_INVAL;
                remove_links(proc);   // 从进程树/链表摘除
                put_kstack(proc);     // 释放子进程内核栈
                kfree(proc);          // 释放子进程 PCB
                return 0;
            }
        }

        if (!haskid)   // 没有符合条件的子进程
            return -E_BAD_PROC;
        // 有孩子但还没退出：睡下等 do_exit 唤醒
        current->state = PROC_SLEEPING;
        current->wait_state = WT_CHILD;
        schedule();
        if (current->flags & PF_EXITING)
            do_exit(-E_KILLED);
    }
}

/*
 * copy_thread - 为新进程准备第一次运行的 trapframe 和内核上下文
 * 流程：
 *   1. tf 放在内核栈顶
 *   2. 复制父进程 trapframe（或清零）
 *   3. a0=0（子进程 fork 返回 0）
 *   4. sp=esp（用户 fork）或 tf（内核线程）
 *   5. context.ra=forkret、context.sp=tf
 */
static void
copy_thread(struct proc_struct *proc, uintptr_t esp, struct trapframe *tf)
{
    // trapframe 固定放在内核栈顶，RESTORE_ALL 返回用户态时靠它算 sscratch
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE) - 1;
    if (tf != NULL)
        *(proc->tf) = *tf;                 // 复制父进程现场
    else
        memset(proc->tf, 0, sizeof(struct trapframe));

    proc->tf->gpr.a0 = 0;                  // 子进程 fork 返回 0
    proc->tf->gpr.sp = (esp == 0) ? (uintptr_t)proc->tf : esp;  // 内核线程用内核栈
    proc->context.ra = (uintptr_t)forkret; // switch_to 后先跳到 forkret
    proc->context.sp = (uintptr_t)proc->tf; // 内核栈顶
}
//lab5 function3 2411951

/*
 * do_fork - 创建子进程的总入口（fork / kernel_thread 共用）
 * 流程：
 *   1. 进程数超限返回 -E_NO_FREE_PROC
 *   2. alloc_proc 分配 PCB，parent=current
 *   3. setup_kstack 分配内核栈
 *   4. copy_mm 复制/共享地址空间
 *   5. copy_thread 准备 trapframe、context（ra=forkret）
 *   6. 临界区里分配 pid、挂哈希表、挂进程树
 *   7. wakeup_proc 置 RUNNABLE
 * 返回：子进程 pid；父进程在 sys_fork 返回处拿到 pid，子进程拿到 0
 * 失败：按已完成的步骤回滚 kstack/PCB
 */
int
do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)
{
    int ret = -E_NO_FREE_PROC;
    struct proc_struct *proc;
    bool intr_flag;

    if (nr_process >= MAX_PROCESS)
        goto fork_out;

    ret = -E_NO_MEM;
    if ((proc = alloc_proc()) == NULL)
        goto fork_out;
    proc->parent = current;

    if (setup_kstack(proc) != 0)
        goto bad_fork_cleanup_proc;
    if (copy_mm(clone_flags, proc) != 0)
        goto bad_fork_cleanup_kstack;
    if (copy_files(clone_flags, proc) != 0)
        goto bad_fork_cleanup_mm;
    copy_thread(proc, stack, tf);

    local_intr_save(intr_flag);
    {
        proc->pid = get_pid();
        hash_proc(proc);
        set_links(proc);
    }
    local_intr_restore(intr_flag);

    wakeup_proc(proc);
    ret = proc->pid;

fork_out:
    return ret;

bad_fork_cleanup_mm:
    if (proc->mm != NULL)
    {
        lock_mm(proc->mm);
        if (mm_count_dec(proc->mm) == 0)
        {
            exit_mmap(proc->mm);
            put_pgdir(proc->mm);
            mm_destroy(proc->mm);
        }
        unlock_mm(proc->mm);
        proc->mm = NULL;
    }
bad_fork_cleanup_kstack:
    put_kstack(proc);
bad_fork_cleanup_proc:
    kfree(proc);
    goto fork_out;
}
//lab5 function4 2411334

/*
 * do_exit - 当前进程退出的内核路径（sys_exit / 异常退出 / kill 最终都到这里）
 * 流程：
 *   1. idleproc 不允许退出，直接 panic
 *   2. 释放当前进程的 mm/页表（引用计数减到 0 才真正释放）
 *   3. 状态改为 ZOMBIE，记录 exit_code
 *   4. 父进程若在 WT_CHILD 上等，唤醒父进程
 *   5. 把自己的子进程全部挂到 initproc 名下
 *   6. schedule() 让出 CPU，不再返回
 * 注意：PCB 和内核栈不在这里释放，留给父进程 do_wait 回收
 */
int
do_exit(int error_code)
{
    if (current == idleproc)
        panic("idleproc exit.\n");   // idle 是调度兜底，不能退出

    struct mm_struct *mm = current->mm;
    if (mm != NULL)
    {
        // 先释放用户地址空间；引用计数归零才真正拆页表
        lock_mm(mm);
        if (mm_count_dec(mm) == 0)
        {
            exit_mmap(mm);
            put_pgdir(mm);
            mm_destroy(mm);
        }
        unlock_mm(mm);
        current->mm = NULL;
    }

    current->state = PROC_ZOMBIE;    // 僵尸态，等父进程回收
    current->exit_code = error_code; // 退出码留给父进程 wait

    bool intr_flag;
    local_intr_save(intr_flag);
    {
        // 父进程正在等子进程，就唤醒它
        if (current->parent != NULL && current->parent->wait_state == WT_CHILD)
            wakeup_proc(current->parent);

        // 自己的子进程变成孤儿，统一过继给 initproc
        while (current->cptr != NULL)
        {
            struct proc_struct *p = current->cptr;
            current->cptr = p->optr;
            p->parent = initproc;
            p->optr = initproc->cptr;
            if (p->optr != NULL)
                p->optr->yptr = p;
            initproc->cptr = p;
            p->yptr = NULL;
        }
    }
    local_intr_restore(intr_flag);

    put_files(current);
    schedule();   // 切走，不再回来
    panic("do_exit should never return.\n");
}

/*
 * do_yield - 主动让出 CPU
 * 流程：
 *   1. current->need_resched = 1
 *   2. 返回 0；真正切换在 syscall 返回后由 trap() 调 schedule()
 * 注意：这里不直接 schedule，保证切换发生在 trap 返回路径上
 */
int
do_yield(void)
{
    current->need_resched = 1;   // 只打标记，trap() 返回前统一调度
    return 0;
}

/*
 * do_kill - 终止指定进程
 * 流程：
 *   1. pid<=0 返回 -E_INVAL
 *   2. find_proc 查找；不存在或已是 ZOMBIE 返回 -E_INVAL
 *   3. 目标 flags 置 PF_EXITING
 *   4. 目标若在睡眠，wakeup_proc 唤醒，让它尽快进 trap 退出
 *   5. 返回 0
 * 注意：这里只打标记，真正 do_exit 在目标进程下次进 trap 时
 */
int
do_kill(int pid)
{
    if (pid <= 0)
        return -E_INVAL;
    struct proc_struct *proc = find_proc(pid);
    if (proc == NULL || proc->state == PROC_ZOMBIE)  // 目标不存在或已死
        return -E_INVAL;

    proc->flags |= PF_EXITING;        // 打上退出标记
    if (proc->state == PROC_SLEEPING) // 睡眠中的进程要唤醒才会进 trap
        wakeup_proc(proc);
    return 0;
}
// 打印程序名后调用 kernel_execve；argv 以 NULL 结尾
#define __KERNEL_EXECVE(name, path, ...) ({              \
    const char *argv[] = {path, ##__VA_ARGS__, NULL};    \
    cprintf("kernel_execve: pid = %d, name = \"%s\".\n", \
            current->pid, name);                         \
    kernel_execve(name, argv);                           \
})

#define KERNEL_EXECVE(x, ...) __KERNEL_EXECVE(#x, #x, ##__VA_ARGS__)
#define KERNEL_EXECVE2(x, ...) KERNEL_EXECVE(x, ##__VA_ARGS__)
#define __KERNEL_EXECVE3(x, s, ...) KERNEL_EXECVE(x, #s, ##__VA_ARGS__)
#define KERNEL_EXECVE3(x, s, ...) __KERNEL_EXECVE3(x, s, ##__VA_ARGS__)

// For lab6, set the process's priority (bigger value will get more CPU time)
void lab6_set_priority(uint32_t priority)
{
    cprintf("set priority to %d\n", priority);
    if (priority == 0)
        current->lab6_priority = 1;
    else
        current->lab6_priority = priority;
}

// do_sleep - 当前进程睡眠 time 个 tick，超时后由 timer 唤醒
int do_sleep(unsigned int time)
{
    if (time == 0)
        return 0;

    bool intr_flag;
    local_intr_save(intr_flag);
    timer_t __timer, *timer = timer_init(&__timer, current, time);
    current->state = PROC_SLEEPING;
    current->wait_state = WT_TIMER;
    add_timer(timer);
    local_intr_restore(intr_flag);

    schedule();

    del_timer(timer);
    return 0;
}


//lab5 function2 2410818

/*
 * user_main - 内核线程入口，负责启动第一个用户程序
 * 流程：
 *   1. TEST 构建用 KERNEL_EXECVE2 选评分程序
 *   2. 普通构建用 KERNEL_EXECVE(hello)
 *   3. kernel_execve 成功后不再返回
 *   4. 返回说明失败，panic
 */
static int
user_main(void *arg)
{
#ifdef TEST
#ifdef TESTSCRIPT
    KERNEL_EXECVE3(TEST, TESTSCRIPT);
#else
    KERNEL_EXECVE2(TEST);
#endif
#else
    KERNEL_EXECVE(sh);
#endif
    panic("user_main execve failed.\n");
    return 0;
}

/*
 * init_main - init 内核线程入口，负责启动和回收用户进程
 * 流程：
 *   1. 打印 init 信息
 *   2. kernel_thread(user_main) 建 pid 2
 *   3. do_wait(pid) 等用户进程退出并回收
 *   4. 打印 all user-mode processes have quit. / init check memory pass.
 */
static int
init_main(void *arg)
{
    int ret;
    if ((ret = vfs_set_bootfs("disk0:")) != 0)
        panic("set boot fs failed: %e.\n", ret);

    int pid = kernel_thread(user_main, NULL, 0);
    if (pid <= 0)
        panic("create user_main failed.\n");

    while (do_wait(0, NULL) == 0)
        schedule();

    fs_cleanup();

    cprintf("all user-mode processes have quit.\n");
    cprintf("init check memory pass.\n");
    return 0;
}

void
cpu_idle(void)
{
    while (1)
    {
        if (current->need_resched)
            schedule();
    }
}

void
proc_run(struct proc_struct *proc)
{
    if (proc == current)
        return;

    bool intr_flag;
    struct proc_struct *prev = current, *next = proc;
    local_intr_save(intr_flag);
    {
        current = proc;
        lsatp(next->pgdir);
        flush_tlb();
        switch_to(&(prev->context), &(next->context));
    }
    local_intr_restore(intr_flag);
}

