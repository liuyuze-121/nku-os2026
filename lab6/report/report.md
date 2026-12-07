# 操作系统实验报告

## 实验基本信息

| 项目 | 内容 |
|------|------|
| **实验名称** | Lab 6: 进程调度 |
| **小组成员** | 2411334-刘宇泽、2410818-李子熹、2411951-赵雨涵 |

### 小组分工

| 成员 | 负责的模块 |
|------|------------|
| 2411334-刘宇泽 | 功能模块一、功能模块二（Round-Robin）、Challenge 1（FIFO）、Challenge 2（CFS）、理解题中的调度流程与算法切换分析 |
| 2410818-李子熹 | 功能模块三（Stride Scheduling） |
| 2411951-赵雨涵 | 理解题整理、测试与验证、报告整理 |

---

## 一、实验目的

本实验的主要目的是：

1. 理解操作系统调度管理机制，理解“调度框架”和“调度策略”为什么要分开。
2. 熟悉 ucore 的调度器框架，掌握 `struct sched_class`、`struct run_queue` 和 `schedule()` 的组织方式。
3. 实现缺省的 Round-Robin 调度算法，理解时间片轮转、进程入队出队和 `need_resched` 的配合。
4. 基于同一套调度框架实现 Stride Scheduling，理解 stride、priority 和斜堆优先队列如何按比例分配 CPU 时间。
5. 通过 `priority` 用户程序观察不同优先级进程获得的 CPU 时间比例，并用 `make grade` 验证两种调度器。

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

- **核心主题**：在 lab5 进程管理的基础上加入处理器调度，把“选择哪个进程运行”从固定的 FIFO 逻辑改造成可替换的调度框架。
- **解决的问题**：多个进程同时处于 `PROC_RUNNABLE` 时按什么策略选择下一个进程；一个进程用完时间片后如何让出 CPU；如何让 RR、Stride 等不同算法共用同一套入队、出队、选择和时钟节拍接口。
- **执行链**：`kern_init -> sched_init -> proc_init -> wakeup_proc -> schedule -> sched_class_pick_next -> proc_run -> switch_to`；时钟侧则是 `IRQ_S_TIMER -> interrupt_handler -> sched_class_proc_tick -> need_resched -> schedule`。

### 3.2 功能的逐步实现

1. **先准备调度框架**：在 PCB 中增加 `rq`、`run_link`、`time_slice`、`lab6_run_pool`、`lab6_stride` 和 `lab6_priority`，让新建进程进入调度框架前有确定的初始状态。
2. **再把时钟节拍接到调度类**：时钟中断只负责计数、重装下一次时钟，并把节拍交给 `sched_class_proc_tick(current)`，由具体调度算法决定是否设置 `need_resched`。
3. **然后实现通用调度流程**：`schedule()` 在当前进程仍可运行时重新入队，调用 `pick_next` 选出下一个进程，出队后通过 `proc_run` 完成页表和上下文切换。
4. **接着实现 RR**：运行队列用普通双向链表，队首选择，时间片耗尽后轮转，保证每个可运行进程都能得到 CPU。
5. **最后实现 Stride**：运行队列用斜堆，按 `lab6_stride` 选最小者，并按 `BIG_STRIDE / priority` 增加 stride，使长期 CPU 时间与优先级成正比。
6. **验证闭环**：先 `make`，再用 `make grade` 跑 RR、Stride 单元测试，最后用 `priority` 程序观察不同优先级的 `acc` 和 `sched result`。

---

## 四、实验内容与实现

### 功能模块一：调度器框架准备、代码更新与理解

**负责人：** 2411334-刘宇泽

代码中对应位置已按分工完成，并在 `proc.c` 的 `// Lab6：调度器字段初始化`、`trap.c` 的 `// Lab6：时间片由当前调度类处理` 和 `sched.c` 的 `schedule()` 处保留了说明性注释。

##### 模块功能描述

**需要实现/修改的函数：**

```c
static struct proc_struct *alloc_proc(void);
void interrupt_handler(struct trapframe *tf);
void sched_init(void);
void schedule(void);
```

**功能说明：**

- **该模块在整个系统中的作用**：给调度器准备 PCB 状态，把时钟节拍从硬件中断转发给调度类，并提供“入队—选择—出队—切换”的通用调度流程。RR 和 Stride 只实现自己的队列和选择规则，不重复写这套流程。
- **需要处理的主要场景**：新建进程首次进入调度框架、时钟中断到来、当前进程仍需继续运行、当前进程睡眠或退出、运行队列为空、启动早期 `current` 尚不存在。
- **与其他模块的交互关系**：`alloc_proc` 依赖 `struct proc_struct` 的新增字段；`interrupt_handler` 依赖 `clock_set_next_event` 和 `sched_class_proc_tick`；`schedule` 依赖 `sched_class_enqueue/dequeue/pick_next`、`proc_run` 和 `idleproc`；具体策略由 `default_sched.c` 和 `default_sched_stride.c` 提供。

##### 最终提示词

````markdown
## 功能模块一：调度器框架准备、代码更新与理解

[PROMPT]
**任务**：修改 `kern/process/proc.c`、`kern/trap/trap.c` 和 `kern/schedule/sched.c`，补全 Lab 6 的框架准备区域，实现 `alloc_proc` 的调度字段初始化、时钟中断到调度类的节拍转发，以及通用 `sched_init` 和 `schedule`。完成后 RR 或 Stride 调度器都能通过 `struct sched_class` 接入框架并正常被时钟驱动。

**操作要求**：必须在项目中修改真实文件，保留 Lab 2 至 Lab 5 已经完成的 PCB、中断、进程切换和系统调用代码，只在 Lab 6 标记附近补充调度相关逻辑。时钟中断只能把节拍转给 `sched_class_proc_tick()`，不能把某一种调度算法写死在中断处理里。允许增加本模块的 `static` 辅助函数，不改变公开接口。

**输出要求**：直接进行文件操作。`make grade` 中 RR、Stride 两个调度器测试通过；`priority` 程序能观察到按优先级分配的 CPU 时间。

[RELY]
```c
struct sched_class {
    const char *name;
    void (*init)(struct run_queue *rq);
    void (*enqueue)(struct run_queue *rq, struct proc_struct *proc);
    void (*dequeue)(struct run_queue *rq, struct proc_struct *proc);
    struct proc_struct *(*pick_next)(struct run_queue *rq);
    void (*proc_tick)(struct run_queue *rq, struct proc_struct *proc);
};

struct run_queue {
    list_entry_t run_list;
    unsigned int proc_num;
    int max_time_slice;
    skew_heap_entry_t *lab6_run_pool;
};

struct proc_struct {
    // ... Lab 4/5 已有字段
    struct run_queue *rq;
    list_entry_t run_link;
    int time_slice;
    skew_heap_entry_t lab6_run_pool;
    uint32_t lab6_stride;
    uint32_t lab6_priority;
};

#define MAX_TIME_SLICE 5
#define IRQ_S_TIMER 5

void sched_class_proc_tick(struct proc_struct *proc);
void proc_run(struct proc_struct *proc);
extern struct proc_struct *current;
extern struct proc_struct *idleproc;
```

- `sched_class_proc_tick(proc)` 在 `proc != idleproc` 时调用当前调度类的 `proc_tick`，idleproc 则直接置 `need_resched = 1`。
- `sched_init()` 负责把 `sched_class` 绑定到具体算法、初始化全局 `run_queue` 并设置 `max_time_slice`。
- `schedule()` 在关中断状态下完成“当前进程重新入队、挑选下一个、出队、切换”的通用流程，不区分 RR 还是 Stride。
- `alloc_proc()` 中 `lab6_run_pool` 必须用 `skew_heap_init()` 初始化，`rq = NULL`、`time_slice = 0`、`lab6_stride = 0`、`lab6_priority = 0`，不能把未初始化的链表或斜堆节点交给调度器。

[GUARANTEE]
```c
static struct proc_struct *alloc_proc(void);
void interrupt_handler(struct trapframe *tf);
void sched_init(void);
void schedule(void);
```

允许在本模块内增加 `static` 辅助函数；不改变 `struct proc_struct`、`struct sched_class` 和 `struct run_queue` 的公开布局。

[SPECIFICATION]
## alloc_proc

**Pre-Condition**：`kmalloc()` 返回的 PCB 内存内容未定义。

**Post-Condition**：保留 Lab 4/5 对 `state/pid/pgdir/cptr/optr/yptr/wait_state/exit_code` 等字段的初始化；新增调度字段满足 `rq = NULL`、`run_link` 已初始化、`time_slice = 0`、`lab6_run_pool` 已初始化、`lab6_stride = 0`、`lab6_priority = 0`。本函数不把进程加入运行队列。

## interrupt_handler

**Pre-Condition**：`IRQ_S_TIMER` 时钟中断到达，`current` 可能为 `NULL`（启动早期）。

**Post-Condition**：`ticks` 递增，`clock_set_next_event()` 重新装载下一次时钟；`current != NULL` 时调用 `sched_class_proc_tick(current)`，由当前调度类消耗时间片或设置 `need_resched`；其他中断原因的处理保持不变。

## sched_init

**Post-Condition**：`timer_list` 被初始化；`sched_class` 指向选定的调度类；`rq->max_time_slice = MAX_TIME_SLICE`，并调用 `sched_class->init(rq)`；输出当前调度类名称。

## schedule

**Pre-Condition**：在关中断临界区内调用，`current` 指向正在运行的进程。

**Post-Condition**：清 `current->need_resched`；若 `current` 仍为 `PROC_RUNNABLE` 则重新入队；通过 `pick_next` 选出下一个进程并出队；队列为空时选择 `idleproc`；`next->runs++`；仅当 `next != current` 时调用 `proc_run(next)`。整个过程不能被中断打断。

