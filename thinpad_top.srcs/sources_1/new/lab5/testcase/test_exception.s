.section .text
.global _start
la t0, exception_handler
csrw mtvec, t0
lui sp, 0x80080        # 设置栈顶地址
csrw mscratch, sp   # 设置 mscratch 寄存器
la t0, _start
csrw mepc, t0       # 设置异常返回地址为_start
j _test_begin
_test_begin:
    mret
_start:
    # Test 1: Instruction address misaligned (0)
    # 跳转到非对齐地址
    li t0, 0x1003          # 加载非对齐地址（0x1003不是4字节对齐）
    jr t0                  # 跳转到非对齐地址，应该触发异常

.align 2
test_inst_acc_fault:
    # Test 2: Instruction access fault (1)
    # 尝试执行不可访问内存区域的指令
    li t0, 0x00000000      # 通常这是不可执行的内存区域
    jr t0                  # 跳转到可能不可访问的地址

.align 2
test_illegal_inst:
    # Test 3: Illegal instruction (2)
    # .word 0b0110000_00010_00100_001_01000_0010011      
    .word 0x60221413       # 非法的CTZ指令
    nop
.align 2
test_illegal_inst2:
    # Test 3.1: Illegal instruction (2)
    .word 0x00000000        # 明确的非法指令
    nop                    # 如果异常处理正确，这不会执行

.align 2
test_breakpoint:
    # Test 4: Breakpoint (3)
    ebreak                 # 断点异常
    nop                    # 断点后的指令

.align 2
test_load_misaligned:
    # Test 5: Load address misaligned (4)
    lui t0, 0x80400
    lw t1, 0(t0)           # 正常加载
    li t0, 0x1001          # 非对齐地址
    lw t1, 0(t0)           # 从非对齐地址加载字，应该触发异常

.align 2
test_load_acc_fault:
    # Test 6: Load access fault (5)
    li t0, 0x00000000      # 通常不可读的内存区域
    lw t1, 0(t0)           # 从不可访问地址加载，应该触发异常

.align 2
test_store_misaligned:
    # Test 7: Store address misaligned (6)
    lui t0, 0x80400
    li t1, 0x87654321
    sw t1, 0(t0)           # 正常存储
    li t0, 0x1001          # 非对齐地址
    li t1, 0x12345678
    sw t1, 0(t0)           # 向非对齐地址存储字，应该触发异常

.align 2
test_store_acc_fault:
    # Test 8: Store access fault (7)
    li t0, 0x00000000      # 通常不可写的内存区域
    li t1, 0x12345678
    sw t1, 0(t0)           # 向不可访问地址存储，应该触发异常

.align 2
normal_instructions:
    # 正常指令测试区域
    # 确保在异常处理后能继续执行正常指令
    li a0, 0x12345678
    li a1, 0x87654321
    add a2, a0, a1
    and a4, a0, a1
    or a5, a0, a1
    xor a6, a0, a1
    sltu a7, a0, a1
    # 合法的slli指令
    slli t3, a0, 4
    # 测试条件分支
    beq a0, a0, branch_test
    nop
    
branch_test:
    bne a0, a1, branch_test2
    nop

branch_test2:
    # 成功完成所有测试
    li a0, 0x0             # 设置返回值为0
    li a7, 93              # exit系统调用号
    ecall

