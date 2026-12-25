## 功能模块一：Clock 页面置换算法

[PROMPT]
**任务**：修改 `kern/mm/swap_clock.c`，实现 `_clock_init_mm`、`_clock_map_swappable` 和 `_clock_swap_out_victim`，用访问位实现“第二次机会”页面置换。

**操作要求**：只实现 `swap_manager_clock` 的三个接口，保留 FIFO 实现和其他 swap 框架。不能修改 `swap_manager` 结构；`swap_out_victim` 必须在 `in_tick == 0` 下工作，队列为空时返回 `-E_INVAL` 且不修改 `*ptr_page`。

**输出要求**：直接修改真实文件；`make grade` 的 `Clock Page Replacement` 通过。

[RELY]
```c
struct Page {
    // ...
    list_entry_t pra_page_link;
    uintptr_t pra_vaddr;
    int visited;
};

struct mm_struct {
    // ...
    void *sm_priv;
};

#define le2page(le, member) to_struct((le), struct Page, member)
```

- `mm->sm_priv` 指向 Clock 的页面链表头；`page->pra_page_link` 是页面在链表中的节点。
- `page->visited` 是访问位：1 表示最近访问过，换出时清 0 并跳过，形成第二次机会。
- 新页面通过 `swap_map_swappable` 加入可换出集合；`swap_out_victim` 从当前指针开始扫描。

[GUARANTEE]
```c
static int _clock_init_mm(struct mm_struct *mm);
static int _clock_map_swappable(struct mm_struct *mm, uintptr_t addr,
                                struct Page *page, int swap_in);
static int _clock_swap_out_victim(struct mm_struct *mm,
                                  struct Page **ptr_page, int in_tick);
```

[SPECIFICATION]
## _clock_init_mm

**Post-Condition**：链表头初始化，`curr_ptr` 指向头，`mm->sm_priv` 指向链表头。

## _clock_map_swappable

**Post-Condition**：`page->visited = 1`，页面挂到链表尾部，成为可换出页。

## _clock_swap_out_victim

**Pre-Condition**：`in_tick == 0`，`mm->sm_priv` 有效。

**Post-Condition**：从 `curr_ptr` 开始扫描；访问位为 1 的页面清 0 并跳过；访问位为 0 的页面从链表摘除并作为 victim 返回。队列为空返回 `-E_INVAL`，不修改 `*ptr_page`。

**Requirements**：扫描要能回绕；不能返回已摘除或不属于当前链表的页面。

---

## 功能模块二：虚拟内存映射

[PROMPT]
**任务**：修改 `kern/mm/vmm.c`，实现 `do_mmap`，为用户请求创建 VMA，支持匿名映射和文件映射，`addr == 0` 时按 Best-Fit 选择空闲区域。

**操作要求**：只实现 `do_mmap`，不修改系统调用入口和底层页表机制；不要求一次性分配物理页。必须做页对齐、用户地址范围检查、VMA 重叠检查；文件映射要保存 `vm_file` 和 `vm_pgoff` 并增加文件引用计数。

**输出要求**：直接修改真实文件；`make grade` 的 `VMA mmap` 通过。

[RELY]
```c
struct vma_struct {
    struct mm_struct *vm_mm;
    uintptr_t vm_start, vm_end;
    uint32_t vm_flags;
    list_entry_t list_link;
    int vm_pgoff;
    struct file *vm_file;
};

struct mm_struct {
    list_entry_t mmap_list;
    struct vma_struct *mmap_cache;
    int map_count;
};

#define USERBASE 0x00200000
#define USERTOP  0x80000000
#define USER_ACCESS(start, end) \
    (USERBASE <= (start) && (start) < (end) && (end) <= USERTOP)
```

- `vma_create(start, end, flags)` 分配 VMA；`insert_vma_struct` 插入链表并 `map_count++`。
- `find_vma(mm, addr)` 返回包含 addr 的 VMA；`fopen_count_inc(file)` 增加文件打开计数。
- `offset` 必须按页对齐；`vm_pgoff = offset / PGSIZE`。

[GUARANTEE]
```c
uintptr_t do_mmap(struct mm_struct *mm, uintptr_t addr, size_t len,
                  uint32_t vm_flags, struct file *file, off_t offset);
```

[SPECIFICATION]
## do_mmap

**Pre-Condition**：`mm != NULL`，`len > 0`，文件映射的 `offset` 页对齐。

**Post-Condition**：成功返回映射起始虚拟地址；新 VMA 已加入 `mmap_list`，`map_count` 增加；文件映射保存 `vm_file/vm_pgoff` 并增加文件引用。

**Case 1 addr != 0**：按页向下对齐，检查 `USER_ACCESS` 和与已有 VMA 不重叠；不满足返回 `-E_INVAL`。

**Case 2 addr == 0**：遍历所有 VMA 间隙（包括起始和末尾），选择能容纳请求且剩余空间最小的间隙（Best-Fit）；没有合适间隙返回 `-E_NO_MEM`。

**Case 3 匿名映射**：`file == NULL`，`vm_file = NULL`。

