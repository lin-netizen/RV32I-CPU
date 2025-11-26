`ifndef VM_DEF_SVH
`define VM_DEF_SVH

`define PTE_PPN_HIGH 31
`define PTE_PPN_LOW 10

`define VA_VPN1_HIGH 31
`define VA_VPN1_LOW 22
`define VA_VPN0_HIGH 21
`define VA_VPN0_LOW 12
`define VA_VPO_HIGH 11
`define VA_VPO_LOW 0
`define PPN_WIDTH 22
`define VPN_WIDTH 20

typedef struct packed {
    logic [21:0] ppn;
    logic [1:0] rsw;
    logic d; // dirty
    logic a; // accessed
    logic g; // global
    logic u; // user
    logic x; // executable
    logic w; // writable
    logic r; // readable
    logic v; // valid
} pte_t;

typedef struct packed {
    logic [1:0] mode;
    logic [7:0] asid;
    logic [21:0] ppn;
} satp_t;

`endif 