# 操作系统实验报告

## 实验基本信息

| 项目 | 内容 |
|------|------|
| **实验名称** | Lab 4: 进程管理 |
| **小组成员** | 2411334-刘宇泽、2410818-李子熹、2411951-赵雨涵 |
| **完成日期** | 2026.11.17 |

### 小组分工



| 成员 | 负责的练习/模块 |
|------|----------------|
| 2411334-刘宇泽 | 功能模块一 虚拟内存⻚操作功能、扩展练习|
| 2410818-李子熹 | 功能模块二 进程创建及初始化功能|
| 2411951-赵雨涵 | 功能模块三 进程调度 |



---

## 一、实验目的

<!-- 说明本次实验的主要目标和预期成果 -->

本实验的主要目的是：

1. 理解虚拟内存地址空间的组织方式，掌握多级页表中叶子页表项的建立、撤销、权限设置、物理页引用计数和 TLB 维护。
2. 理解内核线程的创建与初始化过程，包括 PCB、内核栈、trapframe、`idleproc`/`initproc` 以及 `forkret -> forkrets -> __trapret` 首次运行链路。
3. 理解进程上下文切换和基本调度，掌握 `switch_to` 保存/恢复寄存器、`proc_run` 切换 satp、FIFO 调度和 idle 回退。

---

## 二、实验环境

| 成员 | AI 编程工具 | 底层模型 | 备注 |
|------|------------|---------|------|
| 2411334-刘宇泽 | codex cli | gpt 6| 无 | 
| 2410818-李子熹 | codex cli | gpt 6| 无 | 
| 2411951-赵雨涵 | codex cli | gpt 6| 无 | 

---

## 三、实验整体逻辑分析

### 2.1 本章节的逻辑主线

- **核心主题**：把只有单一执行流的内核扩展为能够管理虚拟地址空间、创建内核线程并分时调度多个执行实体的内核。
- **解决的问题**：页表映射、物理页引用计数和 TLB 必须保持一致；PCB、内核栈和首次运行现场必须正确装配；调度器必须在 `idleproc` 和多个 RUNNABLE 线程之间安全选择并完成上下文切换。
- **执行链**：`kern_init -> pmm_init -> vmm_init -> proc_init -> cpu_idle -> schedule -> proc_run -> switch_to`。前半段准备地址空间和进程管理结构，后半段让第一个内核线程真正运行。

### 2.2 功能的逐步实现

1. **先完成虚拟内存页操作**：实现 `page_insert()` 和 `page_remove()`，保证叶子 PTE、物理页引用计数和 TLB 同步。这是地址空间、页表自检和后续线程运行的基础。
2. **再完成进程创建与初始化**：实现 PCB 分配、`idleproc`/`initproc` 初始化、内核栈和 trapframe 装配，以及 `forkret -> forkrets -> __trapret -> kernel_thread_entry` 的首次运行链路。
3. **最后完成进程调度**：实现 `schedule()`、`proc_run()` 和 `switch_to()`，让 `idleproc` 第一次切换到 `initproc`，并在多个 RUNNABLE 线程之间轮转。
4. **验证闭环**：先用 `make` 检查编译和链接，再用 `make qemu` 观察实际启动与切换，最后用 `make grade` 验证 PMM、Process Create 和 Schedule 三项测试。



---

## 四、实验内容与实现

<!-- 
说明：本部分按照 exercises 文档中的练习顺序组织
每个功能模块或者练习中可能包含多项任务，请根据实际情况调整
-->

### 功能模块一：虚拟内存页操作功能
**负责人：** 2411334-刘宇泽



##### 模块功能描述

**需要实现/修改的函数：**

```c
static void page_remove_pte(pde_t *pgdir, uintptr_t la, pte_t *ptep);
int page_insert(pde_t *pgdir, struct Page *page, uintptr_t la, uint32_t perm);
void page_remove(pde_t *pgdir, uintptr_t la);
```

**功能说明：**

- **该模块在整个系统中的作用**：维护三级页表的叶子映射，把物理页挂到指定线性地址并设置访问权限；删除映射时同步维护物理页引用计数和 TLB。该模块是物理页管理、页表自检以及后续线程地址空间和进程页表切换的基础。

- **需要处理的主要场景**：首次建立映射；同一地址映射同一物理页但修改权限；同一地址改映射到另一个物理页；中间页表分配失败；删除有效映射；删除未映射地址；重复删除同一地址。

