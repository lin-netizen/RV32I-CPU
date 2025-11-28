`include "./include/instr_addr_def.svh"
`include "./include/bitwidth_def.svh"
`include "./include/csr_index.svh"
`include "./include/exception_code.svh"
module IF_ID_REG(
    input wire clk_i,
    input wire rst_i,

    // from IF_IM
    input wire [`DATA_WIDTH-1:0] IF_instr_i,

    // from IF_PC
    input wire [`ADDR_WIDTH-1:0] IF_pc_i,

    // to ID stage
    output logic [`DATA_WIDTH-1:0] ID_instr_o,
    output logic [`ADDR_WIDTH-1:0] ID_pc_o,

    // conflict control signals
    input wire stall_if_id_i,
    input wire bubble_if_id_i,

    // EXCEPTION
    input wire[1:0] IF_priv_i,
    input wire IF_exception_occur_i,
    input wire[`XLEN-1:0] IF_exception_code_i,
    input wire [`XLEN-1:0] IF_exception_addr_i, // for mtval

    output logic[1:0] ID_priv_o,
    output logic ID_IF_exception_occur_o,
    output logic[`XLEN-1:0] ID_IF_exception_code_o,
    output logic[`XLEN-1:0] ID_IF_exception_addr_o, // for mtval
    
    input logic IF_interrupt_enable_i,
    output logic ID_interrupt_enable_o,
    //time interrupt
    input logic [`XLEN-1:0] mie_i,
    input logic [`XLEN-1:0] mip_i,
    input wire IF_timer_interrupt_occur_i
);

    always_ff @(posedge clk_i) begin
        if(rst_i) begin
            ID_pc_o <= `PC_NOP_ADDR;
            ID_instr_o <= `INSTR_NOP;
            ID_priv_o <= `PRIV_M;
            ID_IF_exception_occur_o <= 0;
            ID_IF_exception_code_o <= 0;
            ID_IF_exception_addr_o <= 0;
            ID_interrupt_enable_o <= 1;
        end
        else if (stall_if_id_i) begin
        end
        else if (bubble_if_id_i) begin
            ID_pc_o <= `PC_NOP_ADDR;
            ID_instr_o <= `INSTR_NOP;
            ID_priv_o <= ID_priv_o;
            ID_IF_exception_occur_o <= 0;
            ID_IF_exception_code_o <= 0;
            ID_IF_exception_addr_o <= 0;
            ID_interrupt_enable_o <= 1;
        end
        else begin
            ID_pc_o <= IF_pc_i;
            ID_instr_o <= IF_instr_i;

            ID_priv_o <= IF_priv_i;
            ID_interrupt_enable_o <= IF_interrupt_enable_i;
            //时钟中断同样触发异常，TODO: other interrupts
            ID_IF_exception_occur_o <= IF_exception_occur_i || 
                                        (IF_timer_interrupt_occur_i && mie_i[`MTI] && IF_interrupt_enable_i);
            ID_IF_exception_code_o <= IF_exception_code_i;
            ID_IF_exception_addr_o <= IF_exception_addr_i;
            if(IF_timer_interrupt_occur_i)begin
                // ID_IF_exception_code_o <= (IF_priv_i == `PRIV_U) ? `UTI :
                //                           (IF_priv_i == `PRIV_S) ? `STI :
                //                           `MTI;
                ID_IF_exception_code_o <= `MTI;
            end
            else begin
                ID_IF_exception_code_o <= IF_exception_code_i;
            end

        end
    end

endmodule