**Requirements**：运行队列状态、`proc->rq`、`proc_num` 和 `need_resched` 必须一致；时钟中断和调度函数都不能把 RR 或 Stride 的具体规则写死。
````

##### 实现迭代过程

##### 第 1 次迭代

**现象与证据**：Lab 6 骨架只保留了 Lab 6 的调度标记，Lab 2 至 Lab 5 的物理内存、页表、进程和系统调用实现需要先补回，否则链接阶段会出现 `alloc_proc`、`load_icode`、`do_fork`、`syscall` 等符号缺失或行为不完整。

**原因分析**：这是上下文不完整，不是调度逻辑错误。Lab 6 的 `alloc_proc()` 要在 Lab 5 的 PCB 初始化基础上追加调度字段，`schedule()` 也要复用 Lab 4/5 的进程切换和睡眠唤醒语义。

**修改内容**：先按前序实验补回 `kern/mm`、`kern/process`、`kern/trap`、`kern/syscall` 的已有实现，再只在 Lab 6 标记附近添加调度字段和时钟转发。

**验证结果**：前序实验代码补齐后，内核可以正常编译和启动，`check_alloc_page()`、`check_pgdir()`、`check_vma_struct()` 和 `check_vmm()` 均通过。

##### 第 2 次迭代

**现象与证据**：`trap.c` 在加入 `sched_class_proc_tick(current)` 和 `current->flags` 相关逻辑后，编译提示 `current`、`PF_EXITING` 等符号未声明。

**原因分析**：`trap.c` 原来只包含 trap 相关的头文件，Lab 6 的中断路径开始直接访问进程控制块，缺少 `proc.h` 提供的声明。

**修改内容**：在 `kern/trap/trap.c` 增加 `#include <proc.h>`，保留原有中断分支和其他异常处理。

**验证结果**：重新 `make` 通过，时钟中断可以正常进入调度类。

##### 第 3 次迭代

**现象与证据**：评分构建定义了 `DEBUG_GRADE`，`print_ticks()` 在累计到 `TICK_NUM` 时会主动 `panic("EOT")`。原来的 `TICK_NUM` 很小，`priority` 程序运行约 2 秒、需要约 200 个 tick，输出会在 `sched result` 之前被 EOT 截断。

**原因分析**：这是评分阈值和测试运行时长的匹配问题，不是调度器本身出错。

**修改内容**：把 Lab 6 的 `TICK_NUM` 从 2 调整为 300，保证 `priority` 能完整打印 5 个子进程的 `acc` 和最终的 `sched result`。

**验证结果**：`priority` 完整运行，最后输出 `sched result`，`make grade` 仍为 `60/60`。

**最终结果：**

- `alloc_proc()` 能为新进程初始化 `rq`、`run_link`、`time_slice`、`lab6_run_pool`、`lab6_stride` 和 `lab6_priority`。
- `interrupt_handler()` 在 `IRQ_S_TIMER` 分支把节拍交给当前调度类，RR 和 Stride 都能获得 `proc_tick`。
- `schedule()` 与具体算法解耦，只通过 `sched_class` 的函数指针完成入队、选择和出队。

---

### 功能模块二：Round-Robin 调度算法

**负责人：** 2411334-刘宇泽

代码中对应实现位于 `kern/schedule/default_sched.c`，调度类名为 `RR_scheduler`。

##### 模块功能描述

**需要实现/修改的函数：**

```c
static void RR_init(struct run_queue *rq);
static void RR_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void RR_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *RR_pick_next(struct run_queue *rq);
static void RR_proc_tick(struct run_queue *rq, struct proc_struct *proc);
```

**功能说明：**

- **该模块在整个系统中的作用**：提供最基础的抢占式时间片轮转调度。所有 `PROC_RUNNABLE` 进程按入队顺序排成一个双向链表，每次取队首运行，时间片耗尽后重新排到队尾。
- **需要处理的主要场景**：空队列、首次入队、重复入队、正常出队、时间片为 0 或超过上限、时间片耗尽、idleproc 不参与 RR 队列。
- **与其他模块的交互关系**：依赖 `sched.c` 的 `sched_class_enqueue/dequeue/pick_next/proc_tick` 调度入口，依赖 `proc.h` 的 `run_link`、`rq`、`time_slice`、`need_resched` 字段，并通过 `default_sched_class` 接入框架。

##### 最终提示词

````markdown
## 功能模块二：Round-Robin 调度算法

[PROMPT]
**任务**：修改 `kern/schedule/default_sched.c`，补全 `//lab6 function2 YOUR CODE` 区域，实现完整的 Round-Robin 调度模块，包括运行队列初始化、进程入队、出队、选择下一个进程和时钟节拍处理，并定义 `default_sched_class` 接入统一调度框架。

**操作要求**：只修改 `default_sched.c` 的该区域，保留 `sched.c` 的框架代码和其他调度器。可增加本文件的 `static` 辅助函数；不改变 `struct sched_class`、`struct run_queue` 和 `struct proc_struct` 的公开接口。

