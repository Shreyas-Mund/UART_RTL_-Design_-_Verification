`timescale 1ns/1ns

module transmitter_tb;

    localparam DATA_BITS = 8;

    reg                  clk       = 0;
    reg                  rst       = 1;
    reg                  start     = 0;
    reg                  tick      = 0;
    reg                  parity_en = 0;
    reg                  parity    = 0;
    reg  [DATA_BITS-1:0] data_in   = 0;
    reg  [DATA_BITS-1:0] rx_data;
    reg  [7:0]           patterns [0:3];

    wire                 tx;
    wire                 busy;

    integer pass_count = 0;
    integer fail_count = 0;
    integer tick_cnt   = 0;
    integer i;
    integer p;

    UART_Tx #(
        .DATA_BITS(DATA_BITS)
    ) dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .tick(tick),
        .data_in(data_in),
        .parity_en(parity_en),
        .parity(parity),
        .tx(tx),
        .busy(busy)
    );

    always #10 clk = ~clk;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tick_cnt <= 0;
            tick     <= 0;
        end else if (tick_cnt == 3) begin
            tick_cnt <= 0;
            tick     <= 1;
        end else begin
            tick_cnt <= tick_cnt + 1;
            tick     <= 0;
        end
    end

    task check;
        input cond;
        begin
            if (cond) begin
                $display("PASS");
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL");
                fail_count = fail_count + 1;
            end
        end
    endtask

    task start_tx;
        input [DATA_BITS-1:0] val;
        input                 p_en;
        input                 p_type;
        begin
            @(negedge clk);
            data_in   = val;
            parity_en = p_en;
            parity    = p_type;
            start     = 1;
            @(negedge clk);
            start     = 0;
        end
    endtask

    task send_and_check;
        input [DATA_BITS-1:0] val;
        input                 p_en;
        input                 p_type;
        reg                   ok;
        begin
            ok = 1;
            start_tx(val, p_en, p_type);

            @(posedge tick);
            @(posedge clk);
            #1;
            if (tx !== 0) ok = 0;

            for (i = 0; i < DATA_BITS; i = i + 1) begin
                @(posedge tick);
                @(posedge clk);
                #1;
                rx_data[i] = tx;
            end
            if (rx_data !== val) ok = 0;

            if (p_en) begin
                @(posedge tick);
                @(posedge clk);
                #1;
                if (dut.state !== 3'b011 || tx !== (p_type ? ~^val : ^val)) ok = 0;
            end

            @(posedge tick);
            @(posedge clk);
            #1;
            if (tx !== 1 || busy !== 0 || dut.state !== 3'b000) ok = 0;

            check(ok);
        end
    endtask

    initial begin
        $dumpfile("transmitter_tb.vcd");
        $dumpvars(0, transmitter_tb);

        patterns[0] = 8'h00;
        patterns[1] = 8'hFF;
        patterns[2] = 8'h55;
        patterns[3] = 8'hAA;

        // 1: Reset
        repeat(3) @(posedge clk);
        #1;
        check(tx === 1 && busy === 0 && dut.index === 0 && dut.data === 0 && dut.state === 3'b000);
        @(negedge clk);
        rst = 0;

        // 2: IDLE
        repeat(5) @(posedge clk);
        #1;
        check(tx === 1 && busy === 0 && dut.state === 3'b000);

        // 3: IDLE -> START
        @(negedge clk);
        data_in = 8'hA5;
        start   = 1;
        @(posedge clk);
        #1;
        check(dut.state === 3'b001 && busy === 1 && dut.data === 8'hA5);
        @(negedge clk);
        start = 0;

        // 4: Start bit
        @(posedge tick);
        @(posedge clk);
        #1;
        check(tx === 0 && dut.state === 3'b010);

        // 5: Full data
        for (i = 0; i < DATA_BITS; i = i + 1) begin
            @(posedge tick);
            @(posedge clk);
            #1;
            rx_data[i] = tx;
        end
        check(rx_data === 8'hA5);
        @(posedge tick);
        @(posedge clk);
        #1;

        // 6: Parity + STOP
        send_and_check(8'hA5, 1, 0);

        // 9: parity_en paths
        send_and_check(8'hC3, 0, 0);
        send_and_check(8'hC3, 1, 0);
        send_and_check(8'hC3, 1, 1);

        // 10: Edge patterns
        for (p = 0; p < 4; p = p + 1) begin
            send_and_check(patterns[p], 0, 0);
        end

        // 12: Back-to-back
        send_and_check(8'h12, 0, 0);
        send_and_check(8'h34, 0, 0);

        // 7: Mid-frame reset
        start_tx(8'h3C, 1, 0);
        repeat(3) @(posedge tick);
        #1;
        rst = 1;
        #1;
        check(tx === 1 && busy === 0 && dut.index === 0 && dut.data === 0 && dut.state === 3'b000);
        @(negedge clk);
        rst = 0;

        // 13: Post-reset recovery
        send_and_check(8'hB4, 1, 0);

        // 8: start ignored while busy & 11: mid-frame data_in change
        start_tx(8'h5A, 0, 0);
        @(posedge tick);
        @(posedge clk);
        #1;
        for (i = 0; i < DATA_BITS; i = i + 1) begin
            @(posedge tick);
            @(posedge clk);
            #1;
            rx_data[i] = tx;
            if (i == 3) begin
                start_tx(8'hFF, 0, 0);
            end
        end
        check(rx_data === 8'h5A && busy === 1);
        @(posedge tick);
        @(posedge clk);
        #1;

        $display("%0d PASSED, %0d FAILED", pass_count, fail_count);
        $finish;
    end

endmodule