addi t0, zero, 0     # loop variable
addi t1, zero, 5   # loop upper bound
addi t2, zero, 0     # sum
loop:
    addi t0, t0, 1
    add t2, t0, t2
    beq t0, t1, next # i == 100?
    beq zero, zero, loop

next:   
    # store result
    lui t0, 0x80400  # base ram address
    sw t2, 0x100(t0)

    # CSR寄存器测试开始
    # 定义CSR地址
    li t3, 0x300  # MSTATUS
    li t4, 0x304  # MIE  
    li t5, 0x305  # MTVEC
    li t6, 0x340  # MSCRATCH
    li s0, 0x341  # MEPC
    li s1, 0x342  # MCAUSE
    li s2, 0x344  # MIP

    # 测试数据
    li a0, 0x12345678
    li a1, 0x0000FFFF
    li a2, 0xFFFF0000
    li a3, 0xAAAAAAAA
    li a4, 0x5555abcd

    # 测试CSRRW (原子性地读写CSR)
    csrrw zero, pmpcfg0, a4
    csrrw zero, pmpaddr0, a3
    csrrw zero, mtvec, a0    # 写MTVEC，不读取旧值
    csrrw t0, mscratch, a1      # 写MSCRATCH，同时读取旧值到t0
    csrrc t0, mscratch, a1      # 写MSCRATCH，同时读取旧值到t0
    csrrs t0, mscratch, a1      # 写MSCRATCH，同时读取旧值到t0

    # 测试CSRRS (原子性地设置位)
    csrrs t1, mepc, a2      # 设置MEPC的高16位，读取旧值到t1
    csrrs zero, mcause, a3    # 设置MCAUSE的某些位，不读取旧值
    
    # 测试CSRRC (原子性地清除位)  
    csrrc t2, mip, a4      # 清除MIP的交替位，读取旧值到t2
    csrrw zero, mstatus, a1    # 清除MSTATUS的低16位，不读取旧值
    csrrw t2, mie, a4 
    # 验证读写结果
    # 读取所有CSR寄存器到临时寄存器
    csrr s3, mstatus  # MSTATUS
    csrr s4, mie  # MIE
    csrr s5, mtvec  # MTVEC
    csrr s6, mscratch  # MSCRATCH  
    csrr s7, mepc  # MEPC
    csrr s8, mcause  # MCAUSE
    csrr s9, mip  # MIP

    # 将CSR读取结果存储到内存
    lui t0, 0x80400
    sw s3, 0x104(t0)  # 存储MSTATUS
    sw s4, 0x108(t0)  # 存储MIE
    sw s5, 0x10C(t0)  # 存储MTVEC
    sw s6, 0x110(t0)  # 存储MSCRATCH
    sw s7, 0x114(t0)  # 存储MEPC
    sw s8, 0x118(t0)  # 存储MCAUSE
    sw s9, 0x11C(t0)  # 存储MIP

    # 串口输出测试完成信息
    lui t0, 0x10000  # serial address

.TESTW1:
    lb t1, 5(t0)
    andi t1, t1, 0x20
    beq t1, zero, .TESTW1 
    # do not write when serial is in used

    addi a0, zero, 'C'
    sb a0, 0(t0)

.TESTW2:
    lb t1, 5(t0)
    andi t1, t1, 0x20
    beq t1, zero, .TESTW2

    addi a0, zero, 'S'
    sb a0, 0(t0)

.TESTW3:
    lb t1, 5(t0)
    andi t1, t1, 0x20
    beq t1, zero, .TESTW3

    addi a0, zero, 'R'
    sb a0, 0(t0)

.TESTW4:
    lb t1, 5(t0)
    andi t1, t1, 0x20
    beq t1, zero, .TESTW4

    addi a0, zero, ' '
    sb a0, 0(t0)

.TESTW5:
    lb t1, 5(t0)
    andi t1, t1, 0x20
    beq t1, zero, .TESTW5

    addi a0, zero, 'O'
    sb a0, 0(t0)

.TESTW6:
    lb t1, 5(t0)
    andi t1, t1, 0x20
    beq t1, zero, .TESTW6

    addi a0, zero, 'K'
    sb a0, 0(t0)

.TESTW7:
    lb t1, 5(t0)
    andi t1, t1, 0x20
    beq t1, zero, .TESTW7

    addi a0, zero, '!'
    sb a0, 0(t0)

end:
    beq zero, zero, end 
    # loop forever, let pc under control