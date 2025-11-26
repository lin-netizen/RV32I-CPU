`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Tsinghjua University
// Engineer: Lin Xinjie
// 
// Create Date: 2025/11/25 15:03:28
// Design Name: 
// Module Name: MEM_MMR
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

module MEM_MMR(
    input wire clk,
    input wire rst,

    input wbs_cyc_i,
    input wbs_stb_i,
    input wbs_we_i,
    input [`DATA_WIDTH/8-1:0] wbs_sel_i,
    input [`ADDR_WIDTH-1:0] wbs_addr_i,
    input [`DATA_WIDTH-1:0] wbs_wdata_i,
    
    output reg wbs_ack_o,
    output reg [`DATA_WIDTH-1:0] wbs_rdata_o,

    output reg interrupt_occur_o
    );
    // 0 -> low
    logic [`DATA_WIDTH-1:0] mtime[0:1];
    logic [`DATA_WIDTH-1:0] mtimecmp[0:1];

    logic [`DATA_WIDTH-1:0] mtime_low_old;
    logic [`DATA_WIDTH-1:0] mtime_high_old;
    logic [`DATA_WIDTH-1:0] mtimecmp_low_old;
    logic [`DATA_WIDTH-1:0] mtimecmp_high_old;
    
    logic read_mtime_low_first,read_mtimecmp_low_first;
    logic read_mtime_high_first,read_mtimecmp_high_first;

    typedef enum{
        IDLE,
        READ,
        WRITE,
        DONE
    } state_t;

    state_t state, next_state;
    always_comb begin : statu_update

        interrupt_occur_o = (mtime[1] > mtimecmp[1]) || 
                             (mtime[1] == mtimecmp[1] && mtime[0] >= mtimecmp[0]);
    
        case(state)
            IDLE: begin
                if (wbs_cyc_i && wbs_stb_i) begin
                    if (wbs_we_i) begin
                        next_state = WRITE;
                    end else begin
                        next_state = READ;
                    end
                end else begin
                    next_state = IDLE;
                end
            end
            READ: begin
                next_state = DONE;
            end
            WRITE: begin
                next_state = DONE;
            end
            DONE: begin
                next_state = IDLE;
            end
            default: begin
                next_state = IDLE;
            end
        endcase
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            mtime[0] <= '0;
            mtime[1] <= '0;
            mtimecmp[0] <= 32'hFFFFFFFF;
            mtimecmp[1] <= 32'hFFFFFFFF;
            wbs_ack_o <= 1'b0;
            wbs_rdata_o <= '0;
            mtime_low_old <= '0;
            mtimecmp_low_old <= '0;
            mtime_high_old <= '0;
            mtimecmp_high_old <= '0;
            state <= IDLE;
        end else begin
            state<=next_state;

            // increment mtime
            if(wbs_addr_i != `MMR_MTIME_ADDR && wbs_addr_i != `MMR_MTIME_ADDR+4) begin
                mtime[0] <= mtime[0] + 1;
                if (mtime[0] == 32'hFFFFFFFF) begin
                    mtime[1] <= mtime[1] + 1;
                end
            end

            case(state)
                IDLE: begin
                    wbs_ack_o <= 1'b0;
                end
                READ: begin
                    case (wbs_addr_i)
                        `MMR_MTIME_ADDR: begin
                            if(read_mtime_high_first)begin
                                wbs_rdata_o <= mtime_low_old;
                                read_mtime_high_first <= 1'b0;
                            end else begin
                                read_mtime_low_first <= 1'b1;
                                wbs_rdata_o <= mtime[0];
                                mtime_high_old <= mtime[1];
                            end
                        end
                        `MMR_MTIME_ADDR+4: begin
                            if(read_mtime_low_first)begin
                                wbs_rdata_o <= mtime_high_old;
                                read_mtime_low_first <= 1'b0;
                            end else begin
                                read_mtime_high_first <= 1'b1;
                                wbs_rdata_o <= mtime[1];
                                mtime_low_old <= mtime[0];
                            end
                        end
                        `MMR_MTIMECMP_ADDR: begin
                            if(read_mtimecmp_high_first)begin
                                wbs_rdata_o <= mtimecmp_low_old;
                                read_mtimecmp_high_first <= 1'b0;
                            end else begin
                                read_mtimecmp_low_first <= 1'b1;
                                wbs_rdata_o <= mtimecmp[0];
                                mtime_high_old <= mtime[1];
                            end
                        end
                        `MMR_MTIMECMP_ADDR+4: begin
                            if(read_mtimecmp_low_first)begin
                                wbs_rdata_o <= mtimecmp_high_old;
                                read_mtimecmp_low_first <= 1'b0;
                            end else begin
                                read_mtimecmp_high_first <= 1'b1;
                                wbs_rdata_o <= mtimecmp[1];
                                mtimecmp_low_old <= mtimecmp[0];
                            end
                        end
                        default: begin
                            wbs_rdata_o <= '0;
                        end
                    endcase
                    wbs_ack_o <= 1'b1;
                end
                WRITE: begin
                    case (wbs_addr_i)
                        `MMR_MTIME_ADDR: begin
                            if (wbs_sel_i[0]) mtime[0][7:0] <= wbs_wdata_i[7:0];
                            if (wbs_sel_i[1]) mtime[0][15:8] <= wbs_wdata_i[15:8];
                            if (wbs_sel_i[2]) mtime[0][23:16] <= wbs_wdata_i[23:16];
                            if (wbs_sel_i[3]) mtime[0][31:24] <= wbs_wdata_i[31:24];
                        end
                        `MMR_MTIME_ADDR+4: begin
                            if (wbs_sel_i[0]) mtime[1][7:0] <= wbs_wdata_i[7:0];
                            if (wbs_sel_i[1]) mtime[1][15:8] <= wbs_wdata_i[15:8];
                            if (wbs_sel_i[2]) mtime[1][23:16] <= wbs_wdata_i[23:16];
                            if (wbs_sel_i[3]) mtime[1][31:24] <= wbs_wdata_i[31:24];
                        end 
                        `MMR_MTIMECMP_ADDR: begin
                            if (wbs_sel_i[0]) mtimecmp[0][7:0] <= wbs_wdata_i[7:0];
                            if (wbs_sel_i[1]) mtimecmp[0][15:8] <= wbs_wdata_i[15:8];
                            if (wbs_sel_i[2]) mtimecmp[0][23:16] <= wbs_wdata_i[23:16];
                            if (wbs_sel_i[3]) mtimecmp[0][31:24] <= wbs_wdata_i[31:24];
                        end
                        `MMR_MTIMECMP_ADDR+4: begin
                            if (wbs_sel_i[0]) mtimecmp[1][7:0] <= wbs_wdata_i[7:0];
                            if (wbs_sel_i[1]) mtimecmp[1][15:8] <= wbs_wdata_i[15:8];
                            if (wbs_sel_i[2]) mtimecmp[1][23:16] <= wbs_wdata_i[23:16];
                            if (wbs_sel_i[3]) mtimecmp[1][31:24] <= wbs_wdata_i[31:24];
                        end
                        default: begin
                            mtimecmp[0] <= mtimecmp[0];
                            mtimecmp[1] <= mtimecmp[1];
                        end
                    endcase
                    wbs_ack_o <= 1'b1;
                end
                //作为缓冲，避免重复写入
                DONE: begin
                    wbs_ack_o <= 1'b0;
                end
                default: begin
                end
            endcase
        end
    end

endmodule
