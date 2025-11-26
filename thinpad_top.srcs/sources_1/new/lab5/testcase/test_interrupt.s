.section .text
    .globl _start

# 参数：单核 hart0，CLINT: mtime = 0x0200BFF8, mtimecmp(hart0) = 0x02004000
# 间隔（ticks）= 1000000

_start:
    lui  sp, 0x80500        # 设置栈顶地址
    # 设置 mtvec 到 handler
    la   t0, main_loop
    csrw mepc, t0
    la   t0, timer_handler
    csrw mtvec, t0

    # 使能机器定时器中断 MTIE
    li   t0, 1<<7
    csrrs x0, mie, t0

    # 初始：把 mtimecmp 设为 mtime + INTERVAL（安全的 32-bit 序列）
    # t0 = &mtime (0x0200BFF8)
    lui  t0, 0x200C
    addi t0, t0, -8

read_mtime0:
    lw   t2, 4(t0)   # hi
    lw   t1, 0(t0)   # lo
    lw   t3, 4(t0)   # hi'
    bne  t2, t3, read_mtime0

    li   t4, 1000
    add  t5, t1, t4       # new low
    sltu t6, t5, t1       # carry
    add  t2, t2, t6       # new high

    # s0 = &mtimecmp (0x02004000)
    lui  s0, 0x2004

    # 安全写入 mtimecmp: high = 0xffffffff -> low -> high=target_hi
    li   s1, -1
    sw   s1, 4(s0)
    sw   t5, 0(s0)
    sw   t2, 4(s0)
    mret

main_loop:
    addi a1,a1,1
    j main_loop

################################################################################
# 机器中断处理程序：更新 mtimecmp 为当前 mtime + INTERVAL，并返回 (mret)
################################################################################
timer_handler:
    # 保存需要的寄存器（ra, t0, t1, t2, s0, s1）
    addi sp, sp, -24
    sw   ra, 20(sp)
    sw   t0, 16(sp)
    sw   t1, 12(sp)
    sw   t2, 8(sp)
    sw   s0, 4(sp)
    sw   s1, 0(sp)

    # 读取当前 mtime（safe read）
    lui  t0, 0x200C
    addi t0, t0, -8
read_mtime1:
    lw   t2, 4(t0)
    lw   t1, 0(t0)
    lw   t3, 4(t0)
    bne  t2, t3, read_mtime1

    li   t4, 1000
    add  t5, t1, t4
    sltu t6, t5, t1
    add  t2, t2, t6

    # 写回 mtimecmp（safe），使用 s0/s1
    lui  s0, 0x2004
    li   s1, -1
    sw   s1, 4(s0)
    sw   t5, 0(s0)
    sw   t2, 4(s0)

    # 恢复并返回
    lw   s1, 0(sp)
    lw   s0, 4(sp)
    lw   t2, 8(sp)
    lw   t1, 12(sp)
    lw   t0, 16(sp)
    lw   ra, 20(sp)
    addi sp, sp, 24
    mret