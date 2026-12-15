// Single-clock SPI mode 0 slave, dedicated MISO. Full frames only.
module hf2(
    input wire clk, reset_n, cs_n, sck, mosi, phase_pin, ref_pin,
    output wire miso, active,
    output reg [3:0] drive_a, drive_b
);
    reg [2:0] boot = 0;
    always @(posedge clk) boot <= {boot[1:0],reset_n};
    wire reset = !boot[2];
    reg [2:0] cs, sk;
    reg [1:0] di;
    reg [127:0] rx, tx;
    reg [7:0] bits;
    wire end_frame = cs[2:1]==2'b01;
    wire start_frame = cs[2:1]==2'b10;
    assign miso = !cs[1] && tx[127];
    wire [7:0] op = rx[127:120];
    wire [7:0] tag = rx[119:112];
    wire [6:0] lead;
    wire fresh;
    phase_input pickup(clk,reset,phase_pin,ref_pin,lead,fresh);
    wire capture = op==8'ha2;
    wire [7:0] theta = capture ? {1'b0,lead} : rx[111:104];
    wire [7:0] reference = capture ? 8'd0 : rx[103:96];
    wire [7:0] d;
    wire [15:0] mu;
    wire [16:0] factor;
    wire model_ok;
    theta_mu model(theta,reference,rx[95:80],rx[79:64],d,mu,factor,model_ok);
    wire signed [24:0] difference;
    wire usable, significant;
    observe bench(rx[111:88],rx[87:64],rx[63:40],rx[39:37],difference,usable,significant);

    reg [7:0] id, a, b, defect;
    reg [15:0] prediction;
    reg [16:0] mass;
    reg [24:0] observed;
    reg [23:0] denominator;
    reg configured, enabled, settled, model_valid, measured, passed, error;
    reg [6:0] tick;
    assign active = enabled && settled;
    wire [7:0] status = {configured,active,model_valid,measured,passed,error,2'b0};
    wire [127:0] result = {status,id,a,b,defect,prediction,mass,observed,denominator,6'd0};
    // Order = east, north, west, south from bit 0. Registered electrode outputs.
    function automatic [3:0] quad(input [6:0] p);
        reg [6:0] q;
        begin
            q = p - 7'd32;
            quad = {q[6],p[6],!q[6],!p[6]};
        end
    endfunction
    always @(posedge clk) begin
        if (reset) begin
            cs<=7; sk<=0; di<=0; bits<=0; rx<=0; tx<=0;
            id<=0; a<=0; b<=0; defect<=0; prediction<=0; mass<=0;
            observed<=0; denominator<=0; configured<=0; enabled<=0;
            settled<=0; model_valid<=0; measured<=0; passed<=0; error<=0;
            tick<=0; drive_a<=0; drive_b<=0;
        end else begin
            cs<={cs[1:0],cs_n}; sk<={sk[1:0],sck}; di<={di[0],mosi};
            tick<=tick+1'b1;
            if (tick==127) settled<=1;
            drive_a<=enabled ? quad(tick+a[6:0]) : 0;
            drive_b<=enabled ? quad(tick+b[6:0]) : 0;
            if (start_frame) begin
                bits<=0; tx<=result;
            end else if (!cs[1]) begin
                if (sk[2:1]==2'b01) begin
                    rx<={rx[126:0],di[1]};
                    if (bits!=255) bits<=bits+1'b1;
                end
                if (sk[2:1]==2'b10) tx<={tx[126:0],1'b0};
            end
            if (end_frame) begin
                if (bits==128 && capture && (!fresh || rx[111:96]!=0 || rx[62:0]!=0)) begin
                    // Reject a stale capture and mute any previous command.
                    configured<=0; enabled<=0; settled<=0; model_valid<=0;
                    measured<=0; passed<=0; error<=1; drive_a<=0; drive_b<=0;
                    id<=tag; a<=0; b<=0; defect<=0; prediction<=0; mass<=0;
                    observed<=0; denominator<=0;
                end else if (bits==128 && (op==8'ha1 || capture) && rx[62:0]==0) begin
                    id<=tag; a<=theta; b<=reference; defect<=d;
                    prediction<=mu; mass<=factor; model_valid<=model_ok;
                    configured<=1; enabled<=rx[63]; settled<=0; tick<=0;
                    drive_a<=0; drive_b<=0;
                    observed<=0; denominator<=0; measured<=0; passed<=0; error<=0;
                end else if (bits==128 && op==8'hb2 && rx[36:0]==0 &&
                             configured && active && id==tag) begin
                    observed<=difference; denominator<=rx[87:64];
                    measured<=usable; passed<=significant; error<=!usable;
                end else if (bits!=128 || rx!=0) begin
                    error<=1; measured<=0; passed<=0;
                    observed<=0; denominator<=0;
                end
            end
        end
    end
endmodule
