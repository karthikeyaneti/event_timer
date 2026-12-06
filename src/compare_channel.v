
module compare_channel #(
    parameter integer WIDTH = 16
) (
    input wire clk,
    input wire rst_n,

    input wire cfg_we,
    input wire [WIDTH-1:0] cfg_data,

    input wire timer_en,
    input wire [WIDTH-1:0] timer_value,

    output reg match_pulse
);

    reg [WIDTH-1:0] compare_value;
    reg compare_valid;

    wire [WIDTH-1:0] timer_next;

    assign timer_next = timer_value + 1'b1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            compare_value <= {WIDTH{1'b0}};
            compare_valid <= 1'b0;
            match_pulse   <= 1'b0;
        end else begin
            match_pulse <= 1'b0;
            if (cfg_we) begin
                compare_value <= cfg_data;
                compare_valid <= 1'b1;
            end
            else if (timer_en &&
                     compare_valid &&
                     (timer_next == compare_value)) begin
                match_pulse <= 1'b1;
            end
        end
    end

endmodule
