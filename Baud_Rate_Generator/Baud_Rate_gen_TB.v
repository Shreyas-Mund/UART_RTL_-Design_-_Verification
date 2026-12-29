//In TBs inputs become reg (we store the inputs)
//Outputs become wire (the output changes as the input changes thus driven simultenously)
`timescale 1ns/1ns

module baud_rate_gen_TB;

//TestBench Signals and Parameters
    localparam CLK_FREQ    = 3200,
               BAUD_RATE   = 100,
               RX_OVERSAMP = 16;

    localparam TX_RATE = CLK_FREQ / BAUD_RATE,                 // 32 cycles
               RX_RATE = CLK_FREQ / (BAUD_RATE * RX_OVERSAMP); // 2 cycles

    reg  clk;
    reg  rst;

    wire Rx_en;
    wire Tx_en;

    integer pass_count = 0, fail_count = 0;

//Instantiate the Device Under Test(DUT)
baud_rate_gen #(
    .CLK_FREQ(CLK_FREQ),
    .BAUD_RATE(BAUD_RATE),
    .RX_OVERSAMP(RX_OVERSAMP)
) dut (
    .clk(clk),
    .rst(rst),
    .Rx_en(Rx_en),
    .Tx_en(Tx_en)
);

//Clock Generation as per frequency 
initial begin
    clk = 0;
    forever #10 clk = ~clk; // 20ns period
end

//Dumpfile and vcd file
initial begin
    $dumpfile("baud_rate_gen_tb.vcd");
    $dumpvars(0, baud_rate_gen_TB);
end

//Main Testing and Checking
integer tx_cycles, rx_cycles;

initial begin
    //1.RESET CHECK
    rst = 1;
    repeat(3) @(posedge clk);
    #1; // small delay after posedge to sample settled outputs
    if (Tx_en === 1'b0 && Rx_en === 1'b0) begin
        $display("PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("FAIL");
        fail_count = fail_count + 1;
    end
    @(negedge clk);
    rst = 0;

    //2.Measure spacing between Tx_en pulses
    @(posedge Tx_en);
    tx_cycles = 0;
    @(posedge clk); #1;
    while (Tx_en !== 1'b1) begin
        @(posedge clk);#1;
        tx_cycles = tx_cycles + 1;
    end
    tx_cycles = tx_cycles + 1;
    if (tx_cycles == TX_RATE) begin
        $display("PASS, spacing=%d", tx_cycles);
        pass_count = pass_count + 1;
    end else begin
        $display("FAIL, spacing=%d", tx_cycles);
        fail_count = fail_count + 1;
    end

    //3.Measure spacing between Rx_en pulses
    @(posedge Rx_en);
    rx_cycles = 0;
    @(posedge clk); #1;
    while (Rx_en !== 1'b1) begin
        @(posedge clk);#1;
        rx_cycles = rx_cycles + 1;
    end
    rx_cycles = rx_cycles + 1;
    if (rx_cycles == RX_RATE) begin
        $display("PASS, spacing=%d", rx_cycles);
        pass_count = pass_count + 1;
    end else begin
        $display("FAIL, spacing=%d", rx_cycles);
        fail_count = fail_count + 1;
    end

    //4.Midway Reset
    repeat(3) @(posedge clk);
    @(negedge clk);
    rst = 1;
    #1;
    if (Tx_en === 1'b0 && Rx_en === 1'b0) begin
        $display("Midway Pass");
        pass_count = pass_count + 1;
    end else begin
        $display("Midway Fail");
        fail_count = fail_count + 1;
    end
    @(negedge clk);
    rst = 1'b0;

    $display(" %0d Passed, %0d Failed", pass_count, fail_count);
    $finish;
end

endmodule