**输出要求**：直接修改真实文件。`make grade` 的 `[Test RR Scheduler] PASS` 必须出现；调度类名必须为 `RR_scheduler`。

[RELY]
```c
struct sched_class {
    const char *name;
    void (*init)(struct run_queue *rq);
    void (*enqueue)(struct run_queue *rq, struct proc_struct *proc);
    void (*dequeue)(struct run_queue *rq, struct proc_struct *proc);
    struct proc_struct *(*pick_next)(struct run_queue *rq);
    void (*proc_tick)(struct run_queue *rq, struct proc_struct *proc);
};

struct run_queue {
    list_entry_t run_list;
    unsigned int proc_num;
    int max_time_slice;
    skew_heap_entry_t *lab6_run_pool;
};

#define MAX_TIME_SLICE 5
#define le2proc(le, member) to_struct((le), struct proc_struct, member)
```

- `run_list` 是 RR 的队首哨兵，入队用 `list_add_before(&(rq->run_list), &(proc->run_link))` 挂到队尾。
- `proc->run_link` 入队前必须为空，出队后必须用 `list_del_init()` 复位；`proc->rq` 记录进程当前所属运行队列。
- `time_slice` 为 0 或大于 `rq->max_time_slice` 时，入队要把时间片重置为 `max_time_slice`。
- `proc_tick` 在时间片减到 0 时设置 `proc->need_resched = 1`，由 trap 返回路径触发 `schedule()`。

[GUARANTEE]
```c
static void RR_init(struct run_queue *rq);
static void RR_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void RR_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *RR_pick_next(struct run_queue *rq);
static void RR_proc_tick(struct run_queue *rq, struct proc_struct *proc);
```

必须定义 `struct sched_class default_sched_class`，其 `name` 为 `"RR_scheduler"`，五个函数指针分别指向上述函数。允许本文件内 `static` 辅助函数；不改变公开接口。

[SPECIFICATION]
## RR_init

**Post-Condition**：`run_list` 初始化为空队列，`proc_num = 0`，`max_time_slice = MAX_TIME_SLICE`。

## RR_enqueue

**Pre-Condition**：`proc->run_link` 当前不在任何队列中。

**Post-Condition**：进程挂到 `run_list` 队尾，`time_slice` 按规则重置，`proc->rq = rq`，`proc_num` 加 1；同一进程不能重复入队。

## RR_dequeue

**Pre-Condition**：`proc` 当前在 `rq` 中。

**Post-Condition**：`run_link` 从队列摘除并复位，`proc->rq = NULL`，`proc_num` 减 1。

## RR_pick_next

**Post-Condition**：队列非空时返回队首进程，队列为空时返回 `NULL`；本函数不修改队列。

## RR_proc_tick

**Post-Condition**：`time_slice > 0` 时递减；减到 0 时置 `need_resched = 1`。

**Requirements**：`run_list`、`run_link`、`rq` 和 `proc_num` 必须始终一致；空队列、重复入队和空闲进程要安全处理。
````

##### 实现迭代过程

本模块实现一次通过。关键实现点是让 `run_link`、`proc->rq` 和 `rq->proc_num` 三者同步：

- `RR_enqueue` 先用 `assert(list_empty(&(proc->run_link)))` 拒绝重复入队，再用 `list_add_before()` 挂到队尾；时间片无效时重置为 `MAX_TIME_SLICE`。
- `RR_dequeue` 先用 `assert(!list_empty(&(proc->run_link)) && proc->rq == rq)` 确认进程确实属于该队列，再用 `list_del_init()` 摘除并复位。
- `RR_pick_next` 只读队首，不修改队列；真正的出队由 `schedule()` 在选中后调用 `RR_dequeue` 完成。
- `RR_proc_tick` 只更新时间片和 `need_resched`，不直接调用 `schedule()`，保证切换发生在 trap 返回路径上。

**最终结果：**

- `default_sched_class.name` 为 `"RR_scheduler"`，五个接口齐全。
- `test_lab6_rr_scheduler()` 对初始化、入队、选择、时间片递减、出队和 `proc_num` 的断言全部通过，输出 `[Test RR Scheduler] PASS`。

---

### 功能模块三：Stride Scheduling 调度算法

**负责人：** 2410818-李子熹

代码中对应实现位于 `kern/schedule/default_sched_stride.c`，调度类名为 `stride_scheduler`。

##### 模块功能描述

**需要实现/修改的函数：**

```c
static int proc_stride_comp_f(void *a, void *b);
static void stride_init(struct run_queue *rq);
static void stride_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void stride_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *stride_pick_next(struct run_queue *rq);
static void stride_proc_tick(struct run_queue *rq, struct proc_struct *proc);
```

**功能说明：**

