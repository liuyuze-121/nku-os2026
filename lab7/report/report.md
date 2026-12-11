# 操作系统实验报告

## 实验基本信息

| 项目 | 内容 |
|------|------|
| **实验名称** | Lab 7: 同步互斥 |
| **小组成员** | 2411334-刘宇泽、2410818-李子熹、2411951-赵雨涵 |

### 小组分工

| 成员 | 负责的模块 |
|------|------------|
| 2411334-刘宇泽 | 功能模块一（条件变量）、功能模块三（信号量与等待队列理解题）、Challenge 1（死锁/重入探测）、Challenge 2（简化 RCU） |
| 2410818-李子熹 | 功能模块二（基于管程的哲学家就餐） |
| 2411951-赵雨涵 | 测试与验证、同步流程梳理、报告整理 |

---

## 一、实验目的

本实验的主要目的是：

1. 理解操作系统中同步互斥的基本问题，以及临界区、原子性和睡眠唤醒之间的关系。
2. 理解底层支撑技术：关中断、定时器、等待队列和进程调度如何共同实现阻塞与唤醒。
3. 理解 ucore 中信号量（semaphore）的实现，掌握 `down/up` 的资源计数和等待队列语义。
4. 在 ucore 内核中实现基于管程（monitor）的条件变量（condition variable），理解 Hoare 语义下 `mutex`、`next`、`next_count` 的配合。
5. 使用管程和条件变量解决经典哲学家就餐问题，避免死锁和相邻哲学家同时进餐。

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

- **核心主题**：在 lab6 的进程调度与睡眠唤醒之上实现同步互斥机制，让多个内核线程能够围绕共享资源有序协作。
- **解决的问题**：多个哲学家同时竞争叉子时如何避免死锁；线程暂时不满足条件时如何睡眠而不是忙等；条件满足后如何只唤醒必要的等待者并保持管程互斥。
- **执行链**：`哲学家线程 -> 管程 mutex -> 条件变量 cv -> 信号量 sem -> 等待队列 wait_queue -> down/up -> schedule -> 进程唤醒`。

### 3.2 功能的逐步实现

1. **先补回前序实验代码**：Lab 7 依赖 Lab 2 至 Lab 6 的物理内存、页表、进程、系统调用和调度实现；同时把 `do_sleep`、`run_timer_list` 和 `check_sync()` 接入启动流程。
2. **再实现条件变量**：`cond_wait` 在等待前释放管程并睡到条件变量信号量上；`cond_signal` 唤醒一个等待者并处理 Hoare 语义下的管程交接。
3. **然后实现哲学家状态机**：用 `state_condvar[]` 记录 THINKING/HUNGRY/EATING，`phi_test_condvar` 判断左右邻居，`phi_take_forks_condvar` 申请叉子，`phi_put_forks_condvar` 放下叉子并检查邻居。
4. **最后对比信号量版本**：框架已经提供基于信号量的哲学家实现，管程版本用状态数组和条件变量表达“只有左右都不吃时才能吃”，避免逐把叉子加锁造成的死锁。
5. **验证闭环**：先 `make`，再用 `make grade` 运行条件变量和哲学家测试，最后用 `make qemu` 观察信号量版、管程版哲学家全部退出并回到 `hello`。

---

## 四、实验内容与实现

### 功能模块一：条件变量

**负责人：** 2411334-刘宇泽

代码中对应实现位于 `kern/sync/monitor.c`，并在 `cond_wait` 和 `cond_signal` 上方保留了流程注释。

##### 模块功能描述

**需要实现/修改的函数：**

```c
void cond_wait(condvar_t *cvp);
void cond_signal(condvar_t *cvp);
```

**功能说明：**

- **该模块在整个系统中的作用**：在已经实现的内核信号量和管程互斥锁之上提供条件变量语义，让线程可以“条件不满足时睡眠、条件满足时被通知”，是哲学家就餐管程版本的基础。
- **需要处理的主要场景**：条件变量上没有等待者、有一个或多个等待者、等待者被唤醒后重新获得管程、信号者需要让出管程、`next` 上已有睡眠线程。
- **与其他模块的交互关系**：依赖 `monitor_t` 的 `mutex/next/next_count`、`condvar_t` 的 `sem/count/owner`，依赖 `sem.c` 的 `down/up` 和 `wait.c` 的等待队列；向上为 `check_sync.c` 的哲学家逻辑提供等待/通知接口。

