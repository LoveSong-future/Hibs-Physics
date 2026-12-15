// theta/ref are HF1 lifted angles, 256 ticks per 4*pi.
// The triangular defect is a test profile, not a physical calibration.
module theta_mu(
    input wire [7:0] theta, reference,
    input wire [15:0] base,
    input wire signed [15:0] coupling,
    output wire [7:0] defect,
    output wire [15:0] mu,
    output wire [16:0] mass_factor,
    output wire valid
);
    wire [7:0] delta = theta - reference;
    assign defect = delta[7] ? (8'd0 - delta) : delta;
    wire signed [24:0] product = coupling * $signed({1'b0,defect});
    // Divide by 128, rounding toward negative infinity.
    wire signed [24:0] sum = $signed({9'd0,base}) + (product >>> 7);
    assign valid = (sum[24:16] == 0);
    assign mu = valid ? sum[15:0] : 16'd0;
    assign mass_factor = valid ? 17'd65536 - {1'b0,mu} : 17'd0;
endmodule

// Counts from independent equal-duration windows. Sigma in count-difference units.
module observe(
    input wire [23:0] count_on, count_off, sigma,
    input wire [2:0] controls,
    output wire signed [24:0] diff,
    output wire usable, candidate
);
    assign diff = $signed({1'b0,count_on}) - $signed({1'b0,count_off});
    wire [25:0] limit3 = {2'b0,sigma} + {1'b0,sigma,1'b0};
    assign usable = &controls && count_off != 0 && count_on != 0 && sigma != 0;
    assign candidate = usable && !diff[24] && ({1'b0,diff} > limit3);
endmodule
