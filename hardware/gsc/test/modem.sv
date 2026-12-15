`timescale 1ns/1ps
module tb #(parameter integer PERIOD=480);
    reg clk=0,rst=0,sk=0,cs1=1,cs2=1,di=0,reverse=0;
    wire i,q,en,ready,so;
    always #1 clk=!clk;
    gsc #(.TICKS(PERIOD)) a(clk,rst,cs1,sk,di,1'b0,1'b0,,i,q,en,);
    gsc #(.TICKS(PERIOD)) b(clk,rst,cs2,sk,di,reverse?q:i,reverse?i:q,so,,,,ready);
    reg [519:0] got;
    reg [511:0] vec[0:2];
    integer j;
    task automatic delay(input integer n); repeat(n) @(negedge clk); endtask
    task automatic xfer(input integer port,input [519:0] word,input integer bits);
        integer k;
        begin
            cs1=port!=1; cs2=port!=2; delay(6);
            for(k=bits-1;k>=0;k=k-1) begin
                di=word[k]; delay(4); got[k]=so; sk=1; delay(5); sk=0; delay(5);
            end
            cs1=1; cs2=1; delay(7);
        end
    endtask
    initial begin
        $readmemh("build/vectors.hex",vec);
        delay(8);rst=1;delay(10);
        for(j=1;j<=3;j=j+1) begin
            xfer(2,{8'h20+j[7:0],512'b0},520);
            xfer(1,{8'h10+j[7:0],vec[j-1]},520);
            if(!en) $fatal(1,"tx missing");
            delay(PERIOD*512+12);
            if(!ready || en) $fatal(1,"rx missing band %0d",j);
            xfer(2,{8'h30,512'b0},520);
            if(got[511:0]!==vec[j-1] || got[519:512]!==8'h20+j[7:0] || ready)
                $fatal(1,"frame mismatch band %0d status %h",j,got[519:512]);
        end
        reverse=1;
        xfer(1,{8'h13,vec[2]},520); delay(PERIOD*512+12);
        if(ready) $fatal(1,"reverse accepted");
        xfer(1,{8'h11,vec[0]},519); if(en) $fatal(1,"short accepted");
        $display("PASS 3 software frames SPI -> I/Q -> SPI, reversed IQ and short command rejected");
        $finish;
    end
endmodule
