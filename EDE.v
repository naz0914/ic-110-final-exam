`timescale 1ns/10ps
// =============================================================================
// File Name   : EDE.v
// Module Name : ECG Detection Engine (EDE)
// Description : ASIC for real-time ECG feature extraction (Q, R, S points)
// Architecture: Fully Pipelined, Bit-Exact Fixed-Point, Ping-Pong Buffer,
//               Symmetric Folding Multiplier-less Shift-Add FIR
// =============================================================================

module EDE(
    input  wire        clk,
    input  wire        rst,
    input  wire  [9:0] din,
    output wire        busy,
    output reg         valid,
    output reg  [11:0] Q,
    output reg  [11:0] R,
    output reg  [11:0] S
);

    // =========================================================================
    // 1. System Main Counter & Busy Control
    // =========================================================================
    reg [11:0] clk_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst)
            clk_cnt <= 12'd0;
        else if (clk_cnt < 12'd2500)
            clk_cnt <= clk_cnt + 12'd1;
    end

    // Receive 2400 samples (0~2399); raise busy afterwards
    assign busy = (clk_cnt >= 12'd2400) ? 1'b1 : 1'b0;

    // =========================================================================
    // 2. Stage 1: 16-tap Moving Average Shift Register
    // =========================================================================
    reg [9:0] SR_X [0:15];
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 16; i = i + 1) begin
                SR_X[i] <= 10'd0;
            end
        end
        else if (clk_cnt == 12'd0) begin
            // First sample x(0): fill all 16 taps for left boundary condition
            for (i = 0; i < 16; i = i + 1) begin
                SR_X[i] <= din;
            end
        end
        else if (clk_cnt <= 12'd2399) begin
            SR_X[0] <= din;
            for (i = 1; i < 16; i = i + 1) begin
                SR_X[i] <= SR_X[i-1];
            end
        end
    end

    // =========================================================================
    // 3. Bit-Exact MV(n) & Remove DC-Bias (Scaled by 16 -> Zero Truncation)
    // =========================================================================
    wire [13:0] sum16 = SR_X[0]  + SR_X[1]  + SR_X[2]  + SR_X[3]  +
                        SR_X[4]  + SR_X[5]  + SR_X[6]  + SR_X[7]  +
                        SR_X[8]  + SR_X[9]  + SR_X[10] + SR_X[11] +
                        SR_X[12] + SR_X[13] + SR_X[14] + SR_X[15];

    // Del_DC_scaled(n) = 16 * (x(n) - MV(n)) = (x(n) << 4) - sum16
    // Preserves all 4 fractional bits of MV(n); range [-16368, +16368] fits signed [15:0]
    wire signed [15:0] Del_DC_comb =
        $signed({2'b00, SR_X[0], 4'b0000}) - $signed({2'b00, sum16});

    // =========================================================================
    // 4. Stage 2: 15-tap Windowing FIR Filter Shift Register
    // =========================================================================
    reg signed [15:0] SR_D [0:14];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 15; i = i + 1) begin
                SR_D[i] <= 16'sd0;
            end
        end
        else if (clk_cnt == 12'd1) begin
            // First Del_DC(0): fill all 15 taps for FIR left boundary condition
            for (i = 0; i < 15; i = i + 1) begin
                SR_D[i] <= Del_DC_comb;
            end
        end
        else if (clk_cnt <= 12'd2400) begin
            SR_D[0] <= Del_DC_comb;
            for (i = 1; i < 15; i = i + 1) begin
                SR_D[i] <= SR_D[i-1];
            end
        end
        else if (clk_cnt <= 12'd2408) begin
            // Right boundary padding: replicate last Del_DC(2399)
            SR_D[0] <= SR_D[0];
            for (i = 1; i < 15; i = i + 1) begin
                SR_D[i] <= SR_D[i-1];
            end
        end
    end

    // =========================================================================
    // 5. Symmetric Folding Multiplier-less Shift-Add Tree for WF(n)
    // =========================================================================
    wire signed [21:0] s0  = SR_D[0];
    wire signed [21:0] s1  = SR_D[1];
    wire signed [21:0] s2  = SR_D[2];
    wire signed [21:0] s3  = SR_D[3];
    wire signed [21:0] s4  = SR_D[4];
    wire signed [21:0] s5  = SR_D[5];
    wire signed [21:0] s6  = SR_D[6];
    wire signed [21:0] s7  = SR_D[7];
    wire signed [21:0] s8  = SR_D[8];
    wire signed [21:0] s9  = SR_D[9];
    wire signed [21:0] s10 = SR_D[10];
    wire signed [21:0] s11 = SR_D[11];
    wire signed [21:0] s12 = SR_D[12];
    wire signed [21:0] s13 = SR_D[13];
    wire signed [21:0] s14 = SR_D[14];

    wire signed [21:0] p1 = s0 + s14;
    wire signed [21:0] p2 = s1 + s13;
    wire signed [21:0] p3 = s2 + s12;
    wire signed [21:0] p4 = s3 + s11;
    wire signed [21:0] p5 = s4 + s10;
    wire signed [21:0] p6 = s5 + s9;
    wire signed [21:0] p7 = s6 + s8;

    // C[0:14] = [1, 2, 3, 4, 5, 6, 7, 8, 7, 6, 5, 4, 3, 2, 1]
    // Omit /64 (>0 constant) for bit-exact extrema comparison; range [-1047552, +1047552]
    wire signed [21:0] WF_comb =
          p1
        + (p2 <<< 1)
        + (p3 + (p3 <<< 1))
        + (p4 <<< 2)
        + (p5 + (p5 <<< 2))
        + ((p6 <<< 1) + (p6 <<< 2))
        + ((p7 <<< 3) - p7)
        + (s7 <<< 3);

    // =========================================================================
    // 6. Ping-Pong Buffer Write & On-the-Fly R-Peak Tracking
    // =========================================================================
    // Valid WF(0)~WF(2399) appear during clk_cnt = 9..2408
    wire wf_valid = (clk_cnt >= 12'd9 && clk_cnt <= 12'd2408);

    reg [6:0] buf_id;   // 0~119 relative index within beat
    reg [4:0] beat_id;  // 0~19 beat index

    reg signed [21:0] bank0 [0:119];
    reg signed [21:0] bank1 [0:119];
    wire bank_sel = beat_id[0];

    reg signed [21:0] R_val_wr;
    reg [6:0]         R_idx_wr;
    reg               search_req;
    reg [4:0]         search_beat_id;
    reg               search_bank_sel;
    reg [6:0]         search_R_idx;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            buf_id          <= 7'd0;
            beat_id         <= 5'd0;
            R_val_wr        <= 22'sd0;
            R_idx_wr        <= 7'd0;
            search_req      <= 1'b0;
            search_beat_id  <= 5'd0;
            search_bank_sel <= 1'b0;
            search_R_idx    <= 7'd0;
        end
        else if (wf_valid) begin
            if (bank_sel == 1'b0) bank0[buf_id] <= WF_comb;
            else                  bank1[buf_id] <= WF_comb;

            if (buf_id == 7'd0) begin
                R_val_wr <= WF_comb;
                R_idx_wr <= 7'd0;
            end
            else if (WF_comb > R_val_wr) begin
                R_val_wr <= WF_comb;
                R_idx_wr <= buf_id;
            end

            if (buf_id == 7'd119) begin
                buf_id          <= 7'd0;
                beat_id         <= beat_id + 5'd1;
                search_req      <= 1'b1;
                search_beat_id  <= beat_id;
                search_bank_sel <= bank_sel;
                search_R_idx    <= (WF_comb > R_val_wr) ? 7'd119 : R_idx_wr;
            end
            else begin
                buf_id     <= buf_id + 7'd1;
                search_req <= 1'b0;
            end
        end
        else begin
            search_req <= 1'b0;
        end
    end

    // =========================================================================
    // 7. Q & S Feature Search FSM (Latency Hidden Behind Next Beat Input)
    // =========================================================================
    localparam IDLE     = 2'd0;
    localparam SEARCH_Q = 2'd1;
    localparam SEARCH_S = 2'd2;
    localparam DONE     = 2'd3;

    reg [1:0] state;
    reg [6:0] q_ptr, s_ptr;
    reg [6:0] final_q, final_s, R_idx_latched;
    reg [4:0] beat_id_latched;
    reg       bank_sel_latched;

    // Clamped indices prevent out-of-bounds reads (X-propagation in Gate-level sim)
    wire [6:0] q_prev_idx = (q_ptr == 7'd0)   ? 7'd0   : (q_ptr - 7'd1);
    wire [6:0] s_next_idx = (s_ptr == 7'd119) ? 7'd119 : (s_ptr + 7'd1);

    wire signed [21:0] val_q      = (bank_sel_latched == 1'b0) ? bank0[q_ptr]      : bank1[q_ptr];
    wire signed [21:0] val_q_prev = (bank_sel_latched == 1'b0) ? bank0[q_prev_idx] : bank1[q_prev_idx];
    wire signed [21:0] val_s      = (bank_sel_latched == 1'b0) ? bank0[s_ptr]      : bank1[s_ptr];
    wire signed [21:0] val_s_next = (bank_sel_latched == 1'b0) ? bank0[s_next_idx] : bank1[s_next_idx];

    // beat_id * 120 = (beat_id << 7) - (beat_id << 3)
    wire [11:0] beat_base = {beat_id_latched, 7'd0} - {4'd0, beat_id_latched, 3'd0};

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state            <= IDLE;
            valid            <= 1'b0;
            Q                <= 12'd0;
            R                <= 12'd0;
            S                <= 12'd0;
            q_ptr            <= 7'd0;
            s_ptr            <= 7'd0;
            final_q          <= 7'd0;
            final_s          <= 7'd0;
            R_idx_latched    <= 7'd0;
            beat_id_latched  <= 5'd0;
            bank_sel_latched <= 1'b0;
        end
        else begin
            case (state)
                IDLE: begin
                    valid <= 1'b0;
                    if (search_req) begin
                        beat_id_latched  <= search_beat_id;
                        bank_sel_latched <= search_bank_sel;
                        R_idx_latched    <= search_R_idx;

                        if (search_R_idx == 7'd0) begin
                            final_q <= 7'd0;
                            s_ptr   <= 7'd1;
                            state   <= SEARCH_S;
                        end
                        else begin
                            q_ptr <= search_R_idx - 7'd1;
                            state <= SEARCH_Q;
                        end
                    end
                end

                SEARCH_Q: begin
                    // Stop on >= so tie-breaking always selects the point closest to R
                    if (q_ptr == 7'd0 || val_q_prev >= val_q) begin
                        final_q <= q_ptr;
                        if (R_idx_latched == 7'd119) begin
                            final_s <= 7'd119;
                            state   <= DONE;
                        end
                        else begin
                            s_ptr <= R_idx_latched + 7'd1;
                            state <= SEARCH_S;
                        end
                    end
                    else begin
                        q_ptr <= q_ptr - 7'd1;
                    end
                end

                SEARCH_S: begin
                    if (s_ptr == 7'd119 || val_s_next >= val_s) begin
                        final_s <= s_ptr;
                        state   <= DONE;
                    end
                    else begin
                        s_ptr <= s_ptr + 7'd1;
                    end
                end

                DONE: begin
                    valid <= 1'b1;
                    Q     <= beat_base + {5'd0, final_q};
                    R     <= beat_base + {5'd0, R_idx_latched};
                    S     <= beat_base + {5'd0, final_s};
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule
