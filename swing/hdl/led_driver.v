
`timescale 1 ns / 1 ps

module led_driver #(
    parameter C_ADDR_WIDTH = 12,
    parameter C_DATA_WIDTH = 32,

    parameter LED_HEIGHT = 15
) (
    input wire clk,
    input wire resetn,
    input wire enable,  //nothing should output or change if this is low, except for resetn.

    input wire start,  //send the column to the led strip
    input wire [C_ADDR_WIDTH-5:0] start_addr, //the address of the led column at which to start when start is high.

    input wire [C_DATA_WIDTH-1:0] data,
    output reg [C_ADDR_WIDTH-1:0] addr,
    output reg addr_valid,

    output wire led_data
);

    localparam SHIFT_REGISTER_SIZE = 8 * 3;

    localparam integer PC_H_ONE = 60;
    localparam integer PC_H_ZERO = 30;
    localparam integer PC = 120;  //It takes 120 clock cycles for the entire pulse
    localparam integer PC_RESET = 8000;

    reg [SHIFT_REGISTER_SIZE-1:0] shift_reg;
    reg [SHIFT_REGISTER_SIZE-1:0] latch_reg;
    reg shift_valid;
    reg latch_valid;

    reg data_valid;

    reg starting; //set high when start is raised and kept high unitil it has started and running is high
    reg running;

    reg [7:0] i;

    //================ SHIFT register =================
    initial begin
        starting = 0;
        running = 0;
        shift_valid = 0;
        latch_valid = 0;
    end

    always @(posedge clk)
        if (!resetn) i <= 0;
        else if (i >= PC - 1) i <= 0;
        else if (enable && running) i <= i + 1;
        else if (enable && !running) i <= 0;
        else i <= i;

    always @(*) begin
        if (enable && running) begin
            if (shift_reg[0]) begin
                if (i <= PC_H_ONE) led_data = 1;
                else led_data = 0;
            end else begin
                if (i <= PC_H_ZERO) led_data = 1;
                else led_data = 0;
            end
        end else led_data = 0;
    end

    //=============== LOAD DATA =================

    initial begin
        addr = 0;
        data_valid = 0;
        addr_valid = 0;
    end

    always @(posedge clk)
        if (!resetn) begin
            addr_valid <= 0;
            data_valid <= 0;
        end else if (i == 10 || (start && (!running && !starting)))
            addr_valid <= 1; //preload the data to the latch register at i == 10 or when start is raised.
        else if (addr_valid) begin
            data_valid <= 1;
            addr_valid <= 0;
        end else if (data_valid) data_valid <= 0;

    always @(posedge clk)
        if (!resetn) latch_reg <= 0;
        else if (data_valid) latch_reg <= data[23:0];

    //=============== ADDR CALC ================
    wire [C_ADDR_WIDTH-1:0] next_addr;

    always @(posedge clk)
        if (!resetn) addr <= 0;
        else if (start && (!running && !starting)) addr <= {start_addr, 4'b0000};
        else if (data_valid)  //Load the data than set the new addr, ready for the next cycle
            addr <= next_addr;

    assign next_addr = (addr[3:0] >= (LED_HEIGHT - 1)) ? {start_addr, 4'b0000} : {start_addr, addr[3:0] + 1'b1};

`ifdef FORMAL
    reg f_past_valid;

    initial f_past_valid = 0;
    always @(posedge clk) f_past_valid <= 1;

    //start with a reset
    always @(posedge clk) if (!f_past_valid) assume (!resetn);

    //check that the output is low during reset or when disabled
    always @(*) if (!enable || !resetn) assert (!led_data);

    always @(*) //when enable is low and it is not being reset, it should stop counting and the addr should stay the same
        if (!enable && resetn) begin
            $stable(addr);
            $stable(i);
        end

`endif

endmodule