##### 最终提示词

````markdown
## 功能模块一：条件变量功能

[PROMPT]
**任务**：修改 `kern/sync/monitor.c`，补全 `//lab7 function1 YOUR CODE` 区域，实现管程条件变量 `cond_wait` 和 `cond_signal`。完成后多个内核线程可以围绕共享条件正确等待和通知，条件变量测试通过。

**操作要求**：必须在项目中修改真实文件，保留实验框架提供的 `monitor_t`、`condvar_t`、信号量和等待队列实现，只在 `monitor.c` 的标记区域补全两个函数。条件变量本身不提供互斥，两个函数都必须在调用者已经进入管程、持有 `mutex` 的前提下工作。允许增加本文件的 `static` 辅助函数；不改变 `monitor.h` 的公开接口。

**输出要求**：直接进行文件操作。`make grade` 的 `condition variable: PASS (50/50)` 必须出现；空条件变量上的 `cond_signal` 不能改变任何状态。

[RELY]
```c
typedef struct condvar {
    semaphore_t sem;      // 等待该条件的线程睡在这个信号量上
    int count;            // 当前等待者数量
    monitor_t *owner;     // 所属管程
} condvar_t;

typedef struct monitor {
    semaphore_t mutex;    // 管程互斥锁，初值 1
    semaphore_t next;     // 让出管程的线程睡在这里，初值 0
    int next_count;       // 睡在 next 上的线程数
    condvar_t *cv;        // 条件变量数组
} monitor_t;

void sem_init(semaphore_t *sem, int value);
void up(semaphore_t *sem);
void down(semaphore_t *sem);
```

- `down(&(cvp->owner->mutex))` 获得管程所有权；`up(&(cvp->owner->mutex))` 释放管程。
- `next`/`next_count` 用于 Hoare 语义：`cond_signal` 唤醒等待者后，唤醒者自己睡到 `next`，等被唤醒者离开管程后再把它唤醒，保证同一时刻只有一个线程在管程内。
- `cvp->sem` 只负责挂起和唤醒等待该条件的线程，一个 `cond_signal` 至多唤醒一个等待者；没有等待者时信号丢失，不产生“存款”效果。
- `monitor_init()` 已经把 `mutex` 初始化为 1、`next` 初始化为 0、每个 `cv[i].count` 置 0、`cv[i].sem` 置 0。

[GUARANTEE]
```c
void cond_wait(condvar_t *cvp);
void cond_signal(condvar_t *cvp);
```

允许在本文件内增加 `static` 辅助函数；不改变 `monitor.h` 中的结构体布局和公开接口。

[SPECIFICATION]
## cond_wait

**Pre-Condition**：调用线程已经持有 `cvp->owner->mutex`，正在管程内执行；`cvp` 属于当前管程。

**Post-Condition**：`cvp->count` 加 1，当前线程释放管程并睡在 `cvp->sem` 上；被 `cond_signal` 唤醒后，`cvp->count` 减 1，线程重新以管程持有者的身份继续执行。

**Case 1 有线程睡在 `next` 上**：说明有信号者让出了管程，当前线程应 `up(&(cvp->owner->next))`，把管程交给信号者，而不是直接释放 `mutex`。

**Case 2 没有线程睡在 `next` 上**：当前线程直接 `up(&(cvp->owner->mutex))` 释放管程，再 `down(&(cvp->sem))` 睡眠。

## cond_signal

**Pre-Condition**：调用线程已经持有 `cvp->owner->mutex`，正在管程内执行。

**Post-Condition**：`cvp->count > 0` 时，`next_count` 加 1，`up(&(cvp->sem))` 唤醒一个等待者，然后 `down(&(cvp->owner->next))` 让自己睡眠；被重新唤醒后 `next_count` 减 1。`cvp->count == 0` 时函数直接返回，不修改任何状态。

**Requirements**：不能忙等待；不能在未持有 `mutex` 的情况下调用；一个信号至多唤醒一个等待者；`count`、`next_count` 和信号量状态必须保持一致。
````

##### 实现迭代过程

##### 第 1 次迭代

**现象与证据**：Lab 7 骨架只保留了 `kern/sync` 的同步模块，Lab 2 至 Lab 6 的页表、进程、系统调用和调度代码需要先补回；另外 `vmm.c` 的地址空间互斥仍使用旧的锁类型，而 Lab 7 的 `mm_struct` 已经改为 `semaphore_t mm_sem`。

