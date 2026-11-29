#include <stdio.h>
#include <ulib.h>

volatile int cow_value = 0x12345678;

int
main(void)
{
    int pid, code;
    int parent_value = cow_value;

    cprintf("cowtest: before fork, value = 0x%x\n", cow_value);
    if ((pid = fork()) == 0)
    {
        cow_value = 0xdeadbeef;
        cprintf("cowtest: child value = 0x%x\n", cow_value);
        exit(0);
    }

    assert(pid > 0);
    assert(waitpid(pid, &code) == 0 && code == 0);
    assert(cow_value == parent_value);
    cprintf("cowtest: parent value = 0x%x\n", cow_value);
    cow_value = parent_value + 1;
    assert(cow_value == parent_value + 1);
    cprintf("cowtest: parent write ok.\n");
    cprintf("cowtest pass.\n");
    return 0;
}
