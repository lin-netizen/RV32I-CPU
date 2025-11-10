`default_nettype none
`timescale 1ns / 1ps

module button_in (
    input wire clk,
    input wire rst,
    input wire btn,
    output reg btn_out
);
    reg button_before;
    always_ff @(posedge clk) begin
        if (rst) begin
            button_before <= 1'b0;
            btn_out <= 1'b0;
        end else begin
            button_before <= btn;
            if (btn && !button_before) begin
                btn_out <= 1'b1;
            end else begin
                btn_out <= 1'b0;
            end
        end
    end
endmodule