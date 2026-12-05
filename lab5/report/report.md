# 操作系统实验报告

## 实验基本信息

| 项目 | 内容 |
|------|------|
| **实验名称** | Lab 5: 用户程序 |
| **小组成员** | 2411334-刘宇泽、2410818-李子熹、2411951-赵雨涵 |
| **完成日期** | 2026.11.25 |

### 小组分工

| 成员 | 负责的模块 |
|------|------------|
| 2411334-刘宇泽 | 功能模块一、功能模块四、扩展练习|
| 2410818-李子熹 | 功能模块二 |
| 2411951-赵雨涵 | 功能模块三 |

---

## 一、实验目的

本实验的主要目的是：

1. 理解用户态程序通过 `ecall` 进入内核、再由 `sret` 返回用户态的系统调用机制。
2. 理解第一个用户进程的创建、ELF 装载、用户栈建立和首次进入用户态的完整链路。
3. 理解 `fork` 如何复制进程控制块、用户地址空间和页表，并保持父子进程独立运行。
4. 理解 `exit`、`yield`、`kill` 与父进程等待、调度器和资源回收之间的配合。
5. 使用简洁的四段式提示词驱动 AI 完成模块化实现，并通过 `make grade` 验证。

---

## 二、实验环境

| 成员 | AI 编程工具 | 底层模型 | 备注 |
|------|------------|---------|------|
| 2411334-刘宇泽 | codex cli | gpt 6 | 无 |
| 2410818-李子熹 | codex cli | gpt 6 | 无 |
| 2411951-赵雨涵 | codex cli | gpt 6 | 无 |

---

## 三、实验整体逻辑分析

### 3.1 本章节的逻辑主线

- **核心主题**：把 lab4 的内核线程扩展成能够运行用户程序、处理系统调用并管理用户进程生命周期的内核。
- **解决的问题**：用户态如何进入内核；第一个用户程序如何被装载并首次进入 U 态；父进程如何复制出独立子进程；进程退出后如何回收资源并唤醒等待的父进程。
- **执行链**：`proc_init -> init_main -> user_main -> kernel_execve -> __trapret -> 用户程序 -> ecall -> exception_handler -> syscall -> do_* -> schedule`。

### 3.2 功能的逐步实现

1. **先建立系统调用入口**：`exception_handler` 识别用户 `ecall`，`syscall` 从 trapframe 取编号和参数，再分发到 `sys_*`。
2. **再启动第一个用户程序**：`init_main` 创建 `user_main`，`kernel_execve` 调用 `do_execve/load_icode`，建立用户地址空间、用户栈和返回 U 态的 trapframe。
3. **然后实现用户进程复制**：`do_fork` 组织 PCB、内核栈和地址空间，`copy_mm/dup_mmap/copy_range` 复制 VMA 与用户页。
4. **最后补齐进程控制**：`do_exit` 回收当前进程资源并转为僵尸态，`do_yield` 触发调度，`do_kill` 设置退出标志；`do_wait` 回收子进程。
5. **验证闭环**：先 `make`，再用 `make qemu` 运行 `hello`，最后用 `make grade` 覆盖系统调用、进程创建、fork、exit、yield 和 kill 等用户程序。

---

## 四、实验内容与实现

### 功能模块一：用户态系统调用功能

**负责人：** 2411334-刘宇泽

代码中对应标记已按分工写为 `//lab5 function1 2411334`。

##### 模块功能描述

**需要实现/修改的函数：**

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

**功能说明：**

- **该模块在整个系统中的作用**：把用户程序的 `ecall` 请求接入内核，按系统调用编号分发到进程管理、内存管理和控制台接口，并把结果写回用户 trapframe。
- **需要处理的主要场景**：合法系统调用、非法编号、用户指针校验失败、用户态缺页、非法指令和断点异常。
- **与其他模块的交互关系**：依赖 `current->tf`、`do_exit/do_fork/do_wait/do_execve/do_yield/do_kill`、`user_mem_check`、`cputchar` 和 `print_pgdir`；向上为用户库提供统一的系统调用语义。

##### 最终提示词

````markdown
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
````

##### 实现迭代过程

本模块实现一次通过。`make grade` 的 `test_lab5_syscall`、`badsegment`、`divzero`、`softint`、`faultread`、`faultreadkernel` 等测试通过。