- **与其他模块的交互关系**：向下使用 `get_pte()` 定位或创建叶子页表项，使用 `pte_create()`、`page2ppn()` 生成页表项，使用 `page_ref_inc()`、`page_ref_dec()` 和 `free_page()` 管理物理页生命周期，使用 `tlb_invalidate()` 失效旧翻译；向上为 `pmm_init()` 的页表检查和后续 `vmm`、进程与线程模块提供地址映射接口。

##### 最终提示词

以下是经过迭代优化后，最终成功实现该功能的提示词：

````markdown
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

````

##### 实现迭代过程

本模块实现一次通过，没有因功能缺陷修改提示词。

**验证过程：**

- `make obj/kern/mm/pmm.o` 编译通过。

- 定时器中断正常触发并打印 `100 ticks`，说明 lab3 的 trap 链路也能工作。



---



**最终结果：**

- `page_insert()`、`page_remove()` 已实现，映射建立、权限更新、引用计数和 TLB 维护符合提示词规格。
- `check_pgdir()`、`check_boot_pgdir()` 已在实际 QEMU 运行中通过；`make grade` 中 `check PMM` 通过。





---

### 功能模块二：进程创建及初始化功能

**负责人：** 2410818-李子熹



##### 模块功能描述

**需要实现/修改的函数：**

```c
static struct proc_struct *alloc_proc(void);
void proc_init(void);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static void copy_thread(struct proc_struct *proc, uintptr_t esp, struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
```

**功能说明：**

- **该模块在整个系统中的作用**：建立进程控制块、进程链表和 pid 哈希表，把内核当前执行现场包装成 `idleproc`，并创建第一个真正的内核线程 `initproc`。它负责把“能运行内核代码”推进到“能创建并登记多个内核线程”。

- **需要处理的主要场景**：PCB 分配与初始化；idleproc 的特殊初始化；通过 `kernel_thread()` 构造首次运行现场；`do_fork()` 分配内核栈、登记 pid 和链表、唤醒新线程；内核栈分配失败或 `copy_mm()` 失败时的资源回收。

- **与其他模块的交互关系**：使用 `kmalloc/kfree`、`get_pid`、`setup_kstack/put_kstack`、`hash_proc/find_proc`、`wakeup_proc`；通过 `copy_thread()` 与 `forkret`、`forkrets`、`__trapret`、`kernel_thread_entry` 组成首次运行链路；为模块三提供可调度的 `idleproc` 和 `initproc`。

##### 最终提示词

以下是经过迭代优化后，最终成功实现该功能的提示词：

````markdown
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
````

##### 实现迭代过程

本模块实现一次通过，没有因功能缺陷修改提示词。

**验证过程：**

- 完整 `make` 成功执行到 `ld bin/kernel`。
- `make grade` 输出 `check Process Create: OK`，说明 `idleproc` 的 pid、状态、内核栈、父子关系和 `initproc` 的首次运行上下文符合测试要求。
- 普通 `make qemu` 输出 `this initproc, pid = 1, name = "init"` 以及 `Hello world!!`，证明 `idleproc` 能调度到 `initproc` 并由 `kernel_thread_entry` 进入 `init_main`。
- `init_main` 返回后调用 `do_exit()` 时出现 `process exit!!` panic，这是骨架中 `do_exit()` 尚未实现导致的，不属于本模块职责。

---



**最终结果：**

- `alloc_proc()`、`proc_init()`、`kernel_thread()`、`do_fork()`、`copy_thread()`、`copy_mm()` 已实现。
- `idleproc` 和 pid 为 1 的 `initproc` 创建成功，`make grade` 的 `check Process Create` 通过。

---
### 功能模块三：进程调度

**负责人：** 2411951-赵雨涵



##### 模块功能描述

**需要实现/修改的函数：**

```c
void cpu_idle(void);
void schedule(void);
void proc_run(struct proc_struct *proc);
void switch_to(struct context *from, struct context *to);
```

**功能说明：**

- **该模块在整个系统中的作用**：把已经创建的内核线程真正交给 CPU。`schedule()` 从就绪进程中选择下一个执行对象，`proc_run()` 切换当前进程和 satp，`switch_to()` 保存并恢复寄存器现场，`cpu_idle()` 在没有其他任务时作为空闲循环。

- **需要处理的主要场景**：`idleproc` 首次调度到 `initproc`；当前进程不是 idleproc 时按链表顺序轮转；没有可运行进程时回退到 idleproc；当前进程被再次选中时不发生切换；多个测试线程反复主动调度。

