
`timescale 1 ns / 1 ps

module addr_calc #(
    parameter C_ADDR_WIDTH = 8,

    parameter LED_WIDTH  = 50,
    parameter LED_HEIGHT = 15
) (
    input  wire next_column,
    output wire finished_column,

    input  wire [C_ADDR_WIDTH-1:0] current_addr,
    output wire [C_ADDR_WIDTH-1:0] next_addr

);

    always @(*)
        if (next_column) begin
            next_addr = {current_addr[C_ADDR_WIDTH-1:4] + 1, 4'b0000};
            finished  = 0;
        end else if (current_addr[5:0] >= (LED_HEIGHT - 1)) begin
            next_addr = {current_addr[C_ADDR_WIDTH-1:4], 4'b0000};
            finished  = 1;
        end else begin
            next_addr = current_addr + 1;
            finished  = 0;
        end


endmodule

