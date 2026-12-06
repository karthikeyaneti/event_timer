
`timescale 1ns/1ps

module tb_timer_core;

    parameter integer WIDTH = 4;

    reg clk;
    reg rst_n;
    reg timer_en;

    wire [WIDTH-1:0] timer_value;

    timer_core #(
        .WIDTH(WIDTH)
    ) uut (
        .clk(clk),
        .rst_n(rst_n),
        .timer_en(timer_en),
        .timer_value(timer_value)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst_n = 1;
        timer_en = 1;

        // TEST 1: Asynchronous reset.
        #2 rst_n = 0;
        #1;

        if (timer_value !== 0)
            $fatal(1, "FAIL: Counter reset failed");

        $display("PASS: Asynchronous counter reset");

        // Release reset.
        @(negedge clk);
        rst_n = 1;

        // TEST 2: Increment.
        repeat (3) @(posedge clk);
        #1;

        if (timer_value !== 4'd3)
            $fatal(1, "FAIL: Counter increment incorrect");

        $display("PASS: Counter increment");

        // TEST 3: Hold counter when disabled.
        @(negedge clk);
        timer_en = 0;

        repeat (3) @(posedge clk);
        #1;

        if (timer_value !== 4'd3)
            $fatal(1, "FAIL: Counter did not hold");

        $display("PASS: Counter hold");

        // TEST 4: Resume counting.
        @(negedge clk);
        timer_en = 1;

        repeat (2) @(posedge clk);
        #1;

        if (timer_value !== 4'd5)
            $fatal(1, "FAIL: Counter did not resume");

        $display("PASS: Counter resumes");

        // TEST 5: Rollover.
        repeat (11) @(posedge clk);
        #1;

        if (timer_value !== 4'd0)
            $fatal(1, "FAIL: Counter rollover incorrect");

        $display("PASS: Counter rollover");

        $display("\nALL TIMER CORE TESTS PASSED");
        $finish;
    end

    initial begin
        $dumpfile("sim/tb_timer_core.vcd");
        $dumpvars(0, tb_timer_core);
    end

    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
