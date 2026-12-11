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

---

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

---

## 扩展练习 Challenge 1：简化死锁与重入探测

[PROMPT]
**任务**：修改 `kern/sync/sem.h/sem.c`，为信号量记录持有者 `owner_pid`，提供 `sem_deadlock_probe()` 检测同一线程重复 `down` 同一信号量；新增 `kern/sync/challenge.c` 演示探测结果。

**操作要求**：只增加探测字段和探测函数，不改变 `down/up` 的阻塞语义；探测只在 `owner_pid == current->pid && value <= 0` 时报告重入。

**输出要求**：探测到重入时打印 `deadlock detector: reentrant down by pid N`，测试输出 `deadlock/reentrancy detector: PASS`。

[RELY]
```c
typedef struct {
    int value;
    wait_queue_t wait_queue;
    int owner_pid;
} semaphore_t;
```

- 成功 `down` 后 `owner_pid = current->pid`；`up` 时清 0。
- `sem_deadlock_probe(sem)` 在 `owner_pid == current->pid && value <= 0` 时返回真并打印。

[GUARANTEE]
```c
bool sem_deadlock_probe(semaphore_t *sem);
void lab7_challenge_tests(void);
```

[SPECIFICATION]
## sem_deadlock_probe

**Post-Condition**：检测到同一线程重入时打印探测信息并返回 1；否则返回 0，不修改信号量状态。

---

## 扩展练习 Challenge 2：简化 RCU

[PROMPT]
**任务**：新增 `kern/sync/rcu.c/rcu.h`，实现 `rcu_read_lock/rcu_read_unlock/synchronize_rcu/call_rcu/rcu_do_callbacks` 的简化 RCU；在 `proc_struct` 增加 `rcu_read_nesting` 记录读侧嵌套。

**操作要求**：单核协作式实现；`synchronize_rcu` 等待所有进程 `rcu_read_nesting == 0` 后执行回调；读侧加锁/解锁必须关中断保护计数。

**输出要求**：测试输出 `simplified RCU: PASS`，且不破坏哲学家和条件变量测试。

[RELY]
```c
typedef struct rcu_head {
    struct rcu_head *next;
    void (*func)(struct rcu_head *head);
} rcu_head_t;

struct proc_struct {
    // ...
    int rcu_read_nesting;
};
```

- `rcu_read_lock/unlock` 增减 `current->rcu_read_nesting`。
- `synchronize_rcu` 遍历 `proc_list`，只要还有读者就 `schedule()`。
- `call_rcu` 把回调挂到链表，`rcu_do_callbacks` 在宽限期结束后执行。

[GUARANTEE]
```c
void rcu_read_lock(void);
void rcu_read_unlock(void);
void synchronize_rcu(void);
void call_rcu(rcu_head_t *head, void (*func)(rcu_head_t *head));
void rcu_do_callbacks(void);
```

[SPECIFICATION]
## synchronize_rcu

**Post-Condition**：所有读侧临界区结束后返回，并执行挂起的回调。

**Case 1 有读者**：当前进程让出 CPU，直到读者退出。

**Case 2 无读者**：立即执行回调并返回。
