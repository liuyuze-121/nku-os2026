#include <defs.h>
#include <mmu.h>
#include <memlayout.h>
#include <clock.h>
#include <trap.h>
#include <riscv.h>
#include <stdio.h>
#include <assert.h>
#include <console.h>
#include <vmm.h>
#include <kdebug.h>
#include <unistd.h>
#include <syscall.h>
#include <error.h>
#include <sched.h>
#include <sync.h>
#include <sbi.h>
#include <proc.h>

/*
 * trap.c - 中断/异常处理总入口
 * 调用链：硬件 trap -> __alltraps(SAVE_ALL) -> trap(tf) -> trap_dispatch
 *         -> interrupt_handler / exception_handler -> syscall 或进程管理
 *         -> __trapret(RESTORE_ALL) -> sret
 */
// Lab6 的 priority 程序需要约 200 个 tick，EOT 阈值要高于它
#define TICK_NUM 1000

/* 每 TICK_NUM 个时钟中断打印一次；评分模式下跑够 tick 就主动结束 */
static void print_ticks()
{
    cprintf("%d ticks\n", TICK_NUM);
#ifdef DEBUG_GRADE
    cprintf("End of Test.\n");
    panic("EOT: kernel seems ok.");
#endif
}

/* idt_init - initialize IDT to each of the entry points in kern/trap/vectors.S */
void idt_init(void)
{
    extern void __alltraps(void);
    /* Set sscratch register to 0, indicating to exception vector that we are
     * presently executing in the kernel */
    write_csr(sscratch, 0);          // S 态约定：sscratch=0，SAVE_ALL 靠它区分 U/S
    /* Set the exception vector address */
    write_csr(stvec, &__alltraps);   // 所有 trap 的硬件入口地址
    /* Allow kernel to access user memory */
    set_csr(sstatus, SSTATUS_SUM);   // 允许 S 态访问 U 页面，内核才能 copy_to_user 等
}

/* trap_in_kernel - test if trap happened in kernel */
bool trap_in_kernel(struct trapframe *tf)
{
    // SPP=1 表示 trap 前在 S 态；SPP=0 表示来自用户态
    return (tf->status & SSTATUS_SPP) != 0;
}

/* panic 前打印完整现场：32 个通用寄存器 + status/epc/tval/cause */
void print_trapframe(struct trapframe *tf)
{
    cprintf("trapframe at %p\n", tf);
    // cprintf("trapframe at 0x%x\n", tf);
    print_regs(&tf->gpr);
    cprintf("  status   0x%08x\n", tf->status);
    cprintf("  epc      0x%08x\n", tf->epc);
    cprintf("  tval 0x%08x\n", tf->tval);
    cprintf("  cause    0x%08x\n", tf->cause);
}

void print_regs(struct pushregs *gpr)
{
    cprintf("  zero     0x%08x\n", gpr->zero);
    cprintf("  ra       0x%08x\n", gpr->ra);
    cprintf("  sp       0x%08x\n", gpr->sp);
    cprintf("  gp       0x%08x\n", gpr->gp);
    cprintf("  tp       0x%08x\n", gpr->tp);
    cprintf("  t0       0x%08x\n", gpr->t0);
    cprintf("  t1       0x%08x\n", gpr->t1);
    cprintf("  t2       0x%08x\n", gpr->t2);
    cprintf("  s0       0x%08x\n", gpr->s0);
    cprintf("  s1       0x%08x\n", gpr->s1);
    cprintf("  a0       0x%08x\n", gpr->a0);
    cprintf("  a1       0x%08x\n", gpr->a1);
    cprintf("  a2       0x%08x\n", gpr->a2);
    cprintf("  a3       0x%08x\n", gpr->a3);
    cprintf("  a4       0x%08x\n", gpr->a4);
    cprintf("  a5       0x%08x\n", gpr->a5);
    cprintf("  a6       0x%08x\n", gpr->a6);
    cprintf("  a7       0x%08x\n", gpr->a7);
    cprintf("  s2       0x%08x\n", gpr->s2);
    cprintf("  s3       0x%08x\n", gpr->s3);
    cprintf("  s4       0x%08x\n", gpr->s4);
    cprintf("  s5       0x%08x\n", gpr->s5);
    cprintf("  s6       0x%08x\n", gpr->s6);
    cprintf("  s7       0x%08x\n", gpr->s7);
    cprintf("  s8       0x%08x\n", gpr->s8);
    cprintf("  s9       0x%08x\n", gpr->s9);
    cprintf("  s10      0x%08x\n", gpr->s10);
    cprintf("  s11      0x%08x\n", gpr->s11);
    cprintf("  t3       0x%08x\n", gpr->t3);
    cprintf("  t4       0x%08x\n", gpr->t4);
    cprintf("  t5       0x%08x\n", gpr->t5);
    cprintf("  t6       0x%08x\n", gpr->t6);
}

