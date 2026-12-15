module pair_tb;
  bit clk,rst,send,prev,half_mode,disconnect;
  logic [7:0] labels;
  logic [1:0] start_rank,length,probe;
  logic signed [3:0] circulation;
  logic [31:0] angles;
  bit read_energy;
  wire p,n,busy,good,legal;
  wire [15:0] received;
  logic [15:0] expected;
  integer count,i,ang,phase,q,f,ee;
  field_node tx(clk,rst,1'b1,send,half_mode,1'b0,labels,start_rank,length,probe,
                circulation,angles,read_energy,p,n,busy,legal,,);
  field_node rx(clk,rst,1'b0,1'b0,1'b0,p && !prev && !disconnect,
                8'he4,2'd0,2'd0,2'd0,4'd0,32'd0,1'b0,,,,,received,good);
  always #1 clk=~clk;
  always @(posedge clk) prev<=p;
  always @(negedge clk) if (!rst) begin
    if (p===n) $fatal(1,"outputs not complementary");
    if (good) begin
      if (disconnect || received!==expected) $fatal(1,"bad frame");
      count=count+1;
    end
  end
  initial begin
    rst=1;count=0;ang=0;
    repeat(3) @(negedge clk); rst=0;
    labels=0;send=1; @(negedge clk);
    if (legal || busy) $fatal(1,"duplicate site accepted");
    labels=8'he4;
    for(i=0;i<257;i=i+1) begin
      disconnect=(i==128);
      start_rank=i[1:0];length=i[3:2];probe=i[5:4];
      half_mode=i[0];angles=i&255;circulation=i[7:4];read_energy=(i%3==0);
      q=(probe==start_rank)-(probe==((start_rank+length)&3));
      ang=i&255;phase=half_mode?ang:(2*ang)%256;
      f=$signed(circulation);ee=4*f*f+int'(length)*(2*f+1);
      expected=read_energy ? (16'h4000 | ee) : {q[7:0],phase[7:0]};
      send=1; @(negedge clk); send=0;
      repeat(2100) @(negedge clk);
      if (busy || count!=i+1-(i>=128)) $fatal(1,"missing or extra frame");
    end
    $display("PASS two nodes: 256 delivered, 1 disconnected, recovery OK");
    $finish;
  end
endmodule
