
`timescale 1 ns / 1 ps

module addr_calc #(
    parameter MEM_SIZE = 3 * 15,

    parameter C_ADDR_WIDTH = 8,
    parameter C_DATA_WIDTH = 32,

    parameter LED_WIDTH  = 50,
    parameter LED_HEIGHT = 15
) (
    input wire clk,
    input wire resetn,

    input wire next_column,
    output wire reset_leds,

    input wire [C_ADDR_WIDTH-1:0] current_addr,
    output wire [C_ADDR_WIDTH-1:0] next_addr

);

reg [7:0] column;

endmodule