- **该模块在整个系统中的作用**：按优先级比例分配 CPU 时间。每个进程维护一个累计 stride，调度器每次选择 stride 最小的进程运行，运行后按 `BIG_STRIDE / priority` 增加它的 stride，从而让高优先级进程增长得更慢、更频繁地被选中。
- **需要处理的主要场景**：空堆、重复入队、正常出队、优先级为 0、无符号 stride 溢出、时间片耗尽、运行队列状态同步。
- **与其他模块的交互关系**：依赖 `skew_heap_insert/remove` 维护斜堆，依赖 `lab6_run_pool` 作为堆节点、`lab6_stride` 作为排序关键字、`lab6_priority` 作为步长因子，并通过 `stride_sched_class` 接入 `sched.c` 的通用框架。

##### 最终提示词

````markdown
## 功能模块三：Stride Scheduling 调度算法

[PROMPT]
**任务**：修改 `kern/schedule/default_sched_stride.c`，补全 `//lab6 function3 YOUR CODE` 区域，实现完整的 Stride 调度模块：用斜堆按 `lab6_stride` 组织可运行进程，按优先级计算步长，并在 `sched_init()` 中把当前调度类切换为 `stride_sched_class`。

**操作要求**：只修改 Stride 模块和 `sched_init()` 的调度类绑定，保留 RR 实现。允许增加本文件的 `static` 辅助函数和内部宏；不改变 `struct sched_class`、`struct run_queue`、`struct proc_struct` 的公开接口。

**输出要求**：直接修改真实文件。`make grade` 的 `[Test Stride Scheduler] PASS` 必须出现；`priority` 运行结果的 `sched result` 应随优先级递增。

[RELY]
```c
#define BIG_STRIDE 0x7FFFFFFF
#define MAX_TIME_SLICE 5

struct run_queue {
    list_entry_t run_list;
    unsigned int proc_num;
    int max_time_slice;
    skew_heap_entry_t *lab6_run_pool;
};

struct proc_struct {
    // ...
    skew_heap_entry_t lab6_run_pool;
    uint32_t lab6_stride;
    uint32_t lab6_priority;
    int time_slice;
    volatile bool need_resched;
};

skew_heap_entry_t *skew_heap_insert(skew_heap_entry_t *a, skew_heap_entry_t *b,
                                    skew_heap_comp comp);
skew_heap_entry_t *skew_heap_remove(skew_heap_entry_t *a, skew_heap_entry_t *b,
                                    skew_heap_comp comp);
```

- `lab6_run_pool` 是进程在斜堆中的节点，`rq->lab6_run_pool` 是堆顶。
- `lab6_stride` 是累计步数，`lab6_priority` 越大，单次增加的 stride 越小，获得 CPU 的比例越高。
- stride 是无符号 32 位数，比较两个 stride 时必须用 `int32_t` 差值判断回绕前后的相对顺序。
- `le2proc(rq->lab6_run_pool, lab6_run_pool)` 取堆顶进程；`skew_heap_init()` 初始化节点。

[GUARANTEE]
```c
static int proc_stride_comp_f(void *a, void *b);
static void stride_init(struct run_queue *rq);
static void stride_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void stride_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *stride_pick_next(struct run_queue *rq);
static void stride_proc_tick(struct run_queue *rq, struct proc_struct *proc);
```

必须定义 `struct sched_class stride_sched_class`，其 `name` 为 `"stride_scheduler"`；并在 `sched_init()` 中选择 `stride_sched_class`。允许本文件内 `static` 辅助函数和内部宏。

[SPECIFICATION]
## proc_stride_comp_f

**Post-Condition**：以 `lab6_stride` 为关键字比较两个进程，返回负数、0 或正数表示先后顺序；比较使用 `int32_t` 差值，保证无符号回绕后仍能正确判断。

## stride_init

**Post-Condition**：`lab6_run_pool = NULL`，`proc_num = 0`，`max_time_slice = MAX_TIME_SLICE`。

## stride_enqueue

**Pre-Condition**：`proc->rq == NULL`，`lab6_run_pool` 已初始化。

**Post-Condition**：进程插入斜堆，`time_slice` 按规则重置，`proc->rq = rq`，`proc_num` 加 1。

## stride_dequeue

**Pre-Condition**：`proc->rq == rq`，进程在斜堆中。

**Post-Condition**：从斜堆删除，`proc->rq = NULL`，`proc_num` 减 1。

## stride_pick_next

**Post-Condition**：堆空返回 `NULL`；否则返回堆顶 stride 最小的进程，并按 `BIG_STRIDE / lab6_priority` 增加其 `lab6_stride`；`lab6_priority == 0` 时按 `BIG_STRIDE` 处理，避免除零。

## stride_proc_tick

**Post-Condition**：`time_slice > 0` 时递减；减到 0 时置 `need_resched = 1`。

**Requirements**：斜堆节点、`rq`、`proc_num` 和时间片必须一致；stride 递增与进程选择必须在同一调度决策中完成，不能破坏堆序。
````

##### 实现迭代过程