- **与其他模块的交互关系**：依赖模块二创建的 `idleproc`、`initproc`、`proc_list` 和 `context`；使用 `local_intr_save/local_intr_restore` 保护调度和切换；通过 `write_csr(satp, ...)` 切换 Sv39 页表；通过 `switch_to()` 恢复新线程的 `ra`，进入 `forkret -> forkrets -> __trapret`。

##### 最终提示词

以下是经过迭代优化后，最终成功实现该功能的提示词：

````markdown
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
````

##### 实现迭代过程

本模块实现一次通过，没有因功能缺陷修改提示词。

**验证过程：**

- 完整 `make` 成功执行到 `ld bin/kernel`，`switch.S` 汇编通过。
- `make grade` 输出 `check Schedule: OK`，说明 `schedule()` 能在测试线程之间轮转，且两个测试线程都实际运行。
- 普通 `make qemu` 输出 `this initproc, pid = 1, name = "init"` 及两条 `To U` 信息，证明第一次 `idleproc -> initproc` 的上下文切换成功。



---



**最终结果：**

- `cpu_idle()`、`schedule()`、`proc_run()`、`switch_to()` 已实现。
- `make grade` 的 `check Schedule` 通过，`idleproc` 能切换到 `initproc`，多个 RUNNABLE 测试线程能轮转执行。
---

### 扩展练习Challenge

**负责人：** 2411334-刘宇泽

#### 1. 说明语句 local_intr_save(intr_flag); ... local_intr_restore(intr_flag); 是如何实现开关中断的。

本实验的开关中断封装在 `kern/sync/sync.h`：

```c
static inline bool __intr_save(void) {
    if (read_csr(sstatus) & SSTATUS_SIE) {
        intr_disable();
        return 1;
    }
    return 0;
}

static inline void __intr_restore(bool flag) {
    if (flag) {
        intr_enable();
    }
}

#define local_intr_save(x) do { x = __intr_save(); } while (0)
#define local_intr_restore(x) __intr_restore(x);
```

`intr_disable()` 和 `intr_enable()` 分别清除、置位 `sstatus.SIE`，因此它们控制的是 S 模式是否接受可屏蔽中断。

执行过程可以分成三步：

1. `local_intr_save(intr_flag)` 读取 `sstatus.SIE`。如果中断原本是开的，就调用 `intr_disable()` 关闭中断，并把 `intr_flag` 置为 1；如果中断原本已经关闭，则不做切换，`intr_flag` 为 0。
2. 临界区代码执行期间 `SIE=0`，时钟等可屏蔽中断不会打断临界区。
3. `local_intr_restore(intr_flag)` 只在 `intr_flag` 为 1 时重新打开中断。原来中断就是关闭的，恢复后仍然保持关闭。

这样设计的关键是“保存并恢复原状态”，而不是简单地“进入时关、退出时开”。例如外层代码已经关闭中断时，内层 `local_intr_save()` 会记录 0，内层 `local_intr_restore()` 不会错误地打开中断；等外层恢复时再按外层保存的状态打开。`do { ... } while (0)` 只是让宏在 `if/else` 等语句中也能像一个普通语句一样使用。

本实验在 `schedule()`、`proc_run()`、`do_fork()` 以及 `alloc_pages()`/`free_pages()` 等位置使用这组宏，保护进程链表、当前进程、satp、页分配器和上下文切换这些不能被中断打断的共享状态。

---

#### 2. 深入理解不同分页模式的工作原理

三种常见 RISC-V 分页模式的共同点是：都把虚拟地址拆成“页表索引 + 页内偏移”，每个页表页存放若干页表项，最后一级页表项指向物理页。区别主要在虚拟地址宽度、页表级数和每级索引位数。

| 模式 | 虚拟地址宽度 | 页大小 | 级数 | 每级索引位数 | 每页表项数 | PTE 大小 |
|------|--------------|--------|------|--------------|------------|----------|
| Sv32 | 32 位 | 4 KiB | 2 级 | 10 + 10 | 1024 | 4 字节 |
| Sv39 | 39 位 | 4 KiB | 3 级 | 9 + 9 + 9 | 512 | 8 字节 |
| Sv48 | 48 位 | 4 KiB | 4 级 | 9 + 9 + 9 + 9 | 512 | 8 字节 |

