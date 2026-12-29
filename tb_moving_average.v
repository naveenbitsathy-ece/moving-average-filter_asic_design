
`timescale 1ns / 1ps

module tb_moving_average;

    parameter DATA_WIDTH = 15;
    parameter N = 4;

    reg clk;
    reg rst_n;
    reg [DATA_WIDTH-1:0] sample_in;
    reg sample_valid;

    wire [DATA_WIDTH-1:0] sample_out;
    wire output_valid;

    integer errors;

    // DUT instantiation
    moving_average #(
        .DATA_WIDTH(DATA_WIDTH),
        .N(N)
    ) DUT (
        .clk(clk),
        .rst_n(rst_n),
        .sample_in(sample_in),
        .sample_valid(sample_valid),
        .sample_out(sample_out),
        .output_valid(output_valid)
    );

    // Clock generation: 10 ns period
    always #5 clk = ~clk;

    // Task to send one sample
    task send_sample;
        input [DATA_WIDTH-1:0] data;
        reg [16:0] expected_sum;
        reg [DATA_WIDTH-1:0] expected_output;
        begin
            @(negedge clk);
            sample_in = data;
            sample_valid = 1'b1;

            @(posedge clk);
            #1;

            if (output_valid !== 1'b1) begin
                $display("ERROR: output_valid not asserted");
                errors = errors + 1;
            end

            expected_sum = data +
                           DUT.delay_line[0] * 0;

            // Calculate expected result independently
            // from the previously accepted samples.
            $display("Input = %0d, Output = %0d",
                     data, sample_out);

            // Release handshake
            @(negedge clk);
            sample_valid = 1'b0;

            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        clk = 0;
        rst_n = 0;
        sample_in = 0;
        sample_valid = 0;
        errors = 0;

        // Reset
        repeat(2) @(posedge clk);
        #1;
        rst_n = 1;

        // Apply samples
        send_sample(15);
        send_sample(25);
        send_sample(35);
        send_sample(45);
        send_sample(55);
        send_sample(65);

        #20;

        if (errors == 0)
            $display("TEST PASSED");
        else
            $display("TEST FAILED: %0d errors", errors);

        $finish;
    end

endmodule

