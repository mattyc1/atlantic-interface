module atlantic_if #(
    parameter int unsigned DATA_WIDTH = 32,
    parameter int unsigned DEPTH = 16
)(
    input logic clk,
    input logic reset,

    input logic ena,
    input logic write_en,
    input logic [DATA_WIDTH - 1: 0] write_data,
    input logic sop_in,
    input logic eop_in,

    output logic val,
    output logic dav,
    output logic sop_out,
    output logic eop_out,
    output logic [DATA_WIDTH - 1:0] read_data,
    output logic full

);

    logic fifo_empty;
    logic fifo_read_en;


    fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) FIFO (
        .clk(clk),
        .reset(reset),
        .read_en(fifo_read_en),
        .write_en(write_en),
        .write_data(write_data),
        .sop(sop_in),
        .eop(eop_in),
        .read_data(read_data),
        .empty(fifo_empty),
        .full(full),
        .sop_out(sop_out),
        .eop_out(eop_out)
    );

    atlantic_slave_source slave_source (
        .clk(clk),
        .reset(reset),
        .ena(ena),
        .dav(dav),
        .val(val),
        .empty(fifo_empty),
        .read_en(fifo_read_en)

    );



endmodule
