`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/11/16 16:00:50
// Design Name: 
// Module Name: MEM_CSR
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
`include "./include/csr_index.svh"
`include "./include/instr_addr_def.svh"

module MEM_CSR(
    input wire clk,
    input wire rst,
    input wire [`INSTR_TYPE_WIDTH-1:0] MEM_instr_type_i,
    input wire [`INSTR_WIDTH-1:0] MEM_instr_i,
    input wire [`DATA_WIDTH-1:0] MEM_mux_wdata_i,
    input wire [`REG_WIDTH-1:0] MEM_rf_waddr_i,
    //特权级信息
    input wire [1:0] MEM_priv_i,
    //WB阶段的数据旁路
    input wire [`REG_WIDTH-1:0] WB_rf_waddr_i,
    input wire [`DATA_WIDTH-1:0] WB_rf_wdata_i,
    output reg[`DATA_WIDTH-1:0] MEM_rf_wdata_o,
    // 来自控制器的异常处理信息
    input wire exception_handle_i,
    input wire  [`XLEN-1:0] CSR_mtvec_i,
    input wire [`XLEN-1:0] CSR_msratch_i, 
    input wire [`XLEN-1:0] CSR_mepc_i,
    input wire [`XLEN-1:0] CSR_mcause_i,
    input wire [`XLEN-1:0] CSR_mstatus_i,
    input wire [`XLEN-1:0] CSR_mie_i,
    input wire [`XLEN-1:0] CSR_mip_i,

    output reg  [`XLEN-1:0] CSR_mtvec_o,
    output reg [`XLEN-1:0] CSR_msratch_o, 
    output reg [`XLEN-1:0] CSR_mepc_o,
    output reg [`XLEN-1:0] CSR_mcause_o,
    output reg [`XLEN-1:0] CSR_mstatus_o,
    output reg [`XLEN-1:0] CSR_mie_o,
    output reg [`XLEN-1:0] CSR_mip_o
    );
    logic [11:0] csr_addr;

    logic[`XLEN-1:0] csr_data_w;
    logic [`XLEN-1:0] csrrs_data_w;
    logic [`XLEN-1:0] csrrc_data_w;
    logic [`XLEN-1:0] csr_data_r;

    //mstatus的MPP字段
    logic [1:0] mpp_reg;
    logic mpie_reg;
    //mtvec的mode字段;
    logic [1:0] mtvec_mode;
    
    logic [`XLEN-1:0] CSR_mtvec;
    logic [`XLEN-1:0] CSR_msratch; 
    logic [`XLEN-1:0] CSR_mepc;
    logic [`XLEN-1:0] CSR_mcause;
    logic [`XLEN-1:0] CSR_mstatus;
    logic [`XLEN-1:0] CSR_mie;
    logic [`XLEN-1:0] CSR_mip;
    
    logic [`XLEN-1:0] PMP_cfg0;
    logic [`XLEN-1:0] PMP_addr0;

    assign csr_addr = MEM_instr_i[31:20];
    // bypassing rf data from WB_stage of last instr
    // 监控程序中只涉及M态和U态
    assign csr_data_w = (MEM_rf_waddr_i==WB_rf_waddr_i)?WB_rf_wdata_i:MEM_mux_wdata_i;
    assign mpp_reg = (csr_data_w[`MSTATUS_MPP_H:`MSTATUS_MPP_L]==`PRIV_U)?`PRIV_U:`PRIV_M; 
    assign mpie_reg = CSR_mstatus[`MSTATUS_MPIE];
    assign mtvec_mode= (csr_data_w[1:0]==`MTVEC_MODE_VECTORED)?`MTVEC_MODE_VECTORED:`MTVEC_MODE_DIRECT;
    always_comb begin : CSR_READ
        case(csr_addr)
            `MTVEC:begin
                csr_data_r = CSR_mtvec;
            end
            `MSCRATCH:begin
                csr_data_r = CSR_msratch;
            end
            `MEPC:begin
                csr_data_r = CSR_mepc;
            end
            `MCAUSE:begin
                csr_data_r = CSR_mcause;
            end
            `MSTATUS:begin
                csr_data_r = CSR_mstatus;
            end
            `MIE:begin  
                csr_data_r = CSR_mie;
            end
            `MIP:begin
                csr_data_r = CSR_mip;
            end
            `PMP_CFG0:begin
                csr_data_r = PMP_cfg0;
            end
            `PMP_ADDR0:begin
                csr_data_r = PMP_addr0;
            end
            default:begin
                csr_data_r = '0;
            end
        endcase

        case(MEM_instr_type_i)
            //RAW
            `CSRRS:begin
                MEM_rf_wdata_o = csr_data_r;
                case(csr_addr)
                    `MTVEC:begin
                        csrrs_data_w = CSR_mtvec | csr_data_w;
                    end
                    `MSCRATCH:begin
                        csrrs_data_w = CSR_msratch | csr_data_w;
                    end
                    `MEPC:begin
                        csrrs_data_w = CSR_mepc | csr_data_w;
                    end
                    `MCAUSE:begin
                        csrrs_data_w = CSR_mcause | csr_data_w;
                    end
                    `MSTATUS:begin
                        csrrs_data_w = CSR_mstatus | csr_data_w;
                    end
                    `MIE:begin  
                        csrrs_data_w = CSR_mie | csr_data_w;
                    end
                    `MIP:begin
                        csrrs_data_w = CSR_mip | csr_data_w;
                    end
                    `PMP_CFG0:begin
                        csrrs_data_w = PMP_cfg0 | csr_data_w;
                    end
                    `PMP_ADDR0:begin
                        csrrs_data_w = PMP_addr0 | csr_data_w;
                    end
                    default:begin
                        csrrs_data_w = 0;
                    end
                endcase
            end
            `CSRRC:begin
                MEM_rf_wdata_o = csr_data_r;
                case(csr_addr)
                    `MTVEC:begin
                        csrrc_data_w = CSR_mtvec& (~csr_data_w);
                    end
                    `MSCRATCH:begin
                        csrrc_data_w = CSR_msratch & (~csr_data_w);
                    end
                    `MEPC:begin
                        csrrc_data_w = CSR_mepc & (~csr_data_w);
                    end
                    `MCAUSE:begin
                        csrrc_data_w = CSR_mcause & (~csr_data_w);
                    end
                    `MSTATUS:begin
                        csrrc_data_w = CSR_mstatus & (~csr_data_w);
                    end
                    `MIE:begin  
                        csrrc_data_w = CSR_mie& (~csr_data_w);
                    end
                    `MIP:begin
                        csrrc_data_w = CSR_mip& (~csr_data_w);
                    end
                    `PMP_CFG0:begin
                        csrrc_data_w = PMP_cfg0 & (~csr_data_w);
                    end
                    `PMP_ADDR0:begin
                        csrrc_data_w = PMP_addr0 & (~csr_data_w);
                    end
                    default:begin
                        csrrc_data_w = 0;
                    end
                endcase
            end
            `CSRRW:begin
                MEM_rf_wdata_o = csr_data_r;
            end                
            default:begin
            end
        endcase
    end

    always_ff @( posedge clk ) begin : CSR_WRITE
        //写逻辑，发生在MEM阶段
        if(rst) begin
            CSR_mtvec <= 0;
            CSR_msratch <= 0; 
            CSR_mepc <= 0;
            CSR_mcause <= 0;
            CSR_mstatus <= 0; //默认MPP为00,因为监控程序初始化时为M态

            CSR_mie <= 0;
            CSR_mip <= 0;
        end else begin
            if(MEM_priv_i != `PRIV_M) begin
                //仅当当前特权态为M态时，才允许写CSR寄存器
                //TODO: 抛出异常
            end
            //需要完成WARL修正
            //CSRRC/CSRRS/CSRRW:不可写入的寄存器：mepc,mcause,mip
            else begin
                case(MEM_instr_type_i)
                    `CSRRW: begin
                        case(MEM_instr_i[31:20])
                            `MTVEC:begin
                                CSR_mtvec <= {csr_data_w[31:2]&`MTVEC_BASE_MASK,mtvec_mode};
                            end
                            `MSCRATCH:begin
                                CSR_msratch <= csr_data_w;
                            end
                            `MEPC:begin
                                // CSR_mepc <= csr_data_w;
                            end
                            `MCAUSE:begin
                                // CSR_mcause <= csr_data_w;
                                // TODO:mcause寄存器的写入只能通过异常触发，若使用指令写入则需抛出异常
                            end
                            `MSTATUS:begin
                                //基本的WARL修正
                                //规定MPP字段的值，禁止写入MPIE字段
                                CSR_mstatus <= {csr_data_w[31:13],mpp_reg,csr_data_w[10:8],mpie_reg,csr_data_w[6:0]};
                            end
                            `MIE:begin  
                                CSR_mie <= csr_data_w & `MIE_MASK;
                            end
                            `MIP:begin
                                // CSR_mip <= csr_data_w;
                            end
                            `PMP_CFG0:begin
                                PMP_cfg0 <= csr_data_w;
                            end
                            `PMP_ADDR0:begin
                                PMP_addr0 <= csr_data_w;
                            end
                            default:begin
                            end
                        endcase
                    end
                    `CSRRS: begin
                        case(MEM_instr_i[31:20])
                            `MTVEC:begin
                                CSR_mtvec <= {csrrs_data_w[31:2]&`MTVEC_BASE_MASK,mtvec_mode};
                            end
                            `MSCRATCH:begin 
                                CSR_msratch <=csrrs_data_w;
                            end
                            `MEPC:begin
                                // CSR_mepc <= csrrs_data_w;
                            end
                            `MCAUSE:begin
                                // CSR_mcause <= csrrs_data_w;
                                // TODO:mcause寄存器的写入只能通过异常触发，若使用指令写入则需抛出异常
                            end
                            `MSTATUS:begin
                                CSR_mstatus <= {csrrs_data_w[31:13],mpp_reg,csrrs_data_w[10:8],mpie_reg,csrrs_data_w[6:0]};
                            end
                            `MIE:begin
                                CSR_mie <= csrrs_data_w & `MIE_MASK;
                            end
                            `MIP:begin
                                // CSR_mip <= csrrs_data_w;
                            end
                            `PMP_CFG0:begin
                                PMP_cfg0 <= csrrs_data_w;
                            end
                            `PMP_ADDR0:begin
                                PMP_addr0 <= csrrs_data_w;
                            end
                            default:begin
                            end
                        endcase
                    end
                    `CSRRC: begin
                        case(MEM_instr_i[31:20])
                            `MTVEC:begin
                                CSR_mtvec <= {csrrc_data_w[31:2]&`MTVEC_BASE_MASK,mtvec_mode};
                            end
                            `MSCRATCH:begin 
                                CSR_msratch <= csrrc_data_w;
                            end
                            `MEPC:begin
                                // CSR_mepc <=csrrc_data_w;
                            end
                            `MCAUSE:begin
                                // CSR_mcause <= csrrc_data_w;
                                // TODO:mcause寄存器的写入只能通过异常触发，若使用指令写入则需抛出异常
                            end
                            `MSTATUS:begin
                                CSR_mstatus <= {csrrc_data_w[31:13],mpp_reg,csrrc_data_w[10:8],mpie_reg,csrrc_data_w[6:0]};
                            end
                            `MIE:begin
                                CSR_mie <= csrrc_data_w & `MIE_MASK;
                            end
                            `MIP:begin
                                // CSR_mip <= csrrc_data_w;
                            end
                            `PMP_CFG0:begin
                                PMP_cfg0 <= csrrc_data_w;
                            end
                            `PMP_ADDR0:begin
                                PMP_addr0 <= csrrc_data_w;
                            end
                            default:begin
                            end
                        endcase
                    end
                    default: begin
                    end
                endcase
            end
        end
    end
endmodule
