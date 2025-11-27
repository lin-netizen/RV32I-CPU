`include "./include/instr_addr_def.svh"
`include "./include/csr_index.svh"
`include "./include/bitwidth_def.svh"

module IF_SATP(
    // from EXE_MEM_REG, get MEM stage csr write info
    input logic [`INSTR_TYPE_WIDTH-1:0] MEM_instr_type_i,
    input logic [`DATA_WIDTH-1:0] MEM_rs1_i, // alu_result
    input logic[11:0] MEM_csr_addr_i,

    // from ID_EXE_REG, get EXE stage csr write info
    input logic [`INSTR_TYPE_WIDTH-1:0] EXE_instr_type_i,
    input logic [`DATA_WIDTH-1:0] EXE_rs1_i, //alu_op_a
    input logic[11:0] EXE_csr_addr_i,

    // get ID stage csr write info
    input logic [`INSTR_TYPE_WIDTH-1:0] ID_instr_type_i,
    input logic [`DATA_WIDTH-1:0] ID_rs1_i, // rs1 data
    input logic[11:0] ID_csr_addr_i,

    // MEM stage current satp
    input logic [`XLEN-1:0] MEM_satp_i,
    // IF stage current satp
    output logic [`XLEN-1:0] IF_satp_o
);

    logic [`XLEN-1:0] MEM_satp_new;
    logic [`XLEN-1:0] EXE_satp;
    logic [`XLEN-1:0] ID_satp;

    // forward from MEM stage
    always_comb begin
        if (MEM_csr_addr_i == `SATP) begin
            if (MEM_instr_type_i == `CSRRW) begin
                MEM_satp_new = MEM_rs1_i;
            end
            else if (MEM_instr_type_i == `CSRRC) begin
                MEM_satp_new = MEM_satp_i & (~MEM_rs1_i);
            end
            else if (MEM_instr_type_i == `CSRRS) begin
                MEM_satp_new = MEM_satp_i | MEM_rs1_i;
            end
            else begin
                MEM_satp_new = MEM_satp_i;
            end
        end
        else begin
            MEM_satp_new = MEM_satp_i;
        end
    end

    // forward from EXE stage
    always_comb begin
        if (EXE_csr_addr_i == `SATP) begin
            if (EXE_instr_type_i == `CSRRW) begin
                EXE_satp = EXE_rs1_i;
            end
            else if (EXE_instr_type_i == `CSRRC) begin
                EXE_satp = MEM_satp_new & (~EXE_rs1_i);
            end
            else if (EXE_instr_type_i == `CSRRS) begin
                EXE_satp = MEM_satp_new | EXE_rs1_i;
            end
            else begin
                EXE_satp = MEM_satp_new;
            end
        end
        else begin
            EXE_satp = MEM_satp_new;
        end
    end

    // forward from ID stage
    always_comb begin
        if (ID_csr_addr_i == `SATP) begin
            if (ID_instr_type_i == `CSRRW) begin
                ID_satp = ID_rs1_i;
            end
            else if (ID_instr_type_i == `CSRRC) begin
                ID_satp = EXE_satp & (~ID_rs1_i);
            end
            else if (ID_instr_type_i == `CSRRS) begin
                ID_satp = EXE_satp | ID_rs1_i;
            end
            else begin
                ID_satp = EXE_satp;
            end
        end
        else begin
            ID_satp = EXE_satp;
        end
    end

    // IF have the latest satp
    assign IF_satp_o = ID_satp;

endmodule