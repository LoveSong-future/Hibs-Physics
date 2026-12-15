// Literal mapping for the no-ABC Yosys cell set. No drive-strength optimisation.
module \$_AND_ (input A,B,output Y);
  sky130_fd_sc_hd__and2_1 _TECHMAP_REPLACE_(.A(A),.B(B),.X(Y));
endmodule
module \$_OR_ (input A,B,output Y);
  sky130_fd_sc_hd__or2_1 _TECHMAP_REPLACE_(.A(A),.B(B),.X(Y));
endmodule
module \$_XOR_ (input A,B,output Y);
  sky130_fd_sc_hd__xor2_1 _TECHMAP_REPLACE_(.A(A),.B(B),.X(Y));
endmodule
module \$_NOT_ (input A,output Y);
  sky130_fd_sc_hd__inv_1 _TECHMAP_REPLACE_(.A(A),.Y(Y));
endmodule
module \$_MUX_ (input A,B,S,output Y);
  sky130_fd_sc_hd__mux2_1 _TECHMAP_REPLACE_(.A0(A),.A1(B),.S(S),.X(Y));
endmodule
module \$_DFF_P_ (input C,D,output Q);
  sky130_fd_sc_hd__dfxtp_1 _TECHMAP_REPLACE_(.D(D),.CLK(C),.Q(Q));
endmodule
