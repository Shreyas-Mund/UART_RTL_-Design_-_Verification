module UART_Tx #(
    parameter DATA_BITS = 8
)(
    input  wire                 clk,
    input  wire                 start,
    input  wire                 rst,
    input  wire                 tick,
    input  wire [DATA_BITS-1:0] data_in,
    input  wire                 parity_en,
    input  wire                 parity,

    output reg                  tx,
    output reg                busy
);

reg [DATA_BITS-1:0]         data;
reg [$clog2(DATA_BITS)-1:0] index;
reg [2:0] state;

localparam   IDLE =3'b000,
             START=3'b001,
             DATA=3'b010,
             PARITY=3'b011,
             STOP=3'b100;

always @(posedge clk or posedge rst) begin
  if(rst) begin
    data<=0;
    busy<=0;
    tx<=1;
    index<=0;
    state<=IDLE;
  end

  else begin
    case(state)
        IDLE: begin
          index<=0;
          tx<=1;
          busy<=0;

          if(start) begin
            state<=START;
            busy<=1;
            data<=data_in;
          end
        end

        START: begin
          if(tick) begin
            tx<=0;
            state<=DATA;
          end
        end

        DATA: begin
          if(tick) begin
            tx<=data[index];
            if(index==DATA_BITS-1) begin 
                state<=parity_en?PARITY:STOP; 
                index<=0;
                end
            else index<=index+1;
          end
        end

        PARITY: begin
          if (tick) begin
            tx    <= (parity == 0) ? ^data : ~^data;
            state <= STOP;
          end
        end

        STOP:begin
          if(tick) begin
            tx<=1;
            busy<=0;
            state<=IDLE;
          end
        end

        default: state<=IDLE;
    endcase
  end
end




endmodule