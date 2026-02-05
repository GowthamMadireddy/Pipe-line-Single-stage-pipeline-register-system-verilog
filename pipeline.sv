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
