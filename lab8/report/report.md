# 操作系统实验报告

## 实验基本信息

| 项目 | 内容 |
|------|------|
| **实验名称** | Lab 8: 文件系统 |
| **小组成员** | 2411334-刘宇泽、2410818-李子熹、2411951-赵雨涵 |

### 小组分工

| 成员 | 负责的模块 |
|------|------------|
| 2411334-刘宇泽 | 功能模块一、功能模块三、Challenge 1（PIPE 设计）、Challenge 2（软硬链接设计） |
| 2410818-李子熹 | 功能模块二（SFS 读写） |
| 2411951-赵雨涵 | 测试与验证、报告整理 |

---

## 一、实验目的

1. 理解 VFS、SFS 和文件描述符的分层关系，掌握 `sys_read -> sysfile_read -> file_read -> vop_read -> sfs_read -> sfs_io -> sfs_io_nolock` 的调用链。
2. 实现 SFS 文件读写，处理首块非对齐、中间完整块、尾块非对齐和 EOF 截断。
3. 理解进程文件表 `files_struct` 的创建、复制、共享和释放，掌握 `fork` 时文件表与地址空间的一致性。
4. 实现从文件描述符读取 ELF 的 `load_icode`，建立用户地址空间、用户栈和 argc/argv。
5. 理解 PIPE 与软硬链接的设计要点，能够给出数据结构和同步方案。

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

- **核心主题**：在 Lab 7 的进程、虚拟内存和同步机制之上加入文件系统，让用户程序从 SFS 文件加载并执行。
- **两条主线**：文件读写链 `sys_read -> ... -> sfs_io_nolock`；程序加载链 `fork -> do_execve -> load_icode -> 用户态`。
- **执行链**：`kern_init -> fs_init -> vfs mount disk0 -> proc_init -> user_main -> kernel_execve -> do_execve -> load_icode -> proc_run -> sh`。

### 3.2 功能的逐步实现

1. 先把 Lab 2 至 Lab 7 的物理内存、页表、进程、调度和同步代码补回。
2. 给 PCB 增加 `filesp`，在 `proc_run` 切页表，在 `do_fork` 复制文件表。
3. 实现 `sfs_io_nolock`，让 SFS 文件可以被读写。
4. 实现 `load_icode(fd, argc, kargv)`，从 ELF 文件建立用户地址空间和用户栈。
5. 用 `make grade` 验证 `/canary` 读取、`sh` 启动、`exit/forktest/yield` 执行。

---

## 四、实验内容与实现

### 功能模块一：进程文件表与地址空间的必要更新

**负责人：** 2411334-刘宇泽

##### 模块功能描述

**需要实现/修改的函数：**

```c
static struct proc_struct *alloc_proc(void);
void proc_run(struct proc_struct *proc);
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
```

**功能说明：**

- **作用**：让新进程有确定的文件表初始状态；让进程切换真正加载自己的页表；让 fork 子进程继承或共享文件描述符。
- **主要场景**：内核线程首次创建、用户进程 fork、`CLONE_FS` 共享文件表、复制文件表失败、进程退出释放文件表。
- **交互关系**：依赖 `files_create/dup_files/files_count_inc/dec`、`copy_mm`、`lsatp/flush_tlb`、`proc_run/switch_to`。

##### 最终提示词

````markdown
## 功能模块一：进程文件表与地址空间的必要更新

[PROMPT]
**任务**：修改 `kern/process/proc.c`，补全 Lab 8 的三个更新点：`alloc_proc` 初始化 `filesp`、`proc_run` 切换目标进程页表并刷新 TLB、`do_fork` 复制或共享父进程文件表并在失败路径释放。

**操作要求**：必须在项目中修改真实文件，保留 Lab 4 至 Lab 7 已经完成的 PCB、进程切换、地址空间复制和调度代码，只在 Lab 8 标记附近补充文件表相关逻辑。不能删除已有的 `copy_files()`、`put_files()` 和 `copy_mm()`；失败路径必须按相反顺序释放文件表、内核栈和 PCB。

**输出要求**：直接进行文件操作。`make grade` 的 `sh execve`、`fork / wait / file table` 检查通过。