**最终结果：**

- `exception_handler()` 能识别用户 `ecall` 并前移 `epc`，`syscall()` 能完成编号校验、参数传递和返回值写回。
- 非法编号返回 `-E_INVAL`，用户 pointer 通过 `user_mem_check` 检查，用户缺页通过 `PF_EXITING` 进入退出路径。

---

### 功能模块二：创建加载第一个用户进程功能

**负责人：** 2410818-李子熹

代码中对应标记已按分工写为 `//lab5 function2 2410818`。

##### 模块功能描述

**需要实现/修改的函数：**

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

**功能说明：**

- **该模块在整个系统中的作用**：从 `initproc` 出发创建 `user_main`，装载镜像中的 ELF 用户程序，建立用户态页表和用户栈，最终通过 `forkret/forkrets/__trapret/sret` 首次进入用户态。
- **需要处理的主要场景**：PCB 初始化、idleproc/initproc 创建、ELF 非法、代码/数据/BSS 装载、用户栈建立、旧地址空间回收、用户进程退出后的父进程等待。
- **与其他模块的交互关系**：使用模块三的 mm/VMA 复制能力之外，还依赖 `setup_pgdir`、`mm_map`、`page_insert`、`page2kva`、`KERNEL_EXECVE` 宏和 `do_wait`。

##### 最终提示词

````markdown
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
````

##### 实现迭代过程

本模块实现一次通过。`test_lab5_process_create`、`hello`、`badsegment`、`divzero`、`softint`、`faultread` 等测试通过；`init_main` 能等待用户进程并输出 `init check memory pass.`。

**最终结果：**

- `idleproc/initproc` 创建成功，pid 为 0/1，首次运行上下文正确。
- `load_icode` 能建立 ELF 映射和用户栈，`kernel_execve` 能进入 U 态；`do_wait` 能回收退出的子进程。

---

### 功能模块三：复制用户进程功能

**负责人：** 2411951-赵雨涵

代码中对应标记已按分工写为 `//lab5 function3 2411951`。

##### 模块功能描述

**需要实现/修改的函数：**

```c
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
```

**功能说明：**

- **该模块在整个系统中的作用**：把父进程的 PCB、内核栈、trapframe、VMA 和用户页复制成新的子进程，使 `fork()` 后父子进程拥有独立的执行实体和地址空间。
- **需要处理的主要场景**：普通 `fork` 复制地址空间、内核线程不复制用户 mm、`CLONE_VM` 共享 mm、页复制失败、VMA 顺序与权限一致性。
- **与其他模块的交互关系**：依赖 `alloc_proc/setup_kstack/copy_thread/set_links`、`mm_create/setup_pgdir/dup_mmap`、`copy_range/page_insert` 和 `mm_count`。

##### 最终提示词

````markdown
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
````

##### 实现迭代过程

本模块实现一次通过。实现过程中修正了 `sys_fork` 的栈参数：用户 fork 必须把父进程用户栈指针传给 `copy_thread`，否则子进程会把内核 trapframe 当作用户栈，导致用户态页错误。

**最终结果：**

- `fork()` 返回语义正确：父进程得到正 pid，子进程得到 0。
- `exit`、`badarg`、`forktest` 等 fork 相关测试通过，父子进程地址空间独立。

---

### 功能模块四：其余系统调用功能

**负责人：** 2411334-刘宇泽

代码中对应标记已按分工写为 `//lab5 function4 2411334`。

##### 模块功能描述

**需要实现/修改的函数：**

```c
int do_exit(int error_code);
int do_yield(void);
int do_kill(int pid);
```

**功能说明：**

- **该模块在整个系统中的作用**：完成用户进程的退出、主动让出 CPU 和终止指定进程，使进程生命周期与调度器、父进程等待和资源回收闭环。
- **需要处理的主要场景**：正常 exit、子进程退出唤醒父进程、僵尸态回收、主动 yield、kill 睡眠/运行中的目标进程、非法 pid。
- **与其他模块的交互关系**：依赖 `mm_count_dec/exit_mmap/put_pgdir/mm_destroy`、`remove_links`、`wakeup_proc`、`find_proc`、`schedule` 和 `do_wait`。