本实验的 `get_pte()` 使用的是 Sv39：`PDX1(la)`、`PDX0(la)`、`PTX(la)` 各取 9 位，分别对应三级页表的索引。

##### 2.1 get_pte() 函数中有两段形式类似的代码，结合 sv32、sv39、sv48 的异同，解释这两段代码为什么如此相像。

`get_pte()` 的两段代码分别处理根页表和第二级页表：

```c
pde_t *pdep1 = &pgdir[PDX1(la)];          // 第 1 级：VPN[2]
if (!(*pdep1 & PTE_V)) {
    // 分配并清零一个页表页
    *pdep1 = pte_create(page2ppn(page), PTE_U | PTE_V);
}

pde_t *pdep0 = &((pte_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)]; // 第 2 级：VPN[1]
if (!(*pdep0 & PTE_V)) {
    // 同样分配并清零一个页表页
    *pdep0 = pte_create(page2ppn(page), PTE_U | PTE_V);
}
```

两段代码如此相像，是因为它们在每一级做的都是同一件事：

1. 用当前级的索引从页表页中取出一个页表项；
2. 检查 `PTE_V`；
3. 如果项无效且允许创建，就分配一个 4 KiB 页表页；
4. 将新页清零，填入 `page2ppn()` 和 `PTE_U | PTE_V`；
5. 使用 `PTE_ADDR`/`KADDR` 把页表项中的物理地址转换为内核虚拟地址，继续向下一级查找。

也就是说，页表是一个层层嵌套的结构。只要下一级仍然不是叶子页表，处理逻辑就与上一级相同，只是索引宏从 `PDX1` 换成了 `PDX0`。当前代码在最后返回 `PTX(la)` 对应的叶子 PTE，不再继续分配。

不同模式下的变化可以概括为：

- **Sv32**：只有 2 级，根页表项直接指向叶子页表，索引为 10 位。若写成分层代码，只需要一个“创建中间页表”的代码块，第二个代码块就直接返回叶子 PTE。
- **Sv39**：有 3 级，正好对应当前代码的两个中间级代码块：`PDX1` 和 `PDX0`，最后用 `PTX` 返回叶子 PTE。
- **Sv48**：有 4 级，索引仍然主要是 9 位，但多了一层 VPN[3]。如果扩展到 Sv48，就需要在 `PDX1` 前面再增加一个结构相同的页表级处理块，最后仍然返回 `PTX` 对应的叶子 PTE。

所以两段代码相似不是巧合，而是因为页表每一级都采用“一个页表页、一组页表项、相同的 PTE 格式、相同的检查和下钻动作”。当前代码的 `0x1FF`、512 项和 8 字节 PTE 是 Sv39 的具体参数；Sv32 需要改成 10 位索引和 4 字节 PTE，Sv48 则需要增加一级页表。

##### 2.2 目前 get_pte() 函数将页表项查找和页表页分配合并在一个函数里，你认为这种写法好吗？有没有必要把两个功能拆开？

当前 `get_pte(pgdir, la, create)` 同时承担两件事：

- 遍历页表，找到 `la` 对应的叶子 PTE；
- 当 `create=true` 且中间级页表不存在时，分配并初始化中间级页表页。

**这种写法在 lab4 中是合理的。** 原因有三点：

1. 调用者只需要记住 `create` 的含义：`page_insert()` 用 `create=1` 建立映射，`get_page()` 用 `create=0` 只做查询，不需要各自重复写三级页表遍历代码。
2. 页表项的格式、页表页清零和 `PTE_U | PTE_V` 的设置集中在一个函数里，减少了实现不一致的可能。
3. 对当前规模的内核来说，代码短、调用关系清楚，也足够通过 `check_pgdir()` 和 `check_boot_pgdir()`。

**但它也有明显缺点：**

- 职责不够单一。只读查询和资源分配混在一起，读代码时必须结合 `create` 参数判断这次调用是否会分配内存。
- 失败路径不完整。比如第一级页表分配成功、第二级页表分配失败时，`get_pte()` 直接返回 NULL，已经分配的第一级页表页不会回滚，可能留下没有叶子映射的中间页表页。当前测试没有专门制造这种失败，所以不影响 lab4 结果，但在内存紧张或频繁失败的系统中会造成资源浪费。
- 不利于特殊场景。缺页处理、只读地址检查、内存回收等路径可能不允许在这里分配内存，也不希望查询操作隐式改变页表状态。
- 可测试性和并发控制更难。分配策略、失败清理和页表遍历混在一个函数中，后续扩展时需要更多的锁和错误处理。

