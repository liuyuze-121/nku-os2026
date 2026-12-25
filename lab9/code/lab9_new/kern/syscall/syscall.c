#include <unistd.h>
#include <proc.h>
#include <syscall.h>
#include <trap.h>
#include <stdio.h>
#include <pmm.h>
#include <assert.h>
#include <vmm.h>
#include <error.h>
#include <clock.h>
#include <sysfile.h>
#include <stat.h>
#include <dirent.h>

/*
 * syscall.c - 系统调用分发层
 * 用户 ecall -> exception_handler -> syscall() -> syscalls[num] -> sys_* -> do_*
 * 约定：a0=调用号，a1~a5=参数，返回值写回 trapframe 的 a0
 *
 * 本文件各系统调用的具体作用：
 *   1  exit   结束当前进程：记录退出码、释放用户地址空间、变僵尸、唤醒父进程
 *   2  fork   复制当前进程：新建 PCB/内核栈/用户地址空间，子进程返回 0，父进程拿子 pid
 *   3  wait   等待子进程：已退出就回收 PCB/内核栈并写回退出码，否则睡眠等唤醒
 *   4  exec   用新 ELF 替换当前进程映像：回收旧 mm，建新页表/用户栈，设置新入口
 *   10 yield  主动让出 CPU：置 need_resched，返回用户态前调度
 *   12 kill   终止指定进程：置 PF_EXITING，睡眠中则唤醒，目标下次 trap 时退出
 *   18 getpid 返回当前进程 pid
 *   30 putc   向控制台输出一个字符，是用户 cprintf 的底层
 *   31 pgdir  打印页表信息，调试用
 */
static int sys_exit(uint64_t arg[]);
static int sys_fork(uint64_t arg[]);
static int sys_wait(uint64_t arg[]);
static int sys_exec(uint64_t arg[]);
static int sys_yield(uint64_t arg[]);
static int sys_kill(uint64_t arg[]);
static int sys_getpid(uint64_t arg[]);
static int sys_putc(uint64_t arg[]);
static int sys_pgdir(uint64_t arg[]);
static int sys_open(uint64_t arg[]);
static int sys_close(uint64_t arg[]);
static int sys_read(uint64_t arg[]);
static int sys_write(uint64_t arg[]);
static int sys_seek(uint64_t arg[]);
static int sys_fstat(uint64_t arg[]);
static int sys_fsync(uint64_t arg[]);
static int sys_getcwd(uint64_t arg[]);
static int sys_getdirentry(uint64_t arg[]);
static int sys_dup(uint64_t arg[]);
static int sys_mmap(uint64_t arg[]);
static int sys_munmap(uint64_t arg[]);

/* Lab6：给 priority 用户程序提供时间查询和优先级设置 */
static int sys_gettime(uint64_t arg[])
{
    return (int)ticks * 10;
}

static int sys_lab6_set_priority(uint64_t arg[])
{
    lab6_set_priority((uint32_t)arg[0]);
    return 0;
}

static int sys_sleep(uint64_t arg[])
{
    return do_sleep((unsigned int)arg[0]);
}

static int
sys_open(uint64_t arg[])
{
    return sysfile_open((const char *)arg[0], (uint32_t)arg[1]);
}

static int
sys_close(uint64_t arg[])
{
    return sysfile_close((int)arg[0]);
}

static int
sys_read(uint64_t arg[])
{
    return sysfile_read((int)arg[0], (void *)arg[1], (size_t)arg[2]);
}

static int
sys_write(uint64_t arg[])
{
    return sysfile_write((int)arg[0], (void *)arg[1], (size_t)arg[2]);
}

static int
sys_seek(uint64_t arg[])
{
    return sysfile_seek((int)arg[0], (off_t)arg[1], (int)arg[2]);
}

static int
sys_fstat(uint64_t arg[])
{
    return sysfile_fstat((int)arg[0], (struct stat *)arg[1]);
}

