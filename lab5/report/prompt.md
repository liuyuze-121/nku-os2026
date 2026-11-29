## 功能模块一：用户态系统调用功能

[PROMPT]
**任务**：修改 `kern/trap/trap.c` 和 `kern/syscall/syscall.c`，补全 `//lab5 function1 YOUR CODE`，实现用户态 `ecall` 的异常入口、系统调用分发和 `sys_*` 内核语义。完成后用户程序能通过 `ecall/sret` 获得内核服务，`test_lab5_syscall()` 通过。

**操作要求**：只修改标记区域，可增加本模块 `static` 辅助函数；不改用户库、头文件、trapframe 布局和已有公开接口。非法系统调用号必须统一返回错误，不能越界访问 `syscalls[]`。

**输出要求**：直接修改真实文件；实现后 `make grade` 的 Syscall 检查通过。

[RELY]
```c
struct trapframe {
    struct pushregs gpr; // gpr.a0 保存系统调用号，gpr.a1~a5 保存参数
    uintptr_t status, epc, tval, cause;
};

#define SYS_exit 1
#define SYS_fork 2
#define SYS_wait 3
#define SYS_exec 4
#define SYS_yield 10
#define SYS_kill 12
#define SYS_getpid 18
#define SYS_putc 30
#define SYS_pgdir 31

#define CAUSE_USER_ECALL 0x8
#define CAUSE_ILLEGAL_INSTRUCTION 0x2
#define CAUSE_BREAKPOINT 0x3
#define CAUSE_LOAD_PAGE_FAULT 0xd
#define CAUSE_STORE_PAGE_FAULT 0xf

static int (*syscalls[])(uint64_t arg[]);
extern struct proc_struct *current;
```

- `current->tf` 指向当前进程的 trapframe；`epc` 是触发异常的指令地址，`a0` 是系统调用返回值。
- 可用 `do_exit`、`do_fork`、`do_wait`、`do_execve`、`do_yield`、`do_kill`、`user_mem_check`、`cputchar`、`print_pgdir`。
- `user_mem_check(mm, addr, len, write)` 返回 0 表示用户指针不合法；用户态指针不能直接信任。

[GUARANTEE]
```c
void exception_handler(struct trapframe *tf);
void syscall(void);
static int sys_exit(uint64_t arg[]);
static int sys_fork(uint64_t arg[]);
static int sys_wait(uint64_t arg[]);
static int sys_exec(uint64_t arg[]);
static int sys_yield(uint64_t arg[]);
static int sys_kill(uint64_t arg[]);
static int sys_getpid(uint64_t arg[]);
static int sys_putc(uint64_t arg[]);
static int sys_pgdir(uint64_t arg[]);
```

允许本文件内的 `static` 辅助函数；不改变公开接口。

[SPECIFICATION]
## exception_handler

**Post-Condition**：`CAUSE_USER_ECALL` 时先把 `tf->epc` 前移 4 字节，再调用 `syscall()`；非法指令和断点异常按指令长度前移；用户态缺页设置 `current->flags |= PF_EXITING`，由 trap 返回路径结束进程；内核态缺页应打印并 panic。

## syscall

**Post-Condition**：从 `current->tf` 读取 `gpr.a0` 作为编号，`gpr.a1~a5` 作为参数。编号合法且表项非空时调用对应 `sys_*`，把返回值写回 `gpr.a0`；编号越界或表项为空时写回 `-E_INVAL`。

## sys_*

**Post-Condition**：`sys_exit` 调用 `do_exit`；`sys_fork` 以当前用户栈指针和 trapframe 调用 `do_fork(0, current->tf->gpr.sp, current->tf)`；`sys_wait` 检查 `code_store` 后调用 `do_wait`；`sys_exec` 检查名称和二进制指针后调用 `do_execve`；`sys_yield`、`sys_kill`、`sys_getpid`、`sys_putc`、`sys_pgdir` 分别落到对应内核接口。

**Requirements**：系统调用返回前必须更新 trapframe 的 `a0`；用户指针非法时返回 `-E_INVAL`，不能产生内核缺页。

---

## 功能模块二：创建加载第一个用户进程功能

[PROMPT]
**任务**：修改 `kern/process/proc.c` 中 `//lab5 function2 YOUR CODE` 区域，实现 `alloc_proc`、`proc_init`、`kernel_thread`、`copy_thread`、`load_icode`、`do_execve`、`kernel_execve`、`user_main`、`init_main` 和 `do_wait`。完成后内核能从 `initproc` 创建 `user_main`，装载 ELF 并第一次通过 `sret` 进入用户态。

**操作要求**：只改标记区域，可增加本文件 `static` 辅助函数；不改 `do_exit`、用户程序和已有辅助函数。保留 `proc.h` 公开接口。

