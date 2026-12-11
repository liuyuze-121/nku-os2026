#ifndef __KERN_SYNC_RCU_H__
#define __KERN_SYNC_RCU_H__

typedef struct rcu_head {
    struct rcu_head *next;
    void (*func)(struct rcu_head *head);
} rcu_head_t;

void rcu_read_lock(void);
void rcu_read_unlock(void);
void synchronize_rcu(void);
void call_rcu(rcu_head_t *head, void (*func)(rcu_head_t *head));
void rcu_do_callbacks(void);

#endif
