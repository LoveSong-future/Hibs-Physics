// Functional models only. Zero delay, implicit power, no timing checks.
module sky130_fd_sc_hd__and2_1(input A,B,output X); assign X=A&B; endmodule
module sky130_fd_sc_hd__or2_1(input A,B,output X); assign X=A|B; endmodule
module sky130_fd_sc_hd__xor2_1(input A,B,output X); assign X=A^B; endmodule
module sky130_fd_sc_hd__inv_1(input A,output Y); assign Y=~A; endmodule
module sky130_fd_sc_hd__mux2_1(input A0,A1,S,output X); assign X=S?A1:A0; endmodule
module sky130_fd_sc_hd__dfxtp_1(input CLK,D,output reg Q); always @(posedge CLK) Q<=D; endmodule
