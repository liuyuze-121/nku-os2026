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

---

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

---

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

---

## 扩展练习 Challenge 1：FIFO 调度器

[PROMPT]
**任务**：新增 `kern/schedule/default_sched_fifo.c`，实现一个非抢占式 FIFO 调度类：进程按入队顺序运行，只有阻塞或主动让出 CPU 时才切换。

**操作要求**：只新增 FIFO 模块，复用 `struct run_queue` 的 `run_list`；不修改 RR/Stride。`fifo_proc_tick` 不设置 `need_resched`，体现非抢占语义。允许 `static` 辅助函数。

**输出要求**：`fifo_sched_class` 可被 `sched_init()` 选中并正常编译；与 RR 对比时能说明 FIFO 的 convoy effect 和饥饿风险。

[RELY]
```c
struct run_queue {
    list_entry_t run_list;
    unsigned int proc_num;
    int max_time_slice;
};
#define MAX_TIME_SLICE 5
```

- `list_add_before(&(rq->run_list), &(proc->run_link))` 把进程挂到队尾。
- `list_next(&(rq->run_list))` 取队首。
- `proc_tick` 为空，表示时钟中断不抢占。

[GUARANTEE]
```c
struct sched_class fifo_sched_class;
```

[SPECIFICATION]
## fifo_sched_class

**Post-Condition**：`init` 初始化空队列；`enqueue` 挂队尾；`dequeue` 摘除并清 `rq`；`pick_next` 返回队首或 `NULL`；`proc_tick` 不修改 `need_resched`。

---

## 扩展练习 Challenge 2：CFS 调度器

[PROMPT]
**任务**：新增 `kern/schedule/default_sched_cfs.c`，用 `lab6_stride` 保存 vruntime，用斜堆按 vruntime 选最小进程，按权重增加 vruntime，实现简化的 CFS。

**操作要求**：只新增 CFS 模块；`vruntime` 用有符号差值比较以处理回绕；权重与 `lab6_priority` 成正比；维护 `rq->min_vruntime`。不修改 RR/Stride。

**输出要求**：`cfs_sched_class` 可被 `sched_init()` 选中；用 `priority` 程序观察 CFS 的加权公平效果。

[RELY]
```c
#define CFS_BASE_WEIGHT 1024
#define CFS_BIG_STRIDE  0x7FFFFFFF

struct proc_struct {
    skew_heap_entry_t lab6_run_pool;
    uint32_t lab6_stride;   // vruntime
    uint32_t lab6_priority;
};
```

- 权重 `weight = CFS_BASE_WEIGHT * priority`；步长 `CFS_BIG_STRIDE / weight`。
- `min_vruntime` 记录当前虚拟时间下限，新入队进程的 vruntime 不低于它。
- 选择堆顶最小 vruntime 的进程，运行后增加其 vruntime。

[GUARANTEE]
```c
struct sched_class cfs_sched_class;
```

[SPECIFICATION]
## cfs_sched_class

**Post-Condition**：`enqueue` 把 vruntime 抬到 `min_vruntime` 后插入斜堆；`pick_next` 返回最小 vruntime 进程并增加 `CFS_BIG_STRIDE / (CFS_BASE_WEIGHT * priority)`；`min_vruntime` 随选中的 vruntime 前进；`proc_tick` 维护时间片和 `need_resched`。
