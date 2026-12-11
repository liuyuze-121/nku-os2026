#include <stdio.h>
#include <monitor.h>
#include <kmalloc.h>
#include <assert.h>


// Initialize monitor.
void     
monitor_init (monitor_t * mtp, size_t num_cv) {
    int i;
    assert(num_cv>0);
    mtp->next_count = 0;
    mtp->cv = NULL;
    sem_init(&(mtp->mutex), 1); //unlocked
    sem_init(&(mtp->next), 0);
    mtp->cv =(condvar_t *) kmalloc(sizeof(condvar_t)*num_cv);
    assert(mtp->cv!=NULL);
    for(i=0; i<num_cv; i++){
        mtp->cv[i].count=0;
        sem_init(&(mtp->cv[i].sem),0);
        mtp->cv[i].owner=mtp;
    }
}

// Free monitor.
void
monitor_free (monitor_t * mtp, size_t num_cv) {
    kfree(mtp->cv);
}

/*
 * cond_signal - 唤醒一个等待在条件变量上的线程
 * 如果有等待者：next_count++，唤醒 cv.sem，自己睡到 monitor.next；
 * 被唤醒的线程继续在管程内执行，等它离开管程后再唤醒本线程。
 */
void
cond_signal(condvar_t *cvp)
{
    if (cvp->count > 0)
    {
        cvp->owner->next_count++;
        up(&(cvp->sem));
        down(&(cvp->owner->next));
        cvp->owner->next_count--;
    }
}

/*
 * cond_wait - 当前线程在条件变量上等待
 * 流程：count++ -> 释放管程 mutex（或唤醒 next 上的线程）
 *       -> 睡在 cv.sem -> 被唤醒后 count--，继续在管程内执行
 */
void
cond_wait(condvar_t *cvp)
{
    cvp->count++;
    if (cvp->owner->next_count > 0)
        up(&(cvp->owner->next));
    else
        up(&(cvp->owner->mutex));
    down(&(cvp->sem));
    cvp->count--;
}
