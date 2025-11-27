`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/11/18 21:33:54
// Design Name: 
// Module Name: MEM_EXPT_DETECT
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"
`include "./include/csr_index.svh"
`include "./include/exception_code.svh"

module MEM_EXPT_DETECT(
    input logic [`DATA_WIDTH-1:0] alu_result_i,
    input logic mem_wen_i,
    input logic mem_ren_i,
    input logic [2:0] mem_width_i, // for L-type and S-type
    input logic [`INSTR_TYPE_WIDTH-1:0] MEM_instr_type_i,

    input logic [1:0] MEM_priv_i,
    input logic MEM_EXE_exception_occur_i,
    input logic[`XLEN-1:0] MEM_EXE_exception_code_i, // include instruction page fault
    input logic[`XLEN-1:0] MEM_EXE_exception_addr_i,
    // page fault
    input logic DM_load_page_fault_i,
    input logic DM_store_page_fault_i,

    output logic MEM_exception_occur_o,
    output logic[`XLEN-1:0] MEM_exception_code_o,
    output logic[`XLEN-1:0] MEM_exception_addr_o,
    input logic interrupt_enable_i
    );
    logic load_addr_misalign_error;
    logic store_addr_misalign_error;
    logic load_access_fault_error;
    logic store_access_fault_error;
    logic ecall_exception;
    logic ebreak_exception;

    logic load_page_fault_error;
    logic store_page_fault_error;
    assign load_page_fault_error = DM_load_page_fault_i;
    assign store_page_fault_error = DM_store_page_fault_i;
    
    assign ecall_exception = MEM_instr_type_i==`ECALL;
    assign ebreak_exception = MEM_instr_type_i==`EBREAK;

    assign load_addr_misalign_error = mem_ren_i && 
           ((mem_width_i == 3'b010 && alu_result_i[0] != 1'b0) || // halfword
            (mem_width_i == 3'b100 && alu_result_i[1:0] != 2'b00)); // word
    assign store_addr_misalign_error = mem_wen_i && 
           ((mem_width_i == 3'b010 && alu_result_i[0] != 1'b0) || // halfword
            (mem_width_i == 3'b100 && alu_result_i[1:0] != 2'b00)); // word

    //assign load_access_fault_error = mem_ren_i && MEM_priv_i == `PRIV_U &&
    //      ((alu_result_i < `USER_DATA_START && 
    //    alu_result_i!=32'h10000000 && 
    //        alu_result_i!=32'h10000005) || alu_result_i > `USER_DATA_END);
    assign load_access_fault_error =0; // debug ver3

    //assign store_access_fault_error = mem_wen_i && MEM_priv_i == `PRIV_U &&
    //        ((alu_result_i < `USER_DATA_START && 
    //        alu_result_i!=32'h10000000) || alu_result_i > `USER_DATA_END);
    assign store_access_fault_error =0; // debug ver3

    assign MEM_exception_occur_o = interrupt_enable_i && (
                                MEM_EXE_exception_occur_i ||
                                load_addr_misalign_error ||
                                store_addr_misalign_error ||
                                load_access_fault_error ||
                                store_access_fault_error ||
                                load_page_fault_error ||
                                store_page_fault_error ||
                                ebreak_exception ||
                                ecall_exception);
    always_comb begin
        MEM_exception_addr_o = 0; // default
        if(MEM_EXE_exception_occur_i)begin
            MEM_exception_code_o = MEM_EXE_exception_code_i;
            MEM_exception_addr_o = MEM_EXE_exception_addr_i;
        end
        else if(ecall_exception) begin
            MEM_exception_code_o = `E_ENV_CALL_U;
        end
        else if(ebreak_exception) begin
            MEM_exception_code_o = `E_BREAK;
        end
        else begin
            // 每次只确定一个异常,access fault > misalign
            if(mem_ren_i) begin
                if(load_addr_misalign_error)begin
                    MEM_exception_code_o = `E_LOAD_ADDR_MISALIGN;
                    MEM_exception_addr_o = alu_result_i;
                end
                else if(load_access_fault_error)begin
                    MEM_exception_code_o = `E_LOAD_ACC_FAULT;
                    MEM_exception_addr_o = alu_result_i;
                end 
                else if(load_page_fault_error) begin
                    MEM_exception_code_o = `E_LOAD_PAGE_FAULT;
                    MEM_exception_addr_o = alu_result_i;
                end
            end
            else if(mem_wen_i)begin
                if(store_addr_misalign_error) begin
                    MEM_exception_code_o = `E_STORE_ADDR_MISALIGN;
                    MEM_exception_addr_o = alu_result_i;
                end
                else if(store_access_fault_error)begin
                    MEM_exception_code_o = `E_STORE_ACC_FAULT;
                    MEM_exception_addr_o = alu_result_i;
                end
                else if(store_page_fault_error) begin
                    MEM_exception_code_o = `E_STORE_PAGE_FAULT;
                    MEM_exception_addr_o = alu_result_i;
                end
            end
        end
    end
endmodule
