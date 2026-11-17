## 功能模块一：虚拟内存页操作功能

[PROMPT]
**任务**：修改 `kern/mm/pmm.c`，补全 `//LAB4 function1 YOUR CODE`，实现 `page_insert()` 和 `page_remove()`。前者建立或更新叶子页表映射并维护物理页引用计数，后者删除映射并在引用归零时释放物理页。

**操作要求**：只修改该标记区域，可增加一个 `static` 辅助函数；不要改 `get_pte()`、`tlb_invalidate()`、页表检查函数、头文件或测试。保留现有接口和代码风格。

**输出要求**：直接修改真实文件，不展示伪代码。实现后应能通过 `pmm_init()` 中的页表检查以及 `test_lab4_pmm_basic()`。

[RELY]
```c
#define PGSIZE 4096
#define PTE_PPN_SHIFT 10
#define PTE_V 0x001
#define PTE_R 0x002
#define PTE_W 0x004
#define PTE_U 0x010
#define E_NO_MEM 4

struct Page {
    int ref;
    uint_t flags;
    unsigned int property;
    list_entry_t page_link;
    list_entry_t pra_page_link;
    uintptr_t pra_vaddr;
};

pte_t *get_pte(pde_t *pgdir, uintptr_t la, bool create);
static inline ppn_t page2ppn(struct Page *page);
static inline struct Page *pte2page(pte_t pte);
static inline int page_ref_inc(struct Page *page);
static inline int page_ref_dec(struct Page *page);
static inline pte_t pte_create(uintptr_t ppn, int type);
void tlb_invalidate(pde_t *pgdir, uintptr_t la);

#define alloc_page() alloc_pages(1)
#define free_page(page) free_pages(page, 1)

extern pde_t *boot_pgdir_va;
```

`get_pte()` 返回目标叶子 PTE 的内核虚拟地址；`create=true` 时按需分配中间页表，分配失败返回 NULL；`create=false` 且页表不存在也返回 NULL。`pte_create(ppn, type)` 返回 `(ppn << PTE_PPN_SHIFT) | PTE_V | type`。`pte2page()` 只接受有效 PTE。测试使用 `boot_pgdir_va` 作为 `pgdir`。

[GUARANTEE]
```c
int page_insert(pde_t *pgdir, struct Page *page, uintptr_t la, uint32_t perm);
void page_remove(pde_t *pgdir, uintptr_t la);
```

允许增加一个只在本文件使用的 `static void page_remove_pte(pde_t *pgdir, uintptr_t la, pte_t *ptep);`。

[SPECIFICATION]
## page_insert

**Pre-Condition**：`pgdir` 有效；`page` 非空；`la` 可带页内偏移，映射粒度为 4096 字节；`perm` 可为 0，`PTE_V` 由 `pte_create()` 补上。

**Post-Condition**：目标叶子 PTE 有效且指向 `page`，除 `PTE_V` 外权限与 `perm` 一致；建立新映射时 `page` 引用计数加 1；替换其他页时旧页引用计数减 1，归零则释放；失效目标地址的 TLB；成功返回 0。

**Case 1 无旧映射**：中间页表分配失败返回 `-E_NO_MEM`，`page` 引用不变且不建立映射；成功则写入 `pte_create(page2ppn(page), perm)`，`page` 引用加 1。

**Case 2 旧映射就是 `page`**：引用计数净不变，只更新权限并失效 TLB。

**Case 3 旧映射是其他页**：`page` 引用加 1，旧页引用减 1，归零则释放；PTE 改为 `page` 并失效 TLB。

**Requirements**：PTE、引用计数、TLB 必须一致；失败不能破坏旧映射；只管理叶子 PTE，不释放页表页。

## page_remove

**Pre-Condition**：`pgdir` 有效；`la` 可带页内偏移；地址未映射是正常情况。

**Post-Condition**：无有效 PTE 时安静返回，不改变引用计数；有映射时 PTE 变为无效，被映射页引用减 1，归零则释放，并失效 TLB。

**Case**：重复删除同一未映射地址必须无副作用；不能对无效 PTE 调用 `pte2page()`。

**Requirements**：删除必须幂等；引用计数必须与实际映射数量一致；不释放中间页表页。

---