本模块实现一次通过。实现时重点处理了三个容易被忽略的边界：

1. **stride 回绕比较**：`lab6_stride` 是无符号数，直接写 `p->lab6_stride < q->lab6_stride` 在回绕后会判断错误。比较函数改成 `int32_t c = p->lab6_stride - q->lab6_stride;`，用有符号差值判断相对大小。
2. **优先级为 0**：`lab6_priority` 默认是 0，如果直接做 `BIG_STRIDE / priority` 会除零。`stride_pick_next` 对 0 单独按 `BIG_STRIDE` 处理，等价于最低优先级。
3. **堆状态同步**：`stride_enqueue` 用 `assert(proc->rq == NULL)` 拒绝重复入队，`stride_dequeue` 用 `assert(proc->rq == rq)` 确认归属；`proc_num` 随插入、删除同步增减。

**最终结果：**

- `stride_sched_class.name` 为 `"stride_scheduler"`，六个接口齐全。
- `sched_init()` 已把当前调度类切换为 `stride_sched_class`，启动日志输出 `sched class: stride_scheduler`。
- `test_lab6_stride_scheduler()` 对斜堆初始化、两次入队、选择最小 stride、stride 递增、时间片递减和出队的断言全部通过，输出 `[Test Stride Scheduler] PASS`。
- `priority` 运行中，5 个子进程的 `acc` 随优先级 1 到 5 递增，证明 CPU 时间按优先级比例分配。

---

### 理解题：调度器框架

**负责人：** 2411951-赵雨涵（整理）、2411334-刘宇泽（调度流程与算法切换分析）

1. **`struct sched_class` 中每个函数指针的作用和调用时机**：`init` 在 `sched_init()` 中初始化运行队列；`enqueue` 在进程被唤醒或 `schedule()` 重新入队时调用；`dequeue` 在 `schedule()` 选中下一个进程后调用；`pick_next` 在 `schedule()` 选择下一个进程时调用；`proc_tick` 在每次时钟中断中由 `sched_class_proc_tick()` 调用。使用函数指针而不是固定函数，是为了让框架只依赖一组统一接口，新增算法时不必修改 `sched.c`，也不需要把算法分支写进时钟中断。

2. **lab5 和 lab6 的 `struct run_queue` 差异**：lab5 的调度直接遍历 `proc_list`，没有独立的运行队列结构；lab6 增加 `run_list`、`proc_num`、`max_time_slice` 和 `lab6_run_pool`。`run_list` 服务 RR 的双向链表，`lab6_run_pool` 服务 Stride 的斜堆。两种数据结构放在同一个 `run_queue` 中，是为了让同一套框架可以承载不同算法：RR 用链表保证 FIFO 轮转，Stride 用斜堆快速取最小 stride。

3. **`sched_init()`、`wakeup_proc()` 和 `schedule()` 的变化**：`sched_init()` 从“没有调度类”变成“初始化 `timer_list`、绑定 `sched_class`、初始化 `rq` 并调用 `sched_class->init`”；`wakeup_proc()` 在把进程置为 `PROC_RUNNABLE` 后，如果目标不是 `current`，会调用 `sched_class_enqueue()` 把它加入运行队列；`schedule()` 从 lab5 的“遍历 `proc_list` 找下一个 RUNNABLE 进程”改成“当前进程重新入队、`pick_next`、出队、`proc_run`”。这三个函数都不再包含具体算法，只通过 `sched_class` 的函数指针工作。

4. **从内核启动到调度器初始化完成的流程**：`kern_init()` 依次完成物理内存、页表、VMM、`kmalloc` 和 `idt_init` 等初始化，然后调用 `sched_init()`。`sched_init()` 初始化 `timer_list`，把 `sched_class` 绑定到 `default_sched_class`（完成 Stride 后改为 `stride_sched_class`），设置 `rq->max_time_slice = MAX_TIME_SLICE`，调用 `sched_class->init(rq)`，最后打印 `sched class: ...`。之后 `proc_init()` 创建 `idleproc` 和 `initproc`，`wakeup_proc()` 把可运行进程加入对应的运行队列。

5. **完整的进程调度流程与 `need_resched` 的作用**：

```text
时钟中断 IRQ_S_TIMER
  -> interrupt_handler: ticks++、clock_set_next_event()
  -> sched_class_proc_tick(current)
  -> 当前调度类的 proc_tick: time_slice--，减到 0 时 need_resched = 1
  -> trap 返回用户态前检查 current->need_resched
  -> schedule()
       -> current->need_resched = 0
       -> 若 current 仍 RUNNABLE，sched_class_enqueue(current)
       -> sched_class_pick_next()
       -> sched_class_dequeue(next)
       -> proc_run(next) -> switch_to
```

`need_resched` 是“该重新调度了”的延迟标志。时钟中断只置位，不在中断上下文里直接切换；真正切换发生在 trap 返回路径上，避免在中断处理中途破坏现场。

