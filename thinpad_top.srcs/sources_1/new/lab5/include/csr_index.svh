`ifndef CSR_INDEX
`define CSR_INDEX
//CSR 寄存器编号
`define MTVEC 12'h305
`define MSCRATCH 12'h340
`define MEPC 12'h341
`define MCAUSE 12'h342
`define MSTATUS 12'h300
`define MIE 12'h304
`define MIP 12'h344
`define SATP 12'h180
`define MTVAL 12'h343

`define PMP_CFG0 12'h3a0
`define PMP_ADDR0 12'h3b0
//特权态编号
`define PRIV_U 2'b00
`define PRIV_S 2'b01
`define PRIV_M 2'b11

`define MSTATUS_MPP_H 12
`define MSTATUS_MPP_L 11
`define MSTATUS_MPIE 7
`define MSTATUS_MIE 3

// MTVEC MODE
`define MTVEC_MODE_DIRECT 2'b00
`define MTVEC_MODE_VECTORED 2'b01
`define MTVEC_BASE_MASK 30'h3ffffffc

`define MIE_MASK 32'h00000aaa
`endif