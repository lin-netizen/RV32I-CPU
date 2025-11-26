`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"

module PIPELINE_CTRL(
    // stall and bubble signals
    output logic stall_pc_o,
    output logic stall_im_o,
    output logic stall_if_id_o,
    output logic stall_id_exe_o,
    output logic stall_exe_mem_o,
    output logic bubble_if_id_o,
    output logic bubble_id_exe_o,
    output logic bubble_exe_mem_o,
    output logic bubble_mem_wb_o,

    // dm_hazard signals, indicates MEM stage has memory access
    input logic MEM_mem_ren_i,
    input logic MEM_mem_wen_i,
    input logic MEM_mem_ack_i,

    // data_hazard signals
    input logic [`REG_WIDTH-1:0] ID_rf_addr_a_i,
    input logic ID_use_rs1_i,
    input logic [`REG_WIDTH-1:0] ID_rf_addr_b_i,
    input logic ID_use_rs2_i,
    input logic [`REG_WIDTH-1:0] EXE_rf_waddr_i,
    input logic EXE_rf_wen_i,
    input logic EXE_mem_ren_i, // used in load-use hazard
    input logic [`REG_WIDTH-1:0] MEM_rf_waddr_i,
    input logic MEM_rf_wen_i,
    input logic [`REG_WIDTH-1:0] WB_rf_waddr_i,
    input logic WB_rf_wen_i,

    // control hazard signals
    input logic ID_need_branch_i,
    
    // im_hazard signals
    input logic IF_im_ack_i,
    // Exception signals
    input logic MEM_mret_i,
    input logic MEM_exception_occur_i,
    input logic MEM_EXE_exception_occur_i,
    input logic MEM_dm_ack_i,

    // csr load-use harzard signal
    input [`INSTR_TYPE_WIDTH-1:0] EXE_instr_type_i
);
    logic dm_hazard;
    logic data_hazard, hazard_exe_id, hazard_mem_id, hazard_wb_id;

    assign dm_hazard = (MEM_mem_ren_i || MEM_mem_wen_i) && !MEM_mem_ack_i;

    /*
    assign hazard_exe_id = EXE_rf_wen_i && (EXE_rf_waddr_i != 0) &&
                           ((EXE_rf_waddr_i == ID_rf_addr_a_i && ID_use_rs1_i) ||
                            (EXE_rf_waddr_i == ID_rf_addr_b_i && ID_use_rs2_i));
    assign hazard_mem_id = MEM_rf_wen_i && (MEM_rf_waddr_i != 0) &&
                           ((MEM_rf_waddr_i == ID_rf_addr_a_i && ID_use_rs1_i) ||
                            (MEM_rf_waddr_i == ID_rf_addr_b_i && ID_use_rs2_i));
    assign hazard_wb_id = WB_rf_wen_i && (WB_rf_waddr_i != 0) &&
                           ((WB_rf_waddr_i == ID_rf_addr_a_i && ID_use_rs1_i) ||
                            (WB_rf_waddr_i == ID_rf_addr_b_i && ID_use_rs2_i));
    assign data_hazard = hazard_exe_id || hazard_mem_id || hazard_wb_id;
    */
    
    // load-use hazard only
    assign data_hazard = (
                            EXE_mem_ren_i || 
                            EXE_instr_type_i == `CSRRW || EXE_instr_type_i == `CSRRS || EXE_instr_type_i == `CSRRC
                        )
                        && EXE_rf_wen_i && (EXE_rf_waddr_i != 0) &&
                         ((EXE_rf_waddr_i == ID_rf_addr_a_i && ID_use_rs1_i) ||
                          (EXE_rf_waddr_i == ID_rf_addr_b_i && ID_use_rs2_i));
    
    // harzard: dm > data > control > im
    // after add exception handling and mret handling, the priority is:
    // exception > mret > dm > data > control > im
    always_comb begin
        if((MEM_exception_occur_i ) && !(IF_im_ack_i)) begin // exception occur and still fetching old instruction
            stall_pc_o       = 1;
            stall_im_o       = 0;
            stall_if_id_o    = 0;
            stall_id_exe_o   = 0;
            stall_exe_mem_o  = 1;

            bubble_if_id_o   = 1;
            bubble_id_exe_o  = 1;
            bubble_exe_mem_o = 0;
            bubble_mem_wb_o  = 1;
        end else if((MEM_exception_occur_i) && (IF_im_ack_i)) begin
            stall_pc_o       = 0;
            stall_im_o       = 0;
            stall_if_id_o    = 0;
            stall_id_exe_o   = 0;
            stall_exe_mem_o  = 0;

            bubble_if_id_o   = 1;
            bubble_id_exe_o  = 1;
            bubble_exe_mem_o = 1;
            bubble_mem_wb_o  = 1;
        end else if((MEM_mret_i) && !IF_im_ack_i) begin
            stall_pc_o       = 1;
            stall_im_o       = 0;
            stall_if_id_o    = 0;
            stall_id_exe_o   = 0;
            stall_exe_mem_o  = 1;

            bubble_if_id_o   = 1;
            bubble_id_exe_o  = 1;
            bubble_exe_mem_o = 0;
            bubble_mem_wb_o  = 1;
        end else if((MEM_mret_i) && IF_im_ack_i) begin
            stall_pc_o       = 0;
            stall_im_o       = 0;
            stall_if_id_o    = 0;
            stall_id_exe_o   = 0;
            stall_exe_mem_o  = 0;

            bubble_if_id_o   = 1;
            bubble_id_exe_o  = 1;
            bubble_exe_mem_o = 1;
            bubble_mem_wb_o  = 1;
        end else if(dm_hazard) begin
            stall_pc_o       = 1;
            stall_im_o       = 1;
            stall_if_id_o    = 1;
            stall_id_exe_o   = 1;
            stall_exe_mem_o  = 1;

            bubble_mem_wb_o   = 1;
            bubble_if_id_o   = 0;
            bubble_id_exe_o  = 0;
            bubble_exe_mem_o = 0;
        end else if(data_hazard) begin
            stall_pc_o       = 1;
            stall_im_o       = 1;
            stall_if_id_o    = 1;
            stall_id_exe_o   = 0;
            stall_exe_mem_o  = 0;

            bubble_if_id_o   = 0;
            bubble_id_exe_o  = 1;
            bubble_mem_wb_o   = 0;
            bubble_exe_mem_o = 0;
        end else if (ID_need_branch_i && !IF_im_ack_i) begin // need branch but still fetching old instruction
            stall_pc_o        = 1;
            stall_im_o        = 0;
            stall_if_id_o     = 1;
            stall_id_exe_o    = 0;
            stall_exe_mem_o   = 0;

            bubble_if_id_o    = 0;
            bubble_id_exe_o   = 1;
            bubble_exe_mem_o  = 0;
            bubble_mem_wb_o   = 0;

        end else if (ID_need_branch_i && IF_im_ack_i) begin // need branch and fetched old instruction, bubble it
            stall_pc_o        = 0;
            stall_im_o        = 0;
            stall_if_id_o     = 0;
            stall_id_exe_o    = 0;
            stall_exe_mem_o   = 0;

            bubble_if_id_o    = 1;  
            bubble_id_exe_o   = 0;  
            bubble_exe_mem_o  = 0;
            bubble_mem_wb_o   = 0;

        end else if (!IF_im_ack_i) begin
            stall_pc_o       = 1;
            stall_im_o       = 0;
            stall_if_id_o    = 0;
            stall_id_exe_o   = 0;
            stall_exe_mem_o  = 0;

            bubble_if_id_o   = 1;
            bubble_id_exe_o  = 0;
            bubble_exe_mem_o = 0;
            bubble_mem_wb_o  = 0;
        // end else if (!MEM_EXE_exception_occur_i && MEM_exception_occur_i) begin
        //     stall_pc_o       = 0;
        //     stall_im_o       = 0;
        //     stall_if_id_o    = 0;
        //     stall_id_exe_o   = 0;
        //     stall_exe_mem_o  = 0;

        //     bubble_if_id_o   = 1;
        //     bubble_id_exe_o  = 1;
        //     bubble_exe_mem_o = 1;
        //     bubble_mem_wb_o   = 1;
        // end else if (MEM_mret_i) begin
        //     stall_pc_o       = 0;
        //     stall_im_o       = 0;
        //     stall_if_id_o    = 0;
        //     stall_id_exe_o   = 0;
        //     stall_exe_mem_o  = 0;

        //     bubble_if_id_o   = 1;
        //     bubble_id_exe_o  = 1;
        //     bubble_exe_mem_o = 1;
        //     bubble_mem_wb_o   = 0;
        end else begin
            stall_pc_o       = 0;
            stall_im_o       = 0;
            stall_if_id_o    = 0;
            stall_id_exe_o   = 0;
            stall_exe_mem_o  = 0;

            bubble_if_id_o   = 0;
            bubble_id_exe_o  = 0;
            bubble_exe_mem_o = 0;
            bubble_mem_wb_o   = 0;
        end
    end

endmodule