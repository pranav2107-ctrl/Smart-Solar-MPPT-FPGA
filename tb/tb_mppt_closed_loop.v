`timescale 1ns / 1ps
// Closed-loop test of the P&O controller.
// mppt_po drives panel_model (a panel whose single maximum power point is at duty = 140, P = 150000).
// Starting from duty = 128 the controller must climb to the peak and then keep hunting
// around it (139 <-> 141 through 140) without drifting away.
module tb_mppt_closed_loop;

    localparam STROBE_EVERY = 20;       // clocks between sample strobes (scaled down)
    localparam SETTLE       = 60;       // strobes allowed for the climb
    localparam TOTAL        = 300;      // strobes simulated

    reg        clk, reset_n, strobe;
    wire [7:0] duty;
    wire [9:0] V, I;

    integer errors, cyc, n, saw_140, seen_139, seen_141;
    reg [19:0] p, pmax;

    mppt_po dut
    (
        .clk(clk), .reset_n(reset_n), .sample_strobe(strobe),
        .V_in(V), .I_in(I), .duty(duty)
    );

    panel_model plant
    (
        .clk(clk), .reset_n(reset_n), .duty_in(duty), .V_out(V), .I_out(I)
    );

    always #10 clk = ~clk;              // 50 MHz

    always @(posedge clk) begin
        if (!reset_n) begin
            cyc    <= 0;
            strobe <= 0;
        end
        else begin
            if (cyc == STROBE_EVERY - 1) cyc <= 0; else cyc <= cyc + 1;
            strobe <= (cyc == STROBE_EVERY - 1);
        end
    end

    // evaluate on every sample strobe (the controller uses the same strobe)
    always @(posedge clk) begin
        if (strobe) begin
            n = n + 1;
            p = V * I;
            if (p > pmax) pmax = p;
            if (duty > 250 || duty < 5) begin
                errors = errors + 1;
                $display("FAIL: duty %0d outside the 5..250 limits", duty);
            end
            if (duty == 140) saw_140 = saw_140 + 1;
            if (n > SETTLE) begin
                if (duty < 139 || duty > 141) begin
                    errors = errors + 1;
                    $display("FAIL: strobe %0d: duty %0d left the 139..141 band around the peak", n, duty);
                end
                if (duty == 139) seen_139 = seen_139 + 1;
                if (duty == 141) seen_141 = seen_141 + 1;
            end
        end
    end

    initial begin
        $dumpfile("tb_mppt_closed_loop.vcd");
        $dumpvars(0, tb_mppt_closed_loop);
    end

    initial begin
        errors = 0; n = 0; saw_140 = 0; seen_139 = 0; seen_141 = 0; pmax = 0; p = 0;
        clk = 0; reset_n = 0; strobe = 0;
        repeat (5) @(posedge clk);
        #1 if (duty !== 8'd128) begin
            errors = errors + 1;
            $display("FAIL: duty after reset is %0d, expected 128", duty);
        end
        reset_n = 1;

        while (n < TOTAL) @(posedge clk);

        if (pmax != 20'd150000) begin
            errors = errors + 1;
            $display("FAIL: maximum power reached is %0d, expected 150000", pmax);
        end
        if (saw_140 == 0 || seen_139 == 0 || seen_141 == 0) begin
            errors = errors + 1;
            $display("FAIL: controller did not hunt across 139, 140 and 141 (%0d %0d %0d)", seen_139, saw_140, seen_141);
        end

        if (errors == 0) $display("tb_mppt_closed_loop: PASS (climbed from 128 to the peak and held 139..141, max power %0d)", pmax);
        else             $display("tb_mppt_closed_loop: FAIL (%0d errors)", errors);
        $finish;
    end

endmodule
