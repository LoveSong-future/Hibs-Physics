// GSC1 half-duplex baseband. 1 ms per bit, MSB first, positive IQ rotation.
// TICKS=12000 at 12 MHz. Smaller integer TICKS is for accelerated simulation.
module gsc #(parameter integer TICKS=12000)(
    input wire clk,reset_n,cs_n,sck,mosi,rx_i,rx_q,
    output wire miso,
    output reg tx_i,tx_q,tx_en,
    output reg pending
);
    reg [2:0] init=0,cs,sk;
    reg [1:0] di,iq1,iq2,prev;
    always @(posedge clk) init<={init[1:0],reset_n};
    reg [519:0] spi;
    reg [511:0] data;
    reg [9:0] length;
    reg [8:0] idx;
    reg [13:0] tick,phase;
    reg [1:0] band;
    reg tx,rx,fault,had_data;
    reg [7:0] edges;
    wire [7:0] cmd=spi[519:512];
    wire [7:0] status={tx,rx,pending,fault,2'b0,band};
    wire [5:0] low_tone={band,3'b0};
    wire [14:0] advanced={1'b0,phase}+low_tone+(data[511]?15'd4:15'd0);
    wire [7:0] lo={low_tone,2'b00};
    wire high_bit=edges>lo+8;
    wire good=(edges>=lo-2 && edges<=lo+2) ||
              (edges>=lo+14 && edges<=lo+18);
    wire next_state=(iq2=={!prev[0],prev[1]}); // 00,10,11,01,00
    wire start_cs=cs[2:1]==2'b10, end_cs=cs[2:1]==2'b01;
    wire valid_band=cmd[1:0]!=0;
    assign miso=!cs[1] && spi[519];
    // Register all outputs so comparator carry-chain glitches never reach the pins.
    always @(posedge clk) begin
        tx_en<=init[2] && tx;
        tx_i<=init[2] && tx && phase<TICKS/2;
        tx_q<=init[2] && tx && phase>=TICKS/4 && phase<3*TICKS/4;
    end
    always @(posedge clk) begin
        if(!init[2]) begin
            cs<=7; sk<=0; di<=0; iq1<=0; iq2<=0; prev<=0;
            spi<=0; data<=0; length<=0; idx<=0; tick<=0; phase<=0;
            band<=1; tx<=0; rx<=0; pending<=0; fault<=0; edges<=0; had_data<=0;
        end else begin
            cs<={cs[1:0],cs_n}; sk<={sk[1:0],sck}; di<={di[0],mosi};
            iq1<={rx_i,rx_q}; iq2<=iq1; prev<=iq2;
            if(start_cs) begin
                spi<={status,pending ? data : 512'b0}; length<=0; had_data<=pending;
            end else if(!cs[1] && sk[2:1]==2'b01) begin
                spi<={spi[518:0],di[1]};
                if(length!=1023) length<=length+1'b1;
            end
            if(tx) begin
                phase<=advanced>=TICKS ? advanced-TICKS : advanced;
                if(tick==TICKS-1) begin
                    tick<=0; phase<=0; idx<=idx+1'b1;
                    data<={data[510:0],1'b0};
                    if(idx==511) tx<=0;
                end else tick<=tick+1'b1;
            end else if(rx) begin
                if(iq2!=prev && !next_state) begin
                    rx<=0; fault<=1;
                end else if(tick==TICKS-1) begin
                    tick<=0; edges<=0;
                    if(!good) begin rx<=0; fault<=1; end
                    else begin
                        data<={data[510:0],high_bit}; idx<=idx+1'b1;
                        if(idx==511) begin rx<=0; pending<=1; end
                    end
                end else begin
                    tick<=tick+1'b1;
                    if(iq2!=prev && edges!=255) edges<=edges+1'b1;
                end
            end else if(!pending && prev==0 && iq2==2'b10) begin
                rx<=1; tick<=1; idx<=0; edges<=1;
            end
            if(end_cs) begin
                if(length!=520) fault<=1;
                else if(cmd==8'h30) begin
                    if(had_data) pending<=0;
                end else if(cmd!=0) begin
                    if(tx || rx || pending || !valid_band) fault<=1;
                    else if(cmd[7:2]==6'h04 || cmd[7:2]==6'h08) begin
                        band<=cmd[1:0]; fault<=0; rx<=0;
                        if(cmd[7:2]==6'h04) begin
                            tx<=1; data<=spi[511:0]; phase<=0; tick<=0; idx<=0;
                        end
                    end else fault<=1;
                end
            end
        end
    end
endmodule
