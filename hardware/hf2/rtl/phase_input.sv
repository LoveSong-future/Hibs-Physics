// Timestamp two conditioned logic signals on a common 12 MHz clock.
// Require a full period on each input, with a watchdog for missing edges.
module phase_input(
    input wire clk, reset, phase_pin, ref_pin,
    output wire [6:0] lead, output wire fresh
);
    reg [2:0] phase_sync, ref_sync;
    reg [7:0] age_p, age_r;
    reg p_ok, r_ok;
    always @(posedge clk) begin
        if(reset) begin
            phase_sync<=0; ref_sync<=0; age_p<=255; age_r<=255;
            p_ok<=0; r_ok<=0;
        end else begin
            phase_sync<={phase_sync[1:0],phase_pin};
            ref_sync<={ref_sync[1:0],ref_pin};
            if(phase_sync[2:1]==2'b01) begin
                p_ok<=(age_p==127); age_p<=0;
            end else if(age_p!=255) age_p<=age_p+1'b1;
            if(ref_sync[2:1]==2'b01) begin
                r_ok<=(age_r==127); age_r<=0;
            end else if(age_r!=255) age_r<=age_r+1'b1;
        end
    end
    assign lead = age_p[6:0] - age_r[6:0];
    assign fresh = p_ok && r_ok && !age_p[7] && !age_r[7];
endmodule
