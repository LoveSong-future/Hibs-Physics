// Independent experiment port, never sourced from debug_word or decoded payload.
// Four externally tagged shots: (+,0), (+,2pi), (-,0), (-,2pi).
// drop invalidates any partial group, including on a missing reference.
module null_probe(
  input wire clk, rst, drop, take,
  input wire [1:0] tag,
  input wire signed [15:0] residual,
  output reg signed [17:0] contrast,
  output reg ready, bad_order
);
  reg [1:0] expected;
  reg signed [17:0] acc;
  wire signed [17:0] y={{2{residual[15]}},residual};
  always @(posedge clk) begin
    ready<=0;
    bad_order<=0;
    if (rst || drop) begin
      expected<=0; acc<=0; contrast<=0;
    end else if (take) begin
      if (tag!=expected) begin
        expected<=0; acc<=0; bad_order<=1;
      end else begin
        expected<=expected+2'd1;
        case (tag)
          0: acc<=y;
          1,2: acc<=acc-y;
          3: begin contrast<=acc+y; ready<=1; end
        endcase
      end
    end
  end
endmodule
