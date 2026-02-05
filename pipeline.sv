module pipeline_reg #(
    parameter int DATA_WIDTH = 32
)(
    input  logic                  clk,
    input  logic                  rst_n,

    // Input Interface
    input  logic [DATA_WIDTH-1:0] in_data,
    input  logic                  in_valid,
    output logic                  in_ready,

    // Output Interface
    output logic [DATA_WIDTH-1:0] out_data,
    output logic                  out_valid,
    input  logic                  out_ready
);

    // Internal state
    logic [DATA_WIDTH-1:0] data_reg;
    logic                  full_reg;

    // A stage is ready to accept if it is empty OR 
    // if the downstream is currently consuming the data.
    assign in_ready = !full_reg || out_ready;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_reg  <= '0;
            full_reg  <= 1'b0;
        end else begin
            if (in_ready) begin
                if (in_valid) begin
                    data_reg <= in_data;
                    full_reg <= 1'b1;
                end else if (out_ready) begin
                    // No new data coming in, and downstream consumed current data
                    full_reg <= 1'b0;
                end
            end
        end
    end

    assign out_data  = data_reg;
    assign out_valid = full_reg;

endmodule


module tb_pipeline_reg();

    parameter int DW = 32;
    logic clk;
    logic rst_n;

    logic [DW-1:0] in_data, out_data;
    logic          in_valid, out_valid;
    logic          in_ready, out_ready;

    // Instantiate Unit Under Test (UUT)
    pipeline_reg #(DW) uut (.*);

    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;

    // Stimulus
    initial begin
        // Reset sequence
        rst_n = 0;
        in_data = 0;
        in_valid = 0;
        out_ready = 1;
        repeat(2) @(posedge clk);
        rst_n = 1;
        @(posedge clk);

        // Scenario 1: Simple Flow
        $display("Starting Scenario 1: Simple Flow");
        send_packet(32'hAAAA_BBBB);
        send_packet(32'h1111_2222);
        @(posedge clk);
        in_valid = 0;

        // Scenario 2: Backpressure
        $display("Starting Scenario 2: Backpressure");
        out_ready = 0; // Downstream stalls
        send_packet(32'hDEAD_BEEF);
        
        repeat(3) @(posedge clk);
        $display("Releasing backpressure...");
        out_ready = 1; // Downstream resumes
        
        repeat(5) @(posedge clk);
        $finish;
    end

    // Helper task to handle handshake
    task send_packet(input [DW-1:0] data);
        in_data  = data;
        in_valid = 1;
        do begin
            @(posedge clk);
        end while (!in_ready);
        in_valid = 0;
    endtask

    initial begin
        $monitor("Time: %0t | In: %h (V:%b R:%b) | Out: %h (V:%b R:%b)", 
                 $time, in_data, in_valid, in_ready, out_data, out_valid, out_ready);
    end

endmodule