6. **调度算法切换机制**：新增 Stride 时只需要在 `default_sched_stride.c` 实现 `stride_init/enqueue/dequeue/pick_next/proc_tick`，定义 `stride_sched_class`，再把 `sched_init()` 中的 `sched_class = &default_sched_class` 改成 `&stride_sched_class`。`sched.c` 的 `schedule()`、`wakeup_proc()` 和时钟转发都不需要改，因为框架只认 `struct sched_class` 的接口。这种设计把“机制”和“策略”分开，新增算法不会影响进程管理和中断处理。

#### 补充分析

**lab5 和 lab6 中同名但实现不同的函数：`schedule()`。** lab5 的 `schedule()` 直接以 `proc_list` 为环形链表，从 `current` 的下一个节点开始扫描，找到第一个 `PROC_RUNNABLE` 的进程；这是固定的 FIFO 策略。lab6 的 `schedule()` 不再扫描 `proc_list`，而是把当前进程交给 `sched_class_enqueue()`，再用 `sched_class_pick_next()` 选择下一个。这样改的原因是 lab6 要同时支持 RR 和 Stride，如果继续把 FIFO 写死在 `schedule()` 里，Stride 的斜堆和优先级就完全用不上。不修改的话，即使实现了 `stride_sched_class`，系统仍然按 lab5 的 FIFO 选择进程，`priority` 的 CPU 时间不会体现优先级差异。

**RR 的优缺点和时间片大小的影响。** RR 的优点是实现简单、每个可运行进程都能在有限时间内得到 CPU、不会饥饿；缺点是无法区分优先级，所有进程一视同仁，响应时间和吞吐量受时间片影响明显。时间片太小会导致上下文切换过于频繁，`switch_to`、页表切换和 TLB 刷新开销占比升高；时间片太大则退化成近似 FIFO，交互进程的响应变差。本实验的 `MAX_TIME_SLICE = 5` 是一个较小的固定值，便于在 QEMU 中快速观察到轮转。

**如果要让 AI 生成支持优先级的 RR 调度器，提示词需要怎么改。** 需要明确：运行队列按优先级组织（例如多个优先级队列，或按 `lab6_priority` 排序的链表）；`pick_next` 先选最高优先级的非空队列；同一优先级内部仍然按 FIFO 轮转；时间片可以随优先级调整，但必须写明低优先级不能永久饥饿的规则。当前 RR 实现不支持优先级，也不支持多核。若要支持多核，提示词还要增加“每个 CPU 一个 `run_queue`”“队列操作加锁”“进程亲和性”“负载均衡”和“远程 CPU 唤醒”等要求，并说明 `current`、`idleproc` 和 `sched_class` 的每核状态如何组织。

**为什么 Stride 能让 CPU 时间与优先级成正比。** 设进程 i 的优先级为 priority_i，它每次被选中后 stride 增加 pass_i = BIG_STRIDE / priority_i。调度器总是选择当前 stride 最小的进程，所以长期来看，各进程的 stride 会互相追赶，满足“运行次数 n_i 乘以 pass_i 大致相等”。于是 n_i 与 priority_i 成正比：优先级越高，pass_i 越小，同样的时间窗口内被选中的次数越多。BIG_STRIDE 取 0x7FFFFFFF 是为了让常见优先级下的步长足够大，减少浮点误差和回绕频率；比较时用 `int32_t` 差值则是为了在无符号回绕后仍然保持正确的相对顺序。

---

### 扩展练习 Challenge 1：FIFO 调度器

**负责人：** 2411334-刘宇泽

新增 `kern/schedule/default_sched_fifo.c`，实现非抢占式 FIFO：

- `fifo_enqueue` 把进程挂到 `run_list` 队尾，`fifo_pick_next` 取队首。
- `fifo_dequeue` 摘除并清 `proc->rq`，维护 `proc_num`。
- `fifo_proc_tick` 不设置 `need_resched`，所以进程只有阻塞或主动 `yield` 时才切换。
- `fifo_sched_class.name = "FIFO_scheduler"`。

**分析：** FIFO 实现简单、开销低，但非抢占会导致 convoy effect：一个 CPU 密集型进程会一直占用 CPU，后面短作业只能等待。用 `priority` 程序测试时，第一个子进程不主动让出 CPU，程序无法完成，这正好说明 FIFO 不适合交互式或混合负载。它与 RR 的区别只在 `proc_tick`：RR 在时间片耗尽时强制重新调度，FIFO 不会。

### 扩展练习 Challenge 2：CFS 调度器

**负责人：** 2411334-刘宇泽

新增 `kern/schedule/default_sched_cfs.c`，用 `lab6_stride` 充当 vruntime：

```c
weight = CFS_BASE_WEIGHT * (priority ? priority : 1);
vruntime += CFS_BIG_STRIDE / weight;
```

