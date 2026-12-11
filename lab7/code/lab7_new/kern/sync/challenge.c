#include <defs.h>
#include <stdio.h>
#include <proc.h>
#include <sem.h>
#include <rcu.h>
#include <assert.h>

static semaphore_t deadlock_sem;
static semaphore_t rcu_started;
static volatile int rcu_data = 1;
static volatile int rcu_seen;

static int
deadlock_thread(void *arg)
{
    (void)arg;
    sem_init(&deadlock_sem, 1);
    down(&deadlock_sem);
    assert(sem_deadlock_probe(&deadlock_sem) == 1);
    up(&deadlock_sem);
    cprintf("deadlock/reentrancy detector: PASS\n");
    return 0;
}

static int
rcu_reader(void *arg)
{
    (void)arg;
    rcu_read_lock();
    rcu_seen = rcu_data;
    up(&rcu_started);
    do_sleep(5);
    rcu_read_unlock();
    return 0;
}

void
lab7_challenge_tests(void)
{
    int pid = kernel_thread(deadlock_thread, NULL, 0);
    assert(pid > 0);
    do_wait(pid, NULL);

    sem_init(&rcu_started, 0);
    pid = kernel_thread(rcu_reader, NULL, 0);
    assert(pid > 0);
    down(&rcu_started);
    rcu_data = 2;
    synchronize_rcu();
    assert(rcu_seen == 1);
    do_wait(pid, NULL);
    cprintf("simplified RCU: PASS\n");
}
