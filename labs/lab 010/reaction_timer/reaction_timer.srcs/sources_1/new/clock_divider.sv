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


// 100 MHz / DIVISOR, 50% duty cycle (default: 1 kHz)
module clock_divider #(
    parameter DIVISOR = 100000
)(
    input logic clk_in,
    input logic rst,
    output logic clk_out
);

// counts 0 to DIVISOR-1 (one output period)
logic [$clog2(DIVISOR)-1:0] count;

always_ff @(posedge clk_in) begin
    if (rst) begin
        count <= 0;
        clk_out <= 0;
    end else if (count == DIVISOR-1) begin   // end of period: wrap, go low
        count <= 0;
        clk_out <= 0;
    end else if (count >= DIVISOR/2-1) begin   // second half: high
        count <= count+1;
        clk_out <= 1'b1;
    end else begin                           // first half: stay low
        count <= count+1;
    end
end
endmodule