`cfs_enqueue` 把新进程的 vruntime 抬到 `rq->min_vruntime`，避免刚唤醒的进程长期占用 CPU；`cfs_pick_next` 取斜堆中 vruntime 最小的进程并推进 `min_vruntime`；`cfs_comp_f` 用 `int32_t` 差值处理无符号回绕。

把 `sched_init()` 临时切换到 `cfs_sched_class` 后运行 `priority`，实际结果为：

```text
sched class: CFS_scheduler
child pid 3, acc 716000, time 2010
child pid 4, acc 1072000, time 2010
child pid 5, acc 716000, time 2010
child pid 6, acc 1188000, time 2010
child pid 7, acc 1100000, time 2010
sched result: 1 1 1 2 2
```

高优先级进程获得了更多 CPU 时间，但 CFS 的 `min_vruntime` 和固定时间片会让结果比 Stride 更平滑，不会严格等于 1:2:3:4:5。这体现了 CFS “按权重公平”而不是“按优先级硬分配”的特点。

## 五、测试与验证

### 编译与运行

- `make` 编译并链接成功，输出 `ld bin/kernel`。
- `make qemu` 启动后完成 OpenSBI、DTB、物理内存、页表、VMM 和 kmalloc 初始化，输出 `sched class: stride_scheduler`，随后进入用户程序。

```text
memory management: default_pmm_manager
check_alloc_page() succeeded!
check_pgdir() succeeded!
check_boot_pgdir() succeeded!
kmalloc_init() succeeded!
check_vma_struct() succeeded!
check_vmm() succeeded.
sched class: stride_scheduler
++ setup timer interrupts
```

**结果分析：**

- `sched class: stride_scheduler` 说明 `sched_init()` 已正确绑定 Stride 调度类。
- 物理内存、页表、VMM 和 kmalloc 的检查全部通过，说明调度器建立在正常的前序实验基础上。
- 定时器中断正常触发，`300 ticks` 周期打印说明时钟节拍持续工作。

![Lab6 make qemu 运行结果](images/lab6-qemu.png)

### 自动评分

- `make grade` 实际运行结果为 RR Scheduler 和 Stride Scheduler 两项均 `OK`，最终 `Total Score: 60/60`。



![Lab6 make grade 评分结果](images/lab6-grade.png)

**结果分析：**

- `RR Scheduler` 覆盖 `RR_init`、`RR_enqueue`、`RR_pick_next`、`RR_proc_tick` 和 `RR_dequeue` 的状态断言。
- `Stride Scheduler` 覆盖斜堆初始化、两次入队、最小 stride 选择、stride 递增、时间片递减和出队。
- 两项都通过，说明两种调度器都能在不修改 `sched.c` 框架的前提下接入。

### priority 运行

使用 `make build-priority` 构建评分程序后运行 `make qemu`，实际输出如下：



![Lab6 priority 运行结果](images/lab6-priority.png)

**结果分析：**

- `acc` 从优先级 1 的 `380000` 递增到优先级 6 的 `1136000`，说明高优先级进程获得了更多 CPU 时间。
- 5 个子进程的 `time` 都约为 `2010`，说明它们运行的时间窗口相同，差异来自调度器分配的运行次数，而不是测试时长不同。
- `sched result: 1 1 2 2 3` 是 `priority` 程序对 5 个子进程 CPU 时间比例的量化结果，随优先级单调递增，符合 Stride 的比例公平语义。
- `all user-mode processes have quit.` 和 `init check memory pass.` 说明 `priority` 退出后父进程正确等待并回收了子进程。

---

## 六、实验总结与收获

### 对操作系统的理解

| 本实验知识点 | 对应 OS 原理 | 关系与差异 |
|--------------|--------------|------------|
| `struct sched_class` 函数指针表 | 调度策略与调度机制分离 | 本实验用 C 结构体模拟面向对象接口；Linux 也用 `sched_class` 组织不同调度类，但接口和数据结构更复杂。 |
| RR 时间片轮转 | 时间片调度、公平性、抢占 | 本实验用固定时间片和 FIFO 链表，未实现多级反馈队列和动态优先级。 |
| Stride 按优先级分配 | 比例公平调度 | 用 stride 累加近似按优先级分配 CPU 时间；Linux CFS 用虚拟运行时间和红黑树，思想相近但实现不同。 |
| 时钟 tick、`need_resched`、`schedule` | 抢占式调度、延迟调度 | 本实验在 trap 返回用户态前统一调度，未覆盖内核抢占和多核负载均衡。 |
| `priority` 程序的 `acc/time` | 调度效果的可观测性 | 用用户态累计量验证调度比例，比只看“能跑”更能说明调度器行为。 |

**OS 原理中重要但本实验未覆盖或只做了简化的知识点：**

- 多级反馈队列、实时调度、优先级反转和优先级继承。
- 多核 per-CPU 运行队列、负载均衡、进程亲和性和核间唤醒。
- 完整的 CFS 虚拟运行时间、红黑树和调度组带宽控制。
- 内核态抢占、中断上下文中的调度限制和更精细的锁粒度。
