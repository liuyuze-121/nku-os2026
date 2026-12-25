# 操作系统实验报告

## 实验基本信息

| 项目 | 内容 |
|------|------|
| **实验名称** | Lab 9: 页面置换与内存映射 |
| **小组成员** | 2411334-刘宇泽、2410818-李子熹、2411951-赵雨涵 |

### 小组分工

| 成员 | 负责的模块 |
|------|------------|
| 2411334-刘宇泽 | 功能模块二（do_mmap）、Challenge 1（LRU）、Challenge 2（共享 mmap 设计） |
| 2410818-李子熹 | 功能模块三（do_munmap） |
| 2411951-赵雨涵 | 功能模块一（Clock）、测试与验证、报告整理 |

---

## 一、实验目的

1. 理解页面置换算法，掌握 Clock 算法用访问位实现“第二次机会”的方法。
2. 理解 VMA 的组织方式，掌握 `do_mmap` 的地址对齐、Best-Fit 空闲区选择和文件映射。
3. 理解 `do_munmap` 如何保持 VMA、页表和 `map_count` 一致。
4. 了解 LRU 页面置换和共享内存映射的设计与实现要点。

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

- **核心主题**：在 Lab 8 的文件系统和虚拟内存基础上加入页面置换和 `mmap`。
- **两条主线**：Clock/LRU 页面置换；VMA 的 `mmap/munmap` 生命周期。
- **执行链**：`swap_init -> swap_manager_clock -> do_pgfault -> swap_out/swap_in`；`sys_mmap -> do_mmap -> do_pgfault -> do_munmap`。

### 3.2 功能的逐步实现

1. 补回 Lab 2 至 Lab 8 的物理内存、页表、进程、文件系统和 SFS 代码。
2. 给 `struct Page` 增加 `visited` 访问位，实现 Clock 的三个接口并把 `swap_init` 切换到 Clock。
3. 实现 `do_mmap`：页对齐、用户地址检查、Best-Fit 空闲区、VMA 创建和文件引用。
4. 实现 `do_munmap`：按 VMA 清理页表、释放 VMA、更新 `map_count`。
5. 实现 LRU 作为可选 swap manager，并用 `check_swap()` 验证。

---

## 四、实验内容与实现

### 功能模块一：Clock 页面置换算法

**负责人：** 2411951-赵雨涵

##### 模块功能描述

**需要实现/修改的函数：**

```c
static int _clock_init_mm(struct mm_struct *mm);
static int _clock_map_swappable(struct mm_struct *mm, uintptr_t addr,
                                struct Page *page, int swap_in);
static int _clock_swap_out_victim(struct mm_struct *mm,
                                  struct Page **ptr_page, int in_tick);
```

**功能说明：**

- **作用**：在物理内存不足时，按访问位选择页面换出。访问位为 1 的页面获得第二次机会。
- **主要场景**：新页面加入、页面被再次访问、扫描回绕、队列为空。
- **交互关系**：依赖 `mm->sm_priv`、`page->pra_page_link`、`page->visited`，由 `swap_out()` 调用。

##### 最终提示词

````markdown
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
````

##### 实现迭代过程

##### 第 1 次迭代

**现象与证据**：第一次实现后在 `check_swap()` 中，内核在访问 0x1000 时 panic `page fault in kernel mode`。

**原因分析**：`check_swap()` 在 S 态访问受测用户页，`trap.c` 原来只对用户态缺页调用 `do_pgfault`，内核态缺页直接 panic。

**修改内容**：在 `trap.c` 的缺页分支增加判断：`trap_in_kernel(tf) && check_mm_struct != NULL` 时调用 `do_pgfault(check_mm_struct, ...)`；成功则返回重试。

**验证结果**：`check_swap()` 能完成换出和换入，输出 `check_swap() succeeded!`。

##### 第 2 次迭代

**现象与证据**：注入测试的最后一个用例在空队列上调用 `swap_out_victim`，要求失败时保持 `*ptr_page` 不变；原实现先把它置空，测试失败。

**原因分析**：失败路径不应修改输出参数。