**Requirements**：失败不能留下半初始化 VMA；不在 do_mmap 中分配物理页。

---

## 功能模块三：虚拟内存取消映射

[PROMPT]
**任务**：修改 `kern/mm/vmm.c`，实现 `do_munmap`，解除 `[addr, addr+len)` 的 VMA 和页表映射，维护 `map_count` 和文件引用。

**操作要求**：只实现 `do_munmap`；按页对齐；区域必须在用户地址范围；必须找到完整覆盖的 VMA，不能因为部分重叠就删除不匹配的 VMA；使用 `unmap_range` 清理页表，释放 VMA 并更新 `map_count`。

**输出要求**：直接修改真实文件；`make grade` 的 `VMA munmap` 通过。

[RELY]
- `find_vma(mm, addr)` 找包含 addr 的 VMA。
- `unmap_range(mm->pgdir, start, end)` 清除页表映射。
- `list_del(&vma->list_link)` 摘除 VMA；`kfree(vma)` 释放对象。
- `fopen_count_dec(file)` 释放文件映射引用。

[GUARANTEE]
```c
int do_munmap(struct mm_struct *mm, uintptr_t addr, size_t len);
```

[SPECIFICATION]
## do_munmap

**Pre-Condition**：`mm != NULL`，`len > 0`，区域在 `[USERBASE, USERTOP)` 内。

**Post-Condition**：成功返回 0；区域内所有 VMA 被摘除、页表映射被清除、`map_count` 正确减少、文件引用正确释放。

**Case 1 找不到 VMA 或只部分覆盖**：返回 `-E_INVAL`，不删除其他 VMA。

**Case 2 多个 VMA 连续覆盖**：逐个删除，直到覆盖整个区间。

**Requirements**：VMA 链表、页表和 `map_count` 必须一致；不能修改用户态 `munmap` 接口。

---

## 扩展练习 Challenge 1：LRU 页面置换

[PROMPT]
**任务**：新增 `kern/mm/swap_lru.c` 和 `swap_lru.h`，实现不考虑效率的 LRU 页面置换：新页面或再次访问的页面挂到链表尾部，换出时取链表头。

**操作要求**：只新增 LRU 模块，不破坏 Clock/FIFO；`swap_manager_lru` 的接口与现有 `swap_manager` 一致。

**输出要求**：LRU 作为可选 swap manager 能通过 `check_swap()`。

[RELY]
- `lru_list_head` 是 LRU 链表头，尾部是最近使用，头部是最久未使用。
- `map_swappable` 把页面加到尾部；`swap_out_victim` 取头部并 `list_del`。
- 队列为空返回 `-E_INVAL`。

[GUARANTEE]
```c
struct swap_manager swap_manager_lru;
```

[SPECIFICATION]
## swap_manager_lru

**Post-Condition**：`init_mm` 初始化链表；`map_swappable` 把页面放到尾部；`swap_out_victim` 摘除并返回头部页面；空队列失败。

---

## 扩展练习 Challenge 2：共享内存映射

[PROMPT]
**任务**：在 `do_mmap` 和缺页处理的基础上支持 `MAP_SHARED` 文件映射：多个进程映射同一文件的同一页时共享同一物理页，写入对其他映射者可见；`MAP_PRIVATE` 保持写时复制。

**操作要求**：只扩展 VMA 标志、`do_mmap`、`do_pgfault` 和 `do_munmap`；不改变系统调用接口。为共享页建立引用计数，最后一个映射解除时释放。

**输出要求**：共享映射的多个进程能看到彼此的写入；私有映射互不影响。

[RELY]
- `MAP_SHARED` / `MAP_PRIVATE` 由 `libs/unistd.h` 定义；VMA 需要新增 `VM_SHARED` 标志。
- 共享页缓存可用 `(inode, offset)` 作为键，`struct shared_page { struct inode *node; off_t offset; struct Page *page; int ref; list_entry_t link; }`。
- `do_pgfault` 遇到 `VM_SHARED` 文件页时先查缓存，命中则 `page_insert` 同一物理页；未命中则分配、读文件、插入缓存。
- `do_munmap` 对共享页减少引用，最后一个引用释放页和缓存项。

[GUARANTEE]
```c
uintptr_t do_mmap(struct mm_struct *mm, uintptr_t addr, size_t len,
                  uint32_t vm_flags, struct file *file, off_t offset);
int do_pgfault(struct mm_struct *mm, uint32_t error_code, uintptr_t addr);
int do_munmap(struct mm_struct *mm, uintptr_t addr, size_t len);
```

[SPECIFICATION]
## 共享映射

**Case 1 MAP_SHARED 文件页**：多个 VMA 指向同一 `(node, offset)` 的缓存页；写入直接修改共享页。

**Case 2 MAP_PRIVATE 文件页**：每个进程拥有独立页；写入不反映到文件或其他进程。

**Case 3 munmap**：减少共享页引用；最后一个映射者释放页和缓存项。

**Requirements**：共享页引用计数、页表和 VMA 必须一致；缺页路径不能重复分配同一文件页。
