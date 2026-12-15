module tb;
    bit clk, rst, sample, half_mode;
    logic [3:0] in_flux, out_flux;
    logic [7:0] step;
    wire signed [4:0] q;
    wire [7:0] theta, phasor;
    wire valid;
    wire [15:0] debug_word;
    hf1 dut(.*);
    always #5 clk = ~clk;
    integer i,j,k,m,ang,p,expected_q,checks;
    initial begin
        rst=1; sample=0; checks=0; @(negedge clk);
        if ({valid,q,theta,phasor} !== 0) $fatal(1,"reset");
        rst=0; ang=0;
        for(m=0;m<2;m=m+1) for(i=0;i<16;i=i+1)
          for(j=0;j<16;j=j+1) for(k=0;k<256;k=k+1) begin
            half_mode=m; in_flux=i; out_flux=j; step=1; sample=1;
            @(negedge clk);
            ang=(ang+1)%256;
            p=(m ? ang : 2*ang)%256;
            expected_q=j-i;
            if (valid!==1 || theta!==ang[7:0] || phasor!==p[7:0] ||
                q!==expected_q[4:0] || debug_word!=={expected_q[7:0],p[7:0]})
                $fatal(1,"bad sample");
            checks=checks+1;
          end
        sample=0; step=128; in_flux=0; out_flux=1; @(negedge clk);
        if (valid!==0 || theta!==0 || q!==0) $fatal(1,"stall");
        sample=1; @(negedge clk);
        if (phasor!==128 || q!==1) $fatal(1,"2pi");
        @(negedge clk);
        if (phasor!==0 || q!==1) $fatal(1,"4pi");
        step=255; @(negedge clk);
        if (phasor!==255) $fatal(1,"reverse step");
        $display("PASS %0d flux/angle/mode combinations + reset, hold, 2pi, 4pi, reverse",checks);
        $finish;
    end
endmodule
