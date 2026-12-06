
`timescale 1ns/1ps

module tb_compare_channel;

    parameter integer WIDTH = 8;

    reg clk;
    reg rst_n;
    reg cfg_we;
    reg [WIDTH-1:0] cfg_data;
    reg timer_en;
    reg [WIDTH-1:0] timer_value;

    wire match_pulse;

    compare_channel #(
        .WIDTH(WIDTH)
    ) uut (
        .clk(clk),
        .rst_n(rst_n),
        .cfg_we(cfg_we),
        .cfg_data(cfg_data),
        .timer_en(timer_en),
        .timer_value(timer_value),
        .match_pulse(match_pulse)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst_n = 1;
        cfg_we = 0;
        cfg_data = 0;
        timer_en = 0;
        timer_value = 0;

        // TEST 1: Reset.
        #2 rst_n = 0;
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Match pulse not reset");

        $display("PASS: Reset");

        @(negedge clk);
        rst_n = 1;

        // TEST 2: No match before programming.
        @(negedge clk);
        timer_en = 1;
        timer_value = 8'hFF;

        // Next counter value wraps to zero.
        @(posedge clk);
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Unprogrammed channel generated match");

        $display("PASS: Invalid channel does not generate match");

        // TEST 3: Program compare value = 5.
        @(negedge clk);
        cfg_we = 1;
        cfg_data = 8'd5;
        timer_value = 0;

        @(posedge clk);
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Match during configuration write");

        // TEST 4: Counter will reach 5.
        @(negedge clk);
        cfg_we = 0;
        timer_value = 8'd4;

        @(posedge clk);
        #1;

        if (match_pulse !== 1)
            $fatal(1, "FAIL: Match not generated at count 5");

        $display("PASS: Correct comparison event");

        // TEST 5: Pulse must disappear.
        @(negedge clk);
        timer_value = 8'd5;

        @(posedge clk);
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Match pulse wider than one cycle");

        $display("PASS: Single-cycle match pulse");

        // TEST 6: Reprogram compare value while old
        // comparison condition would otherwise be true.
        @(negedge clk);
        cfg_we = 1;
        cfg_data = 8'd8;
        timer_value = 8'd7;

        @(posedge clk);
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Old comparison used during write");

        // After programming, next count should match 8.
        @(negedge clk);
        cfg_we = 0;

        @(posedge clk);
        #1;

        if (match_pulse !== 1)
            $fatal(1, "FAIL: Reprogrammed comparison incorrect");

        $display("PASS: Channel reprogramming");

        // TEST 7: timer_en must gate match generation.
        @(negedge clk);
        cfg_we = 1;
        cfg_data = 8'd10;
        timer_value = 8'd9;

        @(posedge clk);
        #1;

        @(negedge clk);
        cfg_we = 0;
        timer_en = 0;

        @(posedge clk);
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Match generated when timer disabled");

        $display("PASS: Timer enable gating");

        $display("\nALL COMPARE CHANNEL TESTS PASSED");
        $finish;
    end

    initial begin
        $dumpfile("sim/tb_compare_channel.vcd");
        $dumpvars(0, tb_compare_channel);
    end

    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
