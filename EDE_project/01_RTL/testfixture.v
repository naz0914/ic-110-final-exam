`timescale 1ns/10ps
`define CYCLE 10.0

module testfixture;

    reg         clk;
    reg         rst;
    reg  [9:0]  din;
    wire        busy;
    wire        valid;
    wire [11:0] Q, R, S;

    reg  [9:0]  pat_mem  [0:2399];
    reg  [11:0] gold_mem [0:59]; // 20 beats * 3 points (Q, R, S)

    integer in_idx, beat_cnt, err_cnt;

    // Instantiate EDE
    EDE u_EDE (
        .clk   (clk),
        .rst   (rst),
        .din   (din),
        .busy  (busy),
        .valid (valid),
        .Q     (Q),
        .R     (R),
        .S     (S)
    );

    // SDF Back-Annotation for Pre-sim / Post-sim
    `ifdef SDF
        initial $sdf_annotate(`SDFFILE, u_EDE);
    `endif

    // Optional FSDB Waveform Dump for Verdi (enable with +define+FSDB)
    `ifdef FSDB
        initial begin
            $fsdbDumpfile("EDE.fsdb");
            $fsdbDumpvars(0, testfixture);
        end
    `endif

    // 100 MHz Clock (Period = 10 ns)
    initial clk = 1'b0;
    always #(`CYCLE/2.0) clk = ~clk;

    // Load Test Pattern & Golden Reference
    initial begin
        $readmemh("PAT1.dat", pat_mem);
        $readmemh("GOLD1.dat", gold_mem);
    end

    // Main Stimulus
    initial begin
        rst      = 1'b1;
        din      = 10'd0;
        in_idx   = 0;
        beat_cnt = 0;
        err_cnt  = 0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst    = 1'b0;
        din    = pat_mem[0]; // Drive x(0) cleanly before first active posedge
        in_idx = 1;

        // Feed remaining 2399 samples
        while (in_idx < 2400) begin
            @(negedge clk);
            if (!busy) begin
                din    = pat_mem[in_idx];
                in_idx = in_idx + 1;
            end else begin
                din    = 10'd0;
            end
        end

        @(negedge clk);
        din = 10'd0;

        // Wait until all 20 ECG beats are output
        wait (beat_cnt == 20);
        #(`CYCLE * 5.0);

        if (err_cnt == 0) begin
            $display("---------------------------------------------------------");
            $display("Congratulations! All data have been generated successfully!");
            $display("------------------------- PASS --------------------------");
            $display("Total Simulation Time = %0t ns", $time);
            $display("---------------------------------------------------------");
        end else begin
            $display("---------------------------------------------------------");
            $display("Simulation FAILED with %0d errors!", err_cnt);
            $display("---------------------------------------------------------");
        end
        $finish;
    end

    // Output Checking (sample on negedge clk to avoid Gate-level / Post-sim race)
    always @(negedge clk) begin
        if (!rst && valid) begin
            if (Q !== gold_mem[beat_cnt*3 + 0] ||
                R !== gold_mem[beat_cnt*3 + 1] ||
                S !== gold_mem[beat_cnt*3 + 2]) begin
                $display("[FAIL] Beat %2d | Got Q=%4d R=%4d S=%4d | Exp Q=%4d R=%4d S=%4d",
                         beat_cnt, Q, R, S,
                         gold_mem[beat_cnt*3 + 0],
                         gold_mem[beat_cnt*3 + 1],
                         gold_mem[beat_cnt*3 + 2]);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] Beat %2d | Q=%3h (%4d)  R=%3h (%4d)  S=%3h (%4d)",
                         beat_cnt, Q, Q, R, R, S, S);
            end
            beat_cnt = beat_cnt + 1;
        end
    end

    // Timeout Guard
    initial begin
        #(`CYCLE * 5000);
        $display("[ERROR] Simulation Timeout! Only received %0d / 20 beats.", beat_cnt);
        $finish;
    end

endmodule