[RELY]
```c
struct proc_struct {
    // ...
    struct files_struct *filesp;
};

struct files_struct *files_create(void);
void files_destroy(struct files_struct *filesp);
void files_closeall(struct files_struct *filesp);
int dup_files(struct files_struct *to, struct files_struct *from);
int files_count(struct files_struct *filesp);
int files_count_inc(struct files_struct *filesp);
int files_count_dec(struct files_struct *filesp);

#define CLONE_FS 0x00000800
void lsatp(unsigned long pgdir);
void flush_tlb(void);
```

- `files_create()` 创建空文件表；`dup_files()` 复制父进程已打开文件；`files_count_inc/dec` 维护文件表引用计数。
- `alloc_proc()` 中 `filesp = NULL` 表示新 PCB 还没有文件表，不能提前创建或共享。
- `proc_run()` 切到目标进程前必须 `lsatp(next->pgdir)` 并 `flush_tlb()`，否则 CPU 仍使用旧页表。
- `do_fork()` 在 `copy_mm()` 成功后调用 `copy_files(clone_flags, proc)`；`CLONE_FS` 时共享文件表，否则复制。

[GUARANTEE]
```c
static struct proc_struct *alloc_proc(void);
void proc_run(struct proc_struct *proc);
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
```

允许本文件内 `static` 辅助函数；不改变公开接口。

[SPECIFICATION]
## alloc_proc

**Post-Condition**：保留前序实验的 PCB 初始化；`filesp = NULL`，不创建、不共享文件表。

## proc_run

**Post-Condition**：`current = proc`，加载 `proc->pgdir` 到 satp 并刷新 TLB，再 `switch_to`；目标已经是 `current` 时直接返回。

## do_fork

**Post-Condition**：成功时子进程拥有正确的 `filesp`；`CLONE_FS` 共享父文件表并增加引用计数，否则 `files_create + dup_files` 复制。`copy_files` 失败时释放已复制的 mm、内核栈和 PCB；成功路径不遗漏文件表引用计数。

**Requirements**：文件表、页表和进程状态必须一致；失败路径不能释放不存在的文件表。
````

##### 实现迭代过程

##### 第 1 次迭代

**现象与证据**：Lab 8 骨架只保留文件系统和 Lab 8 标记，Lab 2 至 Lab 7 的进程、页表和调度代码需要先补回，否则 `alloc_proc`、`do_fork`、`load_icode` 等符号缺失。

**原因分析**：上下文不完整。Lab 8 的 `filesp` 必须接在 Lab 5/6 的 PCB 初始化后面，`do_fork` 也要复用 Lab 5 的 mm 复制和 Lab 6 的调度字段。

**修改内容**：补回前序实验代码，并在 `alloc_proc` 末尾增加 `proc->filesp = NULL`；在 `proc_init` 中给 idleproc 创建文件表并 `files_count_inc`。

**验证结果**：内核编译启动正常，`check_vmm()` 通过，SFS 挂载成功。

##### 第 2 次迭代

**现象与证据**：`do_fork` 如果不处理文件表，子进程的 `filesp` 为 NULL，`do_execve` 里的 `files_closeall` 和 `files_count` 会访问空指针。

**原因分析**：文件表是进程级资源，必须在 fork 时复制或共享，不能只依赖 `alloc_proc`。

**修改内容**：在 `copy_mm` 成功后调用 `copy_files`；增加 `bad_fork_cleanup_mm` 标签，按 mm、文件表、内核栈、PCB 的顺序回滚；在 `do_exit` 中调用 `put_files(current)`。

**验证结果**：`fork / wait / file table` 检查通过，`forktest pass.` 和 `exit pass.` 输出正常。

**最终结果：**

- `proc_run` 切页表后能正确执行用户程序。
- fork 子进程拥有独立的文件表副本，退出时引用计数正确减少。

---

### 功能模块二：SFS 文件读写

**负责人：** 2410818-李子熹

##### 模块功能描述

**需要实现/修改的函数：**

```c
static int sfs_io_nolock(struct sfs_fs *sfs, struct sfs_inode *sin, void *buf,
                         off_t offset, size_t *alenp, bool write);
```

**功能说明：**

- **作用**：把内存缓冲区和 SFS 磁盘块之间的读写封装成统一函数，供 `sfs_read/sfs_write` 调用。
- **主要场景**：首块非对齐、中间完整块、尾块非对齐、EOF 读取、写扩展文件、跨多个块。
- **交互关系**：依赖 `sfs_bmap_load_nolock`、`sfs_rbuf/wbuf`、`sfs_rblock/wblock`，上层 `sfs_io` 负责 inode 锁和 iobuf 偏移。

