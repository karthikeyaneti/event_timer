
`timescale 1ns/1ps

module tb_compare_bank;

    parameter integer WIDTH      = 8;
    parameter integer CHANNELS   = 4;
    parameter integer ADDR_WIDTH = 2;

    reg clk;
    reg rst_n;

    reg cfg_we;
    reg [ADDR_WIDTH-1:0] cfg_addr;
    reg [WIDTH-1:0] cfg_data;

    reg timer_en;
    reg [WIDTH-1:0] timer_value;

    wire [CHANNELS-1:0] match_pulse;

    reg [CHANNELS-1:0] expected_match;

    compare_bank #(
        .WIDTH(WIDTH),
        .CHANNELS(CHANNELS),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) uut (
        .clk(clk),
        .rst_n(rst_n),

        .cfg_we(cfg_we),
        .cfg_addr(cfg_addr),
        .cfg_data(cfg_data),

        .timer_en(timer_en),
        .timer_value(timer_value),

        .match_pulse(match_pulse)
    );

    always #5 clk = ~clk;

    // -----------------------------------------------
    // Configure a selected comparison channel
    // -----------------------------------------------

    task write_channel;
        input [ADDR_WIDTH-1:0] address;
        input [WIDTH-1:0] value;

        begin
            @(negedge clk);

            cfg_we   = 1'b1;
            cfg_addr = address;
            cfg_data = value;

            @(posedge clk);
            #1;

            @(negedge clk);

            cfg_we   = 1'b0;
            cfg_addr = 0;
            cfg_data = 0;
        end
    endtask

    // -----------------------------------------------
    // Check an individual channel match
    // -----------------------------------------------

    task check_match;
        input integer channel;
        input [WIDTH-1:0] target;

        begin
            expected_match = {CHANNELS{1'b0}};
            expected_match[channel] = 1'b1;

            @(negedge clk);

            // Compare logic checks timer_value + 1.
            timer_value = target - 1'b1;
            timer_en = 1'b1;

            @(posedge clk);
            #1;

            if (match_pulse !== expected_match)
                $fatal(1,
                    "FAIL: Incorrect match vector for CH%0d. Expected %b, Got %b",
                    channel, expected_match, match_pulse);

            $display("PASS: CH%0d matched at next count %0d",
                     channel, target);

            // Advance the testbench-driven counter input.
            @(negedge clk);
            timer_value = target;

            @(posedge clk);
            #1;

            if (match_pulse !== {CHANNELS{1'b0}})
                $fatal(1,
                    "FAIL: Match pulse did not clear for CH%0d",
                    channel);

            $display("PASS: CH%0d single-cycle pulse", channel);
        end
    endtask

    // -----------------------------------------------
    // Main test sequence
    // -----------------------------------------------

    initial begin

        clk = 0;
        rst_n = 1;

        cfg_we = 0;
        cfg_addr = 0;
        cfg_data = 0;

        timer_en = 0;
        timer_value = 0;

        expected_match = 0;

        // TEST 1: Asynchronous reset
        #2 rst_n = 0;
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Compare bank reset");

        $display("PASS: Asynchronous reset");

        repeat (2) @(posedge clk);

        @(negedge clk);
        rst_n = 1;

        // TEST 2: Unprogrammed channels
        // A comparison against zero must not generate
        // a match because all valid bits are cleared.

        @(negedge clk);
        timer_en = 1;
        timer_value = 8'hFF;

        @(posedge clk);
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Unprogrammed channel generated match");

        $display("PASS: Unprogrammed channels");

        @(negedge clk);
        timer_en = 0;
        timer_value = 0;

        // TEST 3: Program all four channels

        write_channel(2'd0, 8'd3);
        write_channel(2'd1, 8'd5);
        write_channel(2'd2, 8'd7);
        write_channel(2'd3, 8'd9);

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Unexpected match during configuration");

        $display("PASS: All four channels programmed");

        // TEST 4: Verify individual matches

        check_match(0, 8'd3);
        check_match(1, 8'd5);
        check_match(2, 8'd7);
        check_match(3, 8'd9);

        // TEST 5: Program CH0 and CH1 with same value
        // Both channels should match simultaneously.

        @(negedge clk);
        timer_en = 0;

        write_channel(2'd0, 8'd11);
        write_channel(2'd1, 8'd11);

        @(negedge clk);
        timer_value = 8'd10;
        timer_en = 1;

        @(posedge clk);
        #1;

        if (match_pulse !== 4'b0011)
            $fatal(1,
                "FAIL: Simultaneous CH0/CH1 match. Got %b",
                match_pulse);

        $display("PASS: Simultaneous channel matches");

        // Clear match pulses
        @(negedge clk);
        timer_value = 8'd11;

        @(posedge clk);
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Simultaneous match pulses did not clear");

        $display("PASS: Simultaneous match pulse clearing");

        $display("\n==================================");
        $display(" ALL COMPARE BANK TESTS PASSED");
        $display("==================================");

        $finish;
    end

    initial begin
        $dumpfile("sim/tb_compare_bank.vcd");
        $dumpvars(0, tb_compare_bank);
    end

    initial begin
        #2000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
