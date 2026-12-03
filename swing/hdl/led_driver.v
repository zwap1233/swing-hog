
`timescale 1 ns / 1 ps

module led_driver #(
    parameter C_ADDR_WIDTH = 8,
    parameter C_DATA_WIDTH = 32,

    parameter LED_WIDTH  = 50,
    parameter LED_HEIGHT = 15
) (
    input wire clk,
    input wire resetn,
    input wire enable,

    input wire next,  //move to the next column
    input wire send,  //send the data to the led strip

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
    reg data_valid;
    reg shift_valid;

    reg running;
    wire finished;

    reg [6:0] i;

    //================ SHIFT register =================
    initial begin
        running = 0;
        shift_valid = 0;
    end

    always @(posedge clk)  //start sending data when switching to the next column
        if (!resetn) running <= 0;
        else if (send) running <= 1;
        else if (finished) running <= 0;

    always @(posedge clk)
        if (!resetn) i <= 0;
        else if (i >= PC - 1) i <= 0;
        else if (enable && running && shift_valid) i <= i + 1;
        else if (enable && !running) i <= 0;
        else i <= i;

    always @(posedge clk)
        if (!resetn) begin
            shift_reg   <= 0;
            shift_valid <= 0;
        end else if (data_valid) begin  //latch the register when the data is valid
            shift_valid <= 1;
            shift_reg   <= latch_reg;
        end else if (finished)  //its no longer valid if it is finished
            shift_valid <= 0;
        else if (i >= PC - 1) shift_reg <= shift_reg >> 1;

    always @(*) begin
        if (enable && running && shift_valid) begin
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
        end else if (i == 0) addr_valid <= 1;
        else if (addr_valid) begin
            data_valid <= 1;
            addr_valid <= 0;
        end else if (data_valid) data_valid <= 0;

    always @(posedge clk)
        if (!resetn) latch_reg <= 0;
        else if (data_valid) latch_reg <= data;

    //=============== ADDR CALC ================
    wire [C_ADDR_WIDTH-1:0] next_addr;

    always @(posedge clk)
        if (!resetn) addr = 0;
        else if (data_valid)  //Load the data than set the new addr, ready for the next cycle
            addr <= next_addr;

    addr_calc #(
        .C_ADDR_WIDTH(C_ADDR_WIDTH),

        .LED_WIDTH (LED_WIDTH),
        .LED_HEIGHT(LED_HEIGHT)
    ) addr_calc0 (
        .next_column(next),
        .finished_column(finished),

        .current_addr(addr),
        .next_addr(next_addr)
    );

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