##### 最终提示词

````markdown
## 功能模块二：SFS 文件读写

[PROMPT]
**任务**：修改 `kern/fs/sfs/sfs_inode.c`，补全 `sfs_io_nolock()`，实现 SFS 文件在内存缓冲区和磁盘块之间的读写，支持首块非对齐、中间完整块、尾块非对齐和 EOF 截断。

**操作要求**：只修改 `sfs_io_nolock` 区域，保留上层 `sfs_io/sfs_read/sfs_write`。函数内部不能重复获取 inode 锁，必须通过 `sfs_bmap_load_nolock()` 找磁盘块；允许增加本文件的 `static` 辅助函数。

**输出要求**：直接进行文件操作。`make grade` 的 `SFS read path` 检查通过，`/canary` 的 208 字节内容校验正确。

[RELY]
```c
#define SFS_BLKSIZE 4096
#define SFS_MAX_FILE_SIZE (4096 * 1024 * 1024)

struct sfs_disk_inode {
    uint32_t size;
    uint32_t blocks;
    uint16_t type;
    uint32_t direct[SFS_NDIRECT];
    uint32_t indirect;
};

int sfs_rbuf(struct sfs_fs *sfs, void *buf, size_t len, uint32_t blkno, off_t offset);
int sfs_wbuf(struct sfs_fs *sfs, void *buf, size_t len, uint32_t blkno, off_t offset);
int sfs_rblock(struct sfs_fs *sfs, void *buf, uint32_t blkno, uint32_t nblks);
int sfs_wblock(struct sfs_fs *sfs, void *buf, uint32_t blkno, uint32_t nblks);
int sfs_bmap_load_nolock(struct sfs_fs *sfs, struct sfs_inode *sin,
                         uint32_t index, uint32_t *ino_store);
```

- `sfs_rbuf/wbuf` 处理块内偏移，适用于首块和尾块；`sfs_rblock/wblock` 处理连续完整块。
- `sfs_bmap_load_nolock` 把逻辑块号转换为磁盘块号；`din->size` 是文件当前大小。
- 写操作成功扩展文件后要更新 `din->size` 并置 `sin->dirty = 1`；读操作不能扩大文件。

[GUARANTEE]
```c
static int sfs_io_nolock(struct sfs_fs *sfs, struct sfs_inode *sin, void *buf,
                         off_t offset, size_t *alenp, bool write);
```

[SPECIFICATION]
## sfs_io_nolock

**Pre-Condition**：`sin` 不是目录；`offset` 和 `*alenp` 描述一次读写请求。

**Post-Condition**：成功返回 0，`*alenp` 为实际传输字节数；读操作在 `din->size` 处截断；写操作扩展文件并置 dirty。

**Case 1 首块非对齐**：从 `offset % SFS_BLKSIZE` 开始，读到块尾或请求结束；使用 `sfs_rbuf/wbuf`。

**Case 2 中间完整块**：一次读写连续 `nblks` 个块；使用 `sfs_rblock/wblock`。

**Case 3 尾块非对齐**：处理最后一个不足整块的部分；使用 `sfs_rbuf/wbuf`。

**Case 4 参数非法**：`offset < 0`、`offset >= SFS_MAX_FILE_SIZE`、`offset > endpos` 返回 `-E_INVAL`；读越界返回 0 且 `*alenp = 0`。

**Requirements**：遇到映射或磁盘错误立即返回并保留已传输长度；不能绕过 `sfs_bmap_load_nolock`。
````

##### 实现迭代过程

本模块实现一次通过。实现时把一次 I/O 拆成三段：

1. **首块**：`blkoff = offset % SFS_BLKSIZE`，若不为 0，读写 `SFS_BLKSIZE - blkoff`；如果请求只覆盖这一块，长度取 `endpos - offset`。
2. **中间块**：`nblks = endpos / SFS_BLKSIZE - blkno`，一次 `sfs_rblock/wblock` 处理完整块。
3. **尾块**：`endpos % SFS_BLKSIZE` 不为 0 时，读写最后一个不完整块。

**最终结果：**

