module baud_rate_gen(
    input clk,  //50 MHz CLk
    input rst,  //to reset to 00

    output Rx_en,   
    output Tx_en
);

parameter CLK_FREQ=50000000,
          BAUD_RATE=115200,
          RX_OVERSAMP=16;

localparam TX_RATE = (CLK_FREQ/BAUD_RATE),
          RX_RATE = (CLK_FREQ/(BAUD_RATE*RX_OVERSAMP)) ;

reg [$clog2(TX_RATE)-1:0] cnt_tx = 0;   
reg [$clog2(RX_RATE)-1:0] cnt_rx = 0;   

always @(posedge clk or posedge rst) begin

if(rst) begin
  cnt_tx<=0;
end
else begin
  if(cnt_tx==TX_RATE-1) begin 
    cnt_tx<=0;
  end
  else begin
    cnt_tx<=cnt_tx+1;
    end
  end
end

always @(posedge clk or posedge rst) begin

if(rst) begin
  cnt_rx<=0;
end
else begin
  if(cnt_rx==RX_RATE-1) begin 
    cnt_rx<=0;
  end
  else begin
    cnt_rx<=cnt_rx+1;
    end
  end
end

assign Tx_en=(cnt_tx==TX_RATE-1)?1:0;
assign Rx_en=(cnt_rx==RX_RATE-1)?1:0;


endmodule