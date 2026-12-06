
module compare_bank #(
    parameter integer WIDTH      = 16,
    parameter integer CHANNELS   = 4,
    parameter integer ADDR_WIDTH = (CHANNELS > 1) ?
                                   $clog2(CHANNELS) : 1
) (
    input wire clk,
    input wire rst_n,

    input wire cfg_we,
    input wire [ADDR_WIDTH-1:0] cfg_addr,
    input wire [WIDTH-1:0] cfg_data,

    input wire timer_en,
    input wire [WIDTH-1:0] timer_value,

    output wire [CHANNELS-1:0] match_pulse
);

    wire [CHANNELS-1:0] cfg_we_channel;

    genvar i;

    generate
        for (i = 0; i < CHANNELS; i = i + 1) begin : compare_channel_gen

            localparam [ADDR_WIDTH-1:0] CHANNEL_ADDR = i;

            assign cfg_we_channel[i] =
                cfg_we && (cfg_addr == CHANNEL_ADDR);

            compare_channel #(
                .WIDTH(WIDTH)
            ) compare_channel_inst (
                .clk(clk),
                .rst_n(rst_n),

                .cfg_we(cfg_we_channel[i]),
                .cfg_data(cfg_data),

                .timer_en(timer_en),
                .timer_value(timer_value),

                .match_pulse(match_pulse[i])
            );

        end
    endgenerate

endmodule