- `[Test 1] SFS Read: PASS`，`/canary` 的 208 字节全部匹配 `(i * 7 + 11) & 0xff`。
- 文件读取支持跨块和 EOF，写路径更新 `din->size` 和 `sin->dirty`。

---

### 功能模块三：从文件系统加载用户程序

**负责人：** 2411334-刘宇泽

##### 模块功能描述

**需要实现/修改的函数：**

```c
static int load_icode(int fd, int argc, char **kargv);
int do_execve(const char *name, int argc, const char **argv);
static int kernel_execve(const char *name, const char **argv);
```

**功能说明：**

- **作用**：从 SFS 打开 ELF，建立用户 VMA、用户页、用户栈和 argc/argv，设置 trapframe 首次返回 U 态。
- **主要场景**：ELF 头校验、多个 PT_LOAD 段、BSS 清零、参数入栈、页表切换、失败清理。
- **交互关系**：依赖 `load_icode_read`、`mm_create/setup_pgdir/mm_map`、`pgdir_alloc_page`、`copy_to_user`、`lsatp` 和 `sysfile_open`。

##### 最终提示词

````markdown
## 功能模块三：从文件系统加载用户程序

[PROMPT]
**任务**：修改 `kern/process/proc.c`，实现 `load_icode(int fd, int argc, char **kargv)`，从文件描述符读取 ELF，建立用户地址空间、用户栈和 argc/argv，并设置 trapframe 返回用户态。

**操作要求**：只修改 `load_icode` 和必要的 `do_execve/kernel_execve` 衔接；保留 `mm_create`、`setup_pgdir`、`mm_map`、`pgdir_alloc_page` 等既有接口。必须区分 `p_filesz` 和 `p_memsz`，BSS 清零；失败路径释放 VMA、页表、物理页和 mm。

**输出要求**：直接进行文件操作。`make grade` 的 `load_icode / sh runs hello` 通过，`sh` 能执行 `exit`、`hello`、`forktest`、`yield`。

[RELY]
```c
struct elfhdr { uint32_t e_magic; uint64_t e_entry, e_phoff; uint16_t e_phnum; };
struct proghdr { uint32_t p_type, p_flags; uint64_t p_offset, p_va, p_filesz, p_memsz; };

#define ELF_MAGIC 0x464C457F
#define ELF_PT_LOAD 1
#define EXEC_MAX_ARG_NUM 32
#define EXEC_MAX_ARG_LEN 4095
#define USTACKTOP 0x80000000
#define USTACKSIZE (256 * PGSIZE)

static int load_icode_read(int fd, void *buf, size_t len, off_t offset);
int mm_map(struct mm_struct *mm, uintptr_t addr, size_t len,
           uint32_t vm_flags, struct vma_struct **vma_store);
struct Page *pgdir_alloc_page(pde_t *pgdir, uintptr_t la, uint32_t perm);
```

- `load_icode_read` 先 seek 再 read，正好读 `len` 字节。
- `pgdir_alloc_page(mm->pgdir, la, perm)` 分配并映射用户页；`perm` 至少包含 `PTE_U|PTE_V`，按 ELF 段权限加 `PTE_R/W/X`。
- `tf->gpr.a0 = argc`、`tf->gpr.a1 = argv` 是 RISC-V 用户程序 `_start` 读取参数的约定。

[GUARANTEE]
```c
static int load_icode(int fd, int argc, char **kargv);
int do_execve(const char *name, int argc, const char **argv);
static int kernel_execve(const char *name, const char **argv);
```

[SPECIFICATION]
## load_icode

**Pre-Condition**：`current->mm == NULL`，`fd` 已打开 ELF 文件，`argc` 在 `[1, EXEC_MAX_ARG_NUM]`。

**Post-Condition**：当前进程获得新 mm 和页表；每个 PT_LOAD 段有 VMA 和用户页，文件内容复制、BSS 清零；用户栈 VMA 覆盖 `[USTACKTOP-USTACKSIZE, USTACKTOP)`；argc/argv 写入用户栈；trapframe 的 `sp/a0/a1/epc/status` 设置为返回 U 态。

**Case 1 ELF 非法或读取失败**：返回错误码，释放已建立的 VMA、页表、物理页和 mm。

**Case 2 段不是页对齐**：按页分配，首尾页只复制/清零对应区间。

**Case 3 参数过多或栈空间不足**：返回 `-E_NO_MEM`，切换到 `boot_pgdir_pa` 后清理。

