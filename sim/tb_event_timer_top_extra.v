
`timescale 1ns/1ps

module tb_event_timer_top_extra;

    parameter integer WIDTH      = 16;
    parameter integer CHANNELS   = 4;
    parameter integer ADDR_WIDTH = 2;

    reg clk;
    reg arst_n;
    reg timer_en;

    reg cfg_we;
    reg [ADDR_WIDTH:0] cfg_addr;
    reg [WIDTH-1:0] cfg_data;

    wire [WIDTH-1:0] timer_value;
    wire [CHANNELS-1:0] match_pulse;
    wire [CHANNELS-1:0] pending;
    wire irq;

    integer cycles;

    event_timer_top #(
        .WIDTH(WIDTH),
        .CHANNELS(CHANNELS),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) uut (
        .clk(clk),
        .arst_n(arst_n),
        .timer_en(timer_en),
        .cfg_we(cfg_we),
        .cfg_addr(cfg_addr),
        .cfg_data(cfg_data),
        .timer_value(timer_value),
        .match_pulse(match_pulse),
        .pending(pending),
        .irq(irq)
    );

    always #5 clk = ~clk;

    // --------------------------------------------
    // Configuration task
    // --------------------------------------------

    task write_cfg;
        input [ADDR_WIDTH:0] address;
        input [WIDTH-1:0] data;

        begin
            @(negedge clk);

            cfg_we   = 1'b1;
            cfg_addr = address;
            cfg_data = data;

            @(posedge clk);
            #1;

            @(negedge clk);

            cfg_we   = 1'b0;
            cfg_addr = 0;
            cfg_data = 0;
        end
    endtask

    // --------------------------------------------
    // Wait for an exact match vector
    // --------------------------------------------

    task wait_for_match;
        input [CHANNELS-1:0] expected;
        input [WIDTH-1:0] expected_count;

        begin
            cycles = 0;

            while ((match_pulse !== expected) &&
                   (cycles < 20)) begin

                @(posedge clk);
                #1;

                cycles = cycles + 1;
            end

            if (match_pulse !== expected)
                $fatal(1,
                    "FAIL: Expected match=%b, Actual=%b",
                    expected, match_pulse);

            if (timer_value !== expected_count)
                $fatal(1,
                    "FAIL: Expected count=%0d, Actual=%0d",
                    expected_count, timer_value);

            $display(
                "PASS: match=%b at count=%0d",
                match_pulse, timer_value
            );
        end
    endtask

    initial begin

        clk = 0;
        arst_n = 1;
        timer_en = 0;

        cfg_we = 0;
        cfg_addr = 0;
        cfg_data = 0;

        // ----------------------------------------
        // INITIAL RESET
        // ----------------------------------------

        #2 arst_n = 0;
        #1;

        if (timer_value !== 0 ||
            pending !== 0 ||
            match_pulse !== 0 ||
            irq !== 0)
            $fatal(1, "FAIL: Initial reset");

        repeat (2) @(posedge clk);

        @(negedge clk);
        arst_n = 1;

        repeat (3) @(posedge clk);
        #1;

        $display("PASS: Reset release");

        // ----------------------------------------
        // TEST A: SIMULTANEOUS MATCHES
        // ----------------------------------------

        // CH0 = 5
        write_cfg(3'b000, 16'd5);

        // CH1 = 5
        write_cfg(3'b001, 16'd5);

        // CH2 = 7
        write_cfg(3'b010, 16'd7);

        @(negedge clk);
        timer_en = 1;

        // Both CH0 and CH1 must match at count 5.
        wait_for_match(4'b0011, 16'd5);

        // Event status captures both on next edge.
        @(posedge clk);
        #1;

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Match pulses did not clear");

        if (pending !== 4'b0011)
            $fatal(1,
                "FAIL: Simultaneous events not captured");

        if (irq !== 1)
            $fatal(1, "FAIL: IRQ not asserted");

        $display("PASS: Simultaneous channel events");

        // ----------------------------------------
        // TEST B: REPROGRAM WHILE TIMER IS RUNNING
        // ----------------------------------------

        // Current count should now be 6.
        if (timer_value !== 16'd6)
            $fatal(1, "FAIL: Unexpected counter value");

        // Old CH2 value is 7.
        // New value will be 10.
        //
        // During this write, counter increments
        // from 6 to 7. Old comparison must not match.

        @(negedge clk);

        cfg_we   = 1'b1;
        cfg_addr = 3'b010;
        cfg_data = 16'd10;

        @(posedge clk);
        #1;

        if (timer_value !== 16'd7)
            $fatal(1, "FAIL: Counter did not increment");

        if (match_pulse !== 0)
            $fatal(1,
                "FAIL: Old comparison generated a match");

        if (pending !== 4'b0011)
            $fatal(1,
                "FAIL: Unexpected event status");

        $display("PASS: Old comparison suppressed during reprogramming");

        @(negedge clk);

        cfg_we = 0;
        cfg_addr = 0;
        cfg_data = 0;

        // CH2 should now match at 10.
        wait_for_match(4'b0100, 16'd10);

        @(posedge clk);
        #1;

        if (pending !== 4'b0111)
            $fatal(1,
                "FAIL: New comparison event not captured");

        if (irq !== 1)
            $fatal(1, "FAIL: IRQ not asserted");

        $display("PASS: New comparison value applied correctly");

        // ----------------------------------------
        // TEST C: Clear all generated events
        // ----------------------------------------

        write_cfg(3'b100, 16'h0007);

        if (pending !== 0 || irq !== 0)
            $fatal(1, "FAIL: Event clearing");

        $display("PASS: All events cleared");

        // ----------------------------------------

        $display("\n==========================================");
        $display(" ALL ADDITIONAL INTEGRATION TESTS PASSED");
        $display("==========================================");

        $finish;

    end

    initial begin
        $dumpfile("sim/tb_event_timer_top_extra.vcd");
        $dumpvars(0, tb_event_timer_top_extra);
    end

    initial begin
        #2000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
