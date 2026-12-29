
`timescale 1ns / 1ps

module moving_average #(
    parameter DATA_WIDTH = 15,
    parameter N = 4
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire [DATA_WIDTH-1:0] sample_in,
    input  wire                  sample_valid,

    output reg  [DATA_WIDTH-1:0] sample_out,
    output reg                   output_valid
);

    // 15-bit input + 2 extra bits for summation
    localparam SUM_WIDTH = DATA_WIDTH + $clog2(N);

    // Store previous 3 samples
    reg [DATA_WIDTH-1:0] delay_line [0:N-2];

    // Accumulator
    reg [SUM_WIDTH-1:0] sum;

    integer i;
    integer j;

    // Combinational sum calculation
    always @(*) begin
        sum = {{(SUM_WIDTH-DATA_WIDTH){1'b0}}, sample_in};

        for (i = 0; i < N-1; i = i+1) begin
            sum = sum + {{(SUM_WIDTH-DATA_WIDTH){1'b0}}, delay_line[i]};
        end
    end

    // Sequential processing
    always @(posedge clk) begin
        if (!rst_n) begin
            for (j = 0; j < N-1; j = j+1)
                delay_line[j] <= 0;

            sample_out   <= 0;
            output_valid <= 0;
        end
        else begin

            // Wait for the next input transaction
            if (!sample_valid) begin
                output_valid <= 0;
            end

            else if (!output_valid) begin

                // Divide sum by 4 using right shift
                sample_out <= sum >> 2;

                output_valid <= 1;

                // Shift previous samples
                for (j = N-2; j > 0; j = j-1)
                    delay_line[j] <= delay_line[j-1];

                delay_line[0] <= sample_in;
            end
        end
    end

endmodule

