// One vector per accepted cycle. All ports belong to the same clock domain.
// This is an internal accelerator interface, not a package pin assignment.
module hf1s(
  input wire clk, rst,
  input wire [1023:0] commands,
  input wire [15:0] lanes,
  input wire in_valid,
  output wire in_ready,
  output reg [511:0] results,
  output reg [15:0] returned,
  output reg out_valid,
  input wire out_ready
);
  wire [511:0] next_result;
  for (genvar i=0;i<16;i=i+1) begin : lane
    wire [63:0] cmd=commands[i*64+:64];
    wire signed [1:0] q;
    wire [8:0] e;
    wire [7:0] h;
    wire legal;
    plaquette u(cmd[7:0],cmd[9:8],cmd[11:10],cmd[13:12],cmd[17:14],
                cmd[49:18],q,e,h,legal);
    wire [7:0] ph=cmd[50] ? h : {h[6:0],1'b0};
    wire bad=!legal || |cmd[55:51];
    wire [31:0] answer={cmd[63:56],bad,4'b0,bad ? 19'b0 : {e,q,ph}};
    assign next_result[i*32+:32]=lanes[i] ? answer : 32'b0;
  end
  assign in_ready=!rst && (!out_valid || out_ready);
  always @(posedge clk) begin
    if (rst) begin
      out_valid<=0;
      returned<=0;
      results<=0;
    end else if (in_ready) begin
      out_valid<=in_valid;
      if (in_valid) begin
        results<=next_result;
        returned<=lanes;
      end
    end
  end
endmodule
