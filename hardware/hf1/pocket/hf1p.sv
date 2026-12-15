// Optional silicon IP. Shared command format with the HF1 server lanes.
// One 64-bit input transmitted least significant byte first; one 32-bit result.
// Synchronous interface, byte counter is reset on abort or reset.
module hf1p(
  input wire clk,rst,abort,
  input wire [7:0] in_byte,
  input wire in_valid,
  output wire in_ready,
  output wire [7:0] out_byte,
  output wire out_valid,
  input wire out_ready
);
  reg [55:0] shift;
  reg [2:0] count;
  reg [31:0] answer;
  reg [2:0] remaining;
  wire [63:0] cmd={in_byte,shift};
  wire signed [1:0] q;
  wire [8:0] energy;
  wire [7:0] h;
  wire legal;
  plaquette core(cmd[7:0],cmd[9:8],cmd[11:10],cmd[13:12],cmd[17:14],
                 cmd[49:18],q,energy,h,legal);
  wire [7:0] phase=cmd[50] ? h : {h[6:0],1'b0};
  wire error=!legal || |cmd[55:51];
  assign in_ready=remaining==0 && !abort && !rst;
  assign out_valid=remaining!=0 && !abort && !rst;
  assign out_byte=answer[7:0];
  always @(posedge clk) begin
    if(rst || abort) begin
      count<=0; remaining<=0; shift<=0; answer<=0;
    end else if (in_valid && in_ready) begin
      shift<={in_byte,shift[55:8]};
      count<=count+1'b1;
      if(count==7) begin
        answer<={cmd[63:56],error,4'b0,error?19'b0:{energy,q,phase}};
        remaining<=4;
      end
    end else if(out_ready && out_valid) begin
      answer<=answer>>8;
      remaining<=remaining-1'b1;
    end
  end
endmodule
