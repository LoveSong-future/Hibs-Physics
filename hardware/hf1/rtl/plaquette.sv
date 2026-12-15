// Oriented 4-cycle. Each 2-bit field of labels maps a cyclic rank to a site.
// A circulation c plus one directed unit path of length 0..3.
// The phase supplied on each oriented edge is lifted to Z/256 (4pi).
module plaquette(
  input wire [7:0] labels,
  input wire [1:0] start_rank, length, probe,
  input wire signed [3:0] circulation,
  input wire [31:0] angles,
  output wire signed [1:0] charge,
  output wire [8:0] energy,
  output wire [7:0] holonomy,
  output wire legal
);
  wire [1:0] a=labels[1:0], b=labels[3:2], c=labels[5:4], d=labels[7:6];
  assign legal=(a!=b && a!=c && a!=d && b!=c && b!=d && c!=d);
  wire [1:0] finish=start_rank+length;
  wire [1:0] src=labels[2*start_rank+:2], dst=labels[2*finish+:2];
  assign charge={1'b0,probe==src}-{1'b0,probe==dst};
  // Sum of squares: 4c^2 + length*(2c+1). No material coordinates.
  wire signed [8:0] f={{5{circulation[3]}},circulation};
  wire signed [8:0] delta=(f<<<1)+9'sd1;
  wire signed [8:0] square=circulation*circulation;
  assign energy=(square<<2)+(length[0]?delta:9'd0)+(length[1]?(delta<<1):9'd0);
  assign holonomy=angles[7:0]+angles[15:8]+angles[23:16]+angles[31:24];
endmodule
