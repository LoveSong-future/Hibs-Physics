module null_tb;
  bit clk,rst,drop,take;
  logic [1:0] tag;
  logic signed [15:0] residual;
  wire signed [17:0] contrast;
  wire ready,bad_order;
  null_probe dut(.*);
  always #1 clk=~clk;
  task automatic shot(input [1:0] k,input integer v);
    begin tag=k; residual=v; take=1; @(negedge clk); end
  endtask
  task automatic check4(input integer a,b,c,d,target);
    begin
      shot(0,a); shot(1,b); shot(2,c); shot(3,d);
      if (ready!==1 || contrast!==target[17:0]) $fatal(1,"contrast");
    end
  endtask
  initial begin
    rst=1; @(negedge clk); rst=0;
    check4(140,120,80,60,0); // offset + independent charge and phase shifts
    check4(147,113,73,67,28); // same background plus 7 counts of interaction
    check4(32767,-32768,-32768,32767,131070);
    check4(-32768,32767,32767,-32768,-131070);
    shot(0,3);shot(2,4);
    if (!bad_order || ready) $fatal(1,"order");
    shot(0,3);drop=1;@(negedge clk);drop=0;
    shot(1,4);if (!bad_order || ready) $fatal(1,"drop");
    check4(1,1,1,1,0);
    $display("PASS null, injected interaction, limits, order, missing shot and recovery");
    $finish;
  end
endmodule
