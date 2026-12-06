
`timescale 1ns/1ps

module tb_reset_synchronizer;

    reg clk;
    reg arst_n;
    wire rst_n;

    reset_synchronizer uut (
        .clk(clk),
        .arst_n(arst_n),
        .rst_n(rst_n)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        arst_n = 1;

        // TEST 1: Assert asynchronous reset.
        #2 arst_n = 0;
        #1;

        if (rst_n !== 1'b0)
            $fatal(1, "FAIL: Reset did not assert asynchronously");

        $display("PASS: Asynchronous reset assertion");

        // TEST 2: Reset must remain asserted.
        repeat (2) @(posedge clk);
        #1;

        if (rst_n !== 1'b0)
            $fatal(1, "FAIL: Reset unexpectedly deasserted");

        $display("PASS: Reset remains asserted");

        // TEST 3: Release reset away from clock edge.
        @(negedge clk);
        arst_n = 1'b1;

        @(posedge clk);
        #1;

        if (rst_n !== 1'b0)
            $fatal(1, "FAIL: Reset released after only one clock");

        $display("PASS: Reset remains low after first clock");

        @(posedge clk);
        #1;

        if (rst_n !== 1'b1)
            $fatal(1, "FAIL: Reset did not release after two clocks");

        $display("PASS: Synchronous reset deassertion");

        // TEST 4: Assert reset between clock edges.
        #2 arst_n = 1'b0;
        #1;

        if (rst_n !== 1'b0)
            $fatal(1, "FAIL: Asynchronous assertion failed");

        $display("PASS: Asynchronous assertion during operation");

        $display("\nALL RESET SYNCHRONIZER TESTS PASSED");
        $finish;
    end

    initial begin
        $dumpfile("sim/tb_reset_synchronizer.vcd");
        $dumpvars(0, tb_reset_synchronizer);
    end

    initial begin
        #500;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