## 功能模块二：进程创建及初始化功能

[PROMPT]
**任务**：修改 `kern/process/proc.c`，补全 `//LAB4 function2 YOUR CODE`，实现 `alloc_proc()`、`proc_init()`、`kernel_thread()`、`do_fork()`、`copy_thread()` 和 `copy_mm()`。完成后系统必须有 `idleproc` 和 pid 1 的 `initproc`，`initproc` 能经 `forkret -> forkrets -> __trapret` 进入 `init_main`。

**操作要求**：只改标记区域，可增加本文件 `static` 辅助函数；不改 `do_exit()`、`init_main()`、已有辅助函数、头文件或测试。

**输出要求**：直接修改真实文件；`test_lab4_process_create()` 应通过。

[RELY]
```c
enum proc_state { PROC_UNINIT=0, PROC_SLEEPING, PROC_RUNNABLE, PROC_ZOMBIE };

struct context {
    uintptr_t ra, sp, s0, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11;
};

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
};

struct trapframe {
    struct pushregs gpr;
    uintptr_t status, epc, badvaddr, cause;
};

#define CLONE_VM 0x00000100
#define MAX_PROCESS 4096
#define KSTACKPAGE 2
#define KSTACKSIZE (KSTACKPAGE * PGSIZE)

extern struct proc_struct *idleproc, *initproc, *current;
extern char bootstack[];
extern uintptr_t boot_pgdir_pa;
```

- 可用 `kmalloc/kfree`、`get_pid`、`setup_kstack/put_kstack`、`hash_proc/find_proc`、`wakeup_proc`、`set_proc_name`。
- `kernel_thread_entry` 执行 `a0=s1; jalr s0; jal do_exit`；`forkret` 调用 `forkrets(current->tf)`。
- 构造 trapframe 使用 `read_csr(sstatus)` 和 `SSTATUS_SPP/SPIE/SIE`。

[GUARANTEE]
```c
static struct proc_struct *alloc_proc(void);
void proc_init(void);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static void copy_thread(struct proc_struct *proc, uintptr_t esp, struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
```

允许本文件内的 `static` 辅助函数；不改变公开接口。

[SPECIFICATION]
## alloc_proc

**Pre-Condition**：`kmalloc()` 可用，`pmm_init()` 已完成。

**Post-Condition**：返回清零 PCB；`state=UNINIT`、`pid=-1`、`runs=0`、`kstack=0`、`need_resched=false`、`parent/mm/tf=NULL`、`context` 全零、`pgdir=boot_pgdir_pa`、`flags=0`、`name` 为空；失败返回 NULL。

## proc_init

**Pre-Condition**：`bootstack` 和 `boot_pgdir_pa` 已就绪。

**Post-Condition**：初始化 `proc_list/hash_list`；`idleproc` 为 pid 0、RUNNABLE、`kstack=bootstack`、`need_resched=true`、名称 `idle`，`current=idleproc`、`nr_process=1`，且不加入 `proc_list`；创建 `initproc`，pid 1、父进程 idle、名称 init、`context.ra/sp` 非零；失败 `panic`。

## kernel_thread

**Pre-Condition**：`fn` 非空，`current` 有效。

**Post-Condition**：trapframe 中 `gpr.s0=fn`、`gpr.s1=arg`、`epc=kernel_thread_entry`；`status` 从 sstatus 复制后置 SPP/SPIE、清 SIE；调用 `do_fork(clone_flags, 0, &tf)` 并返回 pid。

## copy_thread

**Pre-Condition**：`proc->kstack` 已分配；`tf` 可为空。

**Post-Condition**：trapframe 位于内核栈顶；复制模板或清零；`gpr.a0=0`；`gpr.sp=esp?esp:tf`；`context.ra=forkret`、`context.sp=tf`。

## do_fork

**Pre-Condition**：`nr_process < MAX_PROCESS`，`current` 有效。

**Post-Condition**：成功返回 pid；新进程 `parent=current`，内核栈已分配，`copy_mm/copy_thread` 已执行，pid/hash/proc_list/nr_process 已更新，状态 RUNNABLE；失败不泄漏内核栈或 PCB。

## copy_mm

**Pre-Condition**：`current` 有效。