**原因分析**：这是依赖上下文不完整。Lab 7 的管程建立在 `down/up` 和 `schedule` 之上，必须先保证前序实验的进程睡眠、唤醒和调度链正常。

**修改内容**：补回 `kern/mm`、`kern/process`、`kern/trap`、`kern/syscall` 和调度器代码；把 VMM 的互斥改为 `semaphore_t mm_sem`，在 `init_main` 中调用 `check_sync()`，并实现 `do_sleep`、把时钟中断改为 `run_timer_list()`，让哲学家线程可以按时间睡眠。

**验证结果**：内核编译启动正常，`check_vmm()` 通过，`check_sync()` 能创建信号量版和管程版哲学家线程。

##### 第 2 次迭代

**现象与证据**：`test_lab7_condvar()` 不仅检查常规唤醒，还专门检查“空条件变量上的 signal 不改变任何状态”“一个 signal 只唤醒一个等待者”“被唤醒者是否以管程持有者身份返回”“信号者是否睡在 next 上”。

**原因分析**：如果只按“唤醒一个线程”的直觉实现，很容易漏掉 `next_count` 和 `mutex` 的交接，导致两个线程同时在管程内，或者信号者永远无法恢复。

**修改内容**：按 `monitor.h` 注释中的 Hoare 伪代码实现：`cond_wait` 先 `count++`，有 `next` 睡眠者就唤醒 `next`，否则释放 `mutex`，然后睡在 `cv.sem`；`cond_signal` 只在 `count > 0` 时 `next_count++`、`up(cv.sem)`、`down(next)`、`next_count--`。

**验证结果**：`condition variable: PASS (50/50)`；两个等待者先后被唤醒，`count`、`next_count` 和 `mutex.value` 的断言全部通过。

**最终结果：**

- `cond_wait()` 能在等待前正确释放管程，并在被唤醒后重新持有管程。
- `cond_signal()` 在没有等待者时是空操作，在有等待者时只唤醒一个，并完成 Hoare 语义的管程交接。
- 条件变量的 `count`、`next_count` 和信号量状态在整个过程中保持一致。

---

### 功能模块二：基于管程的哲学家就餐

**负责人：** 2410818-李子熹

代码中对应实现位于 `kern/sync/check_sync.c`，三个函数上方保留了状态机说明。

##### 模块功能描述

**需要实现/修改的函数：**

```c
static void phi_test_condvar(int i);
static void phi_take_forks_condvar(int i);
static void phi_put_forks_condvar(int i);
```

**功能说明：**

- **该模块在整个系统中的作用**：用管程和条件变量解决 5 个哲学家共享 5 把叉子的经典同步问题，保证相邻哲学家不会同时进餐，并且在条件不满足时睡眠而不是忙等。
- **需要处理的主要场景**：哲学家思考后变饥饿、左右邻居都在吃、只有一边邻居在吃、放下叉子后左右邻居同时具备条件、多个哲学家竞争同一把叉子、管程内已有信号者睡眠。
- **与其他模块的交互关系**：依赖模块一的 `cond_wait/cond_signal`，依赖 `state_condvar[]`、`mt.mutex`、`mt.next`、`mt.next_count` 和 `mt.cv[]`；向上由 `philosopher_using_condvar` 循环调用，向下由条件变量落到信号量和调度器。

##### 最终提示词

````markdown
## 功能模块二：基于管程的哲学家就餐功能

[PROMPT]
**任务**：修改 `kern/sync/check_sync.c`，补全 `//lab7 function2 YOUR CODE` 区域，使用管程和条件变量实现哲学家就餐：`phi_test_condvar` 判断哲学家能否进餐，`phi_take_forks_condvar` 申请叉子，`phi_put_forks_condvar` 放下叉子并唤醒邻居。完成后 5 个哲学家可以无死锁地完成全部进餐轮次。

**操作要求**：必须在项目中修改真实文件，保留实验框架提供的哲学家线程创建、`state_condvar[]`、`mt` 和 `cv[]`，只在三个标记函数内补全状态机。所有共享状态修改必须发生在管程 `mutex` 保护下；不能使用忙等待；不允许相邻哲学家同时处于 `EATING`。允许增加本文件的 `static` 辅助函数；不改变 `check_sync.c` 的公开测试入口。

