module equivalence(
  input wire [7:0] labels,
  input wire [1:0] start_rank,length,probe,
  input wire signed [3:0] circulation,
  input wire [31:0] angles,
  output wire mismatch
);
  wire signed [1:0] q1,q2;
  wire [8:0] e1,e2;
  wire [7:0] h1,h2;
  wire ok1,ok2;
  plaquette a(labels,start_rank,length,probe,circulation,angles,q1,e1,h1,ok1);
  expanded b(labels,start_rank,length,probe,circulation,angles,q2,e2,h2,ok2);
  assign mismatch=(ok1!=ok2) || (ok1 && ({q1,e1,h1}!={q2,e2,h2}));
endmodule