**输出要求**：直接修改真实文件；`test_lab5_process_create()` 通过，普通 `make qemu` 能运行 `hello`。

[RELY]
```c
struct proc_struct {
    enum proc_state state;
    int pid, runs;
    uintptr_t kstack;
    volatile bool need_resched;
    struct proc_struct *parent;
    struct mm_struct *mm;
    struct context context;
    struct trapframe *tf;
    uintptr_t pgdir;
    uint32_t flags;
    char name[PROC_NAME_LEN + 1];
    list_entry_t list_link, hash_link;
    int exit_code;
    uint32_t wait_state;
    struct proc_struct *cptr, *yptr, *optr;
};

struct elfhdr { uint32_t e_magic; uint64_t e_entry, e_phoff; uint16_t e_phnum; };
struct proghdr { uint32_t p_type, p_flags; uint64_t p_offset, p_va, p_filesz, p_memsz; };

#define ELF_MAGIC 0x464C457FU
#define ELF_PT_LOAD 1
#define USTACKTOP 0x80000000
#define USTACKSIZE (256 * PGSIZE)
#define VM_READ 1
#define VM_WRITE 2
#define VM_EXEC 4
#define VM_STACK 8
```

- `mm_create/setup_pgdir/mm_map/page_insert/alloc_page/page2kva` 用于建立新地址空间。
- `kernel_thread_entry` 把 `s1` 移到 `a0`，再跳转 `s0` 执行 `fn(arg)`；`forkret` 调用 `forkrets(current->tf)`，最终走 `__trapret -> sret`。
- `KERNEL_EXECVE(x)`、`KERNEL_EXECVE2(x,start,size)` 选择镜像中的用户程序；`TEST`、`TESTSTART`、`TESTSIZE` 由评分构建定义。

[GUARANTEE]
```c
static struct proc_struct *alloc_proc(void);
void proc_init(void);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);
static void copy_thread(struct proc_struct *proc, uintptr_t esp, struct trapframe *tf);
static int load_icode(unsigned char *binary, size_t size);
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size);
static int kernel_execve(const char *name, unsigned char *binary, size_t size);
static int user_main(void *arg);
static int init_main(void *arg);
int do_wait(int pid, int *code_store);
```

允许本文件内 `static` 辅助函数；不改变公开接口。

[SPECIFICATION]
## alloc_proc / proc_init

**Post-Condition**：PCB 清零，`state=UNINIT`、`pid=-1`、`pgdir=boot_pgdir_pa`，新增的 `exit_code/wait_state/cptr/optr/yptr` 均为 0/NULL。`proc_init` 初始化链表和哈希表，建立 pid 0 的 `idleproc`（kstack=bootstack、need_resched=true、不入 proc_list），并通过 `kernel_thread` 创建 pid 1 的 `initproc`。

## kernel_thread / copy_thread

**Post-Condition**：trapframe 的 `s0=fn`、`s1=arg`、`epc=kernel_thread_entry`；status 设置 SPP/SPIE 并清 SIE。`copy_thread` 把 trapframe 放在内核栈顶，设置 `a0=0`、用户/内核栈指针，`context.ra=forkret`、`context.sp=tf`。

## load_icode / do_execve

**Post-Condition**：校验 ELF，按 PT_LOAD 建立 VMA 和用户页表，复制代码/数据并清零 BSS；建立用户栈 VMA 和栈页；设置当前 `mm/pgdir`、Sv39 satp、trapframe 的 `sp=USTACKTOP`、`epc=e_entry`、status 清 SPP。`do_execve` 先复制程序名并释放旧 mm，再装载新 ELF；失败返回负错误码。

## kernel_execve / user_main / init_main

**Post-Condition**：`kernel_execve` 调用 `do_execve` 后通过 `forkrets(current->tf)` 进入用户态；`user_main` 在 `TEST` 下选择评分程序，否则选择 `hello`；`init_main` 创建 `user_main`，等待其退出，然后输出 `all user-mode processes have quit.` 和 `init check memory pass.`。

## do_wait

**Post-Condition**：等待指定子进程（pid=0 等待任意子进程）；子进程为 ZOMBIE 时把退出码安全写回用户指针，移除 PCB 并释放内核栈；没有子进程返回 `-E_BAD_PROC`；需要等待时进入 `PROC_SLEEPING` 并设置 `WT_CHILD`。

---

## 功能模块三：复制用户进程功能

[PROMPT]
**任务**：修改 `kern/process/proc.c`、`kern/mm/vmm.c` 和 `kern/mm/pmm.c` 中 `//lab5 function3 YOUR CODE` 区域，实现 `do_fork`、`copy_mm`、`dup_mmap`、`copy_range`。完成后用户 `fork()` 应返回“父进程得到子 pid、子进程得到 0”，子进程拥有独立的用户地址空间。

