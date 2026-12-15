`timescale 1ns/1ps
module tb;
    reg clk=0, rst=0, cs=1, sk=0, di=0;
    wire so, active;
    wire [3:0] a,b;
    reg [6:0] phase_clock=0;
    reg [6:0] offset=0;
    reg present=0;
    always @(negedge clk) phase_clock <= phase_clock + 1'b1;
    wire [6:0] advanced = phase_clock + offset;
    hf2 dut(clk,rst,cs,sk,di,present && advanced[6],present && phase_clock[6],so,active,a,b);
    always #5 clk=!clk;
    task automatic hold(input integer n);
        repeat(n) @(negedge clk);
    endtask
    reg [127:0] reply;
    task automatic send(input [127:0] data,input integer n);
        integer k;
        begin
            cs=0; hold(6);
            for(k=n-1;k>=0;k=k-1) begin
                di=data[k%128]; hold(4); sk=1; reply[k%128]=so; hold(6); sk=0; hold(4);
            end
            cs=1; hold(7);
        end
    endtask
    task automatic read_status(input [7:0] expected);
        begin
            send(0,128);
            if(reply[127:120]!==expected) $fatal(1,"status %h expected %h",reply,expected);
        end
    endtask
    function automatic [127:0] cfg(input [7:0] angle,refcode,input [15:0] base,gain,input en);
        cfg={8'ha1,8'h71,angle,refcode,base,gain,en,63'd0};
    endfunction
    function automatic [127:0] sample(input [7:0] tag,input [23:0] pos,neg,sd,input [2:0] ctl);
        sample={8'hb2,tag,pos,neg,sd,ctl,37'd0};
    endfunction
    integer i,n;
    task automatic run;
        begin
            hold(10); rst=1; hold(10);
            read_status(0);
            send(cfg(128,0,16384,8192,1),128);
            hold(132);
            if(!active) $fatal(1,"no drive");
            n=0;
            for(i=0;i<128;i=i+1) begin
                if(a!==b || a[2:0]===3'bxxx || a[3:2]!==~a[1:0]) $fatal(1,"2pi control");
                n=n+a[0]; hold(1);
            end
            if(n!=64) $fatal(1,"duty");
            read_status(8'he0);
            if(reply[119:55]!=={8'h71,8'd128,8'd0,8'd128,16'd24576,17'd40960}) $fatal(1,"prediction %h",reply);
            send(sample(8'h71,100030,100000,10,7),128);
            read_status(8'hf0); // Strict threshold
            send(sample(8'h71,100031,100000,10,7),128);
            read_status(8'hf8);
            if(reply[54:6]!=={25'd31,24'd100000}) $fatal(1,"readout");
            send(sample(8'h71,100031,100000,10,6),128);
            read_status(8'he4);
            send(sample(8'h70,100031,100000,10,7),128);
            read_status(8'he4);
            send(sample(8'h71,1,24'hffffff,1,7),128);
            read_status(8'hf0);
            if($signed(reply[54:30])!==-25'sd16777214) $fatal(1,"negative");
            send(sample(8'h71,24'hffffff,1,24'hffffff,7),128);
            read_status(8'hf0);
            send(sample(8'h71,100,0,1,7),128); read_status(8'he4);
            send(sample(8'h71,100,2,0,7),128); read_status(8'he4);
            send(cfg(32,0,0,0,1),128); hold(140);
            for(i=0;i<128;i=i+1) begin
                if(a!=={b[2:0],b[3]}) $fatal(1,"quadrature %b %b",a,b);
                hold(1);
            end
            send(sample(8'h71,100,90,1,7),128); read_status(8'hf8);
            if(reply[87:72]!==0) $fatal(1,"null model contaminated by counts");
            send(cfg(128,0,65535,1,1),128); hold(130); read_status(8'hc0);
            send(cfg(128,0,0,16'hffff,1),128); hold(130); read_status(8'hc0);
            send(cfg(1,0,100,16'hffff,1),128); hold(130); read_status(8'he0);
            if(reply[87:72]!==99) $fatal(1,"signed rounding");
            send(0,127); read_status(8'he4);
            send(0,129); read_status(8'he4);
            send(cfg(0,0,0,0,0),128); hold(140); read_status(8'ha0);
            if(active || a || b) $fatal(1,"off");
            send(sample(8'h71,100,10,1,7),128); read_status(8'ha4);
            present=1;
            for(i=0;i<4;i=i+1) begin
                case(i)
                    0:offset=0; 1:offset=1; 2:offset=32; 3:offset=127;
                endcase
                send({8'ha2,8'h72,16'd0,16'd0,16'd128,1'b1,63'd0},128);
                hold(130); read_status(8'he0);
                if(reply[111:96]!=={1'b0,offset,8'd0} || reply[87:72]!=={9'd0,offset})
                    $fatal(1,"captured lead %d expected %d",reply[111:104],offset);
            end
            present=0;
            send({8'ha2,8'h72,16'd0,16'd0,16'd128,1'b1,63'd0},128); read_status(8'h04);
            if(a || b || active) $fatal(1,"stale capture");
            $display("PASS phase inputs: 0, 1, 32, 127 and watchdog mute");
            rst=0; hold(9); rst=1; hold(8); read_status(0);
            $display("PASS SPI, wrap, quadrature, null path, signed limits, external controls, abort, reset");
            $finish;
        end
    endtask
    initial run();
endmodule

`ifndef GATES
module sweep;
    reg [7:0] t,r;
    reg [15:0] base;
    reg signed [15:0] gain;
    wire [7:0] d;
    wire [15:0] m;
    wire [16:0] f;
    wire ok;
    theta_mu dut(t,r,base,gain,d,m,f,ok);
    integer i,j,k,x,y,g;
    initial begin
        for(k=0;k<4;k=k+1) begin
            case(k)
                0:begin base=0; g=0; end
                1:begin base=1337; g=32767; end
                2:begin base=10489; g=-32768; end
                3:begin base=65535; g=1919; end
            endcase
            gain=g;
            for(i=0;i<256;i=i+1) for(j=0;j<256;j=j+1) begin
                t=i; r=j; #1;
                x=i>=j ? i-j : j-i;
                if(x>128) x=256-x;
                y=base+((g*x>=0) ? (g*x)/128 : -((-g*x+127)/128));
                if(d!==x[7:0] || ok!==(y>=0 && y<65536)) $fatal(1,"range %d %d %d",i,j,k);
                if(ok && (m!==y[15:0] || m+f!=65536)) $fatal(1,"factor");
                if(!ok && (m!==0 || f!==0)) $fatal(1,"invalid");
            end
        end
        $display("PASS 262144 lifted phase pairs and gain settings");
    end
endmodule
`endif
