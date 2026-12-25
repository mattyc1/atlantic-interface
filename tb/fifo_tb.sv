/* verilator lint_off UNUSEDSIGNAL */
`timescale 1ns/1ps

module fifo_tb #(
    parameter int unsigned DATA_WIDTH = 32,
    parameter int unsigned DEPTH = 16
    );
    // inputs
    logic clk;
    logic reset;

    logic read_en;
    logic write_en;
    logic [DATA_WIDTH-1:0] write_data;
    logic sop;
    logic eop;

    // outputs
    logic [DATA_WIDTH-1:0] read_data;
    logic empty;
    logic full;
    logic sop_out;
    logic eop_out;

    fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) DUT (
        .clk(clk),
        .reset(reset),
        .read_en(read_en),
        .write_en(write_en),
        .write_data(write_data),
        .sop(sop),
        .eop(eop),

        .read_data(read_data),
        .empty(empty),
        .full(full),
        .sop_out(sop_out),
        .eop_out(eop_out)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim/fifo_tb.vcd");
        $dumpvars(0, fifo_tb);

        clk = 0;
        reset = 1;
        read_en = 0;
        write_en = 0;
        write_data = '0;
        sop = 0;
        eop = 0;

        @(negedge clk);
        reset = 0;

        // check reset
        @(posedge clk);
        // data: 00000000, sop: 0, eop: 0, empty: 1, full: 0
        check_outputs('0, 0, 0, 1, 0);

        @(negedge clk);
        write_en = 1;
        read_en = 0;
        write_data = {(DATA_WIDTH/4){4'HA}};
        sop = 1;
        eop = 1;

        @(posedge clk);
        // data: 00000000, sop: 0, eop: 0, empty: 0, full: 0
        check_outputs('0, 0, 0, 0, 0);

        @(negedge clk);
        write_en = 0;
        read_en = 1;

        @(posedge clk);
        // data: 00000000, sop: 1, eop: 1, empty: 1, full: 0
        check_outputs({(DATA_WIDTH/4){4'HA}}, 1, 1, 1, 0);

        /*
        write a 3 word packet
        read back the 3 word packet
        */

        // first word 
        @(negedge clk);
        write_en = 1;
        read_en = 0;
        write_data = '1;
        sop = 1;
        eop = 0;

        @(posedge clk);

        // second word
        @(negedge clk);
        write_en = 1;
        read_en = 0;
        write_data = {(DATA_WIDTH/4){4'HB}};
        sop = 0;
        eop = 0;

        // third/last word
        @(negedge clk);
        write_en = 1;
        read_en = 0;
        write_data = {(DATA_WIDTH/4){4'HC}};
        sop = 0;
        eop = 1;


        // stop write start read
        @(negedge clk);
        write_en = 0;
        read_en = 1;

        @(posedge clk);
        // data: '1, SOP: 1, EOP: 0, empty: 0, full: 0 
        check_outputs('1, 1, 0, 0, 0);

        @(posedge clk);
        // data: {DATA_WIDTH{'HB}}, SOP: 0, EOP: 0, empty: 0, full: 0 
        check_outputs({(DATA_WIDTH/4){4'HB}}, 0, 0, 0, 0);

        @(posedge clk);
        // data: {DATA_WIDTH{'HC}}, SOP: 0, EOP: 1, empty: 1, full: 0 
        check_outputs({(DATA_WIDTH/4){4'HC}}, 0, 1, 1, 0);

        /*
        Full and Overflow protection
        */

        // inject a 16 word packet
        for (int i = 0; i < DEPTH; i++) begin
            @(negedge clk);
            write_en = 1;
            read_en = 0;
            write_data = {i[3:0], {(DATA_WIDTH - 4){1'B0}}};
            sop = (i == 0) ? 1 : 0;
            eop = (i == DEPTH - 1) ? 1 : 0;
        end

        // attempt to add another packet
        @(negedge clk);
        write_en = 1;
        read_en = 0;
        write_data = {(DATA_WIDTH/4){4'HA}};
        sop = 1;
        eop = 0;

        @(posedge clk);
        check_outputs({(DATA_WIDTH/4){4'HC}}, 0, 1, 0, 1);

        // read all packets back
        @(negedge clk);
        write_en = 0;
        read_en = 1;

        for (int i = 0; i < DEPTH; i++) begin
            logic [DATA_WIDTH - 1:0] expected_data;
            logic expected_sop;
            logic expected_eop;
            logic expected_empty;
            logic expected_full;
            
            @(posedge clk);
            expected_data = {i[3:0], {(DATA_WIDTH - 4){1'B0}}};
            expected_sop = (i == 0) ? 1 : 0;
            expected_eop = (i == DEPTH - 1) ? 1: 0;
            expected_empty = (i == DEPTH - 1) ? 1 : 0;
            expected_full = 0;

            check_outputs(expected_data, expected_sop, expected_eop, expected_empty, expected_full);

        end

        /*
        Empty and underflow protection
        */  

        // trigger a read on an empty FIFO
        @(negedge clk);
        write_en = 0;
        read_en = 1;

        @(posedge clk);
        // hold previous data since read should not have gone through (they are FF)
        check_outputs({4'(DEPTH-1), {(DATA_WIDTH - 4){'0}}}, 0, 1, 1, 0);

        // write a 1 word packet 
        @(negedge clk);
        read_en = 0;
        write_en = 1;
        write_data = {(DATA_WIDTH/4){4'H5}};
        sop = 1;
        eop = 1;

        // read the 1 word packet back
        @(negedge clk);
        read_en = 1;
        write_en = 0;

        // check the output of the packet
        @(posedge clk);
        // data: {DATA_WIDTH{'H5}}, sop: 1, eop: 1, empty: 0
        check_outputs({(DATA_WIDTH/4){4'H5}}, 1, 1, 1, 0);

        /*
        Check read && write on same edge
        3 cases:
            1. empty FIFO: cannot read but executes write
            2. partially filled FIFO: will read and write
            3. full FIFO: cannot write but executres read
        */

        // call read and write in empty FIFO
        @(negedge clk);
        write_en = 1;
        write_data = '1;
        sop = 1;
        eop = 1;

        read_en = 1;

        @(negedge clk);
        write_en = 0;
        read_en = 1;

        @(posedge clk);
        // read back the write, FIFO should be empty
        check_outputs('1, 1, 1, 1, 0);

        /*
        check partially filled FIFO
        */
        @(negedge clk);
        write_en = 1;
        write_data = {(DATA_WIDTH/4){4'HA}};
        sop = 1;
        eop = 0;

        read_en = 0;

        @(negedge clk);
        write_data = {(DATA_WIDTH/4){4'HB}};
        sop = 0;
        eop = 1;
        
        read_en = 1;

        @(posedge clk);
        // read back last added packet, then write packet
        check_outputs({(DATA_WIDTH/4){4'HA}}, 1, 0, 0, 0);

        // check written packet
        @(negedge clk);
        write_en = 0;
        read_en = 1;

        @(posedge clk);
        check_outputs({(DATA_WIDTH/4){4'HB}}, 0, 1, 1, 0);

        /*
        Check full FIFO
        */

        // populate FIFO
        for (int i = 0; i < DEPTH; i++) begin
            @(negedge clk);
            write_en = 1;
            sop = (i == 0 ? 1 : 0);
            eop = (i == DEPTH - 1 ? 1 : 0);
            write_data = {(DATA_WIDTH/4){i[3:0]}};

            read_en = 0;
        end

        // check if FIFO is full
        @(posedge clk);
        check_outputs({(DATA_WIDTH/4){4'HB}}, 0, 1, 0, 1);

        @(negedge clk);
        write_en = 1;
        write_data = {(DATA_WIDTH/4){4'HA}};
        sop = 1;
        eop = 1;

        read_en = 1;

        @(posedge clk);
        check_outputs('0, 1, 0, 0, 0);

        

        @(negedge clk);
        write_en = 0;
        read_en = 0;
        write_data = '0;
        sop = 0;
        eop = 0;

        #10
        $finish();

    end

    task check_outputs(
        logic [DATA_WIDTH-1:0] expected_data, 
        logic expected_sop, 
        logic expected_eop, 
        logic expected_empty, 
        logic expected_full);
        
        #1;
        if (expected_data === read_data) begin
            $display("PASS: Read data is correct");
        end
        else begin
            $error("FAIL: READ EXPECTED: %0h | ACTUAL: %0h", expected_data, read_data);
        end
        if (expected_sop === sop_out) begin
            $display("PASS: SOP is correct");
        end
        else begin
            $error("FAIL: SOP EXPECTED: %0d | ACTUAL: %0d", expected_sop, sop_out);
        end
        if (expected_eop === eop_out) begin
            $display("PASS: EOP is correct");
        end
        else begin
            $error("FAIL: EOP EXPECTED: %0d | ACTUAL: %0d", expected_eop, eop_out);
        end
        if (expected_empty === empty) begin
            $display("PASS: Empty is correct");
        end
        else begin
            $error("FAIL: EMPTY EXPECTED: %0d | ACTUAL: %0d", expected_empty, empty);
        end
        if (expected_full === full) begin
            $display("PASS: Full is correct");
        end
        else begin
            $error("FAIL: FULL EXPECTED: %0d | ACTUAL: %0d", expected_full, full);
        end
    endtask

endmodule
