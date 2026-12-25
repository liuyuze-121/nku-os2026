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

---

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

---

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
