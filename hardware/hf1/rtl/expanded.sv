// Comparison datapath. Same descriptors, but explicitly form all four links.
module expanded(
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
  wire signed [4:0] f[0:3];
  wire [8:0] square[0:3];
  wire [1:0] term[0:3];
  for(genvar i=0;i<4;i=i+1) begin: edges
    wire [1:0] offset=i-start_rank;
    assign f[i]=$signed({circulation[3],circulation})+((offset<length)?5'sd1:5'sd0);
    assign square[i]=f[i]*f[i];
    assign term[i]=(probe==labels[2*i+:2]) ? f[i]-f[(i+3)%4] : 0;
  end
  assign charge=term[0]+term[1]+term[2]+term[3];
  assign energy=square[0]+square[1]+square[2]+square[3];
  assign holonomy=angles[7:0]+angles[15:8]+angles[23:16]+angles[31:24];
endmodule
