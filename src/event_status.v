module event_status #(
    parameter integer CHANNELS = 4
) (
    input wire clk,
    input wire rst_n,

    input wire [CHANNELS-1:0] match_pulse,
    input wire [CHANNELS-1:0] clear_mask,

    output reg [CHANNELS-1:0] pending,
    output wire irq
);

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            pending <= {CHANNELS{1'b0}};
        end else begin
            pending <= (pending & ~clear_mask) | match_pulse;
        end
    end

    assign irq = |pending;

endmodule