##### 最终提示词

````markdown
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
````

##### 实现迭代过程

本模块实现一次通过。定时器中断在 trap 返回路径设置 `need_resched`，使正在自旋的用户进程也能被调度，父进程的 `kill/wait` 得以继续执行。

**最终结果：**

- `exit`、`spin`、`badarg` 等测试通过；`do_exit` 能回收 mm 并转为 ZOMBIE，`do_yield` 能触发调度，`do_kill` 能让目标进程进入退出路径。

---

### 扩展练习Challenge

**负责人：** 2411334-刘宇泽

#### 1. 实现 COW 机制

**最终提示词：**

````markdown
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
````

**设计目标：** fork 时父进程不为每个用户页立即复制物理页，而是让父子进程暂时共享原来的物理页，并把可写页设置为只读；当任意一方写入时，通过页错误为该进程复制一份私有页面，从而既减少 fork 的即时内存开销，又保持进程地址空间隔离。

**实现位置与关键逻辑：**

1. `kern/mm/mmu.h` 增加软件标志位 `PTE_COW`，用于标记“当前页是共享的 COW 页”。该位位于 RISC-V PTE 的软件保留区域，不改变硬件权限语义。
2. `dup_mmap()` 复制 VMA 时调用 `copy_range(..., share=1)`。`copy_range()` 对可写页清除 `PTE_W`、设置 `PTE_COW`，让父进程和子进程的 PTE 都指向同一物理页，并通过 `page_insert()` 增加页引用计数；只读页直接共享为只读映射。
3. 用户写入 COW 页时触发 `CAUSE_STORE_PAGE_FAULT`。`trap.c` 在用户态页错误路径中先调用 `do_pgfault()`，成功则返回原指令重试；失败才沿用原有的进程退出路径。
4. `do_pgfault()` 检查目标 PTE 是否带 `PTE_COW`。若是，则分配一个新物理页，复制旧页内容，再用可写权限重新安装 PTE；旧页引用计数减 1，归零时释放。这样只有真正发生写入的页才被复制。

**COW 状态转换：**

| 状态 | 触发事件 | 处理动作 | 结果 |
|------|----------|----------|------|
| 私有可写页，`W=1, COW=0`，引用计数为 1 | `fork()` | 父子 PTE 清 `W`、置 `COW`，共享原页 | 进入“共享 COW”状态，引用计数至少为 2 |
| 共享 COW 页，`W=0, COW=1` | 读访问 | 不复制，直接读取共享页 | 仍为共享 COW 状态 |
| 共享 COW 页，`W=0, COW=1` | 写访问触发 store page fault | 分配新页并复制内容；本进程 PTE 恢复 `W=1`、清 `COW`；旧页引用计数减 1 | 本进程进入“私有可写”状态，其他进程仍保持共享 COW |
| 私有可写页，`W=1, COW=0` | 再次 `fork()` | 重复第一次转换 | 重新进入共享 COW 状态 |
| 任意映射页 | 进程退出 | 撤销映射并减少物理页引用计数 | 最后一个引用消失时释放物理页 |

**测试用例：**

新增 `user/cowtest.c`，用全局变量验证父子进程的数据隔离，并额外让父进程写回，覆盖父进程侧的 COW 路径：

```c
volatile int cow_value = 0x12345678;

if ((pid = fork()) == 0) {
    cow_value = 0xdeadbeef;
    exit(0);
}
assert(waitpid(pid, &code) == 0 && code == 0);
assert(cow_value == 0x12345678);
cow_value = parent_value + 1;
assert(cow_value == parent_value + 1);
```

在 WSL 的 `lab5` 目录执行：

```bash
make build-cowtest
timeout 20s qemu-system-riscv64 -machine virt -nographic \
  -bios default -device loader,file=bin/ucore.img,addr=0x80200000
```

实际运行截图如下：

![COW 测试通过](images/cowtest.png)

**测试结果分析：**

