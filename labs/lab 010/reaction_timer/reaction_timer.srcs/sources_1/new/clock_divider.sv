`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 09:45:57 PM
// Design Name: 
// Module Name: clock_divider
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


module clock_divider #(
    parameter DIVISOR = 100000
)(
    input logic clk_in,
    input logic rst,
    output logic clk_out
);

logic [$clog2(DIVISOR)-1:0] count;

always_ff @(posedge clk_in) begin
    if (rst) begin
        count <= 0;
        clk_out <= 0;
    end else if (count == DIVISOR-1) begin
        count <= 0;
        clk_out <= 0;
    end else if (count >= DIVISOR/2) begin
        count <= count+1;
        clk_out <= 1'b1;
    end else begin
        count <= count+1;
    end 
end
endmodule
