`timescale 1ns / 1ps


module fifo #(
    parameter int unsigned DATA_WIDTH = 32, // 32 bits per packet
    parameter int unsigned DEPTH = 16 // 16 words of 32 bit data

)(
    input logic clk,
    input logic reset,
    input logic read_en,
    input logic write_en,
    input logic [DATA_WIDTH-1:0] write_data,
    input logic sop,
    input logic eop,


    output logic [DATA_WIDTH-1:0] read_data,
    output logic empty,
    output logic full,
    output logic sop_out,
    output logic eop_out

);
    // internal local params
    localparam logic [$clog2(DEPTH)-1:0] MAX_PTR = ($clog2(DEPTH))'(DEPTH - 1);
    localparam int unsigned COUNTER_WIDTH = $clog2(DEPTH + 1);


    // internal typedefs
    typedef struct packed {
        logic [DATA_WIDTH-1:0] data;
        logic                  sop;
        logic                  eop;
    } fifo_entry_t;

    // internal signals
    fifo_entry_t memory [0:MAX_PTR]; // array of fifo_entry_t structs
    logic [$clog2(DEPTH)-1:0] write_pointer;
    logic [$clog2(DEPTH)-1:0] read_pointer;
    logic [COUNTER_WIDTH-1:0] counter;

    // sequential logic
    always_ff @ (posedge clk or posedge reset) begin
        if (reset) begin
            write_pointer <= 0;
            read_pointer <= 0;
            counter <= 0;
        end
        else begin
            // Both read and write active
            if (write_en && read_en) begin
                // read and write allowed
                if (!full && !empty) begin
                    // store data
                    memory[write_pointer] <= '{data: write_data, sop: sop, eop: eop};

                    // update write pointer
                    if (write_pointer >= MAX_PTR) begin
                        write_pointer <= 0;
                    end
                    else begin
                       write_pointer <= write_pointer + 1; 
                    end

                    // extract data from memory
                    read_data <= memory[read_pointer].data;
                    sop_out <= memory[read_pointer].sop;
                    eop_out <= memory[read_pointer].eop;

                    // update read pointer
                    if (read_pointer >= MAX_PTR) begin
                        read_pointer <= 0;
                    end
                    else begin
                       read_pointer <= read_pointer + 1; 
                    end

                end

                // not full and empty -> write only 
                else if (!full && empty) begin

                    // store data to memory
                    memory[write_pointer] <= '{data: write_data, sop: sop, eop: eop};
                    
                    // update write pointer
                    if (write_pointer == MAX_PTR) begin
                        write_pointer <= 0;
                    end
                    else begin
                        write_pointer <= write_pointer + 1;
                    end

                    counter <= counter + 1;
                end

                else begin
                    // extract data from memory
                    read_data <= memory[read_pointer].data;
                    sop_out <= memory[read_pointer].sop;
                    eop_out <= memory[read_pointer].eop;

                    // update read pointer
                    if (read_pointer == MAX_PTR) begin
                        read_pointer <= 0;
                    end
                    else begin
                        read_pointer <= read_pointer + 1;
                    end

                    counter <= counter - 1;
                end
            end

            // write only
            if (write_en && !full && !read_en) begin
                // store data to memory
                memory[write_pointer] <= '{data: write_data, sop: sop, eop: eop};
                
                // update write pointer
                if (write_pointer == MAX_PTR) begin
                    write_pointer <= 0;
                end
                else begin
                    write_pointer <= write_pointer + 1;
                end

                counter <= counter + 1;
            end
            
            // read only
            if (read_en && !empty && !write_en) begin
                // extract data from memory
                read_data <= memory[read_pointer].data;
                sop_out <= memory[read_pointer].sop;
                eop_out <= memory[read_pointer].eop;

                // update read pointer
                if (read_pointer == MAX_PTR) begin
                    read_pointer <= 0;
                end
                else begin
                    read_pointer <= read_pointer + 1;
                end

                counter <= counter - 1;
            end
        end
    end

    // combinational logic
    always_comb begin
        if (counter == (COUNTER_WIDTH)'(DEPTH)) begin
            full = 1;
        end
        else begin
            full = 0;
        end

        if (counter == 0) begin
            empty = 1;
        end
        else begin
            empty = 0;
        end
    end
endmodule