- `kernel_execve: pid = 2, name = "cowtest".` 说明 COW 测试程序被正确装入并进入用户态。
- 子进程修改后输出 `cowtest: child value = 0xdeadbeef`，父进程重新读取仍然是 `0x12345678`，说明子进程写时复制没有污染父进程地址空间。
- `cowtest: parent write ok.` 说明父进程后续写入也会触发 COW 复制并恢复写权限。
- `cowtest pass.` 和 `init check memory pass.` 说明测试断言、进程退出、等待回收和页表状态都正常。
- 加入 COW 后重新运行基础 `make grade`，仍为 `Total Score: 130/130`，说明 COW 没有破坏原有用户程序、系统调用和进程管理功能。

#### 2. 说明该用户程序是何时被预先加载到内存中的？与我们常用操作系统的加载有何区别，原因是什么？

本实验中的用户程序不是运行时从磁盘文件系统读取的。构建阶段会先把 `user/*.c` 编译、链接成 `obj/__user_*.out`，然后通过链接器的 `--format=binary` 把用户程序镜像作为二进制段嵌入内核镜像，并生成 `_binary_obj___user_*_out_start` 和 `_binary_obj___user_*_out_size` 一类符号。运行阶段 `user_main()` 通过 `KERNEL_EXECVE`/`KERNEL_EXECVE2` 选择目标程序，`kernel_execve()` 调用 `do_execve()`，最终由 `load_icode()` 解析 ELF、建立用户页表、复制代码/数据段、创建用户栈并设置 trapframe，随后通过 `forkrets -> __trapret -> sret` 第一次进入用户态。

因此，“预先加载”指的是**用户程序二进制在构建时被嵌入内核镜像**；真正的用户地址空间映射和程序段复制发生在 `do_execve/load_icode` 执行时，而不是在 QEMU 启动时直接复制到用户页。

与常用操作系统的区别主要有三点：

- 常用系统通常从 ext4 等文件系统读取可执行文件；本实验没有把文件系统接入 `exec` 路径，用户程序直接嵌入内核镜像。
- 常用系统通常采用按需分页、动态链接和独立的用户可执行文件映射；本实验为了简化，使用静态链接、固定地址的用户程序，并在 `load_icode` 中主动建立页表和复制段。
- 常用系统的 `exec` 需要处理文件描述符、参数、权限和路径解析；本实验的 `kernel_execve` 只负责从内存中的二进制镜像切换到用户态。

这样设计的原因是 lab5 的重点是系统调用、用户态/内核态切换和进程管理，而不是文件系统。把用户程序嵌入内核镜像可以避免依赖磁盘和文件系统，让启动链路更短、更容易验证；文件系统和更完整的程序加载机制留到后续实验。

---

### 分支任务：调试系统调用以及返回

#### 1. 调试目标

本分支任务要观察一条完整的用户态系统调用往返：用户程序执行 `ecall` 从 U 态进入 S 态，ucore 处理完系统调用后执行 `sret` 回到 U 态。除了观察 ucore 的寄存器变化，还要观察 QEMU 作为模拟器是如何用软件实现 `ecall` 和 `sret` 的。

观测点选两个必经之路：

- `user/libs/syscall.c` 内联汇编里的 `ecall`：所有用户系统调用的统一入口。
- `kern/trap/trapentry.S` 的 `__trapret` 里的 `sret`：所有 trap 返回用户态的统一出口。

整体思路是：先用 guest gdb 把程序精确停在 `ecall` 和 `sret` 前，再用 host gdb 在 QEMU 对应的 C 函数上打断点，观察模拟器内部的状态变化。

#### 2. 双重 GDB 的环境与分工

调试使用三个终端：

- 终端 1：运行 QEMU，命令是 `make debug`，带 `-s -S`，启动后停在复位入口，等待 gdb 连接。
- 终端 2：host gdb，调试 QEMU 本体，观察 `riscv_cpu_do_interrupt` 和 `helper_sret`。
- 终端 3：guest gdb，调试 ucore 和用户程序，观察 `ecall`、`sret` 前后的寄存器。

QEMU 必须使用带调试符号的版本：

```text
/opt/riscv/qemu-4.1.1/riscv64-softmmu/qemu-system-riscv64
```

`/usr/local/bin/qemu-system-riscv64` 是 stripped 的，host gdb 看不到函数名和源码行。为了让 `make debug` 直接可用，在 `Makefile` 中把默认 QEMU 改为优先使用调试版，并保留回退：