**修改内容**：删除函数开头的 `*ptr_page = NULL`，只在成功摘除页面后写 `*ptr_page`。

**验证结果**：`[Test 1] Clock Page Replacement: PASS (40/40)`。

**最终结果：**

- `swap_init` 输出 `SWAP: manager = clock swap manager`。
- `check_swap()` 和注入的 Clock 测试全部通过。

---

### 功能模块二：虚拟内存映射

**负责人：** 2411334-刘宇泽

##### 模块功能描述

**需要实现/修改的函数：**

```c
uintptr_t do_mmap(struct mm_struct *mm, uintptr_t addr, size_t len,
                  uint32_t vm_flags, struct file *file, off_t offset);
```

**功能说明：**

- **作用**：为用户请求创建 VMA，支持匿名映射和文件映射；`addr == 0` 时用 Best-Fit 找空闲区。
- **主要场景**：指定地址、自动选址、文件映射、匿名映射、地址重叠、无可用间隙。
- **交互关系**：依赖 `vma_create`、`insert_vma_struct`、`find_vma`、`fopen_count_inc`，为 `do_pgfault` 提供 VMA。

##### 最终提示词

````markdown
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
````

##### 实现迭代过程

本模块实现一次通过。关键点是 Best-Fit：

1. 从 `USERBASE` 开始，用 `cursor` 记录已扫描到的高地址。
2. 每遇到一个 VMA，如果 `vma->vm_start - cursor >= mlen`，说明这是一个候选间隙，记录剩余空间最小的那个。
3. 扫描结束后再检查最后一个 VMA 到 `USERTOP` 的间隙。
4. 选中 `best` 后再创建 VMA，避免先创建再回滚。

文件映射分支保存 `vm_file`、`vm_pgoff` 并 `fopen_count_inc(file)`；失败路径不插入 VMA。

**最终结果：**

- `[Test 2] VMA mmap: PASS (30/30)`，覆盖指定地址、Best-Fit、文件映射和重叠拒绝。

---

### 功能模块三：虚拟内存取消映射

**负责人：** 2410818-李子熹

##### 模块功能描述

**需要实现/修改的函数：**

```c
int do_munmap(struct mm_struct *mm, uintptr_t addr, size_t len);
```

**功能说明：**

- **作用**：解除 VMA 和页表映射，释放 VMA 对象，维护 `map_count` 和文件引用。
- **主要场景**：完整删除一个 VMA、连续删除多个 VMA、地址不在 VMA、部分重叠。
- **交互关系**：依赖 `find_vma`、`unmap_range`、`list_del`、`kfree`、`fopen_count_dec`。

##### 最终提示词

````markdown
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
````

##### 实现迭代过程

本模块实现一次通过。实现采用“只删除完整 VMA”的策略：循环调用 `find_vma(mm, start)`，要求 `vma->vm_start <= start` 且 `vma->vm_end <= end`；如果 VMA 只与解除区间部分重叠，直接返回 `-E_INVAL`，避免拆分 VMA 导致页表和链表不一致。删除时先保存 `vma_end`，再 `unmap_range`、减少文件引用、`list_del`、`kfree`，最后把 `start` 推进到 `vma_end`。

**最终结果：**

- `[Test 3] VMA munmap: PASS (30/30)`，覆盖完整删除、多 VMA 删除、非法地址和部分重叠拒绝。

---

### 扩展练习 Challenge 1：LRU 页面置换

**负责人：** 2411334-刘宇泽

新增 `kern/mm/swap_lru.c` 和 `swap_lru.h`，实现不考虑效率的 LRU：

- `_lru_init_mm` 初始化 `lru_list_head`，`mm->sm_priv` 指向它。
- `_lru_map_swappable` 把新页面挂到链表尾部（最近使用）。
- `_lru_swap_out_victim` 取链表头（最久未使用），`list_del` 后返回。
- 空队列返回 `-E_INVAL`。

为了验证，把 `swap_init()` 临时切换到 `swap_manager_lru` 运行 `check_swap()`，实际输出：

