module server_tb;
  bit clk,rst,in_valid,out_ready;
  logic [1023:0] commands;
  logic [15:0] lanes;
  wire in_ready,out_valid;
  wire [15:0] returned;
  wire [511:0] results;
  hf1s dut(.*);
  always #1 clk=~clk;
  // Independent oracle enumerates edges, including arbitrary site relabeling.
  function automatic [31:0] refword(input [63:0] x);
    integer id[0:3],bits,src,len,probe,c,t,f,e,q,h;
    begin
      src=x[9:8];len=x[11:10];probe=x[13:12];c=$signed(x[17:14]);
      bits=0;e=0;q=0;h=0;
      for(t=0;t<4;t=t+1) begin
        id[t]=x[2*t+:2];bits=bits|(1<<id[t]);
      end
      for(t=0;t<4;t=t+1) begin
        f=c+((t+4-src)%4<len);
        e=e+f*f;
        if(id[t]==probe) q=q+f;
        if(id[(t+1)%4]==probe) q=q-f;
        h=h+x[18+8*t+:8];
      end
      if(!x[50]) h=h*2;
      refword={x[63:56],5'b0,e[8:0],q[1:0],h[7:0]};
      if(bits!=15 || x[55:51]!=0) refword={x[63:56],24'h800000};
    end
  endfunction
  reg [511:0] expected;
  reg [15:0] mask;
  reg pending,accepted;
  integer i,k,sent,stalls,nactive,acked;
  reg [63:0] word;
  initial begin
    rst=1;sent=0;acked=0;stalls=0;nactive=0;pending=0;accepted=0;
    repeat(2) @(negedge clk);rst=0;
    for(k=0;k<520;k=k+1) begin
      out_ready=k<64 || k>=512 || ($urandom%4!=0);
      // A blocked producer holds its command until acceptance.
      if(!in_valid || accepted) begin
        in_valid=(k<64 || (k<512 && $urandom%5!=0));
        lanes=(k<64) ? 16'hffff : (k==64 ? 0 : $urandom);
        for(i=0;i<16;i=i+1) begin
          word={$urandom,$urandom};
          word[7:0]=(k%9==8 && i==3) ? 8'h00 : (k[0] ? 8'he4 : 8'h4e);
          word[55:51]=(k%13==12 && i==5);
          if(k==0) begin word[17:14]=4'b1000;word[11:10]=0;end
          commands[64*i+:64]=word;
        end
      end
      @(posedge clk);
      if(out_valid!==pending || in_ready!==(!pending || out_ready)) $fatal(1,"handshake");
      if(pending) begin
        if(results!==expected || returned!==mask) $fatal(1,"data, order or stall");
        if(out_ready) acked=acked+1; else stalls=stalls+1;
      end
      accepted=in_ready && in_valid;
      if(in_ready) begin
        pending=in_valid;
        if(in_valid) begin
          sent=sent+1;mask=lanes;
          for(i=0;i<16;i=i+1) begin
            expected[i*32+:32]=lanes[i]?refword(commands[i*64+:64]):0;
            nactive=nactive+lanes[i];
          end
        end
      end
      @(negedge clk);

    end
    if(pending || sent!=acked || sent<200 || stalls==0) $fatal(1,"coverage");
    in_valid=1;out_ready=0;@(negedge clk);
    rst=1;@(negedge clk);
    if(out_valid || in_ready || returned!==0 || results!==0) $fatal(1,"reset");
    $display("PASS batches=%0d active=%0d stalled=%0d reset OK",sent,nactive,stalls);
    $finish;
  end
endmodule
