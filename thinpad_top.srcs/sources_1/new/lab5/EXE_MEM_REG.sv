`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"
`include "./include/csr_index.svh"
module EXE_MEM_REG(
    input wire clk_i,
    input wire rst_i,

    // from EXE stage
    // to MEM
    input logic [`DATA_WIDTH-1:0] alu_result_i,
    input logic [`INSTR_TYPE_WIDTH-1:0]  EXE_instr_type_i, //debug
    input logic [`DATA_WIDTH-1:0] EXE_instr_i, //debug
    input logic EXE_mem_wen_i,
    input logic EXE_mem_ren_i,
    input logic EXE_mem_signext_i,
    input logic [2:0] EXE_mem_width_i, // used for L-type and S-type instructions
    input logic [2:0] EXE_mem_mux_i,
    input logic [`DATA_WIDTH-1:0] EXE_mem_wdata_i,
    // to WB
    input logic EXE_rf_wen_i,
    input logic [`REG_WIDTH-1:0] EXE_rf_waddr_i,
    input logic [`DATA_WIDTH-1:0] EXE_pc_i,

    // to MEM stage
    output logic [`DATA_WIDTH-1:0] alu_result_o,
    output logic [`INSTR_TYPE_WIDTH-1:0]  MEM_instr_type_o, //debug
    output logic [`DATA_WIDTH-1:0] MEM_instr_o, //debug
    output logic MEM_mem_wen_o,
    output logic MEM_mem_ren_o,
    output logic MEM_mem_signext_o,
    output logic [2:0] MEM_mem_width_o,
    output logic [2:0] MEM_mem_mux_o,
    output logic [`DATA_WIDTH-1:0] MEM_mem_wdata_o,
    
    output logic MEM_rf_wen_o,
    output logic [`REG_WIDTH-1:0] MEM_rf_waddr_o,
    output logic [`DATA_WIDTH-1:0] MEM_pc_o,

    // conflict control signals
    input logic bubble_exe_mem_i,
    input logic stall_exe_mem_i,

    //CSR
    input logic[11:0] EXE_csr_addr_i,
    output logic[11:0] MEM_csr_addr_o,

    //Exception
    input logic EXE_exception_occur_i,
    input logic[1:0] EXE_priv_i,
    input logic[`XLEN-1:0] EXE_exception_code_i,
    input logic[`XLEN-1:0] EXE_exception_addr_i,
    output logic MEM_EXE_exception_occur_o,
    output logic[1:0] MEM_priv_o,
    output logic[`XLEN-1:0] MEM_EXE_exception_code_o,
    output logic[`XLEN-1:0] MEM_EXE_exception_addr_o,
    
    input wire EXE_interrupt_enable_i,
    output reg MEM_interrupt_enable_o
);
    logic [1:0]test;
    always_ff @(posedge clk_i) begin
        if(rst_i) begin
            alu_result_o <= '0;
            MEM_mem_wen_o <= 1'b0;
            MEM_mem_ren_o <= 1'b0;
            MEM_mem_signext_o <= 1'b0;
            MEM_mem_width_o <= 3'b0;
            MEM_mem_mux_o <= 3'b0;
            MEM_mem_wdata_o <= '0;
            MEM_rf_wen_o <= 1'b0;
            MEM_rf_waddr_o <= '0;
            MEM_pc_o <= `PC_ENTER_ADDR;
            MEM_csr_addr_o <= 12'b0;

            MEM_EXE_exception_occur_o <= 1'b0;
            MEM_priv_o <= `PRIV_M;
            MEM_EXE_exception_code_o <= '0;
            MEM_EXE_exception_addr_o <= '0;
            MEM_interrupt_enable_o <= 1;
        end else if(stall_exe_mem_i) begin

        end else if(bubble_exe_mem_i) begin
            alu_result_o <= '0;
            MEM_mem_wen_o <= 1'b0;
            MEM_mem_ren_o <= 1'b0;
            MEM_mem_signext_o <= 1'b0;
            MEM_mem_width_o <= 3'b0;
            MEM_mem_mux_o <= 3'b0;
            MEM_mem_wdata_o <= '0;
            MEM_rf_wen_o <= 1'b0;
            MEM_rf_waddr_o <= '0;
            MEM_pc_o <= `PC_NOP_ADDR;
            MEM_csr_addr_o <= 12'b0;
            MEM_EXE_exception_occur_o <= 1'b0;
            MEM_priv_o <= MEM_priv_o;
            MEM_EXE_exception_code_o <= '0;
            MEM_EXE_exception_addr_o <= '0;

            MEM_instr_type_o <= `ADDI; //debug
            MEM_instr_o <= 32'h00000013; //debug
            MEM_interrupt_enable_o <= 1;
        end else begin
            alu_result_o <= alu_result_i;
            MEM_mem_wen_o <= EXE_mem_wen_i;
            MEM_mem_ren_o <= EXE_mem_ren_i;
            MEM_mem_signext_o <= EXE_mem_signext_i;
            MEM_mem_width_o <= EXE_mem_width_i;
            MEM_mem_mux_o <= EXE_mem_mux_i;
            MEM_mem_wdata_o <= EXE_mem_wdata_i;
            MEM_rf_wen_o <= EXE_rf_wen_i;
            MEM_rf_waddr_o <= EXE_rf_waddr_i;
            MEM_pc_o <= EXE_pc_i;
            MEM_instr_type_o <= EXE_instr_type_i; //debug
            MEM_instr_o <= EXE_instr_i; //debug
            MEM_csr_addr_o <= EXE_csr_addr_i;

            MEM_priv_o <= EXE_priv_i;
            MEM_EXE_exception_occur_o <= EXE_exception_occur_i;
            MEM_EXE_exception_code_o <= EXE_exception_code_i;
            MEM_EXE_exception_addr_o <= EXE_exception_addr_i;

            MEM_interrupt_enable_o <= EXE_interrupt_enable_i;

        end
    end

endmodule