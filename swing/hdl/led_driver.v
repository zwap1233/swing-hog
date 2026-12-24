
`timescale 1 ns / 1 ps

module led_driver #(
    parameter C_ADDR_WIDTH = 12,
    parameter C_DATA_WIDTH = 32,

    parameter LED_HEIGHT = 15
) (
    input wire clk,
    input wire resetn,
    input wire enable,  //nothing should output or change if this is low, except for resetn.

    output reg ready, //indicate that it is ready for a start signal

    input wire start,  //send the column to the led strip
    input wire [C_ADDR_WIDTH-5:0] start_addr, //the address of the led column at which to start when start is high.

    input wire [C_DATA_WIDTH-1:0] data,
    output reg [C_ADDR_WIDTH-1:0] addr,
    output reg addr_valid,

    output reg led_data
);

    localparam SHIFT_REGISTER_SIZE = 8 * 3;

    localparam [7:0] PC_H_ONE = 60;
    localparam [7:0] PC_H_ZERO = 30;
    localparam [7:0] PC = 120;  //It takes 120 clock cycles for the entire pulse
    localparam [12:0] PC_RESET = 8000;

    localparam S_IDLE = 2'b00, S_STARTING = 2'b01, S_RUNNING = 2'b10, S_RESET = 2'b11;
    reg [1:0] state;

    reg [C_ADDR_WIDTH-5:0] start_addr_;

    reg [SHIFT_REGISTER_SIZE-1:0] shift_reg;
    reg [SHIFT_REGISTER_SIZE-1:0] latch_reg;
    reg latch_valid;

    reg data_valid;

    reg [7:0] i;  //counter
    reg [12:0] reset_cnt;
    reg [5:0] shift_cnt;
    reg [3:0] led_cnt;

    initial begin
        reset_cnt = 0;
        state = S_IDLE;
    end

    //load shadow register
    always @(posedge clk)
        if (!resetn) start_addr_ <= 0;
        else if (start) start_addr_ <= start_addr;

    //================ State machine ==================

    always @(posedge clk) begin
        if (!resetn || !enable) state <= S_IDLE;
        else
            unique case (state)
                S_IDLE:
                if (resetn && enable && start) state <= S_STARTING;
                else state <= S_IDLE;
                S_STARTING:
                if (latch_valid) state <= S_RUNNING;
                else state <= S_STARTING;
                S_RUNNING:
                if (led_cnt >= 15) state <= S_RESET;
                else state <= S_RUNNING;
                S_RESET:
                if (reset_cnt >= PC_RESET) state <= S_IDLE;
                else state <= S_RESET;
            endcase

    end

    always @(*)
        if(state == S_IDLE && resetn && enable) ready = 1;
        else ready = 0;

    always @(posedge clk)
        if (!resetn || !enable) reset_cnt <= 0;
        else if (state == S_RESET) reset_cnt <= reset_cnt + 1;
        else reset_cnt <= 0;

    //================ SHIFT register =================

    initial begin
        shift_cnt = 0;
        led_cnt   = 0;
    end

    always @(posedge clk)
        if (!resetn || !enable || state == S_RESET) begin
            shift_cnt <= 0;
            shift_reg <= 0;
            led_cnt   <= 0;
        end else if (state == S_STARTING && latch_valid) shift_reg <= latch_reg;
        else if (i >= PC - 1) begin
            shift_reg <= shift_reg >> 1;
            shift_cnt <= shift_cnt + 1;

            if (shift_cnt >= 24) begin
                shift_cnt <= 0;
                shift_reg <= latch_reg;
                led_cnt   <= led_cnt + 1;
            end
        end

    always @(posedge clk)
        if (!resetn || !enable) i <= 0;
        else if (i >= PC - 1) i <= 0;
        else if (state == S_RUNNING) i <= i + 1;
        else i <= 0;

    always @(*) begin
        if (!resetn || !enable) led_data = 0;
        else if (state == S_RUNNING) begin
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
        latch_valid = 0;
    end

    always @(posedge clk)
        if (!resetn || !enable) begin
            addr_valid <= 0;
            data_valid <= 0;
        end else if (addr_valid) begin
            data_valid <= 1;
            addr_valid <= 0;
        end else if (data_valid) data_valid <= 0;
        else if ((start && state == S_IDLE) || (state == S_RUNNING && shift_cnt == 10 && i == 0))
            addr_valid <= 1; //preload the data to the latch register when starting or when shift_cnt == 10, the latter is chosen arbitrarly so that the latch data is ready when the shift reg is done.


    always @(posedge clk)
        if (!resetn || !enable) latch_valid <= 0;
        else if (data_valid) latch_valid <= 1;
        else if (state == S_STARTING && latch_valid) latch_valid <= 0;
        else if (i >= PC - 1 && shift_cnt >= 24) latch_valid <= 0;

    always @(posedge clk)
        if (!resetn || !enable) latch_reg <= 0;
        else if (data_valid) latch_reg <= data[23:0];

    //=============== ADDR CALC ================
    wire [C_ADDR_WIDTH-1:0] next_addr;

    always @(posedge clk)
        if (!resetn || !enable) addr <= 0;
        else if (start && state == S_IDLE) addr <= {start_addr, 4'b0000};
        else if (data_valid)  //Load the data than set the new addr, ready for the next cycle
            addr <= next_addr;

    assign next_addr = (addr[3:0] >= (LED_HEIGHT - 1)) ? {start_addr_, 4'b0000} : {start_addr_, addr[3:0] + 1'b1};

`ifdef FORMAL
    reg f_past_valid;

    initial f_past_valid = 0;
    always @(posedge clk) f_past_valid <= 1;

    //start with a reset
    always @(posedge clk) if (!f_past_valid) assume (!resetn);

    //check that the output is low during reset or when disabled
    always @(*) if (!enable || !resetn) assert (!led_data);

    //addr_valid and data_valid should not be high for longer than a single
    //clock cycle
    always @(posedge clk) if (f_past_valid && addr_valid) assert ($past(!addr_valid));
    always @(posedge clk) if (f_past_valid && data_valid) assert ($past(!data_valid));

    always @(posedge clk)
        if (f_past_valid && resetn && enable && $past(resetn && enable && start))
            assume (!start);  //if start is high, it is set low the next cycle.

`endif

endmodule