```make
ifndef QEMU
QEMU_DEBUG := /opt/riscv/qemu-4.1.1/riscv64-softmmu/qemu-system-riscv64
ifneq ($(wildcard $(QEMU_DEBUG)),)
QEMU := $(QEMU_DEBUG)
else
QEMU := qemu-system-riscv64
endif
endif
```

host gdb attach QEMU 需要 ptrace 权限，WSL 默认 `ptrace_scope=1`，调试前临时设置：

```bash
sudo sysctl -w kernel.yama.ptrace_scope=0
```

终端 2 的启动方式：

```bash
PID=$(pgrep -f 'qemu-system-riscv64 -machine' | head -1)
gdb /opt/riscv/qemu-4.1.1/riscv64-softmmu/qemu-system-riscv64 -p $PID
```

在 host gdb 中先执行 `handle SIGPIPE nostop noprint`，避免 guest gdb 断开或重连时 SIGPIPE 打断 host gdb。然后设置 QEMU 侧断点并继续：

```gdb
b riscv_cpu_do_interrupt
b helper_sret
continue
```

终端 3 连接 ucore：

```bash
cd /home/liuyuze/LAB/lab5
make gdb
```

本次运行的是默认的 `hello`，因此加载 hello 的用户符号：

```gdb
add-symbol-file obj/__user_hello.out
b user/libs/syscall.c:19
continue
```

`make debug` 不带 `TEST` 时，`user_main` 走 `KERNEL_EXECVE(hello)`，所以必须用 `__user_hello.out`。如果换成 `make build-exit`，则要加载 `obj/__user_exit.out`，其 `ecall` 地址是 `0x800104`，机制完全相同。

#### 3. ecall 的调试过程

`b user/libs/syscall.c:19` 按源码行下断点，GDB 实际停在 `0x800096`，是内联汇编的第一条 `ld a0, 8(sp)`，不是 `ecall`。从反汇编可以看到，`ecall` 在 `0x8000a2`，中间隔着 6 条 2 字节压缩指令，负责把 `a0` 到 `a5` 装进寄存器，所以执行 `si 6` 到达 `ecall`：

![在 syscall 内联汇编中定位 ecall](images/gdb-ecall-stop.png)

此时是 ecall 执行前的 U 态现场：`pc=0x8000a2`，`a0=0x1e`（30，`SYS_putc`），`a1=0x48`（字符 `'H'`），`sp=0x7fffffe60`：

![ecall 前的用户态寄存器](images/gdb-ecall-regs.png)

随后在 host gdb 中让 guest 执行 `si`，QEMU 收到异常，`cs->exception_index=0x8`，调用栈进入 `riscv_cpu_do_interrupt`：

![QEMU 收到用户态 ecall](images/gdb-exception-index.png)

在 `cpu_helper.c:543` 附近可以看到 trap 之前的 `env->priv=0`、`env->pc=0x8000a2`、`env->stvec=0xffffffffc0200e44`。继续执行到 `env->sepc = env->pc` 之后，`sepc` 从旧的 `0x800020` 变成 `0x8000a2`，而 `pc` 还停在 ecall 地址：

![QEMU 把 ecall 地址写入 sepc](images/gdb-sepc-after.png)

再执行 `env->pc = stvec` 和 `riscv_cpu_set_mode(env, PRV_S)`，`pc` 变成 `__alltraps`，`priv` 从 0 变成 1：

![pc 跳到 __alltraps，特权级切到 S](images/gdb-ecall-done.png)

guest 侧继续运行到 `trap(tf)` 时，trapframe 已由 `SAVE_ALL` 建立在 `0xffffffffc04bbee0`。其中 `tf+0x50=0x1e`、`tf+0x58=0x48`、`tf+0x60=0x800858`、`tf+0x108=0x8000a2`，说明用户态的 a0、a1、a2 和 epc 都被原样保存：

![SAVE_ALL 建立的 trapframe](images/gdb-trapframe.png)

#### 4. sret 的调试过程

ecall 部分观察完后，在 guest gdb 中直接停在 `__trapret` 的 `sret` 前：

```gdb
b *0xffffffffc0200f0a
continue
```

`sret` 的地址来自 `objdump -d bin/kernel` 中 `<__trapret>` 的最后一条指令，也可以用 `b *(__trapret+0x56)`。sret 前的状态是：`pc=0xffffffffc0200f0a`、`sp` 已恢复到用户栈、`a0=0`、`sepc=0x8000a6`、`sstatus=0x800000000046020`（SPP=0，SPIE=1），`scause=0x8` 确认这是 ecall 的返回：

![sret 执行前的 guest 状态](images/gdb-sret-stop.png)

在 host gdb 中，`sret` 触发 `helper_sret`。入口处 `env->priv=1`、`env->sepc=0x8000a6`、`env->pc=0xffffffffc0200f0a`、`env->mstatus=0x800000000046020`：

![QEMU 的 helper_sret 入口](images/gdb-helper-sret.png)

执行 `finish` 跑完 `helper_sret` 后，`env->priv=0`，`env->mstatus=0x800000000046002`，也就是 SIE 从 0 变 1、SPIE 从 1 变 0、SPP 保持 0；返回值是 `0x8000a6`：

![helper_sret 完成后切回 U 态](images/gdb-sret-finish.png)

让 QEMU 继续后，guest 的 `si` 完成，`pc` 回到 `0x8000a6`，也就是 ecall 后面的 `sd a0, 28(sp)`；`a0=0`，用户栈指针恢复：

![sret 返回用户态，a0 带回返回值](images/gdb-return.png)

#### 5. QEMU 源码关键流程

##### 5.1 ecall 的翻译与 trap 注入

RISC-V 的 `ecall` 和 `sret` 在 `target/riscv/insn32.decode` 中定义：

```text
ecall      000000000000     00000 000 00000 1110011
sret       0001000    00010 00000 000 00000 1110011
```

QEMU 在翻译阶段把 `ecall` 交给 `trans_ecall`（`target/riscv/insn_trans/trans_privileged.inc.c`）：

```c
static bool trans_ecall(DisasContext *ctx, arg_ecall *a)
{
    /* always generates U-level ECALL, fixed in do_interrupt handler */
    generate_exception(ctx, RISCV_EXCP_U_ECALL);
    exit_tb(ctx); /* no chaining */
    ctx->base.is_jmp = DISAS_NORETURN;
    return true;
}
```

`generate_exception` 在 `target/riscv/translate.c`：

```c
static void generate_exception(DisasContext *ctx, int excp)
{
    tcg_gen_movi_tl(cpu_pc, ctx->base.pc_next);
    TCGv_i32 helper_tmp = tcg_const_i32(excp);
    gen_helper_raise_exception(cpu_env, helper_tmp);
    tcg_temp_free_i32(helper_tmp);
    ctx->base.is_jmp = DISAS_NORETURN;
}
```

这里先把 `cpu_pc` 设成 `ctx->base.pc_next`。在 `riscv_tr_translate_insn` 中，`pc_next` 在 `decode_opc` 之后才更新，所以翻译 ecall 时它仍是 ecall 本身的地址，这正是 `sepc` 能记录 `0x8000a2` 的原因。随后 `helper_raise_exception` 把异常编号 8 交给 CPU loop，`riscv_cpu_do_interrupt`（`target/riscv/cpu_helper.c`）完成 trap 注入：

```c
env->mstatus = s;
env->scause = cause | ((target_ulong)async << (TARGET_LONG_BITS - 1));
env->sepc = env->pc;
env->sbadaddr = tval;
env->pc = (env->stvec >> 2 << 2) +
    ((async && (env->stvec & 3) == 1) ? cause * 4 : 0);
riscv_cpu_set_mode(env, PRV_S);
```

其中 `env->priv` 在进入 S 模式分支前是 0，`env->pc` 是 `0x8000a2`，`env->stvec` 是 ucore 的 `__alltraps`。执行完这段后，`sepc=0x8000a2`、`pc=__alltraps`、`priv=1`，与调试观察到的值一一对应。ucore 的 `exception_handler` 之后把 `tf->epc` 加 4，是为了让 `sret` 回到 ecall 后面那条指令。

##### 5.2 sret 的翻译与返回

`trans_sret` 同样在 `trans_privileged.inc.c`：