```text
SWAP: manager = lru swap manager
BEGIN check_swap: count 1, total 31456
set up init env for check_swap begin!
set up init env for check_swap over!
check_swap() succeeded!
```

验证后把默认 manager 恢复为 Clock，保证 Lab 9 评分仍测试 Clock。

### 扩展练习 Challenge 2：共享内存映射

**负责人：** 2411334-刘宇泽

在 `do_mmap/do_pgfault/do_munmap` 上扩展 `MAP_SHARED`，代码已加入 `VM_SHARED` 标志和共享页缓存：

```c
struct shared_page {
    struct inode *node;
    off_t offset;
    struct Page *page;
    int ref;
    list_entry_t link;
};
```

`sysfile_mmap` 根据 `MAP_SHARED` 设置 `VM_SHARED`；`do_pgfault` 对共享文件页先按 `(node, offset)` 查缓存，命中则把同一物理页 `page_insert` 到当前进程，未命中则分配、读文件并插入缓存；`do_munmap` 减少共享页引用，最后一个引用释放页和缓存项。`MAP_PRIVATE` 保持每个进程独立页，写入不反映到文件或其他进程。

当前实现用全局 `shared_page_list` 保存缓存项，`sp->ref` 同时记录页表引用和缓存引用；`munmap` 先 `unmap_range` 再递减缓存引用。同步上，生产实现还需要一把全局锁保护 `(node, offset)` 查找和插入，并处理写回脏页；本实验的单核测试场景暂未加入写回线程。

---

## 五、测试与验证

### 编译与运行

- `make` 编译链接成功，输出 `ld bin/kernel`。
- `make qemu` 启动后输出 `SWAP: manager = clock swap manager`，完成 `check_swap()` 后进入 `sh`。

![Lab9 make qemu 启动与 check_swap](images/lab9-qemu.png)

### 自动评分

- `make grade` 实际运行结果为 `Total Score: 100/100`。

```text
  -check Clock replacement: [Test 1] Clock Page Replacement: PASS (40/40)
  -check VMA mmap: [Test 2] VMA mmap: PASS (30/30)
  -check VMA munmap: [Test 3] VMA munmap: PASS (30/30)
Total Score: 100/100
```

![Lab9 make grade 评分结果](images/lab9-grade.png)

**结果分析：**

- Clock 测试覆盖空队列失败、访问位清 0、回绕、重复注册和失败不修改输出参数。
- mmap 测试覆盖指定地址、Best-Fit、文件映射和重叠拒绝。
- munmap 测试覆盖完整删除、多 VMA、非法地址和部分重叠拒绝。

### LRU 验证

切换到 `swap_manager_lru` 后运行 `check_swap()`，输出 `check_swap() succeeded!`，说明 LRU 链表顺序和 victim 选择正确。

![Lab9 LRU 模式运行结果](images/lab9-lru.png)

---

## 六、实验总结与收获

### 对操作系统的理解

| 本实验知识点 | 对应 OS 原理 | 关系与差异 |
|--------------|--------------|------------|
| Clock 访问位、第二次机会 | 页面置换、局部性 | 用软件 `visited` 模拟硬件访问位；未实现多级 Clock 和老化。 |
| LRU 链表 | 最近最少使用 | 链表实现简单但每次访问开销大；生产系统用近似 LRU。 |
| Best-Fit VMA 分配 | 虚拟地址空间管理 | 遍历所有间隙选最小剩余；未实现红黑树和地址空间碎片整理。 |
| mmap/munmap | 文件映射、按需分页 | 缺页时读文件；未实现页缓存、写回和共享映射完整落地。 |
| 共享页引用计数 | 共享内存、COW | 已加入 `(node, offset)` 共享页缓存和引用计数；未实现脏页写回和全局锁。 |

**OS 原理中重要但本实验未覆盖或只做了简化的知识点：**

- 页缓存、回写、脏页回收和文件一致性。
- 多级页表、反向映射和页面迁移。
- 完整的共享内存、COW 和 mmap 权限组合。
- 多核 TLB shootdown 和并发 mmap 锁。