**操作要求**：只改三个标记区域，可增加本模块 `static` 辅助函数；不改系统调用入口、用户程序和已有页表接口。失败路径必须释放已分配资源。

**输出要求**：直接修改真实文件；`make grade` 中 `exit`、`badarg`、`forktest` 等 fork 相关测试通过。

[RELY]
```c
struct proc_struct { /* state, pid, kstack, parent, mm, context, tf, pgdir, ... */ };
struct mm_struct { list_entry_t mmap_list; pde_t *pgdir; int map_count; int mm_count; lock_t mm_lock; };
struct vma_struct { uintptr_t vm_start, vm_end; uint32_t vm_flags; };

#define CLONE_VM 0x00000100
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
```

- `copy_mm`：`CLONE_VM` 共享 mm 并增加引用计数；否则创建新 mm、`setup_pgdir`，再 `dup_mmap`。
- `dup_mmap`：按 VMA 复制区间，调用 `copy_range` 复制实际页。
- `copy_range`：遍历源页表；`share=0` 时分配新页并复制内容，`share=1` 时共享页面；目标权限继承源 PTE 的用户权限。

[GUARANTEE]
```c
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
```

允许本模块内 `static` 辅助函数；不改变公开接口。

[SPECIFICATION]
## do_fork

**Post-Condition**：成功返回子 pid；子 PCB 的 parent 为 current，内核栈、mm、trapframe/context 已建立，加入 hash 和 `proc_list`，状态 RUNNABLE；子进程 trapframe 的 `a0=0`，父进程继续返回 pid。失败不泄漏内核栈、页表或 PCB。

## copy_mm / dup_mmap / copy_range

**Post-Condition**：普通 fork 为子进程建立独立 mm 和页表，VMA 区间与权限与父进程一致，用户页内容复制；`CLONE_VM` 只共享 mm 并增加 `mm_count`。任何分配或复制失败必须释放已建立的页表、VMA 和物理页。

**Requirements**：页表、物理页引用计数和 VMA 必须一致；子进程不能与父进程错误共享可写页面。

---

## 功能模块四：其余系统调用功能

[PROMPT]
**任务**：修改 `kern/process/proc.c` 中 `//lab5 function4 2411334` 区域，实现 `do_exit`、`do_yield` 和 `do_kill`。完成后用户 `exit/yield/kill` 能把进程生命周期动作落到内核状态机。

**操作要求**：只改标记区域，不改变 `do_wait`、调度器和进程树接口；进程状态修改必须保持原子性。

**输出要求**：直接修改真实文件；`test_lab5_process_control()` 及 `exit`、`spin` 测试通过。

[RELY]
```c
extern struct proc_struct *current, *idleproc, *initproc;
enum proc_state { PROC_UNINIT, PROC_SLEEPING, PROC_RUNNABLE, PROC_ZOMBIE };
#define PF_EXITING 0x00000001
#define WT_CHILD (0x00000001 | 0x80000000)
```

- `mm_count_dec`、`exit_mmap`、`put_pgdir`、`mm_destroy` 回收用户地址空间。
- `remove_links`、`wakeup_proc`、`find_proc`、`schedule` 维护进程树和调度。
- `current->parent->wait_state == WT_CHILD` 表示父进程正在等待子进程。

[GUARANTEE]
```c
int do_exit(int error_code);
int do_yield(void);
int do_kill(int pid);
```

[SPECIFICATION]
## do_exit

**Post-Condition**：禁止 idleproc 退出；当前进程释放自己的 mm/页表，状态改为 ZOMBIE 并记录退出码；若父进程在 `WT_CHILD` 上等待则唤醒父进程；将仍存活的子进程转挂到 initproc；最后调用 `schedule()` 让出 CPU，不返回。

## do_yield

**Post-Condition**：设置 `current->need_resched=1` 并返回 0，由 trap 返回路径触发调度。

## do_kill

**Post-Condition**：pid 非法、进程不存在或已 ZOMBIE 时返回 `-E_INVAL`；否则设置目标 `PF_EXITING`，若目标在睡眠则唤醒，返回 0。

**Requirements**：进程状态、父子链表和 mm 引用计数必须一致；不能退出 idleproc；临界区内完成状态修改。

---

## 扩展练习：COW 写时复制

[PROMPT]
**任务**：修改 `kern/mm/mmu.h`、`kern/mm/pmm.c`、`kern/mm/vmm.c`、`kern/mm/vmm.h` 和 `kern/trap/trap.c`，为 `fork()` 实现写时复制。父子进程共享原有用户页，可写页先变为只读；任一方写入时由页错误复制私有页面。另新增 `user/cowtest.c` 验证父子进程数据隔离。