static int
sys_fsync(uint64_t arg[])
{
    return sysfile_fsync((int)arg[0]);
}

static int
sys_getcwd(uint64_t arg[])
{
    return sysfile_getcwd((char *)arg[0], (size_t)arg[1]);
}

static int
sys_getdirentry(uint64_t arg[])
{
    return sysfile_getdirentry((int)arg[0], (struct dirent *)arg[1]);
}

static int
sys_dup(uint64_t arg[])
{
    return sysfile_dup((int)arg[0], (int)arg[1]);
}

static int
sys_mmap(uint64_t arg[])
{
    return sysfile_mmap((uintptr_t)arg[0], (size_t)arg[1], (int)arg[2],
                        (int)arg[3], (int)arg[4], (off_t)arg[5]);
}

static int
sys_munmap(uint64_t arg[])
{
    return sysfile_munmap((uintptr_t)arg[0], (size_t)arg[1]);
}

/* 下标就是系统调用号；未实现或保留的编号表项为 NULL，分发时返回 -E_INVAL */
static int (*syscalls[])(uint64_t arg[]) = {
    [SYS_exit]              sys_exit,
    [SYS_fork]              sys_fork,
    [SYS_wait]              sys_wait,
    [SYS_exec]              sys_exec,
    [SYS_yield]             sys_yield,
    [SYS_kill]              sys_kill,
    [SYS_getpid]            sys_getpid,
    [SYS_putc]              sys_putc,
    [SYS_pgdir]             sys_pgdir,
    [SYS_gettime]           sys_gettime,
    [SYS_lab6_set_priority] sys_lab6_set_priority,
    [SYS_sleep]             sys_sleep,
    [SYS_open]              sys_open,
    [SYS_close]             sys_close,
    [SYS_read]              sys_read,
    [SYS_write]             sys_write,
    [SYS_seek]              sys_seek,
    [SYS_fstat]             sys_fstat,
    [SYS_fsync]             sys_fsync,
    [SYS_getcwd]            sys_getcwd,
    [SYS_getdirentry]       sys_getdirentry,
    [SYS_dup]               sys_dup,
    [SYS_mmap]              sys_mmap,
    [SYS_munmap]            sys_munmap,
};

/* 表长由最大下标决定，当前是 SYS_pgdir=31，所以是 32 项 */
#define NUM_SYSCALLS        ((sizeof(syscalls)) / (sizeof(syscalls[0])))

//lab5 function1 2411334
/*
 * exit：结束当前进程。
 * 流程：释放 mm/页表 -> 置 PROC_ZOMBIE 并记录 exit_code
 *       -> 唤醒正在 WT_CHILD 等待的父进程 -> 把子进程托付给 initproc
 *       -> schedule() 让出 CPU，正常不再返回。
 */
static int
sys_exit(uint64_t arg[])
{
    // 退出码在 arg[0]；do_exit 正常不返回，这里 return 只为类型完整
    return do_exit((int)arg[0]);
}

/*
 * fork：复制当前进程。
 * 流程：alloc_proc -> setup_kstack -> copy_mm 复制用户地址空间
 *       -> copy_thread 复制 trapframe 并把子进程 a0 置 0
 *       -> 子进程入 proc_list，父进程返回子 pid，子进程返回 0。
 * 参数：clone_flags=0 普通进程；stack=父进程用户栈指针；tf=当前 trapframe。
 */
static int
sys_fork(uint64_t arg[])
{
    // clone_flags=0 表示普通 fork；stack 必须传父进程用户栈指针；
    // tf 传当前 trapframe，copy_thread 会复制它并把子进程 a0 改成 0
    return do_fork(0, current->tf->gpr.sp, current->tf);
}