## do_execve

**Post-Condition**：复制用户路径和 argv 到内核；释放旧 mm；从路径打开 ELF；调用 `load_icode`；成功后更新进程名，失败走 `do_exit`。

## kernel_execve

**Post-Condition**：在内核栈顶建立新 trapframe，调用 `do_execve` 后通过 `mv sp, tf; j __trapret` 进入用户态。

**Requirements**：文件读、页表切换、trapframe 设置和失败清理必须一致；不能把内核指针直接当用户路径传给 `sysfile_open`。
````

##### 实现迭代过程

##### 第 1 次迭代

**现象与证据**：第一次运行 `sh` 时，每条命令都打印 `error: -3 - invalid parameter`，`hello/exit/forktest/yield` 全部无法执行。

**原因分析**：`do_execve` 把 `kargv[0]`（内核副本）传给 `sysfile_open`，而 `sysfile_open -> copy_path` 会按当前用户 mm 检查路径指针，内核指针被 `user_mem_check` 判为非法，返回 `-E_INVAL`。

**修改内容**：`path` 改用原始用户指针 `argv[0]`；`kargv` 只用于把参数写入用户栈，不再作为路径传给 `sysfile_open`。

**验证结果**：`sh` 能执行 `hello`、`exit`、`forktest`、`yield`，`make grade` 从 55/100 提升到 100/100。

##### 第 2 次迭代

**现象与证据**：`user_main` 的注入测试需要替换 `user_main` 函数体；如果 `proc.c` 顶部保留 `static int user_main(void *arg);` 前向声明，注入器会匹配到声明后的第一个 `{`，误替换 `alloc_proc`。

**原因分析**：注入器用函数签名定位函数体，前向声明没有函数体，导致定位错误。

**修改内容**：删除 `user_main` 的前向声明，只保留函数定义；`kernel_execve` 改为 `mv sp, tf; j __trapret` 的 lab8 版本。

**验证结果**：注入构建成功，`[Test 1] SFS Read: PASS`，`kernel_execve: pid = 2, name = "sh".`。

**最终结果：**

- `load_icode` 能从 fd 读取 ELF，建立用户 VMA 和栈，设置 argc/argv。
- `sh` 能执行 `hello`、`exit`、`forktest`、`yield`，最终 `hello pass.` 和 `init check memory pass.`。

---

### 扩展练习 Challenge 1：UNIX PIPE 机制设计

**负责人：** 2411334-刘宇泽

本 Challenge 按指导书要求给出可落地的设计方案。核心数据结构：

```c
struct pipe_buffer {
    char data[PIPE_SIZE];       // ring buffer, PIPE_SIZE = 4096
    uint32_t read_pos;
    uint32_t write_pos;
    uint32_t count;             // bytes currently buffered
    semaphore_t mutex;          // protects the ring buffer
    semaphore_t not_empty;      // readers wait here
    semaphore_t not_full;       // writers wait here
    int readers, writers;
};
```

接口语义：

- `pipe_read(pipe, buf, len)`：`down(not_empty)` 后在 `mutex` 保护下从 `read_pos` 取数据，`up(not_full)`；缓冲区为空且写端已关闭时返回 0（EOF）。
- `pipe_write(pipe, buf, len)`：`down(not_full)` 后在 `mutex` 保护下写入 `write_pos`，`up(not_empty)`；读端全部关闭时返回 `-E_PIPE`。
- `pipe_close(pipe, is_write_end)`：减少 readers/writers，关闭一侧时唤醒所有等待者，最后一个使用者释放 `pipe_buffer`。

同步要点：`mutex` 保护环形缓冲区；`not_empty/not_full` 用信号量实现阻塞；关闭端必须 `wakeup` 对端，避免永久睡眠；读写端引用计数保证 PIPE 对象在所有 fd 关闭后才释放。syscall 层可复用 `sysfile_pipe(int *fd_store)`，在 `files_struct` 中分配两个 fd，分别设置 `readable/writable`，并让 `vop_read/vop_write` 分派到 `pipe_read/pipe_write`。

### 扩展练习 Challenge 2：软链接与硬链接设计

**负责人：** 2411334-刘宇泽

