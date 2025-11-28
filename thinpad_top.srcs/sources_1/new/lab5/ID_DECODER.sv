`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"
`include "./include/exception_code.svh"
`include "./include/csr_index.svh"

module ID_DECODER(
    // from IF_ID_REG
    input logic [`DATA_WIDTH-1:0] instr_i,
    input logic [`ADDR_WIDTH-1:0] ID_pc_i,

    // to ID_RF
    output logic [`REG_WIDTH-1:0] rf_addr_a_o,
    output logic [`REG_WIDTH-1:0] rf_addr_b_o,

    // to ID_MUX_OP_A/ID_MUX_OP_B
    output logic use_rs1_o,
    output logic use_rs2_o,

    // to ID_BRANCH_PC
    output logic [`INSTR_TYPE_WIDTH-1:0] instr_type_o,

    // to ID_BRANCH_PC and ID_MUX_OP_B
    output logic [`DATA_WIDTH-1:0] imm_o,

    // to ID_EXE_REG, used for EXE_ALU
    output logic [`ALU_OP_WIDTH-1:0] alu_op_o,

    // to ID_EXE_REG, used for MEM stage
    output logic ID_mem_ren_o,
    output logic ID_mem_wen_o,
    output logic ID_mem_signext_o, // used for L-type instructions
    output logic [2:0] ID_mem_width_o, // used for L-type and S-type instructions
    output logic [2:0] ID_mem_mux_o, // used to select data to write back

    // to ID_EXE_REG, used for WB stage
    output logic ID_rf_wen_o,
    output logic [`REG_WIDTH-1:0] ID_rf_waddr_o,

    // to CSR_FILE
    output logic [11:0] ID_csr_addr_o,

    // Exception handle
    input wire[1:0]ID_priv,
    input wire ID_IF_exception_occur_i,
    input wire [`XLEN-1:0]ID_IF_exception_code_i,
    input wire[`XLEN-1:0]ID_IF_exception_addr_i,
    output logic ID_exception_occur_o,
    output logic[`XLEN-1:0] ID_exception_code_o,
    output logic[`XLEN-1:0] ID_exception_addr_o,
    input wire interrupt_enable_i,

    // SFENCE.VMA signal
    output logic sfence_o
);

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;
    logic [`REG_WIDTH-1:0] rd;
    logic [`REG_WIDTH-1:0] rs1;
    logic [`REG_WIDTH-1:0] rs2;
    //logic [`DATA_WIDTH-1:0] imm;

    assign opcode = instr_i[6:0];
    assign rd     = instr_i[11:7];
    assign funct3 = instr_i[14:12];
    assign rs1    = instr_i[19:15];
    assign rs2    = instr_i[24:20];
    assign funct7 = instr_i[31:25];

    // exception detection
    logic func3_error;
    logic func7_error;
    logic illegal_inst_type;
    logic priv_error;
    logic ctz_error;
    logic tmp_exception_occur;
    assign illegal_inst_type = ~((opcode==7'b0010111)|| //AUIPC
                                (opcode==7'b0110111)|| //LUI
                                (opcode==7'b1100011)|| //B-type
                                (opcode==7'b0100011)|| //S-type
                                (opcode==7'b0000011)|| //I-type Load
                                (opcode==7'b0010011)|| //I-calculate
                                (opcode==7'b1100111)|| //JALR
                                (opcode==7'b1101111)|| //JAL
                                (opcode==7'b1110011)|| //CSR
                                (opcode==7'b0110011)  //R-type
                            );
    assign func3_error = (opcode==7'b1100011 && (funct3!=3'b000 && funct3 !=3'b001))||
                         (opcode==7'b0100011 && (funct3!=3'b000 && funct3 !=3'b010))||
                         (opcode==7'b0000011 && (funct3!=3'b000 && funct3 !=3'b010))||
                         (opcode==7'b0010011 && (funct3!=3'b000 && funct3!= 3'b001 && funct3 !=3'b111 && funct3 !=3'b110 && funct3 !=3'b001 && funct3 !=3'b101))||
                         (opcode==7'b1110011 && (funct3!=3'b000 && funct3 !=3'b001 && funct3 !=3'b010 && funct3 !=3'b011))||
                         (opcode==7'b0110011 && (funct3!=3'b000 && funct3!=3'b111 && funct3!=3'b110 && funct3!=3'b001 && funct3!=3'b100 && funct3!=3'b011));  

    assign func7_error = (opcode==7'b0010011 && (funct3==3'b001 && (funct7!=7'b0110000 && funct7!=7'b0000000))) || // CTZ/SLLI
                         (opcode==7'b0010011 && (funct3==3'b101 && (funct7!=7'b0000000)))  || //SRLI
                          (opcode==7'b0110011 && (funct3==3'b011 && (funct7 != 7'b0000000))) || //STLU
                          (opcode==7'b0110011 && (funct3==3'b000 && (funct7 != 7'b0000000)))|| //ADD
                          (opcode==7'b0110011 && (funct3==3'b111 && (funct7 != 7'b0000000)))|| //AND
                          (opcode==7'b0110011 && (funct3==3'b001 && (funct7 != 7'b0100100)))|| //SBCLR
                          (opcode==7'b0110011 && (funct3==3'b100 && (funct7 != 7'b0000000 && funct7!=7'b0100000)))|| //XOR/XNOR
                          (opcode==7'b0110011 && (funct3==3'b110 && (funct7 != 7'b0000000))); //OR
    
    assign ctz_error = opcode==7'b0010011 && funct3==3'b001 && funct7==7'b0110000 && rs2!=5'b00001; // rs2 should be x1 for CTZ

    assign priv_error = (ID_priv == `PRIV_U && opcode == 7'b1110011 &&  (funct3==3'b010 || funct3 == 3'b001 || funct3 == 3'b011)) // CSR instructions in user mode
                        || (ID_priv == `PRIV_U && opcode == 7'b1110011 && instr_i[31:12]==12'h302)  // MRET in user mode
                        || (ID_priv == `PRIV_U && opcode == 7'b1110011 && funct3==3'b000 && funct7==7'b0001001); // SFENCE.VMA in user mode

    assign tmp_exception_occur = interrupt_enable_i & (illegal_inst_type | func3_error | func7_error | priv_error | ctz_error);
    
    always_comb begin
        sfence_o = 0;
        if(tmp_exception_occur)begin
            ID_exception_occur_o = tmp_exception_occur;
            ID_exception_code_o = `E_INST_ILLEGAL;
            ID_exception_addr_o = ID_pc_i;
            //视作NOP指令进行译码
            rf_addr_a_o = 5'b0;        // rs1 = x0
            rf_addr_b_o = 5'b0;        // rs2 = x0  
            use_rs1_o = 1;             // 使用rs1 (x0)
            use_rs2_o = 1;             // 使用rs2 (x0)

            instr_type_o = `ADDI;     // 算术运算类型
            imm_o = 32'b0;             // 立即数为0
            alu_op_o = `ALU_OP_ADD;    // ALU执行加法操作

            ID_mem_ren_o = 0;          // 不读内存
            ID_mem_wen_o = 0;          // 不写内存
            ID_mem_signext_o = 0;      // 无符号扩展（无关）
            ID_mem_width_o = 2'b0;     // 内存访问宽度（无关）
            ID_mem_mux_o = `ALU_RESULT; // 选择ALU结果

            ID_rf_wen_o = 0;     
            ID_rf_waddr_o = 5'b0;      // rd = x0
            ID_csr_addr_o = 12'b0;     // 不访问CSR
        end
        //保证在IF出现异常的情况下，指令是合法的（NOP）
        else begin
            ID_exception_occur_o = ID_IF_exception_occur_i;
            ID_exception_code_o = ID_IF_exception_code_i;
            ID_exception_addr_o = ID_IF_exception_addr_i;
            case(opcode)
                // U-type(LUI, AUIPC)
                //LUI
                7'b0110111: begin
                    rf_addr_a_o = 0;
                    rf_addr_b_o = 0;
                    use_rs1_o = 1; //  use x0 as rs1
                    use_rs2_o = 0; // use imm

                    instr_type_o = `LUI;
                    imm_o = {instr_i[31:12], 12'b000000000000};
                    alu_op_o = `ALU_OP_ADD;

                    ID_mem_ren_o = 0;
                    ID_mem_wen_o = 0;
                    ID_mem_signext_o = 0;
                    ID_mem_width_o = 0;
                    ID_mem_mux_o = `ALU_RESULT;

                    ID_rf_wen_o = 1;
                    ID_rf_waddr_o = rd;
                    ID_csr_addr_o = 12'b0;
                end
                // AUIPC
                7'b0010111: begin
                    rf_addr_a_o = 0;
                    rf_addr_b_o = 0;
                    use_rs1_o = 0; // use PC as rs1
                    use_rs2_o = 0; // use imm

                    instr_type_o = `AUIPC;
                    imm_o = {instr_i[31:12], 12'b000000000000};
                    alu_op_o = `ALU_OP_ADD;
                    ID_mem_mux_o = `ALU_RESULT;

                    ID_rf_wen_o = 1;
                    ID_rf_waddr_o = rd;
                    ID_csr_addr_o = 12'b0;

                end

                //B-type (BEQ, BNE)
                7'b1100011: begin
                    ID_csr_addr_o = 12'b0;
                    case(funct3)
                        // BEQ
                        3'b000: begin
                            rf_addr_a_o = rs1;
                            rf_addr_b_o = rs2;
                            use_rs1_o = 1;
                            use_rs2_o = 1;

                            instr_type_o = `BEQ;
                            // sign-extend and shift left 1
                            imm_o = {{20{instr_i[31]}}, instr_i[7], instr_i[30:25], instr_i[11:8], 1'b0}; 
                            alu_op_o = 0; // not used

                            ID_mem_ren_o = 0;
                            ID_mem_wen_o = 0;
                            ID_mem_signext_o = 0;
                            ID_mem_width_o = 0;
                            ID_mem_mux_o = 0; // not used

                            ID_rf_wen_o = 0;
                            ID_rf_waddr_o = 0; // not used
                        end
                        // BNE
                        3'b001: begin
                            rf_addr_a_o = rs1;
                            rf_addr_b_o = rs2;
                            use_rs1_o = 1;
                            use_rs2_o = 1;

                            instr_type_o = `BNE;
                            // sign-extend and shift left 1
                            imm_o = {{20{instr_i[31]}}, instr_i[7], instr_i[30:25], instr_i[11:8], 1'b0}; 
                            alu_op_o = 0; // not used

                            ID_mem_ren_o = 0;
                            ID_mem_wen_o = 0;
                            ID_mem_signext_o = 0;
                            ID_mem_width_o = 0;
                            ID_mem_mux_o = 0; // not used

                            ID_rf_wen_o = 0;
                            ID_rf_waddr_o = 0; // not used
                        end
                        default: begin
                        end
                    endcase
                end

                // S-type (SB, SW)
                7'b0100011: begin
                    rf_addr_a_o = rs1;
                    rf_addr_b_o = rs2;
                    use_rs1_o = 1;
                    use_rs2_o = 0; // use imm

                    imm_o = {{20{instr_i[31]}}, instr_i[31:25], instr_i[11:7]}; // sign-extend
                    alu_op_o = `ALU_OP_ADD;
                    ID_mem_mux_o = 0; // not used

                    ID_rf_wen_o = 0;
                    ID_rf_waddr_o = 0; // not used
                    case(funct3)
                        // SB
                        3'b000: begin 
                            instr_type_o = `SB;

                            ID_mem_ren_o = 0;
                            ID_mem_wen_o = 1;
                            ID_mem_signext_o = 0; // not used
                            ID_mem_width_o = 1; // 1 byte
                        end
                        // SW
                        3'b010: begin 
                            instr_type_o = `SW;

                            ID_mem_ren_o = 0;
                            ID_mem_wen_o = 1;
                            ID_mem_signext_o = 0; // not used
                            ID_mem_width_o = 4; // 4 bytes
                        end
                        default: begin
                            // invalid funct3 for S-type
                        end
                    endcase
                    ID_csr_addr_o = 12'b0;

                end

                // I-type(LB,LW)
                7'b0000011: begin
                    case(funct3)
                        // LB
                        3'b000: begin
                            rf_addr_a_o = rs1;
                            rf_addr_b_o = 0;
                            use_rs1_o = 1;
                            use_rs2_o = 0; // use imm

                            instr_type_o = `LB;
                            // sign-extend
                            imm_o = {{20{instr_i[31]}}, instr_i[31:20]};
                            alu_op_o = `ALU_OP_ADD;

                            ID_mem_ren_o = 1;
                            ID_mem_wen_o = 0;
                            ID_mem_signext_o = 1; // sign-extend
                            ID_mem_width_o = 1; // 1 byte
                            ID_mem_mux_o = `DM_RDATA;

                            ID_rf_wen_o = 1;
                            ID_rf_waddr_o = rd;
                        end
                        // LW
                        3'b010: begin
                            rf_addr_a_o = rs1;
                            rf_addr_b_o = 0;
                            use_rs1_o = 1;
                            use_rs2_o = 0; // use imm

                            instr_type_o = `LW;
                            // sign-extend
                            imm_o = {{20{instr_i[31]}}, instr_i[31:20]};
                            alu_op_o = `ALU_OP_ADD;

                            ID_mem_ren_o = 1;
                            ID_mem_wen_o = 0;
                            ID_mem_signext_o = 0;
                            ID_mem_width_o = 4; // 4 bytes
                            ID_mem_mux_o = `DM_RDATA;

                            ID_rf_wen_o = 1;
                            ID_rf_waddr_o = rd;
                        end
                        default: begin
                        end
                    endcase
                    ID_csr_addr_o = 12'b0;

                end

                // I-type (ADDI, ANDI,SLLI, SRLI, ORI)
                // CTZ added
                7'b0010011: begin
                    rf_addr_a_o = rs1;
                    rf_addr_b_o = 0;
                    use_rs1_o = 1;
                    use_rs2_o = 0; // not used
                    imm_o = {{20{instr_i[31]}}, instr_i[31:20]}; // sign-extend
                    ID_mem_mux_o = `ALU_RESULT;

                    ID_rf_wen_o = 1;
                    ID_rf_waddr_o = rd;

                    ID_mem_ren_o = 0;
                    ID_mem_wen_o = 0;
                    ID_mem_signext_o = 0;
                    ID_mem_width_o = 0;
                    ID_csr_addr_o = 12'b0;

                    // CTZ
                    if (funct3 == 3'b001 && funct7 == 7'b0110000 && rs2 == 5'b00001) begin
                        instr_type_o = `CTZ;
                        alu_op_o = `ALU_OP_CTZ;
                        imm_o = 0; // not used
                    end else begin
                        case(funct3)
                            // ADDI
                            3'b000: begin
                                instr_type_o = `ADDI;
                                alu_op_o = `ALU_OP_ADD;
                            end
                            // ANDI
                            3'b111: begin
                                instr_type_o = `ANDI;
                                alu_op_o = `ALU_OP_AND;
                            end
                            // ORI
                            3'b110: begin
                                instr_type_o = `ORI;
                                alu_op_o = `ALU_OP_OR;
                            end
                            // SLLI
                            3'b001: begin
                                instr_type_o = `SLLI;
                                alu_op_o = `ALU_OP_SLL;
                            end
                            // SRLI
                            3'b101: begin
                                instr_type_o = `SRLI;
                                alu_op_o = `ALU_OP_SRL;
                            end
                            default: begin
                            end
                        endcase
                    end
                end

                // I-type (JALR)
                7'b1100111: begin
                    rf_addr_a_o = rs1;
                    rf_addr_b_o = 0;
                    use_rs1_o = 0; // use pc
                    use_rs2_o = 0; 

                    instr_type_o = `JALR;
                    // sign-extend
                    imm_o = {{20{instr_i[31]}}, instr_i[31:20]};
                    alu_op_o = `ALU_OP_PC_PLUS_4;

                    ID_mem_ren_o = 0;
                    ID_mem_wen_o = 0;
                    ID_mem_signext_o = 0;
                    ID_mem_width_o = 0;
                    ID_mem_mux_o = `ALU_RESULT;

                    ID_rf_wen_o = 1;
                    ID_rf_waddr_o = rd;
                    ID_csr_addr_o = 12'b0;
                end

                // J-type (JAL)
                7'b1101111: begin
                    rf_addr_a_o = 0;
                    rf_addr_b_o = 0;
                    use_rs1_o = 0;  // use pc
                    use_rs2_o = 0;  

                    instr_type_o = `JAL;
                    // sign-extend and shift left 1
                    imm_o = {{12{instr_i[31]}}, instr_i[19:12], instr_i[20], instr_i[30:21], 1'b0}; 
                    alu_op_o = `ALU_OP_PC_PLUS_4;

                    ID_mem_ren_o = 0;
                    ID_mem_wen_o = 0;
                    ID_mem_signext_o = 0;
                    ID_mem_width_o = 0;
                    ID_mem_mux_o = `ALU_RESULT;

                    ID_rf_wen_o = 1;
                    ID_rf_waddr_o = rd;
                    ID_csr_addr_o = 12'b0;
                end
                //I-type:CSRRW,CSRRS,CSRRC & ECALL/EBREAK & mret
                // SFENCE.VMA
                7'b1110011:begin
                    ID_csr_addr_o = instr_i[31:20];
                    // ECALL, EBREAK, MRET
                    case(funct3)
                        3'b000:begin
                            // SFENCE.VMA
                            if(funct7 == 7'b0001001) begin
                                // currently treat SFENCE.VMA as NOP
                                rf_addr_a_o = 0;
                                rf_addr_b_o = 0;
                                use_rs1_o = 1; // use rs1
                                use_rs2_o = 1; // use rs2
                                instr_type_o = `SFENCE_VMA;
                                imm_o = 0; // not used
                                alu_op_o = `ALU_OP_ADD;
                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = `ALU_RESULT;

                                ID_rf_wen_o = 0;
                                ID_rf_waddr_o = 0;

                                sfence_o = 1;
                            end else begin
                                rf_addr_a_o = 0;
                                rf_addr_b_o = 0;
                                use_rs1_o = 0;
                                use_rs2_o = 0;

                                imm_o = {20'b0,instr_i[31:20]};
                                instr_type_o = (instr_i[31:20]==12'b001100000010)? `MRET:
                                            (instr_i[31:20]==12'b000000000001)? `EBREAK:`ECALL;

                                alu_op_o = `ALU_OP_ADD;

                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = 0;

                                ID_rf_wen_o = 0;
                                ID_rf_waddr_o = 0;
                            end
                        end
                        //CSRRW,CSRRS,CSRRC
                        3'b001,
                        3'b010,
                        3'b011:begin
                            rf_addr_a_o = rs1;
                            rf_addr_b_o = 0;
                            use_rs1_o = 1;
                            use_rs2_o = 1; // Set as 1 to use 0 as the alu_op_b
                            instr_type_o = (funct3==3'b001) ? `CSRRW :
                                        (funct3==3'b010) ? `CSRRS : `CSRRC;

                            imm_o = {20'b0,instr_i[31:20]};
                            
                            alu_op_o = `ALU_OP_ADD;

                            ID_mem_ren_o = 0;
                            ID_mem_wen_o = 0;
                            ID_mem_signext_o = 0;
                            ID_mem_width_o = 0;
                            ID_mem_mux_o = `ALU_RESULT; // alu_result as RF[rs1]

                            ID_rf_wen_o = 1;
                            ID_rf_waddr_o = rd;
                        end
                        default:begin
                            
                        end
                    endcase
                end

                // R-type(ADD, AND, OR, XOR，XNOR, SBCLR)
                7'b0110011: begin
                    ID_csr_addr_o = 12'b0;

                    case(funct3)
                        // ADD
                        3'b000: begin
                            if (funct7 == 7'b0000000) begin
                                rf_addr_a_o = rs1;
                                rf_addr_b_o = rs2;
                                use_rs1_o = 1;
                                use_rs2_o = 1;

                                instr_type_o = `ADD;
                                imm_o = 0; // not used
                                alu_op_o = `ALU_OP_ADD;

                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = `ALU_RESULT;

                                ID_rf_wen_o = 1;
                                ID_rf_waddr_o = rd;
                        end else begin
                        end
                        end
                        // AND
                        3'b111: begin
                            if (funct7 == 7'b0000000) begin
                                rf_addr_a_o = rs1;
                                rf_addr_b_o = rs2;
                                use_rs1_o = 1;
                                use_rs2_o = 1;

                                instr_type_o = `AND;
                                imm_o = 0; // not used
                                alu_op_o = `ALU_OP_AND;

                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = `ALU_RESULT;

                                ID_rf_wen_o = 1;
                                ID_rf_waddr_o = rd;
                            end else begin
                            end
                        end
                        3'b100: begin
                            // XOR
                            if (funct7 == 7'b0000000) begin
                                rf_addr_a_o = rs1;
                                rf_addr_b_o = rs2;
                                use_rs1_o = 1;
                                use_rs2_o = 1;

                                instr_type_o = `XOR;
                                imm_o = 0; // not used
                                alu_op_o = `ALU_OP_XOR;

                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = `ALU_RESULT;

                                ID_rf_wen_o = 1;
                                ID_rf_waddr_o = rd;
                            end else if (funct7 == 7'b0100000) begin
                                // XNOR
                                rf_addr_a_o = rs1;
                                rf_addr_b_o = rs2;
                                use_rs1_o = 1;
                                use_rs2_o = 1;

                                instr_type_o = `XNOR;
                                imm_o = 0; // not used
                                alu_op_o = `ALU_OP_XNOR;

                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = `ALU_RESULT;

                                ID_rf_wen_o = 1;
                                ID_rf_waddr_o = rd;
                            end else begin
                            end
                        end
                        // OR
                        3'b110: begin
                            if (funct7 == 7'b0000000) begin
                                rf_addr_a_o = rs1;
                                rf_addr_b_o = rs2;
                                use_rs1_o = 1;
                                use_rs2_o = 1;

                                instr_type_o = `OR;
                                imm_o = 0; // not used
                                alu_op_o = `ALU_OP_OR;

                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = `ALU_RESULT;

                                ID_rf_wen_o = 1;
                                ID_rf_waddr_o = rd;
                            end else begin
                            end
                        end
                        // SBCLR
                        3'b001: begin
                            if (funct7 == 7'b0100100) begin
                                rf_addr_a_o = rs1;
                                rf_addr_b_o = rs2;
                                use_rs1_o = 1;
                                use_rs2_o = 1;

                                instr_type_o = `SBCLR;
                                imm_o = 0; // not used
                                alu_op_o = `ALU_OP_SBCLR;

                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = `ALU_RESULT;

                                ID_rf_wen_o = 1;
                                ID_rf_waddr_o = rd;
                            end else begin
                            end
                        end
                        // SLTU
                        3'b011:begin
                            if (funct7 == 7'b0000000) begin
                                rf_addr_a_o = rs1;
                                rf_addr_b_o = rs2;
                                use_rs1_o = 1;
                                use_rs2_o = 1;

                                instr_type_o = `SLTU;
                                imm_o = 0; // not used
                                alu_op_o = `ALU_OP_SLTU;

                                ID_mem_ren_o = 0;
                                ID_mem_wen_o = 0;
                                ID_mem_signext_o = 0;
                                ID_mem_width_o = 0;
                                ID_mem_mux_o = `ALU_RESULT;

                                ID_rf_wen_o = 1;
                                ID_rf_waddr_o = rd;
                            end else begin
                            end
                        end
                        default: begin
                        end
                    endcase
                end
                default: begin
                    ID_csr_addr_o = 12'b0;
                end
            endcase
        end
    end


endmodule