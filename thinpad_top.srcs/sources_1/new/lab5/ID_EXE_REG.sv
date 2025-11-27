`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"
`include "./include/csr_index.svh"
module ID_EXE_REG(
    input wire clk_i,
    input wire rst_i,

    // from ID stage
    // to EXE stage
    input logic [`DATA_WIDTH-1:0] alu_op_a_i,
    input logic [`DATA_WIDTH-1:0] alu_op_b_i,
    input logic [`ALU_OP_WIDTH-1:0] alu_op_i,
    input logic [`INSTR_TYPE_WIDTH-1:0]  ID_instr_type_i, //debug
    input logic [`DATA_WIDTH-1:0] ID_instr_i, //debug

    // to MEM stage
    input logic ID_mem_wen_i,
    input logic ID_mem_ren_i,
    input logic ID_mem_signext_i,
    input logic [`DATA_WIDTH-1:0] ID_mem_wdata_i,
    input logic [2:0] ID_mem_width_i,
    input logic [2:0] ID_mem_mux_i,

    // to WB stage
    input logic ID_rf_wen_i,
    input logic [`REG_WIDTH-1:0] ID_rf_waddr_i,

    input logic [`ADDR_WIDTH-1:0] ID_pc_i,

    // output to EXE stage
    output logic [`DATA_WIDTH-1:0] alu_op_a_o,
    output logic [`DATA_WIDTH-1:0] alu_op_b_o,
    output logic [`ALU_OP_WIDTH-1:0] alu_op_o,
    output logic [`INSTR_TYPE_WIDTH-1:0]  EXE_instr_type_o, //debug
    output logic [`DATA_WIDTH-1:0] EXE_instr_o, //debug

    output logic EXE_mem_wen_o,
    output logic EXE_mem_ren_o,
    output logic EXE_mem_signext_o,
    output logic [`DATA_WIDTH-1:0] EXE_mem_wdata_o,
    output logic [2:0] EXE_mem_width_o,
    output logic [2:0] EXE_mem_mux_o,

    output logic EXE_rf_wen_o,
    output logic [`REG_WIDTH-1:0] EXE_rf_waddr_o,

    output logic [`ADDR_WIDTH-1:0] EXE_pc_o,

    // conflict control signals
    input wire stall_id_exe_i,
    input wire bubble_id_exe_i,
    // CSR
    input wire[11:0] ID_csr_addr_i,
    output reg[11:0] EXE_csr_addr_o,
    //Exception
    input wire [1:0] ID_priv_i,
    input wire ID_exception_occur_i,
    input wire [`XLEN-1:0] ID_exception_code_i,
    input wire [`XLEN-1:0] ID_exception_addr_i,
    output reg [1:0] EXE_priv_o,
    output reg EXE_exception_occur_o,
    output reg [`XLEN-1:0] EXE_exception_code_o,
    output reg [`XLEN-1:0] EXE_exception_addr_o,

    input wire ID_interrupt_enable_i,
    output reg EXE_interrupt_enable_o
);

    always_ff @(posedge clk_i) begin
        if(rst_i) begin
            alu_op_a_o <= '0;
            alu_op_b_o <= '0;
            alu_op_o <= '0;

            EXE_mem_wen_o <= 1'b0;
            EXE_mem_ren_o <= 1'b0;
            EXE_mem_signext_o <= 1'b0;
            EXE_mem_wdata_o <= '0;
            EXE_mem_width_o <= 3'b0;
            EXE_mem_mux_o <= 3'b0;

            EXE_rf_wen_o <= 1'b0;
            EXE_rf_waddr_o <= '0;

            EXE_pc_o <= `PC_NOP_ADDR;
            EXE_csr_addr_o <= 12'b0;

            EXE_priv_o <= `PRIV_M;
            EXE_exception_occur_o <= 1'b0;
            EXE_exception_code_o <= 0;
            EXE_exception_addr_o <= 0;

            EXE_interrupt_enable_o <= 1;
        end
        else if (stall_id_exe_i) begin
        end
        else if (bubble_id_exe_i) begin
            alu_op_a_o <= '0;
            alu_op_b_o <= '0;
            alu_op_o <= '0;

            EXE_mem_wen_o <= 1'b0;
            EXE_mem_ren_o <= 1'b0;
            EXE_mem_signext_o <= 1'b0;
            EXE_mem_wdata_o <= '0;
            EXE_mem_width_o <= 3'b0;
            EXE_mem_mux_o <= 3'b0;

            EXE_rf_wen_o <= 1'b0;
            EXE_rf_waddr_o <= '0;

            EXE_pc_o <= `PC_NOP_ADDR;
            EXE_csr_addr_o <= 12'b0;

            EXE_priv_o <= EXE_priv_o;
            EXE_exception_occur_o <= 1'b0;
            EXE_exception_code_o <= 0;
            EXE_exception_addr_o <= 0;

            EXE_instr_type_o <= `ADDI; //debug
            EXE_instr_o <= 32'h00000013; //debug

            EXE_interrupt_enable_o <= 1;

        end
        else begin
            alu_op_a_o <= alu_op_a_i;
            alu_op_b_o <= alu_op_b_i;
            alu_op_o <= alu_op_i;

            EXE_mem_wen_o <= ID_mem_wen_i;
            EXE_mem_ren_o <= ID_mem_ren_i;
            EXE_mem_signext_o <= ID_mem_signext_i;
            EXE_mem_wdata_o <= ID_mem_wdata_i;
            EXE_mem_width_o <= ID_mem_width_i;
            EXE_mem_mux_o <= ID_mem_mux_i;
            EXE_instr_type_o <= ID_instr_type_i; //debug
            EXE_instr_o <= ID_instr_i; //debug

            EXE_rf_wen_o <= ID_rf_wen_i;
            EXE_rf_waddr_o <= ID_rf_waddr_i;

            EXE_pc_o <= ID_pc_i;
            EXE_csr_addr_o <= ID_csr_addr_i;

            EXE_priv_o <= ID_priv_i;
            EXE_exception_occur_o <= ID_exception_occur_i;
            EXE_exception_code_o <= ID_exception_code_i;
            EXE_exception_addr_o <= ID_exception_addr_i;

            EXE_interrupt_enable_o <= ID_interrupt_enable_i;
        end
    end

endmodule