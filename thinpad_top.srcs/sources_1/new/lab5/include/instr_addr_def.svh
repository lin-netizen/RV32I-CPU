`ifndef INSTR_ADDR_DEF
`define INSTR_ADDR_DEF

`define PC_ENTER_ADDR 32'h80000000
`define PC_NOP_ADDR 32'h80000000
`define INSTR_NOP 32'h00000013

// instr_type
`define LUI 1
`define BEQ 2
`define LB 3
`define SB 4
`define SW 5
`define ADDI 6
`define ANDI 7
`define ADD 8
`define AND 9
`define OR 10
`define XOR 11
`define JALR 12
`define SLLI 13
`define SRLI 14
`define ORI 15
`define LW 16
`define BNE 17
`define AUIPC 18
`define JAL 19
`define XNOR 20
`define CTZ 21
`define SBCLR 22
// Exception & Interuption
`define CSRRW 23
`define CSRRS 24
`define CSRRC 25
`define ECALL 26
`define EBREAK 27
`define MRET 28
`define SLTU 29
`define SFENCE_VMA 30

// ALU op
`define ALU_OP_ADD 1
`define ALU_OP_AND 2
`define ALU_OP_OR 3
`define ALU_OP_XOR 4
`define ALU_OP_SLL 5
`define ALU_OP_SRL 6
`define ALU_OP_PC_PLUS_4 7
`define ALU_OP_XNOR 8
`define ALU_OP_CTZ 9
`define ALU_OP_SBCLR 10
`define ALU_OP_SLTU 11

// MEM MUX CHOICES
`define ALU_RESULT 1
`define DM_RDATA 2

//valid address
`define KERNEL_SPACE_START 32'h80000000
`define KERNEL_SPACE_END   32'h800FFFFF
// `define USER_SPACE_START   32'h80010000
// debug
`define USER_SPACE_START   32'h80000000
`define USER_SPACE_END     32'h8003FFFF
`define USER_DATA_START    32'h80040000
`define USER_DATA_END      32'h807EFFFF
`define KERNEL_DATA_START  32'h807F0000
`define KERNEL_DATA_END    32'h807FFFFF
// MMR
`define MMR_MTIME_ADDR      32'h0200BFF8
`define MMR_MTIMECMP_ADDR   32'h02004000
`endif