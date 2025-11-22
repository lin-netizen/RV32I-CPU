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
    input wire [`DATA_WIDTH-1:0] MEM_alu_result_i,
    input wire [11:0]MEM_csr_addr_i,
    //特权级信息
    inout wire[1:0] MEM_priv_i,
    output reg[`DATA_WIDTH-1:0] MEM_rf_wdata_o,
    // 来自控制器的异常处理信息
    input wire exception_handle_i,
    input wire [`XLEN-1:0]exception_code_i,
    input wire [`ADDR_WIDTH-1:0] exception_pc_i, 

    output reg  [`XLEN-1:0] CSR_mtvec_o,
    output reg [`XLEN-1:0] CSR_mscratch_o, 
    output reg [`XLEN-1:0] CSR_mepc_o,
    output reg [`XLEN-1:0] CSR_mcause_o,
    output reg [`XLEN-1:0] CSR_mstatus_o,
    output reg [`XLEN-1:0] CSR_mie_o,
    output reg [`XLEN-1:0] CSR_mip_o,

    //异常处理程序
    output reg [`XLEN-1:0] exception_handler_pc_o
    );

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

    // 三态门
    reg priv_write_enable;
    reg [1:0]priv_write_value;
    assign MEM_priv_i = priv_write_enable ? priv_write_value : 2'bzz;

    assign csr_data_w = MEM_alu_result_i;
    assign mpp_reg = (csr_data_w[`MSTATUS_MPP_H:`MSTATUS_MPP_L]==`PRIV_U)?`PRIV_U:`PRIV_M; 
    assign mpie_reg = CSR_mstatus[`MSTATUS_MPIE];
    assign mtvec_mode= (csr_data_w[1:0]==`MTVEC_MODE_VECTORED)?`MTVEC_MODE_VECTORED:`MTVEC_MODE_DIRECT;
    
    assign CSR_mtvec_o = CSR_mtvec;    
    assign CSR_mscratch_o = CSR_msratch;    
    assign CSR_mepc_o = CSR_mepc;
    assign CSR_mcause_o = CSR_mcause;
    assign CSR_mstatus_o = CSR_mstatus;
    assign CSR_mie_o = CSR_mie;
    assign CSR_mip_o = CSR_mip;

    always_comb begin : CSR_READ
        case(MEM_csr_addr_i)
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
                case(MEM_csr_addr_i)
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
                case(MEM_csr_addr_i)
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
                MEM_rf_wdata_o = MEM_alu_result_i;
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

            exception_handler_pc_o<=0;
        end else begin
            if(! exception_handle_i) begin
                priv_write_enable <= 0;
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
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<=exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
                            end
                            `MCAUSE:begin
                                // CSR_mcause <= csr_data_w;
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<=exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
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
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<=exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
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
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<=exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
                            end
                            `MCAUSE:begin
                                // CSR_mcause <= csrrs_data_w;
                                // TODO:mcause寄存器的写入只能通过异常触发，若使用指令写入则需抛出异常
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<=exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
                            end
                            `MSTATUS:begin
                                CSR_mstatus <= {csrrs_data_w[31:13],mpp_reg,csrrs_data_w[10:8],mpie_reg,csrrs_data_w[6:0]};
                            end
                            `MIE:begin
                                CSR_mie <= csrrs_data_w & `MIE_MASK;
                            end
                            `MIP:begin
                                // CSR_mip <= csrrs_data_w;
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<=exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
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
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<= exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
                            end
                            `MCAUSE:begin
                                // CSR_mcause <= csrrc_data_w;
                                // TODO:mcause寄存器的写入只能通过异常触发，若使用指令写入则需抛出异常
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<=exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
                            end
                            `MSTATUS:begin
                                CSR_mstatus <= {csrrc_data_w[31:13],mpp_reg,csrrc_data_w[10:8],mpie_reg,csrrc_data_w[6:0]};
                            end
                            `MIE:begin
                                CSR_mie <= csrrc_data_w & `MIE_MASK;
                            end
                            `MIP:begin
                                // CSR_mip <= csrrc_data_w;
                                if(CSR_mstatus[`MSTATUS_MIE]) begin
                                    CSR_mepc<=exception_pc_i;
                                    CSR_mcause <= 32'h00000002; // E_INST_ILLEGAL
                                    CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                                    CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                                    CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                                    
                                    exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                                CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2;
                                end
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
            end else begin
                priv_write_enable <=1;
                priv_write_value <= `PRIV_M;
                //接到异常信号，修改寄存器的值做出对应的行动
                CSR_mepc <= exception_pc_i;
                CSR_mcause <= {1'b0,exception_code_i[`XLEN-2:0]}; // TODO:区分中断和异常
                CSR_mstatus[`MSTATUS_MPIE] <= CSR_mstatus[`MSTATUS_MIE];
                
                CSR_mstatus[`MSTATUS_MIE] <= 1'b0;
                CSR_mstatus[`MSTATUS_MPP_H:`MSTATUS_MPP_L] <= MEM_priv_i;
                
                exception_handler_pc_o <=(CSR_mtvec[1:0]==`MTVEC_MODE_DIRECT)? CSR_mtvec[`XLEN-1:2]<<2 :
                                                                               CSR_mtvec[`XLEN-1:2]<<2 + exception_code_i[`XLEN-2:0]<<2; //根据mtvec的base字段设置异常处理程序入口地址
            end
        end
    end
endmodule