.align 2
# 异常处理程序
exception_handler:
    # 保存上下文
    csrrw sp, mscratch, sp  # 交换sp和mscratch（如果设置了mscratch）
    addi sp, sp, -128       # 为寄存器保存分配空间
    
    # 保存所有通用寄存器
    sw x1, 4(sp)
    sw x2, 8(sp)
    sw x3, 12(sp)
    sw x4, 16(sp)
    sw x5, 20(sp)
    sw x6, 24(sp)
    sw x7, 28(sp)
    sw x8, 32(sp)
    sw x9, 36(sp)
    sw x10, 40(sp)
    sw x11, 44(sp)
    sw x12, 48(sp)
    sw x13, 52(sp)
    sw x14, 56(sp)
    sw x15, 60(sp)
    sw x16, 64(sp)
    sw x17, 68(sp)
    sw x18, 72(sp)
    sw x19, 76(sp)
    sw x20, 80(sp)
    sw x21, 84(sp)
    sw x22, 88(sp)
    sw x23, 92(sp)
    sw x24, 96(sp)
    sw x25, 100(sp)
    sw x26, 104(sp)
    sw x27, 108(sp)
    sw x28, 112(sp)
    sw x29, 116(sp)
    sw x30, 120(sp)
    sw x31, 124(sp)
    
    # 获取异常原因
    csrr a0, mcause
    csrr a1, mepc          # 获取异常程序计数器
    
    # 根据异常原因进行处理
    li t0, 0               # E_INST_ADDR_MISALIGN
    beq a0, t0, handle_inst_misalign
    
    li t0, 1               # E_INST_ACC_FAULT
    beq a0, t0, handle_inst_acc_fault
    
    li t0, 2               # E_INST_ILLEGAL
    beq a0, t0, handle_illegal_inst
    
    li t0, 3               # E_BREAK
    beq a0, t0, handle_break
    
    li t0, 4               # E_LOAD_ADDR_MISALIGN
    beq a0, t0, handle_load_misalign
    
    li t0, 5               # E_LOAD_ACC_FAULT
    beq a0, t0, handle_load_acc_fault
    
    li t0, 6               # E_STORE_ADDR_MISALIGN
    beq a0, t0, handle_store_misalign
    
    li t0, 7               # E_STORE_ACC_FAULT
    beq a0, t0, handle_store_acc_fault

    li t0, 8
    beq a0, t0, handle_ecall    
    # 未知异常，进入死循环
    j unknown_exception

handle_inst_misalign:
    # 处理指令地址不对齐
    addi a1, a1, 4         # 跳过导致异常的指令
    csrw mepc, a1
    j exception_return

handle_inst_acc_fault:
    # 处理指令访问错误
    addi a1, a1, 4         # 跳过导致异常的指令
    csrw mepc, a1
    j exception_return

handle_illegal_inst:
    # 处理非法指令
    addi a1, a1, 4         # 跳过非法指令
    csrw mepc, a1
    j exception_return

handle_break:
    # 处理断点
    addi a1, a1, 4         # 跳过ebreak指令
    csrw mepc, a1
    j exception_return

handle_load_misalign:
    # 处理加载地址不对齐
    addi a1, a1, 4         # 跳过导致异常的加载指令
    csrw mepc, a1
    j exception_return

handle_load_acc_fault:
    # 处理加载访问错误
    addi a1, a1, 4         # 跳过导致异常的加载指令
    csrw mepc, a1
    j exception_return

handle_store_misalign:
    # 处理存储地址不对齐
    addi a1, a1, 4         # 跳过导致异常的存储指令
    csrw mepc, a1
    j exception_return

handle_store_acc_fault:
    # 处理存储访问错误
    addi a1, a1, 4         # 跳过导致异常的存储指令
    csrw mepc, a1
    j exception_return

handle_ecall:
    # 处理环境调用：死循环
    addi t0,t0,4
    j handle_ecall
    
unknown_exception:
    # 未知异常，死循环
    j unknown_exception

exception_return:
    # 恢复所有通用寄存器
    lw x1, 4(sp)
    lw x2, 8(sp)
    lw x3, 12(sp)
    lw x4, 16(sp)
    lw x5, 20(sp)
    lw x6, 24(sp)
    lw x7, 28(sp)
    lw x8, 32(sp)
    lw x9, 36(sp)
    lw x10, 40(sp)
    lw x11, 44(sp)
    lw x12, 48(sp)
    lw x13, 52(sp)
    lw x14, 56(sp)
    lw x15, 60(sp)
    lw x16, 64(sp)
    lw x17, 68(sp)
    lw x18, 72(sp)
    lw x19, 76(sp)
    lw x20, 80(sp)
    lw x21, 84(sp)
    lw x22, 88(sp)
    lw x23, 92(sp)
    lw x24, 96(sp)
    lw x25, 100(sp)
    lw x26, 104(sp)
    lw x27, 108(sp)
    lw x28, 112(sp)
    lw x29, 116(sp)
    lw x30, 120(sp)
    lw x31, 124(sp)
    
    addi sp, sp, 128       # 恢复栈指针
    csrrw sp, mscratch, sp # 交换回原来的sp
    
    mret                   # 从异常返回

.section .data
.align 2
test_data:
    .word 0xDEADBEEF
    .word 0xCAFEBABE