**输出要求**：直接进行文件操作。`make grade` 的 `philosopher monitor: PASS (50/50)` 必须出现；`make qemu` 中哲学家全部输出 `quit`，随后 `hello pass.`。

[RELY]
```c
#define N 5
#define THINKING 0
#define HUNGRY 1
#define EATING 2
#define LEFT (i + N - 1) % N
#define RIGHT (i + 1) % N

monitor_t mt;
condvar_t *cv;          // 实际使用 mt.cv
int state_condvar[N];

void cond_wait(condvar_t *cvp);
void cond_signal(condvar_t *cvp);
void down(semaphore_t *sem);
void up(semaphore_t *sem);
```

- `state_condvar[i]` 记录哲学家 i 的 `THINKING/HUNGRY/EATING` 状态，只有持管程锁时才能读写。
- `mt.cv[i]` 是哲学家 i 等待“能拿到两把叉子”的条件变量；`cond_signal(&mtp->cv[i])` 用来唤醒已经满足条件的哲学家。
- 进入管程用 `down(&(mtp->mutex))`，离开时若 `mtp->next_count > 0` 则 `up(&(mtp->next))`，否则 `up(&(mtp->mutex))`。
- `cond_wait` 会自动释放管程并睡眠，被唤醒后重新持有管程，因此“检查条件—等待”必须放在同一段管程临界区内。

[GUARANTEE]
```c
static void phi_test_condvar(int i);
static void phi_take_forks_condvar(int i);
static void phi_put_forks_condvar(int i);
```

允许在本文件内增加 `static` 辅助函数；不改变哲学家线程创建和测试框架。

[SPECIFICATION]
## phi_test_condvar

**Pre-Condition**：调用线程持有管程 `mutex`；`i` 在 `[0, N)` 内。

**Post-Condition**：如果 `state_condvar[i] == HUNGRY` 且左右邻居都不是 `EATING`，把 `state_condvar[i]` 改为 `EATING`，并 `cond_signal(&mtp->cv[i])`；否则不改变任何状态。

## phi_take_forks_condvar

**Pre-Condition**：哲学家 i 当前不持有叉子，准备进餐。

**Post-Condition**：进入管程后把 `state_condvar[i]` 置为 `HUNGRY`，调用 `phi_test_condvar(i)`；若仍不是 `EATING`，调用 `cond_wait(&mtp->cv[i])` 睡眠，直到邻居放下叉子后把它唤醒；离开管程时按 `next_count` 选择唤醒 `next` 或释放 `mutex`。返回时哲学家 i 处于 `EATING` 状态。

## phi_put_forks_condvar

**Pre-Condition**：哲学家 i 正在 `EATING`，持有两把叉子。

**Post-Condition**：进入管程后把 `state_condvar[i]` 置为 `THINKING`，分别对 `LEFT` 和 `RIGHT` 调用 `phi_test_condvar`，让已经具备条件的邻居进入 `EATING`；离开管程时按 `next_count` 唤醒 `next` 或释放 `mutex`。

**Requirements**：任何时刻相邻哲学家不能同时 `EATING`；状态检查、状态修改和条件通知必须在同一管程临界区内完成；不能忙等待；不能因为漏掉 `next_count` 处理而导致管程永久无法释放。
````

##### 实现迭代过程

本模块的核心逻辑一次通过，但实现时对边界做了专门处理：

1. **状态修改全部放在管程内**：`phi_take_forks_condvar` 和 `phi_put_forks_condvar` 都先 `down(&(mtp->mutex))`，再读写 `state_condvar[]`；`phi_test_condvar` 只在这个临界区内被调用，避免观察者看到“检查通过但状态还没改”的中间态。
2. **不能吃时必须睡眠**：`phi_take_forks_condvar` 在 `phi_test_condvar(i)` 后检查 `state_condvar[i] != EATING`，条件不满足就 `cond_wait(&mtp->cv[i])`，而不是循环重试。
3. **放下叉子后检查左右邻居**：`phi_put_forks_condvar` 把自身置为 `THINKING` 后，分别测试 `LEFT` 和 `RIGHT`，这样邻居如果正好在等这把叉子，会被 `cond_signal` 唤醒。
4. **离开管程的交接**：三个函数在离开时都按 `mtp->next_count > 0` 决定 `up(&(mtp->next))` 还是 `up(&(mtp->mutex))`，保证 Hoare 语义下管程始终只有一个持有者。

**最终结果：**

