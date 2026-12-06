
`timescale 1ns/1ps

module tb_event_timer_top;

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
    reg [WIDTH-1:0] held_value;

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

    // -----------------------------------------------
    // Configuration write task
    // -----------------------------------------------

    task write_configuration;
        input [ADDR_WIDTH:0] address;
        input [WIDTH-1:0] data;

        begin
            @(negedge clk);

            cfg_we = 1'b1;
            cfg_addr = address;
            cfg_data = data;

            @(posedge clk);
            #1;

            @(negedge clk);

            cfg_we = 1'b0;
            cfg_addr = 0;
            cfg_data = 0;
        end
    endtask

    // -----------------------------------------------
    // Wait for a particular channel's match
    // -----------------------------------------------

    task wait_for_channel;
        input integer channel;
        input [WIDTH-1:0] target;

        begin
            cycles = 0;

            while ((match_pulse[channel] !== 1'b1) &&
                   (cycles < 20)) begin

                @(posedge clk);
                #1;

                cycles = cycles + 1;
            end

            if (match_pulse[channel] !== 1'b1)
                $fatal(1,
                    "FAIL: CH%0d match timeout",
                    channel);

            if (timer_value !== target)
                $fatal(1,
                    "FAIL: CH%0d matched at wrong count. Expected=%0d, Actual=%0d",
                    channel, target, timer_value);

            $display(
                "PASS: CH%0d matched at timer_value=%0d",
                channel, timer_value
            );

            // Event status captures the match on
            // the following rising clock edge.

            @(posedge clk);
            #1;

            if (match_pulse[channel] !== 1'b0)
                $fatal(1,
                    "FAIL: CH%0d match pulse did not clear",
                    channel);

            if (pending[channel] !== 1'b1)
                $fatal(1,
                    "FAIL: CH%0d pending flag not set",
                    channel);

            $display(
                "PASS: CH%0d pending flag captured",
                channel
            );
        end
    endtask

    // -----------------------------------------------
    // Main test sequence
    // -----------------------------------------------

    initial begin

        clk = 0;
        arst_n = 1;

        timer_en = 0;

        cfg_we = 0;
        cfg_addr = 0;
        cfg_data = 0;

        held_value = 0;

        // ============================================
        // TEST 1: External asynchronous reset
        // ============================================

        #2 arst_n = 0;
        #1;

        if (timer_value !== 0)
            $fatal(1, "FAIL: Timer did not reset");

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Match outputs did not reset");

        if (pending !== 0 || irq !== 0)
            $fatal(1, "FAIL: Event status did not reset");

        $display("PASS: Asynchronous system reset");

        repeat (2) @(posedge clk);

        // Release external reset away from clock edge.
        @(negedge clk);
        arst_n = 1;

        // Two edges shift the synchronizer to 11.
        // The other modules observe the released reset
        // on the subsequent clock edge.

        repeat (3) @(posedge clk);
        #1;

        if (timer_value !== 0)
            $fatal(1, "FAIL: Incorrect timer after reset release");

        $display("PASS: Synchronized reset release");

        // ============================================
        // TEST 2: Program four comparison channels
        // ============================================

        write_configuration(3'b000, 16'd3);
        write_configuration(3'b001, 16'd5);
        write_configuration(3'b010, 16'd7);
        write_configuration(3'b011, 16'd9);

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Unexpected match during configuration");

        if (timer_value !== 0)
            $fatal(1, "FAIL: Timer changed while disabled");

        $display("PASS: All channels configured");

        // ============================================
        // TEST 3: Enable timer
        // ============================================

        @(negedge clk);
        timer_en = 1'b1;

        // ============================================
        // TEST 4: Verify each comparison event
        // ============================================

        wait_for_channel(0, 16'd3);
        wait_for_channel(1, 16'd5);
        wait_for_channel(2, 16'd7);
        wait_for_channel(3, 16'd9);

        // All four channels should now be pending.

        if (pending !== 4'b1111)
            $fatal(1, "FAIL: Incorrect final pending flags");

        if (irq !== 1'b1)
            $fatal(1, "FAIL: IRQ not asserted");

        $display("PASS: All four events captured");
        $display("PASS: IRQ asserted");

        // ============================================
        // TEST 5: Clear CH0 and CH2
        // STATUS address = 100
        // clear_mask     = 0101
        // ============================================

        write_configuration(3'b100, 16'h0005);

        if (pending !== 4'b1010)
            $fatal(1,
                "FAIL: Incorrect pending flags after clearing");

        if (irq !== 1'b1)
            $fatal(1,
                "FAIL: IRQ incorrectly deasserted");

        $display("PASS: Selective event clearing");

        // ============================================
        // TEST 6: Clear remaining CH1 and CH3
        // ============================================

        write_configuration(3'b100, 16'h000A);

        if (pending !== 4'b0000 || irq !== 1'b0)
            $fatal(1, "FAIL: All events did not clear");

        $display("PASS: IRQ deassertion");

        // ============================================
        // TEST 7: Reserved address
        // ============================================

        // Address 101 must have no effect.
        write_configuration(3'b101, 16'hFFFF);

        if (pending !== 0)
            $fatal(1, "FAIL: Reserved address modified pending");

        $display("PASS: Reserved address ignored");

        // ============================================
        // TEST 8: Disable timer
        // ============================================

        @(negedge clk);
        timer_en = 0;

        held_value = timer_value;

        repeat (4) @(posedge clk);
        #1;

        if (timer_value !== held_value)
            $fatal(1, "FAIL: Timer did not stop");

        $display("PASS: Timer disabled and held");

        // ============================================
        // TEST 9: Asynchronous reset during operation
        // ============================================

        @(negedge clk);
        arst_n = 0;

        #1;

        if (timer_value !== 0)
            $fatal(1, "FAIL: Timer asynchronous reset");

        if (match_pulse !== 0)
            $fatal(1, "FAIL: Match outputs asynchronous reset");

        if (pending !== 0 || irq !== 0)
            $fatal(1, "FAIL: Event status asynchronous reset");

        $display("PASS: Asynchronous reset during operation");

        // ============================================

        $display("\n==========================================");
        $display(" ALL EVENT TIMER TOP-LEVEL TESTS PASSED");
        $display("==========================================");

        $finish;
    end

    // -----------------------------------------------
    // Waveform generation
    // -----------------------------------------------

    initial begin
        $dumpfile("sim/tb_event_timer_top.vcd");
        $dumpvars(0, tb_event_timer_top);
    end

    // -----------------------------------------------
    // Simulation watchdog
    // -----------------------------------------------

    initial begin
        #10000;
        $fatal(1, "FAIL: Top-level testbench timeout");
    end

endmodule