extern struct mm_struct *check_mm_struct;

//lab3 请补充你在lab3中的代码

//lab5 function1 2411334 update exception_handler

static inline size_t
instruction_length(uintptr_t epc)
{
    // 取指令低 16 位：低两位为 11 是 32 位指令，否则是 16 位压缩指令
    uint16_t insn = *(volatile uint16_t *)epc;
    return (insn & 0x3) == 0x3 ? 4 : 2;
}

void interrupt_handler(struct trapframe *tf)
{
    // 中断 cause 最高位是 1，先抹掉才能拿到真实中断号
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << 63);
    switch (cause)
    {
    case IRQ_S_TIMER:
        ticks++;                          // 计时
        clock_set_next_event();           // 重新装下一次时钟
        if (current != NULL)
            run_timer_list();             // Lab7：处理睡眠定时器并驱动调度类 tick
        if (ticks % TICK_NUM == 0)
            print_ticks();
        break;
    case IRQ_S_SOFT:
        cprintf("Supervisor software interrupt\n");
        break;
    case IRQ_S_EXT:
        cprintf("Supervisor external interrupt\n");
        break;
    default:
        cprintf("Unknown interrupt: cause %d\n", (int)cause);
        print_trapframe(tf);
        break;
    }
}

void exception_handler(struct trapframe *tf)
{
    switch (tf->cause)
    {
    case CAUSE_USER_ECALL:
        // 用户 ecall：跳过 ecall 指令本身，再交给 syscall 分发
        tf->epc += 4;
        syscall();
        break;
    case CAUSE_ILLEGAL_INSTRUCTION:
        // 非法指令：按指令长度跳过，避免 sret 后重复触发
        cprintf("Illegal instruction at 0x%016lx\n", tf->epc);
        tf->epc += instruction_length(tf->epc);
        break;
    case CAUSE_BREAKPOINT:
        // 断点：同样跳过这条指令
        cprintf("Breakpoint at 0x%016lx\n", tf->epc);
        tf->epc += instruction_length(tf->epc);
        break;
    case CAUSE_LOAD_PAGE_FAULT:
    case CAUSE_STORE_PAGE_FAULT:
        // 用户态缺页先尝试修复；成功就返回重试原指令，不能加 epc
        if (!trap_in_kernel(tf) && current->mm != NULL &&
            do_pgfault(current->mm, tf->cause, tf->tval) == 0)
        {
            break;
        }
        // Lab9: check_swap/self-test 在 S 态访问受测用户页，也要走 do_pgfault
        if (trap_in_kernel(tf) && check_mm_struct != NULL &&
            do_pgfault(check_mm_struct, tf->cause, tf->tval) == 0)
        {
            break;
        }
        // 修不好：用户态标记退出，交给 trap() 统一 do_exit；内核态缺页直接 panic
        if (!trap_in_kernel(tf))
        {
            cprintf("Page fault at 0x%016lx\n", tf->tval);
            current->flags |= PF_EXITING;
        }
        else
        {
            print_trapframe(tf);
            panic("page fault in kernel mode");
        }
        break;
    default:
        // 未知异常：打印现场后 panic
        print_trapframe(tf);
        panic("unexpected trap");
    }
}

static inline void trap_dispatch(struct trapframe *tf)
{
    // cause 最高位为 1 是中断（有符号看是负数），否则是异常
    if ((intptr_t)tf->cause < 0)
    {
        // interrupts
        interrupt_handler(tf);
    }
    else
    {
        // exceptions
        exception_handler(tf);
    }
}

/* *
 * trap - handles or dispatches an exception/interrupt. if and when trap() returns,
 * the code in kern/trap/trapentry.S restores the old CPU state saved in the
 * trapframe and then uses the iret instruction to return from the exception.
 * */
void trap(struct trapframe *tf)
{
    // dispatch based on what type of trap occurred
    //    cputs("some trap");
    if (current == NULL)
    {
        // 启动极早期，进程管理还没初始化，只做分发
        trap_dispatch(tf);
    }
    else
    {
        struct trapframe *otf = current->tf;
        current->tf = tf;   // 让 syscall()/do_fork 看到本次异常的现场

        bool in_kernel = trap_in_kernel(tf);

        trap_dispatch(tf);

        current->tf = otf;  // 恢复；内核线程被中断时不能永久改 current->tf
        if (!in_kernel)
        {
            // 只有从用户态返回前才处理退出和抢占
            if (current->flags & PF_EXITING)
            {
                do_exit(-E_KILLED);
            }
            if (current->need_resched)
            {
                schedule();
            }
        }
    }
}