```c
static bool trans_sret(DisasContext *ctx, arg_sret *a)
{
    tcg_gen_movi_tl(cpu_pc, ctx->base.pc_next);
    if (has_ext(ctx, RVS)) {
        gen_helper_sret(cpu_pc, cpu_env, cpu_pc);
        exit_tb(ctx); /* no chaining */
        ctx->base.is_jmp = DISAS_NORETURN;
    } else {
        return false;
    }
    return true;
}
```

`gen_helper_sret` 调用 `helper_sret`（`target/riscv/op_helper.c`）：

```c
target_ulong helper_sret(CPURISCVState *env, target_ulong cpu_pc_deb)
{
    ...
    target_ulong retpc = env->sepc;
    ...
    target_ulong mstatus = env->mstatus;
    target_ulong prev_priv = get_field(mstatus, MSTATUS_SPP);
    mstatus = set_field(mstatus, MSTATUS_SIE,
        get_field(mstatus, MSTATUS_SPIE));
    mstatus = set_field(mstatus, MSTATUS_SPIE, 0);
    mstatus = set_field(mstatus, MSTATUS_SPP, PRV_U);
    riscv_cpu_set_mode(env, prev_priv);
    env->mstatus = mstatus;
    return retpc;
}
```

`helper_sret` 从 `sepc` 取返回地址，按 `SPP` 选择目标特权级，把 `SIE` 设为原来的 `SPIE`，清 `SPIE`，把 `SPP` 复位成 U，最后调用 `riscv_cpu_set_mode`（`target/riscv/cpu_helper.c`）：

```c
void riscv_cpu_set_mode(CPURISCVState *env, target_ulong newpriv)
{
    ...
    /* tlb_flush is unnecessary as mode is contained in mmu_idx */
    env->priv = newpriv;
    ...
}
```

返回值 `retpc=0x8000a6` 通过 `gen_helper_sret(cpu_pc, ...)` 写回 `cpu_pc`，TB 结束后下一个 TB 在 U 态重新翻译。这解释了调试中看到的 `priv` 从 1 变 0、`mstatus` 从 `0x...46020` 变 `0x...46002`、返回值 `0x8000a6`。

##### 5.3 TCG Translation 的理解

QEMU 不是逐条解释 guest 指令，而是用 TCG 把 guest 的基本块（Translation Block，TB）翻译成宿主机的中间代码，再执行。`ecall` 和 `sret` 都会终止当前 TB：

- `ecall` 的翻译结果是“把 ecall 地址写入 `cpu_pc`，调用 `raise_exception(8)`，结束 TB”。执行时 CPU 退出 TB，进入 `riscv_cpu_do_interrupt` 处理 trap。
- `sret` 的翻译结果是“调用 `helper_sret`，把返回值写入 `cpu_pc`，结束 TB”。执行时 `helper_sret` 改完 `priv` 和 `mstatus`，下一个 TB 在新特权级下翻译。

特权级是 TB flags / `mmu_idx` 的一部分，U 态和 S 态使用不同的 TB 和地址翻译上下文，所以 `riscv_cpu_set_mode` 不需要额外 `tlb_flush`，模式已经体现在 `mmu_idx` 里。lab2 的双重 GDB 观察的是地址翻译和页表遍历，本次观察的是特权级切换和 CSR 更新，两者都是 QEMU 用软件模拟硬件的不同侧面。



#### 7. 调试结论

本次调试完整观察了用户态系统调用的往返过程：

| 阶段 | pc / sepc | 特权级 | 关键值 |
|---|---|---|---|
| ecall 前 | pc=0x8000a2，sepc=0x800020（旧值） | U（0） | a0=30，a1='H'，sp=0x7fffffe60 |
| QEMU 收到 ecall | sepc=0x8000a2 | U→S | exception_index=8，pc 跳到 __alltraps |
| SAVE_ALL 之后 | tf 内 epc=0x8000a2 | S（1） | a0=0x1e，a1=0x48，cause=8 |
| sret 前 | pc=sret，sepc=0x8000a6 | S（1） | SPP=0，SPIE=1，a0=0 |
| sret 后 | pc=0x8000a6 | S→U | SIE=1，SPIE=0，a0=0 带回用户态 |

由此可以确认：

