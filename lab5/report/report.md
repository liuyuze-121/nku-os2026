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

**OS 原理中重要但本实验未覆盖或只做了简化的知识点：**

- 用户程序从磁盘文件系统加载、动态链接和完整的 `exec` 参数传递。
- 完整的按需分页和页面置换；本实验只在 COW 写故障路径上实现了缺页复制。
- 多核调度、优先级、时间片、阻塞队列和更完整的同步原语。
- 文件描述符、I/O 系统调用和进程间通信。