/*
 * wait：等待子进程退出。
 * 流程：若指定子进程已是 ZOMBIE，回收它的 PCB/内核栈并把 exit_code 写回 store；
 *       否则当前进程置 PROC_SLEEPING、wait_state=WT_CHILD 后 schedule 睡眠。
 * 参数：pid=0 等任意子进程，pid>0 等指定子进程；store 可为 NULL。
 */
static int
sys_wait(uint64_t arg[])
{
    int pid = (int)arg[0];
    int *store = (int *)arg[1];
    // store 是内核要写入退出码的用户地址，必须按“可写”检查
    if (store != NULL &&
        !user_mem_check(current->mm, (uintptr_t)store, sizeof(int), 1))
        return -E_INVAL;
    // pid=0 等待任意子进程；pid>0 等待指定子进程
    return do_wait(pid, store);
}

/*
 * exec：用新程序替换当前进程的地址空间和映像。
 * 流程：检查 name/binary 用户指针 -> do_execve 回收旧 mm
 *       -> load_icode 解析 ELF、建页表/用户栈、设置 trapframe 入口。
 * 成功时旧程序不再返回；失败返回负错误码。
 */
static int
sys_exec(uint64_t arg[])
{
    const char *name = (const char *)arg[0];
    int argc = (int)arg[1];
    const char **argv = (const char **)arg[2];
    return do_execve(name, argc, argv);
}

/*
 * yield：主动让出 CPU。
 * 只置 current->need_resched=1，真正的切换在 trap() 返回用户态前调 schedule()。
 */
static int
sys_yield(uint64_t arg[])
{
    // 只置 need_resched；真正的切换在 trap() 返回用户态前调 schedule()
    return do_yield();
}

/*
 * kill：终止指定 pid 的进程。
 * 给目标置 PF_EXITING；如果目标在睡眠就唤醒它；
 * 目标下次从 trap 返回用户态前会走 do_exit。
 */
static int
sys_kill(uint64_t arg[])
{
    // 只给目标进程置 PF_EXITING，目标下次进 trap 时才真正 do_exit
    return do_kill((int)arg[0]);
}

/*
 * getpid：返回当前进程的 pid。
 */
static int
sys_getpid(uint64_t arg[])
{
    // 最直接的一个系统调用：返回当前进程 pid
    return current->pid;
}

/*
 * putc：向控制台输出一个字符。
 * 用户 cprintf 每打印一个字符就调一次，内核最终落到 cputchar。
 */
static int
sys_putc(uint64_t arg[])
{
    // 用户 cprintf 每输出一个字符就进来一次，最后落到控制台
    cputchar((int)arg[0]);
    return 0;
}

/*
 * pgdir：打印当前页表信息，pgdir 测试用。
 */
static int
sys_pgdir(uint64_t arg[])
{
    // pgdir 测试用：打印页表信息
    print_pgdir();
    return 0;
}

/*
 * 系统调用总入口：exception_handler 识别 CAUSE_USER_ECALL 后调用。
 * 从 current->tf 读 a0 作为调用号、a1~a5 作为参数，查表分发，
 * 结果写回 tf->gpr.a0，由 __trapret 的 RESTORE_ALL 装回用户 a0。
 */
void
syscall(void)
{
    struct trapframe *tf = current->tf;
    uint64_t arg[5];
    // a0 是调用号，a1~a5 是参数
    int num = (int)tf->gpr.a0;

    arg[0] = tf->gpr.a1;
    arg[1] = tf->gpr.a2;
    arg[2] = tf->gpr.a3;
    arg[3] = tf->gpr.a4;
    arg[4] = tf->gpr.a5;

    // 三重检查：非负、不越界、表项非空；结果写回 trapframe 的 a0，
    // 由 __trapret 的 RESTORE_ALL 装回用户 a0
    if (num >= 0 && num < NUM_SYSCALLS && syscalls[num] != NULL)
        tf->gpr.a0 = syscalls[num](arg);
    else
        tf->gpr.a0 = -E_INVAL;
}