**操作要求**：只修改 COW 相关代码和测试，不改变现有系统调用、调度、进程控制和普通 fork 的其余行为。保留现有接口；允许增加本模块的 `static` 辅助函数。非 COW 页错误必须继续走原有进程退出路径。

**输出要求**：直接修改真实文件；`cowtest` 输出 `cowtest pass.`，基础 `make grade` 仍为 `130/130`。

[RELY]
```c
#define PTE_V 0x001
#define PTE_R 0x002
#define PTE_W 0x004
#define PTE_U 0x010
#define PTE_COW 0x100
#define CAUSE_STORE_PAGE_FAULT 0xf

struct Page {
    int ref;
    uint64_t flags;
    unsigned int property;
    list_entry_t page_link;
    list_entry_t pra_page_link;
    uintptr_t pra_vaddr;
};

int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
int do_pgfault(struct mm_struct *mm, uint32_t error_code, uintptr_t addr);
void exception_handler(struct trapframe *tf);
```

- `copy_range(..., share=true)` 用于 fork 时共享物理页；需要把可写页的父子 PTE 清 `PTE_W`、置 `PTE_COW`，并用 `page_insert()` 增加页引用计数。
- `do_pgfault()` 通过 `get_pte()` 取得叶子 PTE；COW 页写入时 `alloc_page()` 新页、`memcpy(page2kva(new), page2kva(old), PGSIZE)`，再以可写权限安装新 PTE。
- `page_insert()` 会处理旧 PTE 的引用计数；`tlb_invalidate()` 负责刷新对应地址的 TLB。
- `trapframe` 的 `cause` 为 `CAUSE_STORE_PAGE_FAULT`，`tval` 为触发页错误的线性地址。

[GUARANTEE]
```c
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
int do_pgfault(struct mm_struct *mm, uint32_t error_code, uintptr_t addr);
void exception_handler(struct trapframe *tf);
```

允许增加 COW 专用的 `static` 辅助函数；新增 `user/cowtest.c` 作为测试用例，不改变其他公开接口。

[SPECIFICATION]
## copy_range

**Pre-Condition**：`from` 和 `to` 页表有效；`start/end` 按页对齐且位于用户地址空间；源 PTE 有效。

**Post-Condition**：`share=false` 时仍分配新页并复制内容。`share=true` 时可写页在父子页表中都变为只读 COW 页，双方 PTE 共享同一物理页且引用计数增加；只读页直接共享为只读映射。失败时不能留下破坏源 PTE 的半完成映射。

**Case 1 可写页**：清父 PTE 的 `PTE_W`、置 `PTE_COW`；子 PTE 使用相同只读权限并置 `PTE_COW`；增加源页引用计数。

**Case 2 只读页**：父子 PTE 共享物理页，不设置 `PTE_COW`，不产生额外复制。

**Case 3 `share=false`**：分配新页、复制 `PGSIZE` 字节并安装子 PTE，保持普通页复制语义。

**Requirements**：源 PTE 修改后必须失效 TLB；子 PTE 安装失败时恢复源 PTE 并返回错误。

## do_pgfault

**Pre-Condition**：`mm` 有效；错误来自用户态 store page fault；目标叶子 PTE 有效且带 `PTE_COW`。

**Post-Condition**：成功返回 0。目标进程获得新私有页，内容与旧页一致，PTE 恢复可写并清除 `PTE_COW`；旧页引用计数减 1，归零时释放。

**Case 1 非 COW 错误或无效 PTE**：返回 `-E_INVAL`，交由 trap 的原错误路径处理。

**Case 2 内存不足**：返回 `-E_NO_MEM`，不改变原 COW 映射。

**Requirements**：只有真正写入的页才复制；读 COW 页不分配新页；页表、引用计数和 TLB 必须一致。

## exception_handler

**Post-Condition**：用户态 `CAUSE_LOAD_PAGE_FAULT`/`CAUSE_STORE_PAGE_FAULT` 先调用 `do_pgfault()`；成功则返回原指令重试，失败才沿用原有的 `PF_EXITING`/进程退出路径。内核态页错误保持原有 panic 行为。

## cowtest

**Post-Condition**：父进程 fork 后，子进程把全局变量改为 `0xdeadbeef` 并退出；父进程仍读到 `0x12345678`，随后父进程写回成功，输出 `cowtest pass.` 和 `init check memory pass.`。

**Requirements**：基础 `make grade` 必须保持 `130/130`；COW 实现不能破坏普通只读共享、直接页复制、系统调用和进程退出路径。
