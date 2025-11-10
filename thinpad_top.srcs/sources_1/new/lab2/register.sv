`timescale 1ns / 1ps
module registers(
    input logic clk,
    input logic rst,
    input logic [4:0] waddr,
    input logic [15:0] wdata,
    input logic we,
    input logic [4:0] raddr1,
    input logic [4:0] raddr2,
    output logic [15:0] rdata1,
    output logic [15:0] rdata2
);

    // 32个寄存器
    logic [15:0] register_file [31:0];

    always_ff @(posedge clk) begin
        if (rst) begin
            // 复位时将所有寄存器清零
            for (int i = 0; i < 32; i++) begin
                register_file[i] <= 16'b0;
            end
        end else begin
            // 写操作
            if (we && waddr != 5'b00000) begin // x0 寄存器始终为 0
                register_file[waddr] <= wdata;
            end
            else begin
            end
        end
    end
    // 读操作（组合逻辑）
    assign rdata1 = register_file[raddr1];
    assign rdata2 = register_file[raddr2];

endmodule