**Post-Condition**：`CLONE_VM` 共享 `current->mm`；`current->mm==NULL` 时 `proc->mm=NULL` 成功；本实验其他情况返回 `-E_UNSPECIFIED`。

**Requirements**：idleproc 不是普通 fork；initproc 的 pid 必须为 1；首次运行链路必须正确。

---

## 功能模块三：进程调度

[PROMPT]
**任务**：修改 `kern/process/proc.c`、`kern/schedule/sched.c` 和 `kern/process/switch.S` 中 `//LAB4 function3 YOUR CODE` 标记区域，实现 `cpu_idle()`、`schedule()`、`proc_run()` 和 `switch_to()`。完成后 idleproc 能切到 initproc，多个 RUNNABLE 线程能轮转。

**操作要求**：只补全三个标记区域，可增加本模块内 `static` 辅助函数；不改进程创建、`do_exit()`、测试或其他模块。`switch_to()` 只保存和恢复上下文。

**输出要求**：直接修改真实文件；`test_lab4_schedule()` 应通过，并能看到 initproc 输出。

[RELY]
```c
struct context {
    uintptr_t ra, sp, s0, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11;
};

struct proc_struct {
    enum proc_state state;
    int pid, runs;
    volatile bool need_resched;
    struct context context;
    uintptr_t pgdir;
    list_entry_t list_link;
};

extern list_entry_t proc_list;
extern struct proc_struct *idleproc, *current;

enum proc_state { PROC_UNINIT=0, PROC_SLEEPING, PROC_RUNNABLE, PROC_ZOMBIE };

#define SATP_MODE_SV39 8
#define RISCV_PGSHIFT 12
```

- `local_intr_save/restore` 保存并恢复中断状态；`list_next` 遍历进程链表，`le2proc` 把节点转成 PCB。
- `proc_list` 只包含 `do_fork()` 创建的进程；`idleproc` 不在其中，作为无就绪线程时的保底。
- `proc_run()` 用 Sv39 设置 satp：`(SATP_MODE_SV39 << 60) | (pgdir >> RISCV_PGSHIFT)`；不能使用 32 位的 `lsatp()`。
- `switch_to(from,to)` 的 `a0=from`、`a1=to`，`struct context` 按 `ra,sp,s0..s11` 存放在偏移 0,8,16...104。

[GUARANTEE]
```c
void cpu_idle(void);
void schedule(void);
void proc_run(struct proc_struct *proc);
void switch_to(struct context *from, struct context *to);
```

允许 `proc.c` 和 `sched.c` 内的 `static` 辅助函数；不改变公开接口。

[SPECIFICATION]
## cpu_idle

**Pre-Condition**：`current` 有效。

**Post-Condition**：不返回；循环检查 `current->need_resched`，为真时调用 `schedule()`。

## schedule

**Pre-Condition**：`current`、`proc_list` 和 `idleproc` 已初始化。

**Post-Condition**：清 `current->need_resched`；选择 RUNNABLE 的 `next`，`next->runs++`；`next!=current` 时调用 `proc_run(next)`；整个过程关闭中断。

**Case 1 当前是 idleproc**：从 `proc_list` 头部查找第一个 RUNNABLE。

**Case 2 当前不是 idleproc**：从当前进程的下一个节点开始查找，必要时回绕。

**Case 3 没有 RUNNABLE**：回退到 `idleproc`。

**Case 4 next 就是 current**：不切换，直接返回。

**Requirements**：只选择 RUNNABLE；idleproc 不入 `proc_list`。

## proc_run

**Pre-Condition**：`proc` 非空，`proc->pgdir` 有效。

**Post-Condition**：`proc==current` 时不做任何事；否则关闭中断，`current=proc`，按 proc 的 pgdir 设置 Sv39 satp，调用 `switch_to(prev,next)`，然后恢复中断状态。

**Requirements**：current、satp 和实际执行现场必须一致。

## switch_to

**Pre-Condition**：`from`、`to` 指向有效 context。

**Post-Condition**：保存当前 `ra/sp/s0..s11` 到 `from`，从 `to` 恢复并返回；新线程的 `ra` 指向 `forkret`。

**Requirements**：只做寄存器保存和恢复，不参与调度选择；不能破坏 `from/to` 指针。
