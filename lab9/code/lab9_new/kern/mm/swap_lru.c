#include <defs.h>
#include <list.h>
#include <error.h>
#include <swap.h>
#include <swap_lru.h>

static list_entry_t lru_list_head;

/*
 * LRU page replacement (Challenge 1).
 * New/referenced pages move to the tail; the victim is always the head.
 */
static int
_lru_init_mm(struct mm_struct *mm)
{
    list_init(&lru_list_head);
    mm->sm_priv = &lru_list_head;
    return 0;
}

static int
_lru_map_swappable(struct mm_struct *mm, uintptr_t addr,
                   struct Page *page, int swap_in)
{
    list_entry_t *head = (list_entry_t *)mm->sm_priv;
    list_entry_t *entry = &(page->pra_page_link);
    assert(head != NULL && entry != NULL);

    // New/re-inserted pages become the most recently used page.
    list_add_before(head, entry);
    return 0;
}

static int
_lru_swap_out_victim(struct mm_struct *mm, struct Page **ptr_page, int in_tick)
{
    list_entry_t *head = (list_entry_t *)mm->sm_priv;
    assert(head != NULL && ptr_page != NULL);
    assert(in_tick == 0);
    if (list_empty(head))
        return -E_INVAL;

    list_entry_t *entry = list_next(head);
    list_del(entry);
    *ptr_page = le2page(entry, pra_page_link);
    return 0;
}

static int _lru_init(void) { return 0; }
static int _lru_set_unswappable(struct mm_struct *mm, uintptr_t addr)
{
    (void)mm;
    (void)addr;
    return 0;
}
static int _lru_tick_event(struct mm_struct *mm) { (void)mm; return 0; }
static int _lru_check_swap(void) { return 0; }

struct swap_manager swap_manager_lru = {
    .name = "lru swap manager",
    .init = _lru_init,
    .init_mm = _lru_init_mm,
    .tick_event = _lru_tick_event,
    .map_swappable = _lru_map_swappable,
    .set_unswappable = _lru_set_unswappable,
    .swap_out_victim = _lru_swap_out_victim,
    .check_swap = _lru_check_swap,
};