因此，**lab4 中不必为了拆分而拆分**；当前写法是一个适合教学内核的简化设计。但如果继续扩展为用户进程、缺页异常或并发内核，建议拆成：

- `walk_pte(pgdir, la)`：只查页表，不分配，找不到返回 NULL；
- `alloc_pte(pgdir, la)`：在 `walk_pte()` 基础上补齐缺失的页表页，并明确失败时的回滚；
- 保留 `get_pte(pgdir, la, create)` 作为兼容包装，内部根据 `create` 调用上面两个函数。

这样既保留当前调用接口，又把“查找”和“分配”这两个不同职责分开，错误处理也更清楚。


## 五、测试与验证

### 编译与运行

- `make qemu` 的实际运行结果如下：

![QEMU 启动与 initproc 运行结果](images/image.png)

**结果简要分析：**

- OpenSBI 正常启动，DTB 探测到 128 MB 物理内存，说明启动阶段和设备树解析正常。
- `check_alloc_page()`、`check_pgdir()`、`check_boot_pgdir()`、`kmalloc_init()`、`check_vma_struct()` 和 `check_vmm()` 均输出 `succeeded`，说明物理页分配、页表映射、内核页表检查和 VMM 初始化通过。
- 随后输出 `this initproc, pid = 1, name = "init"` 以及两条 `To U` 信息，说明 `idleproc` 已成功调度到 `initproc`，`kernel_thread` 和首次运行链路工作正常。
- 最后的 `process exit!!` panic 位于 `kern/process/proc.c:209`，是 `init_main` 返回后调用尚未实现的 `do_exit()` 导致的，属于后续实验范围，不是本次调度功能的失败。

`make grade` 的评分结果如下：

![make grade 三项测试结果](images/image-1.png)

**结果简要分析：**

- `check PMM`、`check Process Create`、`check Schedule` 三项全部为 `OK`，总分 `30/30`。
- 三项分别覆盖页表映射与引用计数、`idleproc/initproc` 的 PCB 与首次运行上下文，以及多个 RUNNABLE 线程的调度轮转。
- 评分脚本通过 `tools/inject.py` 在临时副本中注入 `test_lab4.c` 并运行 QEMU，没有修改提交目录中的测试代码，结果可追溯。


---

## 六、实验总结与收获

### 对操作系统的理解

#### 本实验中的重要知识点及其与 OS 原理的对应关系

| 本实验知识点 | 对应 OS 原理 | 关系与差异 |
|--------------|--------------|------------|
| `page_insert()`、`page_remove()`、PTE、页引用计数和 TLB | 虚拟内存、分页管理 | 本实验采用预映射，只维护叶子页表项、权限和引用计数；按需分页和页面置换尚未实现。 |
| PCB、内核栈、trapframe、`kernel_thread()`、`do_fork()` | 进程/线程管理、进程创建 | 本实验只创建内核线程，所有线程共享内核地址空间；用户进程和独立地址空间留到后续实验。 |
| `context`、`switch_to()`、`proc_run()`、FIFO 调度 | CPU 调度、上下文切换 | 本实验是单 CPU 的最简 FIFO/Round-Robin 调度，没有优先级、时间片和阻塞队列。 |
| `local_intr_save/restore`、调度临界区 | 并发与原子性 | 本实验通过关闭 S 模式中断保护共享状态；没有多核锁、信号量或睡眠等待。 |

#### OS 原理中重要但本实验未覆盖或只做了简化的知识点

- 用户态/内核态切换、系统调用、用户地址空间隔离和 `fork/exec` 语义。
- 按需分页、缺页异常处理、页面置换、写时复制和内存映射文件。
- 进程阻塞、睡眠队列、唤醒机制、优先级调度和多核调度。
- `do_exit()` 的完整资源回收、父子进程等待和僵尸进程处理；本实验中的 `do_exit()` 仍是骨架中的 panic。
- 文件系统、设备驱动和更完整的 I/O 管理。

### AI 协作开发的经验

- 提示词中明确真实函数签名、宏、结构体字段和 Pre/Post 条件，比只写“实现某个函数”更能减少 AI 猜接口的情况。

- 上下文切换、引用计数、TLB 失效和 satp 切换这类细节容易遗漏，需要人工检查代码并让测试覆盖正常路径、替换路径和重复删除路径。


---

