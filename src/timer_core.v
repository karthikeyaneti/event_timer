module timer_core #(
    parameter integer WIDTH = 16
) (
    input wire clk,
    input wire rst_n,
    input wire timer_en,
    output reg [WIDTH-1:0] timer_value
);

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            timer_value <= {WIDTH{1'b0}};
        end else if(timer_en) begin
            timer_value <= timer_value + 1'b1;
        end
    end

endmodule