**硬链接**：SFS inode 已有 `nlinks` 字段。`link(oldpath, newpath)` 在目标目录新增一个 `sfs_disk_entry`，把 `ino` 指向旧 inode，并 `din->nlinks++`；`unlink(path)` 删除目录项并 `nlinks--`，只有 `nlinks == 0` 时才释放 inode 和数据块。硬链接不能跨文件系统，不能指向目录。

**软链接**：新增 inode 类型 `SFS_TYPE_LINK`，inode 数据区保存目标路径字符串。

```c
struct sfs_disk_link {
    uint16_t type;       // SFS_TYPE_LINK
    uint16_t reserved;
    uint32_t nlinks;
    uint32_t size;       // target path length
    char target[FS_MAX_FPATH_LEN];
};
```

`symlink(target, linkpath)` 创建 LINK inode 并写入 target；`readlink` 返回 target；路径解析遇到 LINK inode 时递归解析目标路径，并限制递归深度防止环。软链接可以跨文件系统，目标不存在时仍可创建，访问时才报错。同步上，目录项修改必须在 SFS 目录锁内完成，inode 的 `nlinks` 和引用计数必须原子更新。

---

## 五、测试与验证

### 编译与运行

- `make` 编译链接成功，输出 `ld bin/kernel`。
- `make qemu` 启动后输出 `sfs: mount: 'simple file system'`、`vfs: mount disk0.`、`kernel_execve: pid = 2, name = "sh".` 和 `user sh is running!!!`。

```text
sfs: mount: 'simple file system' (125/375/500)
vfs: mount disk0.
++ setup timer interrupts
kernel_execve: pid = 2, name = "sh".
user sh is running!!!
```

![Lab8 make qemu 启动 sh](images/lab8-qemu.png)

### 自动评分

- `make grade` 实际运行结果为 `Total Score: 100/100`。

```text
  -sh execve:                                OK
  -user sh:                                  OK
  -SFS read path:                            OK
  -load_icode / sh runs hello:               OK
  -fork / wait / file table:                 OK
  -yield / scheduler:                        OK
  -no kernel failures:                       OK
Total Score: 100/100
```

![Lab8 make grade 评分结果](images/lab8-grade.png)

**结果分析：**

- `SFS read path` 通过，说明 `sfs_io_nolock` 的首块/中间块/尾块和 EOF 处理正确。
- `load_icode / sh runs hello` 通过，说明从 fd 读取 ELF、建立用户地址空间和 argc/argv 正确。
- `fork / wait / file table` 通过，说明文件表复制、引用计数和进程回收正常。

### Shell 运行

- `sh` 中执行 `hello` 输出 `Hello world!!.` 和 `hello pass.`。
- 执行 `exit` 输出 `exit pass.`，执行 `forktest` 输出 `forktest pass.`，执行 `yield` 输出 `yield pass.`。
- 最后 `init_main` 输出 `all user-mode processes have quit.` 和 `init check memory pass.`。

Shell 中的 `hello`、`exit`、`forktest`、`yield` 已由 `make grade` 的 `load_icode / sh runs hello`、`fork / wait / file table` 和 `yield / scheduler` 检查覆盖。

---

## 六、实验总结与收获

### 对操作系统的理解

| 本实验知识点 | 对应 OS 原理 | 关系与差异 |
|--------------|--------------|------------|
| `files_struct`、fd、`dup_files` | 进程文件表、fork 继承 | 本实验用引用计数管理文件表；未实现完整 fd 锁和文件锁。 |
| `sfs_io_nolock` 三段式 | 块设备 I/O、文件块映射 | 首尾块用带偏移读写，中间块连续读写；未实现页缓存和预读。 |
| `load_icode(fd, argc, argv)` | ELF 装载、用户栈、参数传递 | 从 SFS 读取 ELF，建立 VMA 和栈；未实现动态链接和按需分页。 |
| PIPE 设计 | 进程间通信、环形缓冲、同步 | 用 mutex + not_empty/not_full 信号量；未在本次代码中落地。 |
| 软硬链接设计 | 目录项、inode、路径解析 | 硬链接复用 nlinks；软链接需要 LINK inode 和递归解析。 |

**OS 原理中重要但本实验未覆盖或只做了简化的知识点：**

- 页缓存、预读、写回和文件系统一致性。
- 完整的 PIPE、FIFO、select/poll 和阻塞 I/O。
- 软链接环检测、跨文件系统链接和权限检查。
- 多核文件系统并发和日志/崩溃恢复。
