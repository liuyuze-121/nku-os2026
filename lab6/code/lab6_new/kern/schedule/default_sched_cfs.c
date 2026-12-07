#include <defs.h>
#include <list.h>
#include <proc.h>
#include <assert.h>
#include <default_sched.h>

#define CFS_BASE_WEIGHT 1024
#define CFS_BIG_STRIDE  0x7FFFFFFF

/*
 * CFS scheduler (Challenge 2).
 * vruntime is stored in lab6_stride. Lower priority means a larger
 * vruntime step, so the process is picked less often.
 */
static int
cfs_comp_f(void *a, void *b)
{
    struct proc_struct *p = le2proc(a, lab6_run_pool);
    struct proc_struct *q = le2proc(b, lab6_run_pool);
    int32_t c = p->lab6_stride - q->lab6_stride;
    if (c > 0)
        return 1;
    if (c == 0)
        return 0;
    return -1;
}

static void
cfs_init(struct run_queue *rq)
{
    rq->lab6_run_pool = NULL;
    rq->proc_num = 0;
    rq->max_time_slice = MAX_TIME_SLICE;
    rq->min_vruntime = 0;
}

static void
cfs_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == NULL);
    if (proc->lab6_stride < rq->min_vruntime)
        proc->lab6_stride = rq->min_vruntime;
    rq->lab6_run_pool = skew_heap_insert(rq->lab6_run_pool,
                                         &(proc->lab6_run_pool),
                                         cfs_comp_f);
    if (proc->time_slice == 0 || proc->time_slice > rq->max_time_slice)
        proc->time_slice = rq->max_time_slice;
    proc->rq = rq;
    rq->proc_num++;
}

static void
cfs_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == rq);
    rq->lab6_run_pool = skew_heap_remove(rq->lab6_run_pool,
                                         &(proc->lab6_run_pool),
                                         cfs_comp_f);
    proc->rq = NULL;
    rq->proc_num--;
}

static struct proc_struct *
cfs_pick_next(struct run_queue *rq)
{
    if (rq->lab6_run_pool == NULL)
        return NULL;
    struct proc_struct *p = le2proc(rq->lab6_run_pool, lab6_run_pool);
    uint32_t weight = CFS_BASE_WEIGHT *
                      ((p->lab6_priority == 0) ? 1 : p->lab6_priority);
    p->lab6_stride += CFS_BIG_STRIDE / weight;
    if (p->lab6_stride > rq->min_vruntime)
        rq->min_vruntime = p->lab6_stride;
    return p;
}

static void
cfs_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->time_slice > 0)
        proc->time_slice--;
    if (proc->time_slice == 0)
        proc->need_resched = 1;
}

struct sched_class cfs_sched_class = {
    .name = "CFS_scheduler",
    .init = cfs_init,
    .enqueue = cfs_enqueue,
    .dequeue = cfs_dequeue,
    .pick_next = cfs_pick_next,
    .proc_tick = cfs_proc_tick,
};
