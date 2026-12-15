// One tick = 8 us. rx_edge is a one-tick pulse from a synchronised,
// edge-latching comparator front end. Keep tx_enable fixed across a frame.
module field_node(
  input wire clk, rst, tx_enable, send, half_mode, rx_edge,
  input wire [7:0] labels,
  input wire [1:0] start_rank, length, probe,
  input wire signed [3:0] circulation,
  input wire [31:0] angles,
  input wire read_energy,
  output wire p, n, busy, legal,
  output reg [15:0] received,
  output reg received_valid
);
  wire signed [1:0] charge;
  wire [8:0] energy;
  wire [7:0] holonomy;
  plaquette core(labels,start_rank,length,probe,circulation,angles,
                 charge,energy,holonomy,legal);
  wire [7:0] phase=half_mode ? holonomy : {holonomy[6:0],1'b0};
  wire [15:0] word=read_energy ? {7'b0100000,energy} :
                   {{6{charge[1]}},charge,phase};
  wire valid=send && legal && !busy && tx_enable;

  function automatic [7:0] crc8(input [15:0] data);
    reg [7:0] c;
    integer i;
    begin
      c=0;
      for(i=15;i>=0;i=i-1)
        c={c[6:0],1'b0} ^ ((c[7]^data[i]) ? 8'h07 : 8'h00);
      crc8=c;
    end
  endfunction

  reg [23:0] tx_shift;
  reg [4:0] tx_left;
  reg [7:0] delay_ticks;
  reg [3:0] high_ticks;
  reg [9:0] guard;
  assign busy=delay_ticks!=0 || guard!=0;
  assign p=tx_enable && high_ticks!=0;
  assign n=tx_enable && !p;
  always @(posedge clk) begin
    if (rst || !tx_enable) begin
      tx_left<=0; delay_ticks<=0; high_ticks<=0; guard<=0; tx_shift<=0;
    end else begin
      if (guard!=0) guard<=guard-1;
      if (high_ticks!=0) high_ticks<=high_ticks-1;
      if (valid) begin
        tx_shift<={word,crc8(word)};
        tx_left<=24; high_ticks<=8; delay_ticks<=100;
      end else if (delay_ticks==1) begin
        high_ticks<=8;
        if (tx_left!=0) begin
          delay_ticks<=tx_shift[23] ? 50 : 25;
          tx_left<=tx_left-1;
          tx_shift<={tx_shift[22:0],1'b0};
        end else begin
          delay_ticks<=0; guard<=625;
        end
      end else if (delay_ticks!=0) delay_ticks<=delay_ticks-1;
    end
  end

  reg [7:0] gap;
  reg [4:0] rx_left;
  reg [22:0] rx_shift;
  wire one=gap>=40 && gap<=61;
  wire zero=gap>=19 && gap<=31;
  wire [23:0] frame={rx_shift,one};
  always @(posedge clk) begin
    received_valid<=0;
    if (rst || tx_enable) begin
      gap<=255; rx_left<=0; received<=0; rx_shift<=0;
    end else if (rx_edge) begin
      gap<=1;
      if (gap>=82 && gap<=121) rx_left<=24;
      else if ((one || zero) && rx_left!=0) begin
        rx_shift<=frame[22:0];
        rx_left<=rx_left-1;
        if (rx_left==1 && crc8(frame[23:8])==frame[7:0]) begin
          received<=frame[23:8];
          received_valid<=1;
        end
      end else rx_left<=0;
    end else if (gap!=255) gap<=gap+1;
  end
endmodule
