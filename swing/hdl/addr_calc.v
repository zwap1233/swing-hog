
`timescale 1 ns / 1 ps


module addr_calc #(
    parameter C_ADDR_WIDTH = 4,

    parameter LED_HEIGHT = 15
) (
    input wire direction,

    input  wire [C_ADDR_WIDTH-1:0] current_addr,
    output wire [C_ADDR_WIDTH-1:0] next_addr

);

    always @(*)
        if (current_addr[C_ADDR_WIDTH-1:0] >= (LED_HEIGHT - 1)) //current_addr is equal to the last led.
            next_addr = 0;
        else next_addr = current_addr + 1;

endmodule

