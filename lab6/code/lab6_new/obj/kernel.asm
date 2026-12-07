
bin/kernel:     file format elf64-littleriscv


Disassembly of section .text:

ffffffffc0200000 <kern_entry>:
    .globl kern_entry
kern_entry:
    # a0: hartid
    # a1: dtb physical address
    # save hartid and dtb address
    la t0, boot_hartid
ffffffffc0200000:	0000c297          	auipc	t0,0xc
ffffffffc0200004:	00028293          	mv	t0,t0
    sd a0, 0(t0)
ffffffffc0200008:	00a2b023          	sd	a0,0(t0) # ffffffffc020c000 <boot_hartid>
    la t0, boot_dtb
ffffffffc020000c:	0000c297          	auipc	t0,0xc
ffffffffc0200010:	ffc28293          	addi	t0,t0,-4 # ffffffffc020c008 <boot_dtb>
    sd a1, 0(t0)
ffffffffc0200014:	00b2b023          	sd	a1,0(t0)

    # t0 := 三级页表的虚拟地址
    lui     t0, %hi(boot_page_table_sv39)
ffffffffc0200018:	c020b2b7          	lui	t0,0xc020b
    # t1 := 0xffffffff40000000 即虚实映射偏移量
    li      t1, 0xffffffffc0000000 - 0x80000000
ffffffffc020001c:	ffd0031b          	addiw	t1,zero,-3
ffffffffc0200020:	037a                	slli	t1,t1,0x1e
    # t0 减去虚实映射偏移量 0xffffffff40000000，变为三级页表的物理地址
    sub     t0, t0, t1
ffffffffc0200022:	406282b3          	sub	t0,t0,t1
    # t0 >>= 12，变为三级页表的物理页号
    srli    t0, t0, 12
ffffffffc0200026:	00c2d293          	srli	t0,t0,0xc

    # t1 := 8 << 60，设置 satp 的 MODE 字段为 Sv39
    li      t1, 8 << 60
ffffffffc020002a:	fff0031b          	addiw	t1,zero,-1
ffffffffc020002e:	137e                	slli	t1,t1,0x3f
    # 将刚才计算出的预设三级页表物理页号附加到 satp 中
    or      t0, t0, t1
ffffffffc0200030:	0062e2b3          	or	t0,t0,t1
    # 将算出的 t0(即新的MODE|页表基址物理页号) 覆盖到 satp 中
    csrw    satp, t0
ffffffffc0200034:	18029073          	csrw	satp,t0
    # 使用 sfence.vma 指令刷新 TLB
    sfence.vma
ffffffffc0200038:	12000073          	sfence.vma
    # 从此，我们给内核搭建出了一个完美的虚拟内存空间！
    #nop # 可能映射的位置有些bug。。插入一个nop
    
    # 我们在虚拟内存空间中：随意将 sp 设置为虚拟地址！
    lui sp, %hi(bootstacktop)
ffffffffc020003c:	c020b137          	lui	sp,0xc020b

    # 我们在虚拟内存空间中：随意跳转到虚拟地址！
    # 跳转到 kern_init
    lui t0, %hi(kern_init)
ffffffffc0200040:	c02002b7          	lui	t0,0xc0200
    addi t0, t0, %lo(kern_init)
ffffffffc0200044:	04a28293          	addi	t0,t0,74 # ffffffffc020004a <kern_init>
    jr t0
ffffffffc0200048:	8282                	jr	t0

ffffffffc020004a <kern_init>:
void grade_backtrace(void);

int kern_init(void)
{
    extern char edata[], end[];
    memset(edata, 0, end - edata);
ffffffffc020004a:	000c2517          	auipc	a0,0xc2
ffffffffc020004e:	6d650513          	addi	a0,a0,1750 # ffffffffc02c2720 <buf>
ffffffffc0200052:	000c7617          	auipc	a2,0xc7
ffffffffc0200056:	bc660613          	addi	a2,a2,-1082 # ffffffffc02c6c18 <end>
{
ffffffffc020005a:	1141                	addi	sp,sp,-16
    memset(edata, 0, end - edata);
ffffffffc020005c:	8e09                	sub	a2,a2,a0
ffffffffc020005e:	4581                	li	a1,0
{
ffffffffc0200060:	e406                	sd	ra,8(sp)
    memset(edata, 0, end - edata);
ffffffffc0200062:	491050ef          	jal	ra,ffffffffc0205cf2 <memset>
    cons_init(); // init the console
ffffffffc0200066:	4e0000ef          	jal	ra,ffffffffc0200546 <cons_init>

    const char *message = "(THU.CST) os is loading ...";
    cprintf("%s\n\n", message);
ffffffffc020006a:	00006597          	auipc	a1,0x6
ffffffffc020006e:	cb658593          	addi	a1,a1,-842 # ffffffffc0205d20 <etext+0x4>
ffffffffc0200072:	00006517          	auipc	a0,0x6
ffffffffc0200076:	cce50513          	addi	a0,a0,-818 # ffffffffc0205d40 <etext+0x24>
ffffffffc020007a:	11e000ef          	jal	ra,ffffffffc0200198 <cprintf>

    print_kerninfo();
ffffffffc020007e:	162000ef          	jal	ra,ffffffffc02001e0 <print_kerninfo>

    // grade_backtrace();

    dtb_init(); // init dtb
ffffffffc0200082:	536000ef          	jal	ra,ffffffffc02005b8 <dtb_init>

    pmm_init(); // init physical memory management
ffffffffc0200086:	071020ef          	jal	ra,ffffffffc02028f6 <pmm_init>

    pic_init(); // init interrupt controller
ffffffffc020008a:	0eb000ef          	jal	ra,ffffffffc0200974 <pic_init>
    idt_init(); // init interrupt descriptor table
ffffffffc020008e:	0e9000ef          	jal	ra,ffffffffc0200976 <idt_init>

    vmm_init(); // init virtual memory management
ffffffffc0200092:	267030ef          	jal	ra,ffffffffc0203af8 <vmm_init>
    sched_init();
ffffffffc0200096:	470050ef          	jal	ra,ffffffffc0205506 <sched_init>
    proc_init(); // init process table
ffffffffc020009a:	025040ef          	jal	ra,ffffffffc02048be <proc_init>

    clock_init();  // init clock interrupt
ffffffffc020009e:	460000ef          	jal	ra,ffffffffc02004fe <clock_init>
    intr_enable(); // enable irq interrupt
ffffffffc02000a2:	0c7000ef          	jal	ra,ffffffffc0200968 <intr_enable>

    cpu_idle(); // run idle process
ffffffffc02000a6:	5fb040ef          	jal	ra,ffffffffc0204ea0 <cpu_idle>

ffffffffc02000aa <readline>:
 * The readline() function returns the text of the line read. If some errors
 * are happened, NULL is returned. The return value is a global variable,
 * thus it should be copied before it is used.
 * */
char *
readline(const char *prompt) {
ffffffffc02000aa:	715d                	addi	sp,sp,-80
ffffffffc02000ac:	e486                	sd	ra,72(sp)
ffffffffc02000ae:	e0a6                	sd	s1,64(sp)
ffffffffc02000b0:	fc4a                	sd	s2,56(sp)
ffffffffc02000b2:	f84e                	sd	s3,48(sp)
ffffffffc02000b4:	f452                	sd	s4,40(sp)
ffffffffc02000b6:	f056                	sd	s5,32(sp)
ffffffffc02000b8:	ec5a                	sd	s6,24(sp)
ffffffffc02000ba:	e85e                	sd	s7,16(sp)
    if (prompt != NULL) {
ffffffffc02000bc:	c901                	beqz	a0,ffffffffc02000cc <readline+0x22>
ffffffffc02000be:	85aa                	mv	a1,a0
        cprintf("%s", prompt);
ffffffffc02000c0:	00006517          	auipc	a0,0x6
ffffffffc02000c4:	c8850513          	addi	a0,a0,-888 # ffffffffc0205d48 <etext+0x2c>
ffffffffc02000c8:	0d0000ef          	jal	ra,ffffffffc0200198 <cprintf>
readline(const char *prompt) {
ffffffffc02000cc:	4481                	li	s1,0
    while (1) {
        c = getchar();
        if (c < 0) {
            return NULL;
        }
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000ce:	497d                	li	s2,31
            cputchar(c);
            buf[i ++] = c;
        }
        else if (c == '\b' && i > 0) {
ffffffffc02000d0:	49a1                	li	s3,8
            cputchar(c);
            i --;
        }
        else if (c == '\n' || c == '\r') {
ffffffffc02000d2:	4aa9                	li	s5,10
ffffffffc02000d4:	4b35                	li	s6,13
            buf[i ++] = c;
ffffffffc02000d6:	000c2b97          	auipc	s7,0xc2
ffffffffc02000da:	64ab8b93          	addi	s7,s7,1610 # ffffffffc02c2720 <buf>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000de:	3fe00a13          	li	s4,1022
        c = getchar();
ffffffffc02000e2:	0ee000ef          	jal	ra,ffffffffc02001d0 <getchar>
        if (c < 0) {
ffffffffc02000e6:	00054a63          	bltz	a0,ffffffffc02000fa <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000ea:	00a95a63          	bge	s2,a0,ffffffffc02000fe <readline+0x54>
ffffffffc02000ee:	029a5263          	bge	s4,s1,ffffffffc0200112 <readline+0x68>
        c = getchar();
ffffffffc02000f2:	0de000ef          	jal	ra,ffffffffc02001d0 <getchar>
        if (c < 0) {
ffffffffc02000f6:	fe055ae3          	bgez	a0,ffffffffc02000ea <readline+0x40>
            return NULL;
ffffffffc02000fa:	4501                	li	a0,0
ffffffffc02000fc:	a091                	j	ffffffffc0200140 <readline+0x96>
        else if (c == '\b' && i > 0) {
ffffffffc02000fe:	03351463          	bne	a0,s3,ffffffffc0200126 <readline+0x7c>
ffffffffc0200102:	e8a9                	bnez	s1,ffffffffc0200154 <readline+0xaa>
        c = getchar();
ffffffffc0200104:	0cc000ef          	jal	ra,ffffffffc02001d0 <getchar>
        if (c < 0) {
ffffffffc0200108:	fe0549e3          	bltz	a0,ffffffffc02000fa <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc020010c:	fea959e3          	bge	s2,a0,ffffffffc02000fe <readline+0x54>
ffffffffc0200110:	4481                	li	s1,0
            cputchar(c);
ffffffffc0200112:	e42a                	sd	a0,8(sp)
ffffffffc0200114:	0ba000ef          	jal	ra,ffffffffc02001ce <cputchar>
            buf[i ++] = c;
ffffffffc0200118:	6522                	ld	a0,8(sp)
ffffffffc020011a:	009b87b3          	add	a5,s7,s1
ffffffffc020011e:	2485                	addiw	s1,s1,1
ffffffffc0200120:	00a78023          	sb	a0,0(a5)
ffffffffc0200124:	bf7d                	j	ffffffffc02000e2 <readline+0x38>
        else if (c == '\n' || c == '\r') {
ffffffffc0200126:	01550463          	beq	a0,s5,ffffffffc020012e <readline+0x84>
ffffffffc020012a:	fb651ce3          	bne	a0,s6,ffffffffc02000e2 <readline+0x38>
            cputchar(c);
ffffffffc020012e:	0a0000ef          	jal	ra,ffffffffc02001ce <cputchar>
            buf[i] = '\0';
ffffffffc0200132:	000c2517          	auipc	a0,0xc2
ffffffffc0200136:	5ee50513          	addi	a0,a0,1518 # ffffffffc02c2720 <buf>
ffffffffc020013a:	94aa                	add	s1,s1,a0
ffffffffc020013c:	00048023          	sb	zero,0(s1)
            return buf;
        }
    }
}
ffffffffc0200140:	60a6                	ld	ra,72(sp)
ffffffffc0200142:	6486                	ld	s1,64(sp)
ffffffffc0200144:	7962                	ld	s2,56(sp)
ffffffffc0200146:	79c2                	ld	s3,48(sp)
ffffffffc0200148:	7a22                	ld	s4,40(sp)
ffffffffc020014a:	7a82                	ld	s5,32(sp)
ffffffffc020014c:	6b62                	ld	s6,24(sp)
ffffffffc020014e:	6bc2                	ld	s7,16(sp)
ffffffffc0200150:	6161                	addi	sp,sp,80
ffffffffc0200152:	8082                	ret
            cputchar(c);
ffffffffc0200154:	4521                	li	a0,8
ffffffffc0200156:	078000ef          	jal	ra,ffffffffc02001ce <cputchar>
            i --;
ffffffffc020015a:	34fd                	addiw	s1,s1,-1
ffffffffc020015c:	b759                	j	ffffffffc02000e2 <readline+0x38>

ffffffffc020015e <cputch>:
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt)
{
ffffffffc020015e:	1141                	addi	sp,sp,-16
ffffffffc0200160:	e022                	sd	s0,0(sp)
ffffffffc0200162:	e406                	sd	ra,8(sp)
ffffffffc0200164:	842e                	mv	s0,a1
    cons_putc(c);
ffffffffc0200166:	3e2000ef          	jal	ra,ffffffffc0200548 <cons_putc>
    (*cnt)++;
ffffffffc020016a:	401c                	lw	a5,0(s0)
}
ffffffffc020016c:	60a2                	ld	ra,8(sp)
    (*cnt)++;
ffffffffc020016e:	2785                	addiw	a5,a5,1
ffffffffc0200170:	c01c                	sw	a5,0(s0)
}
ffffffffc0200172:	6402                	ld	s0,0(sp)
ffffffffc0200174:	0141                	addi	sp,sp,16
ffffffffc0200176:	8082                	ret

ffffffffc0200178 <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int vcprintf(const char *fmt, va_list ap)
{
ffffffffc0200178:	1101                	addi	sp,sp,-32
ffffffffc020017a:	862a                	mv	a2,a0
ffffffffc020017c:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc020017e:	00000517          	auipc	a0,0x0
ffffffffc0200182:	fe050513          	addi	a0,a0,-32 # ffffffffc020015e <cputch>
ffffffffc0200186:	006c                	addi	a1,sp,12
{
ffffffffc0200188:	ec06                	sd	ra,24(sp)
    int cnt = 0;
ffffffffc020018a:	c602                	sw	zero,12(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc020018c:	742050ef          	jal	ra,ffffffffc02058ce <vprintfmt>
    return cnt;
}
ffffffffc0200190:	60e2                	ld	ra,24(sp)
ffffffffc0200192:	4532                	lw	a0,12(sp)
ffffffffc0200194:	6105                	addi	sp,sp,32
ffffffffc0200196:	8082                	ret

ffffffffc0200198 <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int cprintf(const char *fmt, ...)
{
ffffffffc0200198:	711d                	addi	sp,sp,-96
    va_list ap;
    int cnt;
    va_start(ap, fmt);
ffffffffc020019a:	02810313          	addi	t1,sp,40 # ffffffffc020b028 <boot_page_table_sv39+0x28>
{
ffffffffc020019e:	8e2a                	mv	t3,a0
ffffffffc02001a0:	f42e                	sd	a1,40(sp)
ffffffffc02001a2:	f832                	sd	a2,48(sp)
ffffffffc02001a4:	fc36                	sd	a3,56(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02001a6:	00000517          	auipc	a0,0x0
ffffffffc02001aa:	fb850513          	addi	a0,a0,-72 # ffffffffc020015e <cputch>
ffffffffc02001ae:	004c                	addi	a1,sp,4
ffffffffc02001b0:	869a                	mv	a3,t1
ffffffffc02001b2:	8672                	mv	a2,t3
{
ffffffffc02001b4:	ec06                	sd	ra,24(sp)
ffffffffc02001b6:	e0ba                	sd	a4,64(sp)
ffffffffc02001b8:	e4be                	sd	a5,72(sp)
ffffffffc02001ba:	e8c2                	sd	a6,80(sp)
ffffffffc02001bc:	ecc6                	sd	a7,88(sp)
    va_start(ap, fmt);
ffffffffc02001be:	e41a                	sd	t1,8(sp)
    int cnt = 0;
ffffffffc02001c0:	c202                	sw	zero,4(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02001c2:	70c050ef          	jal	ra,ffffffffc02058ce <vprintfmt>
    cnt = vcprintf(fmt, ap);
    va_end(ap);
    return cnt;
}
ffffffffc02001c6:	60e2                	ld	ra,24(sp)
ffffffffc02001c8:	4512                	lw	a0,4(sp)
ffffffffc02001ca:	6125                	addi	sp,sp,96
ffffffffc02001cc:	8082                	ret

ffffffffc02001ce <cputchar>:

/* cputchar - writes a single character to stdout */
void cputchar(int c)
{
    cons_putc(c);
ffffffffc02001ce:	aead                	j	ffffffffc0200548 <cons_putc>

ffffffffc02001d0 <getchar>:
    return cnt;
}

/* getchar - reads a single non-zero character from stdin */
int getchar(void)
{
ffffffffc02001d0:	1141                	addi	sp,sp,-16
ffffffffc02001d2:	e406                	sd	ra,8(sp)
    int c;
    while ((c = cons_getc()) == 0)
ffffffffc02001d4:	3a8000ef          	jal	ra,ffffffffc020057c <cons_getc>
ffffffffc02001d8:	dd75                	beqz	a0,ffffffffc02001d4 <getchar+0x4>
        /* do nothing */;
    return c;
}
ffffffffc02001da:	60a2                	ld	ra,8(sp)
ffffffffc02001dc:	0141                	addi	sp,sp,16
ffffffffc02001de:	8082                	ret

ffffffffc02001e0 <print_kerninfo>:
/* *
 * print_kerninfo - print the information about kernel, including the location
 * of kernel entry, the start addresses of data and text segements, the start
 * address of free memory and how many memory that kernel has used.
 * */
void print_kerninfo(void) {
ffffffffc02001e0:	1141                	addi	sp,sp,-16
    extern char etext[], edata[], end[], kern_init[];
    cprintf("Special kernel symbols:\n");
ffffffffc02001e2:	00006517          	auipc	a0,0x6
ffffffffc02001e6:	b6e50513          	addi	a0,a0,-1170 # ffffffffc0205d50 <etext+0x34>
void print_kerninfo(void) {
ffffffffc02001ea:	e406                	sd	ra,8(sp)
    cprintf("Special kernel symbols:\n");
ffffffffc02001ec:	fadff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  entry  0x%08x (virtual)\n", kern_init);
ffffffffc02001f0:	00000597          	auipc	a1,0x0
ffffffffc02001f4:	e5a58593          	addi	a1,a1,-422 # ffffffffc020004a <kern_init>
ffffffffc02001f8:	00006517          	auipc	a0,0x6
ffffffffc02001fc:	b7850513          	addi	a0,a0,-1160 # ffffffffc0205d70 <etext+0x54>
ffffffffc0200200:	f99ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  etext  0x%08x (virtual)\n", etext);
ffffffffc0200204:	00006597          	auipc	a1,0x6
ffffffffc0200208:	b1858593          	addi	a1,a1,-1256 # ffffffffc0205d1c <etext>
ffffffffc020020c:	00006517          	auipc	a0,0x6
ffffffffc0200210:	b8450513          	addi	a0,a0,-1148 # ffffffffc0205d90 <etext+0x74>
ffffffffc0200214:	f85ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  edata  0x%08x (virtual)\n", edata);
ffffffffc0200218:	000c2597          	auipc	a1,0xc2
ffffffffc020021c:	50858593          	addi	a1,a1,1288 # ffffffffc02c2720 <buf>
ffffffffc0200220:	00006517          	auipc	a0,0x6
ffffffffc0200224:	b9050513          	addi	a0,a0,-1136 # ffffffffc0205db0 <etext+0x94>
ffffffffc0200228:	f71ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  end    0x%08x (virtual)\n", end);
ffffffffc020022c:	000c7597          	auipc	a1,0xc7
ffffffffc0200230:	9ec58593          	addi	a1,a1,-1556 # ffffffffc02c6c18 <end>
ffffffffc0200234:	00006517          	auipc	a0,0x6
ffffffffc0200238:	b9c50513          	addi	a0,a0,-1124 # ffffffffc0205dd0 <etext+0xb4>
ffffffffc020023c:	f5dff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("Kernel executable memory footprint: %dKB\n",
            (end - kern_init + 1023) / 1024);
ffffffffc0200240:	000c7597          	auipc	a1,0xc7
ffffffffc0200244:	dd758593          	addi	a1,a1,-553 # ffffffffc02c7017 <end+0x3ff>
ffffffffc0200248:	00000797          	auipc	a5,0x0
ffffffffc020024c:	e0278793          	addi	a5,a5,-510 # ffffffffc020004a <kern_init>
ffffffffc0200250:	40f587b3          	sub	a5,a1,a5
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200254:	43f7d593          	srai	a1,a5,0x3f
}
ffffffffc0200258:	60a2                	ld	ra,8(sp)
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc020025a:	3ff5f593          	andi	a1,a1,1023
ffffffffc020025e:	95be                	add	a1,a1,a5
ffffffffc0200260:	85a9                	srai	a1,a1,0xa
ffffffffc0200262:	00006517          	auipc	a0,0x6
ffffffffc0200266:	b8e50513          	addi	a0,a0,-1138 # ffffffffc0205df0 <etext+0xd4>
}
ffffffffc020026a:	0141                	addi	sp,sp,16
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc020026c:	b735                	j	ffffffffc0200198 <cprintf>

ffffffffc020026e <print_stackframe>:
 * Note that, the length of ebp-chain is limited. In boot/bootasm.S, before
 * jumping
 * to the kernel entry, the value of ebp has been set to zero, that's the
 * boundary.
 * */
void print_stackframe(void) {
ffffffffc020026e:	1141                	addi	sp,sp,-16
    panic("Not Implemented!");
ffffffffc0200270:	00006617          	auipc	a2,0x6
ffffffffc0200274:	bb060613          	addi	a2,a2,-1104 # ffffffffc0205e20 <etext+0x104>
ffffffffc0200278:	04d00593          	li	a1,77
ffffffffc020027c:	00006517          	auipc	a0,0x6
ffffffffc0200280:	bbc50513          	addi	a0,a0,-1092 # ffffffffc0205e38 <etext+0x11c>
void print_stackframe(void) {
ffffffffc0200284:	e406                	sd	ra,8(sp)
    panic("Not Implemented!");
ffffffffc0200286:	1cc000ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc020028a <mon_help>:
    }
}

/* mon_help - print the information about mon_* functions */
int
mon_help(int argc, char **argv, struct trapframe *tf) {
ffffffffc020028a:	1141                	addi	sp,sp,-16
    int i;
    for (i = 0; i < NCOMMANDS; i ++) {
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc020028c:	00006617          	auipc	a2,0x6
ffffffffc0200290:	bc460613          	addi	a2,a2,-1084 # ffffffffc0205e50 <etext+0x134>
ffffffffc0200294:	00006597          	auipc	a1,0x6
ffffffffc0200298:	bdc58593          	addi	a1,a1,-1060 # ffffffffc0205e70 <etext+0x154>
ffffffffc020029c:	00006517          	auipc	a0,0x6
ffffffffc02002a0:	bdc50513          	addi	a0,a0,-1060 # ffffffffc0205e78 <etext+0x15c>
mon_help(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002a4:	e406                	sd	ra,8(sp)
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc02002a6:	ef3ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
ffffffffc02002aa:	00006617          	auipc	a2,0x6
ffffffffc02002ae:	bde60613          	addi	a2,a2,-1058 # ffffffffc0205e88 <etext+0x16c>
ffffffffc02002b2:	00006597          	auipc	a1,0x6
ffffffffc02002b6:	bfe58593          	addi	a1,a1,-1026 # ffffffffc0205eb0 <etext+0x194>
ffffffffc02002ba:	00006517          	auipc	a0,0x6
ffffffffc02002be:	bbe50513          	addi	a0,a0,-1090 # ffffffffc0205e78 <etext+0x15c>
ffffffffc02002c2:	ed7ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
ffffffffc02002c6:	00006617          	auipc	a2,0x6
ffffffffc02002ca:	bfa60613          	addi	a2,a2,-1030 # ffffffffc0205ec0 <etext+0x1a4>
ffffffffc02002ce:	00006597          	auipc	a1,0x6
ffffffffc02002d2:	c1258593          	addi	a1,a1,-1006 # ffffffffc0205ee0 <etext+0x1c4>
ffffffffc02002d6:	00006517          	auipc	a0,0x6
ffffffffc02002da:	ba250513          	addi	a0,a0,-1118 # ffffffffc0205e78 <etext+0x15c>
ffffffffc02002de:	ebbff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    }
    return 0;
}
ffffffffc02002e2:	60a2                	ld	ra,8(sp)
ffffffffc02002e4:	4501                	li	a0,0
ffffffffc02002e6:	0141                	addi	sp,sp,16
ffffffffc02002e8:	8082                	ret

ffffffffc02002ea <mon_kerninfo>:
/* *
 * mon_kerninfo - call print_kerninfo in kern/debug/kdebug.c to
 * print the memory occupancy in kernel.
 * */
int
mon_kerninfo(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002ea:	1141                	addi	sp,sp,-16
ffffffffc02002ec:	e406                	sd	ra,8(sp)
    print_kerninfo();
ffffffffc02002ee:	ef3ff0ef          	jal	ra,ffffffffc02001e0 <print_kerninfo>
    return 0;
}
ffffffffc02002f2:	60a2                	ld	ra,8(sp)
ffffffffc02002f4:	4501                	li	a0,0
ffffffffc02002f6:	0141                	addi	sp,sp,16
ffffffffc02002f8:	8082                	ret

ffffffffc02002fa <mon_backtrace>:
/* *
 * mon_backtrace - call print_stackframe in kern/debug/kdebug.c to
 * print a backtrace of the stack.
 * */
int
mon_backtrace(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002fa:	1141                	addi	sp,sp,-16
ffffffffc02002fc:	e406                	sd	ra,8(sp)
    print_stackframe();
ffffffffc02002fe:	f71ff0ef          	jal	ra,ffffffffc020026e <print_stackframe>
    return 0;
}
ffffffffc0200302:	60a2                	ld	ra,8(sp)
ffffffffc0200304:	4501                	li	a0,0
ffffffffc0200306:	0141                	addi	sp,sp,16
ffffffffc0200308:	8082                	ret

ffffffffc020030a <kmonitor>:
kmonitor(struct trapframe *tf) {
ffffffffc020030a:	7115                	addi	sp,sp,-224
ffffffffc020030c:	ed5e                	sd	s7,152(sp)
ffffffffc020030e:	8baa                	mv	s7,a0
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc0200310:	00006517          	auipc	a0,0x6
ffffffffc0200314:	be050513          	addi	a0,a0,-1056 # ffffffffc0205ef0 <etext+0x1d4>
kmonitor(struct trapframe *tf) {
ffffffffc0200318:	ed86                	sd	ra,216(sp)
ffffffffc020031a:	e9a2                	sd	s0,208(sp)
ffffffffc020031c:	e5a6                	sd	s1,200(sp)
ffffffffc020031e:	e1ca                	sd	s2,192(sp)
ffffffffc0200320:	fd4e                	sd	s3,184(sp)
ffffffffc0200322:	f952                	sd	s4,176(sp)
ffffffffc0200324:	f556                	sd	s5,168(sp)
ffffffffc0200326:	f15a                	sd	s6,160(sp)
ffffffffc0200328:	e962                	sd	s8,144(sp)
ffffffffc020032a:	e566                	sd	s9,136(sp)
ffffffffc020032c:	e16a                	sd	s10,128(sp)
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc020032e:	e6bff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("Type 'help' for a list of commands.\n");
ffffffffc0200332:	00006517          	auipc	a0,0x6
ffffffffc0200336:	be650513          	addi	a0,a0,-1050 # ffffffffc0205f18 <etext+0x1fc>
ffffffffc020033a:	e5fff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    if (tf != NULL) {
ffffffffc020033e:	000b8563          	beqz	s7,ffffffffc0200348 <kmonitor+0x3e>
        print_trapframe(tf);
ffffffffc0200342:	855e                	mv	a0,s7
ffffffffc0200344:	01b000ef          	jal	ra,ffffffffc0200b5e <print_trapframe>
ffffffffc0200348:	00006c17          	auipc	s8,0x6
ffffffffc020034c:	c40c0c13          	addi	s8,s8,-960 # ffffffffc0205f88 <commands>
        if ((buf = readline("K> ")) != NULL) {
ffffffffc0200350:	00006917          	auipc	s2,0x6
ffffffffc0200354:	bf090913          	addi	s2,s2,-1040 # ffffffffc0205f40 <etext+0x224>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200358:	00006497          	auipc	s1,0x6
ffffffffc020035c:	bf048493          	addi	s1,s1,-1040 # ffffffffc0205f48 <etext+0x22c>
        if (argc == MAXARGS - 1) {
ffffffffc0200360:	49bd                	li	s3,15
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc0200362:	00006b17          	auipc	s6,0x6
ffffffffc0200366:	beeb0b13          	addi	s6,s6,-1042 # ffffffffc0205f50 <etext+0x234>
        argv[argc ++] = buf;
ffffffffc020036a:	00006a17          	auipc	s4,0x6
ffffffffc020036e:	b06a0a13          	addi	s4,s4,-1274 # ffffffffc0205e70 <etext+0x154>
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc0200372:	4a8d                	li	s5,3
        if ((buf = readline("K> ")) != NULL) {
ffffffffc0200374:	854a                	mv	a0,s2
ffffffffc0200376:	d35ff0ef          	jal	ra,ffffffffc02000aa <readline>
ffffffffc020037a:	842a                	mv	s0,a0
ffffffffc020037c:	dd65                	beqz	a0,ffffffffc0200374 <kmonitor+0x6a>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc020037e:	00054583          	lbu	a1,0(a0)
    int argc = 0;
ffffffffc0200382:	4c81                	li	s9,0
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200384:	e1bd                	bnez	a1,ffffffffc02003ea <kmonitor+0xe0>
    if (argc == 0) {
ffffffffc0200386:	fe0c87e3          	beqz	s9,ffffffffc0200374 <kmonitor+0x6a>
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc020038a:	6582                	ld	a1,0(sp)
ffffffffc020038c:	00006d17          	auipc	s10,0x6
ffffffffc0200390:	bfcd0d13          	addi	s10,s10,-1028 # ffffffffc0205f88 <commands>
        argv[argc ++] = buf;
ffffffffc0200394:	8552                	mv	a0,s4
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc0200396:	4401                	li	s0,0
ffffffffc0200398:	0d61                	addi	s10,s10,24
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc020039a:	0ff050ef          	jal	ra,ffffffffc0205c98 <strcmp>
ffffffffc020039e:	c919                	beqz	a0,ffffffffc02003b4 <kmonitor+0xaa>
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc02003a0:	2405                	addiw	s0,s0,1
ffffffffc02003a2:	0b540063          	beq	s0,s5,ffffffffc0200442 <kmonitor+0x138>
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc02003a6:	000d3503          	ld	a0,0(s10)
ffffffffc02003aa:	6582                	ld	a1,0(sp)
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc02003ac:	0d61                	addi	s10,s10,24
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc02003ae:	0eb050ef          	jal	ra,ffffffffc0205c98 <strcmp>
ffffffffc02003b2:	f57d                	bnez	a0,ffffffffc02003a0 <kmonitor+0x96>
            return commands[i].func(argc - 1, argv + 1, tf);
ffffffffc02003b4:	00141793          	slli	a5,s0,0x1
ffffffffc02003b8:	97a2                	add	a5,a5,s0
ffffffffc02003ba:	078e                	slli	a5,a5,0x3
ffffffffc02003bc:	97e2                	add	a5,a5,s8
ffffffffc02003be:	6b9c                	ld	a5,16(a5)
ffffffffc02003c0:	865e                	mv	a2,s7
ffffffffc02003c2:	002c                	addi	a1,sp,8
ffffffffc02003c4:	fffc851b          	addiw	a0,s9,-1
ffffffffc02003c8:	9782                	jalr	a5
            if (runcmd(buf, tf) < 0) {
ffffffffc02003ca:	fa0555e3          	bgez	a0,ffffffffc0200374 <kmonitor+0x6a>
}
ffffffffc02003ce:	60ee                	ld	ra,216(sp)
ffffffffc02003d0:	644e                	ld	s0,208(sp)
ffffffffc02003d2:	64ae                	ld	s1,200(sp)
ffffffffc02003d4:	690e                	ld	s2,192(sp)
ffffffffc02003d6:	79ea                	ld	s3,184(sp)
ffffffffc02003d8:	7a4a                	ld	s4,176(sp)
ffffffffc02003da:	7aaa                	ld	s5,168(sp)
ffffffffc02003dc:	7b0a                	ld	s6,160(sp)
ffffffffc02003de:	6bea                	ld	s7,152(sp)
ffffffffc02003e0:	6c4a                	ld	s8,144(sp)
ffffffffc02003e2:	6caa                	ld	s9,136(sp)
ffffffffc02003e4:	6d0a                	ld	s10,128(sp)
ffffffffc02003e6:	612d                	addi	sp,sp,224
ffffffffc02003e8:	8082                	ret
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc02003ea:	8526                	mv	a0,s1
ffffffffc02003ec:	0f1050ef          	jal	ra,ffffffffc0205cdc <strchr>
ffffffffc02003f0:	c901                	beqz	a0,ffffffffc0200400 <kmonitor+0xf6>
ffffffffc02003f2:	00144583          	lbu	a1,1(s0)
            *buf ++ = '\0';
ffffffffc02003f6:	00040023          	sb	zero,0(s0)
ffffffffc02003fa:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc02003fc:	d5c9                	beqz	a1,ffffffffc0200386 <kmonitor+0x7c>
ffffffffc02003fe:	b7f5                	j	ffffffffc02003ea <kmonitor+0xe0>
        if (*buf == '\0') {
ffffffffc0200400:	00044783          	lbu	a5,0(s0)
ffffffffc0200404:	d3c9                	beqz	a5,ffffffffc0200386 <kmonitor+0x7c>
        if (argc == MAXARGS - 1) {
ffffffffc0200406:	033c8963          	beq	s9,s3,ffffffffc0200438 <kmonitor+0x12e>
        argv[argc ++] = buf;
ffffffffc020040a:	003c9793          	slli	a5,s9,0x3
ffffffffc020040e:	0118                	addi	a4,sp,128
ffffffffc0200410:	97ba                	add	a5,a5,a4
ffffffffc0200412:	f887b023          	sd	s0,-128(a5)
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc0200416:	00044583          	lbu	a1,0(s0)
        argv[argc ++] = buf;
ffffffffc020041a:	2c85                	addiw	s9,s9,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc020041c:	e591                	bnez	a1,ffffffffc0200428 <kmonitor+0x11e>
ffffffffc020041e:	b7b5                	j	ffffffffc020038a <kmonitor+0x80>
ffffffffc0200420:	00144583          	lbu	a1,1(s0)
            buf ++;
ffffffffc0200424:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc0200426:	d1a5                	beqz	a1,ffffffffc0200386 <kmonitor+0x7c>
ffffffffc0200428:	8526                	mv	a0,s1
ffffffffc020042a:	0b3050ef          	jal	ra,ffffffffc0205cdc <strchr>
ffffffffc020042e:	d96d                	beqz	a0,ffffffffc0200420 <kmonitor+0x116>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200430:	00044583          	lbu	a1,0(s0)
ffffffffc0200434:	d9a9                	beqz	a1,ffffffffc0200386 <kmonitor+0x7c>
ffffffffc0200436:	bf55                	j	ffffffffc02003ea <kmonitor+0xe0>
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc0200438:	45c1                	li	a1,16
ffffffffc020043a:	855a                	mv	a0,s6
ffffffffc020043c:	d5dff0ef          	jal	ra,ffffffffc0200198 <cprintf>
ffffffffc0200440:	b7e9                	j	ffffffffc020040a <kmonitor+0x100>
    cprintf("Unknown command '%s'\n", argv[0]);
ffffffffc0200442:	6582                	ld	a1,0(sp)
ffffffffc0200444:	00006517          	auipc	a0,0x6
ffffffffc0200448:	b2c50513          	addi	a0,a0,-1236 # ffffffffc0205f70 <etext+0x254>
ffffffffc020044c:	d4dff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    return 0;
ffffffffc0200450:	b715                	j	ffffffffc0200374 <kmonitor+0x6a>

ffffffffc0200452 <__panic>:
 * __panic - __panic is called on unresolvable fatal errors. it prints
 * "panic: 'message'", and then enters the kernel monitor.
 * */
void
__panic(const char *file, int line, const char *fmt, ...) {
    if (is_panic) {
ffffffffc0200452:	000c6317          	auipc	t1,0xc6
ffffffffc0200456:	73e30313          	addi	t1,t1,1854 # ffffffffc02c6b90 <is_panic>
ffffffffc020045a:	00033e03          	ld	t3,0(t1)
__panic(const char *file, int line, const char *fmt, ...) {
ffffffffc020045e:	715d                	addi	sp,sp,-80
ffffffffc0200460:	ec06                	sd	ra,24(sp)
ffffffffc0200462:	e822                	sd	s0,16(sp)
ffffffffc0200464:	f436                	sd	a3,40(sp)
ffffffffc0200466:	f83a                	sd	a4,48(sp)
ffffffffc0200468:	fc3e                	sd	a5,56(sp)
ffffffffc020046a:	e0c2                	sd	a6,64(sp)
ffffffffc020046c:	e4c6                	sd	a7,72(sp)
    if (is_panic) {
ffffffffc020046e:	020e1a63          	bnez	t3,ffffffffc02004a2 <__panic+0x50>
        goto panic_dead;
    }
    is_panic = 1;
ffffffffc0200472:	4785                	li	a5,1
ffffffffc0200474:	00f33023          	sd	a5,0(t1)

    // print the 'message'
    va_list ap;
    va_start(ap, fmt);
ffffffffc0200478:	8432                	mv	s0,a2
ffffffffc020047a:	103c                	addi	a5,sp,40
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc020047c:	862e                	mv	a2,a1
ffffffffc020047e:	85aa                	mv	a1,a0
ffffffffc0200480:	00006517          	auipc	a0,0x6
ffffffffc0200484:	b5050513          	addi	a0,a0,-1200 # ffffffffc0205fd0 <commands+0x48>
    va_start(ap, fmt);
ffffffffc0200488:	e43e                	sd	a5,8(sp)
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc020048a:	d0fff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    vcprintf(fmt, ap);
ffffffffc020048e:	65a2                	ld	a1,8(sp)
ffffffffc0200490:	8522                	mv	a0,s0
ffffffffc0200492:	ce7ff0ef          	jal	ra,ffffffffc0200178 <vcprintf>
    cprintf("\n");
ffffffffc0200496:	00007517          	auipc	a0,0x7
ffffffffc020049a:	b1a50513          	addi	a0,a0,-1254 # ffffffffc0206fb0 <default_pmm_manager+0x5b0>
ffffffffc020049e:	cfbff0ef          	jal	ra,ffffffffc0200198 <cprintf>
#endif
}

static inline void sbi_shutdown(void)
{
	SBI_CALL_0(SBI_SHUTDOWN);
ffffffffc02004a2:	4501                	li	a0,0
ffffffffc02004a4:	4581                	li	a1,0
ffffffffc02004a6:	4601                	li	a2,0
ffffffffc02004a8:	48a1                	li	a7,8
ffffffffc02004aa:	00000073          	ecall
    va_end(ap);

panic_dead:
    // No debug monitor here
    sbi_shutdown();
    intr_disable();
ffffffffc02004ae:	4c0000ef          	jal	ra,ffffffffc020096e <intr_disable>
    while (1) {
        kmonitor(NULL);
ffffffffc02004b2:	4501                	li	a0,0
ffffffffc02004b4:	e57ff0ef          	jal	ra,ffffffffc020030a <kmonitor>
    while (1) {
ffffffffc02004b8:	bfed                	j	ffffffffc02004b2 <__panic+0x60>

ffffffffc02004ba <__warn>:
    }
}

/* __warn - like panic, but don't */
void
__warn(const char *file, int line, const char *fmt, ...) {
ffffffffc02004ba:	715d                	addi	sp,sp,-80
ffffffffc02004bc:	832e                	mv	t1,a1
ffffffffc02004be:	e822                	sd	s0,16(sp)
    va_list ap;
    va_start(ap, fmt);
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004c0:	85aa                	mv	a1,a0
__warn(const char *file, int line, const char *fmt, ...) {
ffffffffc02004c2:	8432                	mv	s0,a2
ffffffffc02004c4:	fc3e                	sd	a5,56(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004c6:	861a                	mv	a2,t1
    va_start(ap, fmt);
ffffffffc02004c8:	103c                	addi	a5,sp,40
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004ca:	00006517          	auipc	a0,0x6
ffffffffc02004ce:	b2650513          	addi	a0,a0,-1242 # ffffffffc0205ff0 <commands+0x68>
__warn(const char *file, int line, const char *fmt, ...) {
ffffffffc02004d2:	ec06                	sd	ra,24(sp)
ffffffffc02004d4:	f436                	sd	a3,40(sp)
ffffffffc02004d6:	f83a                	sd	a4,48(sp)
ffffffffc02004d8:	e0c2                	sd	a6,64(sp)
ffffffffc02004da:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc02004dc:	e43e                	sd	a5,8(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004de:	cbbff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    vcprintf(fmt, ap);
ffffffffc02004e2:	65a2                	ld	a1,8(sp)
ffffffffc02004e4:	8522                	mv	a0,s0
ffffffffc02004e6:	c93ff0ef          	jal	ra,ffffffffc0200178 <vcprintf>
    cprintf("\n");
ffffffffc02004ea:	00007517          	auipc	a0,0x7
ffffffffc02004ee:	ac650513          	addi	a0,a0,-1338 # ffffffffc0206fb0 <default_pmm_manager+0x5b0>
ffffffffc02004f2:	ca7ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    va_end(ap);
}
ffffffffc02004f6:	60e2                	ld	ra,24(sp)
ffffffffc02004f8:	6442                	ld	s0,16(sp)
ffffffffc02004fa:	6161                	addi	sp,sp,80
ffffffffc02004fc:	8082                	ret

ffffffffc02004fe <clock_init>:
 * clock_init - initialize 8253 clock to interrupt 100 times per second,
 * and then enable IRQ_TIMER.
 * */
void clock_init(void)
{
    set_csr(sie, MIP_STIP);
ffffffffc02004fe:	02000793          	li	a5,32
ffffffffc0200502:	1047a7f3          	csrrs	a5,sie,a5
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc0200506:	c0102573          	rdtime	a0
    ticks = 0;

    cprintf("++ setup timer interrupts\n");
}

void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc020050a:	67e1                	lui	a5,0x18
ffffffffc020050c:	6a078793          	addi	a5,a5,1696 # 186a0 <_binary_obj___user_matrix_out_size+0xbf90>
ffffffffc0200510:	953e                	add	a0,a0,a5
	SBI_CALL_1(SBI_SET_TIMER, stime_value);
ffffffffc0200512:	4581                	li	a1,0
ffffffffc0200514:	4601                	li	a2,0
ffffffffc0200516:	4881                	li	a7,0
ffffffffc0200518:	00000073          	ecall
    cprintf("++ setup timer interrupts\n");
ffffffffc020051c:	00006517          	auipc	a0,0x6
ffffffffc0200520:	af450513          	addi	a0,a0,-1292 # ffffffffc0206010 <commands+0x88>
    ticks = 0;
ffffffffc0200524:	000c6797          	auipc	a5,0xc6
ffffffffc0200528:	6607ba23          	sd	zero,1652(a5) # ffffffffc02c6b98 <ticks>
    cprintf("++ setup timer interrupts\n");
ffffffffc020052c:	b1b5                	j	ffffffffc0200198 <cprintf>

ffffffffc020052e <clock_set_next_event>:
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc020052e:	c0102573          	rdtime	a0
void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc0200532:	67e1                	lui	a5,0x18
ffffffffc0200534:	6a078793          	addi	a5,a5,1696 # 186a0 <_binary_obj___user_matrix_out_size+0xbf90>
ffffffffc0200538:	953e                	add	a0,a0,a5
ffffffffc020053a:	4581                	li	a1,0
ffffffffc020053c:	4601                	li	a2,0
ffffffffc020053e:	4881                	li	a7,0
ffffffffc0200540:	00000073          	ecall
ffffffffc0200544:	8082                	ret

ffffffffc0200546 <cons_init>:

/* serial_intr - try to feed input characters from serial port */
void serial_intr(void) {}

/* cons_init - initializes the console devices */
void cons_init(void) {}
ffffffffc0200546:	8082                	ret

ffffffffc0200548 <cons_putc>:
#include <assert.h>
#include <atomic.h>

static inline bool __intr_save(void)
{
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0200548:	100027f3          	csrr	a5,sstatus
ffffffffc020054c:	8b89                	andi	a5,a5,2
	SBI_CALL_1(SBI_CONSOLE_PUTCHAR, ch);
ffffffffc020054e:	0ff57513          	zext.b	a0,a0
ffffffffc0200552:	e799                	bnez	a5,ffffffffc0200560 <cons_putc+0x18>
ffffffffc0200554:	4581                	li	a1,0
ffffffffc0200556:	4601                	li	a2,0
ffffffffc0200558:	4885                	li	a7,1
ffffffffc020055a:	00000073          	ecall
    return 0;
}

static inline void __intr_restore(bool flag)
{
    if (flag)
ffffffffc020055e:	8082                	ret

/* cons_putc - print a single character @c to console devices */
void cons_putc(int c) {
ffffffffc0200560:	1101                	addi	sp,sp,-32
ffffffffc0200562:	ec06                	sd	ra,24(sp)
ffffffffc0200564:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0200566:	408000ef          	jal	ra,ffffffffc020096e <intr_disable>
ffffffffc020056a:	6522                	ld	a0,8(sp)
ffffffffc020056c:	4581                	li	a1,0
ffffffffc020056e:	4601                	li	a2,0
ffffffffc0200570:	4885                	li	a7,1
ffffffffc0200572:	00000073          	ecall
    local_intr_save(intr_flag);
    {
        sbi_console_putchar((unsigned char)c);
    }
    local_intr_restore(intr_flag);
}
ffffffffc0200576:	60e2                	ld	ra,24(sp)
ffffffffc0200578:	6105                	addi	sp,sp,32
    {
        intr_enable();
ffffffffc020057a:	a6fd                	j	ffffffffc0200968 <intr_enable>

ffffffffc020057c <cons_getc>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020057c:	100027f3          	csrr	a5,sstatus
ffffffffc0200580:	8b89                	andi	a5,a5,2
ffffffffc0200582:	eb89                	bnez	a5,ffffffffc0200594 <cons_getc+0x18>
	return SBI_CALL_0(SBI_CONSOLE_GETCHAR);
ffffffffc0200584:	4501                	li	a0,0
ffffffffc0200586:	4581                	li	a1,0
ffffffffc0200588:	4601                	li	a2,0
ffffffffc020058a:	4889                	li	a7,2
ffffffffc020058c:	00000073          	ecall
ffffffffc0200590:	2501                	sext.w	a0,a0
    {
        c = sbi_console_getchar();
    }
    local_intr_restore(intr_flag);
    return c;
}
ffffffffc0200592:	8082                	ret
int cons_getc(void) {
ffffffffc0200594:	1101                	addi	sp,sp,-32
ffffffffc0200596:	ec06                	sd	ra,24(sp)
        intr_disable();
ffffffffc0200598:	3d6000ef          	jal	ra,ffffffffc020096e <intr_disable>
ffffffffc020059c:	4501                	li	a0,0
ffffffffc020059e:	4581                	li	a1,0
ffffffffc02005a0:	4601                	li	a2,0
ffffffffc02005a2:	4889                	li	a7,2
ffffffffc02005a4:	00000073          	ecall
ffffffffc02005a8:	2501                	sext.w	a0,a0
ffffffffc02005aa:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc02005ac:	3bc000ef          	jal	ra,ffffffffc0200968 <intr_enable>
}
ffffffffc02005b0:	60e2                	ld	ra,24(sp)
ffffffffc02005b2:	6522                	ld	a0,8(sp)
ffffffffc02005b4:	6105                	addi	sp,sp,32
ffffffffc02005b6:	8082                	ret

ffffffffc02005b8 <dtb_init>:

// 保存解析出的系统物理内存信息
static uint64_t memory_base = 0;
static uint64_t memory_size = 0;

void dtb_init(void) {
ffffffffc02005b8:	7119                	addi	sp,sp,-128
    cprintf("DTB Init\n");
ffffffffc02005ba:	00006517          	auipc	a0,0x6
ffffffffc02005be:	a7650513          	addi	a0,a0,-1418 # ffffffffc0206030 <commands+0xa8>
void dtb_init(void) {
ffffffffc02005c2:	fc86                	sd	ra,120(sp)
ffffffffc02005c4:	f8a2                	sd	s0,112(sp)
ffffffffc02005c6:	e8d2                	sd	s4,80(sp)
ffffffffc02005c8:	f4a6                	sd	s1,104(sp)
ffffffffc02005ca:	f0ca                	sd	s2,96(sp)
ffffffffc02005cc:	ecce                	sd	s3,88(sp)
ffffffffc02005ce:	e4d6                	sd	s5,72(sp)
ffffffffc02005d0:	e0da                	sd	s6,64(sp)
ffffffffc02005d2:	fc5e                	sd	s7,56(sp)
ffffffffc02005d4:	f862                	sd	s8,48(sp)
ffffffffc02005d6:	f466                	sd	s9,40(sp)
ffffffffc02005d8:	f06a                	sd	s10,32(sp)
ffffffffc02005da:	ec6e                	sd	s11,24(sp)
    cprintf("DTB Init\n");
ffffffffc02005dc:	bbdff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("HartID: %ld\n", boot_hartid);
ffffffffc02005e0:	0000c597          	auipc	a1,0xc
ffffffffc02005e4:	a205b583          	ld	a1,-1504(a1) # ffffffffc020c000 <boot_hartid>
ffffffffc02005e8:	00006517          	auipc	a0,0x6
ffffffffc02005ec:	a5850513          	addi	a0,a0,-1448 # ffffffffc0206040 <commands+0xb8>
ffffffffc02005f0:	ba9ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("DTB Address: 0x%lx\n", boot_dtb);
ffffffffc02005f4:	0000c417          	auipc	s0,0xc
ffffffffc02005f8:	a1440413          	addi	s0,s0,-1516 # ffffffffc020c008 <boot_dtb>
ffffffffc02005fc:	600c                	ld	a1,0(s0)
ffffffffc02005fe:	00006517          	auipc	a0,0x6
ffffffffc0200602:	a5250513          	addi	a0,a0,-1454 # ffffffffc0206050 <commands+0xc8>
ffffffffc0200606:	b93ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    
    if (boot_dtb == 0) {
ffffffffc020060a:	00043a03          	ld	s4,0(s0)
        cprintf("Error: DTB address is null\n");
ffffffffc020060e:	00006517          	auipc	a0,0x6
ffffffffc0200612:	a5a50513          	addi	a0,a0,-1446 # ffffffffc0206068 <commands+0xe0>
    if (boot_dtb == 0) {
ffffffffc0200616:	120a0463          	beqz	s4,ffffffffc020073e <dtb_init+0x186>
        return;
    }
    
    // 转换为虚拟地址
    uintptr_t dtb_vaddr = boot_dtb + PHYSICAL_MEMORY_OFFSET;
ffffffffc020061a:	57f5                	li	a5,-3
ffffffffc020061c:	07fa                	slli	a5,a5,0x1e
ffffffffc020061e:	00fa0733          	add	a4,s4,a5
    const struct fdt_header *header = (const struct fdt_header *)dtb_vaddr;
    
    // 验证DTB
    uint32_t magic = fdt32_to_cpu(header->magic);
ffffffffc0200622:	431c                	lw	a5,0(a4)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200624:	00ff0637          	lui	a2,0xff0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200628:	6b41                	lui	s6,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020062a:	0087d59b          	srliw	a1,a5,0x8
ffffffffc020062e:	0187969b          	slliw	a3,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200632:	0187d51b          	srliw	a0,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200636:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020063a:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020063e:	8df1                	and	a1,a1,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200640:	8ec9                	or	a3,a3,a0
ffffffffc0200642:	0087979b          	slliw	a5,a5,0x8
ffffffffc0200646:	1b7d                	addi	s6,s6,-1
ffffffffc0200648:	0167f7b3          	and	a5,a5,s6
ffffffffc020064c:	8dd5                	or	a1,a1,a3
ffffffffc020064e:	8ddd                	or	a1,a1,a5
    if (magic != 0xd00dfeed) {
ffffffffc0200650:	d00e07b7          	lui	a5,0xd00e0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200654:	2581                	sext.w	a1,a1
    if (magic != 0xd00dfeed) {
ffffffffc0200656:	eed78793          	addi	a5,a5,-275 # ffffffffd00dfeed <end+0xfe192d5>
ffffffffc020065a:	10f59163          	bne	a1,a5,ffffffffc020075c <dtb_init+0x1a4>
        return;
    }
    
    // 提取内存信息
    uint64_t mem_base, mem_size;
    if (extract_memory_info(dtb_vaddr, header, &mem_base, &mem_size) == 0) {
ffffffffc020065e:	471c                	lw	a5,8(a4)
ffffffffc0200660:	4754                	lw	a3,12(a4)
    int in_memory_node = 0;
ffffffffc0200662:	4c81                	li	s9,0
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200664:	0087d59b          	srliw	a1,a5,0x8
ffffffffc0200668:	0086d51b          	srliw	a0,a3,0x8
ffffffffc020066c:	0186941b          	slliw	s0,a3,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200670:	0186d89b          	srliw	a7,a3,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200674:	01879a1b          	slliw	s4,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200678:	0187d81b          	srliw	a6,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020067c:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200680:	0106d69b          	srliw	a3,a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200684:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200688:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020068c:	8d71                	and	a0,a0,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020068e:	01146433          	or	s0,s0,a7
ffffffffc0200692:	0086969b          	slliw	a3,a3,0x8
ffffffffc0200696:	010a6a33          	or	s4,s4,a6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020069a:	8e6d                	and	a2,a2,a1
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020069c:	0087979b          	slliw	a5,a5,0x8
ffffffffc02006a0:	8c49                	or	s0,s0,a0
ffffffffc02006a2:	0166f6b3          	and	a3,a3,s6
ffffffffc02006a6:	00ca6a33          	or	s4,s4,a2
ffffffffc02006aa:	0167f7b3          	and	a5,a5,s6
ffffffffc02006ae:	8c55                	or	s0,s0,a3
ffffffffc02006b0:	00fa6a33          	or	s4,s4,a5
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006b4:	1402                	slli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006b6:	1a02                	slli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006b8:	9001                	srli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006ba:	020a5a13          	srli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006be:	943a                	add	s0,s0,a4
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006c0:	9a3a                	add	s4,s4,a4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006c2:	00ff0c37          	lui	s8,0xff0
        switch (token) {
ffffffffc02006c6:	4b8d                	li	s7,3
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02006c8:	00006917          	auipc	s2,0x6
ffffffffc02006cc:	9f090913          	addi	s2,s2,-1552 # ffffffffc02060b8 <commands+0x130>
ffffffffc02006d0:	49bd                	li	s3,15
        switch (token) {
ffffffffc02006d2:	4d91                	li	s11,4
ffffffffc02006d4:	4d05                	li	s10,1
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc02006d6:	00006497          	auipc	s1,0x6
ffffffffc02006da:	9da48493          	addi	s1,s1,-1574 # ffffffffc02060b0 <commands+0x128>
        uint32_t token = fdt32_to_cpu(*struct_ptr++);
ffffffffc02006de:	000a2703          	lw	a4,0(s4)
ffffffffc02006e2:	004a0a93          	addi	s5,s4,4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006e6:	0087569b          	srliw	a3,a4,0x8
ffffffffc02006ea:	0187179b          	slliw	a5,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006ee:	0187561b          	srliw	a2,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006f2:	0106969b          	slliw	a3,a3,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006f6:	0107571b          	srliw	a4,a4,0x10
ffffffffc02006fa:	8fd1                	or	a5,a5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006fc:	0186f6b3          	and	a3,a3,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200700:	0087171b          	slliw	a4,a4,0x8
ffffffffc0200704:	8fd5                	or	a5,a5,a3
ffffffffc0200706:	00eb7733          	and	a4,s6,a4
ffffffffc020070a:	8fd9                	or	a5,a5,a4
ffffffffc020070c:	2781                	sext.w	a5,a5
        switch (token) {
ffffffffc020070e:	09778c63          	beq	a5,s7,ffffffffc02007a6 <dtb_init+0x1ee>
ffffffffc0200712:	00fbea63          	bltu	s7,a5,ffffffffc0200726 <dtb_init+0x16e>
ffffffffc0200716:	07a78663          	beq	a5,s10,ffffffffc0200782 <dtb_init+0x1ca>
ffffffffc020071a:	4709                	li	a4,2
ffffffffc020071c:	00e79763          	bne	a5,a4,ffffffffc020072a <dtb_init+0x172>
ffffffffc0200720:	4c81                	li	s9,0
ffffffffc0200722:	8a56                	mv	s4,s5
ffffffffc0200724:	bf6d                	j	ffffffffc02006de <dtb_init+0x126>
ffffffffc0200726:	ffb78ee3          	beq	a5,s11,ffffffffc0200722 <dtb_init+0x16a>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
        // 保存到全局变量，供 PMM 查询
        memory_base = mem_base;
        memory_size = mem_size;
    } else {
        cprintf("Warning: Could not extract memory info from DTB\n");
ffffffffc020072a:	00006517          	auipc	a0,0x6
ffffffffc020072e:	a0650513          	addi	a0,a0,-1530 # ffffffffc0206130 <commands+0x1a8>
ffffffffc0200732:	a67ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    }
    cprintf("DTB init completed\n");
ffffffffc0200736:	00006517          	auipc	a0,0x6
ffffffffc020073a:	a3250513          	addi	a0,a0,-1486 # ffffffffc0206168 <commands+0x1e0>
}
ffffffffc020073e:	7446                	ld	s0,112(sp)
ffffffffc0200740:	70e6                	ld	ra,120(sp)
ffffffffc0200742:	74a6                	ld	s1,104(sp)
ffffffffc0200744:	7906                	ld	s2,96(sp)
ffffffffc0200746:	69e6                	ld	s3,88(sp)
ffffffffc0200748:	6a46                	ld	s4,80(sp)
ffffffffc020074a:	6aa6                	ld	s5,72(sp)
ffffffffc020074c:	6b06                	ld	s6,64(sp)
ffffffffc020074e:	7be2                	ld	s7,56(sp)
ffffffffc0200750:	7c42                	ld	s8,48(sp)
ffffffffc0200752:	7ca2                	ld	s9,40(sp)
ffffffffc0200754:	7d02                	ld	s10,32(sp)
ffffffffc0200756:	6de2                	ld	s11,24(sp)
ffffffffc0200758:	6109                	addi	sp,sp,128
    cprintf("DTB init completed\n");
ffffffffc020075a:	bc3d                	j	ffffffffc0200198 <cprintf>
}
ffffffffc020075c:	7446                	ld	s0,112(sp)
ffffffffc020075e:	70e6                	ld	ra,120(sp)
ffffffffc0200760:	74a6                	ld	s1,104(sp)
ffffffffc0200762:	7906                	ld	s2,96(sp)
ffffffffc0200764:	69e6                	ld	s3,88(sp)
ffffffffc0200766:	6a46                	ld	s4,80(sp)
ffffffffc0200768:	6aa6                	ld	s5,72(sp)
ffffffffc020076a:	6b06                	ld	s6,64(sp)
ffffffffc020076c:	7be2                	ld	s7,56(sp)
ffffffffc020076e:	7c42                	ld	s8,48(sp)
ffffffffc0200770:	7ca2                	ld	s9,40(sp)
ffffffffc0200772:	7d02                	ld	s10,32(sp)
ffffffffc0200774:	6de2                	ld	s11,24(sp)
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc0200776:	00006517          	auipc	a0,0x6
ffffffffc020077a:	91250513          	addi	a0,a0,-1774 # ffffffffc0206088 <commands+0x100>
}
ffffffffc020077e:	6109                	addi	sp,sp,128
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc0200780:	bc21                	j	ffffffffc0200198 <cprintf>
                int name_len = strlen(name);
ffffffffc0200782:	8556                	mv	a0,s5
ffffffffc0200784:	4cc050ef          	jal	ra,ffffffffc0205c50 <strlen>
ffffffffc0200788:	8a2a                	mv	s4,a0
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc020078a:	4619                	li	a2,6
ffffffffc020078c:	85a6                	mv	a1,s1
ffffffffc020078e:	8556                	mv	a0,s5
                int name_len = strlen(name);
ffffffffc0200790:	2a01                	sext.w	s4,s4
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc0200792:	524050ef          	jal	ra,ffffffffc0205cb6 <strncmp>
ffffffffc0200796:	e111                	bnez	a0,ffffffffc020079a <dtb_init+0x1e2>
                    in_memory_node = 1;
ffffffffc0200798:	4c85                	li	s9,1
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + name_len + 4) & ~3);
ffffffffc020079a:	0a91                	addi	s5,s5,4
ffffffffc020079c:	9ad2                	add	s5,s5,s4
ffffffffc020079e:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc02007a2:	8a56                	mv	s4,s5
ffffffffc02007a4:	bf2d                	j	ffffffffc02006de <dtb_init+0x126>
                uint32_t prop_len = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007a6:	004a2783          	lw	a5,4(s4)
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007aa:	00ca0693          	addi	a3,s4,12
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007ae:	0087d71b          	srliw	a4,a5,0x8
ffffffffc02007b2:	01879a9b          	slliw	s5,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007b6:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007ba:	0107171b          	slliw	a4,a4,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007be:	0107d79b          	srliw	a5,a5,0x10
ffffffffc02007c2:	00caeab3          	or	s5,s5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007c6:	01877733          	and	a4,a4,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007ca:	0087979b          	slliw	a5,a5,0x8
ffffffffc02007ce:	00eaeab3          	or	s5,s5,a4
ffffffffc02007d2:	00fb77b3          	and	a5,s6,a5
ffffffffc02007d6:	00faeab3          	or	s5,s5,a5
ffffffffc02007da:	2a81                	sext.w	s5,s5
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007dc:	000c9c63          	bnez	s9,ffffffffc02007f4 <dtb_init+0x23c>
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + prop_len + 3) & ~3);
ffffffffc02007e0:	1a82                	slli	s5,s5,0x20
ffffffffc02007e2:	00368793          	addi	a5,a3,3
ffffffffc02007e6:	020ada93          	srli	s5,s5,0x20
ffffffffc02007ea:	9abe                	add	s5,s5,a5
ffffffffc02007ec:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc02007f0:	8a56                	mv	s4,s5
ffffffffc02007f2:	b5f5                	j	ffffffffc02006de <dtb_init+0x126>
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007f4:	008a2783          	lw	a5,8(s4)
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007f8:	85ca                	mv	a1,s2
ffffffffc02007fa:	e436                	sd	a3,8(sp)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007fc:	0087d51b          	srliw	a0,a5,0x8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200800:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200804:	0187971b          	slliw	a4,a5,0x18
ffffffffc0200808:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020080c:	0107d79b          	srliw	a5,a5,0x10
ffffffffc0200810:	8f51                	or	a4,a4,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200812:	01857533          	and	a0,a0,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200816:	0087979b          	slliw	a5,a5,0x8
ffffffffc020081a:	8d59                	or	a0,a0,a4
ffffffffc020081c:	00fb77b3          	and	a5,s6,a5
ffffffffc0200820:	8d5d                	or	a0,a0,a5
                const char *prop_name = strings_base + prop_nameoff;
ffffffffc0200822:	1502                	slli	a0,a0,0x20
ffffffffc0200824:	9101                	srli	a0,a0,0x20
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc0200826:	9522                	add	a0,a0,s0
ffffffffc0200828:	470050ef          	jal	ra,ffffffffc0205c98 <strcmp>
ffffffffc020082c:	66a2                	ld	a3,8(sp)
ffffffffc020082e:	f94d                	bnez	a0,ffffffffc02007e0 <dtb_init+0x228>
ffffffffc0200830:	fb59f8e3          	bgeu	s3,s5,ffffffffc02007e0 <dtb_init+0x228>
                    *mem_base = fdt64_to_cpu(reg_data[0]);
ffffffffc0200834:	00ca3783          	ld	a5,12(s4)
                    *mem_size = fdt64_to_cpu(reg_data[1]);
ffffffffc0200838:	014a3703          	ld	a4,20(s4)
        cprintf("Physical Memory from DTB:\n");
ffffffffc020083c:	00006517          	auipc	a0,0x6
ffffffffc0200840:	88450513          	addi	a0,a0,-1916 # ffffffffc02060c0 <commands+0x138>
           fdt32_to_cpu(x >> 32);
ffffffffc0200844:	4207d613          	srai	a2,a5,0x20
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200848:	0087d31b          	srliw	t1,a5,0x8
           fdt32_to_cpu(x >> 32);
ffffffffc020084c:	42075593          	srai	a1,a4,0x20
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200850:	0187de1b          	srliw	t3,a5,0x18
ffffffffc0200854:	0186581b          	srliw	a6,a2,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200858:	0187941b          	slliw	s0,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020085c:	0107d89b          	srliw	a7,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200860:	0187d693          	srli	a3,a5,0x18
ffffffffc0200864:	01861f1b          	slliw	t5,a2,0x18
ffffffffc0200868:	0087579b          	srliw	a5,a4,0x8
ffffffffc020086c:	0103131b          	slliw	t1,t1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200870:	0106561b          	srliw	a2,a2,0x10
ffffffffc0200874:	010f6f33          	or	t5,t5,a6
ffffffffc0200878:	0187529b          	srliw	t0,a4,0x18
ffffffffc020087c:	0185df9b          	srliw	t6,a1,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200880:	01837333          	and	t1,t1,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200884:	01c46433          	or	s0,s0,t3
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200888:	0186f6b3          	and	a3,a3,s8
ffffffffc020088c:	01859e1b          	slliw	t3,a1,0x18
ffffffffc0200890:	01871e9b          	slliw	t4,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200894:	0107581b          	srliw	a6,a4,0x10
ffffffffc0200898:	0086161b          	slliw	a2,a2,0x8
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020089c:	8361                	srli	a4,a4,0x18
ffffffffc020089e:	0107979b          	slliw	a5,a5,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008a2:	0105d59b          	srliw	a1,a1,0x10
ffffffffc02008a6:	01e6e6b3          	or	a3,a3,t5
ffffffffc02008aa:	00cb7633          	and	a2,s6,a2
ffffffffc02008ae:	0088181b          	slliw	a6,a6,0x8
ffffffffc02008b2:	0085959b          	slliw	a1,a1,0x8
ffffffffc02008b6:	00646433          	or	s0,s0,t1
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02008ba:	0187f7b3          	and	a5,a5,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008be:	01fe6333          	or	t1,t3,t6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02008c2:	01877c33          	and	s8,a4,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008c6:	0088989b          	slliw	a7,a7,0x8
ffffffffc02008ca:	011b78b3          	and	a7,s6,a7
ffffffffc02008ce:	005eeeb3          	or	t4,t4,t0
ffffffffc02008d2:	00c6e733          	or	a4,a3,a2
ffffffffc02008d6:	006c6c33          	or	s8,s8,t1
ffffffffc02008da:	010b76b3          	and	a3,s6,a6
ffffffffc02008de:	00bb7b33          	and	s6,s6,a1
ffffffffc02008e2:	01d7e7b3          	or	a5,a5,t4
ffffffffc02008e6:	016c6b33          	or	s6,s8,s6
ffffffffc02008ea:	01146433          	or	s0,s0,a7
ffffffffc02008ee:	8fd5                	or	a5,a5,a3
           fdt32_to_cpu(x >> 32);
ffffffffc02008f0:	1702                	slli	a4,a4,0x20
ffffffffc02008f2:	1b02                	slli	s6,s6,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc02008f4:	1782                	slli	a5,a5,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc02008f6:	9301                	srli	a4,a4,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc02008f8:	1402                	slli	s0,s0,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc02008fa:	020b5b13          	srli	s6,s6,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc02008fe:	0167eb33          	or	s6,a5,s6
ffffffffc0200902:	8c59                	or	s0,s0,a4
        cprintf("Physical Memory from DTB:\n");
ffffffffc0200904:	895ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
        cprintf("  Base: 0x%016lx\n", mem_base);
ffffffffc0200908:	85a2                	mv	a1,s0
ffffffffc020090a:	00005517          	auipc	a0,0x5
ffffffffc020090e:	7d650513          	addi	a0,a0,2006 # ffffffffc02060e0 <commands+0x158>
ffffffffc0200912:	887ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
        cprintf("  Size: 0x%016lx (%ld MB)\n", mem_size, mem_size / (1024 * 1024));
ffffffffc0200916:	014b5613          	srli	a2,s6,0x14
ffffffffc020091a:	85da                	mv	a1,s6
ffffffffc020091c:	00005517          	auipc	a0,0x5
ffffffffc0200920:	7dc50513          	addi	a0,a0,2012 # ffffffffc02060f8 <commands+0x170>
ffffffffc0200924:	875ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
ffffffffc0200928:	008b05b3          	add	a1,s6,s0
ffffffffc020092c:	15fd                	addi	a1,a1,-1
ffffffffc020092e:	00005517          	auipc	a0,0x5
ffffffffc0200932:	7ea50513          	addi	a0,a0,2026 # ffffffffc0206118 <commands+0x190>
ffffffffc0200936:	863ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("DTB init completed\n");
ffffffffc020093a:	00006517          	auipc	a0,0x6
ffffffffc020093e:	82e50513          	addi	a0,a0,-2002 # ffffffffc0206168 <commands+0x1e0>
        memory_base = mem_base;
ffffffffc0200942:	000c6797          	auipc	a5,0xc6
ffffffffc0200946:	2487bf23          	sd	s0,606(a5) # ffffffffc02c6ba0 <memory_base>
        memory_size = mem_size;
ffffffffc020094a:	000c6797          	auipc	a5,0xc6
ffffffffc020094e:	2567bf23          	sd	s6,606(a5) # ffffffffc02c6ba8 <memory_size>
    cprintf("DTB init completed\n");
ffffffffc0200952:	b3f5                	j	ffffffffc020073e <dtb_init+0x186>

ffffffffc0200954 <get_memory_base>:

uint64_t get_memory_base(void) {
    return memory_base;
}
ffffffffc0200954:	000c6517          	auipc	a0,0xc6
ffffffffc0200958:	24c53503          	ld	a0,588(a0) # ffffffffc02c6ba0 <memory_base>
ffffffffc020095c:	8082                	ret

ffffffffc020095e <get_memory_size>:

uint64_t get_memory_size(void) {
    return memory_size;
}
ffffffffc020095e:	000c6517          	auipc	a0,0xc6
ffffffffc0200962:	24a53503          	ld	a0,586(a0) # ffffffffc02c6ba8 <memory_size>
ffffffffc0200966:	8082                	ret

ffffffffc0200968 <intr_enable>:
#include <intr.h>
#include <riscv.h>

/* intr_enable - enable irq interrupt */
void intr_enable(void) { set_csr(sstatus, SSTATUS_SIE); }
ffffffffc0200968:	100167f3          	csrrsi	a5,sstatus,2
ffffffffc020096c:	8082                	ret

ffffffffc020096e <intr_disable>:

/* intr_disable - disable irq interrupt */
void intr_disable(void) { clear_csr(sstatus, SSTATUS_SIE); }
ffffffffc020096e:	100177f3          	csrrci	a5,sstatus,2
ffffffffc0200972:	8082                	ret

ffffffffc0200974 <pic_init>:
#include <picirq.h>

void pic_enable(unsigned int irq) {}

/* pic_init - initialize the 8259A interrupt controllers */
void pic_init(void) {}
ffffffffc0200974:	8082                	ret

ffffffffc0200976 <idt_init>:
void idt_init(void)
{
    extern void __alltraps(void);
    /* Set sscratch register to 0, indicating to exception vector that we are
     * presently executing in the kernel */
    write_csr(sscratch, 0);          // S 态约定：sscratch=0，SAVE_ALL 靠它区分 U/S
ffffffffc0200976:	14005073          	csrwi	sscratch,0
    /* Set the exception vector address */
    write_csr(stvec, &__alltraps);   // 所有 trap 的硬件入口地址
ffffffffc020097a:	00000797          	auipc	a5,0x0
ffffffffc020097e:	4c278793          	addi	a5,a5,1218 # ffffffffc0200e3c <__alltraps>
ffffffffc0200982:	10579073          	csrw	stvec,a5
    /* Allow kernel to access user memory */
    set_csr(sstatus, SSTATUS_SUM);   // 允许 S 态访问 U 页面，内核才能 copy_to_user 等
ffffffffc0200986:	000407b7          	lui	a5,0x40
ffffffffc020098a:	1007a7f3          	csrrs	a5,sstatus,a5
}
ffffffffc020098e:	8082                	ret

ffffffffc0200990 <print_regs>:
    cprintf("  cause    0x%08x\n", tf->cause);
}

void print_regs(struct pushregs *gpr)
{
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc0200990:	610c                	ld	a1,0(a0)
{
ffffffffc0200992:	1141                	addi	sp,sp,-16
ffffffffc0200994:	e022                	sd	s0,0(sp)
ffffffffc0200996:	842a                	mv	s0,a0
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc0200998:	00005517          	auipc	a0,0x5
ffffffffc020099c:	7e850513          	addi	a0,a0,2024 # ffffffffc0206180 <commands+0x1f8>
{
ffffffffc02009a0:	e406                	sd	ra,8(sp)
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc02009a2:	ff6ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  ra       0x%08x\n", gpr->ra);
ffffffffc02009a6:	640c                	ld	a1,8(s0)
ffffffffc02009a8:	00005517          	auipc	a0,0x5
ffffffffc02009ac:	7f050513          	addi	a0,a0,2032 # ffffffffc0206198 <commands+0x210>
ffffffffc02009b0:	fe8ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  sp       0x%08x\n", gpr->sp);
ffffffffc02009b4:	680c                	ld	a1,16(s0)
ffffffffc02009b6:	00005517          	auipc	a0,0x5
ffffffffc02009ba:	7fa50513          	addi	a0,a0,2042 # ffffffffc02061b0 <commands+0x228>
ffffffffc02009be:	fdaff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  gp       0x%08x\n", gpr->gp);
ffffffffc02009c2:	6c0c                	ld	a1,24(s0)
ffffffffc02009c4:	00006517          	auipc	a0,0x6
ffffffffc02009c8:	80450513          	addi	a0,a0,-2044 # ffffffffc02061c8 <commands+0x240>
ffffffffc02009cc:	fccff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  tp       0x%08x\n", gpr->tp);
ffffffffc02009d0:	700c                	ld	a1,32(s0)
ffffffffc02009d2:	00006517          	auipc	a0,0x6
ffffffffc02009d6:	80e50513          	addi	a0,a0,-2034 # ffffffffc02061e0 <commands+0x258>
ffffffffc02009da:	fbeff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  t0       0x%08x\n", gpr->t0);
ffffffffc02009de:	740c                	ld	a1,40(s0)
ffffffffc02009e0:	00006517          	auipc	a0,0x6
ffffffffc02009e4:	81850513          	addi	a0,a0,-2024 # ffffffffc02061f8 <commands+0x270>
ffffffffc02009e8:	fb0ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  t1       0x%08x\n", gpr->t1);
ffffffffc02009ec:	780c                	ld	a1,48(s0)
ffffffffc02009ee:	00006517          	auipc	a0,0x6
ffffffffc02009f2:	82250513          	addi	a0,a0,-2014 # ffffffffc0206210 <commands+0x288>
ffffffffc02009f6:	fa2ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  t2       0x%08x\n", gpr->t2);
ffffffffc02009fa:	7c0c                	ld	a1,56(s0)
ffffffffc02009fc:	00006517          	auipc	a0,0x6
ffffffffc0200a00:	82c50513          	addi	a0,a0,-2004 # ffffffffc0206228 <commands+0x2a0>
ffffffffc0200a04:	f94ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s0       0x%08x\n", gpr->s0);
ffffffffc0200a08:	602c                	ld	a1,64(s0)
ffffffffc0200a0a:	00006517          	auipc	a0,0x6
ffffffffc0200a0e:	83650513          	addi	a0,a0,-1994 # ffffffffc0206240 <commands+0x2b8>
ffffffffc0200a12:	f86ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s1       0x%08x\n", gpr->s1);
ffffffffc0200a16:	642c                	ld	a1,72(s0)
ffffffffc0200a18:	00006517          	auipc	a0,0x6
ffffffffc0200a1c:	84050513          	addi	a0,a0,-1984 # ffffffffc0206258 <commands+0x2d0>
ffffffffc0200a20:	f78ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  a0       0x%08x\n", gpr->a0);
ffffffffc0200a24:	682c                	ld	a1,80(s0)
ffffffffc0200a26:	00006517          	auipc	a0,0x6
ffffffffc0200a2a:	84a50513          	addi	a0,a0,-1974 # ffffffffc0206270 <commands+0x2e8>
ffffffffc0200a2e:	f6aff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  a1       0x%08x\n", gpr->a1);
ffffffffc0200a32:	6c2c                	ld	a1,88(s0)
ffffffffc0200a34:	00006517          	auipc	a0,0x6
ffffffffc0200a38:	85450513          	addi	a0,a0,-1964 # ffffffffc0206288 <commands+0x300>
ffffffffc0200a3c:	f5cff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  a2       0x%08x\n", gpr->a2);
ffffffffc0200a40:	702c                	ld	a1,96(s0)
ffffffffc0200a42:	00006517          	auipc	a0,0x6
ffffffffc0200a46:	85e50513          	addi	a0,a0,-1954 # ffffffffc02062a0 <commands+0x318>
ffffffffc0200a4a:	f4eff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  a3       0x%08x\n", gpr->a3);
ffffffffc0200a4e:	742c                	ld	a1,104(s0)
ffffffffc0200a50:	00006517          	auipc	a0,0x6
ffffffffc0200a54:	86850513          	addi	a0,a0,-1944 # ffffffffc02062b8 <commands+0x330>
ffffffffc0200a58:	f40ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  a4       0x%08x\n", gpr->a4);
ffffffffc0200a5c:	782c                	ld	a1,112(s0)
ffffffffc0200a5e:	00006517          	auipc	a0,0x6
ffffffffc0200a62:	87250513          	addi	a0,a0,-1934 # ffffffffc02062d0 <commands+0x348>
ffffffffc0200a66:	f32ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  a5       0x%08x\n", gpr->a5);
ffffffffc0200a6a:	7c2c                	ld	a1,120(s0)
ffffffffc0200a6c:	00006517          	auipc	a0,0x6
ffffffffc0200a70:	87c50513          	addi	a0,a0,-1924 # ffffffffc02062e8 <commands+0x360>
ffffffffc0200a74:	f24ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  a6       0x%08x\n", gpr->a6);
ffffffffc0200a78:	604c                	ld	a1,128(s0)
ffffffffc0200a7a:	00006517          	auipc	a0,0x6
ffffffffc0200a7e:	88650513          	addi	a0,a0,-1914 # ffffffffc0206300 <commands+0x378>
ffffffffc0200a82:	f16ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  a7       0x%08x\n", gpr->a7);
ffffffffc0200a86:	644c                	ld	a1,136(s0)
ffffffffc0200a88:	00006517          	auipc	a0,0x6
ffffffffc0200a8c:	89050513          	addi	a0,a0,-1904 # ffffffffc0206318 <commands+0x390>
ffffffffc0200a90:	f08ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s2       0x%08x\n", gpr->s2);
ffffffffc0200a94:	684c                	ld	a1,144(s0)
ffffffffc0200a96:	00006517          	auipc	a0,0x6
ffffffffc0200a9a:	89a50513          	addi	a0,a0,-1894 # ffffffffc0206330 <commands+0x3a8>
ffffffffc0200a9e:	efaff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s3       0x%08x\n", gpr->s3);
ffffffffc0200aa2:	6c4c                	ld	a1,152(s0)
ffffffffc0200aa4:	00006517          	auipc	a0,0x6
ffffffffc0200aa8:	8a450513          	addi	a0,a0,-1884 # ffffffffc0206348 <commands+0x3c0>
ffffffffc0200aac:	eecff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s4       0x%08x\n", gpr->s4);
ffffffffc0200ab0:	704c                	ld	a1,160(s0)
ffffffffc0200ab2:	00006517          	auipc	a0,0x6
ffffffffc0200ab6:	8ae50513          	addi	a0,a0,-1874 # ffffffffc0206360 <commands+0x3d8>
ffffffffc0200aba:	edeff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s5       0x%08x\n", gpr->s5);
ffffffffc0200abe:	744c                	ld	a1,168(s0)
ffffffffc0200ac0:	00006517          	auipc	a0,0x6
ffffffffc0200ac4:	8b850513          	addi	a0,a0,-1864 # ffffffffc0206378 <commands+0x3f0>
ffffffffc0200ac8:	ed0ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s6       0x%08x\n", gpr->s6);
ffffffffc0200acc:	784c                	ld	a1,176(s0)
ffffffffc0200ace:	00006517          	auipc	a0,0x6
ffffffffc0200ad2:	8c250513          	addi	a0,a0,-1854 # ffffffffc0206390 <commands+0x408>
ffffffffc0200ad6:	ec2ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s7       0x%08x\n", gpr->s7);
ffffffffc0200ada:	7c4c                	ld	a1,184(s0)
ffffffffc0200adc:	00006517          	auipc	a0,0x6
ffffffffc0200ae0:	8cc50513          	addi	a0,a0,-1844 # ffffffffc02063a8 <commands+0x420>
ffffffffc0200ae4:	eb4ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s8       0x%08x\n", gpr->s8);
ffffffffc0200ae8:	606c                	ld	a1,192(s0)
ffffffffc0200aea:	00006517          	auipc	a0,0x6
ffffffffc0200aee:	8d650513          	addi	a0,a0,-1834 # ffffffffc02063c0 <commands+0x438>
ffffffffc0200af2:	ea6ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s9       0x%08x\n", gpr->s9);
ffffffffc0200af6:	646c                	ld	a1,200(s0)
ffffffffc0200af8:	00006517          	auipc	a0,0x6
ffffffffc0200afc:	8e050513          	addi	a0,a0,-1824 # ffffffffc02063d8 <commands+0x450>
ffffffffc0200b00:	e98ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s10      0x%08x\n", gpr->s10);
ffffffffc0200b04:	686c                	ld	a1,208(s0)
ffffffffc0200b06:	00006517          	auipc	a0,0x6
ffffffffc0200b0a:	8ea50513          	addi	a0,a0,-1814 # ffffffffc02063f0 <commands+0x468>
ffffffffc0200b0e:	e8aff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  s11      0x%08x\n", gpr->s11);
ffffffffc0200b12:	6c6c                	ld	a1,216(s0)
ffffffffc0200b14:	00006517          	auipc	a0,0x6
ffffffffc0200b18:	8f450513          	addi	a0,a0,-1804 # ffffffffc0206408 <commands+0x480>
ffffffffc0200b1c:	e7cff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  t3       0x%08x\n", gpr->t3);
ffffffffc0200b20:	706c                	ld	a1,224(s0)
ffffffffc0200b22:	00006517          	auipc	a0,0x6
ffffffffc0200b26:	8fe50513          	addi	a0,a0,-1794 # ffffffffc0206420 <commands+0x498>
ffffffffc0200b2a:	e6eff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  t4       0x%08x\n", gpr->t4);
ffffffffc0200b2e:	746c                	ld	a1,232(s0)
ffffffffc0200b30:	00006517          	auipc	a0,0x6
ffffffffc0200b34:	90850513          	addi	a0,a0,-1784 # ffffffffc0206438 <commands+0x4b0>
ffffffffc0200b38:	e60ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  t5       0x%08x\n", gpr->t5);
ffffffffc0200b3c:	786c                	ld	a1,240(s0)
ffffffffc0200b3e:	00006517          	auipc	a0,0x6
ffffffffc0200b42:	91250513          	addi	a0,a0,-1774 # ffffffffc0206450 <commands+0x4c8>
ffffffffc0200b46:	e52ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b4a:	7c6c                	ld	a1,248(s0)
}
ffffffffc0200b4c:	6402                	ld	s0,0(sp)
ffffffffc0200b4e:	60a2                	ld	ra,8(sp)
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b50:	00006517          	auipc	a0,0x6
ffffffffc0200b54:	91850513          	addi	a0,a0,-1768 # ffffffffc0206468 <commands+0x4e0>
}
ffffffffc0200b58:	0141                	addi	sp,sp,16
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b5a:	e3eff06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0200b5e <print_trapframe>:
{
ffffffffc0200b5e:	1141                	addi	sp,sp,-16
ffffffffc0200b60:	e022                	sd	s0,0(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b62:	85aa                	mv	a1,a0
{
ffffffffc0200b64:	842a                	mv	s0,a0
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b66:	00006517          	auipc	a0,0x6
ffffffffc0200b6a:	91a50513          	addi	a0,a0,-1766 # ffffffffc0206480 <commands+0x4f8>
{
ffffffffc0200b6e:	e406                	sd	ra,8(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b70:	e28ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    print_regs(&tf->gpr);
ffffffffc0200b74:	8522                	mv	a0,s0
ffffffffc0200b76:	e1bff0ef          	jal	ra,ffffffffc0200990 <print_regs>
    cprintf("  status   0x%08x\n", tf->status);
ffffffffc0200b7a:	10043583          	ld	a1,256(s0)
ffffffffc0200b7e:	00006517          	auipc	a0,0x6
ffffffffc0200b82:	91a50513          	addi	a0,a0,-1766 # ffffffffc0206498 <commands+0x510>
ffffffffc0200b86:	e12ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  epc      0x%08x\n", tf->epc);
ffffffffc0200b8a:	10843583          	ld	a1,264(s0)
ffffffffc0200b8e:	00006517          	auipc	a0,0x6
ffffffffc0200b92:	92250513          	addi	a0,a0,-1758 # ffffffffc02064b0 <commands+0x528>
ffffffffc0200b96:	e02ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  tval 0x%08x\n", tf->tval);
ffffffffc0200b9a:	11043583          	ld	a1,272(s0)
ffffffffc0200b9e:	00006517          	auipc	a0,0x6
ffffffffc0200ba2:	92a50513          	addi	a0,a0,-1750 # ffffffffc02064c8 <commands+0x540>
ffffffffc0200ba6:	df2ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200baa:	11843583          	ld	a1,280(s0)
}
ffffffffc0200bae:	6402                	ld	s0,0(sp)
ffffffffc0200bb0:	60a2                	ld	ra,8(sp)
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200bb2:	00006517          	auipc	a0,0x6
ffffffffc0200bb6:	92650513          	addi	a0,a0,-1754 # ffffffffc02064d8 <commands+0x550>
}
ffffffffc0200bba:	0141                	addi	sp,sp,16
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200bbc:	ddcff06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0200bc0 <interrupt_handler>:
}

void interrupt_handler(struct trapframe *tf)
{
    // 中断 cause 最高位是 1，先抹掉才能拿到真实中断号
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << 63);
ffffffffc0200bc0:	11853583          	ld	a1,280(a0)
{
ffffffffc0200bc4:	1141                	addi	sp,sp,-16
ffffffffc0200bc6:	e406                	sd	ra,8(sp)
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << 63);
ffffffffc0200bc8:	0586                	slli	a1,a1,0x1
{
ffffffffc0200bca:	e022                	sd	s0,0(sp)
    switch (cause)
ffffffffc0200bcc:	4795                	li	a5,5
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << 63);
ffffffffc0200bce:	8185                	srli	a1,a1,0x1
    switch (cause)
ffffffffc0200bd0:	02f58563          	beq	a1,a5,ffffffffc0200bfa <interrupt_handler+0x3a>
ffffffffc0200bd4:	47a5                	li	a5,9
ffffffffc0200bd6:	06f58563          	beq	a1,a5,ffffffffc0200c40 <interrupt_handler+0x80>
ffffffffc0200bda:	4785                	li	a5,1
ffffffffc0200bdc:	04f58963          	beq	a1,a5,ffffffffc0200c2e <interrupt_handler+0x6e>
        break;
    case IRQ_S_EXT:
        cprintf("Supervisor external interrupt\n");
        break;
    default:
        cprintf("Unknown interrupt: cause %d\n", (int)cause);
ffffffffc0200be0:	842a                	mv	s0,a0
ffffffffc0200be2:	2581                	sext.w	a1,a1
ffffffffc0200be4:	00006517          	auipc	a0,0x6
ffffffffc0200be8:	95c50513          	addi	a0,a0,-1700 # ffffffffc0206540 <commands+0x5b8>
ffffffffc0200bec:	dacff0ef          	jal	ra,ffffffffc0200198 <cprintf>
        print_trapframe(tf);
ffffffffc0200bf0:	8522                	mv	a0,s0
        break;
    }
}
ffffffffc0200bf2:	6402                	ld	s0,0(sp)
ffffffffc0200bf4:	60a2                	ld	ra,8(sp)
ffffffffc0200bf6:	0141                	addi	sp,sp,16
        print_trapframe(tf);
ffffffffc0200bf8:	b79d                	j	ffffffffc0200b5e <print_trapframe>
        ticks++;                          // 计时
ffffffffc0200bfa:	000c6417          	auipc	s0,0xc6
ffffffffc0200bfe:	f9e40413          	addi	s0,s0,-98 # ffffffffc02c6b98 <ticks>
ffffffffc0200c02:	601c                	ld	a5,0(s0)
ffffffffc0200c04:	0785                	addi	a5,a5,1
ffffffffc0200c06:	e01c                	sd	a5,0(s0)
        clock_set_next_event();           // 重新装下一次时钟
ffffffffc0200c08:	927ff0ef          	jal	ra,ffffffffc020052e <clock_set_next_event>
        if (current != NULL)
ffffffffc0200c0c:	000c6517          	auipc	a0,0xc6
ffffffffc0200c10:	fdc53503          	ld	a0,-36(a0) # ffffffffc02c6be8 <current>
ffffffffc0200c14:	c119                	beqz	a0,ffffffffc0200c1a <interrupt_handler+0x5a>
            sched_class_proc_tick(current);
ffffffffc0200c16:	0c9040ef          	jal	ra,ffffffffc02054de <sched_class_proc_tick>
        if (ticks % TICK_NUM == 0)
ffffffffc0200c1a:	601c                	ld	a5,0(s0)
ffffffffc0200c1c:	12c00713          	li	a4,300
ffffffffc0200c20:	02e7f7b3          	remu	a5,a5,a4
ffffffffc0200c24:	c79d                	beqz	a5,ffffffffc0200c52 <interrupt_handler+0x92>
}
ffffffffc0200c26:	60a2                	ld	ra,8(sp)
ffffffffc0200c28:	6402                	ld	s0,0(sp)
ffffffffc0200c2a:	0141                	addi	sp,sp,16
ffffffffc0200c2c:	8082                	ret
ffffffffc0200c2e:	6402                	ld	s0,0(sp)
ffffffffc0200c30:	60a2                	ld	ra,8(sp)
        cprintf("Supervisor software interrupt\n");
ffffffffc0200c32:	00006517          	auipc	a0,0x6
ffffffffc0200c36:	8ce50513          	addi	a0,a0,-1842 # ffffffffc0206500 <commands+0x578>
}
ffffffffc0200c3a:	0141                	addi	sp,sp,16
        cprintf("Supervisor external interrupt\n");
ffffffffc0200c3c:	d5cff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200c40:	6402                	ld	s0,0(sp)
ffffffffc0200c42:	60a2                	ld	ra,8(sp)
        cprintf("Supervisor external interrupt\n");
ffffffffc0200c44:	00006517          	auipc	a0,0x6
ffffffffc0200c48:	8dc50513          	addi	a0,a0,-1828 # ffffffffc0206520 <commands+0x598>
}
ffffffffc0200c4c:	0141                	addi	sp,sp,16
        cprintf("Supervisor external interrupt\n");
ffffffffc0200c4e:	d4aff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200c52:	6402                	ld	s0,0(sp)
ffffffffc0200c54:	60a2                	ld	ra,8(sp)
    cprintf("%d ticks\n", TICK_NUM);
ffffffffc0200c56:	12c00593          	li	a1,300
ffffffffc0200c5a:	00006517          	auipc	a0,0x6
ffffffffc0200c5e:	89650513          	addi	a0,a0,-1898 # ffffffffc02064f0 <commands+0x568>
}
ffffffffc0200c62:	0141                	addi	sp,sp,16
    cprintf("%d ticks\n", TICK_NUM);
ffffffffc0200c64:	d34ff06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0200c68 <exception_handler>:

void exception_handler(struct trapframe *tf)
{
ffffffffc0200c68:	1101                	addi	sp,sp,-32
ffffffffc0200c6a:	e426                	sd	s1,8(sp)
    switch (tf->cause)
ffffffffc0200c6c:	11853483          	ld	s1,280(a0)
{
ffffffffc0200c70:	e822                	sd	s0,16(sp)
ffffffffc0200c72:	ec06                	sd	ra,24(sp)
ffffffffc0200c74:	e04a                	sd	s2,0(sp)
ffffffffc0200c76:	47bd                	li	a5,15
ffffffffc0200c78:	842a                	mv	s0,a0
ffffffffc0200c7a:	1097ed63          	bltu	a5,s1,ffffffffc0200d94 <exception_handler+0x12c>
ffffffffc0200c7e:	00006697          	auipc	a3,0x6
ffffffffc0200c82:	98268693          	addi	a3,a3,-1662 # ffffffffc0206600 <commands+0x678>
ffffffffc0200c86:	00249713          	slli	a4,s1,0x2
ffffffffc0200c8a:	9736                	add	a4,a4,a3
ffffffffc0200c8c:	431c                	lw	a5,0(a4)
ffffffffc0200c8e:	97b6                	add	a5,a5,a3
ffffffffc0200c90:	8782                	jr	a5
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200c92:	10053783          	ld	a5,256(a0)
ffffffffc0200c96:	1007f793          	andi	a5,a5,256
        tf->epc += instruction_length(tf->epc);
        break;
    case CAUSE_LOAD_PAGE_FAULT:
    case CAUSE_STORE_PAGE_FAULT:
        // 用户态缺页先尝试修复；成功就返回重试原指令，不能加 epc
        if (!trap_in_kernel(tf) && current->mm != NULL &&
ffffffffc0200c9a:	efe1                	bnez	a5,ffffffffc0200d72 <exception_handler+0x10a>
ffffffffc0200c9c:	000c6917          	auipc	s2,0xc6
ffffffffc0200ca0:	f4c90913          	addi	s2,s2,-180 # ffffffffc02c6be8 <current>
ffffffffc0200ca4:	00093783          	ld	a5,0(s2)
            do_pgfault(current->mm, tf->cause, tf->tval) == 0)
ffffffffc0200ca8:	11053583          	ld	a1,272(a0)
        if (!trap_in_kernel(tf) && current->mm != NULL &&
ffffffffc0200cac:	7788                	ld	a0,40(a5)
ffffffffc0200cae:	cd11                	beqz	a0,ffffffffc0200cca <exception_handler+0x62>
            do_pgfault(current->mm, tf->cause, tf->tval) == 0)
ffffffffc0200cb0:	862e                	mv	a2,a1
ffffffffc0200cb2:	0004859b          	sext.w	a1,s1
ffffffffc0200cb6:	461020ef          	jal	ra,ffffffffc0203916 <do_pgfault>
        if (!trap_in_kernel(tf) && current->mm != NULL &&
ffffffffc0200cba:	cd2d                	beqz	a0,ffffffffc0200d34 <exception_handler+0xcc>
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200cbc:	10043783          	ld	a5,256(s0)
ffffffffc0200cc0:	1007f793          	andi	a5,a5,256
        {
            break;
        }
        // 修不好：用户态标记退出，交给 trap() 统一 do_exit；内核态缺页直接 panic
        if (!trap_in_kernel(tf))
ffffffffc0200cc4:	e7dd                	bnez	a5,ffffffffc0200d72 <exception_handler+0x10a>
        {
            cprintf("Page fault at 0x%016lx\n", tf->tval);
ffffffffc0200cc6:	11043583          	ld	a1,272(s0)
ffffffffc0200cca:	00006517          	auipc	a0,0x6
ffffffffc0200cce:	8d650513          	addi	a0,a0,-1834 # ffffffffc02065a0 <commands+0x618>
ffffffffc0200cd2:	cc6ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
            current->flags |= PF_EXITING;
ffffffffc0200cd6:	00093703          	ld	a4,0(s2)
    default:
        // 未知异常：打印现场后 panic
        print_trapframe(tf);
        panic("unexpected trap");
    }
}
ffffffffc0200cda:	60e2                	ld	ra,24(sp)
ffffffffc0200cdc:	6442                	ld	s0,16(sp)
            current->flags |= PF_EXITING;
ffffffffc0200cde:	0b072783          	lw	a5,176(a4)
}
ffffffffc0200ce2:	64a2                	ld	s1,8(sp)
ffffffffc0200ce4:	6902                	ld	s2,0(sp)
            current->flags |= PF_EXITING;
ffffffffc0200ce6:	0017e793          	ori	a5,a5,1
ffffffffc0200cea:	0af72823          	sw	a5,176(a4)
}
ffffffffc0200cee:	6105                	addi	sp,sp,32
ffffffffc0200cf0:	8082                	ret
        tf->epc += 4;
ffffffffc0200cf2:	10853783          	ld	a5,264(a0)
}
ffffffffc0200cf6:	6442                	ld	s0,16(sp)
ffffffffc0200cf8:	60e2                	ld	ra,24(sp)
ffffffffc0200cfa:	64a2                	ld	s1,8(sp)
ffffffffc0200cfc:	6902                	ld	s2,0(sp)
        tf->epc += 4;
ffffffffc0200cfe:	0791                	addi	a5,a5,4
ffffffffc0200d00:	10f53423          	sd	a5,264(a0)
}
ffffffffc0200d04:	6105                	addi	sp,sp,32
        syscall();
ffffffffc0200d06:	2ed0406f          	j	ffffffffc02057f2 <syscall>
        cprintf("Breakpoint at 0x%016lx\n", tf->epc);
ffffffffc0200d0a:	10853583          	ld	a1,264(a0)
ffffffffc0200d0e:	00006517          	auipc	a0,0x6
ffffffffc0200d12:	87a50513          	addi	a0,a0,-1926 # ffffffffc0206588 <commands+0x600>
ffffffffc0200d16:	c82ff0ef          	jal	ra,ffffffffc0200198 <cprintf>
        tf->epc += instruction_length(tf->epc);
ffffffffc0200d1a:	10843783          	ld	a5,264(s0)
    return (insn & 0x3) == 0x3 ? 4 : 2;
ffffffffc0200d1e:	460d                	li	a2,3
ffffffffc0200d20:	4691                	li	a3,4
    uint16_t insn = *(volatile uint16_t *)epc;
ffffffffc0200d22:	0007d703          	lhu	a4,0(a5) # 40000 <_binary_obj___user_matrix_out_size+0x338f0>
    return (insn & 0x3) == 0x3 ? 4 : 2;
ffffffffc0200d26:	8b0d                	andi	a4,a4,3
ffffffffc0200d28:	00c70363          	beq	a4,a2,ffffffffc0200d2e <exception_handler+0xc6>
ffffffffc0200d2c:	4689                	li	a3,2
        tf->epc += instruction_length(tf->epc);
ffffffffc0200d2e:	97b6                	add	a5,a5,a3
ffffffffc0200d30:	10f43423          	sd	a5,264(s0)
}
ffffffffc0200d34:	60e2                	ld	ra,24(sp)
ffffffffc0200d36:	6442                	ld	s0,16(sp)
ffffffffc0200d38:	64a2                	ld	s1,8(sp)
ffffffffc0200d3a:	6902                	ld	s2,0(sp)
ffffffffc0200d3c:	6105                	addi	sp,sp,32
ffffffffc0200d3e:	8082                	ret
        cprintf("Illegal instruction at 0x%016lx\n", tf->epc);
ffffffffc0200d40:	10853583          	ld	a1,264(a0)
ffffffffc0200d44:	00006517          	auipc	a0,0x6
ffffffffc0200d48:	81c50513          	addi	a0,a0,-2020 # ffffffffc0206560 <commands+0x5d8>
ffffffffc0200d4c:	c4cff0ef          	jal	ra,ffffffffc0200198 <cprintf>
        tf->epc += instruction_length(tf->epc);
ffffffffc0200d50:	10843783          	ld	a5,264(s0)
    return (insn & 0x3) == 0x3 ? 4 : 2;
ffffffffc0200d54:	468d                	li	a3,3
    uint16_t insn = *(volatile uint16_t *)epc;
ffffffffc0200d56:	0007d703          	lhu	a4,0(a5)
    return (insn & 0x3) == 0x3 ? 4 : 2;
ffffffffc0200d5a:	8b0d                	andi	a4,a4,3
ffffffffc0200d5c:	02d70a63          	beq	a4,a3,ffffffffc0200d90 <exception_handler+0x128>
        tf->epc += instruction_length(tf->epc);
ffffffffc0200d60:	97a6                	add	a5,a5,s1
}
ffffffffc0200d62:	60e2                	ld	ra,24(sp)
        tf->epc += instruction_length(tf->epc);
ffffffffc0200d64:	10f43423          	sd	a5,264(s0)
}
ffffffffc0200d68:	6442                	ld	s0,16(sp)
ffffffffc0200d6a:	64a2                	ld	s1,8(sp)
ffffffffc0200d6c:	6902                	ld	s2,0(sp)
ffffffffc0200d6e:	6105                	addi	sp,sp,32
ffffffffc0200d70:	8082                	ret
            print_trapframe(tf);
ffffffffc0200d72:	8522                	mv	a0,s0
ffffffffc0200d74:	debff0ef          	jal	ra,ffffffffc0200b5e <print_trapframe>
            panic("page fault in kernel mode");
ffffffffc0200d78:	00006617          	auipc	a2,0x6
ffffffffc0200d7c:	84060613          	addi	a2,a2,-1984 # ffffffffc02065b8 <commands+0x630>
ffffffffc0200d80:	0b900593          	li	a1,185
ffffffffc0200d84:	00006517          	auipc	a0,0x6
ffffffffc0200d88:	85450513          	addi	a0,a0,-1964 # ffffffffc02065d8 <commands+0x650>
ffffffffc0200d8c:	ec6ff0ef          	jal	ra,ffffffffc0200452 <__panic>
    return (insn & 0x3) == 0x3 ? 4 : 2;
ffffffffc0200d90:	4491                	li	s1,4
ffffffffc0200d92:	b7f9                	j	ffffffffc0200d60 <exception_handler+0xf8>
        print_trapframe(tf);
ffffffffc0200d94:	8522                	mv	a0,s0
ffffffffc0200d96:	dc9ff0ef          	jal	ra,ffffffffc0200b5e <print_trapframe>
        panic("unexpected trap");
ffffffffc0200d9a:	00006617          	auipc	a2,0x6
ffffffffc0200d9e:	85660613          	addi	a2,a2,-1962 # ffffffffc02065f0 <commands+0x668>
ffffffffc0200da2:	0bf00593          	li	a1,191
ffffffffc0200da6:	00006517          	auipc	a0,0x6
ffffffffc0200daa:	83250513          	addi	a0,a0,-1998 # ffffffffc02065d8 <commands+0x650>
ffffffffc0200dae:	ea4ff0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0200db2 <trap>:
 * trap - handles or dispatches an exception/interrupt. if and when trap() returns,
 * the code in kern/trap/trapentry.S restores the old CPU state saved in the
 * trapframe and then uses the iret instruction to return from the exception.
 * */
void trap(struct trapframe *tf)
{
ffffffffc0200db2:	1101                	addi	sp,sp,-32
ffffffffc0200db4:	e822                	sd	s0,16(sp)
    // dispatch based on what type of trap occurred
    //    cputs("some trap");
    if (current == NULL)
ffffffffc0200db6:	000c6417          	auipc	s0,0xc6
ffffffffc0200dba:	e3240413          	addi	s0,s0,-462 # ffffffffc02c6be8 <current>
ffffffffc0200dbe:	6018                	ld	a4,0(s0)
{
ffffffffc0200dc0:	ec06                	sd	ra,24(sp)
ffffffffc0200dc2:	e426                	sd	s1,8(sp)
ffffffffc0200dc4:	e04a                	sd	s2,0(sp)
    if ((intptr_t)tf->cause < 0)
ffffffffc0200dc6:	11853683          	ld	a3,280(a0)
    if (current == NULL)
ffffffffc0200dca:	cf1d                	beqz	a4,ffffffffc0200e08 <trap+0x56>
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200dcc:	10053483          	ld	s1,256(a0)
        // 启动极早期，进程管理还没初始化，只做分发
        trap_dispatch(tf);
    }
    else
    {
        struct trapframe *otf = current->tf;
ffffffffc0200dd0:	0a073903          	ld	s2,160(a4)
        current->tf = tf;   // 让 syscall()/do_fork 看到本次异常的现场
ffffffffc0200dd4:	f348                	sd	a0,160(a4)
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200dd6:	1004f493          	andi	s1,s1,256
    if ((intptr_t)tf->cause < 0)
ffffffffc0200dda:	0206c463          	bltz	a3,ffffffffc0200e02 <trap+0x50>
        exception_handler(tf);
ffffffffc0200dde:	e8bff0ef          	jal	ra,ffffffffc0200c68 <exception_handler>

        bool in_kernel = trap_in_kernel(tf);

        trap_dispatch(tf);

        current->tf = otf;  // 恢复；内核线程被中断时不能永久改 current->tf
ffffffffc0200de2:	601c                	ld	a5,0(s0)
ffffffffc0200de4:	0b27b023          	sd	s2,160(a5)
        if (!in_kernel)
ffffffffc0200de8:	e499                	bnez	s1,ffffffffc0200df6 <trap+0x44>
        {
            // 只有从用户态返回前才处理退出和抢占
            if (current->flags & PF_EXITING)
ffffffffc0200dea:	0b07a703          	lw	a4,176(a5)
ffffffffc0200dee:	8b05                	andi	a4,a4,1
ffffffffc0200df0:	e329                	bnez	a4,ffffffffc0200e32 <trap+0x80>
            {
                do_exit(-E_KILLED);
            }
            if (current->need_resched)
ffffffffc0200df2:	6f9c                	ld	a5,24(a5)
ffffffffc0200df4:	eb85                	bnez	a5,ffffffffc0200e24 <trap+0x72>
            {
                schedule();
            }
        }
    }
}
ffffffffc0200df6:	60e2                	ld	ra,24(sp)
ffffffffc0200df8:	6442                	ld	s0,16(sp)
ffffffffc0200dfa:	64a2                	ld	s1,8(sp)
ffffffffc0200dfc:	6902                	ld	s2,0(sp)
ffffffffc0200dfe:	6105                	addi	sp,sp,32
ffffffffc0200e00:	8082                	ret
        interrupt_handler(tf);
ffffffffc0200e02:	dbfff0ef          	jal	ra,ffffffffc0200bc0 <interrupt_handler>
ffffffffc0200e06:	bff1                	j	ffffffffc0200de2 <trap+0x30>
    if ((intptr_t)tf->cause < 0)
ffffffffc0200e08:	0006c863          	bltz	a3,ffffffffc0200e18 <trap+0x66>
}
ffffffffc0200e0c:	6442                	ld	s0,16(sp)
ffffffffc0200e0e:	60e2                	ld	ra,24(sp)
ffffffffc0200e10:	64a2                	ld	s1,8(sp)
ffffffffc0200e12:	6902                	ld	s2,0(sp)
ffffffffc0200e14:	6105                	addi	sp,sp,32
        exception_handler(tf);
ffffffffc0200e16:	bd89                	j	ffffffffc0200c68 <exception_handler>
}
ffffffffc0200e18:	6442                	ld	s0,16(sp)
ffffffffc0200e1a:	60e2                	ld	ra,24(sp)
ffffffffc0200e1c:	64a2                	ld	s1,8(sp)
ffffffffc0200e1e:	6902                	ld	s2,0(sp)
ffffffffc0200e20:	6105                	addi	sp,sp,32
        interrupt_handler(tf);
ffffffffc0200e22:	bb79                	j	ffffffffc0200bc0 <interrupt_handler>
}
ffffffffc0200e24:	6442                	ld	s0,16(sp)
ffffffffc0200e26:	60e2                	ld	ra,24(sp)
ffffffffc0200e28:	64a2                	ld	s1,8(sp)
ffffffffc0200e2a:	6902                	ld	s2,0(sp)
ffffffffc0200e2c:	6105                	addi	sp,sp,32
                schedule();
ffffffffc0200e2e:	7dc0406f          	j	ffffffffc020560a <schedule>
                do_exit(-E_KILLED);
ffffffffc0200e32:	555d                	li	a0,-9
ffffffffc0200e34:	3e9030ef          	jal	ra,ffffffffc0204a1c <do_exit>
            if (current->need_resched)
ffffffffc0200e38:	601c                	ld	a5,0(s0)
ffffffffc0200e3a:	bf65                	j	ffffffffc0200df2 <trap+0x40>

ffffffffc0200e3c <__alltraps>:
    LOAD x2, 2*REGBYTES(sp)
    .endm

    .globl __alltraps
__alltraps:
    SAVE_ALL
ffffffffc0200e3c:	14011173          	csrrw	sp,sscratch,sp
ffffffffc0200e40:	00011463          	bnez	sp,ffffffffc0200e48 <__alltraps+0xc>
ffffffffc0200e44:	14002173          	csrr	sp,sscratch
ffffffffc0200e48:	712d                	addi	sp,sp,-288
ffffffffc0200e4a:	e002                	sd	zero,0(sp)
ffffffffc0200e4c:	e406                	sd	ra,8(sp)
ffffffffc0200e4e:	ec0e                	sd	gp,24(sp)
ffffffffc0200e50:	f012                	sd	tp,32(sp)
ffffffffc0200e52:	f416                	sd	t0,40(sp)
ffffffffc0200e54:	f81a                	sd	t1,48(sp)
ffffffffc0200e56:	fc1e                	sd	t2,56(sp)
ffffffffc0200e58:	e0a2                	sd	s0,64(sp)
ffffffffc0200e5a:	e4a6                	sd	s1,72(sp)
ffffffffc0200e5c:	e8aa                	sd	a0,80(sp)
ffffffffc0200e5e:	ecae                	sd	a1,88(sp)
ffffffffc0200e60:	f0b2                	sd	a2,96(sp)
ffffffffc0200e62:	f4b6                	sd	a3,104(sp)
ffffffffc0200e64:	f8ba                	sd	a4,112(sp)
ffffffffc0200e66:	fcbe                	sd	a5,120(sp)
ffffffffc0200e68:	e142                	sd	a6,128(sp)
ffffffffc0200e6a:	e546                	sd	a7,136(sp)
ffffffffc0200e6c:	e94a                	sd	s2,144(sp)
ffffffffc0200e6e:	ed4e                	sd	s3,152(sp)
ffffffffc0200e70:	f152                	sd	s4,160(sp)
ffffffffc0200e72:	f556                	sd	s5,168(sp)
ffffffffc0200e74:	f95a                	sd	s6,176(sp)
ffffffffc0200e76:	fd5e                	sd	s7,184(sp)
ffffffffc0200e78:	e1e2                	sd	s8,192(sp)
ffffffffc0200e7a:	e5e6                	sd	s9,200(sp)
ffffffffc0200e7c:	e9ea                	sd	s10,208(sp)
ffffffffc0200e7e:	edee                	sd	s11,216(sp)
ffffffffc0200e80:	f1f2                	sd	t3,224(sp)
ffffffffc0200e82:	f5f6                	sd	t4,232(sp)
ffffffffc0200e84:	f9fa                	sd	t5,240(sp)
ffffffffc0200e86:	fdfe                	sd	t6,248(sp)
ffffffffc0200e88:	14001473          	csrrw	s0,sscratch,zero
ffffffffc0200e8c:	100024f3          	csrr	s1,sstatus
ffffffffc0200e90:	14102973          	csrr	s2,sepc
ffffffffc0200e94:	143029f3          	csrr	s3,stval
ffffffffc0200e98:	14202a73          	csrr	s4,scause
ffffffffc0200e9c:	e822                	sd	s0,16(sp)
ffffffffc0200e9e:	e226                	sd	s1,256(sp)
ffffffffc0200ea0:	e64a                	sd	s2,264(sp)
ffffffffc0200ea2:	ea4e                	sd	s3,272(sp)
ffffffffc0200ea4:	ee52                	sd	s4,280(sp)

    #lab3:填写你在lab3中实现的代码
    move a0, sp
ffffffffc0200ea6:	850a                	mv	a0,sp
    jal trap
ffffffffc0200ea8:	f0bff0ef          	jal	ra,ffffffffc0200db2 <trap>

ffffffffc0200eac <__trapret>:
    # sp should be the same as before "jal trap"

    .globl __trapret
__trapret:
    RESTORE_ALL
ffffffffc0200eac:	6492                	ld	s1,256(sp)
ffffffffc0200eae:	6932                	ld	s2,264(sp)
ffffffffc0200eb0:	1004f413          	andi	s0,s1,256
ffffffffc0200eb4:	e401                	bnez	s0,ffffffffc0200ebc <__trapret+0x10>
ffffffffc0200eb6:	1200                	addi	s0,sp,288
ffffffffc0200eb8:	14041073          	csrw	sscratch,s0
ffffffffc0200ebc:	10049073          	csrw	sstatus,s1
ffffffffc0200ec0:	14191073          	csrw	sepc,s2
ffffffffc0200ec4:	60a2                	ld	ra,8(sp)
ffffffffc0200ec6:	61e2                	ld	gp,24(sp)
ffffffffc0200ec8:	7202                	ld	tp,32(sp)
ffffffffc0200eca:	72a2                	ld	t0,40(sp)
ffffffffc0200ecc:	7342                	ld	t1,48(sp)
ffffffffc0200ece:	73e2                	ld	t2,56(sp)
ffffffffc0200ed0:	6406                	ld	s0,64(sp)
ffffffffc0200ed2:	64a6                	ld	s1,72(sp)
ffffffffc0200ed4:	6546                	ld	a0,80(sp)
ffffffffc0200ed6:	65e6                	ld	a1,88(sp)
ffffffffc0200ed8:	7606                	ld	a2,96(sp)
ffffffffc0200eda:	76a6                	ld	a3,104(sp)
ffffffffc0200edc:	7746                	ld	a4,112(sp)
ffffffffc0200ede:	77e6                	ld	a5,120(sp)
ffffffffc0200ee0:	680a                	ld	a6,128(sp)
ffffffffc0200ee2:	68aa                	ld	a7,136(sp)
ffffffffc0200ee4:	694a                	ld	s2,144(sp)
ffffffffc0200ee6:	69ea                	ld	s3,152(sp)
ffffffffc0200ee8:	7a0a                	ld	s4,160(sp)
ffffffffc0200eea:	7aaa                	ld	s5,168(sp)
ffffffffc0200eec:	7b4a                	ld	s6,176(sp)
ffffffffc0200eee:	7bea                	ld	s7,184(sp)
ffffffffc0200ef0:	6c0e                	ld	s8,192(sp)
ffffffffc0200ef2:	6cae                	ld	s9,200(sp)
ffffffffc0200ef4:	6d4e                	ld	s10,208(sp)
ffffffffc0200ef6:	6dee                	ld	s11,216(sp)
ffffffffc0200ef8:	7e0e                	ld	t3,224(sp)
ffffffffc0200efa:	7eae                	ld	t4,232(sp)
ffffffffc0200efc:	7f4e                	ld	t5,240(sp)
ffffffffc0200efe:	7fee                	ld	t6,248(sp)
ffffffffc0200f00:	6142                	ld	sp,16(sp)
    # return from supervisor call
    sret
ffffffffc0200f02:	10200073          	sret

ffffffffc0200f06 <forkrets>:
 
    .globl forkrets
forkrets:
    # set stack to this new process's trapframe
    move sp, a0
ffffffffc0200f06:	812a                	mv	sp,a0
    j __trapret
ffffffffc0200f08:	b755                	j	ffffffffc0200eac <__trapret>

ffffffffc0200f0a <default_init>:
 * list_init - initialize a new entry
 * @elm:        new entry to be initialized
 * */
static inline void
list_init(list_entry_t *elm) {
    elm->prev = elm->next = elm;
ffffffffc0200f0a:	000c2797          	auipc	a5,0xc2
ffffffffc0200f0e:	c1678793          	addi	a5,a5,-1002 # ffffffffc02c2b20 <free_area>
ffffffffc0200f12:	e79c                	sd	a5,8(a5)
ffffffffc0200f14:	e39c                	sd	a5,0(a5)

static void
default_init(void)
{
    list_init(&free_list);
    nr_free = 0;
ffffffffc0200f16:	0007a823          	sw	zero,16(a5)
}
ffffffffc0200f1a:	8082                	ret

ffffffffc0200f1c <default_nr_free_pages>:

static size_t
default_nr_free_pages(void)
{
    return nr_free;
}
ffffffffc0200f1c:	000c2517          	auipc	a0,0xc2
ffffffffc0200f20:	c1456503          	lwu	a0,-1004(a0) # ffffffffc02c2b30 <free_area+0x10>
ffffffffc0200f24:	8082                	ret

ffffffffc0200f26 <default_check>:

// below code is used to check the first fit allocation algorithm (your EXERCISE 1)
// NOTICE: You SHOULD NOT CHANGE basic_check, default_check functions!
static void
default_check(void)
{
ffffffffc0200f26:	715d                	addi	sp,sp,-80
ffffffffc0200f28:	e0a2                	sd	s0,64(sp)
 * list_next - get the next entry
 * @listelm:    the list head
 **/
static inline list_entry_t *
list_next(list_entry_t *listelm) {
    return listelm->next;
ffffffffc0200f2a:	000c2417          	auipc	s0,0xc2
ffffffffc0200f2e:	bf640413          	addi	s0,s0,-1034 # ffffffffc02c2b20 <free_area>
ffffffffc0200f32:	641c                	ld	a5,8(s0)
ffffffffc0200f34:	e486                	sd	ra,72(sp)
ffffffffc0200f36:	fc26                	sd	s1,56(sp)
ffffffffc0200f38:	f84a                	sd	s2,48(sp)
ffffffffc0200f3a:	f44e                	sd	s3,40(sp)
ffffffffc0200f3c:	f052                	sd	s4,32(sp)
ffffffffc0200f3e:	ec56                	sd	s5,24(sp)
ffffffffc0200f40:	e85a                	sd	s6,16(sp)
ffffffffc0200f42:	e45e                	sd	s7,8(sp)
ffffffffc0200f44:	e062                	sd	s8,0(sp)
    int count = 0, total = 0;
    list_entry_t *le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc0200f46:	2a878d63          	beq	a5,s0,ffffffffc0201200 <default_check+0x2da>
    int count = 0, total = 0;
ffffffffc0200f4a:	4481                	li	s1,0
ffffffffc0200f4c:	4901                	li	s2,0
 * test_bit - Determine whether a bit is set
 * @nr:     the bit to test
 * @addr:   the address to count from
 * */
static inline bool test_bit(int nr, volatile void *addr) {
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc0200f4e:	ff07b703          	ld	a4,-16(a5)
    {
        struct Page *p = le2page(le, page_link);
        assert(PageProperty(p));
ffffffffc0200f52:	8b09                	andi	a4,a4,2
ffffffffc0200f54:	2a070a63          	beqz	a4,ffffffffc0201208 <default_check+0x2e2>
        count++, total += p->property;
ffffffffc0200f58:	ff87a703          	lw	a4,-8(a5)
ffffffffc0200f5c:	679c                	ld	a5,8(a5)
ffffffffc0200f5e:	2905                	addiw	s2,s2,1
ffffffffc0200f60:	9cb9                	addw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc0200f62:	fe8796e3          	bne	a5,s0,ffffffffc0200f4e <default_check+0x28>
    }
    assert(total == nr_free_pages());
ffffffffc0200f66:	89a6                	mv	s3,s1
ffffffffc0200f68:	6d7000ef          	jal	ra,ffffffffc0201e3e <nr_free_pages>
ffffffffc0200f6c:	6f351e63          	bne	a0,s3,ffffffffc0201668 <default_check+0x742>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0200f70:	4505                	li	a0,1
ffffffffc0200f72:	64f000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0200f76:	8aaa                	mv	s5,a0
ffffffffc0200f78:	42050863          	beqz	a0,ffffffffc02013a8 <default_check+0x482>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0200f7c:	4505                	li	a0,1
ffffffffc0200f7e:	643000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0200f82:	89aa                	mv	s3,a0
ffffffffc0200f84:	70050263          	beqz	a0,ffffffffc0201688 <default_check+0x762>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0200f88:	4505                	li	a0,1
ffffffffc0200f8a:	637000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0200f8e:	8a2a                	mv	s4,a0
ffffffffc0200f90:	48050c63          	beqz	a0,ffffffffc0201428 <default_check+0x502>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0200f94:	293a8a63          	beq	s5,s3,ffffffffc0201228 <default_check+0x302>
ffffffffc0200f98:	28aa8863          	beq	s5,a0,ffffffffc0201228 <default_check+0x302>
ffffffffc0200f9c:	28a98663          	beq	s3,a0,ffffffffc0201228 <default_check+0x302>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0200fa0:	000aa783          	lw	a5,0(s5)
ffffffffc0200fa4:	2a079263          	bnez	a5,ffffffffc0201248 <default_check+0x322>
ffffffffc0200fa8:	0009a783          	lw	a5,0(s3)
ffffffffc0200fac:	28079e63          	bnez	a5,ffffffffc0201248 <default_check+0x322>
ffffffffc0200fb0:	411c                	lw	a5,0(a0)
ffffffffc0200fb2:	28079b63          	bnez	a5,ffffffffc0201248 <default_check+0x322>
extern uint_t va_pa_offset;

static inline ppn_t
page2ppn(struct Page *page)
{
    return page - pages + nbase;
ffffffffc0200fb6:	000c6797          	auipc	a5,0xc6
ffffffffc0200fba:	c1a7b783          	ld	a5,-998(a5) # ffffffffc02c6bd0 <pages>
ffffffffc0200fbe:	40fa8733          	sub	a4,s5,a5
ffffffffc0200fc2:	00007617          	auipc	a2,0x7
ffffffffc0200fc6:	27663603          	ld	a2,630(a2) # ffffffffc0208238 <nbase>
ffffffffc0200fca:	8719                	srai	a4,a4,0x6
ffffffffc0200fcc:	9732                	add	a4,a4,a2
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc0200fce:	000c6697          	auipc	a3,0xc6
ffffffffc0200fd2:	bfa6b683          	ld	a3,-1030(a3) # ffffffffc02c6bc8 <npage>
ffffffffc0200fd6:	06b2                	slli	a3,a3,0xc
}

static inline uintptr_t
page2pa(struct Page *page)
{
    return page2ppn(page) << PGSHIFT;
ffffffffc0200fd8:	0732                	slli	a4,a4,0xc
ffffffffc0200fda:	28d77763          	bgeu	a4,a3,ffffffffc0201268 <default_check+0x342>
    return page - pages + nbase;
ffffffffc0200fde:	40f98733          	sub	a4,s3,a5
ffffffffc0200fe2:	8719                	srai	a4,a4,0x6
ffffffffc0200fe4:	9732                	add	a4,a4,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc0200fe6:	0732                	slli	a4,a4,0xc
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc0200fe8:	4cd77063          	bgeu	a4,a3,ffffffffc02014a8 <default_check+0x582>
    return page - pages + nbase;
ffffffffc0200fec:	40f507b3          	sub	a5,a0,a5
ffffffffc0200ff0:	8799                	srai	a5,a5,0x6
ffffffffc0200ff2:	97b2                	add	a5,a5,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc0200ff4:	07b2                	slli	a5,a5,0xc
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc0200ff6:	30d7f963          	bgeu	a5,a3,ffffffffc0201308 <default_check+0x3e2>
    assert(alloc_page() == NULL);
ffffffffc0200ffa:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0200ffc:	00043c03          	ld	s8,0(s0)
ffffffffc0201000:	00843b83          	ld	s7,8(s0)
    unsigned int nr_free_store = nr_free;
ffffffffc0201004:	01042b03          	lw	s6,16(s0)
    elm->prev = elm->next = elm;
ffffffffc0201008:	e400                	sd	s0,8(s0)
ffffffffc020100a:	e000                	sd	s0,0(s0)
    nr_free = 0;
ffffffffc020100c:	000c2797          	auipc	a5,0xc2
ffffffffc0201010:	b207a223          	sw	zero,-1244(a5) # ffffffffc02c2b30 <free_area+0x10>
    assert(alloc_page() == NULL);
ffffffffc0201014:	5ad000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0201018:	2c051863          	bnez	a0,ffffffffc02012e8 <default_check+0x3c2>
    free_page(p0);
ffffffffc020101c:	4585                	li	a1,1
ffffffffc020101e:	8556                	mv	a0,s5
ffffffffc0201020:	5df000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    free_page(p1);
ffffffffc0201024:	4585                	li	a1,1
ffffffffc0201026:	854e                	mv	a0,s3
ffffffffc0201028:	5d7000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    free_page(p2);
ffffffffc020102c:	4585                	li	a1,1
ffffffffc020102e:	8552                	mv	a0,s4
ffffffffc0201030:	5cf000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    assert(nr_free == 3);
ffffffffc0201034:	4818                	lw	a4,16(s0)
ffffffffc0201036:	478d                	li	a5,3
ffffffffc0201038:	28f71863          	bne	a4,a5,ffffffffc02012c8 <default_check+0x3a2>
    assert((p0 = alloc_page()) != NULL);
ffffffffc020103c:	4505                	li	a0,1
ffffffffc020103e:	583000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0201042:	89aa                	mv	s3,a0
ffffffffc0201044:	26050263          	beqz	a0,ffffffffc02012a8 <default_check+0x382>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0201048:	4505                	li	a0,1
ffffffffc020104a:	577000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc020104e:	8aaa                	mv	s5,a0
ffffffffc0201050:	3a050c63          	beqz	a0,ffffffffc0201408 <default_check+0x4e2>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201054:	4505                	li	a0,1
ffffffffc0201056:	56b000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc020105a:	8a2a                	mv	s4,a0
ffffffffc020105c:	38050663          	beqz	a0,ffffffffc02013e8 <default_check+0x4c2>
    assert(alloc_page() == NULL);
ffffffffc0201060:	4505                	li	a0,1
ffffffffc0201062:	55f000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0201066:	36051163          	bnez	a0,ffffffffc02013c8 <default_check+0x4a2>
    free_page(p0);
ffffffffc020106a:	4585                	li	a1,1
ffffffffc020106c:	854e                	mv	a0,s3
ffffffffc020106e:	591000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    assert(!list_empty(&free_list));
ffffffffc0201072:	641c                	ld	a5,8(s0)
ffffffffc0201074:	20878a63          	beq	a5,s0,ffffffffc0201288 <default_check+0x362>
    assert((p = alloc_page()) == p0);
ffffffffc0201078:	4505                	li	a0,1
ffffffffc020107a:	547000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc020107e:	30a99563          	bne	s3,a0,ffffffffc0201388 <default_check+0x462>
    assert(alloc_page() == NULL);
ffffffffc0201082:	4505                	li	a0,1
ffffffffc0201084:	53d000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0201088:	2e051063          	bnez	a0,ffffffffc0201368 <default_check+0x442>
    assert(nr_free == 0);
ffffffffc020108c:	481c                	lw	a5,16(s0)
ffffffffc020108e:	2a079d63          	bnez	a5,ffffffffc0201348 <default_check+0x422>
    free_page(p);
ffffffffc0201092:	854e                	mv	a0,s3
ffffffffc0201094:	4585                	li	a1,1
    free_list = free_list_store;
ffffffffc0201096:	01843023          	sd	s8,0(s0)
ffffffffc020109a:	01743423          	sd	s7,8(s0)
    nr_free = nr_free_store;
ffffffffc020109e:	01642823          	sw	s6,16(s0)
    free_page(p);
ffffffffc02010a2:	55d000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    free_page(p1);
ffffffffc02010a6:	4585                	li	a1,1
ffffffffc02010a8:	8556                	mv	a0,s5
ffffffffc02010aa:	555000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    free_page(p2);
ffffffffc02010ae:	4585                	li	a1,1
ffffffffc02010b0:	8552                	mv	a0,s4
ffffffffc02010b2:	54d000ef          	jal	ra,ffffffffc0201dfe <free_pages>

    basic_check();

    struct Page *p0 = alloc_pages(5), *p1, *p2;
ffffffffc02010b6:	4515                	li	a0,5
ffffffffc02010b8:	509000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc02010bc:	89aa                	mv	s3,a0
    assert(p0 != NULL);
ffffffffc02010be:	26050563          	beqz	a0,ffffffffc0201328 <default_check+0x402>
ffffffffc02010c2:	651c                	ld	a5,8(a0)
ffffffffc02010c4:	8385                	srli	a5,a5,0x1
ffffffffc02010c6:	8b85                	andi	a5,a5,1
    assert(!PageProperty(p0));
ffffffffc02010c8:	54079063          	bnez	a5,ffffffffc0201608 <default_check+0x6e2>

    list_entry_t free_list_store = free_list;
    list_init(&free_list);
    assert(list_empty(&free_list));
    assert(alloc_page() == NULL);
ffffffffc02010cc:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc02010ce:	00043b03          	ld	s6,0(s0)
ffffffffc02010d2:	00843a83          	ld	s5,8(s0)
ffffffffc02010d6:	e000                	sd	s0,0(s0)
ffffffffc02010d8:	e400                	sd	s0,8(s0)
    assert(alloc_page() == NULL);
ffffffffc02010da:	4e7000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc02010de:	50051563          	bnez	a0,ffffffffc02015e8 <default_check+0x6c2>

    unsigned int nr_free_store = nr_free;
    nr_free = 0;

    free_pages(p0 + 2, 3);
ffffffffc02010e2:	08098a13          	addi	s4,s3,128
ffffffffc02010e6:	8552                	mv	a0,s4
ffffffffc02010e8:	458d                	li	a1,3
    unsigned int nr_free_store = nr_free;
ffffffffc02010ea:	01042b83          	lw	s7,16(s0)
    nr_free = 0;
ffffffffc02010ee:	000c2797          	auipc	a5,0xc2
ffffffffc02010f2:	a407a123          	sw	zero,-1470(a5) # ffffffffc02c2b30 <free_area+0x10>
    free_pages(p0 + 2, 3);
ffffffffc02010f6:	509000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    assert(alloc_pages(4) == NULL);
ffffffffc02010fa:	4511                	li	a0,4
ffffffffc02010fc:	4c5000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0201100:	4c051463          	bnez	a0,ffffffffc02015c8 <default_check+0x6a2>
ffffffffc0201104:	0889b783          	ld	a5,136(s3)
ffffffffc0201108:	8385                	srli	a5,a5,0x1
ffffffffc020110a:	8b85                	andi	a5,a5,1
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc020110c:	48078e63          	beqz	a5,ffffffffc02015a8 <default_check+0x682>
ffffffffc0201110:	0909a703          	lw	a4,144(s3)
ffffffffc0201114:	478d                	li	a5,3
ffffffffc0201116:	48f71963          	bne	a4,a5,ffffffffc02015a8 <default_check+0x682>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc020111a:	450d                	li	a0,3
ffffffffc020111c:	4a5000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0201120:	8c2a                	mv	s8,a0
ffffffffc0201122:	46050363          	beqz	a0,ffffffffc0201588 <default_check+0x662>
    assert(alloc_page() == NULL);
ffffffffc0201126:	4505                	li	a0,1
ffffffffc0201128:	499000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc020112c:	42051e63          	bnez	a0,ffffffffc0201568 <default_check+0x642>
    assert(p0 + 2 == p1);
ffffffffc0201130:	418a1c63          	bne	s4,s8,ffffffffc0201548 <default_check+0x622>

    p2 = p0 + 1;
    free_page(p0);
ffffffffc0201134:	4585                	li	a1,1
ffffffffc0201136:	854e                	mv	a0,s3
ffffffffc0201138:	4c7000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    free_pages(p1, 3);
ffffffffc020113c:	458d                	li	a1,3
ffffffffc020113e:	8552                	mv	a0,s4
ffffffffc0201140:	4bf000ef          	jal	ra,ffffffffc0201dfe <free_pages>
ffffffffc0201144:	0089b783          	ld	a5,8(s3)
    p2 = p0 + 1;
ffffffffc0201148:	04098c13          	addi	s8,s3,64
ffffffffc020114c:	8385                	srli	a5,a5,0x1
ffffffffc020114e:	8b85                	andi	a5,a5,1
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc0201150:	3c078c63          	beqz	a5,ffffffffc0201528 <default_check+0x602>
ffffffffc0201154:	0109a703          	lw	a4,16(s3)
ffffffffc0201158:	4785                	li	a5,1
ffffffffc020115a:	3cf71763          	bne	a4,a5,ffffffffc0201528 <default_check+0x602>
ffffffffc020115e:	008a3783          	ld	a5,8(s4)
ffffffffc0201162:	8385                	srli	a5,a5,0x1
ffffffffc0201164:	8b85                	andi	a5,a5,1
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc0201166:	3a078163          	beqz	a5,ffffffffc0201508 <default_check+0x5e2>
ffffffffc020116a:	010a2703          	lw	a4,16(s4)
ffffffffc020116e:	478d                	li	a5,3
ffffffffc0201170:	38f71c63          	bne	a4,a5,ffffffffc0201508 <default_check+0x5e2>

    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc0201174:	4505                	li	a0,1
ffffffffc0201176:	44b000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc020117a:	36a99763          	bne	s3,a0,ffffffffc02014e8 <default_check+0x5c2>
    free_page(p0);
ffffffffc020117e:	4585                	li	a1,1
ffffffffc0201180:	47f000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc0201184:	4509                	li	a0,2
ffffffffc0201186:	43b000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc020118a:	32aa1f63          	bne	s4,a0,ffffffffc02014c8 <default_check+0x5a2>

    free_pages(p0, 2);
ffffffffc020118e:	4589                	li	a1,2
ffffffffc0201190:	46f000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    free_page(p2);
ffffffffc0201194:	4585                	li	a1,1
ffffffffc0201196:	8562                	mv	a0,s8
ffffffffc0201198:	467000ef          	jal	ra,ffffffffc0201dfe <free_pages>

    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc020119c:	4515                	li	a0,5
ffffffffc020119e:	423000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc02011a2:	89aa                	mv	s3,a0
ffffffffc02011a4:	48050263          	beqz	a0,ffffffffc0201628 <default_check+0x702>
    assert(alloc_page() == NULL);
ffffffffc02011a8:	4505                	li	a0,1
ffffffffc02011aa:	417000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc02011ae:	2c051d63          	bnez	a0,ffffffffc0201488 <default_check+0x562>

    assert(nr_free == 0);
ffffffffc02011b2:	481c                	lw	a5,16(s0)
ffffffffc02011b4:	2a079a63          	bnez	a5,ffffffffc0201468 <default_check+0x542>
    nr_free = nr_free_store;

    free_list = free_list_store;
    free_pages(p0, 5);
ffffffffc02011b8:	4595                	li	a1,5
ffffffffc02011ba:	854e                	mv	a0,s3
    nr_free = nr_free_store;
ffffffffc02011bc:	01742823          	sw	s7,16(s0)
    free_list = free_list_store;
ffffffffc02011c0:	01643023          	sd	s6,0(s0)
ffffffffc02011c4:	01543423          	sd	s5,8(s0)
    free_pages(p0, 5);
ffffffffc02011c8:	437000ef          	jal	ra,ffffffffc0201dfe <free_pages>
    return listelm->next;
ffffffffc02011cc:	641c                	ld	a5,8(s0)

    le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc02011ce:	00878963          	beq	a5,s0,ffffffffc02011e0 <default_check+0x2ba>
    {
        struct Page *p = le2page(le, page_link);
        count--, total -= p->property;
ffffffffc02011d2:	ff87a703          	lw	a4,-8(a5)
ffffffffc02011d6:	679c                	ld	a5,8(a5)
ffffffffc02011d8:	397d                	addiw	s2,s2,-1
ffffffffc02011da:	9c99                	subw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc02011dc:	fe879be3          	bne	a5,s0,ffffffffc02011d2 <default_check+0x2ac>
    }
    assert(count == 0);
ffffffffc02011e0:	26091463          	bnez	s2,ffffffffc0201448 <default_check+0x522>
    assert(total == 0);
ffffffffc02011e4:	46049263          	bnez	s1,ffffffffc0201648 <default_check+0x722>
}
ffffffffc02011e8:	60a6                	ld	ra,72(sp)
ffffffffc02011ea:	6406                	ld	s0,64(sp)
ffffffffc02011ec:	74e2                	ld	s1,56(sp)
ffffffffc02011ee:	7942                	ld	s2,48(sp)
ffffffffc02011f0:	79a2                	ld	s3,40(sp)
ffffffffc02011f2:	7a02                	ld	s4,32(sp)
ffffffffc02011f4:	6ae2                	ld	s5,24(sp)
ffffffffc02011f6:	6b42                	ld	s6,16(sp)
ffffffffc02011f8:	6ba2                	ld	s7,8(sp)
ffffffffc02011fa:	6c02                	ld	s8,0(sp)
ffffffffc02011fc:	6161                	addi	sp,sp,80
ffffffffc02011fe:	8082                	ret
    while ((le = list_next(le)) != &free_list)
ffffffffc0201200:	4981                	li	s3,0
    int count = 0, total = 0;
ffffffffc0201202:	4481                	li	s1,0
ffffffffc0201204:	4901                	li	s2,0
ffffffffc0201206:	b38d                	j	ffffffffc0200f68 <default_check+0x42>
        assert(PageProperty(p));
ffffffffc0201208:	00005697          	auipc	a3,0x5
ffffffffc020120c:	43868693          	addi	a3,a3,1080 # ffffffffc0206640 <commands+0x6b8>
ffffffffc0201210:	00005617          	auipc	a2,0x5
ffffffffc0201214:	44060613          	addi	a2,a2,1088 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201218:	0ef00593          	li	a1,239
ffffffffc020121c:	00005517          	auipc	a0,0x5
ffffffffc0201220:	44c50513          	addi	a0,a0,1100 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201224:	a2eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0201228:	00005697          	auipc	a3,0x5
ffffffffc020122c:	4d868693          	addi	a3,a3,1240 # ffffffffc0206700 <commands+0x778>
ffffffffc0201230:	00005617          	auipc	a2,0x5
ffffffffc0201234:	42060613          	addi	a2,a2,1056 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201238:	0ba00593          	li	a1,186
ffffffffc020123c:	00005517          	auipc	a0,0x5
ffffffffc0201240:	42c50513          	addi	a0,a0,1068 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201244:	a0eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0201248:	00005697          	auipc	a3,0x5
ffffffffc020124c:	4e068693          	addi	a3,a3,1248 # ffffffffc0206728 <commands+0x7a0>
ffffffffc0201250:	00005617          	auipc	a2,0x5
ffffffffc0201254:	40060613          	addi	a2,a2,1024 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201258:	0bb00593          	li	a1,187
ffffffffc020125c:	00005517          	auipc	a0,0x5
ffffffffc0201260:	40c50513          	addi	a0,a0,1036 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201264:	9eeff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc0201268:	00005697          	auipc	a3,0x5
ffffffffc020126c:	50068693          	addi	a3,a3,1280 # ffffffffc0206768 <commands+0x7e0>
ffffffffc0201270:	00005617          	auipc	a2,0x5
ffffffffc0201274:	3e060613          	addi	a2,a2,992 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201278:	0bd00593          	li	a1,189
ffffffffc020127c:	00005517          	auipc	a0,0x5
ffffffffc0201280:	3ec50513          	addi	a0,a0,1004 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201284:	9ceff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(!list_empty(&free_list));
ffffffffc0201288:	00005697          	auipc	a3,0x5
ffffffffc020128c:	56868693          	addi	a3,a3,1384 # ffffffffc02067f0 <commands+0x868>
ffffffffc0201290:	00005617          	auipc	a2,0x5
ffffffffc0201294:	3c060613          	addi	a2,a2,960 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201298:	0d600593          	li	a1,214
ffffffffc020129c:	00005517          	auipc	a0,0x5
ffffffffc02012a0:	3cc50513          	addi	a0,a0,972 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02012a4:	9aeff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc02012a8:	00005697          	auipc	a3,0x5
ffffffffc02012ac:	3f868693          	addi	a3,a3,1016 # ffffffffc02066a0 <commands+0x718>
ffffffffc02012b0:	00005617          	auipc	a2,0x5
ffffffffc02012b4:	3a060613          	addi	a2,a2,928 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02012b8:	0cf00593          	li	a1,207
ffffffffc02012bc:	00005517          	auipc	a0,0x5
ffffffffc02012c0:	3ac50513          	addi	a0,a0,940 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02012c4:	98eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(nr_free == 3);
ffffffffc02012c8:	00005697          	auipc	a3,0x5
ffffffffc02012cc:	51868693          	addi	a3,a3,1304 # ffffffffc02067e0 <commands+0x858>
ffffffffc02012d0:	00005617          	auipc	a2,0x5
ffffffffc02012d4:	38060613          	addi	a2,a2,896 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02012d8:	0cd00593          	li	a1,205
ffffffffc02012dc:	00005517          	auipc	a0,0x5
ffffffffc02012e0:	38c50513          	addi	a0,a0,908 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02012e4:	96eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(alloc_page() == NULL);
ffffffffc02012e8:	00005697          	auipc	a3,0x5
ffffffffc02012ec:	4e068693          	addi	a3,a3,1248 # ffffffffc02067c8 <commands+0x840>
ffffffffc02012f0:	00005617          	auipc	a2,0x5
ffffffffc02012f4:	36060613          	addi	a2,a2,864 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02012f8:	0c800593          	li	a1,200
ffffffffc02012fc:	00005517          	auipc	a0,0x5
ffffffffc0201300:	36c50513          	addi	a0,a0,876 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201304:	94eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc0201308:	00005697          	auipc	a3,0x5
ffffffffc020130c:	4a068693          	addi	a3,a3,1184 # ffffffffc02067a8 <commands+0x820>
ffffffffc0201310:	00005617          	auipc	a2,0x5
ffffffffc0201314:	34060613          	addi	a2,a2,832 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201318:	0bf00593          	li	a1,191
ffffffffc020131c:	00005517          	auipc	a0,0x5
ffffffffc0201320:	34c50513          	addi	a0,a0,844 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201324:	92eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(p0 != NULL);
ffffffffc0201328:	00005697          	auipc	a3,0x5
ffffffffc020132c:	51068693          	addi	a3,a3,1296 # ffffffffc0206838 <commands+0x8b0>
ffffffffc0201330:	00005617          	auipc	a2,0x5
ffffffffc0201334:	32060613          	addi	a2,a2,800 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201338:	0f700593          	li	a1,247
ffffffffc020133c:	00005517          	auipc	a0,0x5
ffffffffc0201340:	32c50513          	addi	a0,a0,812 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201344:	90eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(nr_free == 0);
ffffffffc0201348:	00005697          	auipc	a3,0x5
ffffffffc020134c:	4e068693          	addi	a3,a3,1248 # ffffffffc0206828 <commands+0x8a0>
ffffffffc0201350:	00005617          	auipc	a2,0x5
ffffffffc0201354:	30060613          	addi	a2,a2,768 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201358:	0dc00593          	li	a1,220
ffffffffc020135c:	00005517          	auipc	a0,0x5
ffffffffc0201360:	30c50513          	addi	a0,a0,780 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201364:	8eeff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201368:	00005697          	auipc	a3,0x5
ffffffffc020136c:	46068693          	addi	a3,a3,1120 # ffffffffc02067c8 <commands+0x840>
ffffffffc0201370:	00005617          	auipc	a2,0x5
ffffffffc0201374:	2e060613          	addi	a2,a2,736 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201378:	0da00593          	li	a1,218
ffffffffc020137c:	00005517          	auipc	a0,0x5
ffffffffc0201380:	2ec50513          	addi	a0,a0,748 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201384:	8ceff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p = alloc_page()) == p0);
ffffffffc0201388:	00005697          	auipc	a3,0x5
ffffffffc020138c:	48068693          	addi	a3,a3,1152 # ffffffffc0206808 <commands+0x880>
ffffffffc0201390:	00005617          	auipc	a2,0x5
ffffffffc0201394:	2c060613          	addi	a2,a2,704 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201398:	0d900593          	li	a1,217
ffffffffc020139c:	00005517          	auipc	a0,0x5
ffffffffc02013a0:	2cc50513          	addi	a0,a0,716 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02013a4:	8aeff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc02013a8:	00005697          	auipc	a3,0x5
ffffffffc02013ac:	2f868693          	addi	a3,a3,760 # ffffffffc02066a0 <commands+0x718>
ffffffffc02013b0:	00005617          	auipc	a2,0x5
ffffffffc02013b4:	2a060613          	addi	a2,a2,672 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02013b8:	0b600593          	li	a1,182
ffffffffc02013bc:	00005517          	auipc	a0,0x5
ffffffffc02013c0:	2ac50513          	addi	a0,a0,684 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02013c4:	88eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(alloc_page() == NULL);
ffffffffc02013c8:	00005697          	auipc	a3,0x5
ffffffffc02013cc:	40068693          	addi	a3,a3,1024 # ffffffffc02067c8 <commands+0x840>
ffffffffc02013d0:	00005617          	auipc	a2,0x5
ffffffffc02013d4:	28060613          	addi	a2,a2,640 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02013d8:	0d300593          	li	a1,211
ffffffffc02013dc:	00005517          	auipc	a0,0x5
ffffffffc02013e0:	28c50513          	addi	a0,a0,652 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02013e4:	86eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc02013e8:	00005697          	auipc	a3,0x5
ffffffffc02013ec:	2f868693          	addi	a3,a3,760 # ffffffffc02066e0 <commands+0x758>
ffffffffc02013f0:	00005617          	auipc	a2,0x5
ffffffffc02013f4:	26060613          	addi	a2,a2,608 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02013f8:	0d100593          	li	a1,209
ffffffffc02013fc:	00005517          	auipc	a0,0x5
ffffffffc0201400:	26c50513          	addi	a0,a0,620 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201404:	84eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0201408:	00005697          	auipc	a3,0x5
ffffffffc020140c:	2b868693          	addi	a3,a3,696 # ffffffffc02066c0 <commands+0x738>
ffffffffc0201410:	00005617          	auipc	a2,0x5
ffffffffc0201414:	24060613          	addi	a2,a2,576 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201418:	0d000593          	li	a1,208
ffffffffc020141c:	00005517          	auipc	a0,0x5
ffffffffc0201420:	24c50513          	addi	a0,a0,588 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201424:	82eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201428:	00005697          	auipc	a3,0x5
ffffffffc020142c:	2b868693          	addi	a3,a3,696 # ffffffffc02066e0 <commands+0x758>
ffffffffc0201430:	00005617          	auipc	a2,0x5
ffffffffc0201434:	22060613          	addi	a2,a2,544 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201438:	0b800593          	li	a1,184
ffffffffc020143c:	00005517          	auipc	a0,0x5
ffffffffc0201440:	22c50513          	addi	a0,a0,556 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201444:	80eff0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(count == 0);
ffffffffc0201448:	00005697          	auipc	a3,0x5
ffffffffc020144c:	54068693          	addi	a3,a3,1344 # ffffffffc0206988 <commands+0xa00>
ffffffffc0201450:	00005617          	auipc	a2,0x5
ffffffffc0201454:	20060613          	addi	a2,a2,512 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201458:	12500593          	li	a1,293
ffffffffc020145c:	00005517          	auipc	a0,0x5
ffffffffc0201460:	20c50513          	addi	a0,a0,524 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201464:	feffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(nr_free == 0);
ffffffffc0201468:	00005697          	auipc	a3,0x5
ffffffffc020146c:	3c068693          	addi	a3,a3,960 # ffffffffc0206828 <commands+0x8a0>
ffffffffc0201470:	00005617          	auipc	a2,0x5
ffffffffc0201474:	1e060613          	addi	a2,a2,480 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201478:	11900593          	li	a1,281
ffffffffc020147c:	00005517          	auipc	a0,0x5
ffffffffc0201480:	1ec50513          	addi	a0,a0,492 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201484:	fcffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201488:	00005697          	auipc	a3,0x5
ffffffffc020148c:	34068693          	addi	a3,a3,832 # ffffffffc02067c8 <commands+0x840>
ffffffffc0201490:	00005617          	auipc	a2,0x5
ffffffffc0201494:	1c060613          	addi	a2,a2,448 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201498:	11700593          	li	a1,279
ffffffffc020149c:	00005517          	auipc	a0,0x5
ffffffffc02014a0:	1cc50513          	addi	a0,a0,460 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02014a4:	faffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc02014a8:	00005697          	auipc	a3,0x5
ffffffffc02014ac:	2e068693          	addi	a3,a3,736 # ffffffffc0206788 <commands+0x800>
ffffffffc02014b0:	00005617          	auipc	a2,0x5
ffffffffc02014b4:	1a060613          	addi	a2,a2,416 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02014b8:	0be00593          	li	a1,190
ffffffffc02014bc:	00005517          	auipc	a0,0x5
ffffffffc02014c0:	1ac50513          	addi	a0,a0,428 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02014c4:	f8ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc02014c8:	00005697          	auipc	a3,0x5
ffffffffc02014cc:	48068693          	addi	a3,a3,1152 # ffffffffc0206948 <commands+0x9c0>
ffffffffc02014d0:	00005617          	auipc	a2,0x5
ffffffffc02014d4:	18060613          	addi	a2,a2,384 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02014d8:	11100593          	li	a1,273
ffffffffc02014dc:	00005517          	auipc	a0,0x5
ffffffffc02014e0:	18c50513          	addi	a0,a0,396 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02014e4:	f6ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc02014e8:	00005697          	auipc	a3,0x5
ffffffffc02014ec:	44068693          	addi	a3,a3,1088 # ffffffffc0206928 <commands+0x9a0>
ffffffffc02014f0:	00005617          	auipc	a2,0x5
ffffffffc02014f4:	16060613          	addi	a2,a2,352 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02014f8:	10f00593          	li	a1,271
ffffffffc02014fc:	00005517          	auipc	a0,0x5
ffffffffc0201500:	16c50513          	addi	a0,a0,364 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201504:	f4ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc0201508:	00005697          	auipc	a3,0x5
ffffffffc020150c:	3f868693          	addi	a3,a3,1016 # ffffffffc0206900 <commands+0x978>
ffffffffc0201510:	00005617          	auipc	a2,0x5
ffffffffc0201514:	14060613          	addi	a2,a2,320 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201518:	10d00593          	li	a1,269
ffffffffc020151c:	00005517          	auipc	a0,0x5
ffffffffc0201520:	14c50513          	addi	a0,a0,332 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201524:	f2ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc0201528:	00005697          	auipc	a3,0x5
ffffffffc020152c:	3b068693          	addi	a3,a3,944 # ffffffffc02068d8 <commands+0x950>
ffffffffc0201530:	00005617          	auipc	a2,0x5
ffffffffc0201534:	12060613          	addi	a2,a2,288 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201538:	10c00593          	li	a1,268
ffffffffc020153c:	00005517          	auipc	a0,0x5
ffffffffc0201540:	12c50513          	addi	a0,a0,300 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201544:	f0ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(p0 + 2 == p1);
ffffffffc0201548:	00005697          	auipc	a3,0x5
ffffffffc020154c:	38068693          	addi	a3,a3,896 # ffffffffc02068c8 <commands+0x940>
ffffffffc0201550:	00005617          	auipc	a2,0x5
ffffffffc0201554:	10060613          	addi	a2,a2,256 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201558:	10700593          	li	a1,263
ffffffffc020155c:	00005517          	auipc	a0,0x5
ffffffffc0201560:	10c50513          	addi	a0,a0,268 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201564:	eeffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201568:	00005697          	auipc	a3,0x5
ffffffffc020156c:	26068693          	addi	a3,a3,608 # ffffffffc02067c8 <commands+0x840>
ffffffffc0201570:	00005617          	auipc	a2,0x5
ffffffffc0201574:	0e060613          	addi	a2,a2,224 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201578:	10600593          	li	a1,262
ffffffffc020157c:	00005517          	auipc	a0,0x5
ffffffffc0201580:	0ec50513          	addi	a0,a0,236 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201584:	ecffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc0201588:	00005697          	auipc	a3,0x5
ffffffffc020158c:	32068693          	addi	a3,a3,800 # ffffffffc02068a8 <commands+0x920>
ffffffffc0201590:	00005617          	auipc	a2,0x5
ffffffffc0201594:	0c060613          	addi	a2,a2,192 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201598:	10500593          	li	a1,261
ffffffffc020159c:	00005517          	auipc	a0,0x5
ffffffffc02015a0:	0cc50513          	addi	a0,a0,204 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02015a4:	eaffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc02015a8:	00005697          	auipc	a3,0x5
ffffffffc02015ac:	2d068693          	addi	a3,a3,720 # ffffffffc0206878 <commands+0x8f0>
ffffffffc02015b0:	00005617          	auipc	a2,0x5
ffffffffc02015b4:	0a060613          	addi	a2,a2,160 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02015b8:	10400593          	li	a1,260
ffffffffc02015bc:	00005517          	auipc	a0,0x5
ffffffffc02015c0:	0ac50513          	addi	a0,a0,172 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02015c4:	e8ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(alloc_pages(4) == NULL);
ffffffffc02015c8:	00005697          	auipc	a3,0x5
ffffffffc02015cc:	29868693          	addi	a3,a3,664 # ffffffffc0206860 <commands+0x8d8>
ffffffffc02015d0:	00005617          	auipc	a2,0x5
ffffffffc02015d4:	08060613          	addi	a2,a2,128 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02015d8:	10300593          	li	a1,259
ffffffffc02015dc:	00005517          	auipc	a0,0x5
ffffffffc02015e0:	08c50513          	addi	a0,a0,140 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02015e4:	e6ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(alloc_page() == NULL);
ffffffffc02015e8:	00005697          	auipc	a3,0x5
ffffffffc02015ec:	1e068693          	addi	a3,a3,480 # ffffffffc02067c8 <commands+0x840>
ffffffffc02015f0:	00005617          	auipc	a2,0x5
ffffffffc02015f4:	06060613          	addi	a2,a2,96 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02015f8:	0fd00593          	li	a1,253
ffffffffc02015fc:	00005517          	auipc	a0,0x5
ffffffffc0201600:	06c50513          	addi	a0,a0,108 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201604:	e4ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(!PageProperty(p0));
ffffffffc0201608:	00005697          	auipc	a3,0x5
ffffffffc020160c:	24068693          	addi	a3,a3,576 # ffffffffc0206848 <commands+0x8c0>
ffffffffc0201610:	00005617          	auipc	a2,0x5
ffffffffc0201614:	04060613          	addi	a2,a2,64 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201618:	0f800593          	li	a1,248
ffffffffc020161c:	00005517          	auipc	a0,0x5
ffffffffc0201620:	04c50513          	addi	a0,a0,76 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201624:	e2ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc0201628:	00005697          	auipc	a3,0x5
ffffffffc020162c:	34068693          	addi	a3,a3,832 # ffffffffc0206968 <commands+0x9e0>
ffffffffc0201630:	00005617          	auipc	a2,0x5
ffffffffc0201634:	02060613          	addi	a2,a2,32 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201638:	11600593          	li	a1,278
ffffffffc020163c:	00005517          	auipc	a0,0x5
ffffffffc0201640:	02c50513          	addi	a0,a0,44 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201644:	e0ffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(total == 0);
ffffffffc0201648:	00005697          	auipc	a3,0x5
ffffffffc020164c:	35068693          	addi	a3,a3,848 # ffffffffc0206998 <commands+0xa10>
ffffffffc0201650:	00005617          	auipc	a2,0x5
ffffffffc0201654:	00060613          	mv	a2,a2
ffffffffc0201658:	12600593          	li	a1,294
ffffffffc020165c:	00005517          	auipc	a0,0x5
ffffffffc0201660:	00c50513          	addi	a0,a0,12 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201664:	deffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(total == nr_free_pages());
ffffffffc0201668:	00005697          	auipc	a3,0x5
ffffffffc020166c:	01868693          	addi	a3,a3,24 # ffffffffc0206680 <commands+0x6f8>
ffffffffc0201670:	00005617          	auipc	a2,0x5
ffffffffc0201674:	fe060613          	addi	a2,a2,-32 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201678:	0f200593          	li	a1,242
ffffffffc020167c:	00005517          	auipc	a0,0x5
ffffffffc0201680:	fec50513          	addi	a0,a0,-20 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201684:	dcffe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0201688:	00005697          	auipc	a3,0x5
ffffffffc020168c:	03868693          	addi	a3,a3,56 # ffffffffc02066c0 <commands+0x738>
ffffffffc0201690:	00005617          	auipc	a2,0x5
ffffffffc0201694:	fc060613          	addi	a2,a2,-64 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201698:	0b700593          	li	a1,183
ffffffffc020169c:	00005517          	auipc	a0,0x5
ffffffffc02016a0:	fcc50513          	addi	a0,a0,-52 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02016a4:	daffe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc02016a8 <default_free_pages>:
{
ffffffffc02016a8:	1141                	addi	sp,sp,-16
ffffffffc02016aa:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02016ac:	14058463          	beqz	a1,ffffffffc02017f4 <default_free_pages+0x14c>
    for (; p != base + n; p++)
ffffffffc02016b0:	00659693          	slli	a3,a1,0x6
ffffffffc02016b4:	96aa                	add	a3,a3,a0
ffffffffc02016b6:	87aa                	mv	a5,a0
ffffffffc02016b8:	02d50263          	beq	a0,a3,ffffffffc02016dc <default_free_pages+0x34>
ffffffffc02016bc:	6798                	ld	a4,8(a5)
ffffffffc02016be:	8b05                	andi	a4,a4,1
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc02016c0:	10071a63          	bnez	a4,ffffffffc02017d4 <default_free_pages+0x12c>
ffffffffc02016c4:	6798                	ld	a4,8(a5)
ffffffffc02016c6:	8b09                	andi	a4,a4,2
ffffffffc02016c8:	10071663          	bnez	a4,ffffffffc02017d4 <default_free_pages+0x12c>
        p->flags = 0;
ffffffffc02016cc:	0007b423          	sd	zero,8(a5)
}

static inline void
set_page_ref(struct Page *page, int val)
{
    page->ref = val;
ffffffffc02016d0:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p++)
ffffffffc02016d4:	04078793          	addi	a5,a5,64
ffffffffc02016d8:	fed792e3          	bne	a5,a3,ffffffffc02016bc <default_free_pages+0x14>
    base->property = n;
ffffffffc02016dc:	2581                	sext.w	a1,a1
ffffffffc02016de:	c90c                	sw	a1,16(a0)
    SetPageProperty(base);
ffffffffc02016e0:	00850893          	addi	a7,a0,8
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc02016e4:	4789                	li	a5,2
ffffffffc02016e6:	40f8b02f          	amoor.d	zero,a5,(a7)
    nr_free += n;
ffffffffc02016ea:	000c1697          	auipc	a3,0xc1
ffffffffc02016ee:	43668693          	addi	a3,a3,1078 # ffffffffc02c2b20 <free_area>
ffffffffc02016f2:	4a98                	lw	a4,16(a3)
    return list->next == list;
ffffffffc02016f4:	669c                	ld	a5,8(a3)
        list_add(&free_list, &(base->page_link));
ffffffffc02016f6:	01850613          	addi	a2,a0,24
    nr_free += n;
ffffffffc02016fa:	9db9                	addw	a1,a1,a4
ffffffffc02016fc:	ca8c                	sw	a1,16(a3)
    if (list_empty(&free_list))
ffffffffc02016fe:	0ad78463          	beq	a5,a3,ffffffffc02017a6 <default_free_pages+0xfe>
            struct Page *page = le2page(le, page_link);
ffffffffc0201702:	fe878713          	addi	a4,a5,-24
ffffffffc0201706:	0006b803          	ld	a6,0(a3)
    if (list_empty(&free_list))
ffffffffc020170a:	4581                	li	a1,0
            if (base < page)
ffffffffc020170c:	00e56a63          	bltu	a0,a4,ffffffffc0201720 <default_free_pages+0x78>
    return listelm->next;
ffffffffc0201710:	6798                	ld	a4,8(a5)
            else if (list_next(le) == &free_list)
ffffffffc0201712:	04d70c63          	beq	a4,a3,ffffffffc020176a <default_free_pages+0xc2>
    for (; p != base + n; p++)
ffffffffc0201716:	87ba                	mv	a5,a4
            struct Page *page = le2page(le, page_link);
ffffffffc0201718:	fe878713          	addi	a4,a5,-24
            if (base < page)
ffffffffc020171c:	fee57ae3          	bgeu	a0,a4,ffffffffc0201710 <default_free_pages+0x68>
ffffffffc0201720:	c199                	beqz	a1,ffffffffc0201726 <default_free_pages+0x7e>
ffffffffc0201722:	0106b023          	sd	a6,0(a3)
    __list_add(elm, listelm->prev, listelm);
ffffffffc0201726:	6398                	ld	a4,0(a5)
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_add(list_entry_t *elm, list_entry_t *prev, list_entry_t *next) {
    prev->next = next->prev = elm;
ffffffffc0201728:	e390                	sd	a2,0(a5)
ffffffffc020172a:	e710                	sd	a2,8(a4)
    elm->next = next;
ffffffffc020172c:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc020172e:	ed18                	sd	a4,24(a0)
    if (le != &free_list)
ffffffffc0201730:	00d70d63          	beq	a4,a3,ffffffffc020174a <default_free_pages+0xa2>
        if (p + p->property == base)
ffffffffc0201734:	ff872583          	lw	a1,-8(a4)
        p = le2page(le, page_link);
ffffffffc0201738:	fe870613          	addi	a2,a4,-24
        if (p + p->property == base)
ffffffffc020173c:	02059813          	slli	a6,a1,0x20
ffffffffc0201740:	01a85793          	srli	a5,a6,0x1a
ffffffffc0201744:	97b2                	add	a5,a5,a2
ffffffffc0201746:	02f50c63          	beq	a0,a5,ffffffffc020177e <default_free_pages+0xd6>
    return listelm->next;
ffffffffc020174a:	711c                	ld	a5,32(a0)
    if (le != &free_list)
ffffffffc020174c:	00d78c63          	beq	a5,a3,ffffffffc0201764 <default_free_pages+0xbc>
        if (base + base->property == p)
ffffffffc0201750:	4910                	lw	a2,16(a0)
        p = le2page(le, page_link);
ffffffffc0201752:	fe878693          	addi	a3,a5,-24
        if (base + base->property == p)
ffffffffc0201756:	02061593          	slli	a1,a2,0x20
ffffffffc020175a:	01a5d713          	srli	a4,a1,0x1a
ffffffffc020175e:	972a                	add	a4,a4,a0
ffffffffc0201760:	04e68a63          	beq	a3,a4,ffffffffc02017b4 <default_free_pages+0x10c>
}
ffffffffc0201764:	60a2                	ld	ra,8(sp)
ffffffffc0201766:	0141                	addi	sp,sp,16
ffffffffc0201768:	8082                	ret
    prev->next = next->prev = elm;
ffffffffc020176a:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc020176c:	f114                	sd	a3,32(a0)
    return listelm->next;
ffffffffc020176e:	6798                	ld	a4,8(a5)
    elm->prev = prev;
ffffffffc0201770:	ed1c                	sd	a5,24(a0)
        while ((le = list_next(le)) != &free_list)
ffffffffc0201772:	02d70763          	beq	a4,a3,ffffffffc02017a0 <default_free_pages+0xf8>
    prev->next = next->prev = elm;
ffffffffc0201776:	8832                	mv	a6,a2
ffffffffc0201778:	4585                	li	a1,1
    for (; p != base + n; p++)
ffffffffc020177a:	87ba                	mv	a5,a4
ffffffffc020177c:	bf71                	j	ffffffffc0201718 <default_free_pages+0x70>
            p->property += base->property;
ffffffffc020177e:	491c                	lw	a5,16(a0)
ffffffffc0201780:	9dbd                	addw	a1,a1,a5
ffffffffc0201782:	feb72c23          	sw	a1,-8(a4)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0201786:	57f5                	li	a5,-3
ffffffffc0201788:	60f8b02f          	amoand.d	zero,a5,(a7)
    __list_del(listelm->prev, listelm->next);
ffffffffc020178c:	01853803          	ld	a6,24(a0)
ffffffffc0201790:	710c                	ld	a1,32(a0)
            base = p;
ffffffffc0201792:	8532                	mv	a0,a2
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_del(list_entry_t *prev, list_entry_t *next) {
    prev->next = next;
ffffffffc0201794:	00b83423          	sd	a1,8(a6)
    return listelm->next;
ffffffffc0201798:	671c                	ld	a5,8(a4)
    next->prev = prev;
ffffffffc020179a:	0105b023          	sd	a6,0(a1)
ffffffffc020179e:	b77d                	j	ffffffffc020174c <default_free_pages+0xa4>
ffffffffc02017a0:	e290                	sd	a2,0(a3)
        while ((le = list_next(le)) != &free_list)
ffffffffc02017a2:	873e                	mv	a4,a5
ffffffffc02017a4:	bf41                	j	ffffffffc0201734 <default_free_pages+0x8c>
}
ffffffffc02017a6:	60a2                	ld	ra,8(sp)
    prev->next = next->prev = elm;
ffffffffc02017a8:	e390                	sd	a2,0(a5)
ffffffffc02017aa:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc02017ac:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc02017ae:	ed1c                	sd	a5,24(a0)
ffffffffc02017b0:	0141                	addi	sp,sp,16
ffffffffc02017b2:	8082                	ret
            base->property += p->property;
ffffffffc02017b4:	ff87a703          	lw	a4,-8(a5)
ffffffffc02017b8:	ff078693          	addi	a3,a5,-16
ffffffffc02017bc:	9e39                	addw	a2,a2,a4
ffffffffc02017be:	c910                	sw	a2,16(a0)
ffffffffc02017c0:	5775                	li	a4,-3
ffffffffc02017c2:	60e6b02f          	amoand.d	zero,a4,(a3)
    __list_del(listelm->prev, listelm->next);
ffffffffc02017c6:	6398                	ld	a4,0(a5)
ffffffffc02017c8:	679c                	ld	a5,8(a5)
}
ffffffffc02017ca:	60a2                	ld	ra,8(sp)
    prev->next = next;
ffffffffc02017cc:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc02017ce:	e398                	sd	a4,0(a5)
ffffffffc02017d0:	0141                	addi	sp,sp,16
ffffffffc02017d2:	8082                	ret
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc02017d4:	00005697          	auipc	a3,0x5
ffffffffc02017d8:	1dc68693          	addi	a3,a3,476 # ffffffffc02069b0 <commands+0xa28>
ffffffffc02017dc:	00005617          	auipc	a2,0x5
ffffffffc02017e0:	e7460613          	addi	a2,a2,-396 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02017e4:	06700593          	li	a1,103
ffffffffc02017e8:	00005517          	auipc	a0,0x5
ffffffffc02017ec:	e8050513          	addi	a0,a0,-384 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02017f0:	c63fe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(n > 0);
ffffffffc02017f4:	00005697          	auipc	a3,0x5
ffffffffc02017f8:	1b468693          	addi	a3,a3,436 # ffffffffc02069a8 <commands+0xa20>
ffffffffc02017fc:	00005617          	auipc	a2,0x5
ffffffffc0201800:	e5460613          	addi	a2,a2,-428 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201804:	06300593          	li	a1,99
ffffffffc0201808:	00005517          	auipc	a0,0x5
ffffffffc020180c:	e6050513          	addi	a0,a0,-416 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201810:	c43fe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0201814 <default_alloc_pages>:
    assert(n > 0);
ffffffffc0201814:	c941                	beqz	a0,ffffffffc02018a4 <default_alloc_pages+0x90>
    if (n > nr_free)
ffffffffc0201816:	000c1597          	auipc	a1,0xc1
ffffffffc020181a:	30a58593          	addi	a1,a1,778 # ffffffffc02c2b20 <free_area>
ffffffffc020181e:	0105a803          	lw	a6,16(a1)
ffffffffc0201822:	872a                	mv	a4,a0
ffffffffc0201824:	02081793          	slli	a5,a6,0x20
ffffffffc0201828:	9381                	srli	a5,a5,0x20
ffffffffc020182a:	00a7ee63          	bltu	a5,a0,ffffffffc0201846 <default_alloc_pages+0x32>
    list_entry_t *le = &free_list;
ffffffffc020182e:	87ae                	mv	a5,a1
ffffffffc0201830:	a801                	j	ffffffffc0201840 <default_alloc_pages+0x2c>
        if (p->property >= n)
ffffffffc0201832:	ff87a683          	lw	a3,-8(a5)
ffffffffc0201836:	02069613          	slli	a2,a3,0x20
ffffffffc020183a:	9201                	srli	a2,a2,0x20
ffffffffc020183c:	00e67763          	bgeu	a2,a4,ffffffffc020184a <default_alloc_pages+0x36>
    return listelm->next;
ffffffffc0201840:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != &free_list)
ffffffffc0201842:	feb798e3          	bne	a5,a1,ffffffffc0201832 <default_alloc_pages+0x1e>
        return NULL;
ffffffffc0201846:	4501                	li	a0,0
}
ffffffffc0201848:	8082                	ret
    return listelm->prev;
ffffffffc020184a:	0007b883          	ld	a7,0(a5)
    __list_del(listelm->prev, listelm->next);
ffffffffc020184e:	0087b303          	ld	t1,8(a5)
        struct Page *p = le2page(le, page_link);
ffffffffc0201852:	fe878513          	addi	a0,a5,-24
            p->property = page->property - n;
ffffffffc0201856:	00070e1b          	sext.w	t3,a4
    prev->next = next;
ffffffffc020185a:	0068b423          	sd	t1,8(a7)
    next->prev = prev;
ffffffffc020185e:	01133023          	sd	a7,0(t1)
        if (page->property > n)
ffffffffc0201862:	02c77863          	bgeu	a4,a2,ffffffffc0201892 <default_alloc_pages+0x7e>
            struct Page *p = page + n;
ffffffffc0201866:	071a                	slli	a4,a4,0x6
ffffffffc0201868:	972a                	add	a4,a4,a0
            p->property = page->property - n;
ffffffffc020186a:	41c686bb          	subw	a3,a3,t3
ffffffffc020186e:	cb14                	sw	a3,16(a4)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0201870:	00870613          	addi	a2,a4,8
ffffffffc0201874:	4689                	li	a3,2
ffffffffc0201876:	40d6302f          	amoor.d	zero,a3,(a2)
    __list_add(elm, listelm, listelm->next);
ffffffffc020187a:	0088b683          	ld	a3,8(a7)
            list_add(prev, &(p->page_link));
ffffffffc020187e:	01870613          	addi	a2,a4,24
        nr_free -= n;
ffffffffc0201882:	0105a803          	lw	a6,16(a1)
    prev->next = next->prev = elm;
ffffffffc0201886:	e290                	sd	a2,0(a3)
ffffffffc0201888:	00c8b423          	sd	a2,8(a7)
    elm->next = next;
ffffffffc020188c:	f314                	sd	a3,32(a4)
    elm->prev = prev;
ffffffffc020188e:	01173c23          	sd	a7,24(a4)
ffffffffc0201892:	41c8083b          	subw	a6,a6,t3
ffffffffc0201896:	0105a823          	sw	a6,16(a1)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc020189a:	5775                	li	a4,-3
ffffffffc020189c:	17c1                	addi	a5,a5,-16
ffffffffc020189e:	60e7b02f          	amoand.d	zero,a4,(a5)
}
ffffffffc02018a2:	8082                	ret
{
ffffffffc02018a4:	1141                	addi	sp,sp,-16
    assert(n > 0);
ffffffffc02018a6:	00005697          	auipc	a3,0x5
ffffffffc02018aa:	10268693          	addi	a3,a3,258 # ffffffffc02069a8 <commands+0xa20>
ffffffffc02018ae:	00005617          	auipc	a2,0x5
ffffffffc02018b2:	da260613          	addi	a2,a2,-606 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02018b6:	03d00593          	li	a1,61
ffffffffc02018ba:	00005517          	auipc	a0,0x5
ffffffffc02018be:	dae50513          	addi	a0,a0,-594 # ffffffffc0206668 <commands+0x6e0>
{
ffffffffc02018c2:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02018c4:	b8ffe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc02018c8 <default_init_memmap>:
{
ffffffffc02018c8:	1141                	addi	sp,sp,-16
ffffffffc02018ca:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02018cc:	c5e9                	beqz	a1,ffffffffc0201996 <default_init_memmap+0xce>
    for (; p != base + n; p++)
ffffffffc02018ce:	00659693          	slli	a3,a1,0x6
ffffffffc02018d2:	96aa                	add	a3,a3,a0
ffffffffc02018d4:	87aa                	mv	a5,a0
ffffffffc02018d6:	00d50f63          	beq	a0,a3,ffffffffc02018f4 <default_init_memmap+0x2c>
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc02018da:	6798                	ld	a4,8(a5)
ffffffffc02018dc:	8b05                	andi	a4,a4,1
        assert(PageReserved(p));
ffffffffc02018de:	cf49                	beqz	a4,ffffffffc0201978 <default_init_memmap+0xb0>
        p->flags = p->property = 0;
ffffffffc02018e0:	0007a823          	sw	zero,16(a5)
ffffffffc02018e4:	0007b423          	sd	zero,8(a5)
ffffffffc02018e8:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p++)
ffffffffc02018ec:	04078793          	addi	a5,a5,64
ffffffffc02018f0:	fed795e3          	bne	a5,a3,ffffffffc02018da <default_init_memmap+0x12>
    base->property = n;
ffffffffc02018f4:	2581                	sext.w	a1,a1
ffffffffc02018f6:	c90c                	sw	a1,16(a0)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc02018f8:	4789                	li	a5,2
ffffffffc02018fa:	00850713          	addi	a4,a0,8
ffffffffc02018fe:	40f7302f          	amoor.d	zero,a5,(a4)
    nr_free += n;
ffffffffc0201902:	000c1697          	auipc	a3,0xc1
ffffffffc0201906:	21e68693          	addi	a3,a3,542 # ffffffffc02c2b20 <free_area>
ffffffffc020190a:	4a98                	lw	a4,16(a3)
    return list->next == list;
ffffffffc020190c:	669c                	ld	a5,8(a3)
        list_add(&free_list, &(base->page_link));
ffffffffc020190e:	01850613          	addi	a2,a0,24
    nr_free += n;
ffffffffc0201912:	9db9                	addw	a1,a1,a4
ffffffffc0201914:	ca8c                	sw	a1,16(a3)
    if (list_empty(&free_list))
ffffffffc0201916:	04d78a63          	beq	a5,a3,ffffffffc020196a <default_init_memmap+0xa2>
            struct Page *page = le2page(le, page_link);
ffffffffc020191a:	fe878713          	addi	a4,a5,-24
ffffffffc020191e:	0006b803          	ld	a6,0(a3)
    if (list_empty(&free_list))
ffffffffc0201922:	4581                	li	a1,0
            if (base < page)
ffffffffc0201924:	00e56a63          	bltu	a0,a4,ffffffffc0201938 <default_init_memmap+0x70>
    return listelm->next;
ffffffffc0201928:	6798                	ld	a4,8(a5)
            else if (list_next(le) == &free_list)
ffffffffc020192a:	02d70263          	beq	a4,a3,ffffffffc020194e <default_init_memmap+0x86>
    for (; p != base + n; p++)
ffffffffc020192e:	87ba                	mv	a5,a4
            struct Page *page = le2page(le, page_link);
ffffffffc0201930:	fe878713          	addi	a4,a5,-24
            if (base < page)
ffffffffc0201934:	fee57ae3          	bgeu	a0,a4,ffffffffc0201928 <default_init_memmap+0x60>
ffffffffc0201938:	c199                	beqz	a1,ffffffffc020193e <default_init_memmap+0x76>
ffffffffc020193a:	0106b023          	sd	a6,0(a3)
    __list_add(elm, listelm->prev, listelm);
ffffffffc020193e:	6398                	ld	a4,0(a5)
}
ffffffffc0201940:	60a2                	ld	ra,8(sp)
    prev->next = next->prev = elm;
ffffffffc0201942:	e390                	sd	a2,0(a5)
ffffffffc0201944:	e710                	sd	a2,8(a4)
    elm->next = next;
ffffffffc0201946:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0201948:	ed18                	sd	a4,24(a0)
ffffffffc020194a:	0141                	addi	sp,sp,16
ffffffffc020194c:	8082                	ret
    prev->next = next->prev = elm;
ffffffffc020194e:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc0201950:	f114                	sd	a3,32(a0)
    return listelm->next;
ffffffffc0201952:	6798                	ld	a4,8(a5)
    elm->prev = prev;
ffffffffc0201954:	ed1c                	sd	a5,24(a0)
        while ((le = list_next(le)) != &free_list)
ffffffffc0201956:	00d70663          	beq	a4,a3,ffffffffc0201962 <default_init_memmap+0x9a>
    prev->next = next->prev = elm;
ffffffffc020195a:	8832                	mv	a6,a2
ffffffffc020195c:	4585                	li	a1,1
    for (; p != base + n; p++)
ffffffffc020195e:	87ba                	mv	a5,a4
ffffffffc0201960:	bfc1                	j	ffffffffc0201930 <default_init_memmap+0x68>
}
ffffffffc0201962:	60a2                	ld	ra,8(sp)
ffffffffc0201964:	e290                	sd	a2,0(a3)
ffffffffc0201966:	0141                	addi	sp,sp,16
ffffffffc0201968:	8082                	ret
ffffffffc020196a:	60a2                	ld	ra,8(sp)
ffffffffc020196c:	e390                	sd	a2,0(a5)
ffffffffc020196e:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc0201970:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0201972:	ed1c                	sd	a5,24(a0)
ffffffffc0201974:	0141                	addi	sp,sp,16
ffffffffc0201976:	8082                	ret
        assert(PageReserved(p));
ffffffffc0201978:	00005697          	auipc	a3,0x5
ffffffffc020197c:	06068693          	addi	a3,a3,96 # ffffffffc02069d8 <commands+0xa50>
ffffffffc0201980:	00005617          	auipc	a2,0x5
ffffffffc0201984:	cd060613          	addi	a2,a2,-816 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201988:	45ed                	li	a1,27
ffffffffc020198a:	00005517          	auipc	a0,0x5
ffffffffc020198e:	cde50513          	addi	a0,a0,-802 # ffffffffc0206668 <commands+0x6e0>
ffffffffc0201992:	ac1fe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(n > 0);
ffffffffc0201996:	00005697          	auipc	a3,0x5
ffffffffc020199a:	01268693          	addi	a3,a3,18 # ffffffffc02069a8 <commands+0xa20>
ffffffffc020199e:	00005617          	auipc	a2,0x5
ffffffffc02019a2:	cb260613          	addi	a2,a2,-846 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02019a6:	45dd                	li	a1,23
ffffffffc02019a8:	00005517          	auipc	a0,0x5
ffffffffc02019ac:	cc050513          	addi	a0,a0,-832 # ffffffffc0206668 <commands+0x6e0>
ffffffffc02019b0:	aa3fe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc02019b4 <slob_free>:
static void slob_free(void *block, int size)
{
	slob_t *cur, *b = (slob_t *)block;
	unsigned long flags;

	if (!block)
ffffffffc02019b4:	c94d                	beqz	a0,ffffffffc0201a66 <slob_free+0xb2>
{
ffffffffc02019b6:	1141                	addi	sp,sp,-16
ffffffffc02019b8:	e022                	sd	s0,0(sp)
ffffffffc02019ba:	e406                	sd	ra,8(sp)
ffffffffc02019bc:	842a                	mv	s0,a0
		return;

	if (size)
ffffffffc02019be:	e9c1                	bnez	a1,ffffffffc0201a4e <slob_free+0x9a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02019c0:	100027f3          	csrr	a5,sstatus
ffffffffc02019c4:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02019c6:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02019c8:	ebd9                	bnez	a5,ffffffffc0201a5e <slob_free+0xaa>
		b->units = SLOB_UNITS(size);

	/* Find reinsertion point */
	spin_lock_irqsave(&slob_lock, flags);
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc02019ca:	000c1617          	auipc	a2,0xc1
ffffffffc02019ce:	d4660613          	addi	a2,a2,-698 # ffffffffc02c2710 <slobfree>
ffffffffc02019d2:	621c                	ld	a5,0(a2)
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc02019d4:	873e                	mv	a4,a5
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc02019d6:	679c                	ld	a5,8(a5)
ffffffffc02019d8:	02877a63          	bgeu	a4,s0,ffffffffc0201a0c <slob_free+0x58>
ffffffffc02019dc:	00f46463          	bltu	s0,a5,ffffffffc02019e4 <slob_free+0x30>
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc02019e0:	fef76ae3          	bltu	a4,a5,ffffffffc02019d4 <slob_free+0x20>
			break;

	if (b + b->units == cur->next)
ffffffffc02019e4:	400c                	lw	a1,0(s0)
ffffffffc02019e6:	00459693          	slli	a3,a1,0x4
ffffffffc02019ea:	96a2                	add	a3,a3,s0
ffffffffc02019ec:	02d78a63          	beq	a5,a3,ffffffffc0201a20 <slob_free+0x6c>
		b->next = cur->next->next;
	}
	else
		b->next = cur->next;

	if (cur + cur->units == b)
ffffffffc02019f0:	4314                	lw	a3,0(a4)
		b->next = cur->next;
ffffffffc02019f2:	e41c                	sd	a5,8(s0)
	if (cur + cur->units == b)
ffffffffc02019f4:	00469793          	slli	a5,a3,0x4
ffffffffc02019f8:	97ba                	add	a5,a5,a4
ffffffffc02019fa:	02f40e63          	beq	s0,a5,ffffffffc0201a36 <slob_free+0x82>
	{
		cur->units += b->units;
		cur->next = b->next;
	}
	else
		cur->next = b;
ffffffffc02019fe:	e700                	sd	s0,8(a4)

	slobfree = cur;
ffffffffc0201a00:	e218                	sd	a4,0(a2)
    if (flag)
ffffffffc0201a02:	e129                	bnez	a0,ffffffffc0201a44 <slob_free+0x90>

	spin_unlock_irqrestore(&slob_lock, flags);
}
ffffffffc0201a04:	60a2                	ld	ra,8(sp)
ffffffffc0201a06:	6402                	ld	s0,0(sp)
ffffffffc0201a08:	0141                	addi	sp,sp,16
ffffffffc0201a0a:	8082                	ret
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc0201a0c:	fcf764e3          	bltu	a4,a5,ffffffffc02019d4 <slob_free+0x20>
ffffffffc0201a10:	fcf472e3          	bgeu	s0,a5,ffffffffc02019d4 <slob_free+0x20>
	if (b + b->units == cur->next)
ffffffffc0201a14:	400c                	lw	a1,0(s0)
ffffffffc0201a16:	00459693          	slli	a3,a1,0x4
ffffffffc0201a1a:	96a2                	add	a3,a3,s0
ffffffffc0201a1c:	fcd79ae3          	bne	a5,a3,ffffffffc02019f0 <slob_free+0x3c>
		b->units += cur->next->units;
ffffffffc0201a20:	4394                	lw	a3,0(a5)
		b->next = cur->next->next;
ffffffffc0201a22:	679c                	ld	a5,8(a5)
		b->units += cur->next->units;
ffffffffc0201a24:	9db5                	addw	a1,a1,a3
ffffffffc0201a26:	c00c                	sw	a1,0(s0)
	if (cur + cur->units == b)
ffffffffc0201a28:	4314                	lw	a3,0(a4)
		b->next = cur->next->next;
ffffffffc0201a2a:	e41c                	sd	a5,8(s0)
	if (cur + cur->units == b)
ffffffffc0201a2c:	00469793          	slli	a5,a3,0x4
ffffffffc0201a30:	97ba                	add	a5,a5,a4
ffffffffc0201a32:	fcf416e3          	bne	s0,a5,ffffffffc02019fe <slob_free+0x4a>
		cur->units += b->units;
ffffffffc0201a36:	401c                	lw	a5,0(s0)
		cur->next = b->next;
ffffffffc0201a38:	640c                	ld	a1,8(s0)
	slobfree = cur;
ffffffffc0201a3a:	e218                	sd	a4,0(a2)
		cur->units += b->units;
ffffffffc0201a3c:	9ebd                	addw	a3,a3,a5
ffffffffc0201a3e:	c314                	sw	a3,0(a4)
		cur->next = b->next;
ffffffffc0201a40:	e70c                	sd	a1,8(a4)
ffffffffc0201a42:	d169                	beqz	a0,ffffffffc0201a04 <slob_free+0x50>
}
ffffffffc0201a44:	6402                	ld	s0,0(sp)
ffffffffc0201a46:	60a2                	ld	ra,8(sp)
ffffffffc0201a48:	0141                	addi	sp,sp,16
        intr_enable();
ffffffffc0201a4a:	f1ffe06f          	j	ffffffffc0200968 <intr_enable>
		b->units = SLOB_UNITS(size);
ffffffffc0201a4e:	25bd                	addiw	a1,a1,15
ffffffffc0201a50:	8191                	srli	a1,a1,0x4
ffffffffc0201a52:	c10c                	sw	a1,0(a0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201a54:	100027f3          	csrr	a5,sstatus
ffffffffc0201a58:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0201a5a:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201a5c:	d7bd                	beqz	a5,ffffffffc02019ca <slob_free+0x16>
        intr_disable();
ffffffffc0201a5e:	f11fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        return 1;
ffffffffc0201a62:	4505                	li	a0,1
ffffffffc0201a64:	b79d                	j	ffffffffc02019ca <slob_free+0x16>
ffffffffc0201a66:	8082                	ret

ffffffffc0201a68 <__slob_get_free_pages.constprop.0>:
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201a68:	4785                	li	a5,1
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0201a6a:	1141                	addi	sp,sp,-16
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201a6c:	00a7953b          	sllw	a0,a5,a0
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0201a70:	e406                	sd	ra,8(sp)
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201a72:	34e000ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
	if (!page)
ffffffffc0201a76:	c91d                	beqz	a0,ffffffffc0201aac <__slob_get_free_pages.constprop.0+0x44>
    return page - pages + nbase;
ffffffffc0201a78:	000c5697          	auipc	a3,0xc5
ffffffffc0201a7c:	1586b683          	ld	a3,344(a3) # ffffffffc02c6bd0 <pages>
ffffffffc0201a80:	8d15                	sub	a0,a0,a3
ffffffffc0201a82:	8519                	srai	a0,a0,0x6
ffffffffc0201a84:	00006697          	auipc	a3,0x6
ffffffffc0201a88:	7b46b683          	ld	a3,1972(a3) # ffffffffc0208238 <nbase>
ffffffffc0201a8c:	9536                	add	a0,a0,a3
    return KADDR(page2pa(page));
ffffffffc0201a8e:	00c51793          	slli	a5,a0,0xc
ffffffffc0201a92:	83b1                	srli	a5,a5,0xc
ffffffffc0201a94:	000c5717          	auipc	a4,0xc5
ffffffffc0201a98:	13473703          	ld	a4,308(a4) # ffffffffc02c6bc8 <npage>
    return page2ppn(page) << PGSHIFT;
ffffffffc0201a9c:	0532                	slli	a0,a0,0xc
    return KADDR(page2pa(page));
ffffffffc0201a9e:	00e7fa63          	bgeu	a5,a4,ffffffffc0201ab2 <__slob_get_free_pages.constprop.0+0x4a>
ffffffffc0201aa2:	000c5697          	auipc	a3,0xc5
ffffffffc0201aa6:	13e6b683          	ld	a3,318(a3) # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0201aaa:	9536                	add	a0,a0,a3
}
ffffffffc0201aac:	60a2                	ld	ra,8(sp)
ffffffffc0201aae:	0141                	addi	sp,sp,16
ffffffffc0201ab0:	8082                	ret
ffffffffc0201ab2:	86aa                	mv	a3,a0
ffffffffc0201ab4:	00005617          	auipc	a2,0x5
ffffffffc0201ab8:	f8460613          	addi	a2,a2,-124 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0201abc:	07100593          	li	a1,113
ffffffffc0201ac0:	00005517          	auipc	a0,0x5
ffffffffc0201ac4:	fa050513          	addi	a0,a0,-96 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0201ac8:	98bfe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0201acc <slob_alloc.constprop.0>:
static void *slob_alloc(size_t size, gfp_t gfp, int align)
ffffffffc0201acc:	1101                	addi	sp,sp,-32
ffffffffc0201ace:	ec06                	sd	ra,24(sp)
ffffffffc0201ad0:	e822                	sd	s0,16(sp)
ffffffffc0201ad2:	e426                	sd	s1,8(sp)
ffffffffc0201ad4:	e04a                	sd	s2,0(sp)
	assert((size + SLOB_UNIT) < PAGE_SIZE);
ffffffffc0201ad6:	01050713          	addi	a4,a0,16
ffffffffc0201ada:	6785                	lui	a5,0x1
ffffffffc0201adc:	0cf77363          	bgeu	a4,a5,ffffffffc0201ba2 <slob_alloc.constprop.0+0xd6>
	int delta = 0, units = SLOB_UNITS(size);
ffffffffc0201ae0:	00f50493          	addi	s1,a0,15
ffffffffc0201ae4:	8091                	srli	s1,s1,0x4
ffffffffc0201ae6:	2481                	sext.w	s1,s1
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201ae8:	10002673          	csrr	a2,sstatus
ffffffffc0201aec:	8a09                	andi	a2,a2,2
ffffffffc0201aee:	e25d                	bnez	a2,ffffffffc0201b94 <slob_alloc.constprop.0+0xc8>
	prev = slobfree;
ffffffffc0201af0:	000c1917          	auipc	s2,0xc1
ffffffffc0201af4:	c2090913          	addi	s2,s2,-992 # ffffffffc02c2710 <slobfree>
ffffffffc0201af8:	00093683          	ld	a3,0(s2)
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201afc:	669c                	ld	a5,8(a3)
		if (cur->units >= units + delta)
ffffffffc0201afe:	4398                	lw	a4,0(a5)
ffffffffc0201b00:	08975e63          	bge	a4,s1,ffffffffc0201b9c <slob_alloc.constprop.0+0xd0>
		if (cur == slobfree)
ffffffffc0201b04:	00f68b63          	beq	a3,a5,ffffffffc0201b1a <slob_alloc.constprop.0+0x4e>
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201b08:	6780                	ld	s0,8(a5)
		if (cur->units >= units + delta)
ffffffffc0201b0a:	4018                	lw	a4,0(s0)
ffffffffc0201b0c:	02975a63          	bge	a4,s1,ffffffffc0201b40 <slob_alloc.constprop.0+0x74>
		if (cur == slobfree)
ffffffffc0201b10:	00093683          	ld	a3,0(s2)
ffffffffc0201b14:	87a2                	mv	a5,s0
ffffffffc0201b16:	fef699e3          	bne	a3,a5,ffffffffc0201b08 <slob_alloc.constprop.0+0x3c>
    if (flag)
ffffffffc0201b1a:	ee31                	bnez	a2,ffffffffc0201b76 <slob_alloc.constprop.0+0xaa>
			cur = (slob_t *)__slob_get_free_page(gfp);
ffffffffc0201b1c:	4501                	li	a0,0
ffffffffc0201b1e:	f4bff0ef          	jal	ra,ffffffffc0201a68 <__slob_get_free_pages.constprop.0>
ffffffffc0201b22:	842a                	mv	s0,a0
			if (!cur)
ffffffffc0201b24:	cd05                	beqz	a0,ffffffffc0201b5c <slob_alloc.constprop.0+0x90>
			slob_free(cur, PAGE_SIZE);
ffffffffc0201b26:	6585                	lui	a1,0x1
ffffffffc0201b28:	e8dff0ef          	jal	ra,ffffffffc02019b4 <slob_free>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201b2c:	10002673          	csrr	a2,sstatus
ffffffffc0201b30:	8a09                	andi	a2,a2,2
ffffffffc0201b32:	ee05                	bnez	a2,ffffffffc0201b6a <slob_alloc.constprop.0+0x9e>
			cur = slobfree;
ffffffffc0201b34:	00093783          	ld	a5,0(s2)
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201b38:	6780                	ld	s0,8(a5)
		if (cur->units >= units + delta)
ffffffffc0201b3a:	4018                	lw	a4,0(s0)
ffffffffc0201b3c:	fc974ae3          	blt	a4,s1,ffffffffc0201b10 <slob_alloc.constprop.0+0x44>
			if (cur->units == units)	/* exact fit? */
ffffffffc0201b40:	04e48763          	beq	s1,a4,ffffffffc0201b8e <slob_alloc.constprop.0+0xc2>
				prev->next = cur + units;
ffffffffc0201b44:	00449693          	slli	a3,s1,0x4
ffffffffc0201b48:	96a2                	add	a3,a3,s0
ffffffffc0201b4a:	e794                	sd	a3,8(a5)
				prev->next->next = cur->next;
ffffffffc0201b4c:	640c                	ld	a1,8(s0)
				prev->next->units = cur->units - units;
ffffffffc0201b4e:	9f05                	subw	a4,a4,s1
ffffffffc0201b50:	c298                	sw	a4,0(a3)
				prev->next->next = cur->next;
ffffffffc0201b52:	e68c                	sd	a1,8(a3)
				cur->units = units;
ffffffffc0201b54:	c004                	sw	s1,0(s0)
			slobfree = prev;
ffffffffc0201b56:	00f93023          	sd	a5,0(s2)
    if (flag)
ffffffffc0201b5a:	e20d                	bnez	a2,ffffffffc0201b7c <slob_alloc.constprop.0+0xb0>
}
ffffffffc0201b5c:	60e2                	ld	ra,24(sp)
ffffffffc0201b5e:	8522                	mv	a0,s0
ffffffffc0201b60:	6442                	ld	s0,16(sp)
ffffffffc0201b62:	64a2                	ld	s1,8(sp)
ffffffffc0201b64:	6902                	ld	s2,0(sp)
ffffffffc0201b66:	6105                	addi	sp,sp,32
ffffffffc0201b68:	8082                	ret
        intr_disable();
ffffffffc0201b6a:	e05fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
			cur = slobfree;
ffffffffc0201b6e:	00093783          	ld	a5,0(s2)
        return 1;
ffffffffc0201b72:	4605                	li	a2,1
ffffffffc0201b74:	b7d1                	j	ffffffffc0201b38 <slob_alloc.constprop.0+0x6c>
        intr_enable();
ffffffffc0201b76:	df3fe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0201b7a:	b74d                	j	ffffffffc0201b1c <slob_alloc.constprop.0+0x50>
ffffffffc0201b7c:	dedfe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
}
ffffffffc0201b80:	60e2                	ld	ra,24(sp)
ffffffffc0201b82:	8522                	mv	a0,s0
ffffffffc0201b84:	6442                	ld	s0,16(sp)
ffffffffc0201b86:	64a2                	ld	s1,8(sp)
ffffffffc0201b88:	6902                	ld	s2,0(sp)
ffffffffc0201b8a:	6105                	addi	sp,sp,32
ffffffffc0201b8c:	8082                	ret
				prev->next = cur->next; /* unlink */
ffffffffc0201b8e:	6418                	ld	a4,8(s0)
ffffffffc0201b90:	e798                	sd	a4,8(a5)
ffffffffc0201b92:	b7d1                	j	ffffffffc0201b56 <slob_alloc.constprop.0+0x8a>
        intr_disable();
ffffffffc0201b94:	ddbfe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        return 1;
ffffffffc0201b98:	4605                	li	a2,1
ffffffffc0201b9a:	bf99                	j	ffffffffc0201af0 <slob_alloc.constprop.0+0x24>
		if (cur->units >= units + delta)
ffffffffc0201b9c:	843e                	mv	s0,a5
ffffffffc0201b9e:	87b6                	mv	a5,a3
ffffffffc0201ba0:	b745                	j	ffffffffc0201b40 <slob_alloc.constprop.0+0x74>
	assert((size + SLOB_UNIT) < PAGE_SIZE);
ffffffffc0201ba2:	00005697          	auipc	a3,0x5
ffffffffc0201ba6:	ece68693          	addi	a3,a3,-306 # ffffffffc0206a70 <default_pmm_manager+0x70>
ffffffffc0201baa:	00005617          	auipc	a2,0x5
ffffffffc0201bae:	aa660613          	addi	a2,a2,-1370 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0201bb2:	06300593          	li	a1,99
ffffffffc0201bb6:	00005517          	auipc	a0,0x5
ffffffffc0201bba:	eda50513          	addi	a0,a0,-294 # ffffffffc0206a90 <default_pmm_manager+0x90>
ffffffffc0201bbe:	895fe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0201bc2 <kmalloc_init>:
	cprintf("use SLOB allocator\n");
}

inline void
kmalloc_init(void)
{
ffffffffc0201bc2:	1141                	addi	sp,sp,-16
	cprintf("use SLOB allocator\n");
ffffffffc0201bc4:	00005517          	auipc	a0,0x5
ffffffffc0201bc8:	ee450513          	addi	a0,a0,-284 # ffffffffc0206aa8 <default_pmm_manager+0xa8>
{
ffffffffc0201bcc:	e406                	sd	ra,8(sp)
	cprintf("use SLOB allocator\n");
ffffffffc0201bce:	dcafe0ef          	jal	ra,ffffffffc0200198 <cprintf>
	slob_init();
	cprintf("kmalloc_init() succeeded!\n");
}
ffffffffc0201bd2:	60a2                	ld	ra,8(sp)
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0201bd4:	00005517          	auipc	a0,0x5
ffffffffc0201bd8:	eec50513          	addi	a0,a0,-276 # ffffffffc0206ac0 <default_pmm_manager+0xc0>
}
ffffffffc0201bdc:	0141                	addi	sp,sp,16
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0201bde:	dbafe06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0201be2 <kmalloc>:
	return 0;
}

void *
kmalloc(size_t size)
{
ffffffffc0201be2:	1101                	addi	sp,sp,-32
ffffffffc0201be4:	e04a                	sd	s2,0(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201be6:	6905                	lui	s2,0x1
{
ffffffffc0201be8:	e822                	sd	s0,16(sp)
ffffffffc0201bea:	ec06                	sd	ra,24(sp)
ffffffffc0201bec:	e426                	sd	s1,8(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201bee:	fef90793          	addi	a5,s2,-17 # fef <_binary_obj___user_faultread_out_size-0x8f51>
{
ffffffffc0201bf2:	842a                	mv	s0,a0
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201bf4:	04a7f963          	bgeu	a5,a0,ffffffffc0201c46 <kmalloc+0x64>
	bb = slob_alloc(sizeof(bigblock_t), gfp, 0);
ffffffffc0201bf8:	4561                	li	a0,24
ffffffffc0201bfa:	ed3ff0ef          	jal	ra,ffffffffc0201acc <slob_alloc.constprop.0>
ffffffffc0201bfe:	84aa                	mv	s1,a0
	if (!bb)
ffffffffc0201c00:	c929                	beqz	a0,ffffffffc0201c52 <kmalloc+0x70>
	bb->order = find_order(size);
ffffffffc0201c02:	0004079b          	sext.w	a5,s0
	int order = 0;
ffffffffc0201c06:	4501                	li	a0,0
	for (; size > 4096; size >>= 1)
ffffffffc0201c08:	00f95763          	bge	s2,a5,ffffffffc0201c16 <kmalloc+0x34>
ffffffffc0201c0c:	6705                	lui	a4,0x1
ffffffffc0201c0e:	8785                	srai	a5,a5,0x1
		order++;
ffffffffc0201c10:	2505                	addiw	a0,a0,1
	for (; size > 4096; size >>= 1)
ffffffffc0201c12:	fef74ee3          	blt	a4,a5,ffffffffc0201c0e <kmalloc+0x2c>
	bb->order = find_order(size);
ffffffffc0201c16:	c088                	sw	a0,0(s1)
	bb->pages = (void *)__slob_get_free_pages(gfp, bb->order);
ffffffffc0201c18:	e51ff0ef          	jal	ra,ffffffffc0201a68 <__slob_get_free_pages.constprop.0>
ffffffffc0201c1c:	e488                	sd	a0,8(s1)
ffffffffc0201c1e:	842a                	mv	s0,a0
	if (bb->pages)
ffffffffc0201c20:	c525                	beqz	a0,ffffffffc0201c88 <kmalloc+0xa6>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201c22:	100027f3          	csrr	a5,sstatus
ffffffffc0201c26:	8b89                	andi	a5,a5,2
ffffffffc0201c28:	ef8d                	bnez	a5,ffffffffc0201c62 <kmalloc+0x80>
		bb->next = bigblocks;
ffffffffc0201c2a:	000c5797          	auipc	a5,0xc5
ffffffffc0201c2e:	f8678793          	addi	a5,a5,-122 # ffffffffc02c6bb0 <bigblocks>
ffffffffc0201c32:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0201c34:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0201c36:	e898                	sd	a4,16(s1)
	return __kmalloc(size, 0);
}
ffffffffc0201c38:	60e2                	ld	ra,24(sp)
ffffffffc0201c3a:	8522                	mv	a0,s0
ffffffffc0201c3c:	6442                	ld	s0,16(sp)
ffffffffc0201c3e:	64a2                	ld	s1,8(sp)
ffffffffc0201c40:	6902                	ld	s2,0(sp)
ffffffffc0201c42:	6105                	addi	sp,sp,32
ffffffffc0201c44:	8082                	ret
		m = slob_alloc(size + SLOB_UNIT, gfp, 0);
ffffffffc0201c46:	0541                	addi	a0,a0,16
ffffffffc0201c48:	e85ff0ef          	jal	ra,ffffffffc0201acc <slob_alloc.constprop.0>
		return m ? (void *)(m + 1) : 0;
ffffffffc0201c4c:	01050413          	addi	s0,a0,16
ffffffffc0201c50:	f565                	bnez	a0,ffffffffc0201c38 <kmalloc+0x56>
ffffffffc0201c52:	4401                	li	s0,0
}
ffffffffc0201c54:	60e2                	ld	ra,24(sp)
ffffffffc0201c56:	8522                	mv	a0,s0
ffffffffc0201c58:	6442                	ld	s0,16(sp)
ffffffffc0201c5a:	64a2                	ld	s1,8(sp)
ffffffffc0201c5c:	6902                	ld	s2,0(sp)
ffffffffc0201c5e:	6105                	addi	sp,sp,32
ffffffffc0201c60:	8082                	ret
        intr_disable();
ffffffffc0201c62:	d0dfe0ef          	jal	ra,ffffffffc020096e <intr_disable>
		bb->next = bigblocks;
ffffffffc0201c66:	000c5797          	auipc	a5,0xc5
ffffffffc0201c6a:	f4a78793          	addi	a5,a5,-182 # ffffffffc02c6bb0 <bigblocks>
ffffffffc0201c6e:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0201c70:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0201c72:	e898                	sd	a4,16(s1)
        intr_enable();
ffffffffc0201c74:	cf5fe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
		return bb->pages;
ffffffffc0201c78:	6480                	ld	s0,8(s1)
}
ffffffffc0201c7a:	60e2                	ld	ra,24(sp)
ffffffffc0201c7c:	64a2                	ld	s1,8(sp)
ffffffffc0201c7e:	8522                	mv	a0,s0
ffffffffc0201c80:	6442                	ld	s0,16(sp)
ffffffffc0201c82:	6902                	ld	s2,0(sp)
ffffffffc0201c84:	6105                	addi	sp,sp,32
ffffffffc0201c86:	8082                	ret
	slob_free(bb, sizeof(bigblock_t));
ffffffffc0201c88:	45e1                	li	a1,24
ffffffffc0201c8a:	8526                	mv	a0,s1
ffffffffc0201c8c:	d29ff0ef          	jal	ra,ffffffffc02019b4 <slob_free>
	return __kmalloc(size, 0);
ffffffffc0201c90:	b765                	j	ffffffffc0201c38 <kmalloc+0x56>

ffffffffc0201c92 <kfree>:
void kfree(void *block)
{
	bigblock_t *bb, **last = &bigblocks;
	unsigned long flags;

	if (!block)
ffffffffc0201c92:	c169                	beqz	a0,ffffffffc0201d54 <kfree+0xc2>
{
ffffffffc0201c94:	1101                	addi	sp,sp,-32
ffffffffc0201c96:	e822                	sd	s0,16(sp)
ffffffffc0201c98:	ec06                	sd	ra,24(sp)
ffffffffc0201c9a:	e426                	sd	s1,8(sp)
		return;

	if (!((unsigned long)block & (PAGE_SIZE - 1)))
ffffffffc0201c9c:	03451793          	slli	a5,a0,0x34
ffffffffc0201ca0:	842a                	mv	s0,a0
ffffffffc0201ca2:	e3d9                	bnez	a5,ffffffffc0201d28 <kfree+0x96>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201ca4:	100027f3          	csrr	a5,sstatus
ffffffffc0201ca8:	8b89                	andi	a5,a5,2
ffffffffc0201caa:	e7d9                	bnez	a5,ffffffffc0201d38 <kfree+0xa6>
	{
		/* might be on the big block list */
		spin_lock_irqsave(&block_lock, flags);
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201cac:	000c5797          	auipc	a5,0xc5
ffffffffc0201cb0:	f047b783          	ld	a5,-252(a5) # ffffffffc02c6bb0 <bigblocks>
    return 0;
ffffffffc0201cb4:	4601                	li	a2,0
ffffffffc0201cb6:	cbad                	beqz	a5,ffffffffc0201d28 <kfree+0x96>
	bigblock_t *bb, **last = &bigblocks;
ffffffffc0201cb8:	000c5697          	auipc	a3,0xc5
ffffffffc0201cbc:	ef868693          	addi	a3,a3,-264 # ffffffffc02c6bb0 <bigblocks>
ffffffffc0201cc0:	a021                	j	ffffffffc0201cc8 <kfree+0x36>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201cc2:	01048693          	addi	a3,s1,16
ffffffffc0201cc6:	c3a5                	beqz	a5,ffffffffc0201d26 <kfree+0x94>
		{
			if (bb->pages == block)
ffffffffc0201cc8:	6798                	ld	a4,8(a5)
ffffffffc0201cca:	84be                	mv	s1,a5
			{
				*last = bb->next;
ffffffffc0201ccc:	6b9c                	ld	a5,16(a5)
			if (bb->pages == block)
ffffffffc0201cce:	fe871ae3          	bne	a4,s0,ffffffffc0201cc2 <kfree+0x30>
				*last = bb->next;
ffffffffc0201cd2:	e29c                	sd	a5,0(a3)
    if (flag)
ffffffffc0201cd4:	ee2d                	bnez	a2,ffffffffc0201d4e <kfree+0xbc>
    return pa2page(PADDR(kva));
ffffffffc0201cd6:	c02007b7          	lui	a5,0xc0200
				spin_unlock_irqrestore(&block_lock, flags);
				__slob_free_pages((unsigned long)block, bb->order);
ffffffffc0201cda:	4098                	lw	a4,0(s1)
ffffffffc0201cdc:	08f46963          	bltu	s0,a5,ffffffffc0201d6e <kfree+0xdc>
ffffffffc0201ce0:	000c5697          	auipc	a3,0xc5
ffffffffc0201ce4:	f006b683          	ld	a3,-256(a3) # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0201ce8:	8c15                	sub	s0,s0,a3
    if (PPN(pa) >= npage)
ffffffffc0201cea:	8031                	srli	s0,s0,0xc
ffffffffc0201cec:	000c5797          	auipc	a5,0xc5
ffffffffc0201cf0:	edc7b783          	ld	a5,-292(a5) # ffffffffc02c6bc8 <npage>
ffffffffc0201cf4:	06f47163          	bgeu	s0,a5,ffffffffc0201d56 <kfree+0xc4>
    return &pages[PPN(pa) - nbase];
ffffffffc0201cf8:	00006517          	auipc	a0,0x6
ffffffffc0201cfc:	54053503          	ld	a0,1344(a0) # ffffffffc0208238 <nbase>
ffffffffc0201d00:	8c09                	sub	s0,s0,a0
ffffffffc0201d02:	041a                	slli	s0,s0,0x6
	free_pages(kva2page(kva), 1 << order);
ffffffffc0201d04:	000c5517          	auipc	a0,0xc5
ffffffffc0201d08:	ecc53503          	ld	a0,-308(a0) # ffffffffc02c6bd0 <pages>
ffffffffc0201d0c:	4585                	li	a1,1
ffffffffc0201d0e:	9522                	add	a0,a0,s0
ffffffffc0201d10:	00e595bb          	sllw	a1,a1,a4
ffffffffc0201d14:	0ea000ef          	jal	ra,ffffffffc0201dfe <free_pages>
		spin_unlock_irqrestore(&block_lock, flags);
	}

	slob_free((slob_t *)block - 1, 0);
	return;
}
ffffffffc0201d18:	6442                	ld	s0,16(sp)
ffffffffc0201d1a:	60e2                	ld	ra,24(sp)
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0201d1c:	8526                	mv	a0,s1
}
ffffffffc0201d1e:	64a2                	ld	s1,8(sp)
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0201d20:	45e1                	li	a1,24
}
ffffffffc0201d22:	6105                	addi	sp,sp,32
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201d24:	b941                	j	ffffffffc02019b4 <slob_free>
ffffffffc0201d26:	e20d                	bnez	a2,ffffffffc0201d48 <kfree+0xb6>
ffffffffc0201d28:	ff040513          	addi	a0,s0,-16
}
ffffffffc0201d2c:	6442                	ld	s0,16(sp)
ffffffffc0201d2e:	60e2                	ld	ra,24(sp)
ffffffffc0201d30:	64a2                	ld	s1,8(sp)
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201d32:	4581                	li	a1,0
}
ffffffffc0201d34:	6105                	addi	sp,sp,32
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201d36:	b9bd                	j	ffffffffc02019b4 <slob_free>
        intr_disable();
ffffffffc0201d38:	c37fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201d3c:	000c5797          	auipc	a5,0xc5
ffffffffc0201d40:	e747b783          	ld	a5,-396(a5) # ffffffffc02c6bb0 <bigblocks>
        return 1;
ffffffffc0201d44:	4605                	li	a2,1
ffffffffc0201d46:	fbad                	bnez	a5,ffffffffc0201cb8 <kfree+0x26>
        intr_enable();
ffffffffc0201d48:	c21fe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0201d4c:	bff1                	j	ffffffffc0201d28 <kfree+0x96>
ffffffffc0201d4e:	c1bfe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0201d52:	b751                	j	ffffffffc0201cd6 <kfree+0x44>
ffffffffc0201d54:	8082                	ret
        panic("pa2page called with invalid pa");
ffffffffc0201d56:	00005617          	auipc	a2,0x5
ffffffffc0201d5a:	db260613          	addi	a2,a2,-590 # ffffffffc0206b08 <default_pmm_manager+0x108>
ffffffffc0201d5e:	06900593          	li	a1,105
ffffffffc0201d62:	00005517          	auipc	a0,0x5
ffffffffc0201d66:	cfe50513          	addi	a0,a0,-770 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0201d6a:	ee8fe0ef          	jal	ra,ffffffffc0200452 <__panic>
    return pa2page(PADDR(kva));
ffffffffc0201d6e:	86a2                	mv	a3,s0
ffffffffc0201d70:	00005617          	auipc	a2,0x5
ffffffffc0201d74:	d7060613          	addi	a2,a2,-656 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc0201d78:	07700593          	li	a1,119
ffffffffc0201d7c:	00005517          	auipc	a0,0x5
ffffffffc0201d80:	ce450513          	addi	a0,a0,-796 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0201d84:	ecefe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0201d88 <pa2page.part.0>:
pa2page(uintptr_t pa)
ffffffffc0201d88:	1141                	addi	sp,sp,-16
        panic("pa2page called with invalid pa");
ffffffffc0201d8a:	00005617          	auipc	a2,0x5
ffffffffc0201d8e:	d7e60613          	addi	a2,a2,-642 # ffffffffc0206b08 <default_pmm_manager+0x108>
ffffffffc0201d92:	06900593          	li	a1,105
ffffffffc0201d96:	00005517          	auipc	a0,0x5
ffffffffc0201d9a:	cca50513          	addi	a0,a0,-822 # ffffffffc0206a60 <default_pmm_manager+0x60>
pa2page(uintptr_t pa)
ffffffffc0201d9e:	e406                	sd	ra,8(sp)
        panic("pa2page called with invalid pa");
ffffffffc0201da0:	eb2fe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0201da4 <pte2page.part.0>:
pte2page(pte_t pte)
ffffffffc0201da4:	1141                	addi	sp,sp,-16
        panic("pte2page called with invalid pte");
ffffffffc0201da6:	00005617          	auipc	a2,0x5
ffffffffc0201daa:	d8260613          	addi	a2,a2,-638 # ffffffffc0206b28 <default_pmm_manager+0x128>
ffffffffc0201dae:	07f00593          	li	a1,127
ffffffffc0201db2:	00005517          	auipc	a0,0x5
ffffffffc0201db6:	cae50513          	addi	a0,a0,-850 # ffffffffc0206a60 <default_pmm_manager+0x60>
pte2page(pte_t pte)
ffffffffc0201dba:	e406                	sd	ra,8(sp)
        panic("pte2page called with invalid pte");
ffffffffc0201dbc:	e96fe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0201dc0 <alloc_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201dc0:	100027f3          	csrr	a5,sstatus
ffffffffc0201dc4:	8b89                	andi	a5,a5,2
ffffffffc0201dc6:	e799                	bnez	a5,ffffffffc0201dd4 <alloc_pages+0x14>
{
    struct Page *page = NULL;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        page = pmm_manager->alloc_pages(n);
ffffffffc0201dc8:	000c5797          	auipc	a5,0xc5
ffffffffc0201dcc:	e107b783          	ld	a5,-496(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0201dd0:	6f9c                	ld	a5,24(a5)
ffffffffc0201dd2:	8782                	jr	a5
{
ffffffffc0201dd4:	1141                	addi	sp,sp,-16
ffffffffc0201dd6:	e406                	sd	ra,8(sp)
ffffffffc0201dd8:	e022                	sd	s0,0(sp)
ffffffffc0201dda:	842a                	mv	s0,a0
        intr_disable();
ffffffffc0201ddc:	b93fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201de0:	000c5797          	auipc	a5,0xc5
ffffffffc0201de4:	df87b783          	ld	a5,-520(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0201de8:	6f9c                	ld	a5,24(a5)
ffffffffc0201dea:	8522                	mv	a0,s0
ffffffffc0201dec:	9782                	jalr	a5
ffffffffc0201dee:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201df0:	b79fe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
    }
    local_intr_restore(intr_flag);
    return page;
}
ffffffffc0201df4:	60a2                	ld	ra,8(sp)
ffffffffc0201df6:	8522                	mv	a0,s0
ffffffffc0201df8:	6402                	ld	s0,0(sp)
ffffffffc0201dfa:	0141                	addi	sp,sp,16
ffffffffc0201dfc:	8082                	ret

ffffffffc0201dfe <free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201dfe:	100027f3          	csrr	a5,sstatus
ffffffffc0201e02:	8b89                	andi	a5,a5,2
ffffffffc0201e04:	e799                	bnez	a5,ffffffffc0201e12 <free_pages+0x14>
void free_pages(struct Page *base, size_t n)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        pmm_manager->free_pages(base, n);
ffffffffc0201e06:	000c5797          	auipc	a5,0xc5
ffffffffc0201e0a:	dd27b783          	ld	a5,-558(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0201e0e:	739c                	ld	a5,32(a5)
ffffffffc0201e10:	8782                	jr	a5
{
ffffffffc0201e12:	1101                	addi	sp,sp,-32
ffffffffc0201e14:	ec06                	sd	ra,24(sp)
ffffffffc0201e16:	e822                	sd	s0,16(sp)
ffffffffc0201e18:	e426                	sd	s1,8(sp)
ffffffffc0201e1a:	842a                	mv	s0,a0
ffffffffc0201e1c:	84ae                	mv	s1,a1
        intr_disable();
ffffffffc0201e1e:	b51fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0201e22:	000c5797          	auipc	a5,0xc5
ffffffffc0201e26:	db67b783          	ld	a5,-586(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0201e2a:	739c                	ld	a5,32(a5)
ffffffffc0201e2c:	85a6                	mv	a1,s1
ffffffffc0201e2e:	8522                	mv	a0,s0
ffffffffc0201e30:	9782                	jalr	a5
    }
    local_intr_restore(intr_flag);
}
ffffffffc0201e32:	6442                	ld	s0,16(sp)
ffffffffc0201e34:	60e2                	ld	ra,24(sp)
ffffffffc0201e36:	64a2                	ld	s1,8(sp)
ffffffffc0201e38:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc0201e3a:	b2ffe06f          	j	ffffffffc0200968 <intr_enable>

ffffffffc0201e3e <nr_free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201e3e:	100027f3          	csrr	a5,sstatus
ffffffffc0201e42:	8b89                	andi	a5,a5,2
ffffffffc0201e44:	e799                	bnez	a5,ffffffffc0201e52 <nr_free_pages+0x14>
{
    size_t ret;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        ret = pmm_manager->nr_free_pages();
ffffffffc0201e46:	000c5797          	auipc	a5,0xc5
ffffffffc0201e4a:	d927b783          	ld	a5,-622(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0201e4e:	779c                	ld	a5,40(a5)
ffffffffc0201e50:	8782                	jr	a5
{
ffffffffc0201e52:	1141                	addi	sp,sp,-16
ffffffffc0201e54:	e406                	sd	ra,8(sp)
ffffffffc0201e56:	e022                	sd	s0,0(sp)
        intr_disable();
ffffffffc0201e58:	b17fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0201e5c:	000c5797          	auipc	a5,0xc5
ffffffffc0201e60:	d7c7b783          	ld	a5,-644(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0201e64:	779c                	ld	a5,40(a5)
ffffffffc0201e66:	9782                	jalr	a5
ffffffffc0201e68:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201e6a:	afffe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
    }
    local_intr_restore(intr_flag);
    return ret;
}
ffffffffc0201e6e:	60a2                	ld	ra,8(sp)
ffffffffc0201e70:	8522                	mv	a0,s0
ffffffffc0201e72:	6402                	ld	s0,0(sp)
ffffffffc0201e74:	0141                	addi	sp,sp,16
ffffffffc0201e76:	8082                	ret

ffffffffc0201e78 <get_pte>:
//  la:     the linear address need to map
//  create: a logical value to decide if alloc a page for PT
// return vaule: the kernel virtual address of this pte
pte_t *get_pte(pde_t *pgdir, uintptr_t la, bool create)
{
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201e78:	01e5d793          	srli	a5,a1,0x1e
ffffffffc0201e7c:	1ff7f793          	andi	a5,a5,511
{
ffffffffc0201e80:	7139                	addi	sp,sp,-64
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201e82:	078e                	slli	a5,a5,0x3
{
ffffffffc0201e84:	f426                	sd	s1,40(sp)
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201e86:	00f504b3          	add	s1,a0,a5
    if (!(*pdep1 & PTE_V))
ffffffffc0201e8a:	6094                	ld	a3,0(s1)
{
ffffffffc0201e8c:	f04a                	sd	s2,32(sp)
ffffffffc0201e8e:	ec4e                	sd	s3,24(sp)
ffffffffc0201e90:	e852                	sd	s4,16(sp)
ffffffffc0201e92:	fc06                	sd	ra,56(sp)
ffffffffc0201e94:	f822                	sd	s0,48(sp)
ffffffffc0201e96:	e456                	sd	s5,8(sp)
ffffffffc0201e98:	e05a                	sd	s6,0(sp)
    if (!(*pdep1 & PTE_V))
ffffffffc0201e9a:	0016f793          	andi	a5,a3,1
{
ffffffffc0201e9e:	892e                	mv	s2,a1
ffffffffc0201ea0:	8a32                	mv	s4,a2
ffffffffc0201ea2:	000c5997          	auipc	s3,0xc5
ffffffffc0201ea6:	d2698993          	addi	s3,s3,-730 # ffffffffc02c6bc8 <npage>
    if (!(*pdep1 & PTE_V))
ffffffffc0201eaa:	efbd                	bnez	a5,ffffffffc0201f28 <get_pte+0xb0>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201eac:	14060c63          	beqz	a2,ffffffffc0202004 <get_pte+0x18c>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201eb0:	100027f3          	csrr	a5,sstatus
ffffffffc0201eb4:	8b89                	andi	a5,a5,2
ffffffffc0201eb6:	14079963          	bnez	a5,ffffffffc0202008 <get_pte+0x190>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201eba:	000c5797          	auipc	a5,0xc5
ffffffffc0201ebe:	d1e7b783          	ld	a5,-738(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0201ec2:	6f9c                	ld	a5,24(a5)
ffffffffc0201ec4:	4505                	li	a0,1
ffffffffc0201ec6:	9782                	jalr	a5
ffffffffc0201ec8:	842a                	mv	s0,a0
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201eca:	12040d63          	beqz	s0,ffffffffc0202004 <get_pte+0x18c>
    return page - pages + nbase;
ffffffffc0201ece:	000c5b17          	auipc	s6,0xc5
ffffffffc0201ed2:	d02b0b13          	addi	s6,s6,-766 # ffffffffc02c6bd0 <pages>
ffffffffc0201ed6:	000b3503          	ld	a0,0(s6)
ffffffffc0201eda:	00080ab7          	lui	s5,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201ede:	000c5997          	auipc	s3,0xc5
ffffffffc0201ee2:	cea98993          	addi	s3,s3,-790 # ffffffffc02c6bc8 <npage>
ffffffffc0201ee6:	40a40533          	sub	a0,s0,a0
ffffffffc0201eea:	8519                	srai	a0,a0,0x6
ffffffffc0201eec:	9556                	add	a0,a0,s5
ffffffffc0201eee:	0009b703          	ld	a4,0(s3)
ffffffffc0201ef2:	00c51793          	slli	a5,a0,0xc
    page->ref = val;
ffffffffc0201ef6:	4685                	li	a3,1
ffffffffc0201ef8:	c014                	sw	a3,0(s0)
ffffffffc0201efa:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0201efc:	0532                	slli	a0,a0,0xc
ffffffffc0201efe:	16e7f763          	bgeu	a5,a4,ffffffffc020206c <get_pte+0x1f4>
ffffffffc0201f02:	000c5797          	auipc	a5,0xc5
ffffffffc0201f06:	cde7b783          	ld	a5,-802(a5) # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0201f0a:	6605                	lui	a2,0x1
ffffffffc0201f0c:	4581                	li	a1,0
ffffffffc0201f0e:	953e                	add	a0,a0,a5
ffffffffc0201f10:	5e3030ef          	jal	ra,ffffffffc0205cf2 <memset>
    return page - pages + nbase;
ffffffffc0201f14:	000b3683          	ld	a3,0(s6)
ffffffffc0201f18:	40d406b3          	sub	a3,s0,a3
ffffffffc0201f1c:	8699                	srai	a3,a3,0x6
ffffffffc0201f1e:	96d6                	add	a3,a3,s5
}

// construct PTE from a page and permission bits
static inline pte_t pte_create(uintptr_t ppn, int type)
{
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0201f20:	06aa                	slli	a3,a3,0xa
ffffffffc0201f22:	0116e693          	ori	a3,a3,17
        *pdep1 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc0201f26:	e094                	sd	a3,0(s1)
    }

    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0201f28:	77fd                	lui	a5,0xfffff
ffffffffc0201f2a:	068a                	slli	a3,a3,0x2
ffffffffc0201f2c:	0009b703          	ld	a4,0(s3)
ffffffffc0201f30:	8efd                	and	a3,a3,a5
ffffffffc0201f32:	00c6d793          	srli	a5,a3,0xc
ffffffffc0201f36:	10e7ff63          	bgeu	a5,a4,ffffffffc0202054 <get_pte+0x1dc>
ffffffffc0201f3a:	000c5a97          	auipc	s5,0xc5
ffffffffc0201f3e:	ca6a8a93          	addi	s5,s5,-858 # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0201f42:	000ab403          	ld	s0,0(s5)
ffffffffc0201f46:	01595793          	srli	a5,s2,0x15
ffffffffc0201f4a:	1ff7f793          	andi	a5,a5,511
ffffffffc0201f4e:	96a2                	add	a3,a3,s0
ffffffffc0201f50:	00379413          	slli	s0,a5,0x3
ffffffffc0201f54:	9436                	add	s0,s0,a3
    if (!(*pdep0 & PTE_V))
ffffffffc0201f56:	6014                	ld	a3,0(s0)
ffffffffc0201f58:	0016f793          	andi	a5,a3,1
ffffffffc0201f5c:	ebad                	bnez	a5,ffffffffc0201fce <get_pte+0x156>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201f5e:	0a0a0363          	beqz	s4,ffffffffc0202004 <get_pte+0x18c>
ffffffffc0201f62:	100027f3          	csrr	a5,sstatus
ffffffffc0201f66:	8b89                	andi	a5,a5,2
ffffffffc0201f68:	efcd                	bnez	a5,ffffffffc0202022 <get_pte+0x1aa>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201f6a:	000c5797          	auipc	a5,0xc5
ffffffffc0201f6e:	c6e7b783          	ld	a5,-914(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0201f72:	6f9c                	ld	a5,24(a5)
ffffffffc0201f74:	4505                	li	a0,1
ffffffffc0201f76:	9782                	jalr	a5
ffffffffc0201f78:	84aa                	mv	s1,a0
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201f7a:	c4c9                	beqz	s1,ffffffffc0202004 <get_pte+0x18c>
    return page - pages + nbase;
ffffffffc0201f7c:	000c5b17          	auipc	s6,0xc5
ffffffffc0201f80:	c54b0b13          	addi	s6,s6,-940 # ffffffffc02c6bd0 <pages>
ffffffffc0201f84:	000b3503          	ld	a0,0(s6)
ffffffffc0201f88:	00080a37          	lui	s4,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201f8c:	0009b703          	ld	a4,0(s3)
ffffffffc0201f90:	40a48533          	sub	a0,s1,a0
ffffffffc0201f94:	8519                	srai	a0,a0,0x6
ffffffffc0201f96:	9552                	add	a0,a0,s4
ffffffffc0201f98:	00c51793          	slli	a5,a0,0xc
    page->ref = val;
ffffffffc0201f9c:	4685                	li	a3,1
ffffffffc0201f9e:	c094                	sw	a3,0(s1)
ffffffffc0201fa0:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0201fa2:	0532                	slli	a0,a0,0xc
ffffffffc0201fa4:	0ee7f163          	bgeu	a5,a4,ffffffffc0202086 <get_pte+0x20e>
ffffffffc0201fa8:	000ab783          	ld	a5,0(s5)
ffffffffc0201fac:	6605                	lui	a2,0x1
ffffffffc0201fae:	4581                	li	a1,0
ffffffffc0201fb0:	953e                	add	a0,a0,a5
ffffffffc0201fb2:	541030ef          	jal	ra,ffffffffc0205cf2 <memset>
    return page - pages + nbase;
ffffffffc0201fb6:	000b3683          	ld	a3,0(s6)
ffffffffc0201fba:	40d486b3          	sub	a3,s1,a3
ffffffffc0201fbe:	8699                	srai	a3,a3,0x6
ffffffffc0201fc0:	96d2                	add	a3,a3,s4
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0201fc2:	06aa                	slli	a3,a3,0xa
ffffffffc0201fc4:	0116e693          	ori	a3,a3,17
        *pdep0 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc0201fc8:	e014                	sd	a3,0(s0)
    }
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc0201fca:	0009b703          	ld	a4,0(s3)
ffffffffc0201fce:	068a                	slli	a3,a3,0x2
ffffffffc0201fd0:	757d                	lui	a0,0xfffff
ffffffffc0201fd2:	8ee9                	and	a3,a3,a0
ffffffffc0201fd4:	00c6d793          	srli	a5,a3,0xc
ffffffffc0201fd8:	06e7f263          	bgeu	a5,a4,ffffffffc020203c <get_pte+0x1c4>
ffffffffc0201fdc:	000ab503          	ld	a0,0(s5)
ffffffffc0201fe0:	00c95913          	srli	s2,s2,0xc
ffffffffc0201fe4:	1ff97913          	andi	s2,s2,511
ffffffffc0201fe8:	96aa                	add	a3,a3,a0
ffffffffc0201fea:	00391513          	slli	a0,s2,0x3
ffffffffc0201fee:	9536                	add	a0,a0,a3
}
ffffffffc0201ff0:	70e2                	ld	ra,56(sp)
ffffffffc0201ff2:	7442                	ld	s0,48(sp)
ffffffffc0201ff4:	74a2                	ld	s1,40(sp)
ffffffffc0201ff6:	7902                	ld	s2,32(sp)
ffffffffc0201ff8:	69e2                	ld	s3,24(sp)
ffffffffc0201ffa:	6a42                	ld	s4,16(sp)
ffffffffc0201ffc:	6aa2                	ld	s5,8(sp)
ffffffffc0201ffe:	6b02                	ld	s6,0(sp)
ffffffffc0202000:	6121                	addi	sp,sp,64
ffffffffc0202002:	8082                	ret
            return NULL;
ffffffffc0202004:	4501                	li	a0,0
ffffffffc0202006:	b7ed                	j	ffffffffc0201ff0 <get_pte+0x178>
        intr_disable();
ffffffffc0202008:	967fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc020200c:	000c5797          	auipc	a5,0xc5
ffffffffc0202010:	bcc7b783          	ld	a5,-1076(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0202014:	6f9c                	ld	a5,24(a5)
ffffffffc0202016:	4505                	li	a0,1
ffffffffc0202018:	9782                	jalr	a5
ffffffffc020201a:	842a                	mv	s0,a0
        intr_enable();
ffffffffc020201c:	94dfe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202020:	b56d                	j	ffffffffc0201eca <get_pte+0x52>
        intr_disable();
ffffffffc0202022:	94dfe0ef          	jal	ra,ffffffffc020096e <intr_disable>
ffffffffc0202026:	000c5797          	auipc	a5,0xc5
ffffffffc020202a:	bb27b783          	ld	a5,-1102(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc020202e:	6f9c                	ld	a5,24(a5)
ffffffffc0202030:	4505                	li	a0,1
ffffffffc0202032:	9782                	jalr	a5
ffffffffc0202034:	84aa                	mv	s1,a0
        intr_enable();
ffffffffc0202036:	933fe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc020203a:	b781                	j	ffffffffc0201f7a <get_pte+0x102>
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc020203c:	00005617          	auipc	a2,0x5
ffffffffc0202040:	9fc60613          	addi	a2,a2,-1540 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0202044:	10700593          	li	a1,263
ffffffffc0202048:	00005517          	auipc	a0,0x5
ffffffffc020204c:	b0850513          	addi	a0,a0,-1272 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0202050:	c02fe0ef          	jal	ra,ffffffffc0200452 <__panic>
    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0202054:	00005617          	auipc	a2,0x5
ffffffffc0202058:	9e460613          	addi	a2,a2,-1564 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc020205c:	0fa00593          	li	a1,250
ffffffffc0202060:	00005517          	auipc	a0,0x5
ffffffffc0202064:	af050513          	addi	a0,a0,-1296 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0202068:	beafe0ef          	jal	ra,ffffffffc0200452 <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc020206c:	86aa                	mv	a3,a0
ffffffffc020206e:	00005617          	auipc	a2,0x5
ffffffffc0202072:	9ca60613          	addi	a2,a2,-1590 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0202076:	0f600593          	li	a1,246
ffffffffc020207a:	00005517          	auipc	a0,0x5
ffffffffc020207e:	ad650513          	addi	a0,a0,-1322 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0202082:	bd0fe0ef          	jal	ra,ffffffffc0200452 <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0202086:	86aa                	mv	a3,a0
ffffffffc0202088:	00005617          	auipc	a2,0x5
ffffffffc020208c:	9b060613          	addi	a2,a2,-1616 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0202090:	10400593          	li	a1,260
ffffffffc0202094:	00005517          	auipc	a0,0x5
ffffffffc0202098:	abc50513          	addi	a0,a0,-1348 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020209c:	bb6fe0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc02020a0 <get_page>:

// get_page - get related Page struct for linear address la using PDT pgdir
struct Page *get_page(pde_t *pgdir, uintptr_t la, pte_t **ptep_store)
{
ffffffffc02020a0:	1141                	addi	sp,sp,-16
ffffffffc02020a2:	e022                	sd	s0,0(sp)
ffffffffc02020a4:	8432                	mv	s0,a2
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc02020a6:	4601                	li	a2,0
{
ffffffffc02020a8:	e406                	sd	ra,8(sp)
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc02020aa:	dcfff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
    if (ptep_store != NULL)
ffffffffc02020ae:	c011                	beqz	s0,ffffffffc02020b2 <get_page+0x12>
    {
        *ptep_store = ptep;
ffffffffc02020b0:	e008                	sd	a0,0(s0)
    }
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc02020b2:	c511                	beqz	a0,ffffffffc02020be <get_page+0x1e>
ffffffffc02020b4:	611c                	ld	a5,0(a0)
    {
        return pte2page(*ptep);
    }
    return NULL;
ffffffffc02020b6:	4501                	li	a0,0
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc02020b8:	0017f713          	andi	a4,a5,1
ffffffffc02020bc:	e709                	bnez	a4,ffffffffc02020c6 <get_page+0x26>
}
ffffffffc02020be:	60a2                	ld	ra,8(sp)
ffffffffc02020c0:	6402                	ld	s0,0(sp)
ffffffffc02020c2:	0141                	addi	sp,sp,16
ffffffffc02020c4:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc02020c6:	078a                	slli	a5,a5,0x2
ffffffffc02020c8:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02020ca:	000c5717          	auipc	a4,0xc5
ffffffffc02020ce:	afe73703          	ld	a4,-1282(a4) # ffffffffc02c6bc8 <npage>
ffffffffc02020d2:	00e7ff63          	bgeu	a5,a4,ffffffffc02020f0 <get_page+0x50>
ffffffffc02020d6:	60a2                	ld	ra,8(sp)
ffffffffc02020d8:	6402                	ld	s0,0(sp)
    return &pages[PPN(pa) - nbase];
ffffffffc02020da:	fff80537          	lui	a0,0xfff80
ffffffffc02020de:	97aa                	add	a5,a5,a0
ffffffffc02020e0:	079a                	slli	a5,a5,0x6
ffffffffc02020e2:	000c5517          	auipc	a0,0xc5
ffffffffc02020e6:	aee53503          	ld	a0,-1298(a0) # ffffffffc02c6bd0 <pages>
ffffffffc02020ea:	953e                	add	a0,a0,a5
ffffffffc02020ec:	0141                	addi	sp,sp,16
ffffffffc02020ee:	8082                	ret
ffffffffc02020f0:	c99ff0ef          	jal	ra,ffffffffc0201d88 <pa2page.part.0>

ffffffffc02020f4 <unmap_range>:
        tlb_invalidate(pgdir, la);
    }
}

void unmap_range(pde_t *pgdir, uintptr_t start, uintptr_t end)
{
ffffffffc02020f4:	7159                	addi	sp,sp,-112
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02020f6:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc02020fa:	f486                	sd	ra,104(sp)
ffffffffc02020fc:	f0a2                	sd	s0,96(sp)
ffffffffc02020fe:	eca6                	sd	s1,88(sp)
ffffffffc0202100:	e8ca                	sd	s2,80(sp)
ffffffffc0202102:	e4ce                	sd	s3,72(sp)
ffffffffc0202104:	e0d2                	sd	s4,64(sp)
ffffffffc0202106:	fc56                	sd	s5,56(sp)
ffffffffc0202108:	f85a                	sd	s6,48(sp)
ffffffffc020210a:	f45e                	sd	s7,40(sp)
ffffffffc020210c:	f062                	sd	s8,32(sp)
ffffffffc020210e:	ec66                	sd	s9,24(sp)
ffffffffc0202110:	e86a                	sd	s10,16(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202112:	17d2                	slli	a5,a5,0x34
ffffffffc0202114:	e3ed                	bnez	a5,ffffffffc02021f6 <unmap_range+0x102>
    assert(USER_ACCESS(start, end));
ffffffffc0202116:	002007b7          	lui	a5,0x200
ffffffffc020211a:	842e                	mv	s0,a1
ffffffffc020211c:	0ef5ed63          	bltu	a1,a5,ffffffffc0202216 <unmap_range+0x122>
ffffffffc0202120:	8932                	mv	s2,a2
ffffffffc0202122:	0ec5fa63          	bgeu	a1,a2,ffffffffc0202216 <unmap_range+0x122>
ffffffffc0202126:	4785                	li	a5,1
ffffffffc0202128:	07fe                	slli	a5,a5,0x1f
ffffffffc020212a:	0ec7e663          	bltu	a5,a2,ffffffffc0202216 <unmap_range+0x122>
ffffffffc020212e:	89aa                	mv	s3,a0
        }
        if (*ptep != 0)
        {
            page_remove_pte(pgdir, start, ptep);
        }
        start += PGSIZE;
ffffffffc0202130:	6a05                	lui	s4,0x1
    if (PPN(pa) >= npage)
ffffffffc0202132:	000c5c97          	auipc	s9,0xc5
ffffffffc0202136:	a96c8c93          	addi	s9,s9,-1386 # ffffffffc02c6bc8 <npage>
    return &pages[PPN(pa) - nbase];
ffffffffc020213a:	000c5c17          	auipc	s8,0xc5
ffffffffc020213e:	a96c0c13          	addi	s8,s8,-1386 # ffffffffc02c6bd0 <pages>
ffffffffc0202142:	fff80bb7          	lui	s7,0xfff80
        pmm_manager->free_pages(base, n);
ffffffffc0202146:	000c5d17          	auipc	s10,0xc5
ffffffffc020214a:	a92d0d13          	addi	s10,s10,-1390 # ffffffffc02c6bd8 <pmm_manager>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc020214e:	00200b37          	lui	s6,0x200
ffffffffc0202152:	ffe00ab7          	lui	s5,0xffe00
        pte_t *ptep = get_pte(pgdir, start, 0);
ffffffffc0202156:	4601                	li	a2,0
ffffffffc0202158:	85a2                	mv	a1,s0
ffffffffc020215a:	854e                	mv	a0,s3
ffffffffc020215c:	d1dff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
ffffffffc0202160:	84aa                	mv	s1,a0
        if (ptep == NULL)
ffffffffc0202162:	cd29                	beqz	a0,ffffffffc02021bc <unmap_range+0xc8>
        if (*ptep != 0)
ffffffffc0202164:	611c                	ld	a5,0(a0)
ffffffffc0202166:	e395                	bnez	a5,ffffffffc020218a <unmap_range+0x96>
        start += PGSIZE;
ffffffffc0202168:	9452                	add	s0,s0,s4
    } while (start != 0 && start < end);
ffffffffc020216a:	ff2466e3          	bltu	s0,s2,ffffffffc0202156 <unmap_range+0x62>
}
ffffffffc020216e:	70a6                	ld	ra,104(sp)
ffffffffc0202170:	7406                	ld	s0,96(sp)
ffffffffc0202172:	64e6                	ld	s1,88(sp)
ffffffffc0202174:	6946                	ld	s2,80(sp)
ffffffffc0202176:	69a6                	ld	s3,72(sp)
ffffffffc0202178:	6a06                	ld	s4,64(sp)
ffffffffc020217a:	7ae2                	ld	s5,56(sp)
ffffffffc020217c:	7b42                	ld	s6,48(sp)
ffffffffc020217e:	7ba2                	ld	s7,40(sp)
ffffffffc0202180:	7c02                	ld	s8,32(sp)
ffffffffc0202182:	6ce2                	ld	s9,24(sp)
ffffffffc0202184:	6d42                	ld	s10,16(sp)
ffffffffc0202186:	6165                	addi	sp,sp,112
ffffffffc0202188:	8082                	ret
    if (*ptep & PTE_V)
ffffffffc020218a:	0017f713          	andi	a4,a5,1
ffffffffc020218e:	df69                	beqz	a4,ffffffffc0202168 <unmap_range+0x74>
    if (PPN(pa) >= npage)
ffffffffc0202190:	000cb703          	ld	a4,0(s9)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202194:	078a                	slli	a5,a5,0x2
ffffffffc0202196:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202198:	08e7ff63          	bgeu	a5,a4,ffffffffc0202236 <unmap_range+0x142>
    return &pages[PPN(pa) - nbase];
ffffffffc020219c:	000c3503          	ld	a0,0(s8)
ffffffffc02021a0:	97de                	add	a5,a5,s7
ffffffffc02021a2:	079a                	slli	a5,a5,0x6
ffffffffc02021a4:	953e                	add	a0,a0,a5
    page->ref -= 1;
ffffffffc02021a6:	411c                	lw	a5,0(a0)
ffffffffc02021a8:	fff7871b          	addiw	a4,a5,-1
ffffffffc02021ac:	c118                	sw	a4,0(a0)
        if (page_ref(page) == 0)
ffffffffc02021ae:	cf11                	beqz	a4,ffffffffc02021ca <unmap_range+0xd6>
        *ptep = 0;
ffffffffc02021b0:	0004b023          	sd	zero,0(s1)

// invalidate a TLB entry, but only if the page tables being
// edited are the ones currently in use by the processor.
void tlb_invalidate(pde_t *pgdir, uintptr_t la)
{
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02021b4:	12040073          	sfence.vma	s0
        start += PGSIZE;
ffffffffc02021b8:	9452                	add	s0,s0,s4
    } while (start != 0 && start < end);
ffffffffc02021ba:	bf45                	j	ffffffffc020216a <unmap_range+0x76>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc02021bc:	945a                	add	s0,s0,s6
ffffffffc02021be:	01547433          	and	s0,s0,s5
    } while (start != 0 && start < end);
ffffffffc02021c2:	d455                	beqz	s0,ffffffffc020216e <unmap_range+0x7a>
ffffffffc02021c4:	f92469e3          	bltu	s0,s2,ffffffffc0202156 <unmap_range+0x62>
ffffffffc02021c8:	b75d                	j	ffffffffc020216e <unmap_range+0x7a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02021ca:	100027f3          	csrr	a5,sstatus
ffffffffc02021ce:	8b89                	andi	a5,a5,2
ffffffffc02021d0:	e799                	bnez	a5,ffffffffc02021de <unmap_range+0xea>
        pmm_manager->free_pages(base, n);
ffffffffc02021d2:	000d3783          	ld	a5,0(s10)
ffffffffc02021d6:	4585                	li	a1,1
ffffffffc02021d8:	739c                	ld	a5,32(a5)
ffffffffc02021da:	9782                	jalr	a5
    if (flag)
ffffffffc02021dc:	bfd1                	j	ffffffffc02021b0 <unmap_range+0xbc>
ffffffffc02021de:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc02021e0:	f8efe0ef          	jal	ra,ffffffffc020096e <intr_disable>
ffffffffc02021e4:	000d3783          	ld	a5,0(s10)
ffffffffc02021e8:	6522                	ld	a0,8(sp)
ffffffffc02021ea:	4585                	li	a1,1
ffffffffc02021ec:	739c                	ld	a5,32(a5)
ffffffffc02021ee:	9782                	jalr	a5
        intr_enable();
ffffffffc02021f0:	f78fe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc02021f4:	bf75                	j	ffffffffc02021b0 <unmap_range+0xbc>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02021f6:	00005697          	auipc	a3,0x5
ffffffffc02021fa:	96a68693          	addi	a3,a3,-1686 # ffffffffc0206b60 <default_pmm_manager+0x160>
ffffffffc02021fe:	00004617          	auipc	a2,0x4
ffffffffc0202202:	45260613          	addi	a2,a2,1106 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0202206:	12d00593          	li	a1,301
ffffffffc020220a:	00005517          	auipc	a0,0x5
ffffffffc020220e:	94650513          	addi	a0,a0,-1722 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0202212:	a40fe0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(USER_ACCESS(start, end));
ffffffffc0202216:	00005697          	auipc	a3,0x5
ffffffffc020221a:	97a68693          	addi	a3,a3,-1670 # ffffffffc0206b90 <default_pmm_manager+0x190>
ffffffffc020221e:	00004617          	auipc	a2,0x4
ffffffffc0202222:	43260613          	addi	a2,a2,1074 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0202226:	12e00593          	li	a1,302
ffffffffc020222a:	00005517          	auipc	a0,0x5
ffffffffc020222e:	92650513          	addi	a0,a0,-1754 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0202232:	a20fe0ef          	jal	ra,ffffffffc0200452 <__panic>
ffffffffc0202236:	b53ff0ef          	jal	ra,ffffffffc0201d88 <pa2page.part.0>

ffffffffc020223a <exit_range>:
{
ffffffffc020223a:	7119                	addi	sp,sp,-128
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc020223c:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc0202240:	fc86                	sd	ra,120(sp)
ffffffffc0202242:	f8a2                	sd	s0,112(sp)
ffffffffc0202244:	f4a6                	sd	s1,104(sp)
ffffffffc0202246:	f0ca                	sd	s2,96(sp)
ffffffffc0202248:	ecce                	sd	s3,88(sp)
ffffffffc020224a:	e8d2                	sd	s4,80(sp)
ffffffffc020224c:	e4d6                	sd	s5,72(sp)
ffffffffc020224e:	e0da                	sd	s6,64(sp)
ffffffffc0202250:	fc5e                	sd	s7,56(sp)
ffffffffc0202252:	f862                	sd	s8,48(sp)
ffffffffc0202254:	f466                	sd	s9,40(sp)
ffffffffc0202256:	f06a                	sd	s10,32(sp)
ffffffffc0202258:	ec6e                	sd	s11,24(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc020225a:	17d2                	slli	a5,a5,0x34
ffffffffc020225c:	20079a63          	bnez	a5,ffffffffc0202470 <exit_range+0x236>
    assert(USER_ACCESS(start, end));
ffffffffc0202260:	002007b7          	lui	a5,0x200
ffffffffc0202264:	24f5e463          	bltu	a1,a5,ffffffffc02024ac <exit_range+0x272>
ffffffffc0202268:	8ab2                	mv	s5,a2
ffffffffc020226a:	24c5f163          	bgeu	a1,a2,ffffffffc02024ac <exit_range+0x272>
ffffffffc020226e:	4785                	li	a5,1
ffffffffc0202270:	07fe                	slli	a5,a5,0x1f
ffffffffc0202272:	22c7ed63          	bltu	a5,a2,ffffffffc02024ac <exit_range+0x272>
    d1start = ROUNDDOWN(start, PDSIZE);
ffffffffc0202276:	c00009b7          	lui	s3,0xc0000
ffffffffc020227a:	0135f9b3          	and	s3,a1,s3
    d0start = ROUNDDOWN(start, PTSIZE);
ffffffffc020227e:	ffe00937          	lui	s2,0xffe00
ffffffffc0202282:	400007b7          	lui	a5,0x40000
    return KADDR(page2pa(page));
ffffffffc0202286:	5cfd                	li	s9,-1
ffffffffc0202288:	8c2a                	mv	s8,a0
ffffffffc020228a:	0125f933          	and	s2,a1,s2
ffffffffc020228e:	99be                	add	s3,s3,a5
    if (PPN(pa) >= npage)
ffffffffc0202290:	000c5d17          	auipc	s10,0xc5
ffffffffc0202294:	938d0d13          	addi	s10,s10,-1736 # ffffffffc02c6bc8 <npage>
    return KADDR(page2pa(page));
ffffffffc0202298:	00ccdc93          	srli	s9,s9,0xc
    return &pages[PPN(pa) - nbase];
ffffffffc020229c:	000c5717          	auipc	a4,0xc5
ffffffffc02022a0:	93470713          	addi	a4,a4,-1740 # ffffffffc02c6bd0 <pages>
        pmm_manager->free_pages(base, n);
ffffffffc02022a4:	000c5d97          	auipc	s11,0xc5
ffffffffc02022a8:	934d8d93          	addi	s11,s11,-1740 # ffffffffc02c6bd8 <pmm_manager>
        pde1 = pgdir[PDX1(d1start)];
ffffffffc02022ac:	c0000437          	lui	s0,0xc0000
ffffffffc02022b0:	944e                	add	s0,s0,s3
ffffffffc02022b2:	8079                	srli	s0,s0,0x1e
ffffffffc02022b4:	1ff47413          	andi	s0,s0,511
ffffffffc02022b8:	040e                	slli	s0,s0,0x3
ffffffffc02022ba:	9462                	add	s0,s0,s8
ffffffffc02022bc:	00043a03          	ld	s4,0(s0) # ffffffffc0000000 <_binary_obj___user_matrix_out_size+0xffffffffbfff38f0>
        if (pde1 & PTE_V)
ffffffffc02022c0:	001a7793          	andi	a5,s4,1
ffffffffc02022c4:	eb99                	bnez	a5,ffffffffc02022da <exit_range+0xa0>
    } while (d1start != 0 && d1start < end);
ffffffffc02022c6:	12098463          	beqz	s3,ffffffffc02023ee <exit_range+0x1b4>
ffffffffc02022ca:	400007b7          	lui	a5,0x40000
ffffffffc02022ce:	97ce                	add	a5,a5,s3
ffffffffc02022d0:	894e                	mv	s2,s3
ffffffffc02022d2:	1159fe63          	bgeu	s3,s5,ffffffffc02023ee <exit_range+0x1b4>
ffffffffc02022d6:	89be                	mv	s3,a5
ffffffffc02022d8:	bfd1                	j	ffffffffc02022ac <exit_range+0x72>
    if (PPN(pa) >= npage)
ffffffffc02022da:	000d3783          	ld	a5,0(s10)
    return pa2page(PDE_ADDR(pde));
ffffffffc02022de:	0a0a                	slli	s4,s4,0x2
ffffffffc02022e0:	00ca5a13          	srli	s4,s4,0xc
    if (PPN(pa) >= npage)
ffffffffc02022e4:	1cfa7263          	bgeu	s4,a5,ffffffffc02024a8 <exit_range+0x26e>
    return &pages[PPN(pa) - nbase];
ffffffffc02022e8:	fff80637          	lui	a2,0xfff80
ffffffffc02022ec:	9652                	add	a2,a2,s4
    return page - pages + nbase;
ffffffffc02022ee:	000806b7          	lui	a3,0x80
ffffffffc02022f2:	96b2                	add	a3,a3,a2
    return KADDR(page2pa(page));
ffffffffc02022f4:	0196f5b3          	and	a1,a3,s9
    return &pages[PPN(pa) - nbase];
ffffffffc02022f8:	061a                	slli	a2,a2,0x6
    return page2ppn(page) << PGSHIFT;
ffffffffc02022fa:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02022fc:	18f5fa63          	bgeu	a1,a5,ffffffffc0202490 <exit_range+0x256>
ffffffffc0202300:	000c5817          	auipc	a6,0xc5
ffffffffc0202304:	8e080813          	addi	a6,a6,-1824 # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0202308:	00083b03          	ld	s6,0(a6)
            free_pd0 = 1;
ffffffffc020230c:	4b85                	li	s7,1
    return &pages[PPN(pa) - nbase];
ffffffffc020230e:	fff80e37          	lui	t3,0xfff80
    return KADDR(page2pa(page));
ffffffffc0202312:	9b36                	add	s6,s6,a3
    return page - pages + nbase;
ffffffffc0202314:	00080337          	lui	t1,0x80
ffffffffc0202318:	6885                	lui	a7,0x1
ffffffffc020231a:	a819                	j	ffffffffc0202330 <exit_range+0xf6>
                    free_pd0 = 0;
ffffffffc020231c:	4b81                	li	s7,0
                d0start += PTSIZE;
ffffffffc020231e:	002007b7          	lui	a5,0x200
ffffffffc0202322:	993e                	add	s2,s2,a5
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc0202324:	08090c63          	beqz	s2,ffffffffc02023bc <exit_range+0x182>
ffffffffc0202328:	09397a63          	bgeu	s2,s3,ffffffffc02023bc <exit_range+0x182>
ffffffffc020232c:	0f597063          	bgeu	s2,s5,ffffffffc020240c <exit_range+0x1d2>
                pde0 = pd0[PDX0(d0start)];
ffffffffc0202330:	01595493          	srli	s1,s2,0x15
ffffffffc0202334:	1ff4f493          	andi	s1,s1,511
ffffffffc0202338:	048e                	slli	s1,s1,0x3
ffffffffc020233a:	94da                	add	s1,s1,s6
ffffffffc020233c:	609c                	ld	a5,0(s1)
                if (pde0 & PTE_V)
ffffffffc020233e:	0017f693          	andi	a3,a5,1
ffffffffc0202342:	dee9                	beqz	a3,ffffffffc020231c <exit_range+0xe2>
    if (PPN(pa) >= npage)
ffffffffc0202344:	000d3583          	ld	a1,0(s10)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202348:	078a                	slli	a5,a5,0x2
ffffffffc020234a:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020234c:	14b7fe63          	bgeu	a5,a1,ffffffffc02024a8 <exit_range+0x26e>
    return &pages[PPN(pa) - nbase];
ffffffffc0202350:	97f2                	add	a5,a5,t3
    return page - pages + nbase;
ffffffffc0202352:	006786b3          	add	a3,a5,t1
    return KADDR(page2pa(page));
ffffffffc0202356:	0196feb3          	and	t4,a3,s9
    return &pages[PPN(pa) - nbase];
ffffffffc020235a:	00679513          	slli	a0,a5,0x6
    return page2ppn(page) << PGSHIFT;
ffffffffc020235e:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202360:	12bef863          	bgeu	t4,a1,ffffffffc0202490 <exit_range+0x256>
ffffffffc0202364:	00083783          	ld	a5,0(a6)
ffffffffc0202368:	96be                	add	a3,a3,a5
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc020236a:	011685b3          	add	a1,a3,a7
                        if (pt[i] & PTE_V)
ffffffffc020236e:	629c                	ld	a5,0(a3)
ffffffffc0202370:	8b85                	andi	a5,a5,1
ffffffffc0202372:	f7d5                	bnez	a5,ffffffffc020231e <exit_range+0xe4>
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc0202374:	06a1                	addi	a3,a3,8
ffffffffc0202376:	fed59ce3          	bne	a1,a3,ffffffffc020236e <exit_range+0x134>
    return &pages[PPN(pa) - nbase];
ffffffffc020237a:	631c                	ld	a5,0(a4)
ffffffffc020237c:	953e                	add	a0,a0,a5
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020237e:	100027f3          	csrr	a5,sstatus
ffffffffc0202382:	8b89                	andi	a5,a5,2
ffffffffc0202384:	e7d9                	bnez	a5,ffffffffc0202412 <exit_range+0x1d8>
        pmm_manager->free_pages(base, n);
ffffffffc0202386:	000db783          	ld	a5,0(s11)
ffffffffc020238a:	4585                	li	a1,1
ffffffffc020238c:	e032                	sd	a2,0(sp)
ffffffffc020238e:	739c                	ld	a5,32(a5)
ffffffffc0202390:	9782                	jalr	a5
    if (flag)
ffffffffc0202392:	6602                	ld	a2,0(sp)
ffffffffc0202394:	000c5817          	auipc	a6,0xc5
ffffffffc0202398:	84c80813          	addi	a6,a6,-1972 # ffffffffc02c6be0 <va_pa_offset>
ffffffffc020239c:	fff80e37          	lui	t3,0xfff80
ffffffffc02023a0:	00080337          	lui	t1,0x80
ffffffffc02023a4:	6885                	lui	a7,0x1
ffffffffc02023a6:	000c5717          	auipc	a4,0xc5
ffffffffc02023aa:	82a70713          	addi	a4,a4,-2006 # ffffffffc02c6bd0 <pages>
                        pd0[PDX0(d0start)] = 0;
ffffffffc02023ae:	0004b023          	sd	zero,0(s1)
                d0start += PTSIZE;
ffffffffc02023b2:	002007b7          	lui	a5,0x200
ffffffffc02023b6:	993e                	add	s2,s2,a5
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc02023b8:	f60918e3          	bnez	s2,ffffffffc0202328 <exit_range+0xee>
            if (free_pd0)
ffffffffc02023bc:	f00b85e3          	beqz	s7,ffffffffc02022c6 <exit_range+0x8c>
    if (PPN(pa) >= npage)
ffffffffc02023c0:	000d3783          	ld	a5,0(s10)
ffffffffc02023c4:	0efa7263          	bgeu	s4,a5,ffffffffc02024a8 <exit_range+0x26e>
    return &pages[PPN(pa) - nbase];
ffffffffc02023c8:	6308                	ld	a0,0(a4)
ffffffffc02023ca:	9532                	add	a0,a0,a2
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02023cc:	100027f3          	csrr	a5,sstatus
ffffffffc02023d0:	8b89                	andi	a5,a5,2
ffffffffc02023d2:	efad                	bnez	a5,ffffffffc020244c <exit_range+0x212>
        pmm_manager->free_pages(base, n);
ffffffffc02023d4:	000db783          	ld	a5,0(s11)
ffffffffc02023d8:	4585                	li	a1,1
ffffffffc02023da:	739c                	ld	a5,32(a5)
ffffffffc02023dc:	9782                	jalr	a5
ffffffffc02023de:	000c4717          	auipc	a4,0xc4
ffffffffc02023e2:	7f270713          	addi	a4,a4,2034 # ffffffffc02c6bd0 <pages>
                pgdir[PDX1(d1start)] = 0;
ffffffffc02023e6:	00043023          	sd	zero,0(s0)
    } while (d1start != 0 && d1start < end);
ffffffffc02023ea:	ee0990e3          	bnez	s3,ffffffffc02022ca <exit_range+0x90>
}
ffffffffc02023ee:	70e6                	ld	ra,120(sp)
ffffffffc02023f0:	7446                	ld	s0,112(sp)
ffffffffc02023f2:	74a6                	ld	s1,104(sp)
ffffffffc02023f4:	7906                	ld	s2,96(sp)
ffffffffc02023f6:	69e6                	ld	s3,88(sp)
ffffffffc02023f8:	6a46                	ld	s4,80(sp)
ffffffffc02023fa:	6aa6                	ld	s5,72(sp)
ffffffffc02023fc:	6b06                	ld	s6,64(sp)
ffffffffc02023fe:	7be2                	ld	s7,56(sp)
ffffffffc0202400:	7c42                	ld	s8,48(sp)
ffffffffc0202402:	7ca2                	ld	s9,40(sp)
ffffffffc0202404:	7d02                	ld	s10,32(sp)
ffffffffc0202406:	6de2                	ld	s11,24(sp)
ffffffffc0202408:	6109                	addi	sp,sp,128
ffffffffc020240a:	8082                	ret
            if (free_pd0)
ffffffffc020240c:	ea0b8fe3          	beqz	s7,ffffffffc02022ca <exit_range+0x90>
ffffffffc0202410:	bf45                	j	ffffffffc02023c0 <exit_range+0x186>
ffffffffc0202412:	e032                	sd	a2,0(sp)
        intr_disable();
ffffffffc0202414:	e42a                	sd	a0,8(sp)
ffffffffc0202416:	d58fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc020241a:	000db783          	ld	a5,0(s11)
ffffffffc020241e:	6522                	ld	a0,8(sp)
ffffffffc0202420:	4585                	li	a1,1
ffffffffc0202422:	739c                	ld	a5,32(a5)
ffffffffc0202424:	9782                	jalr	a5
        intr_enable();
ffffffffc0202426:	d42fe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc020242a:	6602                	ld	a2,0(sp)
ffffffffc020242c:	000c4717          	auipc	a4,0xc4
ffffffffc0202430:	7a470713          	addi	a4,a4,1956 # ffffffffc02c6bd0 <pages>
ffffffffc0202434:	6885                	lui	a7,0x1
ffffffffc0202436:	00080337          	lui	t1,0x80
ffffffffc020243a:	fff80e37          	lui	t3,0xfff80
ffffffffc020243e:	000c4817          	auipc	a6,0xc4
ffffffffc0202442:	7a280813          	addi	a6,a6,1954 # ffffffffc02c6be0 <va_pa_offset>
                        pd0[PDX0(d0start)] = 0;
ffffffffc0202446:	0004b023          	sd	zero,0(s1)
ffffffffc020244a:	b7a5                	j	ffffffffc02023b2 <exit_range+0x178>
ffffffffc020244c:	e02a                	sd	a0,0(sp)
        intr_disable();
ffffffffc020244e:	d20fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202452:	000db783          	ld	a5,0(s11)
ffffffffc0202456:	6502                	ld	a0,0(sp)
ffffffffc0202458:	4585                	li	a1,1
ffffffffc020245a:	739c                	ld	a5,32(a5)
ffffffffc020245c:	9782                	jalr	a5
        intr_enable();
ffffffffc020245e:	d0afe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202462:	000c4717          	auipc	a4,0xc4
ffffffffc0202466:	76e70713          	addi	a4,a4,1902 # ffffffffc02c6bd0 <pages>
                pgdir[PDX1(d1start)] = 0;
ffffffffc020246a:	00043023          	sd	zero,0(s0)
ffffffffc020246e:	bfb5                	j	ffffffffc02023ea <exit_range+0x1b0>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202470:	00004697          	auipc	a3,0x4
ffffffffc0202474:	6f068693          	addi	a3,a3,1776 # ffffffffc0206b60 <default_pmm_manager+0x160>
ffffffffc0202478:	00004617          	auipc	a2,0x4
ffffffffc020247c:	1d860613          	addi	a2,a2,472 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0202480:	14200593          	li	a1,322
ffffffffc0202484:	00004517          	auipc	a0,0x4
ffffffffc0202488:	6cc50513          	addi	a0,a0,1740 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020248c:	fc7fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    return KADDR(page2pa(page));
ffffffffc0202490:	00004617          	auipc	a2,0x4
ffffffffc0202494:	5a860613          	addi	a2,a2,1448 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0202498:	07100593          	li	a1,113
ffffffffc020249c:	00004517          	auipc	a0,0x4
ffffffffc02024a0:	5c450513          	addi	a0,a0,1476 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc02024a4:	faffd0ef          	jal	ra,ffffffffc0200452 <__panic>
ffffffffc02024a8:	8e1ff0ef          	jal	ra,ffffffffc0201d88 <pa2page.part.0>
    assert(USER_ACCESS(start, end));
ffffffffc02024ac:	00004697          	auipc	a3,0x4
ffffffffc02024b0:	6e468693          	addi	a3,a3,1764 # ffffffffc0206b90 <default_pmm_manager+0x190>
ffffffffc02024b4:	00004617          	auipc	a2,0x4
ffffffffc02024b8:	19c60613          	addi	a2,a2,412 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02024bc:	14300593          	li	a1,323
ffffffffc02024c0:	00004517          	auipc	a0,0x4
ffffffffc02024c4:	69050513          	addi	a0,a0,1680 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02024c8:	f8bfd0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc02024cc <page_insert>:
{
ffffffffc02024cc:	7139                	addi	sp,sp,-64
ffffffffc02024ce:	e852                	sd	s4,16(sp)
ffffffffc02024d0:	8a32                	mv	s4,a2
ffffffffc02024d2:	f822                	sd	s0,48(sp)
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02024d4:	4605                	li	a2,1
{
ffffffffc02024d6:	842e                	mv	s0,a1
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02024d8:	85d2                	mv	a1,s4
{
ffffffffc02024da:	f04a                	sd	s2,32(sp)
ffffffffc02024dc:	fc06                	sd	ra,56(sp)
ffffffffc02024de:	f426                	sd	s1,40(sp)
ffffffffc02024e0:	ec4e                	sd	s3,24(sp)
ffffffffc02024e2:	e456                	sd	s5,8(sp)
ffffffffc02024e4:	8936                	mv	s2,a3
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02024e6:	993ff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
    if (ptep == NULL)
ffffffffc02024ea:	c579                	beqz	a0,ffffffffc02025b8 <page_insert+0xec>
    page->ref += 1;
ffffffffc02024ec:	4018                	lw	a4,0(s0)
    if (*ptep & PTE_V)
ffffffffc02024ee:	611c                	ld	a5,0(a0)
ffffffffc02024f0:	89aa                	mv	s3,a0
ffffffffc02024f2:	0017069b          	addiw	a3,a4,1
ffffffffc02024f6:	c014                	sw	a3,0(s0)
ffffffffc02024f8:	0017f693          	andi	a3,a5,1
ffffffffc02024fc:	ee8d                	bnez	a3,ffffffffc0202536 <page_insert+0x6a>
    return page - pages + nbase;
ffffffffc02024fe:	000c4697          	auipc	a3,0xc4
ffffffffc0202502:	6d26b683          	ld	a3,1746(a3) # ffffffffc02c6bd0 <pages>
ffffffffc0202506:	8c15                	sub	s0,s0,a3
ffffffffc0202508:	8419                	srai	s0,s0,0x6
ffffffffc020250a:	000806b7          	lui	a3,0x80
ffffffffc020250e:	9436                	add	s0,s0,a3
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0202510:	042a                	slli	s0,s0,0xa
ffffffffc0202512:	012466b3          	or	a3,s0,s2
ffffffffc0202516:	0016e693          	ori	a3,a3,1
    *ptep = pte_create(page2ppn(page), perm);
ffffffffc020251a:	00d9b023          	sd	a3,0(s3) # ffffffffc0000000 <_binary_obj___user_matrix_out_size+0xffffffffbfff38f0>
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc020251e:	120a0073          	sfence.vma	s4
    return 0;
ffffffffc0202522:	4501                	li	a0,0
}
ffffffffc0202524:	70e2                	ld	ra,56(sp)
ffffffffc0202526:	7442                	ld	s0,48(sp)
ffffffffc0202528:	74a2                	ld	s1,40(sp)
ffffffffc020252a:	7902                	ld	s2,32(sp)
ffffffffc020252c:	69e2                	ld	s3,24(sp)
ffffffffc020252e:	6a42                	ld	s4,16(sp)
ffffffffc0202530:	6aa2                	ld	s5,8(sp)
ffffffffc0202532:	6121                	addi	sp,sp,64
ffffffffc0202534:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc0202536:	078a                	slli	a5,a5,0x2
ffffffffc0202538:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020253a:	000c4697          	auipc	a3,0xc4
ffffffffc020253e:	68e6b683          	ld	a3,1678(a3) # ffffffffc02c6bc8 <npage>
ffffffffc0202542:	06d7fd63          	bgeu	a5,a3,ffffffffc02025bc <page_insert+0xf0>
    return &pages[PPN(pa) - nbase];
ffffffffc0202546:	000c4a97          	auipc	s5,0xc4
ffffffffc020254a:	68aa8a93          	addi	s5,s5,1674 # ffffffffc02c6bd0 <pages>
ffffffffc020254e:	000ab683          	ld	a3,0(s5)
ffffffffc0202552:	fff804b7          	lui	s1,0xfff80
ffffffffc0202556:	94be                	add	s1,s1,a5
ffffffffc0202558:	049a                	slli	s1,s1,0x6
ffffffffc020255a:	94b6                	add	s1,s1,a3
        if (old_page == page)
ffffffffc020255c:	00940a63          	beq	s0,s1,ffffffffc0202570 <page_insert+0xa4>
    page->ref -= 1;
ffffffffc0202560:	409c                	lw	a5,0(s1)
ffffffffc0202562:	fff7871b          	addiw	a4,a5,-1
ffffffffc0202566:	c098                	sw	a4,0(s1)
        if (page_ref(page) == 0)
ffffffffc0202568:	c711                	beqz	a4,ffffffffc0202574 <page_insert+0xa8>
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc020256a:	120a0073          	sfence.vma	s4
}
ffffffffc020256e:	bf61                	j	ffffffffc0202506 <page_insert+0x3a>
ffffffffc0202570:	c018                	sw	a4,0(s0)
    return page->ref;
ffffffffc0202572:	bf51                	j	ffffffffc0202506 <page_insert+0x3a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202574:	100027f3          	csrr	a5,sstatus
ffffffffc0202578:	8b89                	andi	a5,a5,2
ffffffffc020257a:	ef91                	bnez	a5,ffffffffc0202596 <page_insert+0xca>
        pmm_manager->free_pages(base, n);
ffffffffc020257c:	000c4797          	auipc	a5,0xc4
ffffffffc0202580:	65c7b783          	ld	a5,1628(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc0202584:	739c                	ld	a5,32(a5)
ffffffffc0202586:	4585                	li	a1,1
ffffffffc0202588:	8526                	mv	a0,s1
ffffffffc020258a:	9782                	jalr	a5
    return page - pages + nbase;
ffffffffc020258c:	000ab683          	ld	a3,0(s5)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc0202590:	120a0073          	sfence.vma	s4
ffffffffc0202594:	bf8d                	j	ffffffffc0202506 <page_insert+0x3a>
        intr_disable();
ffffffffc0202596:	bd8fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc020259a:	000c4797          	auipc	a5,0xc4
ffffffffc020259e:	63e7b783          	ld	a5,1598(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc02025a2:	739c                	ld	a5,32(a5)
ffffffffc02025a4:	4585                	li	a1,1
ffffffffc02025a6:	8526                	mv	a0,s1
ffffffffc02025a8:	9782                	jalr	a5
        intr_enable();
ffffffffc02025aa:	bbefe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc02025ae:	000ab683          	ld	a3,0(s5)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02025b2:	120a0073          	sfence.vma	s4
ffffffffc02025b6:	bf81                	j	ffffffffc0202506 <page_insert+0x3a>
        return -E_NO_MEM;
ffffffffc02025b8:	5571                	li	a0,-4
ffffffffc02025ba:	b7ad                	j	ffffffffc0202524 <page_insert+0x58>
ffffffffc02025bc:	fccff0ef          	jal	ra,ffffffffc0201d88 <pa2page.part.0>

ffffffffc02025c0 <copy_range>:
{
ffffffffc02025c0:	7175                	addi	sp,sp,-144
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02025c2:	00d667b3          	or	a5,a2,a3
{
ffffffffc02025c6:	e506                	sd	ra,136(sp)
ffffffffc02025c8:	e122                	sd	s0,128(sp)
ffffffffc02025ca:	fca6                	sd	s1,120(sp)
ffffffffc02025cc:	f8ca                	sd	s2,112(sp)
ffffffffc02025ce:	f4ce                	sd	s3,104(sp)
ffffffffc02025d0:	f0d2                	sd	s4,96(sp)
ffffffffc02025d2:	ecd6                	sd	s5,88(sp)
ffffffffc02025d4:	e8da                	sd	s6,80(sp)
ffffffffc02025d6:	e4de                	sd	s7,72(sp)
ffffffffc02025d8:	e0e2                	sd	s8,64(sp)
ffffffffc02025da:	fc66                	sd	s9,56(sp)
ffffffffc02025dc:	f86a                	sd	s10,48(sp)
ffffffffc02025de:	f46e                	sd	s11,40(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02025e0:	17d2                	slli	a5,a5,0x34
ffffffffc02025e2:	22079263          	bnez	a5,ffffffffc0202806 <copy_range+0x246>
    assert(USER_ACCESS(start, end));
ffffffffc02025e6:	002007b7          	lui	a5,0x200
ffffffffc02025ea:	8432                	mv	s0,a2
ffffffffc02025ec:	1ef66163          	bltu	a2,a5,ffffffffc02027ce <copy_range+0x20e>
ffffffffc02025f0:	84b6                	mv	s1,a3
ffffffffc02025f2:	1cd67e63          	bgeu	a2,a3,ffffffffc02027ce <copy_range+0x20e>
ffffffffc02025f6:	4785                	li	a5,1
ffffffffc02025f8:	07fe                	slli	a5,a5,0x1f
ffffffffc02025fa:	1cd7ea63          	bltu	a5,a3,ffffffffc02027ce <copy_range+0x20e>
    return KADDR(page2pa(page));
ffffffffc02025fe:	5c7d                	li	s8,-1
ffffffffc0202600:	00cc5793          	srli	a5,s8,0xc
ffffffffc0202604:	8a2a                	mv	s4,a0
ffffffffc0202606:	892e                	mv	s2,a1
ffffffffc0202608:	8aba                	mv	s5,a4
        start += PGSIZE;
ffffffffc020260a:	6985                	lui	s3,0x1
    if (PPN(pa) >= npage)
ffffffffc020260c:	000c4b97          	auipc	s7,0xc4
ffffffffc0202610:	5bcb8b93          	addi	s7,s7,1468 # ffffffffc02c6bc8 <npage>
    return &pages[PPN(pa) - nbase];
ffffffffc0202614:	000c4b17          	auipc	s6,0xc4
ffffffffc0202618:	5bcb0b13          	addi	s6,s6,1468 # ffffffffc02c6bd0 <pages>
ffffffffc020261c:	fff80cb7          	lui	s9,0xfff80
    return KADDR(page2pa(page));
ffffffffc0202620:	e43e                	sd	a5,8(sp)
        page = pmm_manager->alloc_pages(n);
ffffffffc0202622:	000c4d17          	auipc	s10,0xc4
ffffffffc0202626:	5b6d0d13          	addi	s10,s10,1462 # ffffffffc02c6bd8 <pmm_manager>
        pte_t *ptep = get_pte(from, start, 0), *nptep;
ffffffffc020262a:	4601                	li	a2,0
ffffffffc020262c:	85a2                	mv	a1,s0
ffffffffc020262e:	854a                	mv	a0,s2
ffffffffc0202630:	849ff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
ffffffffc0202634:	8daa                	mv	s11,a0
        if (ptep == NULL)
ffffffffc0202636:	c15d                	beqz	a0,ffffffffc02026dc <copy_range+0x11c>
        if (*ptep & PTE_V)
ffffffffc0202638:	6118                	ld	a4,0(a0)
ffffffffc020263a:	8b05                	andi	a4,a4,1
ffffffffc020263c:	e705                	bnez	a4,ffffffffc0202664 <copy_range+0xa4>
        start += PGSIZE;
ffffffffc020263e:	944e                	add	s0,s0,s3
    } while (start != 0 && start < end);
ffffffffc0202640:	fe9465e3          	bltu	s0,s1,ffffffffc020262a <copy_range+0x6a>
    return 0;
ffffffffc0202644:	4501                	li	a0,0
}
ffffffffc0202646:	60aa                	ld	ra,136(sp)
ffffffffc0202648:	640a                	ld	s0,128(sp)
ffffffffc020264a:	74e6                	ld	s1,120(sp)
ffffffffc020264c:	7946                	ld	s2,112(sp)
ffffffffc020264e:	79a6                	ld	s3,104(sp)
ffffffffc0202650:	7a06                	ld	s4,96(sp)
ffffffffc0202652:	6ae6                	ld	s5,88(sp)
ffffffffc0202654:	6b46                	ld	s6,80(sp)
ffffffffc0202656:	6ba6                	ld	s7,72(sp)
ffffffffc0202658:	6c06                	ld	s8,64(sp)
ffffffffc020265a:	7ce2                	ld	s9,56(sp)
ffffffffc020265c:	7d42                	ld	s10,48(sp)
ffffffffc020265e:	7da2                	ld	s11,40(sp)
ffffffffc0202660:	6149                	addi	sp,sp,144
ffffffffc0202662:	8082                	ret
            if ((nptep = get_pte(to, start, 1)) == NULL)
ffffffffc0202664:	4605                	li	a2,1
ffffffffc0202666:	85a2                	mv	a1,s0
ffffffffc0202668:	8552                	mv	a0,s4
ffffffffc020266a:	80fff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
ffffffffc020266e:	14050263          	beqz	a0,ffffffffc02027b2 <copy_range+0x1f2>
            pte_t old_pte = *ptep;
ffffffffc0202672:	000dbc03          	ld	s8,0(s11)
    if (!(pte & PTE_V))
ffffffffc0202676:	001c7713          	andi	a4,s8,1
            uint32_t perm = (*ptep & PTE_USER);
ffffffffc020267a:	000c061b          	sext.w	a2,s8
ffffffffc020267e:	01fc7693          	andi	a3,s8,31
ffffffffc0202682:	12070a63          	beqz	a4,ffffffffc02027b6 <copy_range+0x1f6>
    if (PPN(pa) >= npage)
ffffffffc0202686:	000bb583          	ld	a1,0(s7)
    return pa2page(PTE_ADDR(pte));
ffffffffc020268a:	002c1713          	slli	a4,s8,0x2
ffffffffc020268e:	8331                	srli	a4,a4,0xc
    if (PPN(pa) >= npage)
ffffffffc0202690:	14b77f63          	bgeu	a4,a1,ffffffffc02027ee <copy_range+0x22e>
    return &pages[PPN(pa) - nbase];
ffffffffc0202694:	000b3583          	ld	a1,0(s6)
ffffffffc0202698:	9766                	add	a4,a4,s9
ffffffffc020269a:	071a                	slli	a4,a4,0x6
ffffffffc020269c:	95ba                	add	a1,a1,a4
            if (share)
ffffffffc020269e:	040a8963          	beqz	s5,ffffffffc02026f0 <copy_range+0x130>
                if ((perm & PTE_W) || (old_pte & PTE_COW))
ffffffffc02026a2:	00467713          	andi	a4,a2,4
ffffffffc02026a6:	e701                	bnez	a4,ffffffffc02026ae <copy_range+0xee>
ffffffffc02026a8:	100c7713          	andi	a4,s8,256
ffffffffc02026ac:	cf09                	beqz	a4,ffffffffc02026c6 <copy_range+0x106>
                    *ptep = (old_pte & ~PTE_W) | PTE_COW;
ffffffffc02026ae:	efbc7713          	andi	a4,s8,-261
                    perm = (perm & ~PTE_W) | PTE_COW;
ffffffffc02026b2:	01b67693          	andi	a3,a2,27
                    *ptep = (old_pte & ~PTE_W) | PTE_COW;
ffffffffc02026b6:	10076713          	ori	a4,a4,256
                    perm = (perm & ~PTE_W) | PTE_COW;
ffffffffc02026ba:	1006e693          	ori	a3,a3,256
                    *ptep = (old_pte & ~PTE_W) | PTE_COW;
ffffffffc02026be:	00edb023          	sd	a4,0(s11)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02026c2:	12040073          	sfence.vma	s0
                if (page_insert(to, page, start, perm) != 0)
ffffffffc02026c6:	8622                	mv	a2,s0
ffffffffc02026c8:	8552                	mv	a0,s4
ffffffffc02026ca:	e03ff0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc02026ce:	d925                	beqz	a0,ffffffffc020263e <copy_range+0x7e>
                    *ptep = old_pte;
ffffffffc02026d0:	018db023          	sd	s8,0(s11)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02026d4:	12040073          	sfence.vma	s0
                    return -E_NO_MEM;
ffffffffc02026d8:	5571                	li	a0,-4
ffffffffc02026da:	b7b5                	j	ffffffffc0202646 <copy_range+0x86>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc02026dc:	00200637          	lui	a2,0x200
ffffffffc02026e0:	9432                	add	s0,s0,a2
ffffffffc02026e2:	ffe00637          	lui	a2,0xffe00
ffffffffc02026e6:	8c71                	and	s0,s0,a2
    } while (start != 0 && start < end);
ffffffffc02026e8:	dc31                	beqz	s0,ffffffffc0202644 <copy_range+0x84>
ffffffffc02026ea:	f49460e3          	bltu	s0,s1,ffffffffc020262a <copy_range+0x6a>
ffffffffc02026ee:	bf99                	j	ffffffffc0202644 <copy_range+0x84>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02026f0:	100027f3          	csrr	a5,sstatus
ffffffffc02026f4:	8b89                	andi	a5,a5,2
ffffffffc02026f6:	ec2e                	sd	a1,24(sp)
ffffffffc02026f8:	e836                	sd	a3,16(sp)
ffffffffc02026fa:	e7c9                	bnez	a5,ffffffffc0202784 <copy_range+0x1c4>
        page = pmm_manager->alloc_pages(n);
ffffffffc02026fc:	000d3783          	ld	a5,0(s10)
ffffffffc0202700:	4505                	li	a0,1
ffffffffc0202702:	6f9c                	ld	a5,24(a5)
ffffffffc0202704:	9782                	jalr	a5
ffffffffc0202706:	66c2                	ld	a3,16(sp)
ffffffffc0202708:	65e2                	ld	a1,24(sp)
ffffffffc020270a:	8daa                	mv	s11,a0
                if (npage == NULL)
ffffffffc020270c:	0a0d8363          	beqz	s11,ffffffffc02027b2 <copy_range+0x1f2>
    return page - pages + nbase;
ffffffffc0202710:	000b3703          	ld	a4,0(s6)
    return KADDR(page2pa(page));
ffffffffc0202714:	6822                	ld	a6,8(sp)
    return page - pages + nbase;
ffffffffc0202716:	00080537          	lui	a0,0x80
ffffffffc020271a:	40ed87b3          	sub	a5,s11,a4
ffffffffc020271e:	8799                	srai	a5,a5,0x6
    return KADDR(page2pa(page));
ffffffffc0202720:	000bb603          	ld	a2,0(s7)
    return page - pages + nbase;
ffffffffc0202724:	97aa                	add	a5,a5,a0
    return KADDR(page2pa(page));
ffffffffc0202726:	0107f8b3          	and	a7,a5,a6
    return page2ppn(page) << PGSHIFT;
ffffffffc020272a:	07b2                	slli	a5,a5,0xc
    return KADDR(page2pa(page));
ffffffffc020272c:	10c8fa63          	bgeu	a7,a2,ffffffffc0202840 <copy_range+0x280>
    return page - pages + nbase;
ffffffffc0202730:	40e58733          	sub	a4,a1,a4
ffffffffc0202734:	8719                	srai	a4,a4,0x6
ffffffffc0202736:	972a                	add	a4,a4,a0
    return KADDR(page2pa(page));
ffffffffc0202738:	000c4597          	auipc	a1,0xc4
ffffffffc020273c:	4a858593          	addi	a1,a1,1192 # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0202740:	6522                	ld	a0,8(sp)
ffffffffc0202742:	618c                	ld	a1,0(a1)
ffffffffc0202744:	00a778b3          	and	a7,a4,a0
ffffffffc0202748:	00b78533          	add	a0,a5,a1
    return page2ppn(page) << PGSHIFT;
ffffffffc020274c:	0732                	slli	a4,a4,0xc
    return KADDR(page2pa(page));
ffffffffc020274e:	0cc8fc63          	bgeu	a7,a2,ffffffffc0202826 <copy_range+0x266>
                memcpy(page2kva(npage), page2kva(page), PGSIZE);
ffffffffc0202752:	6605                	lui	a2,0x1
ffffffffc0202754:	95ba                	add	a1,a1,a4
ffffffffc0202756:	e836                	sd	a3,16(sp)
ffffffffc0202758:	5ac030ef          	jal	ra,ffffffffc0205d04 <memcpy>
                if (page_insert(to, npage, start, perm) != 0)
ffffffffc020275c:	66c2                	ld	a3,16(sp)
ffffffffc020275e:	8622                	mv	a2,s0
ffffffffc0202760:	85ee                	mv	a1,s11
ffffffffc0202762:	8552                	mv	a0,s4
ffffffffc0202764:	d69ff0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc0202768:	ec050be3          	beqz	a0,ffffffffc020263e <copy_range+0x7e>
ffffffffc020276c:	100027f3          	csrr	a5,sstatus
ffffffffc0202770:	8b89                	andi	a5,a5,2
ffffffffc0202772:	e795                	bnez	a5,ffffffffc020279e <copy_range+0x1de>
        pmm_manager->free_pages(base, n);
ffffffffc0202774:	000d3783          	ld	a5,0(s10)
ffffffffc0202778:	856e                	mv	a0,s11
ffffffffc020277a:	4585                	li	a1,1
ffffffffc020277c:	739c                	ld	a5,32(a5)
ffffffffc020277e:	9782                	jalr	a5
                    return -E_NO_MEM;
ffffffffc0202780:	5571                	li	a0,-4
ffffffffc0202782:	b5d1                	j	ffffffffc0202646 <copy_range+0x86>
        intr_disable();
ffffffffc0202784:	9eafe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202788:	000d3783          	ld	a5,0(s10)
ffffffffc020278c:	4505                	li	a0,1
ffffffffc020278e:	6f9c                	ld	a5,24(a5)
ffffffffc0202790:	9782                	jalr	a5
ffffffffc0202792:	8daa                	mv	s11,a0
        intr_enable();
ffffffffc0202794:	9d4fe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202798:	65e2                	ld	a1,24(sp)
ffffffffc020279a:	66c2                	ld	a3,16(sp)
ffffffffc020279c:	bf85                	j	ffffffffc020270c <copy_range+0x14c>
        intr_disable();
ffffffffc020279e:	9d0fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc02027a2:	000d3783          	ld	a5,0(s10)
ffffffffc02027a6:	4585                	li	a1,1
ffffffffc02027a8:	856e                	mv	a0,s11
ffffffffc02027aa:	739c                	ld	a5,32(a5)
ffffffffc02027ac:	9782                	jalr	a5
        intr_enable();
ffffffffc02027ae:	9bafe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
                    return -E_NO_MEM;
ffffffffc02027b2:	5571                	li	a0,-4
ffffffffc02027b4:	bd49                	j	ffffffffc0202646 <copy_range+0x86>
        panic("pte2page called with invalid pte");
ffffffffc02027b6:	00004617          	auipc	a2,0x4
ffffffffc02027ba:	37260613          	addi	a2,a2,882 # ffffffffc0206b28 <default_pmm_manager+0x128>
ffffffffc02027be:	07f00593          	li	a1,127
ffffffffc02027c2:	00004517          	auipc	a0,0x4
ffffffffc02027c6:	29e50513          	addi	a0,a0,670 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc02027ca:	c89fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(USER_ACCESS(start, end));
ffffffffc02027ce:	00004697          	auipc	a3,0x4
ffffffffc02027d2:	3c268693          	addi	a3,a3,962 # ffffffffc0206b90 <default_pmm_manager+0x190>
ffffffffc02027d6:	00004617          	auipc	a2,0x4
ffffffffc02027da:	e7a60613          	addi	a2,a2,-390 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02027de:	19000593          	li	a1,400
ffffffffc02027e2:	00004517          	auipc	a0,0x4
ffffffffc02027e6:	36e50513          	addi	a0,a0,878 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02027ea:	c69fd0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("pa2page called with invalid pa");
ffffffffc02027ee:	00004617          	auipc	a2,0x4
ffffffffc02027f2:	31a60613          	addi	a2,a2,794 # ffffffffc0206b08 <default_pmm_manager+0x108>
ffffffffc02027f6:	06900593          	li	a1,105
ffffffffc02027fa:	00004517          	auipc	a0,0x4
ffffffffc02027fe:	26650513          	addi	a0,a0,614 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0202802:	c51fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202806:	00004697          	auipc	a3,0x4
ffffffffc020280a:	35a68693          	addi	a3,a3,858 # ffffffffc0206b60 <default_pmm_manager+0x160>
ffffffffc020280e:	00004617          	auipc	a2,0x4
ffffffffc0202812:	e4260613          	addi	a2,a2,-446 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0202816:	18f00593          	li	a1,399
ffffffffc020281a:	00004517          	auipc	a0,0x4
ffffffffc020281e:	33650513          	addi	a0,a0,822 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0202822:	c31fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    return KADDR(page2pa(page));
ffffffffc0202826:	86ba                	mv	a3,a4
ffffffffc0202828:	00004617          	auipc	a2,0x4
ffffffffc020282c:	21060613          	addi	a2,a2,528 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0202830:	07100593          	li	a1,113
ffffffffc0202834:	00004517          	auipc	a0,0x4
ffffffffc0202838:	22c50513          	addi	a0,a0,556 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc020283c:	c17fd0ef          	jal	ra,ffffffffc0200452 <__panic>
ffffffffc0202840:	86be                	mv	a3,a5
ffffffffc0202842:	00004617          	auipc	a2,0x4
ffffffffc0202846:	1f660613          	addi	a2,a2,502 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc020284a:	07100593          	li	a1,113
ffffffffc020284e:	00004517          	auipc	a0,0x4
ffffffffc0202852:	21250513          	addi	a0,a0,530 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0202856:	bfdfd0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc020285a <page_remove>:
{
ffffffffc020285a:	7179                	addi	sp,sp,-48
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc020285c:	4601                	li	a2,0
{
ffffffffc020285e:	ec26                	sd	s1,24(sp)
ffffffffc0202860:	f406                	sd	ra,40(sp)
ffffffffc0202862:	f022                	sd	s0,32(sp)
ffffffffc0202864:	84ae                	mv	s1,a1
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc0202866:	e12ff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
    if (ptep != NULL)
ffffffffc020286a:	c511                	beqz	a0,ffffffffc0202876 <page_remove+0x1c>
    if (*ptep & PTE_V)
ffffffffc020286c:	611c                	ld	a5,0(a0)
ffffffffc020286e:	842a                	mv	s0,a0
ffffffffc0202870:	0017f713          	andi	a4,a5,1
ffffffffc0202874:	e711                	bnez	a4,ffffffffc0202880 <page_remove+0x26>
}
ffffffffc0202876:	70a2                	ld	ra,40(sp)
ffffffffc0202878:	7402                	ld	s0,32(sp)
ffffffffc020287a:	64e2                	ld	s1,24(sp)
ffffffffc020287c:	6145                	addi	sp,sp,48
ffffffffc020287e:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc0202880:	078a                	slli	a5,a5,0x2
ffffffffc0202882:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202884:	000c4717          	auipc	a4,0xc4
ffffffffc0202888:	34473703          	ld	a4,836(a4) # ffffffffc02c6bc8 <npage>
ffffffffc020288c:	06e7f363          	bgeu	a5,a4,ffffffffc02028f2 <page_remove+0x98>
    return &pages[PPN(pa) - nbase];
ffffffffc0202890:	fff80537          	lui	a0,0xfff80
ffffffffc0202894:	97aa                	add	a5,a5,a0
ffffffffc0202896:	079a                	slli	a5,a5,0x6
ffffffffc0202898:	000c4517          	auipc	a0,0xc4
ffffffffc020289c:	33853503          	ld	a0,824(a0) # ffffffffc02c6bd0 <pages>
ffffffffc02028a0:	953e                	add	a0,a0,a5
    page->ref -= 1;
ffffffffc02028a2:	411c                	lw	a5,0(a0)
ffffffffc02028a4:	fff7871b          	addiw	a4,a5,-1
ffffffffc02028a8:	c118                	sw	a4,0(a0)
        if (page_ref(page) == 0)
ffffffffc02028aa:	cb11                	beqz	a4,ffffffffc02028be <page_remove+0x64>
        *ptep = 0;
ffffffffc02028ac:	00043023          	sd	zero,0(s0)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02028b0:	12048073          	sfence.vma	s1
}
ffffffffc02028b4:	70a2                	ld	ra,40(sp)
ffffffffc02028b6:	7402                	ld	s0,32(sp)
ffffffffc02028b8:	64e2                	ld	s1,24(sp)
ffffffffc02028ba:	6145                	addi	sp,sp,48
ffffffffc02028bc:	8082                	ret
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02028be:	100027f3          	csrr	a5,sstatus
ffffffffc02028c2:	8b89                	andi	a5,a5,2
ffffffffc02028c4:	eb89                	bnez	a5,ffffffffc02028d6 <page_remove+0x7c>
        pmm_manager->free_pages(base, n);
ffffffffc02028c6:	000c4797          	auipc	a5,0xc4
ffffffffc02028ca:	3127b783          	ld	a5,786(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc02028ce:	739c                	ld	a5,32(a5)
ffffffffc02028d0:	4585                	li	a1,1
ffffffffc02028d2:	9782                	jalr	a5
    if (flag)
ffffffffc02028d4:	bfe1                	j	ffffffffc02028ac <page_remove+0x52>
        intr_disable();
ffffffffc02028d6:	e42a                	sd	a0,8(sp)
ffffffffc02028d8:	896fe0ef          	jal	ra,ffffffffc020096e <intr_disable>
ffffffffc02028dc:	000c4797          	auipc	a5,0xc4
ffffffffc02028e0:	2fc7b783          	ld	a5,764(a5) # ffffffffc02c6bd8 <pmm_manager>
ffffffffc02028e4:	739c                	ld	a5,32(a5)
ffffffffc02028e6:	6522                	ld	a0,8(sp)
ffffffffc02028e8:	4585                	li	a1,1
ffffffffc02028ea:	9782                	jalr	a5
        intr_enable();
ffffffffc02028ec:	87cfe0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc02028f0:	bf75                	j	ffffffffc02028ac <page_remove+0x52>
ffffffffc02028f2:	c96ff0ef          	jal	ra,ffffffffc0201d88 <pa2page.part.0>

ffffffffc02028f6 <pmm_init>:
    pmm_manager = &default_pmm_manager;
ffffffffc02028f6:	00004797          	auipc	a5,0x4
ffffffffc02028fa:	10a78793          	addi	a5,a5,266 # ffffffffc0206a00 <default_pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc02028fe:	638c                	ld	a1,0(a5)
{
ffffffffc0202900:	7159                	addi	sp,sp,-112
ffffffffc0202902:	f85a                	sd	s6,48(sp)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0202904:	00004517          	auipc	a0,0x4
ffffffffc0202908:	2a450513          	addi	a0,a0,676 # ffffffffc0206ba8 <default_pmm_manager+0x1a8>
    pmm_manager = &default_pmm_manager;
ffffffffc020290c:	000c4b17          	auipc	s6,0xc4
ffffffffc0202910:	2ccb0b13          	addi	s6,s6,716 # ffffffffc02c6bd8 <pmm_manager>
{
ffffffffc0202914:	f486                	sd	ra,104(sp)
ffffffffc0202916:	eca6                	sd	s1,88(sp)
    pmm_manager = &default_pmm_manager;
ffffffffc0202918:	00fb3023          	sd	a5,0(s6)
{
ffffffffc020291c:	f0a2                	sd	s0,96(sp)
ffffffffc020291e:	e8ca                	sd	s2,80(sp)
ffffffffc0202920:	e4ce                	sd	s3,72(sp)
ffffffffc0202922:	e0d2                	sd	s4,64(sp)
ffffffffc0202924:	fc56                	sd	s5,56(sp)
ffffffffc0202926:	f45e                	sd	s7,40(sp)
ffffffffc0202928:	f062                	sd	s8,32(sp)
ffffffffc020292a:	ec66                	sd	s9,24(sp)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc020292c:	86dfd0ef          	jal	ra,ffffffffc0200198 <cprintf>
    pmm_manager->init();
ffffffffc0202930:	000b3783          	ld	a5,0(s6)
ffffffffc0202934:	679c                	ld	a5,8(a5)
ffffffffc0202936:	9782                	jalr	a5
    uint64_t mem_base = get_memory_base();
ffffffffc0202938:	81cfe0ef          	jal	ra,ffffffffc0200954 <get_memory_base>
ffffffffc020293c:	84aa                	mv	s1,a0
    uint64_t mem_size = get_memory_size();
ffffffffc020293e:	820fe0ef          	jal	ra,ffffffffc020095e <get_memory_size>
    if (mem_base == 0 || mem_size == 0 ||
ffffffffc0202942:	800007b7          	lui	a5,0x80000
ffffffffc0202946:	97a6                	add	a5,a5,s1
ffffffffc0202948:	08000737          	lui	a4,0x8000
ffffffffc020294c:	12e7f1e3          	bgeu	a5,a4,ffffffffc020326e <pmm_init+0x978>
ffffffffc0202950:	10050fe3          	beqz	a0,ffffffffc020326e <pmm_init+0x978>
    if (mem_size > mem_limit - mem_base)
ffffffffc0202954:	4445                	li	s0,17
ffffffffc0202956:	046e                	slli	s0,s0,0x1b
ffffffffc0202958:	409407b3          	sub	a5,s0,s1
ffffffffc020295c:	58a7e363          	bltu	a5,a0,ffffffffc0202ee2 <pmm_init+0x5ec>
        mem_end = mem_base + mem_size;
ffffffffc0202960:	00a48433          	add	s0,s1,a0
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0202964:	5775                	li	a4,-3
    npage = PPN(mem_end);
ffffffffc0202966:	00c45793          	srli	a5,s0,0xc
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc020296a:	000c4997          	auipc	s3,0xc4
ffffffffc020296e:	27698993          	addi	s3,s3,630 # ffffffffc02c6be0 <va_pa_offset>
    npage = PPN(mem_end);
ffffffffc0202972:	000c4917          	auipc	s2,0xc4
ffffffffc0202976:	25690913          	addi	s2,s2,598 # ffffffffc02c6bc8 <npage>
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc020297a:	077a                	slli	a4,a4,0x1e
    if (npage <= nbase)
ffffffffc020297c:	000806b7          	lui	a3,0x80
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0202980:	00e9b023          	sd	a4,0(s3)
    npage = PPN(mem_end);
ffffffffc0202984:	00f93023          	sd	a5,0(s2)
    desc_count = npage - nbase;
ffffffffc0202988:	40d78833          	sub	a6,a5,a3
    if (npage <= nbase)
ffffffffc020298c:	72d78463          	beq	a5,a3,ffffffffc02030b4 <pmm_init+0x7be>
    pages = (struct Page *)ROUNDUP((uintptr_t)end, PGSIZE);
ffffffffc0202990:	000c5797          	auipc	a5,0xc5
ffffffffc0202994:	28778793          	addi	a5,a5,647 # ffffffffc02c7c17 <end+0xfff>
ffffffffc0202998:	76fd                	lui	a3,0xfffff
ffffffffc020299a:	8ff5                	and	a5,a5,a3
ffffffffc020299c:	000c4b97          	auipc	s7,0xc4
ffffffffc02029a0:	234b8b93          	addi	s7,s7,564 # ffffffffc02c6bd0 <pages>
ffffffffc02029a4:	00fbb023          	sd	a5,0(s7)
    pages_pa = PADDR((uintptr_t)pages);
ffffffffc02029a8:	c0200637          	lui	a2,0xc0200
ffffffffc02029ac:	72c7e063          	bltu	a5,a2,ffffffffc02030cc <pmm_init+0x7d6>
    pages_end_pa = PADDR((uintptr_t)pages + desc_count * sizeof(struct Page));
ffffffffc02029b0:	081a                	slli	a6,a6,0x6
    pages_pa = PADDR((uintptr_t)pages);
ffffffffc02029b2:	470d                	li	a4,3
ffffffffc02029b4:	077a                	slli	a4,a4,0x1e
    pages_end_pa = PADDR((uintptr_t)pages + desc_count * sizeof(struct Page));
ffffffffc02029b6:	010786b3          	add	a3,a5,a6
    pages_pa = PADDR((uintptr_t)pages);
ffffffffc02029ba:	00e785b3          	add	a1,a5,a4
    pages_end_pa = PADDR((uintptr_t)pages + desc_count * sizeof(struct Page));
ffffffffc02029be:	72c6e463          	bltu	a3,a2,ffffffffc02030e6 <pmm_init+0x7f0>
ffffffffc02029c2:	9736                	add	a4,a4,a3
    if (pages_pa >= mem_end || pages_end_pa > mem_end)
ffffffffc02029c4:	7285fd63          	bgeu	a1,s0,ffffffffc02030fe <pmm_init+0x808>
ffffffffc02029c8:	72e46b63          	bltu	s0,a4,ffffffffc02030fe <pmm_init+0x808>
ffffffffc02029cc:	4885                	li	a7,1
    for (p = pages; p < pages + desc_count; p++)
ffffffffc02029ce:	853e                	mv	a0,a5
ffffffffc02029d0:	02d7f463          	bgeu	a5,a3,ffffffffc02029f8 <pmm_init+0x102>
        p->flags = 0;
ffffffffc02029d4:	0007b423          	sd	zero,8(a5)
        p->property = 0;
ffffffffc02029d8:	0007a823          	sw	zero,16(a5)
    page->ref = val;
ffffffffc02029dc:	0007a023          	sw	zero,0(a5)
ffffffffc02029e0:	00878713          	addi	a4,a5,8
ffffffffc02029e4:	4117302f          	amoor.d	zero,a7,(a4)
    for (p = pages; p < pages + desc_count; p++)
ffffffffc02029e8:	000bb503          	ld	a0,0(s7)
ffffffffc02029ec:	04078793          	addi	a5,a5,64
ffffffffc02029f0:	010505b3          	add	a1,a0,a6
ffffffffc02029f4:	feb7e0e3          	bltu	a5,a1,ffffffffc02029d4 <pmm_init+0xde>
    free_start_pa = ROUNDUP(pages_end_pa, PGSIZE);
ffffffffc02029f8:	00006617          	auipc	a2,0x6
ffffffffc02029fc:	83863603          	ld	a2,-1992(a2) # ffffffffc0208230 <error_string+0xc8>
ffffffffc0202a00:	77fd                	lui	a5,0xfffff
ffffffffc0202a02:	96b2                	add	a3,a3,a2
ffffffffc0202a04:	8efd                	and	a3,a3,a5
    free_end_pa = ROUNDDOWN(mem_end, PGSIZE);
ffffffffc0202a06:	8fe1                	and	a5,a5,s0
    if (free_start_pa < free_end_pa)
ffffffffc0202a08:	50f6e963          	bltu	a3,a5,ffffffffc0202f1a <pmm_init+0x624>
    cprintf("physical memory map:\n");
ffffffffc0202a0c:	00004517          	auipc	a0,0x4
ffffffffc0202a10:	21c50513          	addi	a0,a0,540 # ffffffffc0206c28 <default_pmm_manager+0x228>
ffffffffc0202a14:	f84fd0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("  memory: 0x%016lx, [0x%016lx, 0x%016lx].\n",
ffffffffc0202a18:	fff40693          	addi	a3,s0,-1
ffffffffc0202a1c:	8626                	mv	a2,s1
ffffffffc0202a1e:	409405b3          	sub	a1,s0,s1
ffffffffc0202a22:	00004517          	auipc	a0,0x4
ffffffffc0202a26:	21e50513          	addi	a0,a0,542 # ffffffffc0206c40 <default_pmm_manager+0x240>
ffffffffc0202a2a:	f6efd0ef          	jal	ra,ffffffffc0200198 <cprintf>
    return page;
}

static void check_alloc_page(void)
{
    pmm_manager->check();
ffffffffc0202a2e:	000b3783          	ld	a5,0(s6)
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc0202a32:	000c4497          	auipc	s1,0xc4
ffffffffc0202a36:	18e48493          	addi	s1,s1,398 # ffffffffc02c6bc0 <boot_pgdir_va>
    pmm_manager->check();
ffffffffc0202a3a:	7b9c                	ld	a5,48(a5)
ffffffffc0202a3c:	9782                	jalr	a5
    cprintf("check_alloc_page() succeeded!\n");
ffffffffc0202a3e:	00004517          	auipc	a0,0x4
ffffffffc0202a42:	23250513          	addi	a0,a0,562 # ffffffffc0206c70 <default_pmm_manager+0x270>
ffffffffc0202a46:	f52fd0ef          	jal	ra,ffffffffc0200198 <cprintf>
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc0202a4a:	00008697          	auipc	a3,0x8
ffffffffc0202a4e:	5b668693          	addi	a3,a3,1462 # ffffffffc020b000 <boot_page_table_sv39>
ffffffffc0202a52:	e094                	sd	a3,0(s1)
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc0202a54:	c02007b7          	lui	a5,0xc0200
ffffffffc0202a58:	6af6ef63          	bltu	a3,a5,ffffffffc0203116 <pmm_init+0x820>
ffffffffc0202a5c:	0009b783          	ld	a5,0(s3)
ffffffffc0202a60:	8e9d                	sub	a3,a3,a5
ffffffffc0202a62:	000c4797          	auipc	a5,0xc4
ffffffffc0202a66:	14d7bb23          	sd	a3,342(a5) # ffffffffc02c6bb8 <boot_pgdir_pa>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202a6a:	100027f3          	csrr	a5,sstatus
ffffffffc0202a6e:	8b89                	andi	a5,a5,2
ffffffffc0202a70:	48079b63          	bnez	a5,ffffffffc0202f06 <pmm_init+0x610>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202a74:	000b3783          	ld	a5,0(s6)
ffffffffc0202a78:	779c                	ld	a5,40(a5)
ffffffffc0202a7a:	9782                	jalr	a5
ffffffffc0202a7c:	842a                	mv	s0,a0
    // so npage is always larger than KMEMSIZE / PGSIZE
    size_t nr_free_store;

    nr_free_store = nr_free_pages();

    assert(npage <= KERNTOP / PGSIZE);
ffffffffc0202a7e:	00093703          	ld	a4,0(s2)
ffffffffc0202a82:	c80007b7          	lui	a5,0xc8000
ffffffffc0202a86:	83b1                	srli	a5,a5,0xc
ffffffffc0202a88:	28e7e4e3          	bltu	a5,a4,ffffffffc0203510 <pmm_init+0xc1a>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc0202a8c:	6088                	ld	a0,0(s1)
ffffffffc0202a8e:	2a0501e3          	beqz	a0,ffffffffc0203530 <pmm_init+0xc3a>
ffffffffc0202a92:	03451793          	slli	a5,a0,0x34
ffffffffc0202a96:	28079de3          	bnez	a5,ffffffffc0203530 <pmm_init+0xc3a>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc0202a9a:	4601                	li	a2,0
ffffffffc0202a9c:	4581                	li	a1,0
ffffffffc0202a9e:	e02ff0ef          	jal	ra,ffffffffc02020a0 <get_page>
ffffffffc0202aa2:	2a0517e3          	bnez	a0,ffffffffc0203550 <pmm_init+0xc5a>
ffffffffc0202aa6:	100027f3          	csrr	a5,sstatus
ffffffffc0202aaa:	8b89                	andi	a5,a5,2
ffffffffc0202aac:	4a079463          	bnez	a5,ffffffffc0202f54 <pmm_init+0x65e>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202ab0:	000b3783          	ld	a5,0(s6)
ffffffffc0202ab4:	4505                	li	a0,1
ffffffffc0202ab6:	6f9c                	ld	a5,24(a5)
ffffffffc0202ab8:	9782                	jalr	a5
ffffffffc0202aba:	8a2a                	mv	s4,a0

    struct Page *p1, *p2;
    p1 = alloc_page();
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc0202abc:	6088                	ld	a0,0(s1)
ffffffffc0202abe:	4681                	li	a3,0
ffffffffc0202ac0:	4601                	li	a2,0
ffffffffc0202ac2:	85d2                	mv	a1,s4
ffffffffc0202ac4:	a09ff0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc0202ac8:	2a0514e3          	bnez	a0,ffffffffc0203570 <pmm_init+0xc7a>

    pte_t *ptep;
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc0202acc:	6088                	ld	a0,0(s1)
ffffffffc0202ace:	4601                	li	a2,0
ffffffffc0202ad0:	4581                	li	a1,0
ffffffffc0202ad2:	ba6ff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
ffffffffc0202ad6:	2a050de3          	beqz	a0,ffffffffc0203590 <pmm_init+0xc9a>
    assert(pte2page(*ptep) == p1);
ffffffffc0202ada:	611c                	ld	a5,0(a0)
    if (!(pte & PTE_V))
ffffffffc0202adc:	0017f713          	andi	a4,a5,1
ffffffffc0202ae0:	2c0708e3          	beqz	a4,ffffffffc02035b0 <pmm_init+0xcba>
    if (PPN(pa) >= npage)
ffffffffc0202ae4:	00093703          	ld	a4,0(s2)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202ae8:	078a                	slli	a5,a5,0x2
ffffffffc0202aea:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202aec:	5ce7f263          	bgeu	a5,a4,ffffffffc02030b0 <pmm_init+0x7ba>
    return &pages[PPN(pa) - nbase];
ffffffffc0202af0:	000bb683          	ld	a3,0(s7)
ffffffffc0202af4:	fff80637          	lui	a2,0xfff80
ffffffffc0202af8:	97b2                	add	a5,a5,a2
ffffffffc0202afa:	079a                	slli	a5,a5,0x6
ffffffffc0202afc:	97b6                	add	a5,a5,a3
ffffffffc0202afe:	2afa1be3          	bne	s4,a5,ffffffffc02035b4 <pmm_init+0xcbe>
    assert(page_ref(p1) == 1);
ffffffffc0202b02:	000a2683          	lw	a3,0(s4) # 1000 <_binary_obj___user_faultread_out_size-0x8f40>
ffffffffc0202b06:	4785                	li	a5,1
ffffffffc0202b08:	10f69be3          	bne	a3,a5,ffffffffc020341e <pmm_init+0xb28>

    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc0202b0c:	6088                	ld	a0,0(s1)
ffffffffc0202b0e:	77fd                	lui	a5,0xfffff
ffffffffc0202b10:	6114                	ld	a3,0(a0)
ffffffffc0202b12:	068a                	slli	a3,a3,0x2
ffffffffc0202b14:	8efd                	and	a3,a3,a5
ffffffffc0202b16:	00c6d613          	srli	a2,a3,0xc
ffffffffc0202b1a:	12e672e3          	bgeu	a2,a4,ffffffffc020343e <pmm_init+0xb48>
ffffffffc0202b1e:	0009bc03          	ld	s8,0(s3)
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0202b22:	96e2                	add	a3,a3,s8
ffffffffc0202b24:	0006ba83          	ld	s5,0(a3)
ffffffffc0202b28:	0a8a                	slli	s5,s5,0x2
ffffffffc0202b2a:	00fafab3          	and	s5,s5,a5
ffffffffc0202b2e:	00cad793          	srli	a5,s5,0xc
ffffffffc0202b32:	12e7f2e3          	bgeu	a5,a4,ffffffffc0203456 <pmm_init+0xb60>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202b36:	4601                	li	a2,0
ffffffffc0202b38:	6585                	lui	a1,0x1
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0202b3a:	9ae2                	add	s5,s5,s8
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202b3c:	b3cff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0202b40:	0aa1                	addi	s5,s5,8
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202b42:	135517e3          	bne	a0,s5,ffffffffc0203470 <pmm_init+0xb7a>
ffffffffc0202b46:	100027f3          	csrr	a5,sstatus
ffffffffc0202b4a:	8b89                	andi	a5,a5,2
ffffffffc0202b4c:	3e079963          	bnez	a5,ffffffffc0202f3e <pmm_init+0x648>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202b50:	000b3783          	ld	a5,0(s6)
ffffffffc0202b54:	4505                	li	a0,1
ffffffffc0202b56:	6f9c                	ld	a5,24(a5)
ffffffffc0202b58:	9782                	jalr	a5
ffffffffc0202b5a:	8c2a                	mv	s8,a0

    p2 = alloc_page();
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc0202b5c:	6088                	ld	a0,0(s1)
ffffffffc0202b5e:	46d1                	li	a3,20
ffffffffc0202b60:	6605                	lui	a2,0x1
ffffffffc0202b62:	85e2                	mv	a1,s8
ffffffffc0202b64:	969ff0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc0202b68:	120514e3          	bnez	a0,ffffffffc0203490 <pmm_init+0xb9a>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0202b6c:	6088                	ld	a0,0(s1)
ffffffffc0202b6e:	4601                	li	a2,0
ffffffffc0202b70:	6585                	lui	a1,0x1
ffffffffc0202b72:	b06ff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
ffffffffc0202b76:	12050de3          	beqz	a0,ffffffffc02034b0 <pmm_init+0xbba>
    assert(*ptep & PTE_U);
ffffffffc0202b7a:	611c                	ld	a5,0(a0)
ffffffffc0202b7c:	0107f713          	andi	a4,a5,16
ffffffffc0202b80:	140708e3          	beqz	a4,ffffffffc02034d0 <pmm_init+0xbda>
    assert(*ptep & PTE_W);
ffffffffc0202b84:	8b91                	andi	a5,a5,4
ffffffffc0202b86:	160785e3          	beqz	a5,ffffffffc02034f0 <pmm_init+0xbfa>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc0202b8a:	6088                	ld	a0,0(s1)
ffffffffc0202b8c:	611c                	ld	a5,0(a0)
ffffffffc0202b8e:	8bc1                	andi	a5,a5,16
ffffffffc0202b90:	78078b63          	beqz	a5,ffffffffc0203326 <pmm_init+0xa30>
    assert(page_ref(p2) == 1);
ffffffffc0202b94:	000c2703          	lw	a4,0(s8)
ffffffffc0202b98:	4785                	li	a5,1
ffffffffc0202b9a:	7af71663          	bne	a4,a5,ffffffffc0203346 <pmm_init+0xa50>

    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc0202b9e:	4681                	li	a3,0
ffffffffc0202ba0:	6605                	lui	a2,0x1
ffffffffc0202ba2:	85d2                	mv	a1,s4
ffffffffc0202ba4:	929ff0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc0202ba8:	7a051f63          	bnez	a0,ffffffffc0203366 <pmm_init+0xa70>
    assert(page_ref(p1) == 2);
ffffffffc0202bac:	000a2703          	lw	a4,0(s4)
ffffffffc0202bb0:	4789                	li	a5,2
ffffffffc0202bb2:	7cf71a63          	bne	a4,a5,ffffffffc0203386 <pmm_init+0xa90>
    assert(page_ref(p2) == 0);
ffffffffc0202bb6:	000c2783          	lw	a5,0(s8)
ffffffffc0202bba:	7e079663          	bnez	a5,ffffffffc02033a6 <pmm_init+0xab0>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0202bbe:	6088                	ld	a0,0(s1)
ffffffffc0202bc0:	4601                	li	a2,0
ffffffffc0202bc2:	6585                	lui	a1,0x1
ffffffffc0202bc4:	ab4ff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
ffffffffc0202bc8:	7e050f63          	beqz	a0,ffffffffc02033c6 <pmm_init+0xad0>
    assert(pte2page(*ptep) == p1);
ffffffffc0202bcc:	6118                	ld	a4,0(a0)
    if (!(pte & PTE_V))
ffffffffc0202bce:	00177793          	andi	a5,a4,1
ffffffffc0202bd2:	1c078fe3          	beqz	a5,ffffffffc02035b0 <pmm_init+0xcba>
    if (PPN(pa) >= npage)
ffffffffc0202bd6:	00093683          	ld	a3,0(s2)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202bda:	00271793          	slli	a5,a4,0x2
ffffffffc0202bde:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202be0:	4cd7f863          	bgeu	a5,a3,ffffffffc02030b0 <pmm_init+0x7ba>
    return &pages[PPN(pa) - nbase];
ffffffffc0202be4:	000bb683          	ld	a3,0(s7)
ffffffffc0202be8:	fff80ab7          	lui	s5,0xfff80
ffffffffc0202bec:	97d6                	add	a5,a5,s5
ffffffffc0202bee:	079a                	slli	a5,a5,0x6
ffffffffc0202bf0:	97b6                	add	a5,a5,a3
ffffffffc0202bf2:	7efa1a63          	bne	s4,a5,ffffffffc02033e6 <pmm_init+0xaf0>
    assert((*ptep & PTE_U) == 0);
ffffffffc0202bf6:	8b41                	andi	a4,a4,16
ffffffffc0202bf8:	68071763          	bnez	a4,ffffffffc0203286 <pmm_init+0x990>

    page_remove(boot_pgdir_va, 0x0);
ffffffffc0202bfc:	6088                	ld	a0,0(s1)
ffffffffc0202bfe:	4581                	li	a1,0
ffffffffc0202c00:	c5bff0ef          	jal	ra,ffffffffc020285a <page_remove>
    assert(page_ref(p1) == 1);
ffffffffc0202c04:	000a2c83          	lw	s9,0(s4)
ffffffffc0202c08:	4785                	li	a5,1
ffffffffc0202c0a:	68fc9e63          	bne	s9,a5,ffffffffc02032a6 <pmm_init+0x9b0>
    assert(page_ref(p2) == 0);
ffffffffc0202c0e:	000c2783          	lw	a5,0(s8)
ffffffffc0202c12:	6a079a63          	bnez	a5,ffffffffc02032c6 <pmm_init+0x9d0>

    page_remove(boot_pgdir_va, PGSIZE);
ffffffffc0202c16:	6088                	ld	a0,0(s1)
ffffffffc0202c18:	6585                	lui	a1,0x1
ffffffffc0202c1a:	c41ff0ef          	jal	ra,ffffffffc020285a <page_remove>
    assert(page_ref(p1) == 0);
ffffffffc0202c1e:	000a2783          	lw	a5,0(s4)
ffffffffc0202c22:	6c079263          	bnez	a5,ffffffffc02032e6 <pmm_init+0x9f0>
    assert(page_ref(p2) == 0);
ffffffffc0202c26:	000c2783          	lw	a5,0(s8)
ffffffffc0202c2a:	60079263          	bnez	a5,ffffffffc020322e <pmm_init+0x938>

    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc0202c2e:	0004ba03          	ld	s4,0(s1)
    if (PPN(pa) >= npage)
ffffffffc0202c32:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c36:	000a3683          	ld	a3,0(s4)
ffffffffc0202c3a:	068a                	slli	a3,a3,0x2
ffffffffc0202c3c:	82b1                	srli	a3,a3,0xc
    if (PPN(pa) >= npage)
ffffffffc0202c3e:	46e6f963          	bgeu	a3,a4,ffffffffc02030b0 <pmm_init+0x7ba>
    return &pages[PPN(pa) - nbase];
ffffffffc0202c42:	000bb503          	ld	a0,0(s7)
ffffffffc0202c46:	96d6                	add	a3,a3,s5
ffffffffc0202c48:	069a                	slli	a3,a3,0x6
    return page->ref;
ffffffffc0202c4a:	00d507b3          	add	a5,a0,a3
ffffffffc0202c4e:	439c                	lw	a5,0(a5)
ffffffffc0202c50:	59979f63          	bne	a5,s9,ffffffffc02031ee <pmm_init+0x8f8>
    return page - pages + nbase;
ffffffffc0202c54:	8699                	srai	a3,a3,0x6
ffffffffc0202c56:	000805b7          	lui	a1,0x80
ffffffffc0202c5a:	96ae                	add	a3,a3,a1
    return KADDR(page2pa(page));
ffffffffc0202c5c:	00c69613          	slli	a2,a3,0xc
ffffffffc0202c60:	8231                	srli	a2,a2,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0202c62:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202c64:	7ae67163          	bgeu	a2,a4,ffffffffc0203406 <pmm_init+0xb10>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
    free_page(pde2page(pd0[0]));
ffffffffc0202c68:	0009b603          	ld	a2,0(s3)
ffffffffc0202c6c:	96b2                	add	a3,a3,a2
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c6e:	629c                	ld	a5,0(a3)
ffffffffc0202c70:	078a                	slli	a5,a5,0x2
ffffffffc0202c72:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202c74:	42e7fe63          	bgeu	a5,a4,ffffffffc02030b0 <pmm_init+0x7ba>
    return &pages[PPN(pa) - nbase];
ffffffffc0202c78:	8f8d                	sub	a5,a5,a1
ffffffffc0202c7a:	079a                	slli	a5,a5,0x6
ffffffffc0202c7c:	953e                	add	a0,a0,a5
ffffffffc0202c7e:	100027f3          	csrr	a5,sstatus
ffffffffc0202c82:	8b89                	andi	a5,a5,2
ffffffffc0202c84:	32079263          	bnez	a5,ffffffffc0202fa8 <pmm_init+0x6b2>
        pmm_manager->free_pages(base, n);
ffffffffc0202c88:	000b3783          	ld	a5,0(s6)
ffffffffc0202c8c:	4585                	li	a1,1
ffffffffc0202c8e:	739c                	ld	a5,32(a5)
ffffffffc0202c90:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c92:	000a3783          	ld	a5,0(s4)
    if (PPN(pa) >= npage)
ffffffffc0202c96:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c9a:	078a                	slli	a5,a5,0x2
ffffffffc0202c9c:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202c9e:	40e7f963          	bgeu	a5,a4,ffffffffc02030b0 <pmm_init+0x7ba>
    return &pages[PPN(pa) - nbase];
ffffffffc0202ca2:	000bb503          	ld	a0,0(s7)
ffffffffc0202ca6:	fff80737          	lui	a4,0xfff80
ffffffffc0202caa:	97ba                	add	a5,a5,a4
ffffffffc0202cac:	079a                	slli	a5,a5,0x6
ffffffffc0202cae:	953e                	add	a0,a0,a5
ffffffffc0202cb0:	100027f3          	csrr	a5,sstatus
ffffffffc0202cb4:	8b89                	andi	a5,a5,2
ffffffffc0202cb6:	2a079a63          	bnez	a5,ffffffffc0202f6a <pmm_init+0x674>
ffffffffc0202cba:	000b3783          	ld	a5,0(s6)
ffffffffc0202cbe:	4585                	li	a1,1
ffffffffc0202cc0:	739c                	ld	a5,32(a5)
ffffffffc0202cc2:	9782                	jalr	a5
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
ffffffffc0202cc4:	609c                	ld	a5,0(s1)
ffffffffc0202cc6:	0007b023          	sd	zero,0(a5) # fffffffffffff000 <end+0x3fd383e8>
    asm volatile("sfence.vma");
ffffffffc0202cca:	12000073          	sfence.vma
ffffffffc0202cce:	100027f3          	csrr	a5,sstatus
ffffffffc0202cd2:	8b89                	andi	a5,a5,2
ffffffffc0202cd4:	2c079063          	bnez	a5,ffffffffc0202f94 <pmm_init+0x69e>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202cd8:	000b3783          	ld	a5,0(s6)
ffffffffc0202cdc:	779c                	ld	a5,40(a5)
ffffffffc0202cde:	9782                	jalr	a5
ffffffffc0202ce0:	8a2a                	mv	s4,a0
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0202ce2:	63441263          	bne	s0,s4,ffffffffc0203306 <pmm_init+0xa10>

    cprintf("check_pgdir() succeeded!\n");
ffffffffc0202ce6:	00004517          	auipc	a0,0x4
ffffffffc0202cea:	2b250513          	addi	a0,a0,690 # ffffffffc0206f98 <default_pmm_manager+0x598>
ffffffffc0202cee:	caafd0ef          	jal	ra,ffffffffc0200198 <cprintf>
ffffffffc0202cf2:	100027f3          	csrr	a5,sstatus
ffffffffc0202cf6:	8b89                	andi	a5,a5,2
ffffffffc0202cf8:	2c079463          	bnez	a5,ffffffffc0202fc0 <pmm_init+0x6ca>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202cfc:	000b3783          	ld	a5,0(s6)
ffffffffc0202d00:	779c                	ld	a5,40(a5)
ffffffffc0202d02:	9782                	jalr	a5
ffffffffc0202d04:	8c2a                	mv	s8,a0
    pte_t *ptep;
    int i;

    nr_free_store = nr_free_pages();

    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202d06:	00093703          	ld	a4,0(s2)
ffffffffc0202d0a:	c0200437          	lui	s0,0xc0200
    {
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0202d0e:	7afd                	lui	s5,0xfffff
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202d10:	00c71793          	slli	a5,a4,0xc
ffffffffc0202d14:	6a05                	lui	s4,0x1
ffffffffc0202d16:	02f47c63          	bgeu	s0,a5,ffffffffc0202d4e <pmm_init+0x458>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0202d1a:	00c45793          	srli	a5,s0,0xc
ffffffffc0202d1e:	6088                	ld	a0,0(s1)
ffffffffc0202d20:	32e7fb63          	bgeu	a5,a4,ffffffffc0203056 <pmm_init+0x760>
ffffffffc0202d24:	0009b583          	ld	a1,0(s3)
ffffffffc0202d28:	4601                	li	a2,0
ffffffffc0202d2a:	95a2                	add	a1,a1,s0
ffffffffc0202d2c:	94cff0ef          	jal	ra,ffffffffc0201e78 <get_pte>
ffffffffc0202d30:	34050063          	beqz	a0,ffffffffc0203070 <pmm_init+0x77a>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0202d34:	611c                	ld	a5,0(a0)
ffffffffc0202d36:	078a                	slli	a5,a5,0x2
ffffffffc0202d38:	0157f7b3          	and	a5,a5,s5
ffffffffc0202d3c:	34879a63          	bne	a5,s0,ffffffffc0203090 <pmm_init+0x79a>
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202d40:	00093703          	ld	a4,0(s2)
ffffffffc0202d44:	9452                	add	s0,s0,s4
ffffffffc0202d46:	00c71793          	slli	a5,a4,0xc
ffffffffc0202d4a:	fcf468e3          	bltu	s0,a5,ffffffffc0202d1a <pmm_init+0x424>
    }

    assert(boot_pgdir_va[0] == 0);
ffffffffc0202d4e:	609c                	ld	a5,0(s1)
ffffffffc0202d50:	639c                	ld	a5,0(a5)
ffffffffc0202d52:	44079e63          	bnez	a5,ffffffffc02031ae <pmm_init+0x8b8>
ffffffffc0202d56:	100027f3          	csrr	a5,sstatus
ffffffffc0202d5a:	8b89                	andi	a5,a5,2
ffffffffc0202d5c:	26079c63          	bnez	a5,ffffffffc0202fd4 <pmm_init+0x6de>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202d60:	000b3783          	ld	a5,0(s6)
ffffffffc0202d64:	4505                	li	a0,1
ffffffffc0202d66:	6f9c                	ld	a5,24(a5)
ffffffffc0202d68:	9782                	jalr	a5
ffffffffc0202d6a:	8a2a                	mv	s4,a0

    struct Page *p;
    p = alloc_page();
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc0202d6c:	6088                	ld	a0,0(s1)
ffffffffc0202d6e:	4699                	li	a3,6
ffffffffc0202d70:	10000613          	li	a2,256
ffffffffc0202d74:	85d2                	mv	a1,s4
ffffffffc0202d76:	f56ff0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc0202d7a:	44051a63          	bnez	a0,ffffffffc02031ce <pmm_init+0x8d8>
    assert(page_ref(p) == 1);
ffffffffc0202d7e:	000a2703          	lw	a4,0(s4) # 1000 <_binary_obj___user_faultread_out_size-0x8f40>
ffffffffc0202d82:	4785                	li	a5,1
ffffffffc0202d84:	3af71563          	bne	a4,a5,ffffffffc020312e <pmm_init+0x838>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc0202d88:	6088                	ld	a0,0(s1)
ffffffffc0202d8a:	6405                	lui	s0,0x1
ffffffffc0202d8c:	4699                	li	a3,6
ffffffffc0202d8e:	10040613          	addi	a2,s0,256 # 1100 <_binary_obj___user_faultread_out_size-0x8e40>
ffffffffc0202d92:	85d2                	mv	a1,s4
ffffffffc0202d94:	f38ff0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc0202d98:	3a051b63          	bnez	a0,ffffffffc020314e <pmm_init+0x858>
    assert(page_ref(p) == 2);
ffffffffc0202d9c:	000a2703          	lw	a4,0(s4)
ffffffffc0202da0:	4789                	li	a5,2
ffffffffc0202da2:	3cf71663          	bne	a4,a5,ffffffffc020316e <pmm_init+0x878>

    const char *str = "ucore: Hello world!!";
    strcpy((void *)0x100, str);
ffffffffc0202da6:	00004597          	auipc	a1,0x4
ffffffffc0202daa:	33a58593          	addi	a1,a1,826 # ffffffffc02070e0 <default_pmm_manager+0x6e0>
ffffffffc0202dae:	10000513          	li	a0,256
ffffffffc0202db2:	6d5020ef          	jal	ra,ffffffffc0205c86 <strcpy>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc0202db6:	10040593          	addi	a1,s0,256
ffffffffc0202dba:	10000513          	li	a0,256
ffffffffc0202dbe:	6db020ef          	jal	ra,ffffffffc0205c98 <strcmp>
ffffffffc0202dc2:	3c051663          	bnez	a0,ffffffffc020318e <pmm_init+0x898>
    return page - pages + nbase;
ffffffffc0202dc6:	000bb683          	ld	a3,0(s7)
ffffffffc0202dca:	00080737          	lui	a4,0x80
    return KADDR(page2pa(page));
ffffffffc0202dce:	547d                	li	s0,-1
    return page - pages + nbase;
ffffffffc0202dd0:	40da06b3          	sub	a3,s4,a3
ffffffffc0202dd4:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0202dd6:	00093783          	ld	a5,0(s2)
    return page - pages + nbase;
ffffffffc0202dda:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0202ddc:	8031                	srli	s0,s0,0xc
ffffffffc0202dde:	0086f733          	and	a4,a3,s0
    return page2ppn(page) << PGSHIFT;
ffffffffc0202de2:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202de4:	62f77163          	bgeu	a4,a5,ffffffffc0203406 <pmm_init+0xb10>

    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0202de8:	0009b783          	ld	a5,0(s3)
    assert(strlen((const char *)0x100) == 0);
ffffffffc0202dec:	10000513          	li	a0,256
    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0202df0:	96be                	add	a3,a3,a5
ffffffffc0202df2:	10068023          	sb	zero,256(a3)
    assert(strlen((const char *)0x100) == 0);
ffffffffc0202df6:	65b020ef          	jal	ra,ffffffffc0205c50 <strlen>
ffffffffc0202dfa:	40051a63          	bnez	a0,ffffffffc020320e <pmm_init+0x918>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
ffffffffc0202dfe:	0004ba83          	ld	s5,0(s1)
    if (PPN(pa) >= npage)
ffffffffc0202e02:	00093783          	ld	a5,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202e06:	000ab683          	ld	a3,0(s5) # fffffffffffff000 <end+0x3fd383e8>
ffffffffc0202e0a:	068a                	slli	a3,a3,0x2
ffffffffc0202e0c:	82b1                	srli	a3,a3,0xc
    if (PPN(pa) >= npage)
ffffffffc0202e0e:	2af6f163          	bgeu	a3,a5,ffffffffc02030b0 <pmm_init+0x7ba>
    return KADDR(page2pa(page));
ffffffffc0202e12:	8c75                	and	s0,s0,a3
    return page2ppn(page) << PGSHIFT;
ffffffffc0202e14:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202e16:	5ef47863          	bgeu	s0,a5,ffffffffc0203406 <pmm_init+0xb10>
ffffffffc0202e1a:	0009b403          	ld	s0,0(s3)
ffffffffc0202e1e:	9436                	add	s0,s0,a3
ffffffffc0202e20:	100027f3          	csrr	a5,sstatus
ffffffffc0202e24:	8b89                	andi	a5,a5,2
ffffffffc0202e26:	1c079263          	bnez	a5,ffffffffc0202fea <pmm_init+0x6f4>
        pmm_manager->free_pages(base, n);
ffffffffc0202e2a:	000b3783          	ld	a5,0(s6)
ffffffffc0202e2e:	4585                	li	a1,1
ffffffffc0202e30:	8552                	mv	a0,s4
ffffffffc0202e32:	739c                	ld	a5,32(a5)
ffffffffc0202e34:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202e36:	601c                	ld	a5,0(s0)
    if (PPN(pa) >= npage)
ffffffffc0202e38:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202e3c:	078a                	slli	a5,a5,0x2
ffffffffc0202e3e:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202e40:	26e7f863          	bgeu	a5,a4,ffffffffc02030b0 <pmm_init+0x7ba>
    return &pages[PPN(pa) - nbase];
ffffffffc0202e44:	000bb503          	ld	a0,0(s7)
ffffffffc0202e48:	fff80737          	lui	a4,0xfff80
ffffffffc0202e4c:	97ba                	add	a5,a5,a4
ffffffffc0202e4e:	079a                	slli	a5,a5,0x6
ffffffffc0202e50:	953e                	add	a0,a0,a5
ffffffffc0202e52:	100027f3          	csrr	a5,sstatus
ffffffffc0202e56:	8b89                	andi	a5,a5,2
ffffffffc0202e58:	1e079363          	bnez	a5,ffffffffc020303e <pmm_init+0x748>
ffffffffc0202e5c:	000b3783          	ld	a5,0(s6)
ffffffffc0202e60:	4585                	li	a1,1
ffffffffc0202e62:	739c                	ld	a5,32(a5)
ffffffffc0202e64:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202e66:	000ab783          	ld	a5,0(s5)
    if (PPN(pa) >= npage)
ffffffffc0202e6a:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202e6e:	078a                	slli	a5,a5,0x2
ffffffffc0202e70:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202e72:	22e7ff63          	bgeu	a5,a4,ffffffffc02030b0 <pmm_init+0x7ba>
    return &pages[PPN(pa) - nbase];
ffffffffc0202e76:	000bb503          	ld	a0,0(s7)
ffffffffc0202e7a:	fff80737          	lui	a4,0xfff80
ffffffffc0202e7e:	97ba                	add	a5,a5,a4
ffffffffc0202e80:	079a                	slli	a5,a5,0x6
ffffffffc0202e82:	953e                	add	a0,a0,a5
ffffffffc0202e84:	100027f3          	csrr	a5,sstatus
ffffffffc0202e88:	8b89                	andi	a5,a5,2
ffffffffc0202e8a:	16079b63          	bnez	a5,ffffffffc0203000 <pmm_init+0x70a>
ffffffffc0202e8e:	000b3783          	ld	a5,0(s6)
ffffffffc0202e92:	4585                	li	a1,1
ffffffffc0202e94:	739c                	ld	a5,32(a5)
ffffffffc0202e96:	9782                	jalr	a5
    free_page(p);
    free_page(pde2page(pd0[0]));
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
ffffffffc0202e98:	609c                	ld	a5,0(s1)
ffffffffc0202e9a:	0007b023          	sd	zero,0(a5)
    asm volatile("sfence.vma");
ffffffffc0202e9e:	12000073          	sfence.vma
ffffffffc0202ea2:	100027f3          	csrr	a5,sstatus
ffffffffc0202ea6:	8b89                	andi	a5,a5,2
ffffffffc0202ea8:	18079163          	bnez	a5,ffffffffc020302a <pmm_init+0x734>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202eac:	000b3783          	ld	a5,0(s6)
ffffffffc0202eb0:	779c                	ld	a5,40(a5)
ffffffffc0202eb2:	9782                	jalr	a5
ffffffffc0202eb4:	842a                	mv	s0,a0
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0202eb6:	388c1c63          	bne	s8,s0,ffffffffc020324e <pmm_init+0x958>

    cprintf("check_boot_pgdir() succeeded!\n");
ffffffffc0202eba:	00004517          	auipc	a0,0x4
ffffffffc0202ebe:	29e50513          	addi	a0,a0,670 # ffffffffc0207158 <default_pmm_manager+0x758>
ffffffffc0202ec2:	ad6fd0ef          	jal	ra,ffffffffc0200198 <cprintf>
}
ffffffffc0202ec6:	7406                	ld	s0,96(sp)
ffffffffc0202ec8:	70a6                	ld	ra,104(sp)
ffffffffc0202eca:	64e6                	ld	s1,88(sp)
ffffffffc0202ecc:	6946                	ld	s2,80(sp)
ffffffffc0202ece:	69a6                	ld	s3,72(sp)
ffffffffc0202ed0:	6a06                	ld	s4,64(sp)
ffffffffc0202ed2:	7ae2                	ld	s5,56(sp)
ffffffffc0202ed4:	7b42                	ld	s6,48(sp)
ffffffffc0202ed6:	7ba2                	ld	s7,40(sp)
ffffffffc0202ed8:	7c02                	ld	s8,32(sp)
ffffffffc0202eda:	6ce2                	ld	s9,24(sp)
ffffffffc0202edc:	6165                	addi	sp,sp,112
    kmalloc_init();
ffffffffc0202ede:	ce5fe06f          	j	ffffffffc0201bc2 <kmalloc_init>
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0202ee2:	57f5                	li	a5,-3
ffffffffc0202ee4:	07fa                	slli	a5,a5,0x1e
ffffffffc0202ee6:	000c4997          	auipc	s3,0xc4
ffffffffc0202eea:	cfa98993          	addi	s3,s3,-774 # ffffffffc02c6be0 <va_pa_offset>
    npage = PPN(mem_end);
ffffffffc0202eee:	000c4917          	auipc	s2,0xc4
ffffffffc0202ef2:	cda90913          	addi	s2,s2,-806 # ffffffffc02c6bc8 <npage>
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0202ef6:	00f9b023          	sd	a5,0(s3)
    npage = PPN(mem_end);
ffffffffc0202efa:	000887b7          	lui	a5,0x88
ffffffffc0202efe:	00f93023          	sd	a5,0(s2)
ffffffffc0202f02:	6821                	lui	a6,0x8
ffffffffc0202f04:	b471                	j	ffffffffc0202990 <pmm_init+0x9a>
        intr_disable();
ffffffffc0202f06:	a69fd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202f0a:	000b3783          	ld	a5,0(s6)
ffffffffc0202f0e:	779c                	ld	a5,40(a5)
ffffffffc0202f10:	9782                	jalr	a5
ffffffffc0202f12:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202f14:	a55fd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202f18:	b69d                	j	ffffffffc0202a7e <pmm_init+0x188>
    if (PPN(pa) >= npage)
ffffffffc0202f1a:	00093603          	ld	a2,0(s2)
        free_pages = (free_end_pa - free_start_pa) / PGSIZE;
ffffffffc0202f1e:	8f95                	sub	a5,a5,a3
ffffffffc0202f20:	82b1                	srli	a3,a3,0xc
ffffffffc0202f22:	00c7d593          	srli	a1,a5,0xc
ffffffffc0202f26:	18c6f563          	bgeu	a3,a2,ffffffffc02030b0 <pmm_init+0x7ba>
    pmm_manager->init_memmap(base, n);
ffffffffc0202f2a:	000b3783          	ld	a5,0(s6)
    return &pages[PPN(pa) - nbase];
ffffffffc0202f2e:	fff80637          	lui	a2,0xfff80
ffffffffc0202f32:	96b2                	add	a3,a3,a2
ffffffffc0202f34:	6b90                	ld	a2,16(a5)
ffffffffc0202f36:	069a                	slli	a3,a3,0x6
ffffffffc0202f38:	9536                	add	a0,a0,a3
ffffffffc0202f3a:	9602                	jalr	a2
}
ffffffffc0202f3c:	bcc1                	j	ffffffffc0202a0c <pmm_init+0x116>
        intr_disable();
ffffffffc0202f3e:	a31fd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202f42:	000b3783          	ld	a5,0(s6)
ffffffffc0202f46:	4505                	li	a0,1
ffffffffc0202f48:	6f9c                	ld	a5,24(a5)
ffffffffc0202f4a:	9782                	jalr	a5
ffffffffc0202f4c:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0202f4e:	a1bfd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202f52:	b129                	j	ffffffffc0202b5c <pmm_init+0x266>
        intr_disable();
ffffffffc0202f54:	a1bfd0ef          	jal	ra,ffffffffc020096e <intr_disable>
ffffffffc0202f58:	000b3783          	ld	a5,0(s6)
ffffffffc0202f5c:	4505                	li	a0,1
ffffffffc0202f5e:	6f9c                	ld	a5,24(a5)
ffffffffc0202f60:	9782                	jalr	a5
ffffffffc0202f62:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202f64:	a05fd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202f68:	be91                	j	ffffffffc0202abc <pmm_init+0x1c6>
ffffffffc0202f6a:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202f6c:	a03fd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202f70:	000b3783          	ld	a5,0(s6)
ffffffffc0202f74:	6522                	ld	a0,8(sp)
ffffffffc0202f76:	4585                	li	a1,1
ffffffffc0202f78:	739c                	ld	a5,32(a5)
ffffffffc0202f7a:	9782                	jalr	a5
        intr_enable();
ffffffffc0202f7c:	9edfd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
    boot_pgdir_va[0] = 0;
ffffffffc0202f80:	609c                	ld	a5,0(s1)
ffffffffc0202f82:	0007b023          	sd	zero,0(a5) # 88000 <_binary_obj___user_matrix_out_size+0x7b8f0>
    asm volatile("sfence.vma");
ffffffffc0202f86:	12000073          	sfence.vma
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202f8a:	100027f3          	csrr	a5,sstatus
ffffffffc0202f8e:	8b89                	andi	a5,a5,2
ffffffffc0202f90:	d40784e3          	beqz	a5,ffffffffc0202cd8 <pmm_init+0x3e2>
        intr_disable();
ffffffffc0202f94:	9dbfd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202f98:	000b3783          	ld	a5,0(s6)
ffffffffc0202f9c:	779c                	ld	a5,40(a5)
ffffffffc0202f9e:	9782                	jalr	a5
ffffffffc0202fa0:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202fa2:	9c7fd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202fa6:	bb35                	j	ffffffffc0202ce2 <pmm_init+0x3ec>
ffffffffc0202fa8:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202faa:	9c5fd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202fae:	000b3783          	ld	a5,0(s6)
ffffffffc0202fb2:	6522                	ld	a0,8(sp)
ffffffffc0202fb4:	4585                	li	a1,1
ffffffffc0202fb6:	739c                	ld	a5,32(a5)
ffffffffc0202fb8:	9782                	jalr	a5
        intr_enable();
ffffffffc0202fba:	9affd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202fbe:	b9d1                	j	ffffffffc0202c92 <pmm_init+0x39c>
        intr_disable();
ffffffffc0202fc0:	9affd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202fc4:	000b3783          	ld	a5,0(s6)
ffffffffc0202fc8:	779c                	ld	a5,40(a5)
ffffffffc0202fca:	9782                	jalr	a5
ffffffffc0202fcc:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0202fce:	99bfd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202fd2:	bb15                	j	ffffffffc0202d06 <pmm_init+0x410>
        intr_disable();
ffffffffc0202fd4:	99bfd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202fd8:	000b3783          	ld	a5,0(s6)
ffffffffc0202fdc:	4505                	li	a0,1
ffffffffc0202fde:	6f9c                	ld	a5,24(a5)
ffffffffc0202fe0:	9782                	jalr	a5
ffffffffc0202fe2:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202fe4:	985fd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202fe8:	b351                	j	ffffffffc0202d6c <pmm_init+0x476>
        intr_disable();
ffffffffc0202fea:	985fd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202fee:	000b3783          	ld	a5,0(s6)
ffffffffc0202ff2:	4585                	li	a1,1
ffffffffc0202ff4:	8552                	mv	a0,s4
ffffffffc0202ff6:	739c                	ld	a5,32(a5)
ffffffffc0202ff8:	9782                	jalr	a5
        intr_enable();
ffffffffc0202ffa:	96ffd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0202ffe:	bd25                	j	ffffffffc0202e36 <pmm_init+0x540>
ffffffffc0203000:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0203002:	96dfd0ef          	jal	ra,ffffffffc020096e <intr_disable>
ffffffffc0203006:	000b3783          	ld	a5,0(s6)
ffffffffc020300a:	6522                	ld	a0,8(sp)
ffffffffc020300c:	4585                	li	a1,1
ffffffffc020300e:	739c                	ld	a5,32(a5)
ffffffffc0203010:	9782                	jalr	a5
        intr_enable();
ffffffffc0203012:	957fd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
    boot_pgdir_va[0] = 0;
ffffffffc0203016:	609c                	ld	a5,0(s1)
ffffffffc0203018:	0007b023          	sd	zero,0(a5)
ffffffffc020301c:	12000073          	sfence.vma
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203020:	100027f3          	csrr	a5,sstatus
ffffffffc0203024:	8b89                	andi	a5,a5,2
ffffffffc0203026:	e80783e3          	beqz	a5,ffffffffc0202eac <pmm_init+0x5b6>
        intr_disable();
ffffffffc020302a:	945fd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc020302e:	000b3783          	ld	a5,0(s6)
ffffffffc0203032:	779c                	ld	a5,40(a5)
ffffffffc0203034:	9782                	jalr	a5
ffffffffc0203036:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0203038:	931fd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc020303c:	bdad                	j	ffffffffc0202eb6 <pmm_init+0x5c0>
ffffffffc020303e:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0203040:	92ffd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0203044:	000b3783          	ld	a5,0(s6)
ffffffffc0203048:	6522                	ld	a0,8(sp)
ffffffffc020304a:	4585                	li	a1,1
ffffffffc020304c:	739c                	ld	a5,32(a5)
ffffffffc020304e:	9782                	jalr	a5
        intr_enable();
ffffffffc0203050:	919fd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0203054:	bd09                	j	ffffffffc0202e66 <pmm_init+0x570>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0203056:	86a2                	mv	a3,s0
ffffffffc0203058:	00004617          	auipc	a2,0x4
ffffffffc020305c:	9e060613          	addi	a2,a2,-1568 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0203060:	25700593          	li	a1,599
ffffffffc0203064:	00004517          	auipc	a0,0x4
ffffffffc0203068:	aec50513          	addi	a0,a0,-1300 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020306c:	be6fd0ef          	jal	ra,ffffffffc0200452 <__panic>
ffffffffc0203070:	00004697          	auipc	a3,0x4
ffffffffc0203074:	f4868693          	addi	a3,a3,-184 # ffffffffc0206fb8 <default_pmm_manager+0x5b8>
ffffffffc0203078:	00003617          	auipc	a2,0x3
ffffffffc020307c:	5d860613          	addi	a2,a2,1496 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203080:	25700593          	li	a1,599
ffffffffc0203084:	00004517          	auipc	a0,0x4
ffffffffc0203088:	acc50513          	addi	a0,a0,-1332 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020308c:	bc6fd0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0203090:	00004697          	auipc	a3,0x4
ffffffffc0203094:	f6868693          	addi	a3,a3,-152 # ffffffffc0206ff8 <default_pmm_manager+0x5f8>
ffffffffc0203098:	00003617          	auipc	a2,0x3
ffffffffc020309c:	5b860613          	addi	a2,a2,1464 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02030a0:	25800593          	li	a1,600
ffffffffc02030a4:	00004517          	auipc	a0,0x4
ffffffffc02030a8:	aac50513          	addi	a0,a0,-1364 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02030ac:	ba6fd0ef          	jal	ra,ffffffffc0200452 <__panic>
ffffffffc02030b0:	cd9fe0ef          	jal	ra,ffffffffc0201d88 <pa2page.part.0>
        panic("page_init: invalid page range");
ffffffffc02030b4:	00004617          	auipc	a2,0x4
ffffffffc02030b8:	b2c60613          	addi	a2,a2,-1236 # ffffffffc0206be0 <default_pmm_manager+0x1e0>
ffffffffc02030bc:	07b00593          	li	a1,123
ffffffffc02030c0:	00004517          	auipc	a0,0x4
ffffffffc02030c4:	a9050513          	addi	a0,a0,-1392 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02030c8:	b8afd0ef          	jal	ra,ffffffffc0200452 <__panic>
    pages_pa = PADDR((uintptr_t)pages);
ffffffffc02030cc:	86be                	mv	a3,a5
ffffffffc02030ce:	00004617          	auipc	a2,0x4
ffffffffc02030d2:	a1260613          	addi	a2,a2,-1518 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc02030d6:	07f00593          	li	a1,127
ffffffffc02030da:	00004517          	auipc	a0,0x4
ffffffffc02030de:	a7650513          	addi	a0,a0,-1418 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02030e2:	b70fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    pages_end_pa = PADDR((uintptr_t)pages + desc_count * sizeof(struct Page));
ffffffffc02030e6:	00004617          	auipc	a2,0x4
ffffffffc02030ea:	9fa60613          	addi	a2,a2,-1542 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc02030ee:	08000593          	li	a1,128
ffffffffc02030f2:	00004517          	auipc	a0,0x4
ffffffffc02030f6:	a5e50513          	addi	a0,a0,-1442 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02030fa:	b58fd0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("page_init: page descriptors do not fit");
ffffffffc02030fe:	00004617          	auipc	a2,0x4
ffffffffc0203102:	b0260613          	addi	a2,a2,-1278 # ffffffffc0206c00 <default_pmm_manager+0x200>
ffffffffc0203106:	08200593          	li	a1,130
ffffffffc020310a:	00004517          	auipc	a0,0x4
ffffffffc020310e:	a4650513          	addi	a0,a0,-1466 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203112:	b40fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc0203116:	00004617          	auipc	a2,0x4
ffffffffc020311a:	9ca60613          	addi	a2,a2,-1590 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc020311e:	0d600593          	li	a1,214
ffffffffc0203122:	00004517          	auipc	a0,0x4
ffffffffc0203126:	a2e50513          	addi	a0,a0,-1490 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020312a:	b28fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p) == 1);
ffffffffc020312e:	00004697          	auipc	a3,0x4
ffffffffc0203132:	f3a68693          	addi	a3,a3,-198 # ffffffffc0207068 <default_pmm_manager+0x668>
ffffffffc0203136:	00003617          	auipc	a2,0x3
ffffffffc020313a:	51a60613          	addi	a2,a2,1306 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020313e:	26000593          	li	a1,608
ffffffffc0203142:	00004517          	auipc	a0,0x4
ffffffffc0203146:	a0e50513          	addi	a0,a0,-1522 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020314a:	b08fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc020314e:	00004697          	auipc	a3,0x4
ffffffffc0203152:	f3268693          	addi	a3,a3,-206 # ffffffffc0207080 <default_pmm_manager+0x680>
ffffffffc0203156:	00003617          	auipc	a2,0x3
ffffffffc020315a:	4fa60613          	addi	a2,a2,1274 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020315e:	26100593          	li	a1,609
ffffffffc0203162:	00004517          	auipc	a0,0x4
ffffffffc0203166:	9ee50513          	addi	a0,a0,-1554 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020316a:	ae8fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p) == 2);
ffffffffc020316e:	00004697          	auipc	a3,0x4
ffffffffc0203172:	f5a68693          	addi	a3,a3,-166 # ffffffffc02070c8 <default_pmm_manager+0x6c8>
ffffffffc0203176:	00003617          	auipc	a2,0x3
ffffffffc020317a:	4da60613          	addi	a2,a2,1242 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020317e:	26200593          	li	a1,610
ffffffffc0203182:	00004517          	auipc	a0,0x4
ffffffffc0203186:	9ce50513          	addi	a0,a0,-1586 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020318a:	ac8fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc020318e:	00004697          	auipc	a3,0x4
ffffffffc0203192:	f6a68693          	addi	a3,a3,-150 # ffffffffc02070f8 <default_pmm_manager+0x6f8>
ffffffffc0203196:	00003617          	auipc	a2,0x3
ffffffffc020319a:	4ba60613          	addi	a2,a2,1210 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020319e:	26600593          	li	a1,614
ffffffffc02031a2:	00004517          	auipc	a0,0x4
ffffffffc02031a6:	9ae50513          	addi	a0,a0,-1618 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02031aa:	aa8fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(boot_pgdir_va[0] == 0);
ffffffffc02031ae:	00004697          	auipc	a3,0x4
ffffffffc02031b2:	e6268693          	addi	a3,a3,-414 # ffffffffc0207010 <default_pmm_manager+0x610>
ffffffffc02031b6:	00003617          	auipc	a2,0x3
ffffffffc02031ba:	49a60613          	addi	a2,a2,1178 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02031be:	25b00593          	li	a1,603
ffffffffc02031c2:	00004517          	auipc	a0,0x4
ffffffffc02031c6:	98e50513          	addi	a0,a0,-1650 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02031ca:	a88fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc02031ce:	00004697          	auipc	a3,0x4
ffffffffc02031d2:	e5a68693          	addi	a3,a3,-422 # ffffffffc0207028 <default_pmm_manager+0x628>
ffffffffc02031d6:	00003617          	auipc	a2,0x3
ffffffffc02031da:	47a60613          	addi	a2,a2,1146 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02031de:	25f00593          	li	a1,607
ffffffffc02031e2:	00004517          	auipc	a0,0x4
ffffffffc02031e6:	96e50513          	addi	a0,a0,-1682 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02031ea:	a68fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc02031ee:	00004697          	auipc	a3,0x4
ffffffffc02031f2:	d5268693          	addi	a3,a3,-686 # ffffffffc0206f40 <default_pmm_manager+0x540>
ffffffffc02031f6:	00003617          	auipc	a2,0x3
ffffffffc02031fa:	45a60613          	addi	a2,a2,1114 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02031fe:	24000593          	li	a1,576
ffffffffc0203202:	00004517          	auipc	a0,0x4
ffffffffc0203206:	94e50513          	addi	a0,a0,-1714 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020320a:	a48fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(strlen((const char *)0x100) == 0);
ffffffffc020320e:	00004697          	auipc	a3,0x4
ffffffffc0203212:	f2268693          	addi	a3,a3,-222 # ffffffffc0207130 <default_pmm_manager+0x730>
ffffffffc0203216:	00003617          	auipc	a2,0x3
ffffffffc020321a:	43a60613          	addi	a2,a2,1082 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020321e:	26900593          	li	a1,617
ffffffffc0203222:	00004517          	auipc	a0,0x4
ffffffffc0203226:	92e50513          	addi	a0,a0,-1746 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020322a:	a28fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p2) == 0);
ffffffffc020322e:	00004697          	auipc	a3,0x4
ffffffffc0203232:	cca68693          	addi	a3,a3,-822 # ffffffffc0206ef8 <default_pmm_manager+0x4f8>
ffffffffc0203236:	00003617          	auipc	a2,0x3
ffffffffc020323a:	41a60613          	addi	a2,a2,1050 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020323e:	23e00593          	li	a1,574
ffffffffc0203242:	00004517          	auipc	a0,0x4
ffffffffc0203246:	90e50513          	addi	a0,a0,-1778 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020324a:	a08fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc020324e:	00004697          	auipc	a3,0x4
ffffffffc0203252:	d2268693          	addi	a3,a3,-734 # ffffffffc0206f70 <default_pmm_manager+0x570>
ffffffffc0203256:	00003617          	auipc	a2,0x3
ffffffffc020325a:	3fa60613          	addi	a2,a2,1018 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020325e:	27200593          	li	a1,626
ffffffffc0203262:	00004517          	auipc	a0,0x4
ffffffffc0203266:	8ee50513          	addi	a0,a0,-1810 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020326a:	9e8fd0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("page_init: invalid memory range");
ffffffffc020326e:	00004617          	auipc	a2,0x4
ffffffffc0203272:	95260613          	addi	a2,a2,-1710 # ffffffffc0206bc0 <default_pmm_manager+0x1c0>
ffffffffc0203276:	07000593          	li	a1,112
ffffffffc020327a:	00004517          	auipc	a0,0x4
ffffffffc020327e:	8d650513          	addi	a0,a0,-1834 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203282:	9d0fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((*ptep & PTE_U) == 0);
ffffffffc0203286:	00004697          	auipc	a3,0x4
ffffffffc020328a:	c8a68693          	addi	a3,a3,-886 # ffffffffc0206f10 <default_pmm_manager+0x510>
ffffffffc020328e:	00003617          	auipc	a2,0x3
ffffffffc0203292:	3c260613          	addi	a2,a2,962 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203296:	23600593          	li	a1,566
ffffffffc020329a:	00004517          	auipc	a0,0x4
ffffffffc020329e:	8b650513          	addi	a0,a0,-1866 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02032a2:	9b0fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p1) == 1);
ffffffffc02032a6:	00004697          	auipc	a3,0x4
ffffffffc02032aa:	af268693          	addi	a3,a3,-1294 # ffffffffc0206d98 <default_pmm_manager+0x398>
ffffffffc02032ae:	00003617          	auipc	a2,0x3
ffffffffc02032b2:	3a260613          	addi	a2,a2,930 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02032b6:	23900593          	li	a1,569
ffffffffc02032ba:	00004517          	auipc	a0,0x4
ffffffffc02032be:	89650513          	addi	a0,a0,-1898 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02032c2:	990fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p2) == 0);
ffffffffc02032c6:	00004697          	auipc	a3,0x4
ffffffffc02032ca:	c3268693          	addi	a3,a3,-974 # ffffffffc0206ef8 <default_pmm_manager+0x4f8>
ffffffffc02032ce:	00003617          	auipc	a2,0x3
ffffffffc02032d2:	38260613          	addi	a2,a2,898 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02032d6:	23a00593          	li	a1,570
ffffffffc02032da:	00004517          	auipc	a0,0x4
ffffffffc02032de:	87650513          	addi	a0,a0,-1930 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02032e2:	970fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p1) == 0);
ffffffffc02032e6:	00004697          	auipc	a3,0x4
ffffffffc02032ea:	c4268693          	addi	a3,a3,-958 # ffffffffc0206f28 <default_pmm_manager+0x528>
ffffffffc02032ee:	00003617          	auipc	a2,0x3
ffffffffc02032f2:	36260613          	addi	a2,a2,866 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02032f6:	23d00593          	li	a1,573
ffffffffc02032fa:	00004517          	auipc	a0,0x4
ffffffffc02032fe:	85650513          	addi	a0,a0,-1962 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203302:	950fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc0203306:	00004697          	auipc	a3,0x4
ffffffffc020330a:	c6a68693          	addi	a3,a3,-918 # ffffffffc0206f70 <default_pmm_manager+0x570>
ffffffffc020330e:	00003617          	auipc	a2,0x3
ffffffffc0203312:	34260613          	addi	a2,a2,834 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203316:	24800593          	li	a1,584
ffffffffc020331a:	00004517          	auipc	a0,0x4
ffffffffc020331e:	83650513          	addi	a0,a0,-1994 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203322:	930fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc0203326:	00004697          	auipc	a3,0x4
ffffffffc020332a:	b5268693          	addi	a3,a3,-1198 # ffffffffc0206e78 <default_pmm_manager+0x478>
ffffffffc020332e:	00003617          	auipc	a2,0x3
ffffffffc0203332:	32260613          	addi	a2,a2,802 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203336:	22e00593          	li	a1,558
ffffffffc020333a:	00004517          	auipc	a0,0x4
ffffffffc020333e:	81650513          	addi	a0,a0,-2026 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203342:	910fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p2) == 1);
ffffffffc0203346:	00004697          	auipc	a3,0x4
ffffffffc020334a:	b5268693          	addi	a3,a3,-1198 # ffffffffc0206e98 <default_pmm_manager+0x498>
ffffffffc020334e:	00003617          	auipc	a2,0x3
ffffffffc0203352:	30260613          	addi	a2,a2,770 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203356:	22f00593          	li	a1,559
ffffffffc020335a:	00003517          	auipc	a0,0x3
ffffffffc020335e:	7f650513          	addi	a0,a0,2038 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203362:	8f0fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc0203366:	00004697          	auipc	a3,0x4
ffffffffc020336a:	b4a68693          	addi	a3,a3,-1206 # ffffffffc0206eb0 <default_pmm_manager+0x4b0>
ffffffffc020336e:	00003617          	auipc	a2,0x3
ffffffffc0203372:	2e260613          	addi	a2,a2,738 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203376:	23100593          	li	a1,561
ffffffffc020337a:	00003517          	auipc	a0,0x3
ffffffffc020337e:	7d650513          	addi	a0,a0,2006 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203382:	8d0fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p1) == 2);
ffffffffc0203386:	00004697          	auipc	a3,0x4
ffffffffc020338a:	b5a68693          	addi	a3,a3,-1190 # ffffffffc0206ee0 <default_pmm_manager+0x4e0>
ffffffffc020338e:	00003617          	auipc	a2,0x3
ffffffffc0203392:	2c260613          	addi	a2,a2,706 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203396:	23200593          	li	a1,562
ffffffffc020339a:	00003517          	auipc	a0,0x3
ffffffffc020339e:	7b650513          	addi	a0,a0,1974 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02033a2:	8b0fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p2) == 0);
ffffffffc02033a6:	00004697          	auipc	a3,0x4
ffffffffc02033aa:	b5268693          	addi	a3,a3,-1198 # ffffffffc0206ef8 <default_pmm_manager+0x4f8>
ffffffffc02033ae:	00003617          	auipc	a2,0x3
ffffffffc02033b2:	2a260613          	addi	a2,a2,674 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02033b6:	23300593          	li	a1,563
ffffffffc02033ba:	00003517          	auipc	a0,0x3
ffffffffc02033be:	79650513          	addi	a0,a0,1942 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02033c2:	890fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc02033c6:	00004697          	auipc	a3,0x4
ffffffffc02033ca:	a5a68693          	addi	a3,a3,-1446 # ffffffffc0206e20 <default_pmm_manager+0x420>
ffffffffc02033ce:	00003617          	auipc	a2,0x3
ffffffffc02033d2:	28260613          	addi	a2,a2,642 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02033d6:	23400593          	li	a1,564
ffffffffc02033da:	00003517          	auipc	a0,0x3
ffffffffc02033de:	77650513          	addi	a0,a0,1910 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02033e2:	870fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(pte2page(*ptep) == p1);
ffffffffc02033e6:	00004697          	auipc	a3,0x4
ffffffffc02033ea:	99a68693          	addi	a3,a3,-1638 # ffffffffc0206d80 <default_pmm_manager+0x380>
ffffffffc02033ee:	00003617          	auipc	a2,0x3
ffffffffc02033f2:	26260613          	addi	a2,a2,610 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02033f6:	23500593          	li	a1,565
ffffffffc02033fa:	00003517          	auipc	a0,0x3
ffffffffc02033fe:	75650513          	addi	a0,a0,1878 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203402:	850fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    return KADDR(page2pa(page));
ffffffffc0203406:	00003617          	auipc	a2,0x3
ffffffffc020340a:	63260613          	addi	a2,a2,1586 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc020340e:	07100593          	li	a1,113
ffffffffc0203412:	00003517          	auipc	a0,0x3
ffffffffc0203416:	64e50513          	addi	a0,a0,1614 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc020341a:	838fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_ref(p1) == 1);
ffffffffc020341e:	00004697          	auipc	a3,0x4
ffffffffc0203422:	97a68693          	addi	a3,a3,-1670 # ffffffffc0206d98 <default_pmm_manager+0x398>
ffffffffc0203426:	00003617          	auipc	a2,0x3
ffffffffc020342a:	22a60613          	addi	a2,a2,554 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020342e:	22300593          	li	a1,547
ffffffffc0203432:	00003517          	auipc	a0,0x3
ffffffffc0203436:	71e50513          	addi	a0,a0,1822 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020343a:	818fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc020343e:	00003617          	auipc	a2,0x3
ffffffffc0203442:	5fa60613          	addi	a2,a2,1530 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0203446:	22500593          	li	a1,549
ffffffffc020344a:	00003517          	auipc	a0,0x3
ffffffffc020344e:	70650513          	addi	a0,a0,1798 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc0203452:	800fd0ef          	jal	ra,ffffffffc0200452 <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0203456:	86d6                	mv	a3,s5
ffffffffc0203458:	00003617          	auipc	a2,0x3
ffffffffc020345c:	5e060613          	addi	a2,a2,1504 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0203460:	22600593          	li	a1,550
ffffffffc0203464:	00003517          	auipc	a0,0x3
ffffffffc0203468:	6ec50513          	addi	a0,a0,1772 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020346c:	fe7fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0203470:	00004697          	auipc	a3,0x4
ffffffffc0203474:	94068693          	addi	a3,a3,-1728 # ffffffffc0206db0 <default_pmm_manager+0x3b0>
ffffffffc0203478:	00003617          	auipc	a2,0x3
ffffffffc020347c:	1d860613          	addi	a2,a2,472 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203480:	22700593          	li	a1,551
ffffffffc0203484:	00003517          	auipc	a0,0x3
ffffffffc0203488:	6cc50513          	addi	a0,a0,1740 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020348c:	fc7fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc0203490:	00004697          	auipc	a3,0x4
ffffffffc0203494:	95068693          	addi	a3,a3,-1712 # ffffffffc0206de0 <default_pmm_manager+0x3e0>
ffffffffc0203498:	00003617          	auipc	a2,0x3
ffffffffc020349c:	1b860613          	addi	a2,a2,440 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02034a0:	22a00593          	li	a1,554
ffffffffc02034a4:	00003517          	auipc	a0,0x3
ffffffffc02034a8:	6ac50513          	addi	a0,a0,1708 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02034ac:	fa7fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc02034b0:	00004697          	auipc	a3,0x4
ffffffffc02034b4:	97068693          	addi	a3,a3,-1680 # ffffffffc0206e20 <default_pmm_manager+0x420>
ffffffffc02034b8:	00003617          	auipc	a2,0x3
ffffffffc02034bc:	19860613          	addi	a2,a2,408 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02034c0:	22b00593          	li	a1,555
ffffffffc02034c4:	00003517          	auipc	a0,0x3
ffffffffc02034c8:	68c50513          	addi	a0,a0,1676 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02034cc:	f87fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(*ptep & PTE_U);
ffffffffc02034d0:	00004697          	auipc	a3,0x4
ffffffffc02034d4:	98868693          	addi	a3,a3,-1656 # ffffffffc0206e58 <default_pmm_manager+0x458>
ffffffffc02034d8:	00003617          	auipc	a2,0x3
ffffffffc02034dc:	17860613          	addi	a2,a2,376 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02034e0:	22c00593          	li	a1,556
ffffffffc02034e4:	00003517          	auipc	a0,0x3
ffffffffc02034e8:	66c50513          	addi	a0,a0,1644 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02034ec:	f67fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(*ptep & PTE_W);
ffffffffc02034f0:	00004697          	auipc	a3,0x4
ffffffffc02034f4:	97868693          	addi	a3,a3,-1672 # ffffffffc0206e68 <default_pmm_manager+0x468>
ffffffffc02034f8:	00003617          	auipc	a2,0x3
ffffffffc02034fc:	15860613          	addi	a2,a2,344 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203500:	22d00593          	li	a1,557
ffffffffc0203504:	00003517          	auipc	a0,0x3
ffffffffc0203508:	64c50513          	addi	a0,a0,1612 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020350c:	f47fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(npage <= KERNTOP / PGSIZE);
ffffffffc0203510:	00003697          	auipc	a3,0x3
ffffffffc0203514:	78068693          	addi	a3,a3,1920 # ffffffffc0206c90 <default_pmm_manager+0x290>
ffffffffc0203518:	00003617          	auipc	a2,0x3
ffffffffc020351c:	13860613          	addi	a2,a2,312 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203520:	21800593          	li	a1,536
ffffffffc0203524:	00003517          	auipc	a0,0x3
ffffffffc0203528:	62c50513          	addi	a0,a0,1580 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020352c:	f27fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc0203530:	00003697          	auipc	a3,0x3
ffffffffc0203534:	78068693          	addi	a3,a3,1920 # ffffffffc0206cb0 <default_pmm_manager+0x2b0>
ffffffffc0203538:	00003617          	auipc	a2,0x3
ffffffffc020353c:	11860613          	addi	a2,a2,280 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203540:	21900593          	li	a1,537
ffffffffc0203544:	00003517          	auipc	a0,0x3
ffffffffc0203548:	60c50513          	addi	a0,a0,1548 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020354c:	f07fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc0203550:	00003697          	auipc	a3,0x3
ffffffffc0203554:	7a068693          	addi	a3,a3,1952 # ffffffffc0206cf0 <default_pmm_manager+0x2f0>
ffffffffc0203558:	00003617          	auipc	a2,0x3
ffffffffc020355c:	0f860613          	addi	a2,a2,248 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203560:	21a00593          	li	a1,538
ffffffffc0203564:	00003517          	auipc	a0,0x3
ffffffffc0203568:	5ec50513          	addi	a0,a0,1516 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020356c:	ee7fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc0203570:	00003697          	auipc	a3,0x3
ffffffffc0203574:	7b068693          	addi	a3,a3,1968 # ffffffffc0206d20 <default_pmm_manager+0x320>
ffffffffc0203578:	00003617          	auipc	a2,0x3
ffffffffc020357c:	0d860613          	addi	a2,a2,216 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203580:	21e00593          	li	a1,542
ffffffffc0203584:	00003517          	auipc	a0,0x3
ffffffffc0203588:	5cc50513          	addi	a0,a0,1484 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc020358c:	ec7fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc0203590:	00003697          	auipc	a3,0x3
ffffffffc0203594:	7c068693          	addi	a3,a3,1984 # ffffffffc0206d50 <default_pmm_manager+0x350>
ffffffffc0203598:	00003617          	auipc	a2,0x3
ffffffffc020359c:	0b860613          	addi	a2,a2,184 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02035a0:	22100593          	li	a1,545
ffffffffc02035a4:	00003517          	auipc	a0,0x3
ffffffffc02035a8:	5ac50513          	addi	a0,a0,1452 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02035ac:	ea7fc0ef          	jal	ra,ffffffffc0200452 <__panic>
ffffffffc02035b0:	ff4fe0ef          	jal	ra,ffffffffc0201da4 <pte2page.part.0>
    assert(pte2page(*ptep) == p1);
ffffffffc02035b4:	00003697          	auipc	a3,0x3
ffffffffc02035b8:	7cc68693          	addi	a3,a3,1996 # ffffffffc0206d80 <default_pmm_manager+0x380>
ffffffffc02035bc:	00003617          	auipc	a2,0x3
ffffffffc02035c0:	09460613          	addi	a2,a2,148 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02035c4:	22200593          	li	a1,546
ffffffffc02035c8:	00003517          	auipc	a0,0x3
ffffffffc02035cc:	58850513          	addi	a0,a0,1416 # ffffffffc0206b50 <default_pmm_manager+0x150>
ffffffffc02035d0:	e83fc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc02035d4 <print_pgdir>:
    cprintf("pgdir root: 0x%016lx\n", boot_pgdir_pa);
ffffffffc02035d4:	000c3597          	auipc	a1,0xc3
ffffffffc02035d8:	5e45b583          	ld	a1,1508(a1) # ffffffffc02c6bb8 <boot_pgdir_pa>
ffffffffc02035dc:	00004517          	auipc	a0,0x4
ffffffffc02035e0:	b9c50513          	addi	a0,a0,-1124 # ffffffffc0207178 <default_pmm_manager+0x778>
ffffffffc02035e4:	bb5fc06f          	j	ffffffffc0200198 <cprintf>

ffffffffc02035e8 <check_vma_overlap.part.0>:
    return vma;
}

// check_vma_overlap - check if vma1 overlaps vma2 ?
static inline void
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc02035e8:	1141                	addi	sp,sp,-16
{
    assert(prev->vm_start < prev->vm_end);
    assert(prev->vm_end <= next->vm_start);
    assert(next->vm_start < next->vm_end);
ffffffffc02035ea:	00004697          	auipc	a3,0x4
ffffffffc02035ee:	ba668693          	addi	a3,a3,-1114 # ffffffffc0207190 <default_pmm_manager+0x790>
ffffffffc02035f2:	00003617          	auipc	a2,0x3
ffffffffc02035f6:	05e60613          	addi	a2,a2,94 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02035fa:	07400593          	li	a1,116
ffffffffc02035fe:	00004517          	auipc	a0,0x4
ffffffffc0203602:	bb250513          	addi	a0,a0,-1102 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc0203606:	e406                	sd	ra,8(sp)
    assert(next->vm_start < next->vm_end);
ffffffffc0203608:	e4bfc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc020360c <mm_create>:
{
ffffffffc020360c:	1141                	addi	sp,sp,-16
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc020360e:	04000513          	li	a0,64
{
ffffffffc0203612:	e406                	sd	ra,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203614:	dcefe0ef          	jal	ra,ffffffffc0201be2 <kmalloc>
    if (mm != NULL)
ffffffffc0203618:	cd19                	beqz	a0,ffffffffc0203636 <mm_create+0x2a>
    elm->prev = elm->next = elm;
ffffffffc020361a:	e508                	sd	a0,8(a0)
ffffffffc020361c:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc020361e:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc0203622:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc0203626:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc020362a:	02053423          	sd	zero,40(a0)
}

static inline void
set_mm_count(struct mm_struct *mm, int val)
{
    mm->mm_count = val;
ffffffffc020362e:	02052823          	sw	zero,48(a0)
typedef volatile bool lock_t;

static inline void
lock_init(lock_t *lock)
{
    *lock = 0;
ffffffffc0203632:	02053c23          	sd	zero,56(a0)
}
ffffffffc0203636:	60a2                	ld	ra,8(sp)
ffffffffc0203638:	0141                	addi	sp,sp,16
ffffffffc020363a:	8082                	ret

ffffffffc020363c <find_vma>:
{
ffffffffc020363c:	86aa                	mv	a3,a0
    if (mm != NULL)
ffffffffc020363e:	c505                	beqz	a0,ffffffffc0203666 <find_vma+0x2a>
        vma = mm->mmap_cache;
ffffffffc0203640:	6908                	ld	a0,16(a0)
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc0203642:	c501                	beqz	a0,ffffffffc020364a <find_vma+0xe>
ffffffffc0203644:	651c                	ld	a5,8(a0)
ffffffffc0203646:	02f5f263          	bgeu	a1,a5,ffffffffc020366a <find_vma+0x2e>
    return listelm->next;
ffffffffc020364a:	669c                	ld	a5,8(a3)
            while ((le = list_next(le)) != list)
ffffffffc020364c:	00f68d63          	beq	a3,a5,ffffffffc0203666 <find_vma+0x2a>
                if (vma->vm_start <= addr && addr < vma->vm_end)
ffffffffc0203650:	fe87b703          	ld	a4,-24(a5)
ffffffffc0203654:	00e5e663          	bltu	a1,a4,ffffffffc0203660 <find_vma+0x24>
ffffffffc0203658:	ff07b703          	ld	a4,-16(a5)
ffffffffc020365c:	00e5ec63          	bltu	a1,a4,ffffffffc0203674 <find_vma+0x38>
ffffffffc0203660:	679c                	ld	a5,8(a5)
            while ((le = list_next(le)) != list)
ffffffffc0203662:	fef697e3          	bne	a3,a5,ffffffffc0203650 <find_vma+0x14>
    struct vma_struct *vma = NULL;
ffffffffc0203666:	4501                	li	a0,0
}
ffffffffc0203668:	8082                	ret
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc020366a:	691c                	ld	a5,16(a0)
ffffffffc020366c:	fcf5ffe3          	bgeu	a1,a5,ffffffffc020364a <find_vma+0xe>
            mm->mmap_cache = vma;
ffffffffc0203670:	ea88                	sd	a0,16(a3)
ffffffffc0203672:	8082                	ret
                vma = le2vma(le, list_link);
ffffffffc0203674:	fe078513          	addi	a0,a5,-32
            mm->mmap_cache = vma;
ffffffffc0203678:	ea88                	sd	a0,16(a3)
ffffffffc020367a:	8082                	ret

ffffffffc020367c <insert_vma_struct>:
}

// insert_vma_struct -insert vma in mm's list link
void insert_vma_struct(struct mm_struct *mm, struct vma_struct *vma)
{
    assert(vma->vm_start < vma->vm_end);
ffffffffc020367c:	6590                	ld	a2,8(a1)
ffffffffc020367e:	0105b803          	ld	a6,16(a1)
{
ffffffffc0203682:	1141                	addi	sp,sp,-16
ffffffffc0203684:	e406                	sd	ra,8(sp)
ffffffffc0203686:	87aa                	mv	a5,a0
    assert(vma->vm_start < vma->vm_end);
ffffffffc0203688:	01066763          	bltu	a2,a6,ffffffffc0203696 <insert_vma_struct+0x1a>
ffffffffc020368c:	a085                	j	ffffffffc02036ec <insert_vma_struct+0x70>

    list_entry_t *le = list;
    while ((le = list_next(le)) != list)
    {
        struct vma_struct *mmap_prev = le2vma(le, list_link);
        if (mmap_prev->vm_start > vma->vm_start)
ffffffffc020368e:	fe87b703          	ld	a4,-24(a5)
ffffffffc0203692:	04e66863          	bltu	a2,a4,ffffffffc02036e2 <insert_vma_struct+0x66>
ffffffffc0203696:	86be                	mv	a3,a5
ffffffffc0203698:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != list)
ffffffffc020369a:	fef51ae3          	bne	a0,a5,ffffffffc020368e <insert_vma_struct+0x12>
    }

    le_next = list_next(le_prev);

    /* check overlap */
    if (le_prev != list)
ffffffffc020369e:	02a68463          	beq	a3,a0,ffffffffc02036c6 <insert_vma_struct+0x4a>
    {
        check_vma_overlap(le2vma(le_prev, list_link), vma);
ffffffffc02036a2:	ff06b703          	ld	a4,-16(a3)
    assert(prev->vm_start < prev->vm_end);
ffffffffc02036a6:	fe86b883          	ld	a7,-24(a3)
ffffffffc02036aa:	08e8f163          	bgeu	a7,a4,ffffffffc020372c <insert_vma_struct+0xb0>
    assert(prev->vm_end <= next->vm_start);
ffffffffc02036ae:	04e66f63          	bltu	a2,a4,ffffffffc020370c <insert_vma_struct+0x90>
    }
    if (le_next != list)
ffffffffc02036b2:	00f50a63          	beq	a0,a5,ffffffffc02036c6 <insert_vma_struct+0x4a>
        if (mmap_prev->vm_start > vma->vm_start)
ffffffffc02036b6:	fe87b703          	ld	a4,-24(a5)
    assert(prev->vm_end <= next->vm_start);
ffffffffc02036ba:	05076963          	bltu	a4,a6,ffffffffc020370c <insert_vma_struct+0x90>
    assert(next->vm_start < next->vm_end);
ffffffffc02036be:	ff07b603          	ld	a2,-16(a5)
ffffffffc02036c2:	02c77363          	bgeu	a4,a2,ffffffffc02036e8 <insert_vma_struct+0x6c>
    }

    vma->vm_mm = mm;
    list_add_after(le_prev, &(vma->list_link));

    mm->map_count++;
ffffffffc02036c6:	5118                	lw	a4,32(a0)
    vma->vm_mm = mm;
ffffffffc02036c8:	e188                	sd	a0,0(a1)
    list_add_after(le_prev, &(vma->list_link));
ffffffffc02036ca:	02058613          	addi	a2,a1,32
    prev->next = next->prev = elm;
ffffffffc02036ce:	e390                	sd	a2,0(a5)
ffffffffc02036d0:	e690                	sd	a2,8(a3)
}
ffffffffc02036d2:	60a2                	ld	ra,8(sp)
    elm->next = next;
ffffffffc02036d4:	f59c                	sd	a5,40(a1)
    elm->prev = prev;
ffffffffc02036d6:	f194                	sd	a3,32(a1)
    mm->map_count++;
ffffffffc02036d8:	0017079b          	addiw	a5,a4,1
ffffffffc02036dc:	d11c                	sw	a5,32(a0)
}
ffffffffc02036de:	0141                	addi	sp,sp,16
ffffffffc02036e0:	8082                	ret
    if (le_prev != list)
ffffffffc02036e2:	fca690e3          	bne	a3,a0,ffffffffc02036a2 <insert_vma_struct+0x26>
ffffffffc02036e6:	bfd1                	j	ffffffffc02036ba <insert_vma_struct+0x3e>
ffffffffc02036e8:	f01ff0ef          	jal	ra,ffffffffc02035e8 <check_vma_overlap.part.0>
    assert(vma->vm_start < vma->vm_end);
ffffffffc02036ec:	00004697          	auipc	a3,0x4
ffffffffc02036f0:	ad468693          	addi	a3,a3,-1324 # ffffffffc02071c0 <default_pmm_manager+0x7c0>
ffffffffc02036f4:	00003617          	auipc	a2,0x3
ffffffffc02036f8:	f5c60613          	addi	a2,a2,-164 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02036fc:	07a00593          	li	a1,122
ffffffffc0203700:	00004517          	auipc	a0,0x4
ffffffffc0203704:	ab050513          	addi	a0,a0,-1360 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203708:	d4bfc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(prev->vm_end <= next->vm_start);
ffffffffc020370c:	00004697          	auipc	a3,0x4
ffffffffc0203710:	af468693          	addi	a3,a3,-1292 # ffffffffc0207200 <default_pmm_manager+0x800>
ffffffffc0203714:	00003617          	auipc	a2,0x3
ffffffffc0203718:	f3c60613          	addi	a2,a2,-196 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020371c:	07300593          	li	a1,115
ffffffffc0203720:	00004517          	auipc	a0,0x4
ffffffffc0203724:	a9050513          	addi	a0,a0,-1392 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203728:	d2bfc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(prev->vm_start < prev->vm_end);
ffffffffc020372c:	00004697          	auipc	a3,0x4
ffffffffc0203730:	ab468693          	addi	a3,a3,-1356 # ffffffffc02071e0 <default_pmm_manager+0x7e0>
ffffffffc0203734:	00003617          	auipc	a2,0x3
ffffffffc0203738:	f1c60613          	addi	a2,a2,-228 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020373c:	07200593          	li	a1,114
ffffffffc0203740:	00004517          	auipc	a0,0x4
ffffffffc0203744:	a7050513          	addi	a0,a0,-1424 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203748:	d0bfc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc020374c <mm_destroy>:

// mm_destroy - free mm and mm internal fields
void mm_destroy(struct mm_struct *mm)
{
    assert(mm_count(mm) == 0);
ffffffffc020374c:	591c                	lw	a5,48(a0)
{
ffffffffc020374e:	1141                	addi	sp,sp,-16
ffffffffc0203750:	e406                	sd	ra,8(sp)
ffffffffc0203752:	e022                	sd	s0,0(sp)
    assert(mm_count(mm) == 0);
ffffffffc0203754:	e78d                	bnez	a5,ffffffffc020377e <mm_destroy+0x32>
ffffffffc0203756:	842a                	mv	s0,a0
    return listelm->next;
ffffffffc0203758:	6508                	ld	a0,8(a0)

    list_entry_t *list = &(mm->mmap_list), *le;
    while ((le = list_next(list)) != list)
ffffffffc020375a:	00a40c63          	beq	s0,a0,ffffffffc0203772 <mm_destroy+0x26>
    __list_del(listelm->prev, listelm->next);
ffffffffc020375e:	6118                	ld	a4,0(a0)
ffffffffc0203760:	651c                	ld	a5,8(a0)
    {
        list_del(le);
        kfree(le2vma(le, list_link)); // kfree vma
ffffffffc0203762:	1501                	addi	a0,a0,-32
    prev->next = next;
ffffffffc0203764:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc0203766:	e398                	sd	a4,0(a5)
ffffffffc0203768:	d2afe0ef          	jal	ra,ffffffffc0201c92 <kfree>
    return listelm->next;
ffffffffc020376c:	6408                	ld	a0,8(s0)
    while ((le = list_next(list)) != list)
ffffffffc020376e:	fea418e3          	bne	s0,a0,ffffffffc020375e <mm_destroy+0x12>
    }
    kfree(mm); // kfree mm
ffffffffc0203772:	8522                	mv	a0,s0
    mm = NULL;
}
ffffffffc0203774:	6402                	ld	s0,0(sp)
ffffffffc0203776:	60a2                	ld	ra,8(sp)
ffffffffc0203778:	0141                	addi	sp,sp,16
    kfree(mm); // kfree mm
ffffffffc020377a:	d18fe06f          	j	ffffffffc0201c92 <kfree>
    assert(mm_count(mm) == 0);
ffffffffc020377e:	00004697          	auipc	a3,0x4
ffffffffc0203782:	aa268693          	addi	a3,a3,-1374 # ffffffffc0207220 <default_pmm_manager+0x820>
ffffffffc0203786:	00003617          	auipc	a2,0x3
ffffffffc020378a:	eca60613          	addi	a2,a2,-310 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020378e:	09e00593          	li	a1,158
ffffffffc0203792:	00004517          	auipc	a0,0x4
ffffffffc0203796:	a1e50513          	addi	a0,a0,-1506 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc020379a:	cb9fc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc020379e <mm_map>:

int mm_map(struct mm_struct *mm, uintptr_t addr, size_t len, uint32_t vm_flags,
           struct vma_struct **vma_store)
{
ffffffffc020379e:	7139                	addi	sp,sp,-64
ffffffffc02037a0:	f822                	sd	s0,48(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc02037a2:	6405                	lui	s0,0x1
ffffffffc02037a4:	147d                	addi	s0,s0,-1
ffffffffc02037a6:	77fd                	lui	a5,0xfffff
ffffffffc02037a8:	9622                	add	a2,a2,s0
ffffffffc02037aa:	962e                	add	a2,a2,a1
{
ffffffffc02037ac:	f426                	sd	s1,40(sp)
ffffffffc02037ae:	fc06                	sd	ra,56(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc02037b0:	00f5f4b3          	and	s1,a1,a5
{
ffffffffc02037b4:	f04a                	sd	s2,32(sp)
ffffffffc02037b6:	ec4e                	sd	s3,24(sp)
ffffffffc02037b8:	e852                	sd	s4,16(sp)
ffffffffc02037ba:	e456                	sd	s5,8(sp)
    if (!USER_ACCESS(start, end))
ffffffffc02037bc:	002005b7          	lui	a1,0x200
ffffffffc02037c0:	00f67433          	and	s0,a2,a5
ffffffffc02037c4:	06b4e363          	bltu	s1,a1,ffffffffc020382a <mm_map+0x8c>
ffffffffc02037c8:	0684f163          	bgeu	s1,s0,ffffffffc020382a <mm_map+0x8c>
ffffffffc02037cc:	4785                	li	a5,1
ffffffffc02037ce:	07fe                	slli	a5,a5,0x1f
ffffffffc02037d0:	0487ed63          	bltu	a5,s0,ffffffffc020382a <mm_map+0x8c>
ffffffffc02037d4:	89aa                	mv	s3,a0
    {
        return -E_INVAL;
    }

    assert(mm != NULL);
ffffffffc02037d6:	cd21                	beqz	a0,ffffffffc020382e <mm_map+0x90>

    int ret = -E_INVAL;

    struct vma_struct *vma;
    if ((vma = find_vma(mm, start)) != NULL && end > vma->vm_start)
ffffffffc02037d8:	85a6                	mv	a1,s1
ffffffffc02037da:	8ab6                	mv	s5,a3
ffffffffc02037dc:	8a3a                	mv	s4,a4
ffffffffc02037de:	e5fff0ef          	jal	ra,ffffffffc020363c <find_vma>
ffffffffc02037e2:	c501                	beqz	a0,ffffffffc02037ea <mm_map+0x4c>
ffffffffc02037e4:	651c                	ld	a5,8(a0)
ffffffffc02037e6:	0487e263          	bltu	a5,s0,ffffffffc020382a <mm_map+0x8c>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02037ea:	03000513          	li	a0,48
ffffffffc02037ee:	bf4fe0ef          	jal	ra,ffffffffc0201be2 <kmalloc>
ffffffffc02037f2:	892a                	mv	s2,a0
    {
        goto out;
    }
    ret = -E_NO_MEM;
ffffffffc02037f4:	5571                	li	a0,-4
    if (vma != NULL)
ffffffffc02037f6:	02090163          	beqz	s2,ffffffffc0203818 <mm_map+0x7a>

    if ((vma = vma_create(start, end, vm_flags)) == NULL)
    {
        goto out;
    }
    insert_vma_struct(mm, vma);
ffffffffc02037fa:	854e                	mv	a0,s3
        vma->vm_start = vm_start;
ffffffffc02037fc:	00993423          	sd	s1,8(s2)
        vma->vm_end = vm_end;
ffffffffc0203800:	00893823          	sd	s0,16(s2)
        vma->vm_flags = vm_flags;
ffffffffc0203804:	01592c23          	sw	s5,24(s2)
    insert_vma_struct(mm, vma);
ffffffffc0203808:	85ca                	mv	a1,s2
ffffffffc020380a:	e73ff0ef          	jal	ra,ffffffffc020367c <insert_vma_struct>
    if (vma_store != NULL)
    {
        *vma_store = vma;
    }
    ret = 0;
ffffffffc020380e:	4501                	li	a0,0
    if (vma_store != NULL)
ffffffffc0203810:	000a0463          	beqz	s4,ffffffffc0203818 <mm_map+0x7a>
        *vma_store = vma;
ffffffffc0203814:	012a3023          	sd	s2,0(s4)

out:
    return ret;
}
ffffffffc0203818:	70e2                	ld	ra,56(sp)
ffffffffc020381a:	7442                	ld	s0,48(sp)
ffffffffc020381c:	74a2                	ld	s1,40(sp)
ffffffffc020381e:	7902                	ld	s2,32(sp)
ffffffffc0203820:	69e2                	ld	s3,24(sp)
ffffffffc0203822:	6a42                	ld	s4,16(sp)
ffffffffc0203824:	6aa2                	ld	s5,8(sp)
ffffffffc0203826:	6121                	addi	sp,sp,64
ffffffffc0203828:	8082                	ret
        return -E_INVAL;
ffffffffc020382a:	5575                	li	a0,-3
ffffffffc020382c:	b7f5                	j	ffffffffc0203818 <mm_map+0x7a>
    assert(mm != NULL);
ffffffffc020382e:	00004697          	auipc	a3,0x4
ffffffffc0203832:	a0a68693          	addi	a3,a3,-1526 # ffffffffc0207238 <default_pmm_manager+0x838>
ffffffffc0203836:	00003617          	auipc	a2,0x3
ffffffffc020383a:	e1a60613          	addi	a2,a2,-486 # ffffffffc0206650 <commands+0x6c8>
ffffffffc020383e:	0b300593          	li	a1,179
ffffffffc0203842:	00004517          	auipc	a0,0x4
ffffffffc0203846:	96e50513          	addi	a0,a0,-1682 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc020384a:	c09fc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc020384e <dup_mmap>:
 *   4. copy_range 复制该区间的页表项/物理页
 *   5. 任一步失败返回 -E_NO_MEM（由 copy_mm 统一清理）
 * 注意：这里 share=1，走共享物理页 + 写时复制路径
 */
int dup_mmap(struct mm_struct *to, struct mm_struct *from)
{
ffffffffc020384e:	715d                	addi	sp,sp,-80
ffffffffc0203850:	e486                	sd	ra,72(sp)
ffffffffc0203852:	e0a2                	sd	s0,64(sp)
ffffffffc0203854:	fc26                	sd	s1,56(sp)
ffffffffc0203856:	f84a                	sd	s2,48(sp)
ffffffffc0203858:	f44e                	sd	s3,40(sp)
ffffffffc020385a:	f052                	sd	s4,32(sp)
ffffffffc020385c:	ec56                	sd	s5,24(sp)
ffffffffc020385e:	e85a                	sd	s6,16(sp)
    assert(to != NULL && from != NULL);
ffffffffc0203860:	c959                	beqz	a0,ffffffffc02038f6 <dup_mmap+0xa8>
ffffffffc0203862:	84ae                	mv	s1,a1
ffffffffc0203864:	c9c9                	beqz	a1,ffffffffc02038f6 <dup_mmap+0xa8>
ffffffffc0203866:	892a                	mv	s2,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203868:	100027f3          	csrr	a5,sstatus
ffffffffc020386c:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc020386e:	4b01                	li	s6,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203870:	e7bd                	bnez	a5,ffffffffc02038de <dup_mmap+0x90>
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        list_entry_t *list = &(from->mmap_list), *le = list;
ffffffffc0203872:	8426                	mv	s0,s1
        while ((le = list_next(le)) != list)
ffffffffc0203874:	a02d                	j	ffffffffc020389e <dup_mmap+0x50>
            if (nvma == NULL)
            {
                local_intr_restore(intr_flag);
                return -E_NO_MEM;
            }
            insert_vma_struct(to, nvma);
ffffffffc0203876:	854a                	mv	a0,s2
        vma->vm_start = vm_start;
ffffffffc0203878:	0155b423          	sd	s5,8(a1) # 200008 <_binary_obj___user_matrix_out_size+0x1f38f8>
        vma->vm_end = vm_end;
ffffffffc020387c:	0145b823          	sd	s4,16(a1)
        vma->vm_flags = vm_flags;
ffffffffc0203880:	0135ac23          	sw	s3,24(a1)
            insert_vma_struct(to, nvma);
ffffffffc0203884:	df9ff0ef          	jal	ra,ffffffffc020367c <insert_vma_struct>
            if (copy_range(to->pgdir, from->pgdir,
ffffffffc0203888:	ff043683          	ld	a3,-16(s0) # ff0 <_binary_obj___user_faultread_out_size-0x8f50>
ffffffffc020388c:	fe843603          	ld	a2,-24(s0)
ffffffffc0203890:	6c8c                	ld	a1,24(s1)
ffffffffc0203892:	01893503          	ld	a0,24(s2)
ffffffffc0203896:	4705                	li	a4,1
ffffffffc0203898:	d29fe0ef          	jal	ra,ffffffffc02025c0 <copy_range>
ffffffffc020389c:	e105                	bnez	a0,ffffffffc02038bc <dup_mmap+0x6e>
ffffffffc020389e:	6400                	ld	s0,8(s0)
        while ((le = list_next(le)) != list)
ffffffffc02038a0:	04848363          	beq	s1,s0,ffffffffc02038e6 <dup_mmap+0x98>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02038a4:	03000513          	li	a0,48
            struct vma_struct *nvma = vma_create(vma->vm_start, vma->vm_end, vma->vm_flags);
ffffffffc02038a8:	fe843a83          	ld	s5,-24(s0)
ffffffffc02038ac:	ff043a03          	ld	s4,-16(s0)
ffffffffc02038b0:	ff842983          	lw	s3,-8(s0)
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02038b4:	b2efe0ef          	jal	ra,ffffffffc0201be2 <kmalloc>
ffffffffc02038b8:	85aa                	mv	a1,a0
    if (vma != NULL)
ffffffffc02038ba:	fd55                	bnez	a0,ffffffffc0203876 <dup_mmap+0x28>
                           vma->vm_start, vma->vm_end, 1) != 0)
            {
                local_intr_restore(intr_flag);
                return -E_NO_MEM;
ffffffffc02038bc:	5571                	li	a0,-4
    if (flag)
ffffffffc02038be:	000b1c63          	bnez	s6,ffffffffc02038d6 <dup_mmap+0x88>
            }
        }
    }
    local_intr_restore(intr_flag);
    return 0;
}
ffffffffc02038c2:	60a6                	ld	ra,72(sp)
ffffffffc02038c4:	6406                	ld	s0,64(sp)
ffffffffc02038c6:	74e2                	ld	s1,56(sp)
ffffffffc02038c8:	7942                	ld	s2,48(sp)
ffffffffc02038ca:	79a2                	ld	s3,40(sp)
ffffffffc02038cc:	7a02                	ld	s4,32(sp)
ffffffffc02038ce:	6ae2                	ld	s5,24(sp)
ffffffffc02038d0:	6b42                	ld	s6,16(sp)
ffffffffc02038d2:	6161                	addi	sp,sp,80
ffffffffc02038d4:	8082                	ret
        intr_enable();
ffffffffc02038d6:	892fd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
                return -E_NO_MEM;
ffffffffc02038da:	5571                	li	a0,-4
ffffffffc02038dc:	b7dd                	j	ffffffffc02038c2 <dup_mmap+0x74>
        intr_disable();
ffffffffc02038de:	890fd0ef          	jal	ra,ffffffffc020096e <intr_disable>
        return 1;
ffffffffc02038e2:	4b05                	li	s6,1
ffffffffc02038e4:	b779                	j	ffffffffc0203872 <dup_mmap+0x24>
    return 0;
ffffffffc02038e6:	4501                	li	a0,0
    if (flag)
ffffffffc02038e8:	fc0b0de3          	beqz	s6,ffffffffc02038c2 <dup_mmap+0x74>
ffffffffc02038ec:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc02038ee:	87afd0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc02038f2:	6522                	ld	a0,8(sp)
ffffffffc02038f4:	b7f9                	j	ffffffffc02038c2 <dup_mmap+0x74>
    assert(to != NULL && from != NULL);
ffffffffc02038f6:	00004697          	auipc	a3,0x4
ffffffffc02038fa:	95268693          	addi	a3,a3,-1710 # ffffffffc0207248 <default_pmm_manager+0x848>
ffffffffc02038fe:	00003617          	auipc	a2,0x3
ffffffffc0203902:	d5260613          	addi	a2,a2,-686 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203906:	0da00593          	li	a1,218
ffffffffc020390a:	00004517          	auipc	a0,0x4
ffffffffc020390e:	8a650513          	addi	a0,a0,-1882 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203912:	b41fc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0203916 <do_pgfault>:

int
do_pgfault(struct mm_struct *mm, uint32_t error_code, uintptr_t addr)
{
    if (mm == NULL || error_code != CAUSE_STORE_PAGE_FAULT)
ffffffffc0203916:	10050363          	beqz	a0,ffffffffc0203a1c <do_pgfault+0x106>
ffffffffc020391a:	47bd                	li	a5,15
ffffffffc020391c:	10f59063          	bne	a1,a5,ffffffffc0203a1c <do_pgfault+0x106>
{
ffffffffc0203920:	715d                	addi	sp,sp,-80
ffffffffc0203922:	fc26                	sd	s1,56(sp)
ffffffffc0203924:	f84a                	sd	s2,48(sp)
        return -E_INVAL;

    uintptr_t la = ROUNDDOWN(addr, PGSIZE);
ffffffffc0203926:	74fd                	lui	s1,0xfffff
ffffffffc0203928:	892a                	mv	s2,a0
    pte_t *ptep = get_pte(mm->pgdir, la, 0);
ffffffffc020392a:	6d08                	ld	a0,24(a0)
    uintptr_t la = ROUNDDOWN(addr, PGSIZE);
ffffffffc020392c:	8cf1                	and	s1,s1,a2
    pte_t *ptep = get_pte(mm->pgdir, la, 0);
ffffffffc020392e:	85a6                	mv	a1,s1
ffffffffc0203930:	4601                	li	a2,0
{
ffffffffc0203932:	f44e                	sd	s3,40(sp)
ffffffffc0203934:	e486                	sd	ra,72(sp)
ffffffffc0203936:	e0a2                	sd	s0,64(sp)
ffffffffc0203938:	f052                	sd	s4,32(sp)
ffffffffc020393a:	ec56                	sd	s5,24(sp)
ffffffffc020393c:	e85a                	sd	s6,16(sp)
ffffffffc020393e:	e45e                	sd	s7,8(sp)
    pte_t *ptep = get_pte(mm->pgdir, la, 0);
ffffffffc0203940:	d38fe0ef          	jal	ra,ffffffffc0201e78 <get_pte>
ffffffffc0203944:	89aa                	mv	s3,a0
    if (ptep == NULL || !(*ptep & PTE_V) || !(*ptep & PTE_COW))
ffffffffc0203946:	c169                	beqz	a0,ffffffffc0203a08 <do_pgfault+0xf2>
ffffffffc0203948:	611c                	ld	a5,0(a0)
ffffffffc020394a:	10100713          	li	a4,257
ffffffffc020394e:	1017f693          	andi	a3,a5,257
ffffffffc0203952:	0ae69b63          	bne	a3,a4,ffffffffc0203a08 <do_pgfault+0xf2>
    if (!(pte & PTE_V))
ffffffffc0203956:	0017f713          	andi	a4,a5,1
ffffffffc020395a:	10070863          	beqz	a4,ffffffffc0203a6a <do_pgfault+0x154>
    if (PPN(pa) >= npage)
ffffffffc020395e:	000c3b17          	auipc	s6,0xc3
ffffffffc0203962:	26ab0b13          	addi	s6,s6,618 # ffffffffc02c6bc8 <npage>
ffffffffc0203966:	000b3703          	ld	a4,0(s6)
    return pa2page(PTE_ADDR(pte));
ffffffffc020396a:	078a                	slli	a5,a5,0x2
ffffffffc020396c:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020396e:	0ce7f663          	bgeu	a5,a4,ffffffffc0203a3a <do_pgfault+0x124>
    return &pages[PPN(pa) - nbase];
ffffffffc0203972:	000c3b97          	auipc	s7,0xc3
ffffffffc0203976:	25eb8b93          	addi	s7,s7,606 # ffffffffc02c6bd0 <pages>
ffffffffc020397a:	000bb403          	ld	s0,0(s7)
ffffffffc020397e:	00005a97          	auipc	s5,0x5
ffffffffc0203982:	8baaba83          	ld	s5,-1862(s5) # ffffffffc0208238 <nbase>
ffffffffc0203986:	415787b3          	sub	a5,a5,s5
ffffffffc020398a:	079a                	slli	a5,a5,0x6
        return -E_INVAL;

    struct Page *old_page = pte2page(*ptep);
    struct Page *new_page = alloc_page();
ffffffffc020398c:	4505                	li	a0,1
ffffffffc020398e:	943e                	add	s0,s0,a5
ffffffffc0203990:	c30fe0ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0203994:	8a2a                	mv	s4,a0
    if (new_page == NULL)
ffffffffc0203996:	c93d                	beqz	a0,ffffffffc0203a0c <do_pgfault+0xf6>
    return page - pages + nbase;
ffffffffc0203998:	000bb683          	ld	a3,0(s7)
    return KADDR(page2pa(page));
ffffffffc020399c:	567d                	li	a2,-1
ffffffffc020399e:	000b3803          	ld	a6,0(s6)
    return page - pages + nbase;
ffffffffc02039a2:	40d50733          	sub	a4,a0,a3
ffffffffc02039a6:	8719                	srai	a4,a4,0x6
ffffffffc02039a8:	9756                	add	a4,a4,s5
    return KADDR(page2pa(page));
ffffffffc02039aa:	8231                	srli	a2,a2,0xc
ffffffffc02039ac:	00c777b3          	and	a5,a4,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc02039b0:	0732                	slli	a4,a4,0xc
    return KADDR(page2pa(page));
ffffffffc02039b2:	0707f763          	bgeu	a5,a6,ffffffffc0203a20 <do_pgfault+0x10a>
    return page - pages + nbase;
ffffffffc02039b6:	40d406b3          	sub	a3,s0,a3
ffffffffc02039ba:	8699                	srai	a3,a3,0x6
ffffffffc02039bc:	96d6                	add	a3,a3,s5
    return KADDR(page2pa(page));
ffffffffc02039be:	000c3597          	auipc	a1,0xc3
ffffffffc02039c2:	2225b583          	ld	a1,546(a1) # ffffffffc02c6be0 <va_pa_offset>
ffffffffc02039c6:	8e75                	and	a2,a2,a3
ffffffffc02039c8:	00b70533          	add	a0,a4,a1
    return page2ppn(page) << PGSHIFT;
ffffffffc02039cc:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02039ce:	09067263          	bgeu	a2,a6,ffffffffc0203a52 <do_pgfault+0x13c>
        return -E_NO_MEM;

    memcpy(page2kva(new_page), page2kva(old_page), PGSIZE);
ffffffffc02039d2:	95b6                	add	a1,a1,a3
ffffffffc02039d4:	6605                	lui	a2,0x1
ffffffffc02039d6:	32e020ef          	jal	ra,ffffffffc0205d04 <memcpy>
    uint32_t perm = (*ptep & PTE_USER) & ~(PTE_W | PTE_COW);
ffffffffc02039da:	0009b683          	ld	a3,0(s3)
    perm |= PTE_W;
    if (page_insert(mm->pgdir, new_page, la, perm) != 0)
ffffffffc02039de:	01893503          	ld	a0,24(s2)
ffffffffc02039e2:	8626                	mv	a2,s1
    uint32_t perm = (*ptep & PTE_USER) & ~(PTE_W | PTE_COW);
ffffffffc02039e4:	8aed                	andi	a3,a3,27
    if (page_insert(mm->pgdir, new_page, la, perm) != 0)
ffffffffc02039e6:	0046e693          	ori	a3,a3,4
ffffffffc02039ea:	85d2                	mv	a1,s4
ffffffffc02039ec:	ae1fe0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc02039f0:	e105                	bnez	a0,ffffffffc0203a10 <do_pgfault+0xfa>
    {
        free_page(new_page);
        return -E_NO_MEM;
    }
    return 0;
}
ffffffffc02039f2:	60a6                	ld	ra,72(sp)
ffffffffc02039f4:	6406                	ld	s0,64(sp)
ffffffffc02039f6:	74e2                	ld	s1,56(sp)
ffffffffc02039f8:	7942                	ld	s2,48(sp)
ffffffffc02039fa:	79a2                	ld	s3,40(sp)
ffffffffc02039fc:	7a02                	ld	s4,32(sp)
ffffffffc02039fe:	6ae2                	ld	s5,24(sp)
ffffffffc0203a00:	6b42                	ld	s6,16(sp)
ffffffffc0203a02:	6ba2                	ld	s7,8(sp)
ffffffffc0203a04:	6161                	addi	sp,sp,80
ffffffffc0203a06:	8082                	ret
        return -E_INVAL;
ffffffffc0203a08:	5575                	li	a0,-3
ffffffffc0203a0a:	b7e5                	j	ffffffffc02039f2 <do_pgfault+0xdc>
        return -E_NO_MEM;
ffffffffc0203a0c:	5571                	li	a0,-4
ffffffffc0203a0e:	b7d5                	j	ffffffffc02039f2 <do_pgfault+0xdc>
        free_page(new_page);
ffffffffc0203a10:	8552                	mv	a0,s4
ffffffffc0203a12:	4585                	li	a1,1
ffffffffc0203a14:	beafe0ef          	jal	ra,ffffffffc0201dfe <free_pages>
        return -E_NO_MEM;
ffffffffc0203a18:	5571                	li	a0,-4
ffffffffc0203a1a:	bfe1                	j	ffffffffc02039f2 <do_pgfault+0xdc>
        return -E_INVAL;
ffffffffc0203a1c:	5575                	li	a0,-3
}
ffffffffc0203a1e:	8082                	ret
ffffffffc0203a20:	86ba                	mv	a3,a4
ffffffffc0203a22:	00003617          	auipc	a2,0x3
ffffffffc0203a26:	01660613          	addi	a2,a2,22 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0203a2a:	07100593          	li	a1,113
ffffffffc0203a2e:	00003517          	auipc	a0,0x3
ffffffffc0203a32:	03250513          	addi	a0,a0,50 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0203a36:	a1dfc0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0203a3a:	00003617          	auipc	a2,0x3
ffffffffc0203a3e:	0ce60613          	addi	a2,a2,206 # ffffffffc0206b08 <default_pmm_manager+0x108>
ffffffffc0203a42:	06900593          	li	a1,105
ffffffffc0203a46:	00003517          	auipc	a0,0x3
ffffffffc0203a4a:	01a50513          	addi	a0,a0,26 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0203a4e:	a05fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    return KADDR(page2pa(page));
ffffffffc0203a52:	00003617          	auipc	a2,0x3
ffffffffc0203a56:	fe660613          	addi	a2,a2,-26 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc0203a5a:	07100593          	li	a1,113
ffffffffc0203a5e:	00003517          	auipc	a0,0x3
ffffffffc0203a62:	00250513          	addi	a0,a0,2 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0203a66:	9edfc0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("pte2page called with invalid pte");
ffffffffc0203a6a:	00003617          	auipc	a2,0x3
ffffffffc0203a6e:	0be60613          	addi	a2,a2,190 # ffffffffc0206b28 <default_pmm_manager+0x128>
ffffffffc0203a72:	07f00593          	li	a1,127
ffffffffc0203a76:	00003517          	auipc	a0,0x3
ffffffffc0203a7a:	fea50513          	addi	a0,a0,-22 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0203a7e:	9d5fc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0203a82 <exit_mmap>:

void exit_mmap(struct mm_struct *mm)
{
ffffffffc0203a82:	1101                	addi	sp,sp,-32
ffffffffc0203a84:	ec06                	sd	ra,24(sp)
ffffffffc0203a86:	e822                	sd	s0,16(sp)
ffffffffc0203a88:	e426                	sd	s1,8(sp)
ffffffffc0203a8a:	e04a                	sd	s2,0(sp)
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc0203a8c:	c531                	beqz	a0,ffffffffc0203ad8 <exit_mmap+0x56>
ffffffffc0203a8e:	591c                	lw	a5,48(a0)
ffffffffc0203a90:	84aa                	mv	s1,a0
ffffffffc0203a92:	e3b9                	bnez	a5,ffffffffc0203ad8 <exit_mmap+0x56>
ffffffffc0203a94:	6500                	ld	s0,8(a0)
    pde_t *pgdir = mm->pgdir;
ffffffffc0203a96:	01853903          	ld	s2,24(a0)
    list_entry_t *list = &(mm->mmap_list), *le = list;
    while ((le = list_next(le)) != list)
ffffffffc0203a9a:	02850663          	beq	a0,s0,ffffffffc0203ac6 <exit_mmap+0x44>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        unmap_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0203a9e:	ff043603          	ld	a2,-16(s0)
ffffffffc0203aa2:	fe843583          	ld	a1,-24(s0)
ffffffffc0203aa6:	854a                	mv	a0,s2
ffffffffc0203aa8:	e4cfe0ef          	jal	ra,ffffffffc02020f4 <unmap_range>
ffffffffc0203aac:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0203aae:	fe8498e3          	bne	s1,s0,ffffffffc0203a9e <exit_mmap+0x1c>
ffffffffc0203ab2:	6400                	ld	s0,8(s0)
    }
    while ((le = list_next(le)) != list)
ffffffffc0203ab4:	00848c63          	beq	s1,s0,ffffffffc0203acc <exit_mmap+0x4a>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        exit_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0203ab8:	ff043603          	ld	a2,-16(s0)
ffffffffc0203abc:	fe843583          	ld	a1,-24(s0)
ffffffffc0203ac0:	854a                	mv	a0,s2
ffffffffc0203ac2:	f78fe0ef          	jal	ra,ffffffffc020223a <exit_range>
ffffffffc0203ac6:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0203ac8:	fe8498e3          	bne	s1,s0,ffffffffc0203ab8 <exit_mmap+0x36>
    }
}
ffffffffc0203acc:	60e2                	ld	ra,24(sp)
ffffffffc0203ace:	6442                	ld	s0,16(sp)
ffffffffc0203ad0:	64a2                	ld	s1,8(sp)
ffffffffc0203ad2:	6902                	ld	s2,0(sp)
ffffffffc0203ad4:	6105                	addi	sp,sp,32
ffffffffc0203ad6:	8082                	ret
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc0203ad8:	00003697          	auipc	a3,0x3
ffffffffc0203adc:	79068693          	addi	a3,a3,1936 # ffffffffc0207268 <default_pmm_manager+0x868>
ffffffffc0203ae0:	00003617          	auipc	a2,0x3
ffffffffc0203ae4:	b7060613          	addi	a2,a2,-1168 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203ae8:	11200593          	li	a1,274
ffffffffc0203aec:	00003517          	auipc	a0,0x3
ffffffffc0203af0:	6c450513          	addi	a0,a0,1732 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203af4:	95ffc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0203af8 <vmm_init>:
}

// vmm_init - initialize virtual memory management
//          - now just call check_vmm to check correctness of vmm
void vmm_init(void)
{
ffffffffc0203af8:	7139                	addi	sp,sp,-64
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203afa:	04000513          	li	a0,64
{
ffffffffc0203afe:	fc06                	sd	ra,56(sp)
ffffffffc0203b00:	f822                	sd	s0,48(sp)
ffffffffc0203b02:	f426                	sd	s1,40(sp)
ffffffffc0203b04:	f04a                	sd	s2,32(sp)
ffffffffc0203b06:	ec4e                	sd	s3,24(sp)
ffffffffc0203b08:	e852                	sd	s4,16(sp)
ffffffffc0203b0a:	e456                	sd	s5,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203b0c:	8d6fe0ef          	jal	ra,ffffffffc0201be2 <kmalloc>
    if (mm != NULL)
ffffffffc0203b10:	2e050663          	beqz	a0,ffffffffc0203dfc <vmm_init+0x304>
ffffffffc0203b14:	84aa                	mv	s1,a0
    elm->prev = elm->next = elm;
ffffffffc0203b16:	e508                	sd	a0,8(a0)
ffffffffc0203b18:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc0203b1a:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc0203b1e:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc0203b22:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc0203b26:	02053423          	sd	zero,40(a0)
ffffffffc0203b2a:	02052823          	sw	zero,48(a0)
    *lock = 0;
ffffffffc0203b2e:	02053c23          	sd	zero,56(a0)
ffffffffc0203b32:	03200413          	li	s0,50
ffffffffc0203b36:	a811                	j	ffffffffc0203b4a <vmm_init+0x52>
        vma->vm_start = vm_start;
ffffffffc0203b38:	e500                	sd	s0,8(a0)
        vma->vm_end = vm_end;
ffffffffc0203b3a:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc0203b3c:	00052c23          	sw	zero,24(a0)
    assert(mm != NULL);

    int step1 = 10, step2 = step1 * 10;

    int i;
    for (i = step1; i >= 1; i--)
ffffffffc0203b40:	146d                	addi	s0,s0,-5
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc0203b42:	8526                	mv	a0,s1
ffffffffc0203b44:	b39ff0ef          	jal	ra,ffffffffc020367c <insert_vma_struct>
    for (i = step1; i >= 1; i--)
ffffffffc0203b48:	c80d                	beqz	s0,ffffffffc0203b7a <vmm_init+0x82>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203b4a:	03000513          	li	a0,48
ffffffffc0203b4e:	894fe0ef          	jal	ra,ffffffffc0201be2 <kmalloc>
ffffffffc0203b52:	85aa                	mv	a1,a0
ffffffffc0203b54:	00240793          	addi	a5,s0,2
    if (vma != NULL)
ffffffffc0203b58:	f165                	bnez	a0,ffffffffc0203b38 <vmm_init+0x40>
        assert(vma != NULL);
ffffffffc0203b5a:	00004697          	auipc	a3,0x4
ffffffffc0203b5e:	8a668693          	addi	a3,a3,-1882 # ffffffffc0207400 <default_pmm_manager+0xa00>
ffffffffc0203b62:	00003617          	auipc	a2,0x3
ffffffffc0203b66:	aee60613          	addi	a2,a2,-1298 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203b6a:	15600593          	li	a1,342
ffffffffc0203b6e:	00003517          	auipc	a0,0x3
ffffffffc0203b72:	64250513          	addi	a0,a0,1602 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203b76:	8ddfc0ef          	jal	ra,ffffffffc0200452 <__panic>
ffffffffc0203b7a:	03700413          	li	s0,55
    }

    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203b7e:	1f900913          	li	s2,505
ffffffffc0203b82:	a819                	j	ffffffffc0203b98 <vmm_init+0xa0>
        vma->vm_start = vm_start;
ffffffffc0203b84:	e500                	sd	s0,8(a0)
        vma->vm_end = vm_end;
ffffffffc0203b86:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc0203b88:	00052c23          	sw	zero,24(a0)
    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203b8c:	0415                	addi	s0,s0,5
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc0203b8e:	8526                	mv	a0,s1
ffffffffc0203b90:	aedff0ef          	jal	ra,ffffffffc020367c <insert_vma_struct>
    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203b94:	03240a63          	beq	s0,s2,ffffffffc0203bc8 <vmm_init+0xd0>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203b98:	03000513          	li	a0,48
ffffffffc0203b9c:	846fe0ef          	jal	ra,ffffffffc0201be2 <kmalloc>
ffffffffc0203ba0:	85aa                	mv	a1,a0
ffffffffc0203ba2:	00240793          	addi	a5,s0,2
    if (vma != NULL)
ffffffffc0203ba6:	fd79                	bnez	a0,ffffffffc0203b84 <vmm_init+0x8c>
        assert(vma != NULL);
ffffffffc0203ba8:	00004697          	auipc	a3,0x4
ffffffffc0203bac:	85868693          	addi	a3,a3,-1960 # ffffffffc0207400 <default_pmm_manager+0xa00>
ffffffffc0203bb0:	00003617          	auipc	a2,0x3
ffffffffc0203bb4:	aa060613          	addi	a2,a2,-1376 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203bb8:	15d00593          	li	a1,349
ffffffffc0203bbc:	00003517          	auipc	a0,0x3
ffffffffc0203bc0:	5f450513          	addi	a0,a0,1524 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203bc4:	88ffc0ef          	jal	ra,ffffffffc0200452 <__panic>
    return listelm->next;
ffffffffc0203bc8:	649c                	ld	a5,8(s1)
ffffffffc0203bca:	471d                	li	a4,7
    }

    list_entry_t *le = list_next(&(mm->mmap_list));

    for (i = 1; i <= step2; i++)
ffffffffc0203bcc:	1fb00593          	li	a1,507
    {
        assert(le != &(mm->mmap_list));
ffffffffc0203bd0:	16f48663          	beq	s1,a5,ffffffffc0203d3c <vmm_init+0x244>
        struct vma_struct *mmap = le2vma(le, list_link);
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0203bd4:	fe87b603          	ld	a2,-24(a5) # ffffffffffffefe8 <end+0x3fd383d0>
ffffffffc0203bd8:	ffe70693          	addi	a3,a4,-2 # fffffffffff7fffe <end+0x3fcb93e6>
ffffffffc0203bdc:	10d61063          	bne	a2,a3,ffffffffc0203cdc <vmm_init+0x1e4>
ffffffffc0203be0:	ff07b683          	ld	a3,-16(a5)
ffffffffc0203be4:	0ed71c63          	bne	a4,a3,ffffffffc0203cdc <vmm_init+0x1e4>
    for (i = 1; i <= step2; i++)
ffffffffc0203be8:	0715                	addi	a4,a4,5
ffffffffc0203bea:	679c                	ld	a5,8(a5)
ffffffffc0203bec:	feb712e3          	bne	a4,a1,ffffffffc0203bd0 <vmm_init+0xd8>
ffffffffc0203bf0:	4a1d                	li	s4,7
ffffffffc0203bf2:	4415                	li	s0,5
        le = list_next(le);
    }

    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc0203bf4:	1f900a93          	li	s5,505
    {
        struct vma_struct *vma1 = find_vma(mm, i);
ffffffffc0203bf8:	85a2                	mv	a1,s0
ffffffffc0203bfa:	8526                	mv	a0,s1
ffffffffc0203bfc:	a41ff0ef          	jal	ra,ffffffffc020363c <find_vma>
ffffffffc0203c00:	892a                	mv	s2,a0
        assert(vma1 != NULL);
ffffffffc0203c02:	16050d63          	beqz	a0,ffffffffc0203d7c <vmm_init+0x284>
        struct vma_struct *vma2 = find_vma(mm, i + 1);
ffffffffc0203c06:	00140593          	addi	a1,s0,1
ffffffffc0203c0a:	8526                	mv	a0,s1
ffffffffc0203c0c:	a31ff0ef          	jal	ra,ffffffffc020363c <find_vma>
ffffffffc0203c10:	89aa                	mv	s3,a0
        assert(vma2 != NULL);
ffffffffc0203c12:	14050563          	beqz	a0,ffffffffc0203d5c <vmm_init+0x264>
        struct vma_struct *vma3 = find_vma(mm, i + 2);
ffffffffc0203c16:	85d2                	mv	a1,s4
ffffffffc0203c18:	8526                	mv	a0,s1
ffffffffc0203c1a:	a23ff0ef          	jal	ra,ffffffffc020363c <find_vma>
        assert(vma3 == NULL);
ffffffffc0203c1e:	16051f63          	bnez	a0,ffffffffc0203d9c <vmm_init+0x2a4>
        struct vma_struct *vma4 = find_vma(mm, i + 3);
ffffffffc0203c22:	00340593          	addi	a1,s0,3
ffffffffc0203c26:	8526                	mv	a0,s1
ffffffffc0203c28:	a15ff0ef          	jal	ra,ffffffffc020363c <find_vma>
        assert(vma4 == NULL);
ffffffffc0203c2c:	1a051863          	bnez	a0,ffffffffc0203ddc <vmm_init+0x2e4>
        struct vma_struct *vma5 = find_vma(mm, i + 4);
ffffffffc0203c30:	00440593          	addi	a1,s0,4
ffffffffc0203c34:	8526                	mv	a0,s1
ffffffffc0203c36:	a07ff0ef          	jal	ra,ffffffffc020363c <find_vma>
        assert(vma5 == NULL);
ffffffffc0203c3a:	18051163          	bnez	a0,ffffffffc0203dbc <vmm_init+0x2c4>

        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0203c3e:	00893783          	ld	a5,8(s2)
ffffffffc0203c42:	0a879d63          	bne	a5,s0,ffffffffc0203cfc <vmm_init+0x204>
ffffffffc0203c46:	01093783          	ld	a5,16(s2)
ffffffffc0203c4a:	0b479963          	bne	a5,s4,ffffffffc0203cfc <vmm_init+0x204>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0203c4e:	0089b783          	ld	a5,8(s3)
ffffffffc0203c52:	0c879563          	bne	a5,s0,ffffffffc0203d1c <vmm_init+0x224>
ffffffffc0203c56:	0109b783          	ld	a5,16(s3)
ffffffffc0203c5a:	0d479163          	bne	a5,s4,ffffffffc0203d1c <vmm_init+0x224>
    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc0203c5e:	0415                	addi	s0,s0,5
ffffffffc0203c60:	0a15                	addi	s4,s4,5
ffffffffc0203c62:	f9541be3          	bne	s0,s5,ffffffffc0203bf8 <vmm_init+0x100>
ffffffffc0203c66:	4411                	li	s0,4
    }

    for (i = 4; i >= 0; i--)
ffffffffc0203c68:	597d                	li	s2,-1
    {
        struct vma_struct *vma_below_5 = find_vma(mm, i);
ffffffffc0203c6a:	85a2                	mv	a1,s0
ffffffffc0203c6c:	8526                	mv	a0,s1
ffffffffc0203c6e:	9cfff0ef          	jal	ra,ffffffffc020363c <find_vma>
ffffffffc0203c72:	0004059b          	sext.w	a1,s0
        if (vma_below_5 != NULL)
ffffffffc0203c76:	c90d                	beqz	a0,ffffffffc0203ca8 <vmm_init+0x1b0>
        {
            cprintf("vma_below_5: i %x, start %x, end %x\n", i, vma_below_5->vm_start, vma_below_5->vm_end);
ffffffffc0203c78:	6914                	ld	a3,16(a0)
ffffffffc0203c7a:	6510                	ld	a2,8(a0)
ffffffffc0203c7c:	00003517          	auipc	a0,0x3
ffffffffc0203c80:	70c50513          	addi	a0,a0,1804 # ffffffffc0207388 <default_pmm_manager+0x988>
ffffffffc0203c84:	d14fc0ef          	jal	ra,ffffffffc0200198 <cprintf>
        }
        assert(vma_below_5 == NULL);
ffffffffc0203c88:	00003697          	auipc	a3,0x3
ffffffffc0203c8c:	72868693          	addi	a3,a3,1832 # ffffffffc02073b0 <default_pmm_manager+0x9b0>
ffffffffc0203c90:	00003617          	auipc	a2,0x3
ffffffffc0203c94:	9c060613          	addi	a2,a2,-1600 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203c98:	18300593          	li	a1,387
ffffffffc0203c9c:	00003517          	auipc	a0,0x3
ffffffffc0203ca0:	51450513          	addi	a0,a0,1300 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203ca4:	faefc0ef          	jal	ra,ffffffffc0200452 <__panic>
    for (i = 4; i >= 0; i--)
ffffffffc0203ca8:	147d                	addi	s0,s0,-1
ffffffffc0203caa:	fd2410e3          	bne	s0,s2,ffffffffc0203c6a <vmm_init+0x172>
    }

    mm_destroy(mm);
ffffffffc0203cae:	8526                	mv	a0,s1
ffffffffc0203cb0:	a9dff0ef          	jal	ra,ffffffffc020374c <mm_destroy>

    cprintf("check_vma_struct() succeeded!\n");
ffffffffc0203cb4:	00003517          	auipc	a0,0x3
ffffffffc0203cb8:	71450513          	addi	a0,a0,1812 # ffffffffc02073c8 <default_pmm_manager+0x9c8>
ffffffffc0203cbc:	cdcfc0ef          	jal	ra,ffffffffc0200198 <cprintf>
}
ffffffffc0203cc0:	7442                	ld	s0,48(sp)
ffffffffc0203cc2:	70e2                	ld	ra,56(sp)
ffffffffc0203cc4:	74a2                	ld	s1,40(sp)
ffffffffc0203cc6:	7902                	ld	s2,32(sp)
ffffffffc0203cc8:	69e2                	ld	s3,24(sp)
ffffffffc0203cca:	6a42                	ld	s4,16(sp)
ffffffffc0203ccc:	6aa2                	ld	s5,8(sp)
    cprintf("check_vmm() succeeded.\n");
ffffffffc0203cce:	00003517          	auipc	a0,0x3
ffffffffc0203cd2:	71a50513          	addi	a0,a0,1818 # ffffffffc02073e8 <default_pmm_manager+0x9e8>
}
ffffffffc0203cd6:	6121                	addi	sp,sp,64
    cprintf("check_vmm() succeeded.\n");
ffffffffc0203cd8:	cc0fc06f          	j	ffffffffc0200198 <cprintf>
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0203cdc:	00003697          	auipc	a3,0x3
ffffffffc0203ce0:	5c468693          	addi	a3,a3,1476 # ffffffffc02072a0 <default_pmm_manager+0x8a0>
ffffffffc0203ce4:	00003617          	auipc	a2,0x3
ffffffffc0203ce8:	96c60613          	addi	a2,a2,-1684 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203cec:	16700593          	li	a1,359
ffffffffc0203cf0:	00003517          	auipc	a0,0x3
ffffffffc0203cf4:	4c050513          	addi	a0,a0,1216 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203cf8:	f5afc0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0203cfc:	00003697          	auipc	a3,0x3
ffffffffc0203d00:	62c68693          	addi	a3,a3,1580 # ffffffffc0207328 <default_pmm_manager+0x928>
ffffffffc0203d04:	00003617          	auipc	a2,0x3
ffffffffc0203d08:	94c60613          	addi	a2,a2,-1716 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203d0c:	17800593          	li	a1,376
ffffffffc0203d10:	00003517          	auipc	a0,0x3
ffffffffc0203d14:	4a050513          	addi	a0,a0,1184 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203d18:	f3afc0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0203d1c:	00003697          	auipc	a3,0x3
ffffffffc0203d20:	63c68693          	addi	a3,a3,1596 # ffffffffc0207358 <default_pmm_manager+0x958>
ffffffffc0203d24:	00003617          	auipc	a2,0x3
ffffffffc0203d28:	92c60613          	addi	a2,a2,-1748 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203d2c:	17900593          	li	a1,377
ffffffffc0203d30:	00003517          	auipc	a0,0x3
ffffffffc0203d34:	48050513          	addi	a0,a0,1152 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203d38:	f1afc0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(le != &(mm->mmap_list));
ffffffffc0203d3c:	00003697          	auipc	a3,0x3
ffffffffc0203d40:	54c68693          	addi	a3,a3,1356 # ffffffffc0207288 <default_pmm_manager+0x888>
ffffffffc0203d44:	00003617          	auipc	a2,0x3
ffffffffc0203d48:	90c60613          	addi	a2,a2,-1780 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203d4c:	16500593          	li	a1,357
ffffffffc0203d50:	00003517          	auipc	a0,0x3
ffffffffc0203d54:	46050513          	addi	a0,a0,1120 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203d58:	efafc0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(vma2 != NULL);
ffffffffc0203d5c:	00003697          	auipc	a3,0x3
ffffffffc0203d60:	58c68693          	addi	a3,a3,1420 # ffffffffc02072e8 <default_pmm_manager+0x8e8>
ffffffffc0203d64:	00003617          	auipc	a2,0x3
ffffffffc0203d68:	8ec60613          	addi	a2,a2,-1812 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203d6c:	17000593          	li	a1,368
ffffffffc0203d70:	00003517          	auipc	a0,0x3
ffffffffc0203d74:	44050513          	addi	a0,a0,1088 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203d78:	edafc0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(vma1 != NULL);
ffffffffc0203d7c:	00003697          	auipc	a3,0x3
ffffffffc0203d80:	55c68693          	addi	a3,a3,1372 # ffffffffc02072d8 <default_pmm_manager+0x8d8>
ffffffffc0203d84:	00003617          	auipc	a2,0x3
ffffffffc0203d88:	8cc60613          	addi	a2,a2,-1844 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203d8c:	16e00593          	li	a1,366
ffffffffc0203d90:	00003517          	auipc	a0,0x3
ffffffffc0203d94:	42050513          	addi	a0,a0,1056 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203d98:	ebafc0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(vma3 == NULL);
ffffffffc0203d9c:	00003697          	auipc	a3,0x3
ffffffffc0203da0:	55c68693          	addi	a3,a3,1372 # ffffffffc02072f8 <default_pmm_manager+0x8f8>
ffffffffc0203da4:	00003617          	auipc	a2,0x3
ffffffffc0203da8:	8ac60613          	addi	a2,a2,-1876 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203dac:	17200593          	li	a1,370
ffffffffc0203db0:	00003517          	auipc	a0,0x3
ffffffffc0203db4:	40050513          	addi	a0,a0,1024 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203db8:	e9afc0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(vma5 == NULL);
ffffffffc0203dbc:	00003697          	auipc	a3,0x3
ffffffffc0203dc0:	55c68693          	addi	a3,a3,1372 # ffffffffc0207318 <default_pmm_manager+0x918>
ffffffffc0203dc4:	00003617          	auipc	a2,0x3
ffffffffc0203dc8:	88c60613          	addi	a2,a2,-1908 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203dcc:	17600593          	li	a1,374
ffffffffc0203dd0:	00003517          	auipc	a0,0x3
ffffffffc0203dd4:	3e050513          	addi	a0,a0,992 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203dd8:	e7afc0ef          	jal	ra,ffffffffc0200452 <__panic>
        assert(vma4 == NULL);
ffffffffc0203ddc:	00003697          	auipc	a3,0x3
ffffffffc0203de0:	52c68693          	addi	a3,a3,1324 # ffffffffc0207308 <default_pmm_manager+0x908>
ffffffffc0203de4:	00003617          	auipc	a2,0x3
ffffffffc0203de8:	86c60613          	addi	a2,a2,-1940 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203dec:	17400593          	li	a1,372
ffffffffc0203df0:	00003517          	auipc	a0,0x3
ffffffffc0203df4:	3c050513          	addi	a0,a0,960 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203df8:	e5afc0ef          	jal	ra,ffffffffc0200452 <__panic>
    assert(mm != NULL);
ffffffffc0203dfc:	00003697          	auipc	a3,0x3
ffffffffc0203e00:	43c68693          	addi	a3,a3,1084 # ffffffffc0207238 <default_pmm_manager+0x838>
ffffffffc0203e04:	00003617          	auipc	a2,0x3
ffffffffc0203e08:	84c60613          	addi	a2,a2,-1972 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0203e0c:	14e00593          	li	a1,334
ffffffffc0203e10:	00003517          	auipc	a0,0x3
ffffffffc0203e14:	3a050513          	addi	a0,a0,928 # ffffffffc02071b0 <default_pmm_manager+0x7b0>
ffffffffc0203e18:	e3afc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0203e1c <user_mem_check>:
}
bool user_mem_check(struct mm_struct *mm, uintptr_t addr, size_t len, bool write)
{
ffffffffc0203e1c:	7179                	addi	sp,sp,-48
ffffffffc0203e1e:	f022                	sd	s0,32(sp)
ffffffffc0203e20:	f406                	sd	ra,40(sp)
ffffffffc0203e22:	ec26                	sd	s1,24(sp)
ffffffffc0203e24:	e84a                	sd	s2,16(sp)
ffffffffc0203e26:	e44e                	sd	s3,8(sp)
ffffffffc0203e28:	e052                	sd	s4,0(sp)
ffffffffc0203e2a:	842e                	mv	s0,a1
    if (mm != NULL)
ffffffffc0203e2c:	c135                	beqz	a0,ffffffffc0203e90 <user_mem_check+0x74>
    {
        if (!USER_ACCESS(addr, addr + len))
ffffffffc0203e2e:	002007b7          	lui	a5,0x200
ffffffffc0203e32:	04f5e663          	bltu	a1,a5,ffffffffc0203e7e <user_mem_check+0x62>
ffffffffc0203e36:	00c584b3          	add	s1,a1,a2
ffffffffc0203e3a:	0495f263          	bgeu	a1,s1,ffffffffc0203e7e <user_mem_check+0x62>
ffffffffc0203e3e:	4785                	li	a5,1
ffffffffc0203e40:	07fe                	slli	a5,a5,0x1f
ffffffffc0203e42:	0297ee63          	bltu	a5,s1,ffffffffc0203e7e <user_mem_check+0x62>
ffffffffc0203e46:	892a                	mv	s2,a0
ffffffffc0203e48:	89b6                	mv	s3,a3
            {
                return 0;
            }
            if (write && (vma->vm_flags & VM_STACK))
            {
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203e4a:	6a05                	lui	s4,0x1
ffffffffc0203e4c:	a821                	j	ffffffffc0203e64 <user_mem_check+0x48>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203e4e:	0027f693          	andi	a3,a5,2
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203e52:	9752                	add	a4,a4,s4
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc0203e54:	8ba1                	andi	a5,a5,8
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203e56:	c685                	beqz	a3,ffffffffc0203e7e <user_mem_check+0x62>
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc0203e58:	c399                	beqz	a5,ffffffffc0203e5e <user_mem_check+0x42>
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203e5a:	02e46263          	bltu	s0,a4,ffffffffc0203e7e <user_mem_check+0x62>
                { // check stack start & size
                    return 0;
                }
            }
            start = vma->vm_end;
ffffffffc0203e5e:	6900                	ld	s0,16(a0)
        while (start < end)
ffffffffc0203e60:	04947663          	bgeu	s0,s1,ffffffffc0203eac <user_mem_check+0x90>
            if ((vma = find_vma(mm, start)) == NULL || start < vma->vm_start)
ffffffffc0203e64:	85a2                	mv	a1,s0
ffffffffc0203e66:	854a                	mv	a0,s2
ffffffffc0203e68:	fd4ff0ef          	jal	ra,ffffffffc020363c <find_vma>
ffffffffc0203e6c:	c909                	beqz	a0,ffffffffc0203e7e <user_mem_check+0x62>
ffffffffc0203e6e:	6518                	ld	a4,8(a0)
ffffffffc0203e70:	00e46763          	bltu	s0,a4,ffffffffc0203e7e <user_mem_check+0x62>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203e74:	4d1c                	lw	a5,24(a0)
ffffffffc0203e76:	fc099ce3          	bnez	s3,ffffffffc0203e4e <user_mem_check+0x32>
ffffffffc0203e7a:	8b85                	andi	a5,a5,1
ffffffffc0203e7c:	f3ed                	bnez	a5,ffffffffc0203e5e <user_mem_check+0x42>
            return 0;
ffffffffc0203e7e:	4501                	li	a0,0
        }
        return 1;
    }
    return KERN_ACCESS(addr, addr + len);
}
ffffffffc0203e80:	70a2                	ld	ra,40(sp)
ffffffffc0203e82:	7402                	ld	s0,32(sp)
ffffffffc0203e84:	64e2                	ld	s1,24(sp)
ffffffffc0203e86:	6942                	ld	s2,16(sp)
ffffffffc0203e88:	69a2                	ld	s3,8(sp)
ffffffffc0203e8a:	6a02                	ld	s4,0(sp)
ffffffffc0203e8c:	6145                	addi	sp,sp,48
ffffffffc0203e8e:	8082                	ret
    return KERN_ACCESS(addr, addr + len);
ffffffffc0203e90:	c02007b7          	lui	a5,0xc0200
ffffffffc0203e94:	4501                	li	a0,0
ffffffffc0203e96:	fef5e5e3          	bltu	a1,a5,ffffffffc0203e80 <user_mem_check+0x64>
ffffffffc0203e9a:	962e                	add	a2,a2,a1
ffffffffc0203e9c:	fec5f2e3          	bgeu	a1,a2,ffffffffc0203e80 <user_mem_check+0x64>
ffffffffc0203ea0:	c8000537          	lui	a0,0xc8000
ffffffffc0203ea4:	0505                	addi	a0,a0,1
ffffffffc0203ea6:	00a63533          	sltu	a0,a2,a0
ffffffffc0203eaa:	bfd9                	j	ffffffffc0203e80 <user_mem_check+0x64>
        return 1;
ffffffffc0203eac:	4505                	li	a0,1
ffffffffc0203eae:	bfc9                	j	ffffffffc0203e80 <user_mem_check+0x64>

ffffffffc0203eb0 <copy_to_user>:
{
ffffffffc0203eb0:	1101                	addi	sp,sp,-32
ffffffffc0203eb2:	e822                	sd	s0,16(sp)
ffffffffc0203eb4:	8436                	mv	s0,a3
ffffffffc0203eb6:	e04a                	sd	s2,0(sp)
    if (!user_mem_check(mm, (uintptr_t)dst, len, 1))
ffffffffc0203eb8:	4685                	li	a3,1
{
ffffffffc0203eba:	8932                	mv	s2,a2
    if (!user_mem_check(mm, (uintptr_t)dst, len, 1))
ffffffffc0203ebc:	8622                	mv	a2,s0
{
ffffffffc0203ebe:	e426                	sd	s1,8(sp)
ffffffffc0203ec0:	ec06                	sd	ra,24(sp)
ffffffffc0203ec2:	84ae                	mv	s1,a1
    if (!user_mem_check(mm, (uintptr_t)dst, len, 1))
ffffffffc0203ec4:	f59ff0ef          	jal	ra,ffffffffc0203e1c <user_mem_check>
ffffffffc0203ec8:	c519                	beqz	a0,ffffffffc0203ed6 <copy_to_user+0x26>
    memcpy(dst, src, len);
ffffffffc0203eca:	8622                	mv	a2,s0
ffffffffc0203ecc:	85ca                	mv	a1,s2
ffffffffc0203ece:	8526                	mv	a0,s1
ffffffffc0203ed0:	635010ef          	jal	ra,ffffffffc0205d04 <memcpy>
    return 1;
ffffffffc0203ed4:	4505                	li	a0,1
}
ffffffffc0203ed6:	60e2                	ld	ra,24(sp)
ffffffffc0203ed8:	6442                	ld	s0,16(sp)
ffffffffc0203eda:	64a2                	ld	s1,8(sp)
ffffffffc0203edc:	6902                	ld	s2,0(sp)
ffffffffc0203ede:	6105                	addi	sp,sp,32
ffffffffc0203ee0:	8082                	ret

ffffffffc0203ee2 <kernel_thread_entry>:
.text
.globl kernel_thread_entry
kernel_thread_entry:        # void kernel_thread(void)
	move a0, s1
ffffffffc0203ee2:	8526                	mv	a0,s1
	jalr s0
ffffffffc0203ee4:	9402                	jalr	s0

	jal do_exit
ffffffffc0203ee6:	337000ef          	jal	ra,ffffffffc0204a1c <do_exit>

ffffffffc0203eea <forkret>:
 *   4. RESTORE_ALL + sret 进入用户态或内核线程入口
 */
static void
forkret(void)
{
    forkrets(current->tf);   // sp = trapframe，随后 __trapret -> sret
ffffffffc0203eea:	000c3797          	auipc	a5,0xc3
ffffffffc0203eee:	cfe7b783          	ld	a5,-770(a5) # ffffffffc02c6be8 <current>
ffffffffc0203ef2:	73c8                	ld	a0,160(a5)
ffffffffc0203ef4:	812fd06f          	j	ffffffffc0200f06 <forkrets>

ffffffffc0203ef8 <alloc_proc>:
{
ffffffffc0203ef8:	1141                	addi	sp,sp,-16
    struct proc_struct *proc = kmalloc(sizeof(struct proc_struct));  // 分配 PCB
ffffffffc0203efa:	14800513          	li	a0,328
{
ffffffffc0203efe:	e022                	sd	s0,0(sp)
ffffffffc0203f00:	e406                	sd	ra,8(sp)
    struct proc_struct *proc = kmalloc(sizeof(struct proc_struct));  // 分配 PCB
ffffffffc0203f02:	ce1fd0ef          	jal	ra,ffffffffc0201be2 <kmalloc>
ffffffffc0203f06:	842a                	mv	s0,a0
    if (proc != NULL)
ffffffffc0203f08:	c131                	beqz	a0,ffffffffc0203f4c <alloc_proc+0x54>
        memset(proc, 0, sizeof(struct proc_struct));  // 所有字段先清零
ffffffffc0203f0a:	14800613          	li	a2,328
ffffffffc0203f0e:	4581                	li	a1,0
ffffffffc0203f10:	5e3010ef          	jal	ra,ffffffffc0205cf2 <memset>
        proc->state = PROC_UNINIT;                    // 未初始化，等 fork 唤醒
ffffffffc0203f14:	57fd                	li	a5,-1
ffffffffc0203f16:	1782                	slli	a5,a5,0x20
ffffffffc0203f18:	e01c                	sd	a5,0(s0)
        proc->pgdir = boot_pgdir_pa;                  // 先借用内核页表
ffffffffc0203f1a:	000c3717          	auipc	a4,0xc3
ffffffffc0203f1e:	c9e73703          	ld	a4,-866(a4) # ffffffffc02c6bb8 <boot_pgdir_pa>
        list_init(&(proc->run_link));                 // RR 队列节点
ffffffffc0203f22:	11040793          	addi	a5,s0,272
        proc->pgdir = boot_pgdir_pa;                  // 先借用内核页表
ffffffffc0203f26:	f458                	sd	a4,168(s0)
        proc->exit_code = 0;                          // 退出码初值
ffffffffc0203f28:	0e043423          	sd	zero,232(s0)
        proc->cptr = proc->optr = proc->yptr = NULL;  // 父子/兄弟链清空
ffffffffc0203f2c:	0e043823          	sd	zero,240(s0)
ffffffffc0203f30:	0e043c23          	sd	zero,248(s0)
ffffffffc0203f34:	10043023          	sd	zero,256(s0)
        proc->rq = NULL;                              // 还没有进入运行队列
ffffffffc0203f38:	10043423          	sd	zero,264(s0)
    elm->prev = elm->next = elm;
ffffffffc0203f3c:	10f43c23          	sd	a5,280(s0)
ffffffffc0203f40:	10f43823          	sd	a5,272(s0)
        proc->time_slice = 0;                         // 时间片由 enqueue 填充
ffffffffc0203f44:	12042023          	sw	zero,288(s0)
        proc->lab6_stride = 0;                        // Stride 初值
ffffffffc0203f48:	14043023          	sd	zero,320(s0)
}
ffffffffc0203f4c:	60a2                	ld	ra,8(sp)
ffffffffc0203f4e:	8522                	mv	a0,s0
ffffffffc0203f50:	6402                	ld	s0,0(sp)
ffffffffc0203f52:	0141                	addi	sp,sp,16
ffffffffc0203f54:	8082                	ret

ffffffffc0203f56 <put_pgdir>:
    return pa2page(PADDR(kva));
ffffffffc0203f56:	6d14                	ld	a3,24(a0)
}

// put_pgdir - free the memory space of PDT
static void
put_pgdir(struct mm_struct *mm)
{
ffffffffc0203f58:	1141                	addi	sp,sp,-16
ffffffffc0203f5a:	e406                	sd	ra,8(sp)
ffffffffc0203f5c:	c02007b7          	lui	a5,0xc0200
ffffffffc0203f60:	02f6ee63          	bltu	a3,a5,ffffffffc0203f9c <put_pgdir+0x46>
ffffffffc0203f64:	000c3517          	auipc	a0,0xc3
ffffffffc0203f68:	c7c53503          	ld	a0,-900(a0) # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0203f6c:	8e89                	sub	a3,a3,a0
    if (PPN(pa) >= npage)
ffffffffc0203f6e:	82b1                	srli	a3,a3,0xc
ffffffffc0203f70:	000c3797          	auipc	a5,0xc3
ffffffffc0203f74:	c587b783          	ld	a5,-936(a5) # ffffffffc02c6bc8 <npage>
ffffffffc0203f78:	02f6fe63          	bgeu	a3,a5,ffffffffc0203fb4 <put_pgdir+0x5e>
    return &pages[PPN(pa) - nbase];
ffffffffc0203f7c:	00004517          	auipc	a0,0x4
ffffffffc0203f80:	2bc53503          	ld	a0,700(a0) # ffffffffc0208238 <nbase>
    free_page(kva2page(mm->pgdir));
}
ffffffffc0203f84:	60a2                	ld	ra,8(sp)
ffffffffc0203f86:	8e89                	sub	a3,a3,a0
ffffffffc0203f88:	069a                	slli	a3,a3,0x6
    free_page(kva2page(mm->pgdir));
ffffffffc0203f8a:	000c3517          	auipc	a0,0xc3
ffffffffc0203f8e:	c4653503          	ld	a0,-954(a0) # ffffffffc02c6bd0 <pages>
ffffffffc0203f92:	4585                	li	a1,1
ffffffffc0203f94:	9536                	add	a0,a0,a3
}
ffffffffc0203f96:	0141                	addi	sp,sp,16
    free_page(kva2page(mm->pgdir));
ffffffffc0203f98:	e67fd06f          	j	ffffffffc0201dfe <free_pages>
    return pa2page(PADDR(kva));
ffffffffc0203f9c:	00003617          	auipc	a2,0x3
ffffffffc0203fa0:	b4460613          	addi	a2,a2,-1212 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc0203fa4:	07700593          	li	a1,119
ffffffffc0203fa8:	00003517          	auipc	a0,0x3
ffffffffc0203fac:	ab850513          	addi	a0,a0,-1352 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0203fb0:	ca2fc0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0203fb4:	00003617          	auipc	a2,0x3
ffffffffc0203fb8:	b5460613          	addi	a2,a2,-1196 # ffffffffc0206b08 <default_pmm_manager+0x108>
ffffffffc0203fbc:	06900593          	li	a1,105
ffffffffc0203fc0:	00003517          	auipc	a0,0x3
ffffffffc0203fc4:	aa050513          	addi	a0,a0,-1376 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0203fc8:	c8afc0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0203fcc <do_execve>:
 */
int
do_execve(const char *name, size_t len, unsigned char *binary, size_t size)
{
    char name_buf[PROC_NAME_LEN + 1];
    struct mm_struct *mm = current->mm;
ffffffffc0203fcc:	000c3797          	auipc	a5,0xc3
ffffffffc0203fd0:	c1c78793          	addi	a5,a5,-996 # ffffffffc02c6be8 <current>
ffffffffc0203fd4:	6398                	ld	a4,0(a5)
{
ffffffffc0203fd6:	7131                	addi	sp,sp,-192
ffffffffc0203fd8:	f922                	sd	s0,176(sp)
ffffffffc0203fda:	f526                	sd	s1,168(sp)
ffffffffc0203fdc:	f14a                	sd	s2,160(sp)
ffffffffc0203fde:	fd06                	sd	ra,184(sp)
ffffffffc0203fe0:	ed4e                	sd	s3,152(sp)
ffffffffc0203fe2:	e952                	sd	s4,144(sp)
ffffffffc0203fe4:	e556                	sd	s5,136(sp)
ffffffffc0203fe6:	e15a                	sd	s6,128(sp)
ffffffffc0203fe8:	fcde                	sd	s7,120(sp)
ffffffffc0203fea:	f8e2                	sd	s8,112(sp)
ffffffffc0203fec:	f4e6                	sd	s9,104(sp)
ffffffffc0203fee:	f0ea                	sd	s10,96(sp)
ffffffffc0203ff0:	ecee                	sd	s11,88(sp)
ffffffffc0203ff2:	47bd                	li	a5,15
ffffffffc0203ff4:	e832                	sd	a2,16(sp)
    struct mm_struct *mm = current->mm;
ffffffffc0203ff6:	02873903          	ld	s2,40(a4)
{
ffffffffc0203ffa:	84aa                	mv	s1,a0
ffffffffc0203ffc:	443d                	li	s0,15
ffffffffc0203ffe:	00b7e363          	bltu	a5,a1,ffffffffc0204004 <do_execve+0x38>
ffffffffc0204002:	842e                	mv	s0,a1

    if (len > PROC_NAME_LEN)
        len = PROC_NAME_LEN;
    // sys_exec 路径下 name 是用户指针；kernel_execve 路径下 mm 为 NULL
    if (mm != NULL && !user_mem_check(mm, (uintptr_t)name, len, 0))
ffffffffc0204004:	38090663          	beqz	s2,ffffffffc0204390 <do_execve+0x3c4>
ffffffffc0204008:	4681                	li	a3,0
ffffffffc020400a:	8622                	mv	a2,s0
ffffffffc020400c:	85a6                	mv	a1,s1
ffffffffc020400e:	854a                	mv	a0,s2
ffffffffc0204010:	e0dff0ef          	jal	ra,ffffffffc0203e1c <user_mem_check>
ffffffffc0204014:	3c050363          	beqz	a0,ffffffffc02043da <do_execve+0x40e>
        return -E_INVAL;
    // 先复制到内核缓冲区，后面释放旧 mm 后名字仍然有效
    memcpy(name_buf, name, len);
ffffffffc0204018:	0088                	addi	a0,sp,64
ffffffffc020401a:	8622                	mv	a2,s0
ffffffffc020401c:	85a6                	mv	a1,s1
ffffffffc020401e:	f82a                	sd	a0,48(sp)
ffffffffc0204020:	4e5010ef          	jal	ra,ffffffffc0205d04 <memcpy>
    name_buf[len] = '\0';

    if (mm != NULL)
    {
        current->mm = NULL;   // load_icode 要求 mm 为空
ffffffffc0204024:	000c3797          	auipc	a5,0xc3
ffffffffc0204028:	bc478793          	addi	a5,a5,-1084 # ffffffffc02c6be8 <current>
ffffffffc020402c:	639c                	ld	a5,0(a5)
    name_buf[len] = '\0';
ffffffffc020402e:	0898                	addi	a4,sp,80
ffffffffc0204030:	943a                	add	s0,s0,a4
ffffffffc0204032:	fe040823          	sb	zero,-16(s0)
        current->mm = NULL;   // load_icode 要求 mm 为空
ffffffffc0204036:	0207b423          	sd	zero,40(a5)
static inline void
lock_mm(struct mm_struct *mm)
{
    if (mm != NULL)
    {
        lock(&(mm->mm_lock));
ffffffffc020403a:	03890413          	addi	s0,s2,56
 * test_and_set_bit - Atomically set a bit and return its old value
 * @nr:     the bit to set
 * @addr:   the address to count from
 * */
static inline bool test_and_set_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc020403e:	4785                	li	a5,1
ffffffffc0204040:	40f437af          	amoor.d	a5,a5,(s0)
}

static inline void
lock(lock_t *lock)
{
    while (!try_lock(lock))
ffffffffc0204044:	8b85                	andi	a5,a5,1
ffffffffc0204046:	4485                	li	s1,1
ffffffffc0204048:	c799                	beqz	a5,ffffffffc0204056 <do_execve+0x8a>
    {
        schedule();
ffffffffc020404a:	5c0010ef          	jal	ra,ffffffffc020560a <schedule>
ffffffffc020404e:	409437af          	amoor.d	a5,s1,(s0)
    while (!try_lock(lock))
ffffffffc0204052:	8b85                	andi	a5,a5,1
ffffffffc0204054:	fbfd                	bnez	a5,ffffffffc020404a <do_execve+0x7e>
    mm->mm_count -= 1;
ffffffffc0204056:	03092783          	lw	a5,48(s2)
ffffffffc020405a:	fff7871b          	addiw	a4,a5,-1
ffffffffc020405e:	02e92823          	sw	a4,48(s2)
        lock_mm(mm);
        if (mm_count_dec(mm) == 0)
ffffffffc0204062:	34070d63          	beqz	a4,ffffffffc02043bc <do_execve+0x3f0>
 * test_and_clear_bit - Atomically clear a bit and return its old value
 * @nr:     the bit to clear
 * @addr:   the address to count from
 * */
static inline bool test_and_clear_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0204066:	57f9                	li	a5,-2
ffffffffc0204068:	03890713          	addi	a4,s2,56
ffffffffc020406c:	60f737af          	amoand.d	a5,a5,(a4)
ffffffffc0204070:	8b85                	andi	a5,a5,1
}

static inline void
unlock(lock_t *lock)
{
    if (!test_and_clear_bit(0, lock))
ffffffffc0204072:	3c078863          	beqz	a5,ffffffffc0204442 <do_execve+0x476>
    if (current->mm != NULL)
ffffffffc0204076:	000c3797          	auipc	a5,0xc3
ffffffffc020407a:	b7278793          	addi	a5,a5,-1166 # ffffffffc02c6be8 <current>
ffffffffc020407e:	639c                	ld	a5,0(a5)
ffffffffc0204080:	779c                	ld	a5,40(a5)
ffffffffc0204082:	36079b63          	bnez	a5,ffffffffc02043f8 <do_execve+0x42c>
    struct mm_struct *mm = mm_create();   // 新地址空间
ffffffffc0204086:	d86ff0ef          	jal	ra,ffffffffc020360c <mm_create>
ffffffffc020408a:	84aa                	mv	s1,a0
    if (mm == NULL)
ffffffffc020408c:	30050063          	beqz	a0,ffffffffc020438c <do_execve+0x3c0>
    if ((page = alloc_page()) == NULL)
ffffffffc0204090:	4505                	li	a0,1
ffffffffc0204092:	d2ffd0ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0204096:	2e050863          	beqz	a0,ffffffffc0204386 <do_execve+0x3ba>
    return page - pages + nbase;
ffffffffc020409a:	000c3c97          	auipc	s9,0xc3
ffffffffc020409e:	b36c8c93          	addi	s9,s9,-1226 # ffffffffc02c6bd0 <pages>
ffffffffc02040a2:	000cb683          	ld	a3,0(s9)
    return KADDR(page2pa(page));
ffffffffc02040a6:	000c3c17          	auipc	s8,0xc3
ffffffffc02040aa:	b22c0c13          	addi	s8,s8,-1246 # ffffffffc02c6bc8 <npage>
    return page - pages + nbase;
ffffffffc02040ae:	00004717          	auipc	a4,0x4
ffffffffc02040b2:	18a73703          	ld	a4,394(a4) # ffffffffc0208238 <nbase>
ffffffffc02040b6:	40d506b3          	sub	a3,a0,a3
ffffffffc02040ba:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc02040bc:	59fd                	li	s3,-1
ffffffffc02040be:	000c3783          	ld	a5,0(s8)
    return page - pages + nbase;
ffffffffc02040c2:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc02040c4:	00c9d993          	srli	s3,s3,0xc
    return page - pages + nbase;
ffffffffc02040c8:	f43a                	sd	a4,40(sp)
    return KADDR(page2pa(page));
ffffffffc02040ca:	0136f733          	and	a4,a3,s3
    return page2ppn(page) << PGSHIFT;
ffffffffc02040ce:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02040d0:	30f77863          	bgeu	a4,a5,ffffffffc02043e0 <do_execve+0x414>
ffffffffc02040d4:	000c3b17          	auipc	s6,0xc3
ffffffffc02040d8:	b0cb0b13          	addi	s6,s6,-1268 # ffffffffc02c6be0 <va_pa_offset>
ffffffffc02040dc:	000b3403          	ld	s0,0(s6)
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
ffffffffc02040e0:	6605                	lui	a2,0x1
ffffffffc02040e2:	000c3597          	auipc	a1,0xc3
ffffffffc02040e6:	ade5b583          	ld	a1,-1314(a1) # ffffffffc02c6bc0 <boot_pgdir_va>
ffffffffc02040ea:	9436                	add	s0,s0,a3
ffffffffc02040ec:	8522                	mv	a0,s0
ffffffffc02040ee:	417010ef          	jal	ra,ffffffffc0205d04 <memcpy>
    if (elf->e_magic != ELF_MAGIC)
ffffffffc02040f2:	66c2                	ld	a3,16(sp)
ffffffffc02040f4:	464c47b7          	lui	a5,0x464c4
ffffffffc02040f8:	57f78793          	addi	a5,a5,1407 # 464c457f <_binary_obj___user_matrix_out_size+0x464b7e6f>
ffffffffc02040fc:	4298                	lw	a4,0(a3)
    mm->pgdir = pgdir;
ffffffffc02040fe:	ec80                	sd	s0,24(s1)
    if (elf->e_magic != ELF_MAGIC)
ffffffffc0204100:	10f71d63          	bne	a4,a5,ffffffffc020421a <do_execve+0x24e>
    for (int i = 0; i < elf->e_phnum; i++)
ffffffffc0204104:	0386d783          	lhu	a5,56(a3)
ffffffffc0204108:	873e                	mv	a4,a5
ffffffffc020410a:	c785                	beqz	a5,ffffffffc0204132 <do_execve+0x166>
ffffffffc020410c:	0206ba83          	ld	s5,32(a3)
ffffffffc0204110:	ec02                	sd	zero,24(sp)
ffffffffc0204112:	9ab6                	add	s5,s5,a3
        if (ph[i].p_type != ELF_PT_LOAD)   // 只装可加载段
ffffffffc0204114:	000aa783          	lw	a5,0(s5)
ffffffffc0204118:	4685                	li	a3,1
ffffffffc020411a:	12d78a63          	beq	a5,a3,ffffffffc020424e <do_execve+0x282>
    for (int i = 0; i < elf->e_phnum; i++)
ffffffffc020411e:	67e2                	ld	a5,24(sp)
ffffffffc0204120:	038a8a93          	addi	s5,s5,56
ffffffffc0204124:	0017869b          	addiw	a3,a5,1
ffffffffc0204128:	ec36                	sd	a3,24(sp)
ffffffffc020412a:	0007079b          	sext.w	a5,a4
ffffffffc020412e:	fef6c3e3          	blt	a3,a5,ffffffffc0204114 <do_execve+0x148>
    struct Page *page = alloc_page();
ffffffffc0204132:	4505                	li	a0,1
ffffffffc0204134:	c8dfd0ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc0204138:	842a                	mv	s0,a0
    if (page == NULL)
ffffffffc020413a:	24050063          	beqz	a0,ffffffffc020437a <do_execve+0x3ae>
    return page - pages + nbase;
ffffffffc020413e:	000cb783          	ld	a5,0(s9)
ffffffffc0204142:	76a2                	ld	a3,40(sp)
    return KADDR(page2pa(page));
ffffffffc0204144:	59fd                	li	s3,-1
    return page - pages + nbase;
ffffffffc0204146:	40f507b3          	sub	a5,a0,a5
ffffffffc020414a:	8799                	srai	a5,a5,0x6
    return KADDR(page2pa(page));
ffffffffc020414c:	000c3703          	ld	a4,0(s8)
    return page - pages + nbase;
ffffffffc0204150:	00d78bb3          	add	s7,a5,a3
    return KADDR(page2pa(page));
ffffffffc0204154:	00c9d793          	srli	a5,s3,0xc
ffffffffc0204158:	00fbf7b3          	and	a5,s7,a5
    return page2ppn(page) << PGSHIFT;
ffffffffc020415c:	00cb9693          	slli	a3,s7,0xc
    return KADDR(page2pa(page));
ffffffffc0204160:	28e7f063          	bgeu	a5,a4,ffffffffc02043e0 <do_execve+0x414>
ffffffffc0204164:	000b3503          	ld	a0,0(s6)
    memset(page2kva(page), 0, PGSIZE);
ffffffffc0204168:	6605                	lui	a2,0x1
ffffffffc020416a:	4581                	li	a1,0
ffffffffc020416c:	9536                	add	a0,a0,a3
ffffffffc020416e:	385010ef          	jal	ra,ffffffffc0205cf2 <memset>
    if (page_insert(mm->pgdir, page, USTACKTOP - PGSIZE, PTE_U | PTE_W | PTE_R) != 0)
ffffffffc0204172:	6c88                	ld	a0,24(s1)
ffffffffc0204174:	46d9                	li	a3,22
ffffffffc0204176:	7ffff637          	lui	a2,0x7ffff
ffffffffc020417a:	85a2                	mv	a1,s0
ffffffffc020417c:	b50fe0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc0204180:	24051a63          	bnez	a0,ffffffffc02043d4 <do_execve+0x408>
    if (mm_map(mm, USTACKTOP - USTACKSIZE, USTACKSIZE,   // 整段栈的 VMA
ffffffffc0204184:	4701                	li	a4,0
ffffffffc0204186:	46ad                	li	a3,11
ffffffffc0204188:	00100637          	lui	a2,0x100
ffffffffc020418c:	7ff005b7          	lui	a1,0x7ff00
ffffffffc0204190:	8526                	mv	a0,s1
ffffffffc0204192:	e0cff0ef          	jal	ra,ffffffffc020379e <mm_map>
ffffffffc0204196:	892a                	mv	s2,a0
ffffffffc0204198:	1e051163          	bnez	a0,ffffffffc020437a <do_execve+0x3ae>
    current->mm = mm;
ffffffffc020419c:	000c3797          	auipc	a5,0xc3
ffffffffc02041a0:	a4c78793          	addi	a5,a5,-1460 # ffffffffc02c6be8 <current>
ffffffffc02041a4:	6390                	ld	a2,0(a5)
    current->pgdir = PADDR(mm->pgdir);
ffffffffc02041a6:	6c94                	ld	a3,24(s1)
    mm->mm_count = val;
ffffffffc02041a8:	4405                	li	s0,1
ffffffffc02041aa:	d880                	sw	s0,48(s1)
    current->mm = mm;
ffffffffc02041ac:	f604                	sd	s1,40(a2)
    current->pgdir = PADDR(mm->pgdir);
ffffffffc02041ae:	c02007b7          	lui	a5,0xc0200
ffffffffc02041b2:	26f6ec63          	bltu	a3,a5,ffffffffc020442a <do_execve+0x45e>
ffffffffc02041b6:	000b3783          	ld	a5,0(s6)
    write_csr(satp, ((uintptr_t)SATP_MODE_SV39 << 60) |
ffffffffc02041ba:	03f99713          	slli	a4,s3,0x3f
    current->pgdir = PADDR(mm->pgdir);
ffffffffc02041be:	8e9d                	sub	a3,a3,a5
    write_csr(satp, ((uintptr_t)SATP_MODE_SV39 << 60) |
ffffffffc02041c0:	00c6d793          	srli	a5,a3,0xc
    current->pgdir = PADDR(mm->pgdir);
ffffffffc02041c4:	f654                	sd	a3,168(a2)
    write_csr(satp, ((uintptr_t)SATP_MODE_SV39 << 60) |
ffffffffc02041c6:	8fd9                	or	a5,a5,a4
ffffffffc02041c8:	18079073          	csrw	satp,a5
    struct trapframe *tf = current->tf;
ffffffffc02041cc:	7244                	ld	s1,160(a2)
    memset(tf, 0, sizeof(struct trapframe));
ffffffffc02041ce:	4581                	li	a1,0
ffffffffc02041d0:	12000613          	li	a2,288
ffffffffc02041d4:	8526                	mv	a0,s1
ffffffffc02041d6:	31d010ef          	jal	ra,ffffffffc0205cf2 <memset>
    tf->epc = elf->e_entry;   // 用户程序入口 _start
ffffffffc02041da:	67c2                	ld	a5,16(sp)
    tf->gpr.sp = USTACKTOP;   // 用户栈顶
ffffffffc02041dc:	047e                	slli	s0,s0,0x1f
    tf->epc = elf->e_entry;   // 用户程序入口 _start
ffffffffc02041de:	6f9c                	ld	a5,24(a5)
    tf->gpr.sp = USTACKTOP;   // 用户栈顶
ffffffffc02041e0:	e880                	sd	s0,16(s1)
    tf->epc = elf->e_entry;   // 用户程序入口 _start
ffffffffc02041e2:	10f4b423          	sd	a5,264(s1) # fffffffffffff108 <end+0x3fd384f0>
    tf->status = (read_csr(sstatus) & ~SSTATUS_SPP) | SSTATUS_SPIE;  // 清 SPP，回 U 态
ffffffffc02041e6:	100027f3          	csrr	a5,sstatus
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc02041ea:	000c3717          	auipc	a4,0xc3
ffffffffc02041ee:	9fe70713          	addi	a4,a4,-1538 # ffffffffc02c6be8 <current>
ffffffffc02041f2:	6300                	ld	s0,0(a4)
    tf->status = (read_csr(sstatus) & ~SSTATUS_SPP) | SSTATUS_SPIE;  // 清 SPP，回 U 态
ffffffffc02041f4:	edf7f793          	andi	a5,a5,-289
ffffffffc02041f8:	0207e793          	ori	a5,a5,32
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc02041fc:	0b440413          	addi	s0,s0,180
    tf->status = (read_csr(sstatus) & ~SSTATUS_SPP) | SSTATUS_SPIE;  // 清 SPP，回 U 态
ffffffffc0204200:	10f4b023          	sd	a5,256(s1)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204204:	4641                	li	a2,16
ffffffffc0204206:	4581                	li	a1,0
ffffffffc0204208:	8522                	mv	a0,s0
ffffffffc020420a:	2e9010ef          	jal	ra,ffffffffc0205cf2 <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc020420e:	75c2                	ld	a1,48(sp)
ffffffffc0204210:	463d                	li	a2,15
ffffffffc0204212:	8522                	mv	a0,s0
ffffffffc0204214:	2f1010ef          	jal	ra,ffffffffc0205d04 <memcpy>
ffffffffc0204218:	a819                	j	ffffffffc020422e <do_execve+0x262>
    exit_mmap(mm);
ffffffffc020421a:	8526                	mv	a0,s1
ffffffffc020421c:	867ff0ef          	jal	ra,ffffffffc0203a82 <exit_mmap>
    put_pgdir(mm);
ffffffffc0204220:	8526                	mv	a0,s1
ffffffffc0204222:	d35ff0ef          	jal	ra,ffffffffc0203f56 <put_pgdir>
    mm_destroy(mm);
ffffffffc0204226:	8526                	mv	a0,s1
ffffffffc0204228:	d24ff0ef          	jal	ra,ffffffffc020374c <mm_destroy>
        ret = -E_INVAL_ELF;
ffffffffc020422c:	5961                	li	s2,-8
    int ret = load_icode(binary, size);   // 建新地址空间、装 ELF、改 trapframe
    if (ret != 0)
        return ret;
    set_proc_name(current, name_buf);     // 进程改名成用户程序名
    return 0;
}
ffffffffc020422e:	70ea                	ld	ra,184(sp)
ffffffffc0204230:	744a                	ld	s0,176(sp)
ffffffffc0204232:	74aa                	ld	s1,168(sp)
ffffffffc0204234:	69ea                	ld	s3,152(sp)
ffffffffc0204236:	6a4a                	ld	s4,144(sp)
ffffffffc0204238:	6aaa                	ld	s5,136(sp)
ffffffffc020423a:	6b0a                	ld	s6,128(sp)
ffffffffc020423c:	7be6                	ld	s7,120(sp)
ffffffffc020423e:	7c46                	ld	s8,112(sp)
ffffffffc0204240:	7ca6                	ld	s9,104(sp)
ffffffffc0204242:	7d06                	ld	s10,96(sp)
ffffffffc0204244:	6de6                	ld	s11,88(sp)
ffffffffc0204246:	854a                	mv	a0,s2
ffffffffc0204248:	790a                	ld	s2,160(sp)
ffffffffc020424a:	6129                	addi	sp,sp,192
ffffffffc020424c:	8082                	ret
        if (ph[i].p_flags & ELF_PF_R)
ffffffffc020424e:	004aa783          	lw	a5,4(s5)
        uintptr_t va = ph[i].p_va;          // 段在用户空间的虚拟地址
ffffffffc0204252:	010ab403          	ld	s0,16(s5)
        uintptr_t off = ph[i].p_offset;     // 段在文件里的偏移
ffffffffc0204256:	008aba03          	ld	s4,8(s5)
        if (ph[i].p_flags & ELF_PF_R)
ffffffffc020425a:	0047f693          	andi	a3,a5,4
        uintptr_t filesz = ph[i].p_filesz;  // 文件中有内容的长度
ffffffffc020425e:	020ab903          	ld	s2,32(s5)
        uintptr_t memsz = ph[i].p_memsz;    // 内存中占的长度（含 BSS）
ffffffffc0204262:	028abb83          	ld	s7,40(s5)
        uint32_t perm = PTE_U;
ffffffffc0204266:	4d41                	li	s10,16
        if (ph[i].p_flags & ELF_PF_R)
ffffffffc0204268:	c299                	beqz	a3,ffffffffc020426e <do_execve+0x2a2>
            vm_flags |= VM_READ;
ffffffffc020426a:	4685                	li	a3,1
            perm |= PTE_R;
ffffffffc020426c:	4d49                	li	s10,18
        if (ph[i].p_flags & ELF_PF_W)
ffffffffc020426e:	0027f713          	andi	a4,a5,2
ffffffffc0204272:	c709                	beqz	a4,ffffffffc020427c <do_execve+0x2b0>
            perm |= PTE_W;
ffffffffc0204274:	004d6d13          	ori	s10,s10,4
            vm_flags |= VM_WRITE;
ffffffffc0204278:	0026e693          	ori	a3,a3,2
        if (ph[i].p_flags & ELF_PF_X)
ffffffffc020427c:	8b85                	andi	a5,a5,1
ffffffffc020427e:	c789                	beqz	a5,ffffffffc0204288 <do_execve+0x2bc>
            perm |= PTE_X;
ffffffffc0204280:	008d6d13          	ori	s10,s10,8
            vm_flags |= VM_EXEC;
ffffffffc0204284:	0046e693          	ori	a3,a3,4
        if (mm_map(mm, va, memsz, vm_flags, NULL) != 0)  // 建 VMA
ffffffffc0204288:	4701                	li	a4,0
ffffffffc020428a:	865e                	mv	a2,s7
ffffffffc020428c:	85a2                	mv	a1,s0
ffffffffc020428e:	8526                	mv	a0,s1
ffffffffc0204290:	d0eff0ef          	jal	ra,ffffffffc020379e <mm_map>
ffffffffc0204294:	12051e63          	bnez	a0,ffffffffc02043d0 <do_execve+0x404>
        uintptr_t end = ROUNDUP(va + memsz, PGSIZE);
ffffffffc0204298:	6785                	lui	a5,0x1
ffffffffc020429a:	17fd                	addi	a5,a5,-1
ffffffffc020429c:	9ba2                	add	s7,s7,s0
ffffffffc020429e:	9bbe                	add	s7,s7,a5
        uintptr_t start = ROUNDDOWN(va, PGSIZE);   // 按页对齐
ffffffffc02042a0:	77fd                	lui	a5,0xfffff
ffffffffc02042a2:	00f47db3          	and	s11,s0,a5
        uintptr_t end = ROUNDUP(va + memsz, PGSIZE);
ffffffffc02042a6:	00fbf7b3          	and	a5,s7,a5
ffffffffc02042aa:	e43e                	sd	a5,8(sp)
                       binary + off + (seg_start - va), seg_end - seg_start);
ffffffffc02042ac:	408a07b3          	sub	a5,s4,s0
ffffffffc02042b0:	f03e                	sd	a5,32(sp)
        for (uintptr_t vaddr = start; vaddr < end; vaddr += PGSIZE)
ffffffffc02042b2:	67a2                	ld	a5,8(sp)
ffffffffc02042b4:	fc56                	sd	s5,56(sp)
ffffffffc02042b6:	8aee                	mv	s5,s11
ffffffffc02042b8:	7ba2                	ld	s7,40(sp)
            uintptr_t seg_end = vaddr + PGSIZE < va + filesz ? vaddr + PGSIZE : va + filesz;
ffffffffc02042ba:	9922                	add	s2,s2,s0
        for (uintptr_t vaddr = start; vaddr < end; vaddr += PGSIZE)
ffffffffc02042bc:	06faf463          	bgeu	s5,a5,ffffffffc0204324 <do_execve+0x358>
            struct Page *page = alloc_page();
ffffffffc02042c0:	4505                	li	a0,1
ffffffffc02042c2:	afffd0ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc02042c6:	8daa                	mv	s11,a0
            if (page == NULL)
ffffffffc02042c8:	0c050f63          	beqz	a0,ffffffffc02043a6 <do_execve+0x3da>
    return page - pages + nbase;
ffffffffc02042cc:	000cb783          	ld	a5,0(s9)
    return KADDR(page2pa(page));
ffffffffc02042d0:	000c3683          	ld	a3,0(s8)
    return page - pages + nbase;
ffffffffc02042d4:	40f507b3          	sub	a5,a0,a5
ffffffffc02042d8:	8799                	srai	a5,a5,0x6
ffffffffc02042da:	97de                	add	a5,a5,s7
    return KADDR(page2pa(page));
ffffffffc02042dc:	0137f633          	and	a2,a5,s3
    return page2ppn(page) << PGSHIFT;
ffffffffc02042e0:	07b2                	slli	a5,a5,0xc
    return KADDR(page2pa(page));
ffffffffc02042e2:	0ed67e63          	bgeu	a2,a3,ffffffffc02043de <do_execve+0x412>
ffffffffc02042e6:	000b3503          	ld	a0,0(s6)
            memset(page2kva(page), 0, PGSIZE);   // 先清零，BSS 自然为 0
ffffffffc02042ea:	6605                	lui	a2,0x1
ffffffffc02042ec:	4581                	li	a1,0
ffffffffc02042ee:	953e                	add	a0,a0,a5
ffffffffc02042f0:	203010ef          	jal	ra,ffffffffc0205cf2 <memset>
            uintptr_t seg_start = vaddr > va ? vaddr : va;
ffffffffc02042f4:	87a2                	mv	a5,s0
ffffffffc02042f6:	01547363          	bgeu	s0,s5,ffffffffc02042fc <do_execve+0x330>
ffffffffc02042fa:	87d6                	mv	a5,s5
            uintptr_t seg_end = vaddr + PGSIZE < va + filesz ? vaddr + PGSIZE : va + filesz;
ffffffffc02042fc:	6705                	lui	a4,0x1
ffffffffc02042fe:	00ea8a33          	add	s4,s5,a4
ffffffffc0204302:	864a                	mv	a2,s2
ffffffffc0204304:	012a7363          	bgeu	s4,s2,ffffffffc020430a <do_execve+0x33e>
ffffffffc0204308:	8652                	mv	a2,s4
            if (seg_start < seg_end)
ffffffffc020430a:	02c7e263          	bltu	a5,a2,ffffffffc020432e <do_execve+0x362>
            if (page_insert(mm->pgdir, page, vaddr, perm) != 0)  // 建映射
ffffffffc020430e:	6c88                	ld	a0,24(s1)
ffffffffc0204310:	86ea                	mv	a3,s10
ffffffffc0204312:	8656                	mv	a2,s5
ffffffffc0204314:	85ee                	mv	a1,s11
ffffffffc0204316:	9b6fe0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc020431a:	ed21                	bnez	a0,ffffffffc0204372 <do_execve+0x3a6>
        for (uintptr_t vaddr = start; vaddr < end; vaddr += PGSIZE)
ffffffffc020431c:	67a2                	ld	a5,8(sp)
ffffffffc020431e:	8ad2                	mv	s5,s4
ffffffffc0204320:	fafae0e3          	bltu	s5,a5,ffffffffc02042c0 <do_execve+0x2f4>
ffffffffc0204324:	67c2                	ld	a5,16(sp)
ffffffffc0204326:	7ae2                	ld	s5,56(sp)
ffffffffc0204328:	0387d703          	lhu	a4,56(a5) # fffffffffffff038 <end+0x3fd38420>
ffffffffc020432c:	bbcd                	j	ffffffffc020411e <do_execve+0x152>
    return page - pages + nbase;
ffffffffc020432e:	000cb503          	ld	a0,0(s9)
    return KADDR(page2pa(page));
ffffffffc0204332:	000c3683          	ld	a3,0(s8)
    return page - pages + nbase;
ffffffffc0204336:	40ad8533          	sub	a0,s11,a0
ffffffffc020433a:	8519                	srai	a0,a0,0x6
ffffffffc020433c:	955e                	add	a0,a0,s7
    return KADDR(page2pa(page));
ffffffffc020433e:	013575b3          	and	a1,a0,s3
    return page2ppn(page) << PGSHIFT;
ffffffffc0204342:	0532                	slli	a0,a0,0xc
    return KADDR(page2pa(page));
ffffffffc0204344:	0cd5f663          	bgeu	a1,a3,ffffffffc0204410 <do_execve+0x444>
                       binary + off + (seg_start - va), seg_end - seg_start);
ffffffffc0204348:	7702                	ld	a4,32(sp)
ffffffffc020434a:	000b3303          	ld	t1,0(s6)
                memcpy((char *)page2kva(page) + (seg_start - vaddr),
ffffffffc020434e:	415786b3          	sub	a3,a5,s5
                       binary + off + (seg_start - va), seg_end - seg_start);
ffffffffc0204352:	00f705b3          	add	a1,a4,a5
                memcpy((char *)page2kva(page) + (seg_start - vaddr),
ffffffffc0204356:	8e1d                	sub	a2,a2,a5
ffffffffc0204358:	67c2                	ld	a5,16(sp)
ffffffffc020435a:	951a                	add	a0,a0,t1
ffffffffc020435c:	9536                	add	a0,a0,a3
ffffffffc020435e:	95be                	add	a1,a1,a5
ffffffffc0204360:	1a5010ef          	jal	ra,ffffffffc0205d04 <memcpy>
            if (page_insert(mm->pgdir, page, vaddr, perm) != 0)  // 建映射
ffffffffc0204364:	6c88                	ld	a0,24(s1)
ffffffffc0204366:	86ea                	mv	a3,s10
ffffffffc0204368:	8656                	mv	a2,s5
ffffffffc020436a:	85ee                	mv	a1,s11
ffffffffc020436c:	960fe0ef          	jal	ra,ffffffffc02024cc <page_insert>
ffffffffc0204370:	d555                	beqz	a0,ffffffffc020431c <do_execve+0x350>
                free_page(page);
ffffffffc0204372:	4585                	li	a1,1
ffffffffc0204374:	856e                	mv	a0,s11
ffffffffc0204376:	a89fd0ef          	jal	ra,ffffffffc0201dfe <free_pages>
    exit_mmap(mm);
ffffffffc020437a:	8526                	mv	a0,s1
ffffffffc020437c:	f06ff0ef          	jal	ra,ffffffffc0203a82 <exit_mmap>
    put_pgdir(mm);
ffffffffc0204380:	8526                	mv	a0,s1
ffffffffc0204382:	bd5ff0ef          	jal	ra,ffffffffc0203f56 <put_pgdir>
    mm_destroy(mm);
ffffffffc0204386:	8526                	mv	a0,s1
ffffffffc0204388:	bc4ff0ef          	jal	ra,ffffffffc020374c <mm_destroy>
                ret = -E_NO_MEM;
ffffffffc020438c:	5971                	li	s2,-4
ffffffffc020438e:	b545                	j	ffffffffc020422e <do_execve+0x262>
    memcpy(name_buf, name, len);
ffffffffc0204390:	0088                	addi	a0,sp,64
ffffffffc0204392:	8622                	mv	a2,s0
ffffffffc0204394:	85a6                	mv	a1,s1
ffffffffc0204396:	f82a                	sd	a0,48(sp)
ffffffffc0204398:	16d010ef          	jal	ra,ffffffffc0205d04 <memcpy>
    name_buf[len] = '\0';
ffffffffc020439c:	089c                	addi	a5,sp,80
ffffffffc020439e:	943e                	add	s0,s0,a5
ffffffffc02043a0:	fe040823          	sb	zero,-16(s0)
    if (mm != NULL)
ffffffffc02043a4:	b9c9                	j	ffffffffc0204076 <do_execve+0xaa>
    int ret = -E_NO_MEM;
ffffffffc02043a6:	5971                	li	s2,-4
    exit_mmap(mm);
ffffffffc02043a8:	8526                	mv	a0,s1
ffffffffc02043aa:	ed8ff0ef          	jal	ra,ffffffffc0203a82 <exit_mmap>
    put_pgdir(mm);
ffffffffc02043ae:	8526                	mv	a0,s1
ffffffffc02043b0:	ba7ff0ef          	jal	ra,ffffffffc0203f56 <put_pgdir>
    mm_destroy(mm);
ffffffffc02043b4:	8526                	mv	a0,s1
ffffffffc02043b6:	b96ff0ef          	jal	ra,ffffffffc020374c <mm_destroy>
    if (ret != 0)
ffffffffc02043ba:	bd95                	j	ffffffffc020422e <do_execve+0x262>
            exit_mmap(mm);
ffffffffc02043bc:	854a                	mv	a0,s2
ffffffffc02043be:	ec4ff0ef          	jal	ra,ffffffffc0203a82 <exit_mmap>
            put_pgdir(mm);
ffffffffc02043c2:	854a                	mv	a0,s2
ffffffffc02043c4:	b93ff0ef          	jal	ra,ffffffffc0203f56 <put_pgdir>
            mm_destroy(mm);
ffffffffc02043c8:	854a                	mv	a0,s2
ffffffffc02043ca:	b82ff0ef          	jal	ra,ffffffffc020374c <mm_destroy>
ffffffffc02043ce:	b961                	j	ffffffffc0204066 <do_execve+0x9a>
            ret = -E_INVAL;
ffffffffc02043d0:	5975                	li	s2,-3
ffffffffc02043d2:	bfd9                	j	ffffffffc02043a8 <do_execve+0x3dc>
        free_page(page);
ffffffffc02043d4:	4585                	li	a1,1
ffffffffc02043d6:	8522                	mv	a0,s0
ffffffffc02043d8:	bf79                	j	ffffffffc0204376 <do_execve+0x3aa>
        return -E_INVAL;
ffffffffc02043da:	5975                	li	s2,-3
ffffffffc02043dc:	bd89                	j	ffffffffc020422e <do_execve+0x262>
ffffffffc02043de:	86be                	mv	a3,a5
ffffffffc02043e0:	00002617          	auipc	a2,0x2
ffffffffc02043e4:	65860613          	addi	a2,a2,1624 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc02043e8:	07100593          	li	a1,113
ffffffffc02043ec:	00002517          	auipc	a0,0x2
ffffffffc02043f0:	67450513          	addi	a0,a0,1652 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc02043f4:	85efc0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("load_icode: current->mm must be empty.\n");
ffffffffc02043f8:	00003617          	auipc	a2,0x3
ffffffffc02043fc:	04060613          	addi	a2,a2,64 # ffffffffc0207438 <default_pmm_manager+0xa38>
ffffffffc0204400:	1ca00593          	li	a1,458
ffffffffc0204404:	00003517          	auipc	a0,0x3
ffffffffc0204408:	05c50513          	addi	a0,a0,92 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc020440c:	846fc0ef          	jal	ra,ffffffffc0200452 <__panic>
ffffffffc0204410:	86aa                	mv	a3,a0
ffffffffc0204412:	00002617          	auipc	a2,0x2
ffffffffc0204416:	62660613          	addi	a2,a2,1574 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc020441a:	07100593          	li	a1,113
ffffffffc020441e:	00002517          	auipc	a0,0x2
ffffffffc0204422:	64250513          	addi	a0,a0,1602 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0204426:	82cfc0ef          	jal	ra,ffffffffc0200452 <__panic>
    current->pgdir = PADDR(mm->pgdir);
ffffffffc020442a:	00002617          	auipc	a2,0x2
ffffffffc020442e:	6b660613          	addi	a2,a2,1718 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc0204432:	22b00593          	li	a1,555
ffffffffc0204436:	00003517          	auipc	a0,0x3
ffffffffc020443a:	02a50513          	addi	a0,a0,42 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc020443e:	814fc0ef          	jal	ra,ffffffffc0200452 <__panic>
    {
        panic("Unlock failed.\n");
ffffffffc0204442:	00003617          	auipc	a2,0x3
ffffffffc0204446:	fce60613          	addi	a2,a2,-50 # ffffffffc0207410 <default_pmm_manager+0xa10>
ffffffffc020444a:	04000593          	li	a1,64
ffffffffc020444e:	00003517          	auipc	a0,0x3
ffffffffc0204452:	fd250513          	addi	a0,a0,-46 # ffffffffc0207420 <default_pmm_manager+0xa20>
ffffffffc0204456:	ffdfb0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc020445a <user_main>:
 *   3. kernel_execve 成功后不再返回
 *   4. 返回说明失败，panic
 */
static int
user_main(void *arg)
{
ffffffffc020445a:	1141                	addi	sp,sp,-16
ffffffffc020445c:	e022                	sd	s0,0(sp)
#ifdef TEST
    // 评分构建：make build-xxx 定义 TEST/TESTSTART/TESTSIZE
    KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
ffffffffc020445e:	000c2417          	auipc	s0,0xc2
ffffffffc0204462:	78a40413          	addi	s0,s0,1930 # ffffffffc02c6be8 <current>
ffffffffc0204466:	601c                	ld	a5,0(s0)
ffffffffc0204468:	00003617          	auipc	a2,0x3
ffffffffc020446c:	01060613          	addi	a2,a2,16 # ffffffffc0207478 <default_pmm_manager+0xa78>
ffffffffc0204470:	00003517          	auipc	a0,0x3
ffffffffc0204474:	01850513          	addi	a0,a0,24 # ffffffffc0207488 <default_pmm_manager+0xa88>
ffffffffc0204478:	43cc                	lw	a1,4(a5)
{
ffffffffc020447a:	e406                	sd	ra,8(sp)
    KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
ffffffffc020447c:	d1dfb0ef          	jal	ra,ffffffffc0200198 <cprintf>
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0204480:	00003517          	auipc	a0,0x3
ffffffffc0204484:	ff850513          	addi	a0,a0,-8 # ffffffffc0207478 <default_pmm_manager+0xa78>
ffffffffc0204488:	7c8010ef          	jal	ra,ffffffffc0205c50 <strlen>
ffffffffc020448c:	85aa                	mv	a1,a0
ffffffffc020448e:	3fe07697          	auipc	a3,0x3fe07
ffffffffc0204492:	2b268693          	addi	a3,a3,690 # b740 <_binary_obj___user_priority_out_size>
ffffffffc0204496:	0007e617          	auipc	a2,0x7e
ffffffffc020449a:	88260613          	addi	a2,a2,-1918 # ffffffffc0281d18 <_binary_obj___user_priority_out_start>
ffffffffc020449e:	00003517          	auipc	a0,0x3
ffffffffc02044a2:	fda50513          	addi	a0,a0,-38 # ffffffffc0207478 <default_pmm_manager+0xa78>
ffffffffc02044a6:	b27ff0ef          	jal	ra,ffffffffc0203fcc <do_execve>
    if (ret != 0)
ffffffffc02044aa:	e509                	bnez	a0,ffffffffc02044b4 <user_main+0x5a>
    forkrets(current->tf);
ffffffffc02044ac:	601c                	ld	a5,0(s0)
ffffffffc02044ae:	73c8                	ld	a0,160(a5)
ffffffffc02044b0:	a57fc0ef          	jal	ra,ffffffffc0200f06 <forkrets>
#else
    // 普通运行：加载嵌入内核镜像的 hello
    KERNEL_EXECVE(hello);
#endif
    panic("user_main execve failed.\n");
ffffffffc02044b4:	00003617          	auipc	a2,0x3
ffffffffc02044b8:	ffc60613          	addi	a2,a2,-4 # ffffffffc02074b0 <default_pmm_manager+0xab0>
ffffffffc02044bc:	3a100593          	li	a1,929
ffffffffc02044c0:	00003517          	auipc	a0,0x3
ffffffffc02044c4:	fa050513          	addi	a0,a0,-96 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc02044c8:	f8bfb0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc02044cc <do_fork>:
{
ffffffffc02044cc:	7159                	addi	sp,sp,-112
ffffffffc02044ce:	eca6                	sd	s1,88(sp)
    if (nr_process >= MAX_PROCESS)
ffffffffc02044d0:	000c2497          	auipc	s1,0xc2
ffffffffc02044d4:	73048493          	addi	s1,s1,1840 # ffffffffc02c6c00 <nr_process>
ffffffffc02044d8:	4098                	lw	a4,0(s1)
{
ffffffffc02044da:	f486                	sd	ra,104(sp)
ffffffffc02044dc:	f0a2                	sd	s0,96(sp)
ffffffffc02044de:	e8ca                	sd	s2,80(sp)
ffffffffc02044e0:	e4ce                	sd	s3,72(sp)
ffffffffc02044e2:	e0d2                	sd	s4,64(sp)
ffffffffc02044e4:	fc56                	sd	s5,56(sp)
ffffffffc02044e6:	f85a                	sd	s6,48(sp)
ffffffffc02044e8:	f45e                	sd	s7,40(sp)
ffffffffc02044ea:	f062                	sd	s8,32(sp)
ffffffffc02044ec:	ec66                	sd	s9,24(sp)
ffffffffc02044ee:	e86a                	sd	s10,16(sp)
ffffffffc02044f0:	e46e                	sd	s11,8(sp)
    if (nr_process >= MAX_PROCESS)
ffffffffc02044f2:	6785                	lui	a5,0x1
ffffffffc02044f4:	30f75a63          	bge	a4,a5,ffffffffc0204808 <do_fork+0x33c>
ffffffffc02044f8:	8a2a                	mv	s4,a0
ffffffffc02044fa:	892e                	mv	s2,a1
ffffffffc02044fc:	89b2                	mv	s3,a2
    if ((proc = alloc_proc()) == NULL)
ffffffffc02044fe:	9fbff0ef          	jal	ra,ffffffffc0203ef8 <alloc_proc>
ffffffffc0204502:	842a                	mv	s0,a0
ffffffffc0204504:	30050063          	beqz	a0,ffffffffc0204804 <do_fork+0x338>
    proc->parent = current;
ffffffffc0204508:	000c2b97          	auipc	s7,0xc2
ffffffffc020450c:	6e0b8b93          	addi	s7,s7,1760 # ffffffffc02c6be8 <current>
ffffffffc0204510:	000bb783          	ld	a5,0(s7)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc0204514:	4509                	li	a0,2
    proc->parent = current;
ffffffffc0204516:	f01c                	sd	a5,32(s0)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc0204518:	8a9fd0ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
    if (page != NULL)
ffffffffc020451c:	2e050163          	beqz	a0,ffffffffc02047fe <do_fork+0x332>
    return page - pages + nbase;
ffffffffc0204520:	000c2c17          	auipc	s8,0xc2
ffffffffc0204524:	6b0c0c13          	addi	s8,s8,1712 # ffffffffc02c6bd0 <pages>
ffffffffc0204528:	000c3683          	ld	a3,0(s8)
    return KADDR(page2pa(page));
ffffffffc020452c:	000c2c97          	auipc	s9,0xc2
ffffffffc0204530:	69cc8c93          	addi	s9,s9,1692 # ffffffffc02c6bc8 <npage>
    return page - pages + nbase;
ffffffffc0204534:	00004a97          	auipc	s5,0x4
ffffffffc0204538:	d04aba83          	ld	s5,-764(s5) # ffffffffc0208238 <nbase>
ffffffffc020453c:	40d506b3          	sub	a3,a0,a3
ffffffffc0204540:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0204542:	5b7d                	li	s6,-1
ffffffffc0204544:	000cb783          	ld	a5,0(s9)
    return page - pages + nbase;
ffffffffc0204548:	96d6                	add	a3,a3,s5
    return KADDR(page2pa(page));
ffffffffc020454a:	00cb5b13          	srli	s6,s6,0xc
ffffffffc020454e:	0166f733          	and	a4,a3,s6
    return page2ppn(page) << PGSHIFT;
ffffffffc0204552:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0204554:	2af77f63          	bgeu	a4,a5,ffffffffc0204812 <do_fork+0x346>
ffffffffc0204558:	000c2d97          	auipc	s11,0xc2
ffffffffc020455c:	688d8d93          	addi	s11,s11,1672 # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0204560:	000db503          	ld	a0,0(s11)
        proc->mm = current->mm;
ffffffffc0204564:	000bb783          	ld	a5,0(s7)
    if (clone_flags & CLONE_VM)
ffffffffc0204568:	100a7a13          	andi	s4,s4,256
ffffffffc020456c:	9536                	add	a0,a0,a3
        proc->kstack = (uintptr_t)page2kva(page);
ffffffffc020456e:	e808                	sd	a0,16(s0)
        proc->mm = current->mm;
ffffffffc0204570:	779c                	ld	a5,40(a5)
    if (clone_flags & CLONE_VM)
ffffffffc0204572:	1e0a1563          	bnez	s4,ffffffffc020475c <do_fork+0x290>
    if (current->mm == NULL)
ffffffffc0204576:	22078863          	beqz	a5,ffffffffc02047a6 <do_fork+0x2da>
    struct mm_struct *mm = mm_create();
ffffffffc020457a:	892ff0ef          	jal	ra,ffffffffc020360c <mm_create>
ffffffffc020457e:	8d2a                	mv	s10,a0
    if (mm == NULL)
ffffffffc0204580:	24050863          	beqz	a0,ffffffffc02047d0 <do_fork+0x304>
    if ((page = alloc_page()) == NULL)
ffffffffc0204584:	4505                	li	a0,1
ffffffffc0204586:	83bfd0ef          	jal	ra,ffffffffc0201dc0 <alloc_pages>
ffffffffc020458a:	24050063          	beqz	a0,ffffffffc02047ca <do_fork+0x2fe>
    return page - pages + nbase;
ffffffffc020458e:	000c3683          	ld	a3,0(s8)
    return KADDR(page2pa(page));
ffffffffc0204592:	000cb783          	ld	a5,0(s9)
    return page - pages + nbase;
ffffffffc0204596:	40d506b3          	sub	a3,a0,a3
ffffffffc020459a:	8699                	srai	a3,a3,0x6
ffffffffc020459c:	96d6                	add	a3,a3,s5
    return KADDR(page2pa(page));
ffffffffc020459e:	0166fb33          	and	s6,a3,s6
    return page2ppn(page) << PGSHIFT;
ffffffffc02045a2:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02045a4:	26fb7763          	bgeu	s6,a5,ffffffffc0204812 <do_fork+0x346>
ffffffffc02045a8:	000dba03          	ld	s4,0(s11)
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
ffffffffc02045ac:	000c2597          	auipc	a1,0xc2
ffffffffc02045b0:	6145b583          	ld	a1,1556(a1) # ffffffffc02c6bc0 <boot_pgdir_va>
ffffffffc02045b4:	6605                	lui	a2,0x1
ffffffffc02045b6:	9a36                	add	s4,s4,a3
ffffffffc02045b8:	8552                	mv	a0,s4
ffffffffc02045ba:	74a010ef          	jal	ra,ffffffffc0205d04 <memcpy>
    if (dup_mmap(mm, current->mm) != 0)
ffffffffc02045be:	000bb783          	ld	a5,0(s7)
    mm->pgdir = pgdir;
ffffffffc02045c2:	014d3c23          	sd	s4,24(s10)
    if (dup_mmap(mm, current->mm) != 0)
ffffffffc02045c6:	856a                	mv	a0,s10
ffffffffc02045c8:	778c                	ld	a1,40(a5)
ffffffffc02045ca:	a84ff0ef          	jal	ra,ffffffffc020384e <dup_mmap>
ffffffffc02045ce:	1e051863          	bnez	a0,ffffffffc02047be <do_fork+0x2f2>
ffffffffc02045d2:	4785                	li	a5,1
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc02045d4:	018d3683          	ld	a3,24(s10)
ffffffffc02045d8:	02fd2823          	sw	a5,48(s10)
    proc->mm = mm;
ffffffffc02045dc:	03a43423          	sd	s10,40(s0)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc02045e0:	c02007b7          	lui	a5,0xc0200
ffffffffc02045e4:	24f6e363          	bltu	a3,a5,ffffffffc020482a <do_fork+0x35e>
ffffffffc02045e8:	000db783          	ld	a5,0(s11)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE) - 1;
ffffffffc02045ec:	6808                	ld	a0,16(s0)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc02045ee:	8e9d                	sub	a3,a3,a5
ffffffffc02045f0:	f454                	sd	a3,168(s0)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE) - 1;
ffffffffc02045f2:	6689                	lui	a3,0x2
ffffffffc02045f4:	ee068693          	addi	a3,a3,-288 # 1ee0 <_binary_obj___user_faultread_out_size-0x8060>
ffffffffc02045f8:	9536                	add	a0,a0,a3
ffffffffc02045fa:	f048                	sd	a0,160(s0)
    if (tf != NULL)
ffffffffc02045fc:	16098d63          	beqz	s3,ffffffffc0204776 <do_fork+0x2aa>
        *(proc->tf) = *tf;                 // 复制父进程现场
ffffffffc0204600:	864e                	mv	a2,s3
ffffffffc0204602:	87aa                	mv	a5,a0
ffffffffc0204604:	12098893          	addi	a7,s3,288
ffffffffc0204608:	00063803          	ld	a6,0(a2) # 1000 <_binary_obj___user_faultread_out_size-0x8f40>
ffffffffc020460c:	660c                	ld	a1,8(a2)
ffffffffc020460e:	6a14                	ld	a3,16(a2)
ffffffffc0204610:	6e18                	ld	a4,24(a2)
ffffffffc0204612:	0107b023          	sd	a6,0(a5) # ffffffffc0200000 <kern_entry>
ffffffffc0204616:	e78c                	sd	a1,8(a5)
ffffffffc0204618:	eb94                	sd	a3,16(a5)
ffffffffc020461a:	ef98                	sd	a4,24(a5)
ffffffffc020461c:	02060613          	addi	a2,a2,32
ffffffffc0204620:	02078793          	addi	a5,a5,32
ffffffffc0204624:	ff1612e3          	bne	a2,a7,ffffffffc0204608 <do_fork+0x13c>
    proc->tf->gpr.a0 = 0;                  // 子进程 fork 返回 0
ffffffffc0204628:	04053823          	sd	zero,80(a0)
    proc->tf->gpr.sp = (esp == 0) ? (uintptr_t)proc->tf : esp;  // 内核线程用内核栈
ffffffffc020462c:	00091363          	bnez	s2,ffffffffc0204632 <do_fork+0x166>
ffffffffc0204630:	892a                	mv	s2,a0
ffffffffc0204632:	01253823          	sd	s2,16(a0)
    proc->context.ra = (uintptr_t)forkret; // switch_to 后先跳到 forkret
ffffffffc0204636:	00000797          	auipc	a5,0x0
ffffffffc020463a:	8b478793          	addi	a5,a5,-1868 # ffffffffc0203eea <forkret>
ffffffffc020463e:	f81c                	sd	a5,48(s0)
    proc->context.sp = (uintptr_t)proc->tf; // 内核栈顶
ffffffffc0204640:	fc08                	sd	a0,56(s0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204642:	100027f3          	csrr	a5,sstatus
ffffffffc0204646:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204648:	4981                	li	s3,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020464a:	16079163          	bnez	a5,ffffffffc02047ac <do_fork+0x2e0>
    if (++last_pid >= MAX_PID)
ffffffffc020464e:	000be817          	auipc	a6,0xbe
ffffffffc0204652:	0ca80813          	addi	a6,a6,202 # ffffffffc02c2718 <last_pid.1>
ffffffffc0204656:	00082783          	lw	a5,0(a6)
ffffffffc020465a:	6709                	lui	a4,0x2
ffffffffc020465c:	0017851b          	addiw	a0,a5,1
ffffffffc0204660:	00a82023          	sw	a0,0(a6)
ffffffffc0204664:	12e55063          	bge	a0,a4,ffffffffc0204784 <do_fork+0x2b8>
    if (last_pid >= next_safe)
ffffffffc0204668:	000be317          	auipc	t1,0xbe
ffffffffc020466c:	0b430313          	addi	t1,t1,180 # ffffffffc02c271c <next_safe.0>
ffffffffc0204670:	00032783          	lw	a5,0(t1)
ffffffffc0204674:	000c2917          	auipc	s2,0xc2
ffffffffc0204678:	4d490913          	addi	s2,s2,1236 # ffffffffc02c6b48 <proc_list>
ffffffffc020467c:	06f54063          	blt	a0,a5,ffffffffc02046dc <do_fork+0x210>
    return listelm->next;
ffffffffc0204680:	000c2917          	auipc	s2,0xc2
ffffffffc0204684:	4c890913          	addi	s2,s2,1224 # ffffffffc02c6b48 <proc_list>
ffffffffc0204688:	00893e03          	ld	t3,8(s2)
        next_safe = MAX_PID;
ffffffffc020468c:	6789                	lui	a5,0x2
ffffffffc020468e:	00f32023          	sw	a5,0(t1)
ffffffffc0204692:	86aa                	mv	a3,a0
ffffffffc0204694:	4581                	li	a1,0
        while ((le = list_next(le)) != list)
ffffffffc0204696:	6e89                	lui	t4,0x2
ffffffffc0204698:	112e0e63          	beq	t3,s2,ffffffffc02047b4 <do_fork+0x2e8>
ffffffffc020469c:	88ae                	mv	a7,a1
ffffffffc020469e:	87f2                	mv	a5,t3
ffffffffc02046a0:	6609                	lui	a2,0x2
ffffffffc02046a2:	a811                	j	ffffffffc02046b6 <do_fork+0x1ea>
            else if (proc->pid > last_pid && next_safe > proc->pid)
ffffffffc02046a4:	00e6d663          	bge	a3,a4,ffffffffc02046b0 <do_fork+0x1e4>
ffffffffc02046a8:	00c75463          	bge	a4,a2,ffffffffc02046b0 <do_fork+0x1e4>
ffffffffc02046ac:	863a                	mv	a2,a4
ffffffffc02046ae:	4885                	li	a7,1
ffffffffc02046b0:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc02046b2:	01278d63          	beq	a5,s2,ffffffffc02046cc <do_fork+0x200>
            if (proc->pid == last_pid)
ffffffffc02046b6:	f3c7a703          	lw	a4,-196(a5) # 1f3c <_binary_obj___user_faultread_out_size-0x8004>
ffffffffc02046ba:	fed715e3          	bne	a4,a3,ffffffffc02046a4 <do_fork+0x1d8>
                if (++last_pid >= next_safe)
ffffffffc02046be:	2685                	addiw	a3,a3,1
ffffffffc02046c0:	0cc6de63          	bge	a3,a2,ffffffffc020479c <do_fork+0x2d0>
ffffffffc02046c4:	679c                	ld	a5,8(a5)
ffffffffc02046c6:	4585                	li	a1,1
        while ((le = list_next(le)) != list)
ffffffffc02046c8:	ff2797e3          	bne	a5,s2,ffffffffc02046b6 <do_fork+0x1ea>
ffffffffc02046cc:	c581                	beqz	a1,ffffffffc02046d4 <do_fork+0x208>
ffffffffc02046ce:	00d82023          	sw	a3,0(a6)
ffffffffc02046d2:	8536                	mv	a0,a3
ffffffffc02046d4:	00088463          	beqz	a7,ffffffffc02046dc <do_fork+0x210>
ffffffffc02046d8:	00c32023          	sw	a2,0(t1)
        proc->pid = get_pid();
ffffffffc02046dc:	c048                	sw	a0,4(s0)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc02046de:	45a9                	li	a1,10
ffffffffc02046e0:	2501                	sext.w	a0,a0
ffffffffc02046e2:	16a010ef          	jal	ra,ffffffffc020584c <hash32>
ffffffffc02046e6:	02051793          	slli	a5,a0,0x20
ffffffffc02046ea:	01c7d513          	srli	a0,a5,0x1c
ffffffffc02046ee:	000be797          	auipc	a5,0xbe
ffffffffc02046f2:	44a78793          	addi	a5,a5,1098 # ffffffffc02c2b38 <hash_list>
ffffffffc02046f6:	953e                	add	a0,a0,a5
    __list_add(elm, listelm, listelm->next);
ffffffffc02046f8:	650c                	ld	a1,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc02046fa:	7014                	ld	a3,32(s0)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc02046fc:	0d840793          	addi	a5,s0,216
    prev->next = next->prev = elm;
ffffffffc0204700:	e19c                	sd	a5,0(a1)
    __list_add(elm, listelm, listelm->next);
ffffffffc0204702:	00893603          	ld	a2,8(s2)
    prev->next = next->prev = elm;
ffffffffc0204706:	e51c                	sd	a5,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc0204708:	7af8                	ld	a4,240(a3)
    list_add(&proc_list, &(proc->list_link));
ffffffffc020470a:	0c840793          	addi	a5,s0,200
    elm->next = next;
ffffffffc020470e:	f06c                	sd	a1,224(s0)
    elm->prev = prev;
ffffffffc0204710:	ec68                	sd	a0,216(s0)
    prev->next = next->prev = elm;
ffffffffc0204712:	e21c                	sd	a5,0(a2)
ffffffffc0204714:	00f93423          	sd	a5,8(s2)
    elm->next = next;
ffffffffc0204718:	e870                	sd	a2,208(s0)
    elm->prev = prev;
ffffffffc020471a:	0d243423          	sd	s2,200(s0)
    proc->yptr = NULL;
ffffffffc020471e:	0e043c23          	sd	zero,248(s0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc0204722:	10e43023          	sd	a4,256(s0)
ffffffffc0204726:	c311                	beqz	a4,ffffffffc020472a <do_fork+0x25e>
        proc->optr->yptr = proc;
ffffffffc0204728:	ff60                	sd	s0,248(a4)
    nr_process++;
ffffffffc020472a:	409c                	lw	a5,0(s1)
    proc->parent->cptr = proc;
ffffffffc020472c:	fae0                	sd	s0,240(a3)
    nr_process++;
ffffffffc020472e:	2785                	addiw	a5,a5,1
ffffffffc0204730:	c09c                	sw	a5,0(s1)
    if (flag)
ffffffffc0204732:	06099263          	bnez	s3,ffffffffc0204796 <do_fork+0x2ca>
    wakeup_proc(proc);
ffffffffc0204736:	8522                	mv	a0,s0
ffffffffc0204738:	621000ef          	jal	ra,ffffffffc0205558 <wakeup_proc>
    ret = proc->pid;
ffffffffc020473c:	4048                	lw	a0,4(s0)
}
ffffffffc020473e:	70a6                	ld	ra,104(sp)
ffffffffc0204740:	7406                	ld	s0,96(sp)
ffffffffc0204742:	64e6                	ld	s1,88(sp)
ffffffffc0204744:	6946                	ld	s2,80(sp)
ffffffffc0204746:	69a6                	ld	s3,72(sp)
ffffffffc0204748:	6a06                	ld	s4,64(sp)
ffffffffc020474a:	7ae2                	ld	s5,56(sp)
ffffffffc020474c:	7b42                	ld	s6,48(sp)
ffffffffc020474e:	7ba2                	ld	s7,40(sp)
ffffffffc0204750:	7c02                	ld	s8,32(sp)
ffffffffc0204752:	6ce2                	ld	s9,24(sp)
ffffffffc0204754:	6d42                	ld	s10,16(sp)
ffffffffc0204756:	6da2                	ld	s11,8(sp)
ffffffffc0204758:	6165                	addi	sp,sp,112
ffffffffc020475a:	8082                	ret
        proc->mm = current->mm;
ffffffffc020475c:	f41c                	sd	a5,40(s0)
        if (proc->mm != NULL)
ffffffffc020475e:	e8078ae3          	beqz	a5,ffffffffc02045f2 <do_fork+0x126>
    mm->mm_count += 1;
ffffffffc0204762:	5b98                	lw	a4,48(a5)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE) - 1;
ffffffffc0204764:	6689                	lui	a3,0x2
ffffffffc0204766:	ee068693          	addi	a3,a3,-288 # 1ee0 <_binary_obj___user_faultread_out_size-0x8060>
ffffffffc020476a:	2705                	addiw	a4,a4,1
ffffffffc020476c:	db98                	sw	a4,48(a5)
ffffffffc020476e:	9536                	add	a0,a0,a3
ffffffffc0204770:	f048                	sd	a0,160(s0)
    if (tf != NULL)
ffffffffc0204772:	e80997e3          	bnez	s3,ffffffffc0204600 <do_fork+0x134>
        memset(proc->tf, 0, sizeof(struct trapframe));
ffffffffc0204776:	12000613          	li	a2,288
ffffffffc020477a:	4581                	li	a1,0
ffffffffc020477c:	576010ef          	jal	ra,ffffffffc0205cf2 <memset>
    proc->tf->gpr.a0 = 0;                  // 子进程 fork 返回 0
ffffffffc0204780:	7048                	ld	a0,160(s0)
ffffffffc0204782:	b55d                	j	ffffffffc0204628 <do_fork+0x15c>
        last_pid = 1;
ffffffffc0204784:	4785                	li	a5,1
ffffffffc0204786:	00f82023          	sw	a5,0(a6)
        goto inside;
ffffffffc020478a:	4505                	li	a0,1
ffffffffc020478c:	000be317          	auipc	t1,0xbe
ffffffffc0204790:	f9030313          	addi	t1,t1,-112 # ffffffffc02c271c <next_safe.0>
ffffffffc0204794:	b5f5                	j	ffffffffc0204680 <do_fork+0x1b4>
        intr_enable();
ffffffffc0204796:	9d2fc0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc020479a:	bf71                	j	ffffffffc0204736 <do_fork+0x26a>
                    if (last_pid >= MAX_PID)
ffffffffc020479c:	01d6c363          	blt	a3,t4,ffffffffc02047a2 <do_fork+0x2d6>
                        last_pid = 1;
ffffffffc02047a0:	4685                	li	a3,1
                    goto repeat;
ffffffffc02047a2:	4585                	li	a1,1
ffffffffc02047a4:	bdd5                	j	ffffffffc0204698 <do_fork+0x1cc>
        proc->mm = NULL;
ffffffffc02047a6:	02043423          	sd	zero,40(s0)
        return 0;
ffffffffc02047aa:	b5a1                	j	ffffffffc02045f2 <do_fork+0x126>
        intr_disable();
ffffffffc02047ac:	9c2fc0ef          	jal	ra,ffffffffc020096e <intr_disable>
        return 1;
ffffffffc02047b0:	4985                	li	s3,1
ffffffffc02047b2:	bd71                	j	ffffffffc020464e <do_fork+0x182>
ffffffffc02047b4:	cda1                	beqz	a1,ffffffffc020480c <do_fork+0x340>
ffffffffc02047b6:	00d82023          	sw	a3,0(a6)
    return last_pid;
ffffffffc02047ba:	8536                	mv	a0,a3
ffffffffc02047bc:	b705                	j	ffffffffc02046dc <do_fork+0x210>
        exit_mmap(mm);
ffffffffc02047be:	856a                	mv	a0,s10
ffffffffc02047c0:	ac2ff0ef          	jal	ra,ffffffffc0203a82 <exit_mmap>
        put_pgdir(mm);
ffffffffc02047c4:	856a                	mv	a0,s10
ffffffffc02047c6:	f90ff0ef          	jal	ra,ffffffffc0203f56 <put_pgdir>
        mm_destroy(mm);
ffffffffc02047ca:	856a                	mv	a0,s10
ffffffffc02047cc:	f81fe0ef          	jal	ra,ffffffffc020374c <mm_destroy>
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc02047d0:	6814                	ld	a3,16(s0)
    return pa2page(PADDR(kva));
ffffffffc02047d2:	c02007b7          	lui	a5,0xc0200
ffffffffc02047d6:	08f6e263          	bltu	a3,a5,ffffffffc020485a <do_fork+0x38e>
ffffffffc02047da:	000db783          	ld	a5,0(s11)
    if (PPN(pa) >= npage)
ffffffffc02047de:	000cb703          	ld	a4,0(s9)
    return pa2page(PADDR(kva));
ffffffffc02047e2:	40f687b3          	sub	a5,a3,a5
    if (PPN(pa) >= npage)
ffffffffc02047e6:	83b1                	srli	a5,a5,0xc
ffffffffc02047e8:	04e7fd63          	bgeu	a5,a4,ffffffffc0204842 <do_fork+0x376>
    return &pages[PPN(pa) - nbase];
ffffffffc02047ec:	000c3503          	ld	a0,0(s8)
ffffffffc02047f0:	415787b3          	sub	a5,a5,s5
ffffffffc02047f4:	079a                	slli	a5,a5,0x6
ffffffffc02047f6:	4589                	li	a1,2
ffffffffc02047f8:	953e                	add	a0,a0,a5
ffffffffc02047fa:	e04fd0ef          	jal	ra,ffffffffc0201dfe <free_pages>
    kfree(proc);
ffffffffc02047fe:	8522                	mv	a0,s0
ffffffffc0204800:	c92fd0ef          	jal	ra,ffffffffc0201c92 <kfree>
    ret = -E_NO_MEM;
ffffffffc0204804:	5571                	li	a0,-4
    return ret;
ffffffffc0204806:	bf25                	j	ffffffffc020473e <do_fork+0x272>
    int ret = -E_NO_FREE_PROC;
ffffffffc0204808:	556d                	li	a0,-5
ffffffffc020480a:	bf15                	j	ffffffffc020473e <do_fork+0x272>
    return last_pid;
ffffffffc020480c:	00082503          	lw	a0,0(a6)
ffffffffc0204810:	b5f1                	j	ffffffffc02046dc <do_fork+0x210>
    return KADDR(page2pa(page));
ffffffffc0204812:	00002617          	auipc	a2,0x2
ffffffffc0204816:	22660613          	addi	a2,a2,550 # ffffffffc0206a38 <default_pmm_manager+0x38>
ffffffffc020481a:	07100593          	li	a1,113
ffffffffc020481e:	00002517          	auipc	a0,0x2
ffffffffc0204822:	24250513          	addi	a0,a0,578 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0204826:	c2dfb0ef          	jal	ra,ffffffffc0200452 <__panic>
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc020482a:	00002617          	auipc	a2,0x2
ffffffffc020482e:	2b660613          	addi	a2,a2,694 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc0204832:	1b300593          	li	a1,435
ffffffffc0204836:	00003517          	auipc	a0,0x3
ffffffffc020483a:	c2a50513          	addi	a0,a0,-982 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc020483e:	c15fb0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0204842:	00002617          	auipc	a2,0x2
ffffffffc0204846:	2c660613          	addi	a2,a2,710 # ffffffffc0206b08 <default_pmm_manager+0x108>
ffffffffc020484a:	06900593          	li	a1,105
ffffffffc020484e:	00002517          	auipc	a0,0x2
ffffffffc0204852:	21250513          	addi	a0,a0,530 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0204856:	bfdfb0ef          	jal	ra,ffffffffc0200452 <__panic>
    return pa2page(PADDR(kva));
ffffffffc020485a:	00002617          	auipc	a2,0x2
ffffffffc020485e:	28660613          	addi	a2,a2,646 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc0204862:	07700593          	li	a1,119
ffffffffc0204866:	00002517          	auipc	a0,0x2
ffffffffc020486a:	1fa50513          	addi	a0,a0,506 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc020486e:	be5fb0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0204872 <kernel_thread>:
{
ffffffffc0204872:	7129                	addi	sp,sp,-320
ffffffffc0204874:	fa22                	sd	s0,304(sp)
ffffffffc0204876:	f626                	sd	s1,296(sp)
ffffffffc0204878:	f24a                	sd	s2,288(sp)
ffffffffc020487a:	84ae                	mv	s1,a1
ffffffffc020487c:	892a                	mv	s2,a0
ffffffffc020487e:	8432                	mv	s0,a2
    memset(&tf, 0, sizeof(tf));
ffffffffc0204880:	4581                	li	a1,0
ffffffffc0204882:	12000613          	li	a2,288
ffffffffc0204886:	850a                	mv	a0,sp
{
ffffffffc0204888:	fe06                	sd	ra,312(sp)
    memset(&tf, 0, sizeof(tf));
ffffffffc020488a:	468010ef          	jal	ra,ffffffffc0205cf2 <memset>
    tf.gpr.s0 = (uintptr_t)fn;    // kernel_thread_entry 之后会 jalr s0
ffffffffc020488e:	e0ca                	sd	s2,64(sp)
    tf.gpr.s1 = (uintptr_t)arg;   // kernel_thread_entry 会 move a0, s1
ffffffffc0204890:	e4a6                	sd	s1,72(sp)
    tf.status = read_csr(sstatus);
ffffffffc0204892:	100027f3          	csrr	a5,sstatus
    tf.status &= ~SSTATUS_SIE;    // 处理期间关中断
ffffffffc0204896:	9bf5                	andi	a5,a5,-3
ffffffffc0204898:	1207e793          	ori	a5,a5,288
ffffffffc020489c:	e23e                	sd	a5,256(sp)
    return do_fork(clone_flags, 0, &tf);      // stack=0：内核线程不复制用户栈
ffffffffc020489e:	860a                	mv	a2,sp
ffffffffc02048a0:	8522                	mv	a0,s0
    tf.epc = (uintptr_t)kernel_thread_entry;  // 第一次返回的入口
ffffffffc02048a2:	fffff797          	auipc	a5,0xfffff
ffffffffc02048a6:	64078793          	addi	a5,a5,1600 # ffffffffc0203ee2 <kernel_thread_entry>
    return do_fork(clone_flags, 0, &tf);      // stack=0：内核线程不复制用户栈
ffffffffc02048aa:	4581                	li	a1,0
    tf.epc = (uintptr_t)kernel_thread_entry;  // 第一次返回的入口
ffffffffc02048ac:	e63e                	sd	a5,264(sp)
    return do_fork(clone_flags, 0, &tf);      // stack=0：内核线程不复制用户栈
ffffffffc02048ae:	c1fff0ef          	jal	ra,ffffffffc02044cc <do_fork>
}
ffffffffc02048b2:	70f2                	ld	ra,312(sp)
ffffffffc02048b4:	7452                	ld	s0,304(sp)
ffffffffc02048b6:	74b2                	ld	s1,296(sp)
ffffffffc02048b8:	7912                	ld	s2,288(sp)
ffffffffc02048ba:	6131                	addi	sp,sp,320
ffffffffc02048bc:	8082                	ret

ffffffffc02048be <proc_init>:
{
ffffffffc02048be:	7179                	addi	sp,sp,-48
ffffffffc02048c0:	ec26                	sd	s1,24(sp)
    elm->prev = elm->next = elm;
ffffffffc02048c2:	000c2797          	auipc	a5,0xc2
ffffffffc02048c6:	28678793          	addi	a5,a5,646 # ffffffffc02c6b48 <proc_list>
ffffffffc02048ca:	f406                	sd	ra,40(sp)
ffffffffc02048cc:	f022                	sd	s0,32(sp)
ffffffffc02048ce:	e84a                	sd	s2,16(sp)
ffffffffc02048d0:	e44e                	sd	s3,8(sp)
ffffffffc02048d2:	000be497          	auipc	s1,0xbe
ffffffffc02048d6:	26648493          	addi	s1,s1,614 # ffffffffc02c2b38 <hash_list>
ffffffffc02048da:	e79c                	sd	a5,8(a5)
ffffffffc02048dc:	e39c                	sd	a5,0(a5)
    for (i = 0; i < HASH_LIST_SIZE; i++)
ffffffffc02048de:	000c2717          	auipc	a4,0xc2
ffffffffc02048e2:	25a70713          	addi	a4,a4,602 # ffffffffc02c6b38 <name.2>
ffffffffc02048e6:	87a6                	mv	a5,s1
ffffffffc02048e8:	e79c                	sd	a5,8(a5)
ffffffffc02048ea:	e39c                	sd	a5,0(a5)
ffffffffc02048ec:	07c1                	addi	a5,a5,16
ffffffffc02048ee:	fef71de3          	bne	a4,a5,ffffffffc02048e8 <proc_init+0x2a>
    if ((idleproc = alloc_proc()) == NULL)
ffffffffc02048f2:	e06ff0ef          	jal	ra,ffffffffc0203ef8 <alloc_proc>
ffffffffc02048f6:	000c2917          	auipc	s2,0xc2
ffffffffc02048fa:	2fa90913          	addi	s2,s2,762 # ffffffffc02c6bf0 <idleproc>
ffffffffc02048fe:	00a93023          	sd	a0,0(s2)
ffffffffc0204902:	10050163          	beqz	a0,ffffffffc0204a04 <proc_init+0x146>
    idleproc->state = PROC_RUNNABLE;
ffffffffc0204906:	4789                	li	a5,2
    idleproc->need_resched = 1;            // 第一次调度立即让出
ffffffffc0204908:	4405                	li	s0,1
    idleproc->state = PROC_RUNNABLE;
ffffffffc020490a:	e11c                	sd	a5,0(a0)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc020490c:	0b450993          	addi	s3,a0,180
    idleproc->kstack = (uintptr_t)bootstack;  // idle 直接用 boot 栈
ffffffffc0204910:	00004797          	auipc	a5,0x4
ffffffffc0204914:	6f078793          	addi	a5,a5,1776 # ffffffffc0209000 <bootstack>
ffffffffc0204918:	e91c                	sd	a5,16(a0)
    idleproc->need_resched = 1;            // 第一次调度立即让出
ffffffffc020491a:	ed00                	sd	s0,24(a0)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc020491c:	4641                	li	a2,16
ffffffffc020491e:	4581                	li	a1,0
ffffffffc0204920:	854e                	mv	a0,s3
ffffffffc0204922:	3d0010ef          	jal	ra,ffffffffc0205cf2 <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204926:	463d                	li	a2,15
ffffffffc0204928:	00003597          	auipc	a1,0x3
ffffffffc020492c:	bc058593          	addi	a1,a1,-1088 # ffffffffc02074e8 <default_pmm_manager+0xae8>
ffffffffc0204930:	854e                	mv	a0,s3
ffffffffc0204932:	3d2010ef          	jal	ra,ffffffffc0205d04 <memcpy>
    current = idleproc;                    // 当前进程设为 idle（不入 proc_list）
ffffffffc0204936:	00093783          	ld	a5,0(s2)
    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc020493a:	4601                	li	a2,0
ffffffffc020493c:	00003597          	auipc	a1,0x3
ffffffffc0204940:	bb458593          	addi	a1,a1,-1100 # ffffffffc02074f0 <default_pmm_manager+0xaf0>
ffffffffc0204944:	00000517          	auipc	a0,0x0
ffffffffc0204948:	3d650513          	addi	a0,a0,982 # ffffffffc0204d1a <init_main>
    nr_process = 1;
ffffffffc020494c:	000c2717          	auipc	a4,0xc2
ffffffffc0204950:	2a872a23          	sw	s0,692(a4) # ffffffffc02c6c00 <nr_process>
    current = idleproc;                    // 当前进程设为 idle（不入 proc_list）
ffffffffc0204954:	000c2717          	auipc	a4,0xc2
ffffffffc0204958:	28f73a23          	sd	a5,660(a4) # ffffffffc02c6be8 <current>
    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc020495c:	f17ff0ef          	jal	ra,ffffffffc0204872 <kernel_thread>
ffffffffc0204960:	842a                	mv	s0,a0
    if (pid <= 0)
ffffffffc0204962:	08a05563          	blez	a0,ffffffffc02049ec <proc_init+0x12e>
    if (0 < pid && pid < MAX_PID)
ffffffffc0204966:	6789                	lui	a5,0x2
ffffffffc0204968:	fff5071b          	addiw	a4,a0,-1
ffffffffc020496c:	17f9                	addi	a5,a5,-2
ffffffffc020496e:	2501                	sext.w	a0,a0
ffffffffc0204970:	02e7e363          	bltu	a5,a4,ffffffffc0204996 <proc_init+0xd8>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204974:	45a9                	li	a1,10
ffffffffc0204976:	6d7000ef          	jal	ra,ffffffffc020584c <hash32>
ffffffffc020497a:	02051793          	slli	a5,a0,0x20
ffffffffc020497e:	01c7d693          	srli	a3,a5,0x1c
ffffffffc0204982:	96a6                	add	a3,a3,s1
ffffffffc0204984:	87b6                	mv	a5,a3
        while ((le = list_next(le)) != list)
ffffffffc0204986:	a029                	j	ffffffffc0204990 <proc_init+0xd2>
            if (proc->pid == pid)
ffffffffc0204988:	f2c7a703          	lw	a4,-212(a5) # 1f2c <_binary_obj___user_faultread_out_size-0x8014>
ffffffffc020498c:	02870563          	beq	a4,s0,ffffffffc02049b6 <proc_init+0xf8>
    return listelm->next;
ffffffffc0204990:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204992:	fef69be3          	bne	a3,a5,ffffffffc0204988 <proc_init+0xca>
        panic("find initproc failed.\n");
ffffffffc0204996:	00003617          	auipc	a2,0x3
ffffffffc020499a:	b8a60613          	addi	a2,a2,-1142 # ffffffffc0207520 <default_pmm_manager+0xb20>
ffffffffc020499e:	15600593          	li	a1,342
ffffffffc02049a2:	00003517          	auipc	a0,0x3
ffffffffc02049a6:	abe50513          	addi	a0,a0,-1346 # ffffffffc0207460 <default_pmm_manager+0xa60>
    initproc = find_proc(pid);             // 从哈希表找回 init 的 PCB
ffffffffc02049aa:	000c2797          	auipc	a5,0xc2
ffffffffc02049ae:	2407b723          	sd	zero,590(a5) # ffffffffc02c6bf8 <initproc>
        panic("find initproc failed.\n");
ffffffffc02049b2:	aa1fb0ef          	jal	ra,ffffffffc0200452 <__panic>
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc02049b6:	fdc78413          	addi	s0,a5,-36
ffffffffc02049ba:	4641                	li	a2,16
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc02049bc:	f2878793          	addi	a5,a5,-216
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc02049c0:	4581                	li	a1,0
ffffffffc02049c2:	8522                	mv	a0,s0
    initproc = find_proc(pid);             // 从哈希表找回 init 的 PCB
ffffffffc02049c4:	000c2717          	auipc	a4,0xc2
ffffffffc02049c8:	22f73a23          	sd	a5,564(a4) # ffffffffc02c6bf8 <initproc>
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc02049cc:	326010ef          	jal	ra,ffffffffc0205cf2 <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc02049d0:	8522                	mv	a0,s0
}
ffffffffc02049d2:	7402                	ld	s0,32(sp)
ffffffffc02049d4:	70a2                	ld	ra,40(sp)
ffffffffc02049d6:	64e2                	ld	s1,24(sp)
ffffffffc02049d8:	6942                	ld	s2,16(sp)
ffffffffc02049da:	69a2                	ld	s3,8(sp)
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc02049dc:	463d                	li	a2,15
ffffffffc02049de:	00003597          	auipc	a1,0x3
ffffffffc02049e2:	b5a58593          	addi	a1,a1,-1190 # ffffffffc0207538 <default_pmm_manager+0xb38>
}
ffffffffc02049e6:	6145                	addi	sp,sp,48
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc02049e8:	31c0106f          	j	ffffffffc0205d04 <memcpy>
        panic("create init_main failed.\n");
ffffffffc02049ec:	00003617          	auipc	a2,0x3
ffffffffc02049f0:	b1460613          	addi	a2,a2,-1260 # ffffffffc0207500 <default_pmm_manager+0xb00>
ffffffffc02049f4:	15300593          	li	a1,339
ffffffffc02049f8:	00003517          	auipc	a0,0x3
ffffffffc02049fc:	a6850513          	addi	a0,a0,-1432 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc0204a00:	a53fb0ef          	jal	ra,ffffffffc0200452 <__panic>
        panic("cannot alloc idleproc.\n");
ffffffffc0204a04:	00003617          	auipc	a2,0x3
ffffffffc0204a08:	acc60613          	addi	a2,a2,-1332 # ffffffffc02074d0 <default_pmm_manager+0xad0>
ffffffffc0204a0c:	14700593          	li	a1,327
ffffffffc0204a10:	00003517          	auipc	a0,0x3
ffffffffc0204a14:	a5050513          	addi	a0,a0,-1456 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc0204a18:	a3bfb0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0204a1c <do_exit>:
{
ffffffffc0204a1c:	7179                	addi	sp,sp,-48
ffffffffc0204a1e:	e44e                	sd	s3,8(sp)
    if (current == idleproc)
ffffffffc0204a20:	000c2997          	auipc	s3,0xc2
ffffffffc0204a24:	1c898993          	addi	s3,s3,456 # ffffffffc02c6be8 <current>
ffffffffc0204a28:	0009b783          	ld	a5,0(s3)
{
ffffffffc0204a2c:	f406                	sd	ra,40(sp)
ffffffffc0204a2e:	f022                	sd	s0,32(sp)
ffffffffc0204a30:	ec26                	sd	s1,24(sp)
ffffffffc0204a32:	e84a                	sd	s2,16(sp)
ffffffffc0204a34:	e052                	sd	s4,0(sp)
    if (current == idleproc)
ffffffffc0204a36:	000c2717          	auipc	a4,0xc2
ffffffffc0204a3a:	1ba73703          	ld	a4,442(a4) # ffffffffc02c6bf0 <idleproc>
ffffffffc0204a3e:	0ce78863          	beq	a5,a4,ffffffffc0204b0e <do_exit+0xf2>
    struct mm_struct *mm = current->mm;
ffffffffc0204a42:	0287b903          	ld	s2,40(a5)
ffffffffc0204a46:	8a2a                	mv	s4,a0
    if (mm != NULL)
ffffffffc0204a48:	04090263          	beqz	s2,ffffffffc0204a8c <do_exit+0x70>
        lock(&(mm->mm_lock));
ffffffffc0204a4c:	03890413          	addi	s0,s2,56
    return __test_and_op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0204a50:	4785                	li	a5,1
ffffffffc0204a52:	40f437af          	amoor.d	a5,a5,(s0)
    while (!try_lock(lock))
ffffffffc0204a56:	8b85                	andi	a5,a5,1
ffffffffc0204a58:	cb81                	beqz	a5,ffffffffc0204a68 <do_exit+0x4c>
ffffffffc0204a5a:	4485                	li	s1,1
        schedule();
ffffffffc0204a5c:	3af000ef          	jal	ra,ffffffffc020560a <schedule>
ffffffffc0204a60:	409437af          	amoor.d	a5,s1,(s0)
    while (!try_lock(lock))
ffffffffc0204a64:	8b85                	andi	a5,a5,1
ffffffffc0204a66:	fbfd                	bnez	a5,ffffffffc0204a5c <do_exit+0x40>
    mm->mm_count -= 1;
ffffffffc0204a68:	03092783          	lw	a5,48(s2)
ffffffffc0204a6c:	fff7871b          	addiw	a4,a5,-1
ffffffffc0204a70:	02e92823          	sw	a4,48(s2)
        if (mm_count_dec(mm) == 0)
ffffffffc0204a74:	cf4d                	beqz	a4,ffffffffc0204b2e <do_exit+0x112>
    return __test_and_op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0204a76:	57f9                	li	a5,-2
ffffffffc0204a78:	03890713          	addi	a4,s2,56
ffffffffc0204a7c:	60f737af          	amoand.d	a5,a5,(a4)
ffffffffc0204a80:	8b85                	andi	a5,a5,1
    if (!test_and_clear_bit(0, lock))
ffffffffc0204a82:	c3e1                	beqz	a5,ffffffffc0204b42 <do_exit+0x126>
        current->mm = NULL;
ffffffffc0204a84:	0009b783          	ld	a5,0(s3)
ffffffffc0204a88:	0207b423          	sd	zero,40(a5)
    current->state = PROC_ZOMBIE;    // 僵尸态，等父进程回收
ffffffffc0204a8c:	0009b783          	ld	a5,0(s3)
ffffffffc0204a90:	470d                	li	a4,3
ffffffffc0204a92:	c398                	sw	a4,0(a5)
    current->exit_code = error_code; // 退出码留给父进程 wait
ffffffffc0204a94:	0f47a423          	sw	s4,232(a5)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204a98:	100027f3          	csrr	a5,sstatus
ffffffffc0204a9c:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204a9e:	4401                	li	s0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204aa0:	e3d9                	bnez	a5,ffffffffc0204b26 <do_exit+0x10a>
        if (current->parent != NULL && current->parent->wait_state == WT_CHILD)
ffffffffc0204aa2:	0009b783          	ld	a5,0(s3)
ffffffffc0204aa6:	7388                	ld	a0,32(a5)
ffffffffc0204aa8:	c901                	beqz	a0,ffffffffc0204ab8 <do_exit+0x9c>
ffffffffc0204aaa:	0ec52703          	lw	a4,236(a0)
ffffffffc0204aae:	800007b7          	lui	a5,0x80000
ffffffffc0204ab2:	0785                	addi	a5,a5,1
ffffffffc0204ab4:	04f70a63          	beq	a4,a5,ffffffffc0204b08 <do_exit+0xec>
        while (current->cptr != NULL)
ffffffffc0204ab8:	0009b603          	ld	a2,0(s3)
ffffffffc0204abc:	7a7c                	ld	a5,240(a2)
ffffffffc0204abe:	c39d                	beqz	a5,ffffffffc0204ae4 <do_exit+0xc8>
            p->parent = initproc;
ffffffffc0204ac0:	000c2697          	auipc	a3,0xc2
ffffffffc0204ac4:	1386b683          	ld	a3,312(a3) # ffffffffc02c6bf8 <initproc>
            current->cptr = p->optr;
ffffffffc0204ac8:	1007b703          	ld	a4,256(a5) # ffffffff80000100 <_binary_obj___user_matrix_out_size+0xffffffff7fff39f0>
ffffffffc0204acc:	fa78                	sd	a4,240(a2)
            p->optr = initproc->cptr;
ffffffffc0204ace:	7af8                	ld	a4,240(a3)
            p->parent = initproc;
ffffffffc0204ad0:	f394                	sd	a3,32(a5)
            p->optr = initproc->cptr;
ffffffffc0204ad2:	10e7b023          	sd	a4,256(a5)
            if (p->optr != NULL)
ffffffffc0204ad6:	c311                	beqz	a4,ffffffffc0204ada <do_exit+0xbe>
                p->optr->yptr = p;
ffffffffc0204ad8:	ff7c                	sd	a5,248(a4)
            initproc->cptr = p;
ffffffffc0204ada:	fafc                	sd	a5,240(a3)
            p->yptr = NULL;
ffffffffc0204adc:	0e07bc23          	sd	zero,248(a5)
        while (current->cptr != NULL)
ffffffffc0204ae0:	7a7c                	ld	a5,240(a2)
ffffffffc0204ae2:	f3fd                	bnez	a5,ffffffffc0204ac8 <do_exit+0xac>
    if (flag)
ffffffffc0204ae4:	ec19                	bnez	s0,ffffffffc0204b02 <do_exit+0xe6>
    schedule();   // 切走，不再回来
ffffffffc0204ae6:	325000ef          	jal	ra,ffffffffc020560a <schedule>
    panic("do_exit should never return.\n");
ffffffffc0204aea:	00003617          	auipc	a2,0x3
ffffffffc0204aee:	a6660613          	addi	a2,a2,-1434 # ffffffffc0207550 <default_pmm_manager+0xb50>
ffffffffc0204af2:	34200593          	li	a1,834
ffffffffc0204af6:	00003517          	auipc	a0,0x3
ffffffffc0204afa:	96a50513          	addi	a0,a0,-1686 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc0204afe:	955fb0ef          	jal	ra,ffffffffc0200452 <__panic>
        intr_enable();
ffffffffc0204b02:	e67fb0ef          	jal	ra,ffffffffc0200968 <intr_enable>
ffffffffc0204b06:	b7c5                	j	ffffffffc0204ae6 <do_exit+0xca>
            wakeup_proc(current->parent);
ffffffffc0204b08:	251000ef          	jal	ra,ffffffffc0205558 <wakeup_proc>
ffffffffc0204b0c:	b775                	j	ffffffffc0204ab8 <do_exit+0x9c>
        panic("idleproc exit.\n");   // idle 是调度兜底，不能退出
ffffffffc0204b0e:	00003617          	auipc	a2,0x3
ffffffffc0204b12:	a3260613          	addi	a2,a2,-1486 # ffffffffc0207540 <default_pmm_manager+0xb40>
ffffffffc0204b16:	31700593          	li	a1,791
ffffffffc0204b1a:	00003517          	auipc	a0,0x3
ffffffffc0204b1e:	94650513          	addi	a0,a0,-1722 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc0204b22:	931fb0ef          	jal	ra,ffffffffc0200452 <__panic>
        intr_disable();
ffffffffc0204b26:	e49fb0ef          	jal	ra,ffffffffc020096e <intr_disable>
        return 1;
ffffffffc0204b2a:	4405                	li	s0,1
ffffffffc0204b2c:	bf9d                	j	ffffffffc0204aa2 <do_exit+0x86>
            exit_mmap(mm);
ffffffffc0204b2e:	854a                	mv	a0,s2
ffffffffc0204b30:	f53fe0ef          	jal	ra,ffffffffc0203a82 <exit_mmap>
            put_pgdir(mm);
ffffffffc0204b34:	854a                	mv	a0,s2
ffffffffc0204b36:	c20ff0ef          	jal	ra,ffffffffc0203f56 <put_pgdir>
            mm_destroy(mm);
ffffffffc0204b3a:	854a                	mv	a0,s2
ffffffffc0204b3c:	c11fe0ef          	jal	ra,ffffffffc020374c <mm_destroy>
ffffffffc0204b40:	bf1d                	j	ffffffffc0204a76 <do_exit+0x5a>
        panic("Unlock failed.\n");
ffffffffc0204b42:	00003617          	auipc	a2,0x3
ffffffffc0204b46:	8ce60613          	addi	a2,a2,-1842 # ffffffffc0207410 <default_pmm_manager+0xa10>
ffffffffc0204b4a:	04000593          	li	a1,64
ffffffffc0204b4e:	00003517          	auipc	a0,0x3
ffffffffc0204b52:	8d250513          	addi	a0,a0,-1838 # ffffffffc0207420 <default_pmm_manager+0xa20>
ffffffffc0204b56:	8fdfb0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0204b5a <do_wait>:
{
ffffffffc0204b5a:	715d                	addi	sp,sp,-80
ffffffffc0204b5c:	e062                	sd	s8,0(sp)
    struct mm_struct *mm = current->mm;
ffffffffc0204b5e:	000c2c17          	auipc	s8,0xc2
ffffffffc0204b62:	08ac0c13          	addi	s8,s8,138 # ffffffffc02c6be8 <current>
ffffffffc0204b66:	000c3783          	ld	a5,0(s8)
{
ffffffffc0204b6a:	f84a                	sd	s2,48(sp)
ffffffffc0204b6c:	f052                	sd	s4,32(sp)
ffffffffc0204b6e:	e85a                	sd	s6,16(sp)
ffffffffc0204b70:	e486                	sd	ra,72(sp)
ffffffffc0204b72:	e0a2                	sd	s0,64(sp)
ffffffffc0204b74:	fc26                	sd	s1,56(sp)
ffffffffc0204b76:	f44e                	sd	s3,40(sp)
ffffffffc0204b78:	ec56                	sd	s5,24(sp)
ffffffffc0204b7a:	e45e                	sd	s7,8(sp)
    struct mm_struct *mm = current->mm;
ffffffffc0204b7c:	0287bb03          	ld	s6,40(a5)
{
ffffffffc0204b80:	892a                	mv	s2,a0
ffffffffc0204b82:	8a2e                	mv	s4,a1
    if (pid != 0)
ffffffffc0204b84:	10051563          	bnez	a0,ffffffffc0204c8e <do_wait+0x134>
        current->wait_state = WT_CHILD;
ffffffffc0204b88:	800009b7          	lui	s3,0x80000
ffffffffc0204b8c:	000c2497          	auipc	s1,0xc2
ffffffffc0204b90:	fbc48493          	addi	s1,s1,-68 # ffffffffc02c6b48 <proc_list>
            if (proc->state == PROC_ZOMBIE)   // 找到僵尸子进程
ffffffffc0204b94:	4b8d                	li	s7,3
            haskid = 1;
ffffffffc0204b96:	4a85                	li	s5,1
        current->wait_state = WT_CHILD;
ffffffffc0204b98:	0985                	addi	s3,s3,1
ffffffffc0204b9a:	6480                	ld	s0,8(s1)
        while ((le = list_next(le)) != &proc_list)
ffffffffc0204b9c:	10940063          	beq	s0,s1,ffffffffc0204c9c <do_wait+0x142>
            if (proc->parent != current)   // 跳过别人的孩子
ffffffffc0204ba0:	000c3703          	ld	a4,0(s8)
        bool haskid = 0;
ffffffffc0204ba4:	4681                	li	a3,0
ffffffffc0204ba6:	a021                	j	ffffffffc0204bae <do_wait+0x54>
ffffffffc0204ba8:	6400                	ld	s0,8(s0)
        while ((le = list_next(le)) != &proc_list)
ffffffffc0204baa:	02940463          	beq	s0,s1,ffffffffc0204bd2 <do_wait+0x78>
            if (proc->parent != current)   // 跳过别人的孩子
ffffffffc0204bae:	f5843783          	ld	a5,-168(s0)
ffffffffc0204bb2:	fee79be3          	bne	a5,a4,ffffffffc0204ba8 <do_wait+0x4e>
            if (pid != 0 && proc->pid != pid)
ffffffffc0204bb6:	00090663          	beqz	s2,ffffffffc0204bc2 <do_wait+0x68>
ffffffffc0204bba:	f3c42783          	lw	a5,-196(s0)
ffffffffc0204bbe:	ff2795e3          	bne	a5,s2,ffffffffc0204ba8 <do_wait+0x4e>
            if (proc->state == PROC_ZOMBIE)   // 找到僵尸子进程
ffffffffc0204bc2:	f3842783          	lw	a5,-200(s0)
ffffffffc0204bc6:	03778663          	beq	a5,s7,ffffffffc0204bf2 <do_wait+0x98>
ffffffffc0204bca:	6400                	ld	s0,8(s0)
            haskid = 1;
ffffffffc0204bcc:	4685                	li	a3,1
        while ((le = list_next(le)) != &proc_list)
ffffffffc0204bce:	fe9410e3          	bne	s0,s1,ffffffffc0204bae <do_wait+0x54>
        if (!haskid)   // 没有符合条件的子进程
ffffffffc0204bd2:	c6e9                	beqz	a3,ffffffffc0204c9c <do_wait+0x142>
        current->state = PROC_SLEEPING;
ffffffffc0204bd4:	01572023          	sw	s5,0(a4)
        current->wait_state = WT_CHILD;
ffffffffc0204bd8:	0f372623          	sw	s3,236(a4)
        schedule();
ffffffffc0204bdc:	22f000ef          	jal	ra,ffffffffc020560a <schedule>
        if (current->flags & PF_EXITING)
ffffffffc0204be0:	000c3783          	ld	a5,0(s8)
ffffffffc0204be4:	0b07a783          	lw	a5,176(a5)
ffffffffc0204be8:	8b85                	andi	a5,a5,1
ffffffffc0204bea:	dbc5                	beqz	a5,ffffffffc0204b9a <do_wait+0x40>
            do_exit(-E_KILLED);
ffffffffc0204bec:	555d                	li	a0,-9
ffffffffc0204bee:	e2fff0ef          	jal	ra,ffffffffc0204a1c <do_exit>
                if (code_store != NULL &&
ffffffffc0204bf2:	000a0a63          	beqz	s4,ffffffffc0204c06 <do_wait+0xac>
                    !copy_to_user(mm, code_store, &proc->exit_code, sizeof(int)))
ffffffffc0204bf6:	4691                	li	a3,4
ffffffffc0204bf8:	02040613          	addi	a2,s0,32
ffffffffc0204bfc:	85d2                	mv	a1,s4
ffffffffc0204bfe:	855a                	mv	a0,s6
ffffffffc0204c00:	ab0ff0ef          	jal	ra,ffffffffc0203eb0 <copy_to_user>
                if (code_store != NULL &&
ffffffffc0204c04:	c16d                	beqz	a0,ffffffffc0204ce6 <do_wait+0x18c>
    __list_del(listelm->prev, listelm->next);
ffffffffc0204c06:	6010                	ld	a2,0(s0)
ffffffffc0204c08:	6414                	ld	a3,8(s0)
    if (proc->optr != NULL)
ffffffffc0204c0a:	7c18                	ld	a4,56(s0)
        proc->optr->yptr = proc->yptr;
ffffffffc0204c0c:	781c                	ld	a5,48(s0)
    prev->next = next;
ffffffffc0204c0e:	e614                	sd	a3,8(a2)
    next->prev = prev;
ffffffffc0204c10:	e290                	sd	a2,0(a3)
    if (proc->optr != NULL)
ffffffffc0204c12:	c319                	beqz	a4,ffffffffc0204c18 <do_wait+0xbe>
        proc->optr->yptr = proc->yptr;
ffffffffc0204c14:	ff7c                	sd	a5,248(a4)
    if (proc->yptr != NULL)
ffffffffc0204c16:	781c                	ld	a5,48(s0)
ffffffffc0204c18:	c7c1                	beqz	a5,ffffffffc0204ca0 <do_wait+0x146>
        proc->yptr->optr = proc->optr;
ffffffffc0204c1a:	10e7b023          	sd	a4,256(a5)
    nr_process--;
ffffffffc0204c1e:	000c2717          	auipc	a4,0xc2
ffffffffc0204c22:	fe270713          	addi	a4,a4,-30 # ffffffffc02c6c00 <nr_process>
ffffffffc0204c26:	431c                	lw	a5,0(a4)
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0204c28:	f4843683          	ld	a3,-184(s0)
ffffffffc0204c2c:	c0200637          	lui	a2,0xc0200
    nr_process--;
ffffffffc0204c30:	37fd                	addiw	a5,a5,-1
ffffffffc0204c32:	c31c                	sw	a5,0(a4)
ffffffffc0204c34:	0cc6e763          	bltu	a3,a2,ffffffffc0204d02 <do_wait+0x1a8>
ffffffffc0204c38:	000c2797          	auipc	a5,0xc2
ffffffffc0204c3c:	fa87b783          	ld	a5,-88(a5) # ffffffffc02c6be0 <va_pa_offset>
ffffffffc0204c40:	8e9d                	sub	a3,a3,a5
    if (PPN(pa) >= npage)
ffffffffc0204c42:	82b1                	srli	a3,a3,0xc
ffffffffc0204c44:	000c2797          	auipc	a5,0xc2
ffffffffc0204c48:	f847b783          	ld	a5,-124(a5) # ffffffffc02c6bc8 <npage>
ffffffffc0204c4c:	08f6ff63          	bgeu	a3,a5,ffffffffc0204cea <do_wait+0x190>
    return &pages[PPN(pa) - nbase];
ffffffffc0204c50:	00003517          	auipc	a0,0x3
ffffffffc0204c54:	5e853503          	ld	a0,1512(a0) # ffffffffc0208238 <nbase>
ffffffffc0204c58:	8e89                	sub	a3,a3,a0
ffffffffc0204c5a:	069a                	slli	a3,a3,0x6
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0204c5c:	000c2517          	auipc	a0,0xc2
ffffffffc0204c60:	f7453503          	ld	a0,-140(a0) # ffffffffc02c6bd0 <pages>
ffffffffc0204c64:	9536                	add	a0,a0,a3
ffffffffc0204c66:	4589                	li	a1,2
ffffffffc0204c68:	996fd0ef          	jal	ra,ffffffffc0201dfe <free_pages>
                kfree(proc);          // 释放子进程 PCB
ffffffffc0204c6c:	f3840513          	addi	a0,s0,-200
ffffffffc0204c70:	822fd0ef          	jal	ra,ffffffffc0201c92 <kfree>
                return 0;
ffffffffc0204c74:	4501                	li	a0,0
}
ffffffffc0204c76:	60a6                	ld	ra,72(sp)
ffffffffc0204c78:	6406                	ld	s0,64(sp)
ffffffffc0204c7a:	74e2                	ld	s1,56(sp)
ffffffffc0204c7c:	7942                	ld	s2,48(sp)
ffffffffc0204c7e:	79a2                	ld	s3,40(sp)
ffffffffc0204c80:	7a02                	ld	s4,32(sp)
ffffffffc0204c82:	6ae2                	ld	s5,24(sp)
ffffffffc0204c84:	6b42                	ld	s6,16(sp)
ffffffffc0204c86:	6ba2                	ld	s7,8(sp)
ffffffffc0204c88:	6c02                	ld	s8,0(sp)
ffffffffc0204c8a:	6161                	addi	sp,sp,80
ffffffffc0204c8c:	8082                	ret
    if (0 < pid && pid < MAX_PID)
ffffffffc0204c8e:	6789                	lui	a5,0x2
ffffffffc0204c90:	fff5071b          	addiw	a4,a0,-1
ffffffffc0204c94:	17f9                	addi	a5,a5,-2
ffffffffc0204c96:	2501                	sext.w	a0,a0
ffffffffc0204c98:	00e7f863          	bgeu	a5,a4,ffffffffc0204ca8 <do_wait+0x14e>
            return -E_BAD_PROC;
ffffffffc0204c9c:	5579                	li	a0,-2
ffffffffc0204c9e:	bfe1                	j	ffffffffc0204c76 <do_wait+0x11c>
        proc->parent->cptr = proc->optr;
ffffffffc0204ca0:	f5843783          	ld	a5,-168(s0)
ffffffffc0204ca4:	fbf8                	sd	a4,240(a5)
ffffffffc0204ca6:	bfa5                	j	ffffffffc0204c1e <do_wait+0xc4>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204ca8:	45a9                	li	a1,10
ffffffffc0204caa:	3a3000ef          	jal	ra,ffffffffc020584c <hash32>
ffffffffc0204cae:	02051793          	slli	a5,a0,0x20
ffffffffc0204cb2:	01c7d693          	srli	a3,a5,0x1c
ffffffffc0204cb6:	000be797          	auipc	a5,0xbe
ffffffffc0204cba:	e8278793          	addi	a5,a5,-382 # ffffffffc02c2b38 <hash_list>
ffffffffc0204cbe:	96be                	add	a3,a3,a5
ffffffffc0204cc0:	87b6                	mv	a5,a3
        while ((le = list_next(le)) != list)
ffffffffc0204cc2:	a029                	j	ffffffffc0204ccc <do_wait+0x172>
            if (proc->pid == pid)
ffffffffc0204cc4:	f2c7a703          	lw	a4,-212(a5)
ffffffffc0204cc8:	01270763          	beq	a4,s2,ffffffffc0204cd6 <do_wait+0x17c>
    return listelm->next;
ffffffffc0204ccc:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204cce:	fef69be3          	bne	a3,a5,ffffffffc0204cc4 <do_wait+0x16a>
            return -E_BAD_PROC;
ffffffffc0204cd2:	5579                	li	a0,-2
ffffffffc0204cd4:	b74d                	j	ffffffffc0204c76 <do_wait+0x11c>
        if (proc == NULL || proc->parent != current)  // 只能等自己的子进程
ffffffffc0204cd6:	f487b703          	ld	a4,-184(a5)
ffffffffc0204cda:	000c3783          	ld	a5,0(s8)
ffffffffc0204cde:	eaf705e3          	beq	a4,a5,ffffffffc0204b88 <do_wait+0x2e>
            return -E_BAD_PROC;
ffffffffc0204ce2:	5579                	li	a0,-2
ffffffffc0204ce4:	bf49                	j	ffffffffc0204c76 <do_wait+0x11c>
                    return -E_INVAL;
ffffffffc0204ce6:	5575                	li	a0,-3
ffffffffc0204ce8:	b779                	j	ffffffffc0204c76 <do_wait+0x11c>
        panic("pa2page called with invalid pa");
ffffffffc0204cea:	00002617          	auipc	a2,0x2
ffffffffc0204cee:	e1e60613          	addi	a2,a2,-482 # ffffffffc0206b08 <default_pmm_manager+0x108>
ffffffffc0204cf2:	06900593          	li	a1,105
ffffffffc0204cf6:	00002517          	auipc	a0,0x2
ffffffffc0204cfa:	d6a50513          	addi	a0,a0,-662 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0204cfe:	f54fb0ef          	jal	ra,ffffffffc0200452 <__panic>
    return pa2page(PADDR(kva));
ffffffffc0204d02:	00002617          	auipc	a2,0x2
ffffffffc0204d06:	dde60613          	addi	a2,a2,-546 # ffffffffc0206ae0 <default_pmm_manager+0xe0>
ffffffffc0204d0a:	07700593          	li	a1,119
ffffffffc0204d0e:	00002517          	auipc	a0,0x2
ffffffffc0204d12:	d5250513          	addi	a0,a0,-686 # ffffffffc0206a60 <default_pmm_manager+0x60>
ffffffffc0204d16:	f3cfb0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0204d1a <init_main>:
 *   3. do_wait(pid) 等用户进程退出并回收
 *   4. 打印 all user-mode processes have quit. / init check memory pass.
 */
static int
init_main(void *arg)
{
ffffffffc0204d1a:	1101                	addi	sp,sp,-32
ffffffffc0204d1c:	e822                	sd	s0,16(sp)
ffffffffc0204d1e:	e426                	sd	s1,8(sp)
ffffffffc0204d20:	842a                	mv	s0,a0
    cprintf("this initproc, pid = %d, name = \"%s\"\n",
            current->pid, get_proc_name(current));
ffffffffc0204d22:	000c2497          	auipc	s1,0xc2
ffffffffc0204d26:	ec64b483          	ld	s1,-314(s1) # ffffffffc02c6be8 <current>
    memset(name, 0, sizeof(name));
ffffffffc0204d2a:	4641                	li	a2,16
ffffffffc0204d2c:	4581                	li	a1,0
ffffffffc0204d2e:	000c2517          	auipc	a0,0xc2
ffffffffc0204d32:	e0a50513          	addi	a0,a0,-502 # ffffffffc02c6b38 <name.2>
{
ffffffffc0204d36:	ec06                	sd	ra,24(sp)
ffffffffc0204d38:	e04a                	sd	s2,0(sp)
    cprintf("this initproc, pid = %d, name = \"%s\"\n",
ffffffffc0204d3a:	0044a903          	lw	s2,4(s1)
    memset(name, 0, sizeof(name));
ffffffffc0204d3e:	7b5000ef          	jal	ra,ffffffffc0205cf2 <memset>
    return memcpy(name, proc->name, PROC_NAME_LEN);
ffffffffc0204d42:	463d                	li	a2,15
ffffffffc0204d44:	0b448593          	addi	a1,s1,180
ffffffffc0204d48:	000c2517          	auipc	a0,0xc2
ffffffffc0204d4c:	df050513          	addi	a0,a0,-528 # ffffffffc02c6b38 <name.2>
ffffffffc0204d50:	7b5000ef          	jal	ra,ffffffffc0205d04 <memcpy>
ffffffffc0204d54:	862a                	mv	a2,a0
    cprintf("this initproc, pid = %d, name = \"%s\"\n",
ffffffffc0204d56:	85ca                	mv	a1,s2
ffffffffc0204d58:	00003517          	auipc	a0,0x3
ffffffffc0204d5c:	81850513          	addi	a0,a0,-2024 # ffffffffc0207570 <default_pmm_manager+0xb70>
ffffffffc0204d60:	c38fb0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("To U: \"%s\".\n", (const char *)arg);
ffffffffc0204d64:	85a2                	mv	a1,s0
ffffffffc0204d66:	00003517          	auipc	a0,0x3
ffffffffc0204d6a:	83250513          	addi	a0,a0,-1998 # ffffffffc0207598 <default_pmm_manager+0xb98>
ffffffffc0204d6e:	c2afb0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("To U: \"en.., Bye, Bye. :)\n");
ffffffffc0204d72:	00003517          	auipc	a0,0x3
ffffffffc0204d76:	83650513          	addi	a0,a0,-1994 # ffffffffc02075a8 <default_pmm_manager+0xba8>
ffffffffc0204d7a:	c1efb0ef          	jal	ra,ffffffffc0200198 <cprintf>

    // 由 init 再创建一个内核线程，它会在 kernel_execve 里变成用户进程
    int pid = kernel_thread(user_main, NULL, 0);
ffffffffc0204d7e:	4601                	li	a2,0
ffffffffc0204d80:	4581                	li	a1,0
ffffffffc0204d82:	fffff517          	auipc	a0,0xfffff
ffffffffc0204d86:	6d850513          	addi	a0,a0,1752 # ffffffffc020445a <user_main>
ffffffffc0204d8a:	ae9ff0ef          	jal	ra,ffffffffc0204872 <kernel_thread>
    if (pid <= 0)
ffffffffc0204d8e:	02a05863          	blez	a0,ffffffffc0204dbe <init_main+0xa4>
        panic("create user_main failed.\n");
    do_wait(pid, NULL);   // 等第一个用户进程退出并回收
ffffffffc0204d92:	4581                	li	a1,0
ffffffffc0204d94:	dc7ff0ef          	jal	ra,ffffffffc0204b5a <do_wait>

    cprintf("all user-mode processes have quit.\n");
ffffffffc0204d98:	00003517          	auipc	a0,0x3
ffffffffc0204d9c:	85050513          	addi	a0,a0,-1968 # ffffffffc02075e8 <default_pmm_manager+0xbe8>
ffffffffc0204da0:	bf8fb0ef          	jal	ra,ffffffffc0200198 <cprintf>
    cprintf("init check memory pass.\n");
ffffffffc0204da4:	00003517          	auipc	a0,0x3
ffffffffc0204da8:	86c50513          	addi	a0,a0,-1940 # ffffffffc0207610 <default_pmm_manager+0xc10>
ffffffffc0204dac:	becfb0ef          	jal	ra,ffffffffc0200198 <cprintf>
    return 0;
}
ffffffffc0204db0:	60e2                	ld	ra,24(sp)
ffffffffc0204db2:	6442                	ld	s0,16(sp)
ffffffffc0204db4:	64a2                	ld	s1,8(sp)
ffffffffc0204db6:	6902                	ld	s2,0(sp)
ffffffffc0204db8:	4501                	li	a0,0
ffffffffc0204dba:	6105                	addi	sp,sp,32
ffffffffc0204dbc:	8082                	ret
        panic("create user_main failed.\n");
ffffffffc0204dbe:	00003617          	auipc	a2,0x3
ffffffffc0204dc2:	80a60613          	addi	a2,a2,-2038 # ffffffffc02075c8 <default_pmm_manager+0xbc8>
ffffffffc0204dc6:	3b800593          	li	a1,952
ffffffffc0204dca:	00002517          	auipc	a0,0x2
ffffffffc0204dce:	69650513          	addi	a0,a0,1686 # ffffffffc0207460 <default_pmm_manager+0xa60>
ffffffffc0204dd2:	e80fb0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0204dd6 <do_yield>:
    current->need_resched = 1;   // 只打标记，trap() 返回前统一调度
ffffffffc0204dd6:	000c2797          	auipc	a5,0xc2
ffffffffc0204dda:	e127b783          	ld	a5,-494(a5) # ffffffffc02c6be8 <current>
ffffffffc0204dde:	4705                	li	a4,1
ffffffffc0204de0:	ef98                	sd	a4,24(a5)
}
ffffffffc0204de2:	4501                	li	a0,0
ffffffffc0204de4:	8082                	ret

ffffffffc0204de6 <do_kill>:
{
ffffffffc0204de6:	1141                	addi	sp,sp,-16
ffffffffc0204de8:	e406                	sd	ra,8(sp)
ffffffffc0204dea:	e022                	sd	s0,0(sp)
    if (pid <= 0)
ffffffffc0204dec:	02a05f63          	blez	a0,ffffffffc0204e2a <do_kill+0x44>
    if (0 < pid && pid < MAX_PID)
ffffffffc0204df0:	6789                	lui	a5,0x2
ffffffffc0204df2:	fff5071b          	addiw	a4,a0,-1
ffffffffc0204df6:	17f9                	addi	a5,a5,-2
ffffffffc0204df8:	842a                	mv	s0,a0
ffffffffc0204dfa:	2501                	sext.w	a0,a0
ffffffffc0204dfc:	02e7e763          	bltu	a5,a4,ffffffffc0204e2a <do_kill+0x44>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204e00:	45a9                	li	a1,10
ffffffffc0204e02:	24b000ef          	jal	ra,ffffffffc020584c <hash32>
ffffffffc0204e06:	02051793          	slli	a5,a0,0x20
ffffffffc0204e0a:	01c7d513          	srli	a0,a5,0x1c
ffffffffc0204e0e:	000be797          	auipc	a5,0xbe
ffffffffc0204e12:	d2a78793          	addi	a5,a5,-726 # ffffffffc02c2b38 <hash_list>
ffffffffc0204e16:	953e                	add	a0,a0,a5
ffffffffc0204e18:	87aa                	mv	a5,a0
        while ((le = list_next(le)) != list)
ffffffffc0204e1a:	a029                	j	ffffffffc0204e24 <do_kill+0x3e>
            if (proc->pid == pid)
ffffffffc0204e1c:	f2c7a703          	lw	a4,-212(a5)
ffffffffc0204e20:	00870b63          	beq	a4,s0,ffffffffc0204e36 <do_kill+0x50>
ffffffffc0204e24:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204e26:	fef51be3          	bne	a0,a5,ffffffffc0204e1c <do_kill+0x36>
        return -E_INVAL;
ffffffffc0204e2a:	5475                	li	s0,-3
}
ffffffffc0204e2c:	60a2                	ld	ra,8(sp)
ffffffffc0204e2e:	8522                	mv	a0,s0
ffffffffc0204e30:	6402                	ld	s0,0(sp)
ffffffffc0204e32:	0141                	addi	sp,sp,16
ffffffffc0204e34:	8082                	ret
    if (proc == NULL || proc->state == PROC_ZOMBIE)  // 目标不存在或已死
ffffffffc0204e36:	f287a683          	lw	a3,-216(a5)
ffffffffc0204e3a:	470d                	li	a4,3
ffffffffc0204e3c:	fee687e3          	beq	a3,a4,ffffffffc0204e2a <do_kill+0x44>
    proc->flags |= PF_EXITING;        // 打上退出标记
ffffffffc0204e40:	fd87a703          	lw	a4,-40(a5)
    if (proc->state == PROC_SLEEPING) // 睡眠中的进程要唤醒才会进 trap
ffffffffc0204e44:	4605                	li	a2,1
    return 0;
ffffffffc0204e46:	4401                	li	s0,0
    proc->flags |= PF_EXITING;        // 打上退出标记
ffffffffc0204e48:	00176713          	ori	a4,a4,1
ffffffffc0204e4c:	fce7ac23          	sw	a4,-40(a5)
    if (proc->state == PROC_SLEEPING) // 睡眠中的进程要唤醒才会进 trap
ffffffffc0204e50:	fcc69ee3          	bne	a3,a2,ffffffffc0204e2c <do_kill+0x46>
        wakeup_proc(proc);
ffffffffc0204e54:	f2878513          	addi	a0,a5,-216
ffffffffc0204e58:	700000ef          	jal	ra,ffffffffc0205558 <wakeup_proc>
}
ffffffffc0204e5c:	60a2                	ld	ra,8(sp)
ffffffffc0204e5e:	8522                	mv	a0,s0
ffffffffc0204e60:	6402                	ld	s0,0(sp)
ffffffffc0204e62:	0141                	addi	sp,sp,16
ffffffffc0204e64:	8082                	ret

ffffffffc0204e66 <lab6_set_priority>:
{
ffffffffc0204e66:	1141                	addi	sp,sp,-16
ffffffffc0204e68:	e022                	sd	s0,0(sp)
    cprintf("set priority to %d\n", priority);
ffffffffc0204e6a:	85aa                	mv	a1,a0
{
ffffffffc0204e6c:	842a                	mv	s0,a0
    cprintf("set priority to %d\n", priority);
ffffffffc0204e6e:	00002517          	auipc	a0,0x2
ffffffffc0204e72:	7c250513          	addi	a0,a0,1986 # ffffffffc0207630 <default_pmm_manager+0xc30>
{
ffffffffc0204e76:	e406                	sd	ra,8(sp)
    cprintf("set priority to %d\n", priority);
ffffffffc0204e78:	b20fb0ef          	jal	ra,ffffffffc0200198 <cprintf>
        current->lab6_priority = 1;
ffffffffc0204e7c:	000c2797          	auipc	a5,0xc2
ffffffffc0204e80:	d6c7b783          	ld	a5,-660(a5) # ffffffffc02c6be8 <current>
    if (priority == 0)
ffffffffc0204e84:	e801                	bnez	s0,ffffffffc0204e94 <lab6_set_priority+0x2e>
}
ffffffffc0204e86:	60a2                	ld	ra,8(sp)
ffffffffc0204e88:	6402                	ld	s0,0(sp)
        current->lab6_priority = 1;
ffffffffc0204e8a:	4705                	li	a4,1
ffffffffc0204e8c:	14e7a223          	sw	a4,324(a5)
}
ffffffffc0204e90:	0141                	addi	sp,sp,16
ffffffffc0204e92:	8082                	ret
ffffffffc0204e94:	60a2                	ld	ra,8(sp)
        current->lab6_priority = priority;
ffffffffc0204e96:	1487a223          	sw	s0,324(a5)
}
ffffffffc0204e9a:	6402                	ld	s0,0(sp)
ffffffffc0204e9c:	0141                	addi	sp,sp,16
ffffffffc0204e9e:	8082                	ret

ffffffffc0204ea0 <cpu_idle>:

void
cpu_idle(void)
{
ffffffffc0204ea0:	1141                	addi	sp,sp,-16
ffffffffc0204ea2:	e022                	sd	s0,0(sp)
ffffffffc0204ea4:	e406                	sd	ra,8(sp)
ffffffffc0204ea6:	000c2417          	auipc	s0,0xc2
ffffffffc0204eaa:	d4240413          	addi	s0,s0,-702 # ffffffffc02c6be8 <current>
    while (1)
    {
        if (current->need_resched)
ffffffffc0204eae:	6018                	ld	a4,0(s0)
ffffffffc0204eb0:	6f1c                	ld	a5,24(a4)
ffffffffc0204eb2:	dffd                	beqz	a5,ffffffffc0204eb0 <cpu_idle+0x10>
            schedule();
ffffffffc0204eb4:	756000ef          	jal	ra,ffffffffc020560a <schedule>
ffffffffc0204eb8:	bfdd                	j	ffffffffc0204eae <cpu_idle+0xe>

ffffffffc0204eba <proc_run>:
    }
}

void
proc_run(struct proc_struct *proc)
{
ffffffffc0204eba:	7179                	addi	sp,sp,-48
ffffffffc0204ebc:	ec4a                	sd	s2,24(sp)
    if (proc == current)
ffffffffc0204ebe:	000c2917          	auipc	s2,0xc2
ffffffffc0204ec2:	d2a90913          	addi	s2,s2,-726 # ffffffffc02c6be8 <current>
{
ffffffffc0204ec6:	f026                	sd	s1,32(sp)
    if (proc == current)
ffffffffc0204ec8:	00093483          	ld	s1,0(s2)
{
ffffffffc0204ecc:	f406                	sd	ra,40(sp)
ffffffffc0204ece:	e84e                	sd	s3,16(sp)
    if (proc == current)
ffffffffc0204ed0:	02a48863          	beq	s1,a0,ffffffffc0204f00 <proc_run+0x46>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204ed4:	100027f3          	csrr	a5,sstatus
ffffffffc0204ed8:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204eda:	4981                	li	s3,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204edc:	ef9d                	bnez	a5,ffffffffc0204f1a <proc_run+0x60>
    bool intr_flag;
    struct proc_struct *prev = current, *next = proc;
    local_intr_save(intr_flag);
    {
        current = proc;
        write_csr(satp, ((uintptr_t)SATP_MODE_SV39 << 60) |
ffffffffc0204ede:	755c                	ld	a5,168(a0)
ffffffffc0204ee0:	577d                	li	a4,-1
ffffffffc0204ee2:	177e                	slli	a4,a4,0x3f
ffffffffc0204ee4:	83b1                	srli	a5,a5,0xc
        current = proc;
ffffffffc0204ee6:	00a93023          	sd	a0,0(s2)
        write_csr(satp, ((uintptr_t)SATP_MODE_SV39 << 60) |
ffffffffc0204eea:	8fd9                	or	a5,a5,a4
ffffffffc0204eec:	18079073          	csrw	satp,a5
                        (next->pgdir >> RISCV_PGSHIFT));
        switch_to(&(prev->context), &(next->context));
ffffffffc0204ef0:	03050593          	addi	a1,a0,48
ffffffffc0204ef4:	03048513          	addi	a0,s1,48
ffffffffc0204ef8:	02e000ef          	jal	ra,ffffffffc0204f26 <switch_to>
    if (flag)
ffffffffc0204efc:	00099863          	bnez	s3,ffffffffc0204f0c <proc_run+0x52>
    }
    local_intr_restore(intr_flag);
}
ffffffffc0204f00:	70a2                	ld	ra,40(sp)
ffffffffc0204f02:	7482                	ld	s1,32(sp)
ffffffffc0204f04:	6962                	ld	s2,24(sp)
ffffffffc0204f06:	69c2                	ld	s3,16(sp)
ffffffffc0204f08:	6145                	addi	sp,sp,48
ffffffffc0204f0a:	8082                	ret
ffffffffc0204f0c:	70a2                	ld	ra,40(sp)
ffffffffc0204f0e:	7482                	ld	s1,32(sp)
ffffffffc0204f10:	6962                	ld	s2,24(sp)
ffffffffc0204f12:	69c2                	ld	s3,16(sp)
ffffffffc0204f14:	6145                	addi	sp,sp,48
        intr_enable();
ffffffffc0204f16:	a53fb06f          	j	ffffffffc0200968 <intr_enable>
ffffffffc0204f1a:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0204f1c:	a53fb0ef          	jal	ra,ffffffffc020096e <intr_disable>
        return 1;
ffffffffc0204f20:	6522                	ld	a0,8(sp)
ffffffffc0204f22:	4985                	li	s3,1
ffffffffc0204f24:	bf6d                	j	ffffffffc0204ede <proc_run+0x24>

ffffffffc0204f26 <switch_to>:
#include <riscv.h>

.text
.globl switch_to
switch_to:
    STORE ra, 0*REGBYTES(a0)
ffffffffc0204f26:	00153023          	sd	ra,0(a0)
    STORE sp, 1*REGBYTES(a0)
ffffffffc0204f2a:	00253423          	sd	sp,8(a0)
    STORE s0, 2*REGBYTES(a0)
ffffffffc0204f2e:	e900                	sd	s0,16(a0)
    STORE s1, 3*REGBYTES(a0)
ffffffffc0204f30:	ed04                	sd	s1,24(a0)
    STORE s2, 4*REGBYTES(a0)
ffffffffc0204f32:	03253023          	sd	s2,32(a0)
    STORE s3, 5*REGBYTES(a0)
ffffffffc0204f36:	03353423          	sd	s3,40(a0)
    STORE s4, 6*REGBYTES(a0)
ffffffffc0204f3a:	03453823          	sd	s4,48(a0)
    STORE s5, 7*REGBYTES(a0)
ffffffffc0204f3e:	03553c23          	sd	s5,56(a0)
    STORE s6, 8*REGBYTES(a0)
ffffffffc0204f42:	05653023          	sd	s6,64(a0)
    STORE s7, 9*REGBYTES(a0)
ffffffffc0204f46:	05753423          	sd	s7,72(a0)
    STORE s8, 10*REGBYTES(a0)
ffffffffc0204f4a:	05853823          	sd	s8,80(a0)
    STORE s9, 11*REGBYTES(a0)
ffffffffc0204f4e:	05953c23          	sd	s9,88(a0)
    STORE s10, 12*REGBYTES(a0)
ffffffffc0204f52:	07a53023          	sd	s10,96(a0)
    STORE s11, 13*REGBYTES(a0)
ffffffffc0204f56:	07b53423          	sd	s11,104(a0)

    LOAD ra, 0*REGBYTES(a1)
ffffffffc0204f5a:	0005b083          	ld	ra,0(a1)
    LOAD sp, 1*REGBYTES(a1)
ffffffffc0204f5e:	0085b103          	ld	sp,8(a1)
    LOAD s0, 2*REGBYTES(a1)
ffffffffc0204f62:	6980                	ld	s0,16(a1)
    LOAD s1, 3*REGBYTES(a1)
ffffffffc0204f64:	6d84                	ld	s1,24(a1)
    LOAD s2, 4*REGBYTES(a1)
ffffffffc0204f66:	0205b903          	ld	s2,32(a1)
    LOAD s3, 5*REGBYTES(a1)
ffffffffc0204f6a:	0285b983          	ld	s3,40(a1)
    LOAD s4, 6*REGBYTES(a1)
ffffffffc0204f6e:	0305ba03          	ld	s4,48(a1)
    LOAD s5, 7*REGBYTES(a1)
ffffffffc0204f72:	0385ba83          	ld	s5,56(a1)
    LOAD s6, 8*REGBYTES(a1)
ffffffffc0204f76:	0405bb03          	ld	s6,64(a1)
    LOAD s7, 9*REGBYTES(a1)
ffffffffc0204f7a:	0485bb83          	ld	s7,72(a1)
    LOAD s8, 10*REGBYTES(a1)
ffffffffc0204f7e:	0505bc03          	ld	s8,80(a1)
    LOAD s9, 11*REGBYTES(a1)
ffffffffc0204f82:	0585bc83          	ld	s9,88(a1)
    LOAD s10, 12*REGBYTES(a1)
ffffffffc0204f86:	0605bd03          	ld	s10,96(a1)
    LOAD s11, 13*REGBYTES(a1)
ffffffffc0204f8a:	0685bd83          	ld	s11,104(a1)
    ret
ffffffffc0204f8e:	8082                	ret

ffffffffc0204f90 <stride_init>:

static void
stride_init(struct run_queue *rq)
{
    rq->lab6_run_pool = NULL;
    rq->proc_num = 0;
ffffffffc0204f90:	4795                	li	a5,5
ffffffffc0204f92:	1782                	slli	a5,a5,0x20
ffffffffc0204f94:	e91c                	sd	a5,16(a0)
    rq->lab6_run_pool = NULL;
ffffffffc0204f96:	00053c23          	sd	zero,24(a0)
    rq->max_time_slice = MAX_TIME_SLICE;
}
ffffffffc0204f9a:	8082                	ret

ffffffffc0204f9c <stride_pick_next>:
}

static struct proc_struct *
stride_pick_next(struct run_queue *rq)
{
    if (rq->lab6_run_pool == NULL)
ffffffffc0204f9c:	6d1c                	ld	a5,24(a0)
ffffffffc0204f9e:	c395                	beqz	a5,ffffffffc0204fc2 <stride_pick_next+0x26>
        return NULL;
    struct proc_struct *p = le2proc(rq->lab6_run_pool, lab6_run_pool);
    if (p->lab6_priority == 0)
ffffffffc0204fa0:	4fd0                	lw	a2,28(a5)
        p->lab6_stride += BIG_STRIDE;
ffffffffc0204fa2:	80000737          	lui	a4,0x80000
ffffffffc0204fa6:	4f94                	lw	a3,24(a5)
    struct proc_struct *p = le2proc(rq->lab6_run_pool, lab6_run_pool);
ffffffffc0204fa8:	ed878513          	addi	a0,a5,-296
        p->lab6_stride += BIG_STRIDE;
ffffffffc0204fac:	fff74713          	not	a4,a4
    if (p->lab6_priority == 0)
ffffffffc0204fb0:	e601                	bnez	a2,ffffffffc0204fb8 <stride_pick_next+0x1c>
    else
        p->lab6_stride += BIG_STRIDE / p->lab6_priority;
ffffffffc0204fb2:	9f35                	addw	a4,a4,a3
ffffffffc0204fb4:	cf98                	sw	a4,24(a5)
ffffffffc0204fb6:	8082                	ret
ffffffffc0204fb8:	02c7573b          	divuw	a4,a4,a2
ffffffffc0204fbc:	9f35                	addw	a4,a4,a3
ffffffffc0204fbe:	cf98                	sw	a4,24(a5)
ffffffffc0204fc0:	8082                	ret
        return NULL;
ffffffffc0204fc2:	4501                	li	a0,0
    return p;
}
ffffffffc0204fc4:	8082                	ret

ffffffffc0204fc6 <stride_proc_tick>:

static void
stride_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->time_slice > 0)
ffffffffc0204fc6:	1205a783          	lw	a5,288(a1)
ffffffffc0204fca:	00f05563          	blez	a5,ffffffffc0204fd4 <stride_proc_tick+0xe>
        proc->time_slice--;
ffffffffc0204fce:	37fd                	addiw	a5,a5,-1
ffffffffc0204fd0:	12f5a023          	sw	a5,288(a1)
    if (proc->time_slice == 0)
ffffffffc0204fd4:	e399                	bnez	a5,ffffffffc0204fda <stride_proc_tick+0x14>
        proc->need_resched = 1;
ffffffffc0204fd6:	4785                	li	a5,1
ffffffffc0204fd8:	ed9c                	sd	a5,24(a1)
}
ffffffffc0204fda:	8082                	ret

ffffffffc0204fdc <skew_heap_merge.constprop.0>:
{
     a->left = a->right = a->parent = NULL;
}

static inline skew_heap_entry_t *
skew_heap_merge(skew_heap_entry_t *a, skew_heap_entry_t *b,
ffffffffc0204fdc:	7139                	addi	sp,sp,-64
ffffffffc0204fde:	f822                	sd	s0,48(sp)
ffffffffc0204fe0:	fc06                	sd	ra,56(sp)
ffffffffc0204fe2:	f426                	sd	s1,40(sp)
ffffffffc0204fe4:	f04a                	sd	s2,32(sp)
ffffffffc0204fe6:	ec4e                	sd	s3,24(sp)
ffffffffc0204fe8:	e852                	sd	s4,16(sp)
ffffffffc0204fea:	e456                	sd	s5,8(sp)
ffffffffc0204fec:	e05a                	sd	s6,0(sp)
ffffffffc0204fee:	842e                	mv	s0,a1
                compare_f comp)
{
     if (a == NULL) return b;
ffffffffc0204ff0:	c925                	beqz	a0,ffffffffc0205060 <skew_heap_merge.constprop.0+0x84>
ffffffffc0204ff2:	84aa                	mv	s1,a0
     else if (b == NULL) return a;
ffffffffc0204ff4:	c1ed                	beqz	a1,ffffffffc02050d6 <skew_heap_merge.constprop.0+0xfa>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0204ff6:	4d1c                	lw	a5,24(a0)
ffffffffc0204ff8:	4d98                	lw	a4,24(a1)
    else if (c == 0)
ffffffffc0204ffa:	40e786bb          	subw	a3,a5,a4
ffffffffc0204ffe:	0606cc63          	bltz	a3,ffffffffc0205076 <skew_heap_merge.constprop.0+0x9a>
          return a;
     }
     else
     {
          r = b->left;
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205002:	0105b903          	ld	s2,16(a1)
          r = b->left;
ffffffffc0205006:	0085ba03          	ld	s4,8(a1)
     else if (b == NULL) return a;
ffffffffc020500a:	04090763          	beqz	s2,ffffffffc0205058 <skew_heap_merge.constprop.0+0x7c>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc020500e:	01892703          	lw	a4,24(s2)
    else if (c == 0)
ffffffffc0205012:	40e786bb          	subw	a3,a5,a4
ffffffffc0205016:	0c06c263          	bltz	a3,ffffffffc02050da <skew_heap_merge.constprop.0+0xfe>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020501a:	01093983          	ld	s3,16(s2)
          r = b->left;
ffffffffc020501e:	00893a83          	ld	s5,8(s2)
     else if (b == NULL) return a;
ffffffffc0205022:	10098c63          	beqz	s3,ffffffffc020513a <skew_heap_merge.constprop.0+0x15e>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205026:	0189a703          	lw	a4,24(s3) # ffffffff80000018 <_binary_obj___user_matrix_out_size+0xffffffff7fff3908>
    else if (c == 0)
ffffffffc020502a:	9f99                	subw	a5,a5,a4
ffffffffc020502c:	1407c863          	bltz	a5,ffffffffc020517c <skew_heap_merge.constprop.0+0x1a0>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205030:	0109b583          	ld	a1,16(s3)
          r = b->left;
ffffffffc0205034:	0089b483          	ld	s1,8(s3)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205038:	fa5ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          
          b->left = l;
ffffffffc020503c:	00a9b423          	sd	a0,8(s3)
          b->right = r;
ffffffffc0205040:	0099b823          	sd	s1,16(s3)
          if (l) l->parent = b;
ffffffffc0205044:	c119                	beqz	a0,ffffffffc020504a <skew_heap_merge.constprop.0+0x6e>
ffffffffc0205046:	01353023          	sd	s3,0(a0)
          b->left = l;
ffffffffc020504a:	01393423          	sd	s3,8(s2)
          b->right = r;
ffffffffc020504e:	01593823          	sd	s5,16(s2)
          if (l) l->parent = b;
ffffffffc0205052:	0129b023          	sd	s2,0(s3)
ffffffffc0205056:	84ca                	mv	s1,s2
          b->left = l;
ffffffffc0205058:	e404                	sd	s1,8(s0)
          b->right = r;
ffffffffc020505a:	01443823          	sd	s4,16(s0)
          if (l) l->parent = b;
ffffffffc020505e:	e080                	sd	s0,0(s1)
ffffffffc0205060:	8522                	mv	a0,s0

          return b;
     }
}
ffffffffc0205062:	70e2                	ld	ra,56(sp)
ffffffffc0205064:	7442                	ld	s0,48(sp)
ffffffffc0205066:	74a2                	ld	s1,40(sp)
ffffffffc0205068:	7902                	ld	s2,32(sp)
ffffffffc020506a:	69e2                	ld	s3,24(sp)
ffffffffc020506c:	6a42                	ld	s4,16(sp)
ffffffffc020506e:	6aa2                	ld	s5,8(sp)
ffffffffc0205070:	6b02                	ld	s6,0(sp)
ffffffffc0205072:	6121                	addi	sp,sp,64
ffffffffc0205074:	8082                	ret
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205076:	01053903          	ld	s2,16(a0)
          r = a->left;
ffffffffc020507a:	00853a03          	ld	s4,8(a0)
     if (a == NULL) return b;
ffffffffc020507e:	04090863          	beqz	s2,ffffffffc02050ce <skew_heap_merge.constprop.0+0xf2>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205082:	01892783          	lw	a5,24(s2)
    else if (c == 0)
ffffffffc0205086:	40e7873b          	subw	a4,a5,a4
ffffffffc020508a:	08074963          	bltz	a4,ffffffffc020511c <skew_heap_merge.constprop.0+0x140>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020508e:	0105b983          	ld	s3,16(a1)
          r = b->left;
ffffffffc0205092:	0085ba83          	ld	s5,8(a1)
     else if (b == NULL) return a;
ffffffffc0205096:	02098663          	beqz	s3,ffffffffc02050c2 <skew_heap_merge.constprop.0+0xe6>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc020509a:	0189a703          	lw	a4,24(s3)
    else if (c == 0)
ffffffffc020509e:	9f99                	subw	a5,a5,a4
ffffffffc02050a0:	0a07cf63          	bltz	a5,ffffffffc020515e <skew_heap_merge.constprop.0+0x182>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02050a4:	0109b583          	ld	a1,16(s3)
          r = b->left;
ffffffffc02050a8:	0089bb03          	ld	s6,8(s3)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02050ac:	854a                	mv	a0,s2
ffffffffc02050ae:	f2fff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc02050b2:	00a9b423          	sd	a0,8(s3)
          b->right = r;
ffffffffc02050b6:	0169b823          	sd	s6,16(s3)
          if (l) l->parent = b;
ffffffffc02050ba:	894e                	mv	s2,s3
ffffffffc02050bc:	c119                	beqz	a0,ffffffffc02050c2 <skew_heap_merge.constprop.0+0xe6>
ffffffffc02050be:	01253023          	sd	s2,0(a0)
          b->left = l;
ffffffffc02050c2:	01243423          	sd	s2,8(s0)
          b->right = r;
ffffffffc02050c6:	01543823          	sd	s5,16(s0)
          if (l) l->parent = b;
ffffffffc02050ca:	00893023          	sd	s0,0(s2)
          a->left = l;
ffffffffc02050ce:	e480                	sd	s0,8(s1)
          a->right = r;
ffffffffc02050d0:	0144b823          	sd	s4,16(s1)
          if (l) l->parent = a;
ffffffffc02050d4:	e004                	sd	s1,0(s0)
ffffffffc02050d6:	8526                	mv	a0,s1
ffffffffc02050d8:	b769                	j	ffffffffc0205062 <skew_heap_merge.constprop.0+0x86>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02050da:	01053983          	ld	s3,16(a0)
          r = a->left;
ffffffffc02050de:	00853a83          	ld	s5,8(a0)
     if (a == NULL) return b;
ffffffffc02050e2:	02098663          	beqz	s3,ffffffffc020510e <skew_heap_merge.constprop.0+0x132>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc02050e6:	0189a783          	lw	a5,24(s3)
    else if (c == 0)
ffffffffc02050ea:	40e7873b          	subw	a4,a5,a4
ffffffffc02050ee:	04074863          	bltz	a4,ffffffffc020513e <skew_heap_merge.constprop.0+0x162>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02050f2:	01093583          	ld	a1,16(s2)
          r = b->left;
ffffffffc02050f6:	00893b03          	ld	s6,8(s2)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02050fa:	854e                	mv	a0,s3
ffffffffc02050fc:	ee1ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc0205100:	00a93423          	sd	a0,8(s2)
          b->right = r;
ffffffffc0205104:	01693823          	sd	s6,16(s2)
          if (l) l->parent = b;
ffffffffc0205108:	c119                	beqz	a0,ffffffffc020510e <skew_heap_merge.constprop.0+0x132>
ffffffffc020510a:	01253023          	sd	s2,0(a0)
          a->left = l;
ffffffffc020510e:	0124b423          	sd	s2,8(s1)
          a->right = r;
ffffffffc0205112:	0154b823          	sd	s5,16(s1)
          if (l) l->parent = a;
ffffffffc0205116:	00993023          	sd	s1,0(s2)
ffffffffc020511a:	bf3d                	j	ffffffffc0205058 <skew_heap_merge.constprop.0+0x7c>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020511c:	01093503          	ld	a0,16(s2)
          r = a->left;
ffffffffc0205120:	00893983          	ld	s3,8(s2)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205124:	844a                	mv	s0,s2
ffffffffc0205126:	eb7ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc020512a:	00a93423          	sd	a0,8(s2)
          a->right = r;
ffffffffc020512e:	01393823          	sd	s3,16(s2)
          if (l) l->parent = a;
ffffffffc0205132:	dd51                	beqz	a0,ffffffffc02050ce <skew_heap_merge.constprop.0+0xf2>
ffffffffc0205134:	01253023          	sd	s2,0(a0)
ffffffffc0205138:	bf59                	j	ffffffffc02050ce <skew_heap_merge.constprop.0+0xf2>
          if (l) l->parent = b;
ffffffffc020513a:	89a6                	mv	s3,s1
ffffffffc020513c:	b739                	j	ffffffffc020504a <skew_heap_merge.constprop.0+0x6e>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020513e:	0109b503          	ld	a0,16(s3)
          r = a->left;
ffffffffc0205142:	0089bb03          	ld	s6,8(s3)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205146:	85ca                	mv	a1,s2
ffffffffc0205148:	e95ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc020514c:	00a9b423          	sd	a0,8(s3)
          a->right = r;
ffffffffc0205150:	0169b823          	sd	s6,16(s3)
          if (l) l->parent = a;
ffffffffc0205154:	894e                	mv	s2,s3
ffffffffc0205156:	dd45                	beqz	a0,ffffffffc020510e <skew_heap_merge.constprop.0+0x132>
          if (l) l->parent = b;
ffffffffc0205158:	01253023          	sd	s2,0(a0)
ffffffffc020515c:	bf4d                	j	ffffffffc020510e <skew_heap_merge.constprop.0+0x132>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020515e:	01093503          	ld	a0,16(s2)
          r = a->left;
ffffffffc0205162:	00893b03          	ld	s6,8(s2)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205166:	85ce                	mv	a1,s3
ffffffffc0205168:	e75ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc020516c:	00a93423          	sd	a0,8(s2)
          a->right = r;
ffffffffc0205170:	01693823          	sd	s6,16(s2)
          if (l) l->parent = a;
ffffffffc0205174:	d539                	beqz	a0,ffffffffc02050c2 <skew_heap_merge.constprop.0+0xe6>
          if (l) l->parent = b;
ffffffffc0205176:	01253023          	sd	s2,0(a0)
ffffffffc020517a:	b7a1                	j	ffffffffc02050c2 <skew_heap_merge.constprop.0+0xe6>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020517c:	6908                	ld	a0,16(a0)
          r = a->left;
ffffffffc020517e:	0084bb03          	ld	s6,8(s1)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205182:	85ce                	mv	a1,s3
ffffffffc0205184:	e59ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc0205188:	e488                	sd	a0,8(s1)
          a->right = r;
ffffffffc020518a:	0164b823          	sd	s6,16(s1)
          if (l) l->parent = a;
ffffffffc020518e:	d555                	beqz	a0,ffffffffc020513a <skew_heap_merge.constprop.0+0x15e>
ffffffffc0205190:	e104                	sd	s1,0(a0)
ffffffffc0205192:	89a6                	mv	s3,s1
ffffffffc0205194:	bd5d                	j	ffffffffc020504a <skew_heap_merge.constprop.0+0x6e>

ffffffffc0205196 <stride_enqueue>:
    assert(proc->rq == NULL);
ffffffffc0205196:	1085b783          	ld	a5,264(a1)
{
ffffffffc020519a:	7139                	addi	sp,sp,-64
ffffffffc020519c:	fc06                	sd	ra,56(sp)
ffffffffc020519e:	f822                	sd	s0,48(sp)
ffffffffc02051a0:	f426                	sd	s1,40(sp)
ffffffffc02051a2:	f04a                	sd	s2,32(sp)
ffffffffc02051a4:	ec4e                	sd	s3,24(sp)
ffffffffc02051a6:	e852                	sd	s4,16(sp)
ffffffffc02051a8:	e456                	sd	s5,8(sp)
    assert(proc->rq == NULL);
ffffffffc02051aa:	efd5                	bnez	a5,ffffffffc0205266 <stride_enqueue+0xd0>
    rq->lab6_run_pool = skew_heap_insert(rq->lab6_run_pool,
ffffffffc02051ac:	01853903          	ld	s2,24(a0)
     a->left = a->right = a->parent = NULL;
ffffffffc02051b0:	1205b423          	sd	zero,296(a1)
ffffffffc02051b4:	1205bc23          	sd	zero,312(a1)
ffffffffc02051b8:	1205b823          	sd	zero,304(a1)
ffffffffc02051bc:	842e                	mv	s0,a1
ffffffffc02051be:	84aa                	mv	s1,a0
ffffffffc02051c0:	12858593          	addi	a1,a1,296
     if (a == NULL) return b;
ffffffffc02051c4:	00090d63          	beqz	s2,ffffffffc02051de <stride_enqueue+0x48>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc02051c8:	14042703          	lw	a4,320(s0)
ffffffffc02051cc:	01892783          	lw	a5,24(s2)
    else if (c == 0)
ffffffffc02051d0:	9f99                	subw	a5,a5,a4
ffffffffc02051d2:	0207ce63          	bltz	a5,ffffffffc020520e <stride_enqueue+0x78>
          b->left = l;
ffffffffc02051d6:	13243823          	sd	s2,304(s0)
          if (l) l->parent = b;
ffffffffc02051da:	00b93023          	sd	a1,0(s2)
    if (proc->time_slice == 0 || proc->time_slice > rq->max_time_slice)
ffffffffc02051de:	12042783          	lw	a5,288(s0)
    rq->lab6_run_pool = skew_heap_insert(rq->lab6_run_pool,
ffffffffc02051e2:	ec8c                	sd	a1,24(s1)
    if (proc->time_slice == 0 || proc->time_slice > rq->max_time_slice)
ffffffffc02051e4:	48d8                	lw	a4,20(s1)
ffffffffc02051e6:	e38d                	bnez	a5,ffffffffc0205208 <stride_enqueue+0x72>
        proc->time_slice = rq->max_time_slice;
ffffffffc02051e8:	12e42023          	sw	a4,288(s0)
    rq->proc_num++;
ffffffffc02051ec:	489c                	lw	a5,16(s1)
}
ffffffffc02051ee:	70e2                	ld	ra,56(sp)
    proc->rq = rq;
ffffffffc02051f0:	10943423          	sd	s1,264(s0)
}
ffffffffc02051f4:	7442                	ld	s0,48(sp)
    rq->proc_num++;
ffffffffc02051f6:	2785                	addiw	a5,a5,1
ffffffffc02051f8:	c89c                	sw	a5,16(s1)
}
ffffffffc02051fa:	7902                	ld	s2,32(sp)
ffffffffc02051fc:	74a2                	ld	s1,40(sp)
ffffffffc02051fe:	69e2                	ld	s3,24(sp)
ffffffffc0205200:	6a42                	ld	s4,16(sp)
ffffffffc0205202:	6aa2                	ld	s5,8(sp)
ffffffffc0205204:	6121                	addi	sp,sp,64
ffffffffc0205206:	8082                	ret
    if (proc->time_slice == 0 || proc->time_slice > rq->max_time_slice)
ffffffffc0205208:	fef752e3          	bge	a4,a5,ffffffffc02051ec <stride_enqueue+0x56>
ffffffffc020520c:	bff1                	j	ffffffffc02051e8 <stride_enqueue+0x52>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020520e:	01093983          	ld	s3,16(s2)
          r = a->left;
ffffffffc0205212:	00893a03          	ld	s4,8(s2)
     if (a == NULL) return b;
ffffffffc0205216:	00098c63          	beqz	s3,ffffffffc020522e <stride_enqueue+0x98>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc020521a:	0189a783          	lw	a5,24(s3)
    else if (c == 0)
ffffffffc020521e:	40e7873b          	subw	a4,a5,a4
ffffffffc0205222:	02074363          	bltz	a4,ffffffffc0205248 <stride_enqueue+0xb2>
          b->left = l;
ffffffffc0205226:	13343823          	sd	s3,304(s0)
          if (l) l->parent = b;
ffffffffc020522a:	00b9b023          	sd	a1,0(s3)
          a->left = l;
ffffffffc020522e:	00b93423          	sd	a1,8(s2)
          a->right = r;
ffffffffc0205232:	01493823          	sd	s4,16(s2)
    if (proc->time_slice == 0 || proc->time_slice > rq->max_time_slice)
ffffffffc0205236:	12042783          	lw	a5,288(s0)
          if (l) l->parent = a;
ffffffffc020523a:	0125b023          	sd	s2,0(a1)
ffffffffc020523e:	85ca                	mv	a1,s2
    rq->lab6_run_pool = skew_heap_insert(rq->lab6_run_pool,
ffffffffc0205240:	ec8c                	sd	a1,24(s1)
    if (proc->time_slice == 0 || proc->time_slice > rq->max_time_slice)
ffffffffc0205242:	48d8                	lw	a4,20(s1)
ffffffffc0205244:	d3d5                	beqz	a5,ffffffffc02051e8 <stride_enqueue+0x52>
ffffffffc0205246:	b7c9                	j	ffffffffc0205208 <stride_enqueue+0x72>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205248:	0109b503          	ld	a0,16(s3)
          r = a->left;
ffffffffc020524c:	0089ba83          	ld	s5,8(s3)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205250:	d8dff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc0205254:	00a9b423          	sd	a0,8(s3)
          a->right = r;
ffffffffc0205258:	0159b823          	sd	s5,16(s3)
          if (l) l->parent = a;
ffffffffc020525c:	85ce                	mv	a1,s3
ffffffffc020525e:	d961                	beqz	a0,ffffffffc020522e <stride_enqueue+0x98>
ffffffffc0205260:	01353023          	sd	s3,0(a0)
ffffffffc0205264:	b7e9                	j	ffffffffc020522e <stride_enqueue+0x98>
    assert(proc->rq == NULL);
ffffffffc0205266:	00002697          	auipc	a3,0x2
ffffffffc020526a:	3e268693          	addi	a3,a3,994 # ffffffffc0207648 <default_pmm_manager+0xc48>
ffffffffc020526e:	00001617          	auipc	a2,0x1
ffffffffc0205272:	3e260613          	addi	a2,a2,994 # ffffffffc0206650 <commands+0x6c8>
ffffffffc0205276:	02800593          	li	a1,40
ffffffffc020527a:	00002517          	auipc	a0,0x2
ffffffffc020527e:	3e650513          	addi	a0,a0,998 # ffffffffc0207660 <default_pmm_manager+0xc60>
ffffffffc0205282:	9d0fb0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc0205286 <stride_dequeue>:
    assert(proc->rq == rq);
ffffffffc0205286:	1085b783          	ld	a5,264(a1)
{
ffffffffc020528a:	711d                	addi	sp,sp,-96
ffffffffc020528c:	ec86                	sd	ra,88(sp)
ffffffffc020528e:	e8a2                	sd	s0,80(sp)
ffffffffc0205290:	e4a6                	sd	s1,72(sp)
ffffffffc0205292:	e0ca                	sd	s2,64(sp)
ffffffffc0205294:	fc4e                	sd	s3,56(sp)
ffffffffc0205296:	f852                	sd	s4,48(sp)
ffffffffc0205298:	f456                	sd	s5,40(sp)
ffffffffc020529a:	f05a                	sd	s6,32(sp)
ffffffffc020529c:	ec5e                	sd	s7,24(sp)
ffffffffc020529e:	e862                	sd	s8,16(sp)
ffffffffc02052a0:	e466                	sd	s9,8(sp)
ffffffffc02052a2:	e06a                	sd	s10,0(sp)
    assert(proc->rq == rq);
ffffffffc02052a4:	20a79d63          	bne	a5,a0,ffffffffc02054be <stride_dequeue+0x238>
static inline skew_heap_entry_t *
skew_heap_remove(skew_heap_entry_t *a, skew_heap_entry_t *b,
                 compare_f comp)
{
     skew_heap_entry_t *p   = b->parent;
     skew_heap_entry_t *rep = skew_heap_merge(b->left, b->right, comp);
ffffffffc02052a8:	1305b983          	ld	s3,304(a1)
    rq->lab6_run_pool = skew_heap_remove(rq->lab6_run_pool,
ffffffffc02052ac:	01853b03          	ld	s6,24(a0)
     skew_heap_entry_t *p   = b->parent;
ffffffffc02052b0:	1285ba03          	ld	s4,296(a1)
     skew_heap_entry_t *rep = skew_heap_merge(b->left, b->right, comp);
ffffffffc02052b4:	1385b903          	ld	s2,312(a1)
ffffffffc02052b8:	842e                	mv	s0,a1
ffffffffc02052ba:	84aa                	mv	s1,a0
     if (a == NULL) return b;
ffffffffc02052bc:	12098663          	beqz	s3,ffffffffc02053e8 <stride_dequeue+0x162>
     else if (b == NULL) return a;
ffffffffc02052c0:	12090d63          	beqz	s2,ffffffffc02053fa <stride_dequeue+0x174>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc02052c4:	0189a783          	lw	a5,24(s3)
ffffffffc02052c8:	01892703          	lw	a4,24(s2)
    else if (c == 0)
ffffffffc02052cc:	40e786bb          	subw	a3,a5,a4
ffffffffc02052d0:	0a06c663          	bltz	a3,ffffffffc020537c <stride_dequeue+0xf6>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02052d4:	01093a83          	ld	s5,16(s2)
          r = b->left;
ffffffffc02052d8:	00893c03          	ld	s8,8(s2)
     else if (b == NULL) return a;
ffffffffc02052dc:	040a8963          	beqz	s5,ffffffffc020532e <stride_dequeue+0xa8>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc02052e0:	018aa703          	lw	a4,24(s5)
    else if (c == 0)
ffffffffc02052e4:	40e786bb          	subw	a3,a5,a4
ffffffffc02052e8:	1006cd63          	bltz	a3,ffffffffc0205402 <stride_dequeue+0x17c>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02052ec:	010abb83          	ld	s7,16(s5)
          r = b->left;
ffffffffc02052f0:	008abc83          	ld	s9,8(s5)
     else if (b == NULL) return a;
ffffffffc02052f4:	020b8663          	beqz	s7,ffffffffc0205320 <stride_dequeue+0x9a>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc02052f8:	018ba703          	lw	a4,24(s7)
    else if (c == 0)
ffffffffc02052fc:	9f99                	subw	a5,a5,a4
ffffffffc02052fe:	1a07c263          	bltz	a5,ffffffffc02054a2 <stride_dequeue+0x21c>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205302:	010bb583          	ld	a1,16(s7)
          r = b->left;
ffffffffc0205306:	008bbd03          	ld	s10,8(s7)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020530a:	854e                	mv	a0,s3
ffffffffc020530c:	cd1ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc0205310:	00abb423          	sd	a0,8(s7)
          b->right = r;
ffffffffc0205314:	01abb823          	sd	s10,16(s7)
          if (l) l->parent = b;
ffffffffc0205318:	89de                	mv	s3,s7
ffffffffc020531a:	c119                	beqz	a0,ffffffffc0205320 <stride_dequeue+0x9a>
ffffffffc020531c:	01353023          	sd	s3,0(a0)
          b->left = l;
ffffffffc0205320:	013ab423          	sd	s3,8(s5)
          b->right = r;
ffffffffc0205324:	019ab823          	sd	s9,16(s5)
          if (l) l->parent = b;
ffffffffc0205328:	0159b023          	sd	s5,0(s3)
ffffffffc020532c:	89d6                	mv	s3,s5
          b->left = l;
ffffffffc020532e:	01393423          	sd	s3,8(s2)
          b->right = r;
ffffffffc0205332:	01893823          	sd	s8,16(s2)
          if (l) l->parent = b;
ffffffffc0205336:	0129b023          	sd	s2,0(s3)
     if (rep) rep->parent = p;
ffffffffc020533a:	01493023          	sd	s4,0(s2)
     
     if (p)
ffffffffc020533e:	0a0a0963          	beqz	s4,ffffffffc02053f0 <stride_dequeue+0x16a>
     {
          if (p->left == b)
ffffffffc0205342:	008a3703          	ld	a4,8(s4) # 1008 <_binary_obj___user_faultread_out_size-0x8f38>
    rq->lab6_run_pool = skew_heap_remove(rq->lab6_run_pool,
ffffffffc0205346:	12840793          	addi	a5,s0,296
ffffffffc020534a:	0af70563          	beq	a4,a5,ffffffffc02053f4 <stride_dequeue+0x16e>
               p->left = rep;
          else p->right = rep;
ffffffffc020534e:	012a3823          	sd	s2,16(s4)
    rq->proc_num--;
ffffffffc0205352:	489c                	lw	a5,16(s1)
    rq->lab6_run_pool = skew_heap_remove(rq->lab6_run_pool,
ffffffffc0205354:	0164bc23          	sd	s6,24(s1)
    proc->rq = NULL;
ffffffffc0205358:	10043423          	sd	zero,264(s0)
}
ffffffffc020535c:	60e6                	ld	ra,88(sp)
ffffffffc020535e:	6446                	ld	s0,80(sp)
    rq->proc_num--;
ffffffffc0205360:	37fd                	addiw	a5,a5,-1
ffffffffc0205362:	c89c                	sw	a5,16(s1)
}
ffffffffc0205364:	6906                	ld	s2,64(sp)
ffffffffc0205366:	64a6                	ld	s1,72(sp)
ffffffffc0205368:	79e2                	ld	s3,56(sp)
ffffffffc020536a:	7a42                	ld	s4,48(sp)
ffffffffc020536c:	7aa2                	ld	s5,40(sp)
ffffffffc020536e:	7b02                	ld	s6,32(sp)
ffffffffc0205370:	6be2                	ld	s7,24(sp)
ffffffffc0205372:	6c42                	ld	s8,16(sp)
ffffffffc0205374:	6ca2                	ld	s9,8(sp)
ffffffffc0205376:	6d02                	ld	s10,0(sp)
ffffffffc0205378:	6125                	addi	sp,sp,96
ffffffffc020537a:	8082                	ret
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020537c:	0109ba83          	ld	s5,16(s3)
          r = a->left;
ffffffffc0205380:	0089bc03          	ld	s8,8(s3)
     if (a == NULL) return b;
ffffffffc0205384:	040a8863          	beqz	s5,ffffffffc02053d4 <stride_dequeue+0x14e>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205388:	018aa783          	lw	a5,24(s5)
    else if (c == 0)
ffffffffc020538c:	40e7873b          	subw	a4,a5,a4
ffffffffc0205390:	0a074a63          	bltz	a4,ffffffffc0205444 <stride_dequeue+0x1be>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205394:	01093b83          	ld	s7,16(s2)
          r = b->left;
ffffffffc0205398:	00893c83          	ld	s9,8(s2)
     else if (b == NULL) return a;
ffffffffc020539c:	020b8663          	beqz	s7,ffffffffc02053c8 <stride_dequeue+0x142>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc02053a0:	018ba703          	lw	a4,24(s7)
    else if (c == 0)
ffffffffc02053a4:	9f99                	subw	a5,a5,a4
ffffffffc02053a6:	0c07cf63          	bltz	a5,ffffffffc0205484 <stride_dequeue+0x1fe>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02053aa:	010bb583          	ld	a1,16(s7)
          r = b->left;
ffffffffc02053ae:	008bbd03          	ld	s10,8(s7)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02053b2:	8556                	mv	a0,s5
ffffffffc02053b4:	c29ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc02053b8:	00abb423          	sd	a0,8(s7)
          b->right = r;
ffffffffc02053bc:	01abb823          	sd	s10,16(s7)
          if (l) l->parent = b;
ffffffffc02053c0:	8ade                	mv	s5,s7
ffffffffc02053c2:	c119                	beqz	a0,ffffffffc02053c8 <stride_dequeue+0x142>
ffffffffc02053c4:	01553023          	sd	s5,0(a0)
          b->left = l;
ffffffffc02053c8:	01593423          	sd	s5,8(s2)
          b->right = r;
ffffffffc02053cc:	01993823          	sd	s9,16(s2)
          if (l) l->parent = b;
ffffffffc02053d0:	012ab023          	sd	s2,0(s5)
          a->left = l;
ffffffffc02053d4:	0129b423          	sd	s2,8(s3)
          a->right = r;
ffffffffc02053d8:	0189b823          	sd	s8,16(s3)
          if (l) l->parent = a;
ffffffffc02053dc:	01393023          	sd	s3,0(s2)
ffffffffc02053e0:	894e                	mv	s2,s3
     if (rep) rep->parent = p;
ffffffffc02053e2:	01493023          	sd	s4,0(s2)
ffffffffc02053e6:	bfa1                	j	ffffffffc020533e <stride_dequeue+0xb8>
ffffffffc02053e8:	f40919e3          	bnez	s2,ffffffffc020533a <stride_dequeue+0xb4>
     if (p)
ffffffffc02053ec:	f40a1be3          	bnez	s4,ffffffffc0205342 <stride_dequeue+0xbc>
ffffffffc02053f0:	8b4a                	mv	s6,s2
ffffffffc02053f2:	b785                	j	ffffffffc0205352 <stride_dequeue+0xcc>
               p->left = rep;
ffffffffc02053f4:	012a3423          	sd	s2,8(s4)
ffffffffc02053f8:	bfa9                	j	ffffffffc0205352 <stride_dequeue+0xcc>
ffffffffc02053fa:	894e                	mv	s2,s3
     if (rep) rep->parent = p;
ffffffffc02053fc:	01493023          	sd	s4,0(s2)
ffffffffc0205400:	bf3d                	j	ffffffffc020533e <stride_dequeue+0xb8>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205402:	0109bb83          	ld	s7,16(s3)
          r = a->left;
ffffffffc0205406:	0089bc83          	ld	s9,8(s3)
     if (a == NULL) return b;
ffffffffc020540a:	020b8663          	beqz	s7,ffffffffc0205436 <stride_dequeue+0x1b0>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc020540e:	018ba783          	lw	a5,24(s7)
    else if (c == 0)
ffffffffc0205412:	40e7873b          	subw	a4,a5,a4
ffffffffc0205416:	04074763          	bltz	a4,ffffffffc0205464 <stride_dequeue+0x1de>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020541a:	010ab583          	ld	a1,16(s5)
          r = b->left;
ffffffffc020541e:	008abd03          	ld	s10,8(s5)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205422:	855e                	mv	a0,s7
ffffffffc0205424:	bb9ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc0205428:	00aab423          	sd	a0,8(s5)
          b->right = r;
ffffffffc020542c:	01aab823          	sd	s10,16(s5)
          if (l) l->parent = b;
ffffffffc0205430:	c119                	beqz	a0,ffffffffc0205436 <stride_dequeue+0x1b0>
ffffffffc0205432:	01553023          	sd	s5,0(a0)
          a->left = l;
ffffffffc0205436:	0159b423          	sd	s5,8(s3)
          a->right = r;
ffffffffc020543a:	0199b823          	sd	s9,16(s3)
          if (l) l->parent = a;
ffffffffc020543e:	013ab023          	sd	s3,0(s5)
ffffffffc0205442:	b5f5                	j	ffffffffc020532e <stride_dequeue+0xa8>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205444:	010ab503          	ld	a0,16(s5)
          r = a->left;
ffffffffc0205448:	008abb83          	ld	s7,8(s5)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020544c:	85ca                	mv	a1,s2
ffffffffc020544e:	b8fff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc0205452:	00aab423          	sd	a0,8(s5)
          a->right = r;
ffffffffc0205456:	017ab823          	sd	s7,16(s5)
          if (l) l->parent = a;
ffffffffc020545a:	8956                	mv	s2,s5
ffffffffc020545c:	dd25                	beqz	a0,ffffffffc02053d4 <stride_dequeue+0x14e>
ffffffffc020545e:	01553023          	sd	s5,0(a0)
ffffffffc0205462:	bf8d                	j	ffffffffc02053d4 <stride_dequeue+0x14e>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205464:	010bb503          	ld	a0,16(s7)
          r = a->left;
ffffffffc0205468:	008bbd03          	ld	s10,8(s7)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020546c:	85d6                	mv	a1,s5
ffffffffc020546e:	b6fff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc0205472:	00abb423          	sd	a0,8(s7)
          a->right = r;
ffffffffc0205476:	01abb823          	sd	s10,16(s7)
          if (l) l->parent = a;
ffffffffc020547a:	8ade                	mv	s5,s7
ffffffffc020547c:	dd4d                	beqz	a0,ffffffffc0205436 <stride_dequeue+0x1b0>
          if (l) l->parent = b;
ffffffffc020547e:	01553023          	sd	s5,0(a0)
ffffffffc0205482:	bf55                	j	ffffffffc0205436 <stride_dequeue+0x1b0>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205484:	010ab503          	ld	a0,16(s5)
          r = a->left;
ffffffffc0205488:	008abd03          	ld	s10,8(s5)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020548c:	85de                	mv	a1,s7
ffffffffc020548e:	b4fff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc0205492:	00aab423          	sd	a0,8(s5)
          a->right = r;
ffffffffc0205496:	01aab823          	sd	s10,16(s5)
          if (l) l->parent = a;
ffffffffc020549a:	d51d                	beqz	a0,ffffffffc02053c8 <stride_dequeue+0x142>
          if (l) l->parent = b;
ffffffffc020549c:	01553023          	sd	s5,0(a0)
ffffffffc02054a0:	b725                	j	ffffffffc02053c8 <stride_dequeue+0x142>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02054a2:	0109b503          	ld	a0,16(s3)
          r = a->left;
ffffffffc02054a6:	0089bd03          	ld	s10,8(s3)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02054aa:	85de                	mv	a1,s7
ffffffffc02054ac:	b31ff0ef          	jal	ra,ffffffffc0204fdc <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc02054b0:	00a9b423          	sd	a0,8(s3)
          a->right = r;
ffffffffc02054b4:	01a9b823          	sd	s10,16(s3)
          if (l) l->parent = a;
ffffffffc02054b8:	e60512e3          	bnez	a0,ffffffffc020531c <stride_dequeue+0x96>
ffffffffc02054bc:	b595                	j	ffffffffc0205320 <stride_dequeue+0x9a>
    assert(proc->rq == rq);
ffffffffc02054be:	00002697          	auipc	a3,0x2
ffffffffc02054c2:	1ca68693          	addi	a3,a3,458 # ffffffffc0207688 <default_pmm_manager+0xc88>
ffffffffc02054c6:	00001617          	auipc	a2,0x1
ffffffffc02054ca:	18a60613          	addi	a2,a2,394 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02054ce:	03500593          	li	a1,53
ffffffffc02054d2:	00002517          	auipc	a0,0x2
ffffffffc02054d6:	18e50513          	addi	a0,a0,398 # ffffffffc0207660 <default_pmm_manager+0xc60>
ffffffffc02054da:	f79fa0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc02054de <sched_class_proc_tick>:
    return sched_class->pick_next(rq);
}

void sched_class_proc_tick(struct proc_struct *proc)
{
    if (proc != idleproc)
ffffffffc02054de:	000c1797          	auipc	a5,0xc1
ffffffffc02054e2:	7127b783          	ld	a5,1810(a5) # ffffffffc02c6bf0 <idleproc>
{
ffffffffc02054e6:	85aa                	mv	a1,a0
    if (proc != idleproc)
ffffffffc02054e8:	00a78c63          	beq	a5,a0,ffffffffc0205500 <sched_class_proc_tick+0x22>
    {
        sched_class->proc_tick(rq, proc);
ffffffffc02054ec:	000c1797          	auipc	a5,0xc1
ffffffffc02054f0:	7247b783          	ld	a5,1828(a5) # ffffffffc02c6c10 <sched_class>
ffffffffc02054f4:	779c                	ld	a5,40(a5)
ffffffffc02054f6:	000c1517          	auipc	a0,0xc1
ffffffffc02054fa:	71253503          	ld	a0,1810(a0) # ffffffffc02c6c08 <rq>
ffffffffc02054fe:	8782                	jr	a5
    }
    else
    {
        proc->need_resched = 1;
ffffffffc0205500:	4705                	li	a4,1
ffffffffc0205502:	ef98                	sd	a4,24(a5)
    }
}
ffffffffc0205504:	8082                	ret

ffffffffc0205506 <sched_init>:

static struct run_queue __rq;

void sched_init(void)
{
ffffffffc0205506:	1141                	addi	sp,sp,-16
    list_init(&timer_list);

    // Lab6：完成 Stride 后切换为 Stride 调度类；RR 单元测试仍会直接调用 RR 接口
    sched_class = &stride_sched_class;
ffffffffc0205508:	000bd717          	auipc	a4,0xbd
ffffffffc020550c:	1d870713          	addi	a4,a4,472 # ffffffffc02c26e0 <stride_sched_class>
{
ffffffffc0205510:	e022                	sd	s0,0(sp)
ffffffffc0205512:	e406                	sd	ra,8(sp)
    elm->prev = elm->next = elm;
ffffffffc0205514:	000c1797          	auipc	a5,0xc1
ffffffffc0205518:	66c78793          	addi	a5,a5,1644 # ffffffffc02c6b80 <timer_list>

    rq = &__rq;
    rq->max_time_slice = MAX_TIME_SLICE;
    sched_class->init(rq);
ffffffffc020551c:	6714                	ld	a3,8(a4)
    rq = &__rq;
ffffffffc020551e:	000c1517          	auipc	a0,0xc1
ffffffffc0205522:	63a50513          	addi	a0,a0,1594 # ffffffffc02c6b58 <__rq>
ffffffffc0205526:	e79c                	sd	a5,8(a5)
ffffffffc0205528:	e39c                	sd	a5,0(a5)
    rq->max_time_slice = MAX_TIME_SLICE;
ffffffffc020552a:	4795                	li	a5,5
ffffffffc020552c:	c95c                	sw	a5,20(a0)
    sched_class = &stride_sched_class;
ffffffffc020552e:	000c1417          	auipc	s0,0xc1
ffffffffc0205532:	6e240413          	addi	s0,s0,1762 # ffffffffc02c6c10 <sched_class>
    rq = &__rq;
ffffffffc0205536:	000c1797          	auipc	a5,0xc1
ffffffffc020553a:	6ca7b923          	sd	a0,1746(a5) # ffffffffc02c6c08 <rq>
    sched_class = &stride_sched_class;
ffffffffc020553e:	e018                	sd	a4,0(s0)
    sched_class->init(rq);
ffffffffc0205540:	9682                	jalr	a3

    cprintf("sched class: %s\n", sched_class->name);
ffffffffc0205542:	601c                	ld	a5,0(s0)
}
ffffffffc0205544:	6402                	ld	s0,0(sp)
ffffffffc0205546:	60a2                	ld	ra,8(sp)
    cprintf("sched class: %s\n", sched_class->name);
ffffffffc0205548:	638c                	ld	a1,0(a5)
ffffffffc020554a:	00002517          	auipc	a0,0x2
ffffffffc020554e:	16650513          	addi	a0,a0,358 # ffffffffc02076b0 <default_pmm_manager+0xcb0>
}
ffffffffc0205552:	0141                	addi	sp,sp,16
    cprintf("sched class: %s\n", sched_class->name);
ffffffffc0205554:	c45fa06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0205558 <wakeup_proc>:

void wakeup_proc(struct proc_struct *proc)
{
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0205558:	4118                	lw	a4,0(a0)
{
ffffffffc020555a:	1101                	addi	sp,sp,-32
ffffffffc020555c:	ec06                	sd	ra,24(sp)
ffffffffc020555e:	e822                	sd	s0,16(sp)
ffffffffc0205560:	e426                	sd	s1,8(sp)
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0205562:	478d                	li	a5,3
ffffffffc0205564:	08f70363          	beq	a4,a5,ffffffffc02055ea <wakeup_proc+0x92>
ffffffffc0205568:	842a                	mv	s0,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020556a:	100027f3          	csrr	a5,sstatus
ffffffffc020556e:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0205570:	4481                	li	s1,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205572:	e7bd                	bnez	a5,ffffffffc02055e0 <wakeup_proc+0x88>
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        if (proc->state != PROC_RUNNABLE)
ffffffffc0205574:	4789                	li	a5,2
ffffffffc0205576:	04f70863          	beq	a4,a5,ffffffffc02055c6 <wakeup_proc+0x6e>
        {
            proc->state = PROC_RUNNABLE;
ffffffffc020557a:	c01c                	sw	a5,0(s0)
            proc->wait_state = 0;
ffffffffc020557c:	0e042623          	sw	zero,236(s0)
            if (proc != current)
ffffffffc0205580:	000c1797          	auipc	a5,0xc1
ffffffffc0205584:	6687b783          	ld	a5,1640(a5) # ffffffffc02c6be8 <current>
ffffffffc0205588:	02878363          	beq	a5,s0,ffffffffc02055ae <wakeup_proc+0x56>
    if (proc != idleproc)
ffffffffc020558c:	000c1797          	auipc	a5,0xc1
ffffffffc0205590:	6647b783          	ld	a5,1636(a5) # ffffffffc02c6bf0 <idleproc>
ffffffffc0205594:	00f40d63          	beq	s0,a5,ffffffffc02055ae <wakeup_proc+0x56>
        sched_class->enqueue(rq, proc);
ffffffffc0205598:	000c1797          	auipc	a5,0xc1
ffffffffc020559c:	6787b783          	ld	a5,1656(a5) # ffffffffc02c6c10 <sched_class>
ffffffffc02055a0:	6b9c                	ld	a5,16(a5)
ffffffffc02055a2:	85a2                	mv	a1,s0
ffffffffc02055a4:	000c1517          	auipc	a0,0xc1
ffffffffc02055a8:	66453503          	ld	a0,1636(a0) # ffffffffc02c6c08 <rq>
ffffffffc02055ac:	9782                	jalr	a5
    if (flag)
ffffffffc02055ae:	e491                	bnez	s1,ffffffffc02055ba <wakeup_proc+0x62>
        {
            warn("wakeup runnable process.\n");
        }
    }
    local_intr_restore(intr_flag);
}
ffffffffc02055b0:	60e2                	ld	ra,24(sp)
ffffffffc02055b2:	6442                	ld	s0,16(sp)
ffffffffc02055b4:	64a2                	ld	s1,8(sp)
ffffffffc02055b6:	6105                	addi	sp,sp,32
ffffffffc02055b8:	8082                	ret
ffffffffc02055ba:	6442                	ld	s0,16(sp)
ffffffffc02055bc:	60e2                	ld	ra,24(sp)
ffffffffc02055be:	64a2                	ld	s1,8(sp)
ffffffffc02055c0:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc02055c2:	ba6fb06f          	j	ffffffffc0200968 <intr_enable>
            warn("wakeup runnable process.\n");
ffffffffc02055c6:	00002617          	auipc	a2,0x2
ffffffffc02055ca:	13a60613          	addi	a2,a2,314 # ffffffffc0207700 <default_pmm_manager+0xd00>
ffffffffc02055ce:	05200593          	li	a1,82
ffffffffc02055d2:	00002517          	auipc	a0,0x2
ffffffffc02055d6:	11650513          	addi	a0,a0,278 # ffffffffc02076e8 <default_pmm_manager+0xce8>
ffffffffc02055da:	ee1fa0ef          	jal	ra,ffffffffc02004ba <__warn>
ffffffffc02055de:	bfc1                	j	ffffffffc02055ae <wakeup_proc+0x56>
        intr_disable();
ffffffffc02055e0:	b8efb0ef          	jal	ra,ffffffffc020096e <intr_disable>
        if (proc->state != PROC_RUNNABLE)
ffffffffc02055e4:	4018                	lw	a4,0(s0)
        return 1;
ffffffffc02055e6:	4485                	li	s1,1
ffffffffc02055e8:	b771                	j	ffffffffc0205574 <wakeup_proc+0x1c>
    assert(proc->state != PROC_ZOMBIE);
ffffffffc02055ea:	00002697          	auipc	a3,0x2
ffffffffc02055ee:	0de68693          	addi	a3,a3,222 # ffffffffc02076c8 <default_pmm_manager+0xcc8>
ffffffffc02055f2:	00001617          	auipc	a2,0x1
ffffffffc02055f6:	05e60613          	addi	a2,a2,94 # ffffffffc0206650 <commands+0x6c8>
ffffffffc02055fa:	04300593          	li	a1,67
ffffffffc02055fe:	00002517          	auipc	a0,0x2
ffffffffc0205602:	0ea50513          	addi	a0,a0,234 # ffffffffc02076e8 <default_pmm_manager+0xce8>
ffffffffc0205606:	e4dfa0ef          	jal	ra,ffffffffc0200452 <__panic>

ffffffffc020560a <schedule>:
 *   3. pick_next 选下一个，选出后从队列摘除
 *   4. 队列为空则选 idleproc
 *   5. 与当前进程不同则 proc_run 切换
 */
void schedule(void)
{
ffffffffc020560a:	7179                	addi	sp,sp,-48
ffffffffc020560c:	f406                	sd	ra,40(sp)
ffffffffc020560e:	f022                	sd	s0,32(sp)
ffffffffc0205610:	ec26                	sd	s1,24(sp)
ffffffffc0205612:	e84a                	sd	s2,16(sp)
ffffffffc0205614:	e44e                	sd	s3,8(sp)
ffffffffc0205616:	e052                	sd	s4,0(sp)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205618:	100027f3          	csrr	a5,sstatus
ffffffffc020561c:	8b89                	andi	a5,a5,2
ffffffffc020561e:	4a01                	li	s4,0
ffffffffc0205620:	e3cd                	bnez	a5,ffffffffc02056c2 <schedule+0xb8>
    bool intr_flag;
    struct proc_struct *next = NULL;

    local_intr_save(intr_flag);
    {
        current->need_resched = 0;
ffffffffc0205622:	000c1497          	auipc	s1,0xc1
ffffffffc0205626:	5c648493          	addi	s1,s1,1478 # ffffffffc02c6be8 <current>
ffffffffc020562a:	608c                	ld	a1,0(s1)
        sched_class->enqueue(rq, proc);
ffffffffc020562c:	000c1997          	auipc	s3,0xc1
ffffffffc0205630:	5e498993          	addi	s3,s3,1508 # ffffffffc02c6c10 <sched_class>
ffffffffc0205634:	000c1917          	auipc	s2,0xc1
ffffffffc0205638:	5d490913          	addi	s2,s2,1492 # ffffffffc02c6c08 <rq>
        if (current->state == PROC_RUNNABLE)
ffffffffc020563c:	4194                	lw	a3,0(a1)
        current->need_resched = 0;
ffffffffc020563e:	0005bc23          	sd	zero,24(a1)
        if (current->state == PROC_RUNNABLE)
ffffffffc0205642:	4709                	li	a4,2
        sched_class->enqueue(rq, proc);
ffffffffc0205644:	0009b783          	ld	a5,0(s3)
ffffffffc0205648:	00093503          	ld	a0,0(s2)
        if (current->state == PROC_RUNNABLE)
ffffffffc020564c:	04e68e63          	beq	a3,a4,ffffffffc02056a8 <schedule+0x9e>
    return sched_class->pick_next(rq);
ffffffffc0205650:	739c                	ld	a5,32(a5)
ffffffffc0205652:	9782                	jalr	a5
ffffffffc0205654:	842a                	mv	s0,a0
            sched_class_enqueue(current);

        if ((next = sched_class_pick_next()) != NULL)
ffffffffc0205656:	c521                	beqz	a0,ffffffffc020569e <schedule+0x94>
    sched_class->dequeue(rq, proc);
ffffffffc0205658:	0009b783          	ld	a5,0(s3)
ffffffffc020565c:	00093503          	ld	a0,0(s2)
ffffffffc0205660:	85a2                	mv	a1,s0
ffffffffc0205662:	6f9c                	ld	a5,24(a5)
ffffffffc0205664:	9782                	jalr	a5
            sched_class_dequeue(next);

        if (next == NULL)
            next = idleproc;

        next->runs++;
ffffffffc0205666:	441c                	lw	a5,8(s0)
        if (next != current)
ffffffffc0205668:	6098                	ld	a4,0(s1)
        next->runs++;
ffffffffc020566a:	2785                	addiw	a5,a5,1
ffffffffc020566c:	c41c                	sw	a5,8(s0)
        if (next != current)
ffffffffc020566e:	00870563          	beq	a4,s0,ffffffffc0205678 <schedule+0x6e>
            proc_run(next);
ffffffffc0205672:	8522                	mv	a0,s0
ffffffffc0205674:	847ff0ef          	jal	ra,ffffffffc0204eba <proc_run>
    if (flag)
ffffffffc0205678:	000a1a63          	bnez	s4,ffffffffc020568c <schedule+0x82>
    }
    local_intr_restore(intr_flag);
}
ffffffffc020567c:	70a2                	ld	ra,40(sp)
ffffffffc020567e:	7402                	ld	s0,32(sp)
ffffffffc0205680:	64e2                	ld	s1,24(sp)
ffffffffc0205682:	6942                	ld	s2,16(sp)
ffffffffc0205684:	69a2                	ld	s3,8(sp)
ffffffffc0205686:	6a02                	ld	s4,0(sp)
ffffffffc0205688:	6145                	addi	sp,sp,48
ffffffffc020568a:	8082                	ret
ffffffffc020568c:	7402                	ld	s0,32(sp)
ffffffffc020568e:	70a2                	ld	ra,40(sp)
ffffffffc0205690:	64e2                	ld	s1,24(sp)
ffffffffc0205692:	6942                	ld	s2,16(sp)
ffffffffc0205694:	69a2                	ld	s3,8(sp)
ffffffffc0205696:	6a02                	ld	s4,0(sp)
ffffffffc0205698:	6145                	addi	sp,sp,48
        intr_enable();
ffffffffc020569a:	acefb06f          	j	ffffffffc0200968 <intr_enable>
            next = idleproc;
ffffffffc020569e:	000c1417          	auipc	s0,0xc1
ffffffffc02056a2:	55243403          	ld	s0,1362(s0) # ffffffffc02c6bf0 <idleproc>
ffffffffc02056a6:	b7c1                	j	ffffffffc0205666 <schedule+0x5c>
    if (proc != idleproc)
ffffffffc02056a8:	000c1717          	auipc	a4,0xc1
ffffffffc02056ac:	54873703          	ld	a4,1352(a4) # ffffffffc02c6bf0 <idleproc>
ffffffffc02056b0:	fae580e3          	beq	a1,a4,ffffffffc0205650 <schedule+0x46>
        sched_class->enqueue(rq, proc);
ffffffffc02056b4:	6b9c                	ld	a5,16(a5)
ffffffffc02056b6:	9782                	jalr	a5
    return sched_class->pick_next(rq);
ffffffffc02056b8:	0009b783          	ld	a5,0(s3)
ffffffffc02056bc:	00093503          	ld	a0,0(s2)
ffffffffc02056c0:	bf41                	j	ffffffffc0205650 <schedule+0x46>
        intr_disable();
ffffffffc02056c2:	aacfb0ef          	jal	ra,ffffffffc020096e <intr_disable>
        return 1;
ffffffffc02056c6:	4a05                	li	s4,1
ffffffffc02056c8:	bfa9                	j	ffffffffc0205622 <schedule+0x18>

ffffffffc02056ca <sys_gettime>:
static int sys_pgdir(uint64_t arg[]);

/* Lab6：给 priority 用户程序提供时间查询和优先级设置 */
static int sys_gettime(uint64_t arg[])
{
    return (int)ticks * 10;
ffffffffc02056ca:	000c1797          	auipc	a5,0xc1
ffffffffc02056ce:	4ce7b783          	ld	a5,1230(a5) # ffffffffc02c6b98 <ticks>
ffffffffc02056d2:	0027951b          	slliw	a0,a5,0x2
ffffffffc02056d6:	9d3d                	addw	a0,a0,a5
}
ffffffffc02056d8:	0015151b          	slliw	a0,a0,0x1
ffffffffc02056dc:	8082                	ret

ffffffffc02056de <sys_getpid>:
 */
static int
sys_getpid(uint64_t arg[])
{
    // 最直接的一个系统调用：返回当前进程 pid
    return current->pid;
ffffffffc02056de:	000c1797          	auipc	a5,0xc1
ffffffffc02056e2:	50a7b783          	ld	a5,1290(a5) # ffffffffc02c6be8 <current>
}
ffffffffc02056e6:	43c8                	lw	a0,4(a5)
ffffffffc02056e8:	8082                	ret

ffffffffc02056ea <sys_lab6_set_priority>:
    lab6_set_priority((uint32_t)arg[0]);
ffffffffc02056ea:	4108                	lw	a0,0(a0)
{
ffffffffc02056ec:	1141                	addi	sp,sp,-16
ffffffffc02056ee:	e406                	sd	ra,8(sp)
    lab6_set_priority((uint32_t)arg[0]);
ffffffffc02056f0:	f76ff0ef          	jal	ra,ffffffffc0204e66 <lab6_set_priority>
}
ffffffffc02056f4:	60a2                	ld	ra,8(sp)
ffffffffc02056f6:	4501                	li	a0,0
ffffffffc02056f8:	0141                	addi	sp,sp,16
ffffffffc02056fa:	8082                	ret

ffffffffc02056fc <sys_pgdir>:
/*
 * pgdir：打印当前页表信息，pgdir 测试用。
 */
static int
sys_pgdir(uint64_t arg[])
{
ffffffffc02056fc:	1141                	addi	sp,sp,-16
ffffffffc02056fe:	e406                	sd	ra,8(sp)
    // pgdir 测试用：打印页表信息
    print_pgdir();
ffffffffc0205700:	ed5fd0ef          	jal	ra,ffffffffc02035d4 <print_pgdir>
    return 0;
}
ffffffffc0205704:	60a2                	ld	ra,8(sp)
ffffffffc0205706:	4501                	li	a0,0
ffffffffc0205708:	0141                	addi	sp,sp,16
ffffffffc020570a:	8082                	ret

ffffffffc020570c <sys_putc>:
    cputchar((int)arg[0]);
ffffffffc020570c:	4108                	lw	a0,0(a0)
{
ffffffffc020570e:	1141                	addi	sp,sp,-16
ffffffffc0205710:	e406                	sd	ra,8(sp)
    cputchar((int)arg[0]);
ffffffffc0205712:	abdfa0ef          	jal	ra,ffffffffc02001ce <cputchar>
}
ffffffffc0205716:	60a2                	ld	ra,8(sp)
ffffffffc0205718:	4501                	li	a0,0
ffffffffc020571a:	0141                	addi	sp,sp,16
ffffffffc020571c:	8082                	ret

ffffffffc020571e <sys_kill>:
    return do_kill((int)arg[0]);
ffffffffc020571e:	4108                	lw	a0,0(a0)
ffffffffc0205720:	ec6ff06f          	j	ffffffffc0204de6 <do_kill>

ffffffffc0205724 <sys_yield>:
    return do_yield();
ffffffffc0205724:	eb2ff06f          	j	ffffffffc0204dd6 <do_yield>

ffffffffc0205728 <sys_exec>:
{
ffffffffc0205728:	7179                	addi	sp,sp,-48
ffffffffc020572a:	f022                	sd	s0,32(sp)
    if (!user_mem_check(current->mm, (uintptr_t)name, len, 0) ||
ffffffffc020572c:	000c1417          	auipc	s0,0xc1
ffffffffc0205730:	4bc40413          	addi	s0,s0,1212 # ffffffffc02c6be8 <current>
ffffffffc0205734:	6018                	ld	a4,0(s0)
{
ffffffffc0205736:	ec26                	sd	s1,24(sp)
ffffffffc0205738:	e84a                	sd	s2,16(sp)
    const char *name = (const char *)arg[0];
ffffffffc020573a:	6104                	ld	s1,0(a0)
    size_t len = (size_t)arg[1];
ffffffffc020573c:	00853903          	ld	s2,8(a0)
{
ffffffffc0205740:	87aa                	mv	a5,a0
    if (!user_mem_check(current->mm, (uintptr_t)name, len, 0) ||
ffffffffc0205742:	7708                	ld	a0,40(a4)
ffffffffc0205744:	4681                	li	a3,0
ffffffffc0205746:	864a                	mv	a2,s2
ffffffffc0205748:	85a6                	mv	a1,s1
{
ffffffffc020574a:	e44e                	sd	s3,8(sp)
ffffffffc020574c:	e052                	sd	s4,0(sp)
ffffffffc020574e:	f406                	sd	ra,40(sp)
    unsigned char *binary = (unsigned char *)arg[2];
ffffffffc0205750:	0107b983          	ld	s3,16(a5)
    size_t size = (size_t)arg[3];
ffffffffc0205754:	0187ba03          	ld	s4,24(a5)
    if (!user_mem_check(current->mm, (uintptr_t)name, len, 0) ||
ffffffffc0205758:	ec4fe0ef          	jal	ra,ffffffffc0203e1c <user_mem_check>
ffffffffc020575c:	c515                	beqz	a0,ffffffffc0205788 <sys_exec+0x60>
        !user_mem_check(current->mm, (uintptr_t)binary, size, 0))
ffffffffc020575e:	601c                	ld	a5,0(s0)
ffffffffc0205760:	4681                	li	a3,0
ffffffffc0205762:	8652                	mv	a2,s4
ffffffffc0205764:	7788                	ld	a0,40(a5)
ffffffffc0205766:	85ce                	mv	a1,s3
ffffffffc0205768:	eb4fe0ef          	jal	ra,ffffffffc0203e1c <user_mem_check>
    if (!user_mem_check(current->mm, (uintptr_t)name, len, 0) ||
ffffffffc020576c:	cd11                	beqz	a0,ffffffffc0205788 <sys_exec+0x60>
}
ffffffffc020576e:	7402                	ld	s0,32(sp)
ffffffffc0205770:	70a2                	ld	ra,40(sp)
    return do_execve(name, len, binary, size);
ffffffffc0205772:	86d2                	mv	a3,s4
ffffffffc0205774:	864e                	mv	a2,s3
}
ffffffffc0205776:	6a02                	ld	s4,0(sp)
ffffffffc0205778:	69a2                	ld	s3,8(sp)
    return do_execve(name, len, binary, size);
ffffffffc020577a:	85ca                	mv	a1,s2
ffffffffc020577c:	8526                	mv	a0,s1
}
ffffffffc020577e:	6942                	ld	s2,16(sp)
ffffffffc0205780:	64e2                	ld	s1,24(sp)
ffffffffc0205782:	6145                	addi	sp,sp,48
    return do_execve(name, len, binary, size);
ffffffffc0205784:	849fe06f          	j	ffffffffc0203fcc <do_execve>
}
ffffffffc0205788:	70a2                	ld	ra,40(sp)
ffffffffc020578a:	7402                	ld	s0,32(sp)
ffffffffc020578c:	64e2                	ld	s1,24(sp)
ffffffffc020578e:	6942                	ld	s2,16(sp)
ffffffffc0205790:	69a2                	ld	s3,8(sp)
ffffffffc0205792:	6a02                	ld	s4,0(sp)
ffffffffc0205794:	5575                	li	a0,-3
ffffffffc0205796:	6145                	addi	sp,sp,48
ffffffffc0205798:	8082                	ret

ffffffffc020579a <sys_wait>:
{
ffffffffc020579a:	1101                	addi	sp,sp,-32
ffffffffc020579c:	e822                	sd	s0,16(sp)
    int *store = (int *)arg[1];
ffffffffc020579e:	6500                	ld	s0,8(a0)
{
ffffffffc02057a0:	e426                	sd	s1,8(sp)
ffffffffc02057a2:	ec06                	sd	ra,24(sp)
    int pid = (int)arg[0];
ffffffffc02057a4:	4104                	lw	s1,0(a0)
    if (store != NULL &&
ffffffffc02057a6:	cc01                	beqz	s0,ffffffffc02057be <sys_wait+0x24>
        !user_mem_check(current->mm, (uintptr_t)store, sizeof(int), 1))
ffffffffc02057a8:	000c1797          	auipc	a5,0xc1
ffffffffc02057ac:	4407b783          	ld	a5,1088(a5) # ffffffffc02c6be8 <current>
ffffffffc02057b0:	7788                	ld	a0,40(a5)
ffffffffc02057b2:	4685                	li	a3,1
ffffffffc02057b4:	4611                	li	a2,4
ffffffffc02057b6:	85a2                	mv	a1,s0
ffffffffc02057b8:	e64fe0ef          	jal	ra,ffffffffc0203e1c <user_mem_check>
    if (store != NULL &&
ffffffffc02057bc:	c909                	beqz	a0,ffffffffc02057ce <sys_wait+0x34>
    return do_wait(pid, store);
ffffffffc02057be:	85a2                	mv	a1,s0
}
ffffffffc02057c0:	6442                	ld	s0,16(sp)
ffffffffc02057c2:	60e2                	ld	ra,24(sp)
    return do_wait(pid, store);
ffffffffc02057c4:	8526                	mv	a0,s1
}
ffffffffc02057c6:	64a2                	ld	s1,8(sp)
ffffffffc02057c8:	6105                	addi	sp,sp,32
    return do_wait(pid, store);
ffffffffc02057ca:	b90ff06f          	j	ffffffffc0204b5a <do_wait>
}
ffffffffc02057ce:	60e2                	ld	ra,24(sp)
ffffffffc02057d0:	6442                	ld	s0,16(sp)
ffffffffc02057d2:	64a2                	ld	s1,8(sp)
ffffffffc02057d4:	5575                	li	a0,-3
ffffffffc02057d6:	6105                	addi	sp,sp,32
ffffffffc02057d8:	8082                	ret

ffffffffc02057da <sys_fork>:
    return do_fork(0, current->tf->gpr.sp, current->tf);
ffffffffc02057da:	000c1797          	auipc	a5,0xc1
ffffffffc02057de:	40e7b783          	ld	a5,1038(a5) # ffffffffc02c6be8 <current>
ffffffffc02057e2:	73d0                	ld	a2,160(a5)
ffffffffc02057e4:	4501                	li	a0,0
ffffffffc02057e6:	6a0c                	ld	a1,16(a2)
ffffffffc02057e8:	ce5fe06f          	j	ffffffffc02044cc <do_fork>

ffffffffc02057ec <sys_exit>:
    return do_exit((int)arg[0]);
ffffffffc02057ec:	4108                	lw	a0,0(a0)
ffffffffc02057ee:	a2eff06f          	j	ffffffffc0204a1c <do_exit>

ffffffffc02057f2 <syscall>:
 * 从 current->tf 读 a0 作为调用号、a1~a5 作为参数，查表分发，
 * 结果写回 tf->gpr.a0，由 __trapret 的 RESTORE_ALL 装回用户 a0。
 */
void
syscall(void)
{
ffffffffc02057f2:	7139                	addi	sp,sp,-64
    struct trapframe *tf = current->tf;
ffffffffc02057f4:	000c1797          	auipc	a5,0xc1
ffffffffc02057f8:	3f47b783          	ld	a5,1012(a5) # ffffffffc02c6be8 <current>
{
ffffffffc02057fc:	f822                	sd	s0,48(sp)
    struct trapframe *tf = current->tf;
ffffffffc02057fe:	73c0                	ld	s0,160(a5)
{
ffffffffc0205800:	fc06                	sd	ra,56(sp)
    arg[3] = tf->gpr.a4;
    arg[4] = tf->gpr.a5;

    // 三重检查：非负、不越界、表项非空；结果写回 trapframe 的 a0，
    // 由 __trapret 的 RESTORE_ALL 装回用户 a0
    if (num >= 0 && num < NUM_SYSCALLS && syscalls[num] != NULL)
ffffffffc0205802:	0ff00713          	li	a4,255
    arg[0] = tf->gpr.a1;
ffffffffc0205806:	05843803          	ld	a6,88(s0)
    arg[1] = tf->gpr.a2;
ffffffffc020580a:	7028                	ld	a0,96(s0)
    arg[2] = tf->gpr.a3;
ffffffffc020580c:	742c                	ld	a1,104(s0)
    arg[3] = tf->gpr.a4;
ffffffffc020580e:	7830                	ld	a2,112(s0)
    arg[4] = tf->gpr.a5;
ffffffffc0205810:	7c34                	ld	a3,120(s0)
    if (num >= 0 && num < NUM_SYSCALLS && syscalls[num] != NULL)
ffffffffc0205812:	483c                	lw	a5,80(s0)
    arg[0] = tf->gpr.a1;
ffffffffc0205814:	e442                	sd	a6,8(sp)
    arg[1] = tf->gpr.a2;
ffffffffc0205816:	e82a                	sd	a0,16(sp)
    arg[2] = tf->gpr.a3;
ffffffffc0205818:	ec2e                	sd	a1,24(sp)
    arg[3] = tf->gpr.a4;
ffffffffc020581a:	f032                	sd	a2,32(sp)
    arg[4] = tf->gpr.a5;
ffffffffc020581c:	f436                	sd	a3,40(sp)
    if (num >= 0 && num < NUM_SYSCALLS && syscalls[num] != NULL)
ffffffffc020581e:	02f76163          	bltu	a4,a5,ffffffffc0205840 <syscall+0x4e>
ffffffffc0205822:	078e                	slli	a5,a5,0x3
ffffffffc0205824:	00002717          	auipc	a4,0x2
ffffffffc0205828:	efc70713          	addi	a4,a4,-260 # ffffffffc0207720 <syscalls>
ffffffffc020582c:	97ba                	add	a5,a5,a4
ffffffffc020582e:	639c                	ld	a5,0(a5)
ffffffffc0205830:	cb81                	beqz	a5,ffffffffc0205840 <syscall+0x4e>
        tf->gpr.a0 = syscalls[num](arg);
ffffffffc0205832:	0028                	addi	a0,sp,8
ffffffffc0205834:	9782                	jalr	a5
    else
        tf->gpr.a0 = -E_INVAL;
}
ffffffffc0205836:	70e2                	ld	ra,56(sp)
        tf->gpr.a0 = syscalls[num](arg);
ffffffffc0205838:	e828                	sd	a0,80(s0)
}
ffffffffc020583a:	7442                	ld	s0,48(sp)
ffffffffc020583c:	6121                	addi	sp,sp,64
ffffffffc020583e:	8082                	ret
        tf->gpr.a0 = -E_INVAL;
ffffffffc0205840:	57f5                	li	a5,-3
}
ffffffffc0205842:	70e2                	ld	ra,56(sp)
        tf->gpr.a0 = -E_INVAL;
ffffffffc0205844:	e83c                	sd	a5,80(s0)
}
ffffffffc0205846:	7442                	ld	s0,48(sp)
ffffffffc0205848:	6121                	addi	sp,sp,64
ffffffffc020584a:	8082                	ret

ffffffffc020584c <hash32>:
 *
 * High bits are more random, so we use them.
 * */
uint32_t
hash32(uint32_t val, unsigned int bits) {
    uint32_t hash = val * GOLDEN_RATIO_PRIME_32;
ffffffffc020584c:	9e3707b7          	lui	a5,0x9e370
ffffffffc0205850:	2785                	addiw	a5,a5,1
ffffffffc0205852:	02a7853b          	mulw	a0,a5,a0
    return (hash >> (32 - bits));
ffffffffc0205856:	02000793          	li	a5,32
ffffffffc020585a:	9f8d                	subw	a5,a5,a1
}
ffffffffc020585c:	00f5553b          	srlw	a0,a0,a5
ffffffffc0205860:	8082                	ret

ffffffffc0205862 <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
ffffffffc0205862:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0205866:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
ffffffffc0205868:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc020586c:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
ffffffffc020586e:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0205872:	f022                	sd	s0,32(sp)
ffffffffc0205874:	ec26                	sd	s1,24(sp)
ffffffffc0205876:	e84a                	sd	s2,16(sp)
ffffffffc0205878:	f406                	sd	ra,40(sp)
ffffffffc020587a:	e44e                	sd	s3,8(sp)
ffffffffc020587c:	84aa                	mv	s1,a0
ffffffffc020587e:	892e                	mv	s2,a1
    // first recursively print all preceding (more significant) digits
    if (num >= base) {
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
ffffffffc0205880:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
ffffffffc0205884:	2a01                	sext.w	s4,s4
    if (num >= base) {
ffffffffc0205886:	03067e63          	bgeu	a2,a6,ffffffffc02058c2 <printnum+0x60>
ffffffffc020588a:	89be                	mv	s3,a5
        while (-- width > 0)
ffffffffc020588c:	00805763          	blez	s0,ffffffffc020589a <printnum+0x38>
ffffffffc0205890:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
ffffffffc0205892:	85ca                	mv	a1,s2
ffffffffc0205894:	854e                	mv	a0,s3
ffffffffc0205896:	9482                	jalr	s1
        while (-- width > 0)
ffffffffc0205898:	fc65                	bnez	s0,ffffffffc0205890 <printnum+0x2e>
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
ffffffffc020589a:	1a02                	slli	s4,s4,0x20
ffffffffc020589c:	00002797          	auipc	a5,0x2
ffffffffc02058a0:	68478793          	addi	a5,a5,1668 # ffffffffc0207f20 <syscalls+0x800>
ffffffffc02058a4:	020a5a13          	srli	s4,s4,0x20
ffffffffc02058a8:	9a3e                	add	s4,s4,a5
    // Crashes if num >= base. No idea what going on here
    // Here is a quick fix
    // update: Stack grows downward and destory the SBI
    // sbi_console_putchar("0123456789abcdef"[mod]);
    // (*(int *)putdat)++;
}
ffffffffc02058aa:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc02058ac:	000a4503          	lbu	a0,0(s4)
}
ffffffffc02058b0:	70a2                	ld	ra,40(sp)
ffffffffc02058b2:	69a2                	ld	s3,8(sp)
ffffffffc02058b4:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc02058b6:	85ca                	mv	a1,s2
ffffffffc02058b8:	87a6                	mv	a5,s1
}
ffffffffc02058ba:	6942                	ld	s2,16(sp)
ffffffffc02058bc:	64e2                	ld	s1,24(sp)
ffffffffc02058be:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
ffffffffc02058c0:	8782                	jr	a5
        printnum(putch, putdat, result, base, width - 1, padc);
ffffffffc02058c2:	03065633          	divu	a2,a2,a6
ffffffffc02058c6:	8722                	mv	a4,s0
ffffffffc02058c8:	f9bff0ef          	jal	ra,ffffffffc0205862 <printnum>
ffffffffc02058cc:	b7f9                	j	ffffffffc020589a <printnum+0x38>

ffffffffc02058ce <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
ffffffffc02058ce:	7119                	addi	sp,sp,-128
ffffffffc02058d0:	f4a6                	sd	s1,104(sp)
ffffffffc02058d2:	f0ca                	sd	s2,96(sp)
ffffffffc02058d4:	ecce                	sd	s3,88(sp)
ffffffffc02058d6:	e8d2                	sd	s4,80(sp)
ffffffffc02058d8:	e4d6                	sd	s5,72(sp)
ffffffffc02058da:	e0da                	sd	s6,64(sp)
ffffffffc02058dc:	fc5e                	sd	s7,56(sp)
ffffffffc02058de:	f06a                	sd	s10,32(sp)
ffffffffc02058e0:	fc86                	sd	ra,120(sp)
ffffffffc02058e2:	f8a2                	sd	s0,112(sp)
ffffffffc02058e4:	f862                	sd	s8,48(sp)
ffffffffc02058e6:	f466                	sd	s9,40(sp)
ffffffffc02058e8:	ec6e                	sd	s11,24(sp)
ffffffffc02058ea:	892a                	mv	s2,a0
ffffffffc02058ec:	84ae                	mv	s1,a1
ffffffffc02058ee:	8d32                	mv	s10,a2
ffffffffc02058f0:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc02058f2:	02500993          	li	s3,37
            putch(ch, putdat);
        }

        // Process a %-escape sequence
        char padc = ' ';
        width = precision = -1;
ffffffffc02058f6:	5b7d                	li	s6,-1
ffffffffc02058f8:	00002a97          	auipc	s5,0x2
ffffffffc02058fc:	654a8a93          	addi	s5,s5,1620 # ffffffffc0207f4c <syscalls+0x82c>
        case 'e':
            err = va_arg(ap, int);
            if (err < 0) {
                err = -err;
            }
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0205900:	00003b97          	auipc	s7,0x3
ffffffffc0205904:	868b8b93          	addi	s7,s7,-1944 # ffffffffc0208168 <error_string>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0205908:	000d4503          	lbu	a0,0(s10)
ffffffffc020590c:	001d0413          	addi	s0,s10,1
ffffffffc0205910:	01350a63          	beq	a0,s3,ffffffffc0205924 <vprintfmt+0x56>
            if (ch == '\0') {
ffffffffc0205914:	c121                	beqz	a0,ffffffffc0205954 <vprintfmt+0x86>
            putch(ch, putdat);
ffffffffc0205916:	85a6                	mv	a1,s1
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0205918:	0405                	addi	s0,s0,1
            putch(ch, putdat);
ffffffffc020591a:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc020591c:	fff44503          	lbu	a0,-1(s0)
ffffffffc0205920:	ff351ae3          	bne	a0,s3,ffffffffc0205914 <vprintfmt+0x46>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205924:	00044603          	lbu	a2,0(s0)
        char padc = ' ';
ffffffffc0205928:	02000793          	li	a5,32
        lflag = altflag = 0;
ffffffffc020592c:	4c81                	li	s9,0
ffffffffc020592e:	4881                	li	a7,0
        width = precision = -1;
ffffffffc0205930:	5c7d                	li	s8,-1
ffffffffc0205932:	5dfd                	li	s11,-1
ffffffffc0205934:	05500513          	li	a0,85
                if (ch < '0' || ch > '9') {
ffffffffc0205938:	4825                	li	a6,9
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc020593a:	fdd6059b          	addiw	a1,a2,-35
ffffffffc020593e:	0ff5f593          	zext.b	a1,a1
ffffffffc0205942:	00140d13          	addi	s10,s0,1
ffffffffc0205946:	04b56263          	bltu	a0,a1,ffffffffc020598a <vprintfmt+0xbc>
ffffffffc020594a:	058a                	slli	a1,a1,0x2
ffffffffc020594c:	95d6                	add	a1,a1,s5
ffffffffc020594e:	4194                	lw	a3,0(a1)
ffffffffc0205950:	96d6                	add	a3,a3,s5
ffffffffc0205952:	8682                	jr	a3
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
ffffffffc0205954:	70e6                	ld	ra,120(sp)
ffffffffc0205956:	7446                	ld	s0,112(sp)
ffffffffc0205958:	74a6                	ld	s1,104(sp)
ffffffffc020595a:	7906                	ld	s2,96(sp)
ffffffffc020595c:	69e6                	ld	s3,88(sp)
ffffffffc020595e:	6a46                	ld	s4,80(sp)
ffffffffc0205960:	6aa6                	ld	s5,72(sp)
ffffffffc0205962:	6b06                	ld	s6,64(sp)
ffffffffc0205964:	7be2                	ld	s7,56(sp)
ffffffffc0205966:	7c42                	ld	s8,48(sp)
ffffffffc0205968:	7ca2                	ld	s9,40(sp)
ffffffffc020596a:	7d02                	ld	s10,32(sp)
ffffffffc020596c:	6de2                	ld	s11,24(sp)
ffffffffc020596e:	6109                	addi	sp,sp,128
ffffffffc0205970:	8082                	ret
            padc = '0';
ffffffffc0205972:	87b2                	mv	a5,a2
            goto reswitch;
ffffffffc0205974:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205978:	846a                	mv	s0,s10
ffffffffc020597a:	00140d13          	addi	s10,s0,1
ffffffffc020597e:	fdd6059b          	addiw	a1,a2,-35
ffffffffc0205982:	0ff5f593          	zext.b	a1,a1
ffffffffc0205986:	fcb572e3          	bgeu	a0,a1,ffffffffc020594a <vprintfmt+0x7c>
            putch('%', putdat);
ffffffffc020598a:	85a6                	mv	a1,s1
ffffffffc020598c:	02500513          	li	a0,37
ffffffffc0205990:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
ffffffffc0205992:	fff44783          	lbu	a5,-1(s0)
ffffffffc0205996:	8d22                	mv	s10,s0
ffffffffc0205998:	f73788e3          	beq	a5,s3,ffffffffc0205908 <vprintfmt+0x3a>
ffffffffc020599c:	ffed4783          	lbu	a5,-2(s10)
ffffffffc02059a0:	1d7d                	addi	s10,s10,-1
ffffffffc02059a2:	ff379de3          	bne	a5,s3,ffffffffc020599c <vprintfmt+0xce>
ffffffffc02059a6:	b78d                	j	ffffffffc0205908 <vprintfmt+0x3a>
                precision = precision * 10 + ch - '0';
ffffffffc02059a8:	fd060c1b          	addiw	s8,a2,-48
                ch = *fmt;
ffffffffc02059ac:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02059b0:	846a                	mv	s0,s10
                if (ch < '0' || ch > '9') {
ffffffffc02059b2:	fd06069b          	addiw	a3,a2,-48
                ch = *fmt;
ffffffffc02059b6:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc02059ba:	02d86463          	bltu	a6,a3,ffffffffc02059e2 <vprintfmt+0x114>
                ch = *fmt;
ffffffffc02059be:	00144603          	lbu	a2,1(s0)
                precision = precision * 10 + ch - '0';
ffffffffc02059c2:	002c169b          	slliw	a3,s8,0x2
ffffffffc02059c6:	0186873b          	addw	a4,a3,s8
ffffffffc02059ca:	0017171b          	slliw	a4,a4,0x1
ffffffffc02059ce:	9f2d                	addw	a4,a4,a1
                if (ch < '0' || ch > '9') {
ffffffffc02059d0:	fd06069b          	addiw	a3,a2,-48
            for (precision = 0; ; ++ fmt) {
ffffffffc02059d4:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
ffffffffc02059d6:	fd070c1b          	addiw	s8,a4,-48
                ch = *fmt;
ffffffffc02059da:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc02059de:	fed870e3          	bgeu	a6,a3,ffffffffc02059be <vprintfmt+0xf0>
            if (width < 0)
ffffffffc02059e2:	f40ddce3          	bgez	s11,ffffffffc020593a <vprintfmt+0x6c>
                width = precision, precision = -1;
ffffffffc02059e6:	8de2                	mv	s11,s8
ffffffffc02059e8:	5c7d                	li	s8,-1
ffffffffc02059ea:	bf81                	j	ffffffffc020593a <vprintfmt+0x6c>
            if (width < 0)
ffffffffc02059ec:	fffdc693          	not	a3,s11
ffffffffc02059f0:	96fd                	srai	a3,a3,0x3f
ffffffffc02059f2:	00ddfdb3          	and	s11,s11,a3
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02059f6:	00144603          	lbu	a2,1(s0)
ffffffffc02059fa:	2d81                	sext.w	s11,s11
ffffffffc02059fc:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc02059fe:	bf35                	j	ffffffffc020593a <vprintfmt+0x6c>
            precision = va_arg(ap, int);
ffffffffc0205a00:	000a2c03          	lw	s8,0(s4)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205a04:	00144603          	lbu	a2,1(s0)
            precision = va_arg(ap, int);
ffffffffc0205a08:	0a21                	addi	s4,s4,8
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205a0a:	846a                	mv	s0,s10
            goto process_precision;
ffffffffc0205a0c:	bfd9                	j	ffffffffc02059e2 <vprintfmt+0x114>
    if (lflag >= 2) {
ffffffffc0205a0e:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0205a10:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0205a14:	01174463          	blt	a4,a7,ffffffffc0205a1c <vprintfmt+0x14e>
    else if (lflag) {
ffffffffc0205a18:	1a088e63          	beqz	a7,ffffffffc0205bd4 <vprintfmt+0x306>
        return va_arg(*ap, unsigned long);
ffffffffc0205a1c:	000a3603          	ld	a2,0(s4)
ffffffffc0205a20:	46c1                	li	a3,16
ffffffffc0205a22:	8a2e                	mv	s4,a1
            printnum(putch, putdat, num, base, width, padc);
ffffffffc0205a24:	2781                	sext.w	a5,a5
ffffffffc0205a26:	876e                	mv	a4,s11
ffffffffc0205a28:	85a6                	mv	a1,s1
ffffffffc0205a2a:	854a                	mv	a0,s2
ffffffffc0205a2c:	e37ff0ef          	jal	ra,ffffffffc0205862 <printnum>
            break;
ffffffffc0205a30:	bde1                	j	ffffffffc0205908 <vprintfmt+0x3a>
            putch(va_arg(ap, int), putdat);
ffffffffc0205a32:	000a2503          	lw	a0,0(s4)
ffffffffc0205a36:	85a6                	mv	a1,s1
ffffffffc0205a38:	0a21                	addi	s4,s4,8
ffffffffc0205a3a:	9902                	jalr	s2
            break;
ffffffffc0205a3c:	b5f1                	j	ffffffffc0205908 <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0205a3e:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0205a40:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0205a44:	01174463          	blt	a4,a7,ffffffffc0205a4c <vprintfmt+0x17e>
    else if (lflag) {
ffffffffc0205a48:	18088163          	beqz	a7,ffffffffc0205bca <vprintfmt+0x2fc>
        return va_arg(*ap, unsigned long);
ffffffffc0205a4c:	000a3603          	ld	a2,0(s4)
ffffffffc0205a50:	46a9                	li	a3,10
ffffffffc0205a52:	8a2e                	mv	s4,a1
ffffffffc0205a54:	bfc1                	j	ffffffffc0205a24 <vprintfmt+0x156>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205a56:	00144603          	lbu	a2,1(s0)
            altflag = 1;
ffffffffc0205a5a:	4c85                	li	s9,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205a5c:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0205a5e:	bdf1                	j	ffffffffc020593a <vprintfmt+0x6c>
            putch(ch, putdat);
ffffffffc0205a60:	85a6                	mv	a1,s1
ffffffffc0205a62:	02500513          	li	a0,37
ffffffffc0205a66:	9902                	jalr	s2
            break;
ffffffffc0205a68:	b545                	j	ffffffffc0205908 <vprintfmt+0x3a>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205a6a:	00144603          	lbu	a2,1(s0)
            lflag ++;
ffffffffc0205a6e:	2885                	addiw	a7,a7,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205a70:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0205a72:	b5e1                	j	ffffffffc020593a <vprintfmt+0x6c>
    if (lflag >= 2) {
ffffffffc0205a74:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0205a76:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0205a7a:	01174463          	blt	a4,a7,ffffffffc0205a82 <vprintfmt+0x1b4>
    else if (lflag) {
ffffffffc0205a7e:	14088163          	beqz	a7,ffffffffc0205bc0 <vprintfmt+0x2f2>
        return va_arg(*ap, unsigned long);
ffffffffc0205a82:	000a3603          	ld	a2,0(s4)
ffffffffc0205a86:	46a1                	li	a3,8
ffffffffc0205a88:	8a2e                	mv	s4,a1
ffffffffc0205a8a:	bf69                	j	ffffffffc0205a24 <vprintfmt+0x156>
            putch('0', putdat);
ffffffffc0205a8c:	03000513          	li	a0,48
ffffffffc0205a90:	85a6                	mv	a1,s1
ffffffffc0205a92:	e03e                	sd	a5,0(sp)
ffffffffc0205a94:	9902                	jalr	s2
            putch('x', putdat);
ffffffffc0205a96:	85a6                	mv	a1,s1
ffffffffc0205a98:	07800513          	li	a0,120
ffffffffc0205a9c:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0205a9e:	0a21                	addi	s4,s4,8
            goto number;
ffffffffc0205aa0:	6782                	ld	a5,0(sp)
ffffffffc0205aa2:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0205aa4:	ff8a3603          	ld	a2,-8(s4)
            goto number;
ffffffffc0205aa8:	bfb5                	j	ffffffffc0205a24 <vprintfmt+0x156>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0205aaa:	000a3403          	ld	s0,0(s4)
ffffffffc0205aae:	008a0713          	addi	a4,s4,8
ffffffffc0205ab2:	e03a                	sd	a4,0(sp)
ffffffffc0205ab4:	14040263          	beqz	s0,ffffffffc0205bf8 <vprintfmt+0x32a>
            if (width > 0 && padc != '-') {
ffffffffc0205ab8:	0fb05763          	blez	s11,ffffffffc0205ba6 <vprintfmt+0x2d8>
ffffffffc0205abc:	02d00693          	li	a3,45
ffffffffc0205ac0:	0cd79163          	bne	a5,a3,ffffffffc0205b82 <vprintfmt+0x2b4>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0205ac4:	00044783          	lbu	a5,0(s0)
ffffffffc0205ac8:	0007851b          	sext.w	a0,a5
ffffffffc0205acc:	cf85                	beqz	a5,ffffffffc0205b04 <vprintfmt+0x236>
ffffffffc0205ace:	00140a13          	addi	s4,s0,1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0205ad2:	05e00413          	li	s0,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0205ad6:	000c4563          	bltz	s8,ffffffffc0205ae0 <vprintfmt+0x212>
ffffffffc0205ada:	3c7d                	addiw	s8,s8,-1
ffffffffc0205adc:	036c0263          	beq	s8,s6,ffffffffc0205b00 <vprintfmt+0x232>
                    putch('?', putdat);
ffffffffc0205ae0:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0205ae2:	0e0c8e63          	beqz	s9,ffffffffc0205bde <vprintfmt+0x310>
ffffffffc0205ae6:	3781                	addiw	a5,a5,-32
ffffffffc0205ae8:	0ef47b63          	bgeu	s0,a5,ffffffffc0205bde <vprintfmt+0x310>
                    putch('?', putdat);
ffffffffc0205aec:	03f00513          	li	a0,63
ffffffffc0205af0:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0205af2:	000a4783          	lbu	a5,0(s4)
ffffffffc0205af6:	3dfd                	addiw	s11,s11,-1
ffffffffc0205af8:	0a05                	addi	s4,s4,1
ffffffffc0205afa:	0007851b          	sext.w	a0,a5
ffffffffc0205afe:	ffe1                	bnez	a5,ffffffffc0205ad6 <vprintfmt+0x208>
            for (; width > 0; width --) {
ffffffffc0205b00:	01b05963          	blez	s11,ffffffffc0205b12 <vprintfmt+0x244>
ffffffffc0205b04:	3dfd                	addiw	s11,s11,-1
                putch(' ', putdat);
ffffffffc0205b06:	85a6                	mv	a1,s1
ffffffffc0205b08:	02000513          	li	a0,32
ffffffffc0205b0c:	9902                	jalr	s2
            for (; width > 0; width --) {
ffffffffc0205b0e:	fe0d9be3          	bnez	s11,ffffffffc0205b04 <vprintfmt+0x236>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0205b12:	6a02                	ld	s4,0(sp)
ffffffffc0205b14:	bbd5                	j	ffffffffc0205908 <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0205b16:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0205b18:	008a0c93          	addi	s9,s4,8
    if (lflag >= 2) {
ffffffffc0205b1c:	01174463          	blt	a4,a7,ffffffffc0205b24 <vprintfmt+0x256>
    else if (lflag) {
ffffffffc0205b20:	08088d63          	beqz	a7,ffffffffc0205bba <vprintfmt+0x2ec>
        return va_arg(*ap, long);
ffffffffc0205b24:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
ffffffffc0205b28:	0a044d63          	bltz	s0,ffffffffc0205be2 <vprintfmt+0x314>
            num = getint(&ap, lflag);
ffffffffc0205b2c:	8622                	mv	a2,s0
ffffffffc0205b2e:	8a66                	mv	s4,s9
ffffffffc0205b30:	46a9                	li	a3,10
ffffffffc0205b32:	bdcd                	j	ffffffffc0205a24 <vprintfmt+0x156>
            err = va_arg(ap, int);
ffffffffc0205b34:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0205b38:	4761                	li	a4,24
            err = va_arg(ap, int);
ffffffffc0205b3a:	0a21                	addi	s4,s4,8
            if (err < 0) {
ffffffffc0205b3c:	41f7d69b          	sraiw	a3,a5,0x1f
ffffffffc0205b40:	8fb5                	xor	a5,a5,a3
ffffffffc0205b42:	40d786bb          	subw	a3,a5,a3
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0205b46:	02d74163          	blt	a4,a3,ffffffffc0205b68 <vprintfmt+0x29a>
ffffffffc0205b4a:	00369793          	slli	a5,a3,0x3
ffffffffc0205b4e:	97de                	add	a5,a5,s7
ffffffffc0205b50:	639c                	ld	a5,0(a5)
ffffffffc0205b52:	cb99                	beqz	a5,ffffffffc0205b68 <vprintfmt+0x29a>
                printfmt(putch, putdat, "%s", p);
ffffffffc0205b54:	86be                	mv	a3,a5
ffffffffc0205b56:	00000617          	auipc	a2,0x0
ffffffffc0205b5a:	1f260613          	addi	a2,a2,498 # ffffffffc0205d48 <etext+0x2c>
ffffffffc0205b5e:	85a6                	mv	a1,s1
ffffffffc0205b60:	854a                	mv	a0,s2
ffffffffc0205b62:	0ce000ef          	jal	ra,ffffffffc0205c30 <printfmt>
ffffffffc0205b66:	b34d                	j	ffffffffc0205908 <vprintfmt+0x3a>
                printfmt(putch, putdat, "error %d", err);
ffffffffc0205b68:	00002617          	auipc	a2,0x2
ffffffffc0205b6c:	3d860613          	addi	a2,a2,984 # ffffffffc0207f40 <syscalls+0x820>
ffffffffc0205b70:	85a6                	mv	a1,s1
ffffffffc0205b72:	854a                	mv	a0,s2
ffffffffc0205b74:	0bc000ef          	jal	ra,ffffffffc0205c30 <printfmt>
ffffffffc0205b78:	bb41                	j	ffffffffc0205908 <vprintfmt+0x3a>
                p = "(null)";
ffffffffc0205b7a:	00002417          	auipc	s0,0x2
ffffffffc0205b7e:	3be40413          	addi	s0,s0,958 # ffffffffc0207f38 <syscalls+0x818>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0205b82:	85e2                	mv	a1,s8
ffffffffc0205b84:	8522                	mv	a0,s0
ffffffffc0205b86:	e43e                	sd	a5,8(sp)
ffffffffc0205b88:	0e2000ef          	jal	ra,ffffffffc0205c6a <strnlen>
ffffffffc0205b8c:	40ad8dbb          	subw	s11,s11,a0
ffffffffc0205b90:	01b05b63          	blez	s11,ffffffffc0205ba6 <vprintfmt+0x2d8>
                    putch(padc, putdat);
ffffffffc0205b94:	67a2                	ld	a5,8(sp)
ffffffffc0205b96:	00078a1b          	sext.w	s4,a5
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0205b9a:	3dfd                	addiw	s11,s11,-1
                    putch(padc, putdat);
ffffffffc0205b9c:	85a6                	mv	a1,s1
ffffffffc0205b9e:	8552                	mv	a0,s4
ffffffffc0205ba0:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0205ba2:	fe0d9ce3          	bnez	s11,ffffffffc0205b9a <vprintfmt+0x2cc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0205ba6:	00044783          	lbu	a5,0(s0)
ffffffffc0205baa:	00140a13          	addi	s4,s0,1
ffffffffc0205bae:	0007851b          	sext.w	a0,a5
ffffffffc0205bb2:	d3a5                	beqz	a5,ffffffffc0205b12 <vprintfmt+0x244>
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0205bb4:	05e00413          	li	s0,94
ffffffffc0205bb8:	bf39                	j	ffffffffc0205ad6 <vprintfmt+0x208>
        return va_arg(*ap, int);
ffffffffc0205bba:	000a2403          	lw	s0,0(s4)
ffffffffc0205bbe:	b7ad                	j	ffffffffc0205b28 <vprintfmt+0x25a>
        return va_arg(*ap, unsigned int);
ffffffffc0205bc0:	000a6603          	lwu	a2,0(s4)
ffffffffc0205bc4:	46a1                	li	a3,8
ffffffffc0205bc6:	8a2e                	mv	s4,a1
ffffffffc0205bc8:	bdb1                	j	ffffffffc0205a24 <vprintfmt+0x156>
ffffffffc0205bca:	000a6603          	lwu	a2,0(s4)
ffffffffc0205bce:	46a9                	li	a3,10
ffffffffc0205bd0:	8a2e                	mv	s4,a1
ffffffffc0205bd2:	bd89                	j	ffffffffc0205a24 <vprintfmt+0x156>
ffffffffc0205bd4:	000a6603          	lwu	a2,0(s4)
ffffffffc0205bd8:	46c1                	li	a3,16
ffffffffc0205bda:	8a2e                	mv	s4,a1
ffffffffc0205bdc:	b5a1                	j	ffffffffc0205a24 <vprintfmt+0x156>
                    putch(ch, putdat);
ffffffffc0205bde:	9902                	jalr	s2
ffffffffc0205be0:	bf09                	j	ffffffffc0205af2 <vprintfmt+0x224>
                putch('-', putdat);
ffffffffc0205be2:	85a6                	mv	a1,s1
ffffffffc0205be4:	02d00513          	li	a0,45
ffffffffc0205be8:	e03e                	sd	a5,0(sp)
ffffffffc0205bea:	9902                	jalr	s2
                num = -(long long)num;
ffffffffc0205bec:	6782                	ld	a5,0(sp)
ffffffffc0205bee:	8a66                	mv	s4,s9
ffffffffc0205bf0:	40800633          	neg	a2,s0
ffffffffc0205bf4:	46a9                	li	a3,10
ffffffffc0205bf6:	b53d                	j	ffffffffc0205a24 <vprintfmt+0x156>
            if (width > 0 && padc != '-') {
ffffffffc0205bf8:	03b05163          	blez	s11,ffffffffc0205c1a <vprintfmt+0x34c>
ffffffffc0205bfc:	02d00693          	li	a3,45
ffffffffc0205c00:	f6d79de3          	bne	a5,a3,ffffffffc0205b7a <vprintfmt+0x2ac>
                p = "(null)";
ffffffffc0205c04:	00002417          	auipc	s0,0x2
ffffffffc0205c08:	33440413          	addi	s0,s0,820 # ffffffffc0207f38 <syscalls+0x818>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0205c0c:	02800793          	li	a5,40
ffffffffc0205c10:	02800513          	li	a0,40
ffffffffc0205c14:	00140a13          	addi	s4,s0,1
ffffffffc0205c18:	bd6d                	j	ffffffffc0205ad2 <vprintfmt+0x204>
ffffffffc0205c1a:	00002a17          	auipc	s4,0x2
ffffffffc0205c1e:	31fa0a13          	addi	s4,s4,799 # ffffffffc0207f39 <syscalls+0x819>
ffffffffc0205c22:	02800513          	li	a0,40
ffffffffc0205c26:	02800793          	li	a5,40
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0205c2a:	05e00413          	li	s0,94
ffffffffc0205c2e:	b565                	j	ffffffffc0205ad6 <vprintfmt+0x208>

ffffffffc0205c30 <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0205c30:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
ffffffffc0205c32:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0205c36:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0205c38:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0205c3a:	ec06                	sd	ra,24(sp)
ffffffffc0205c3c:	f83a                	sd	a4,48(sp)
ffffffffc0205c3e:	fc3e                	sd	a5,56(sp)
ffffffffc0205c40:	e0c2                	sd	a6,64(sp)
ffffffffc0205c42:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc0205c44:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0205c46:	c89ff0ef          	jal	ra,ffffffffc02058ce <vprintfmt>
}
ffffffffc0205c4a:	60e2                	ld	ra,24(sp)
ffffffffc0205c4c:	6161                	addi	sp,sp,80
ffffffffc0205c4e:	8082                	ret

ffffffffc0205c50 <strlen>:
 * The strlen() function returns the length of string @s.
 * */
size_t
strlen(const char *s) {
    size_t cnt = 0;
    while (*s ++ != '\0') {
ffffffffc0205c50:	00054783          	lbu	a5,0(a0)
strlen(const char *s) {
ffffffffc0205c54:	872a                	mv	a4,a0
    size_t cnt = 0;
ffffffffc0205c56:	4501                	li	a0,0
    while (*s ++ != '\0') {
ffffffffc0205c58:	cb81                	beqz	a5,ffffffffc0205c68 <strlen+0x18>
        cnt ++;
ffffffffc0205c5a:	0505                	addi	a0,a0,1
    while (*s ++ != '\0') {
ffffffffc0205c5c:	00a707b3          	add	a5,a4,a0
ffffffffc0205c60:	0007c783          	lbu	a5,0(a5)
ffffffffc0205c64:	fbfd                	bnez	a5,ffffffffc0205c5a <strlen+0xa>
ffffffffc0205c66:	8082                	ret
    }
    return cnt;
}
ffffffffc0205c68:	8082                	ret

ffffffffc0205c6a <strnlen>:
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
    size_t cnt = 0;
ffffffffc0205c6a:	4781                	li	a5,0
    while (cnt < len && *s ++ != '\0') {
ffffffffc0205c6c:	e589                	bnez	a1,ffffffffc0205c76 <strnlen+0xc>
ffffffffc0205c6e:	a811                	j	ffffffffc0205c82 <strnlen+0x18>
        cnt ++;
ffffffffc0205c70:	0785                	addi	a5,a5,1
    while (cnt < len && *s ++ != '\0') {
ffffffffc0205c72:	00f58863          	beq	a1,a5,ffffffffc0205c82 <strnlen+0x18>
ffffffffc0205c76:	00f50733          	add	a4,a0,a5
ffffffffc0205c7a:	00074703          	lbu	a4,0(a4)
ffffffffc0205c7e:	fb6d                	bnez	a4,ffffffffc0205c70 <strnlen+0x6>
ffffffffc0205c80:	85be                	mv	a1,a5
    }
    return cnt;
}
ffffffffc0205c82:	852e                	mv	a0,a1
ffffffffc0205c84:	8082                	ret

ffffffffc0205c86 <strcpy>:
char *
strcpy(char *dst, const char *src) {
#ifdef __HAVE_ARCH_STRCPY
    return __strcpy(dst, src);
#else
    char *p = dst;
ffffffffc0205c86:	87aa                	mv	a5,a0
    while ((*p ++ = *src ++) != '\0')
ffffffffc0205c88:	0005c703          	lbu	a4,0(a1)
ffffffffc0205c8c:	0785                	addi	a5,a5,1
ffffffffc0205c8e:	0585                	addi	a1,a1,1
ffffffffc0205c90:	fee78fa3          	sb	a4,-1(a5)
ffffffffc0205c94:	fb75                	bnez	a4,ffffffffc0205c88 <strcpy+0x2>
        /* nothing */;
    return dst;
#endif /* __HAVE_ARCH_STRCPY */
}
ffffffffc0205c96:	8082                	ret

ffffffffc0205c98 <strcmp>:
int
strcmp(const char *s1, const char *s2) {
#ifdef __HAVE_ARCH_STRCMP
    return __strcmp(s1, s2);
#else
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0205c98:	00054783          	lbu	a5,0(a0)
        s1 ++, s2 ++;
    }
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0205c9c:	0005c703          	lbu	a4,0(a1)
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0205ca0:	cb89                	beqz	a5,ffffffffc0205cb2 <strcmp+0x1a>
        s1 ++, s2 ++;
ffffffffc0205ca2:	0505                	addi	a0,a0,1
ffffffffc0205ca4:	0585                	addi	a1,a1,1
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0205ca6:	fee789e3          	beq	a5,a4,ffffffffc0205c98 <strcmp>
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0205caa:	0007851b          	sext.w	a0,a5
#endif /* __HAVE_ARCH_STRCMP */
}
ffffffffc0205cae:	9d19                	subw	a0,a0,a4
ffffffffc0205cb0:	8082                	ret
ffffffffc0205cb2:	4501                	li	a0,0
ffffffffc0205cb4:	bfed                	j	ffffffffc0205cae <strcmp+0x16>

ffffffffc0205cb6 <strncmp>:
 * the characters differ, until a terminating null-character is reached, or
 * until @n characters match in both strings, whichever happens first.
 * */
int
strncmp(const char *s1, const char *s2, size_t n) {
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0205cb6:	c20d                	beqz	a2,ffffffffc0205cd8 <strncmp+0x22>
ffffffffc0205cb8:	962e                	add	a2,a2,a1
ffffffffc0205cba:	a031                	j	ffffffffc0205cc6 <strncmp+0x10>
        n --, s1 ++, s2 ++;
ffffffffc0205cbc:	0505                	addi	a0,a0,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0205cbe:	00e79a63          	bne	a5,a4,ffffffffc0205cd2 <strncmp+0x1c>
ffffffffc0205cc2:	00b60b63          	beq	a2,a1,ffffffffc0205cd8 <strncmp+0x22>
ffffffffc0205cc6:	00054783          	lbu	a5,0(a0)
        n --, s1 ++, s2 ++;
ffffffffc0205cca:	0585                	addi	a1,a1,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0205ccc:	fff5c703          	lbu	a4,-1(a1)
ffffffffc0205cd0:	f7f5                	bnez	a5,ffffffffc0205cbc <strncmp+0x6>
    }
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0205cd2:	40e7853b          	subw	a0,a5,a4
}
ffffffffc0205cd6:	8082                	ret
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0205cd8:	4501                	li	a0,0
ffffffffc0205cda:	8082                	ret

ffffffffc0205cdc <strchr>:
 * The strchr() function returns a pointer to the first occurrence of
 * character in @s. If the value is not found, the function returns 'NULL'.
 * */
char *
strchr(const char *s, char c) {
    while (*s != '\0') {
ffffffffc0205cdc:	00054783          	lbu	a5,0(a0)
ffffffffc0205ce0:	c799                	beqz	a5,ffffffffc0205cee <strchr+0x12>
        if (*s == c) {
ffffffffc0205ce2:	00f58763          	beq	a1,a5,ffffffffc0205cf0 <strchr+0x14>
    while (*s != '\0') {
ffffffffc0205ce6:	00154783          	lbu	a5,1(a0)
            return (char *)s;
        }
        s ++;
ffffffffc0205cea:	0505                	addi	a0,a0,1
    while (*s != '\0') {
ffffffffc0205cec:	fbfd                	bnez	a5,ffffffffc0205ce2 <strchr+0x6>
    }
    return NULL;
ffffffffc0205cee:	4501                	li	a0,0
}
ffffffffc0205cf0:	8082                	ret

ffffffffc0205cf2 <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
ffffffffc0205cf2:	ca01                	beqz	a2,ffffffffc0205d02 <memset+0x10>
ffffffffc0205cf4:	962a                	add	a2,a2,a0
    char *p = s;
ffffffffc0205cf6:	87aa                	mv	a5,a0
        *p ++ = c;
ffffffffc0205cf8:	0785                	addi	a5,a5,1
ffffffffc0205cfa:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
ffffffffc0205cfe:	fec79de3          	bne	a5,a2,ffffffffc0205cf8 <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
ffffffffc0205d02:	8082                	ret

ffffffffc0205d04 <memcpy>:
#ifdef __HAVE_ARCH_MEMCPY
    return __memcpy(dst, src, n);
#else
    const char *s = src;
    char *d = dst;
    while (n -- > 0) {
ffffffffc0205d04:	ca19                	beqz	a2,ffffffffc0205d1a <memcpy+0x16>
ffffffffc0205d06:	962e                	add	a2,a2,a1
    char *d = dst;
ffffffffc0205d08:	87aa                	mv	a5,a0
        *d ++ = *s ++;
ffffffffc0205d0a:	0005c703          	lbu	a4,0(a1)
ffffffffc0205d0e:	0585                	addi	a1,a1,1
ffffffffc0205d10:	0785                	addi	a5,a5,1
ffffffffc0205d12:	fee78fa3          	sb	a4,-1(a5)
    while (n -- > 0) {
ffffffffc0205d16:	fec59ae3          	bne	a1,a2,ffffffffc0205d0a <memcpy+0x6>
    }
    return dst;
#endif /* __HAVE_ARCH_MEMCPY */
}
ffffffffc0205d1a:	8082                	ret
