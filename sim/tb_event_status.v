`timescale 1ns/1ps


module tb_event_status;

parameter integer CHANNELS = 4;

reg clk;
reg rst_n;

reg [CHANNELS-1:0] match_pulse;
reg [CHANNELS-1:0] clear_mask;

wire [CHANNELS-1:0] pending;
wire irq;

event_status #(
.CHANNELS(CHANNELS)
) uut (
.clk(clk),
.rst_n(rst_n),

.match_pulse(match_pulse),
.clear_mask(clear_mask),

.pending(pending),
.irq(irq)
);

always #5 clk = ~clk;

// -----------------------------------------------
// Check expected pending flags and IRQ
// -----------------------------------------------

task check_status;
input [CHANNELS-1:0] expected_pending;

begin
if (pending !== expected_pending)
$fatal(1,
"FAIL: Expected pending=%b, Got pending=%b",
expected_pending, pending);

if (irq !== (|expected_pending))
$fatal(1,
"FAIL: Incorrect IRQ. Pending=%b, IRQ=%b",
pending, irq);

$display("PASS: pending=%b, irq=%b",
pending, irq);
end
endtask

// -----------------------------------------------
// Apply inputs for one clock cycle
// -----------------------------------------------

task apply_inputs;
input [CHANNELS-1:0] match_value;
input [CHANNELS-1:0] clear_value;

begin
@(negedge clk);

match_pulse = match_value;
clear_mask = clear_value;

@(posedge clk);
#1;
end
endtask

// -----------------------------------------------
// Main test sequence
// -----------------------------------------------

initial begin

clk = 0;
rst_n = 1;

match_pulse = 0;
clear_mask = 0;

// TEST 1: Asynchronous reset

#2 rst_n = 0;
#1;

check_status(4'b0000);

$display("PASS: Asynchronous reset");

repeat (2) @(posedge clk);

@(negedge clk);
rst_n = 1;

// TEST 2: Simultaneous CH0 and CH2 events

apply_inputs(4'b0101, 4'b0000);

check_status(4'b0101);

// TEST 3: Sticky flags

apply_inputs(4'b0000, 4'b0000);

check_status(4'b0101);

// TEST 4: Clear only CH0

apply_inputs(4'b0000, 4'b0001);

check_status(4'b0100);

// TEST 5: Generate CH1 event

apply_inputs(4'b0010, 4'b0000);

check_status(4'b0110);

// TEST 6: Simultaneous CH2 clear and new match

apply_inputs(4'b0100, 4'b0100);

// New match must have priority.
check_status(4'b0110);

$display("PASS: Simultaneous clear and match priority");

// TEST 7: Clear CH1 and CH2

apply_inputs(4'b0000, 4'b0110);

check_status(4'b0000);

// TEST 8: All four events simultaneously

apply_inputs(4'b1111, 4'b0000);

check_status(4'b1111);

// TEST 9: Clear all events

apply_inputs(4'b0000, 4'b1111);

check_status(4'b0000);

// TEST 10: Asynchronous reset during operation

apply_inputs(4'b1111, 4'b0000);

check_status(4'b1111);

#2 rst_n = 0;
#1;

check_status(4'b0000);

$display("PASS: Asynchronous reset during operation");

$display("\n==================================");
$display(" ALL EVENT STATUS TESTS PASSED");
$display("==================================");

$finish;
end

initial begin
$dumpfile("sim/tb_event_status.vcd");
$dumpvars(0, tb_event_status);
end

initial begin
#1000;
$fatal(1, "FAIL: Testbench timeout");
end

endmodule