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


// ---- Clock divider ----
// Makes a slow clock from a fast one by counting fast cycles.
// DIVISOR = fast cycles per one slow cycle = f_in / f_out  (100 MHz / 1 kHz = 100,000)
// One output period = count 0 -> DIVISOR-1, then wrap:
//   count 0 .. DIVISOR/2-1      -> clk_out low   (first half)
//   count DIVISOR/2 .. DIVISOR-1 -> clk_out high  (second half)
// Equal halves = 50% duty cycle.
// clk_out is a register, so it changes one cycle after it's assigned -> conditions use DIVISOR/2-1
module clock_divider #(
    parameter DIVISOR = 100000          // default: 100 MHz -> 1 kHz; override when instantiating
)(
    input logic clk_in,                 // fast clock (100 MHz on the Basys 3)
    input logic rst,                    // synchronous, active-high
    output logic clk_out                // slow clock
);

    logic [$clog2(DIVISOR)-1:0] count;  // $clog2 = bits to hold 0..DIVISOR-1 (17 bits for 100,000)

    always_ff @(posedge clk_in) begin
        if (rst) begin                  // reset checked first = highest priority
            count <= 0;
            clk_out <= 0;               // start in the low half
        end else if (count == DIVISOR-1) begin      // end of period (must come before the >= check)
            count <= 0;                 // wrap -> start the next period
            clk_out <= 0;               // back to the low half
        end else if (count >= DIVISOR/2-1) begin    // halfway or later
            count <= count+1;
            clk_out <= 1'b1;            // high half
        end else begin                  // first half
            count <= count+1;           // clk_out not assigned -> holds low
        end
    end
endmodule