- 管程版哲学家可以完成全部 `TIMES` 轮进餐，所有线程输出 `quit`。
- `test_lab7_philosopher()` 使用观察者线程持续检查 `state_condvar[]`，没有发现相邻哲学家同时 `EATING`。
- `philosopher monitor: PASS (50/50)`。

---

### 功能模块三：内核同步基础设施（理解题）

**负责人：** 2411334-刘宇泽

1. **`semaphore_t` 承担什么作用**：`semaphore_t` 用一个整数 `value` 表示当前可用资源数量，用一个 `wait_queue_t` 记录等待该资源的线程。`down()` 消耗一个资源，`up()` 归还一个资源。`value` 大于 0 时表示还有资源可用；`value` 等于 0 且等待队列非空时，表示资源已经耗尽且有线程在睡眠。

2. **`wait_queue_t` 承担什么作用**：`wait_queue_t` 是等待线程的 FIFO 队列，每个 `wait_t` 记录睡眠进程 `proc`、唤醒标志 `wakeup_flags` 和所属队列。`wait_current_set()` 把当前进程的 `wait_t` 挂到队列上，并把进程状态改为 `PROC_SLEEPING`；`wakeup_wait()` 从队列中取出一个等待者，把它的进程状态改回 `PROC_RUNNABLE`。

3. **`down()` 为什么可能阻塞**：`__down()` 在关中断保护下检查 `sem->value`。如果 `value > 0`，直接减 1 并返回，不阻塞；如果 `value <= 0`，说明资源不可用，`wait_current_set()` 把当前进程挂到 `sem->wait_queue`，设置 `wait_state = WT_KSEM`，然后 `schedule()` 让出 CPU。当前进程被切走后不会立即返回，直到别的线程 `up()` 把它唤醒并重新被调度。

4. **`up()` 为什么可能唤醒等待线程**：`__up()` 在关中断保护下检查等待队列。如果队列为空，说明没有线程在等，直接把 `sem->value` 加 1；如果队列非空，取出队首 `wait_t`，调用 `wakeup_wait()` 把它从队列删除、把对应进程置为 `PROC_RUNNABLE`，并设置 `wakeup_flags = WT_KSEM`。被唤醒的线程不会立刻运行，只是进入可运行队列。

5. **被唤醒的线程为什么还需要经过调度**：`wakeup_wait()` 只修改进程状态和等待队列，不执行上下文切换，也不恢复被唤醒线程的寄存器现场。被唤醒线程必须等当前线程继续执行到调度点（例如 `schedule()`、时钟中断或主动让出 CPU），由调度器选中它，再通过 `switch_to()` 恢复它的内核栈和 `context`，才能从 `down()` 中 `schedule()` 之后的位置继续执行。`down()` 返回前还会调用 `wait_current_del()` 清理等待队列节点，并检查 `wakeup_flags` 是否与 `WT_KSEM` 一致。

**补充说明：** `try_down()` 是 `down()` 的非阻塞版本，只在 `value > 0` 时减 1 并返回真，否则立即返回假；它不修改等待队列。信号量的 `value` 和等待队列操作都在 `local_intr_save/local_intr_restore` 保护的临界区内完成，避免多个线程同时修改计数或队列造成竞态。

---

### 扩展练习 Challenge 1：简化死锁与重入探测

**负责人：** 2411334-刘宇泽

在 `semaphore_t` 中增加 `owner_pid`：成功 `down` 后记录当前进程，`up` 时清 0。新增 `sem_deadlock_probe(sem)`，当 `owner_pid == current->pid && value <= 0` 时说明同一线程重复申请已经持有的信号量，打印：

```text
deadlock detector: reentrant down by pid 12
```

测试线程 `deadlock_thread` 先 `down(&deadlock_sem)`，再调用 `sem_deadlock_probe`，断言返回 1，然后 `up` 释放，输出 `deadlock/reentrancy detector: PASS`。探测函数只报告，不改变原有 `down/up` 的阻塞语义，避免影响条件变量和哲学家测试。

### 扩展练习 Challenge 2：简化 RCU

**负责人：** 2411334-刘宇泽

新增 `kern/sync/rcu.c/rcu.h`，在 `proc_struct` 增加 `rcu_read_nesting`：

- `rcu_read_lock/unlock` 在关中断保护下增减当前进程的读侧嵌套计数。
- `synchronize_rcu` 遍历 `proc_list`，只要还有进程 `rcu_read_nesting > 0` 就 `schedule()`，全部退出后执行回调。
- `call_rcu` 把回调挂到链表，`rcu_do_callbacks` 在宽限期结束后统一执行。

