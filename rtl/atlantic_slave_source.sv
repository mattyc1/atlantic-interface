module atlantic_slave_source (
    // clk and reset
    input logic clk,
    input logic reset,

    // Atlantic interface
    input logic ena,
    output logic dav,
    output logic val,

    // FIFO interface
    input logic empty,
    output logic read_en    
);


    always_ff @ (posedge clk or posedge reset) begin
        if (reset) begin
            val <= 0;
        end
        else begin
            if (ena) begin
                val <= !empty;
            end
        end

    end

    always_comb begin
        dav = !empty;
        read_en = ena;
    end


endmodule