- `ecall` 由 QEMU 翻译成异常注入，`riscv_cpu_do_interrupt` 保存 `sepc`、设置 `scause`、跳到 `stvec` 并把特权级提升到 S。
- `sret` 由 `helper_sret` 实现，按 `sepc` 返回、按 `SPP` 恢复特权级、按 `SPIE` 恢复中断使能。
- ucore 的 `SAVE_ALL`/`RESTORE_ALL` 与 QEMU 的 CSR 更新配合，完成了用户态和内核态之间的完整上下文切换。
- 系统调用的返回值通过 trapframe 的 `a0` 槽位带回用户态，`sret` 后用户程序在 `0x8000a6` 继续执行，`a0=0`。

---

## 五、测试与验证

### 编译与运行

- `make` 编译并链接成功，输出 `ld bin/kernel`。
- `make qemu` 实际启动后输出 `Hello world!!.`、`I am process 2.`、`hello pass.`、`all user-mode processes have quit.` 和 `init check memory pass.`。

![make qemu 运行结果](images/qemu.png)

**结果分析：**

- OpenSBI 和 DTB 初始化正常，检测到 128 MB 物理内存。
- `check_alloc_page()`、`check_pgdir()`、`check_boot_pgdir()`、`kmalloc_init()`、`check_vma_struct()` 和 `check_vmm()` 全部成功，说明物理页管理、页表、kmalloc 和 VMM 初始化正常。
- `kernel_execve: pid = 2, name = "hello".`、`Hello world!!.` 和 `hello pass.` 表明第一个用户程序已经成功装载并进入 U 态执行。
- `all user-mode processes have quit.` 和 `init check memory pass.` 表明用户进程被父进程 `init_main` 正确等待和回收；后续 `100 ticks` 说明定时器中断持续工作。

### 自动评分

- `make grade` 实际运行结果为 `badsegment` 到 `forktest` 全部 `check result/output OK`，最终 `Total Score: 130/130`。

![make grade 评分结果](images/grade.png)

**结果分析：**

- `badsegment`、`divzero`、`softint`、`faultread`、`faultreadkernel` 覆盖异常和用户态错误路径。
- `hello`、`testbss`、`pgdir`、`yield` 覆盖用户程序装载、BSS、页表查看和主动让出 CPU。
- `badarg`、`exit`、`spin`、`forktest` 覆盖非法参数、进程退出、杀死自旋进程和大量 fork/wait。
- 所有检查均为 `OK`，最终 `Total Score: 130/130`，说明系统调用、进程复制、进程控制和调度链路协同正常。

---

## 六、实验总结与收获

### 对操作系统的理解

| 本实验知识点 | 对应 OS 原理 | 关系与差异 |
|--------------|--------------|------------|
| `ecall/sret`、trapframe、系统调用分发 | 用户态/内核态切换、系统调用 | 本实验用统一异常入口和寄存器传参；没有完整的 POSIX 系统调用集合。 |
| ELF 装载、用户栈、VMA、页表 | 程序装载、虚拟地址空间 | 本实验程序预先链接并嵌入内核镜像，装载路径简化，未实现磁盘文件系统和动态链接。 |
| `fork/copy_mm/dup_mmap/copy_range` | 进程复制、地址空间隔离 | 基础 fork 使用页复制；扩展练习加入 `PTE_COW`、共享只读页和 `do_pgfault` 写时复制，未实现完整的按需分页和页面置换。 |
| `exit/yield/kill/wait`、僵尸态、父子关系 | 进程生命周期、调度与同步 | 本实验使用简单的睡眠/唤醒和 FIFO 调度，未覆盖优先级、多核和复杂等待队列。 |
| `ecall/sret` 的双重 GDB 调试 | 特权级切换、系统调用、TCG 翻译 | 用 guest gdb 观察 ucore 的 `pc/sp/a0`，用 host gdb 观察 QEMU 的 `env->priv/sepc/mstatus`，理解模拟器如何用软件实现硬件 trap。 |

**OS 原理中重要但本实验未覆盖或只做了简化的知识点：**

- 用户程序从磁盘文件系统加载、动态链接和完整的 `exec` 参数传递。
- 完整的按需分页和页面置换；本实验只在 COW 写故障路径上实现了缺页复制。
- 多核调度、优先级、时间片、阻塞队列和更完整的同步原语。
- 文件描述符、I/O 系统调用和进程间通信。