测试中读者线程 `rcu_read_lock` 后读取 `rcu_data=1` 并 `do_sleep(5)`；更新者把 `rcu_data` 改成 2，调用 `synchronize_rcu`，确认读者看到的仍是旧值 1，最后输出 `simplified RCU: PASS`。这验证了“旧读者读完之前不释放旧数据”的 RCU 语义。

---

## 五、测试与验证

### 编译与运行

- `make` 编译并链接成功，输出 `ld bin/kernel`。
- `make qemu` 启动后先运行信号量版哲学家，再运行管程版哲学家，最后进入 `hello` 用户程序。

```text
Iter 4, No.4 philosopher_condvar is eating
No.2 philosopher_condvar quit
No.0 philosopher_condvar quit
No.1 philosopher_condvar quit
No.4 philosopher_condvar quit
No.3 philosopher_condvar quit
hello pass.
all user-mode processes have quit.
init check memory pass.
```

**结果分析：**

- 信号量版和管程版的哲学家都能完成全部进餐轮次，并逐个输出 `quit`，说明没有线程永久阻塞。
- 管程版运行期间没有出现相邻哲学家同时 `EATING` 的断言失败，说明 `phi_test_condvar` 的左右邻居检查有效。
- 哲学家全部退出后系统回到 `hello`，并输出 `all user-mode processes have quit.` 和 `init check memory pass.`，说明 `check_sync()` 的线程被正确等待和回收，后续用户程序不受影响。

### 自动评分

- `make grade` 实际运行结果为条件变量和哲学家管程两项均通过，最终 `Total Score: 100/100`。

```text
Running Lab7 tests...
  - condition variable: PASS (50/50)
  - philosopher monitor: PASS (50/50)
Total Score: 100/100
```

![Lab7 make grade 评分结果](images/lab7-grade.png)

**结果分析：**

- `condition variable` 覆盖空信号不改变状态、两个等待者依次唤醒、`count/next_count/mutex` 交接和 Hoare 语义。
- `philosopher monitor` 覆盖状态机、左右邻居互斥、压力测试和观察者线程检查。
- 两项都通过，说明条件变量和管程哲学家逻辑可以协同工作。

### 哲学家运行

`make qemu` 的实际输出包含信号量版和管程版哲学家的 `thinking/eating/quit` 日志，最后回到 `hello`：

```text
No.2 philosopher_condvar quit
No.0 philosopher_condvar quit
No.1 philosopher_condvar quit
No.4 philosopher_condvar quit
No.3 philosopher_condvar quit
hello pass.
all user-mode processes have quit.
init check memory pass.
```

![Lab7 make qemu 哲学家与 Challenge 运行结果](images/lab7-qemu.png)

截图中还可以看到 Challenge 的输出：`deadlock detector: reentrant down by pid 12`、`deadlock/reentrancy detector: PASS` 和 `simplified RCU: PASS`。

---

## 六、实验总结与收获

### 对操作系统的理解

| 本实验知识点 | 对应 OS 原理 | 关系与差异 |
|--------------|--------------|------------|
| 信号量 `value` 与等待队列 | 同步与互斥、资源计数 | `down/up` 用关中断保护计数和队列，未使用多核原子指令和自旋锁。 |
| 管程 `mutex/next/next_count` | 管程、Hoare 语义 | 用信号量模拟管程互斥和信号者让出；条件变量本身不提供互斥。 |
| 条件变量 `count/sem` | 条件同步、等待通知 | 没有等待者时信号丢失，不会像信号量那样“存”一个许可。 |
| 哲学家状态机 | 死锁避免、资源竞争 | 通过“左右都不吃才吃”的原子检查避免死锁，未实现死锁检测和优先级继承。 |
| `schedule` 与等待队列 | 阻塞、唤醒、调度 | 唤醒只把进程置为 RUNNABLE，真正运行仍要等调度器选中。 |

**OS 原理中重要但本实验未覆盖或只做了简化的知识点：**

- 多核环境下的原子指令、自旋锁、每核等待队列和内存序。
- 死锁检测、死锁恢复、优先级反转和优先级继承。
- 读写锁、RCU、无锁队列等更复杂的同步机制。
- 条件变量的超时等待、广播唤醒和取消语义。
