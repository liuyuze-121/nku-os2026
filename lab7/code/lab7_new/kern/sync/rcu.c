#include <defs.h>
#include <proc.h>
#include <sync.h>
#include <rcu.h>

static rcu_head_t *rcu_callback_list;

/*
 * Simplified RCU: a grace period ends when no process is inside a
 * read-side critical section. This is intentionally single-CPU and
 * cooperative; it demonstrates the ordering, not production performance.
 */
void
rcu_read_lock(void)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    current->rcu_read_nesting++;
    local_intr_restore(intr_flag);
}

void
rcu_read_unlock(void)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    assert(current->rcu_read_nesting > 0);
    current->rcu_read_nesting--;
    local_intr_restore(intr_flag);
}

static bool
rcu_has_readers(void)
{
    list_entry_t *list = &proc_list, *le = list;
    while ((le = list_next(le)) != list)
    {
        struct proc_struct *proc = le2proc(le, list_link);
        if (proc->rcu_read_nesting > 0)
            return 1;
    }
    return 0;
}

void
synchronize_rcu(void)
{
    while (rcu_has_readers())
        schedule();
    rcu_do_callbacks();
}

void
call_rcu(rcu_head_t *head, void (*func)(rcu_head_t *head))
{
    bool intr_flag;
    local_intr_save(intr_flag);
    head->func = func;
    head->next = rcu_callback_list;
    rcu_callback_list = head;
    local_intr_restore(intr_flag);
}

void
rcu_do_callbacks(void)
{
    if (rcu_has_readers())
        return;
    while (rcu_callback_list != NULL)
    {
        rcu_head_t *head = rcu_callback_list;
        rcu_callback_list = head->next;
        head->next = NULL;
        if (head->func != NULL)
            head->func(head);
    }
}
