module pocket_tb;
  bit clk,rst,abort,in_valid,out_ready;
  logic [7:0] in_byte;
  wire in_ready,out_valid;
  wire [7:0] out_byte;
  hf1p dut(.*);
  always #1 clk=~clk;
  task automatic push(input [7:0] x);
    begin
      in_valid=1;in_byte=x;
      if(!in_ready) $fatal(1,"cannot accept byte");
      @(negedge clk);in_valid=0;
    end
  endtask
  task automatic run(input [63:0] x,input [31:0] expected);
    integer k;
    begin
      for(k=0;k<8;k=k+1) push(x[k*8+:8]);
      for(k=0;k<4;k=k+1) begin
        repeat(2) begin
          if(!out_valid || in_ready || out_byte!==expected[k*8+:8]) $fatal(1,"bad response");
          @(negedge clk);
        end
        out_ready=1;@(negedge clk);out_ready=0;
      end
      if(!in_ready || out_valid) $fatal(1,"finish");
    end
  endtask
  integer c,a,l,v,i,e,q,f;
  reg [7:0] h,tag;
  initial begin
    rst=1;@(negedge clk);rst=0;@(negedge clk);
    push(4);abort=1;@(negedge clk);abort=0;@(negedge clk);
    run(64'h1200000000000000,32'h12800000);
    run(64'h34080000000000e4,32'h34800000);
    for(c=-8;c<8;c=c+1)for(a=0;a<4;a=a+1)
    for(l=0;l<4;l=l+1)for(v=0;v<4;v=v+1)begin
      e=0;q=0;tag=$urandom;h=$urandom;
      for(i=0;i<4;i=i+1) begin
        f=c+(((i+4-a)%4)<l);e=e+f*f;
        if(i==v)q=q+f;
        if((i+1)%4==v)q=q-f;
      end
      run({tag,5'b0,v[0],24'b0,h,c[3:0],v[1:0],l[1:0],a[1:0],8'he4},
          {tag,5'b0,e[8:0],q[1:0],v[0]?h:{h[6:0],1'b0}});
    end
    $display("PASS HF1P 1024 queries, invalid label/reserved, abort and backpressure");
    $finish;
  end
endmodule
