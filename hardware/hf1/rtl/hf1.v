// HF1: sampled flux divergence and independent double-cover phase.
// One valid cycle per accepted sample. angle codes span [0,4pi).
module hf1(
    input wire clk, rst, sample,
    input wire [3:0] in_flux, out_flux,
    input wire [7:0] step,
    input wire half_mode,
    output reg signed [4:0] q,
    output reg [7:0] theta,
    output reg [7:0] phasor,
    output reg valid,
    output wire [15:0] debug_word
);
    wire [7:0] next_angle = theta + step;
    // Explicit telemetry tap, outside the phase-blind charge path.
    assign debug_word = {{3{q[4]}},q,phasor};
    always @(posedge clk) begin
        if (rst) begin
            q <= 0;
            theta <= 0;
            phasor <= 0;
            valid <= 0;
        end else begin
            valid <= sample;
            if (sample) begin
                q <= $signed({1'b0,out_flux}) - $signed({1'b0,in_flux});
                theta <= next_angle;
                phasor <= half_mode ? next_angle : {next_angle[6:0],1'b0};
            end
        end
    end
endmodule
