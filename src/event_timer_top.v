module event_timer_top #(
    parameter integer WIDTH = 16,
    parameter integer CHANNELS = 4,
    parameter integer ADDR_WIDTH = (CHANNELS > 1) ?
                                   $clog2(CHANNELS) : 1
) (
    input wire clk,
    input wire arst_n,

    input wire timer_en,

    input wire cfg_we,
    input wire [ADDR_WIDTH:0] cfg_addr,
    input wire [WIDTH-1:0] cfg_data,

    output wire [WIDTH-1:0] timer_value,
    output wire [CHANNELS-1:0] match_pulse,
    output wire [CHANNELS-1:0] pending,
    output wire irq
);

    wire rst_n;
    reset_synchronizer reset_sync_inst (
        .clk(clk),
        .arst_n(arst_n),
        .rst_n(rst_n)
    );

    wire [WIDTH-1:0] timer_next;
    timer_core #(
        .WIDTH(WIDTH)
    ) timer_core_inst (
        .clk(clk),
        .rst_n(rst_n),
        .timer_en(timer_en),
        .timer_value(timer_value),
        .timer_next(timer_next)
    );

    wire cmp_cfg_we;
    compare_bank #(
        .WIDTH(WIDTH),
        .CHANNELS(4)
    ) compare_bank_inst (
        .clk(clk),
        .rst_n(rst_n),

        .cfg_we(cmp_cfg_we),
        .cfg_addr(cfg_addr[ADDR_WIDTH-1:0]),
        .cfg_data(cfg_data),

        .timer_en(timer_en),
        .timer_next(timer_next),

        .match_pulse(match_pulse)
    );

    wire [CHANNELS-1:0] status_clear;
    event_status #(
        .CHANNELS(CHANNELS)
    ) event_status_inst (
        .clk(clk),
        .rst_n(rst_n),

        .match_pulse(match_pulse),
        .clear_mask(status_clear),

        .pending(pending),
        .irq(irq)
    );

    assign cmp_cfg_we = cfg_we && !cfg_addr[ADDR_WIDTH];
    assign status_clear = (cfg_we && cfg_addr[ADDR_WIDTH] && cfg_addr[ADDR_WIDTH-1:0] == 0) ? cfg_data[CHANNELS-1:0] : {CHANNELS{1'b0}};

endmodule