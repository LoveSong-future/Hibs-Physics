module lattice_tb;
  logic [7:0] labels;
  logic [1:0] start_rank,length,probe;
  logic signed [3:0] circulation;
  logic [31:0] angles;
  wire signed [1:0] charge,qref;
  wire [8:0] energy,eref;
  wire [7:0] holonomy,href;
  wire legal,ok;
  plaquette dut(.*);
  expanded ref0(labels,start_rank,length,probe,circulation,angles,qref,eref,href,ok);
  integer l,i,j,k,m,t,f,u,v,qe,ee,checks,perms,total;
  integer phi[0:3];
  initial begin
    checks=0;perms=0;
    for(l=0;l<256;l=l+1) begin
      labels=l; #1;
      if (legal!==ok) $fatal(1,"validity");
      if (!legal) continue;
      perms=perms+1;
      for(i=-8;i<=7;i=i+1) for(j=0;j<4;j=j+1) for(k=0;k<4;k=k+1) begin
        circulation=i; start_rank=j; length=k; total=0;
        for(m=0;m<4;m=m+1) begin
          probe=m;qe=0;ee=0;
          for(t=0;t<4;t=t+1) phi[t]=$urandom;
          for(t=0;t<4;t=t+1) begin
            f=i+(((t+4-j)%4)<k);
            u=(l>>(2*t))&3; v=(l>>(2*((t+1)%4)))&3;
            qe=qe+f*((u==m)-(v==m)); ee=ee+f*f;
            // Arbitrary local change of phase origin must telescope.
            angles[8*t+:8]=phi[u]-phi[v]+(t==0 ? checks : 0);
          end
          #1;
          if (charge!==qe[1:0] || energy!==ee[8:0] || holonomy!==checks[7:0] ||
              {charge,energy,holonomy}!=={qref,eref,href}) $fatal(1,"plaquette");
          total=total+$signed(charge); checks=checks+1;
        end
        if (total!=0) $fatal(1,"Gauss");
      end
    end
    if (perms!=24 || checks!=24576) $fatal(1,"coverage");
    $display("PASS 24576 lattice queries, 24 site permutations, Gauss and gauge tests");
    $finish;
  end
endmodule
