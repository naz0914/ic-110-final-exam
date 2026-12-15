// =============================================================================
// File Name   : EDE.v
// Module Name : ECG Detection Engine (EDE)
// Description : ASIC for real-time ECG feature extraction (Q, R, S points)
// Architecture: Fully Pipelined, Ping-Pong Buffer, Multiplier-less Shift-Add FIR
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
    // 1. 系統主計數器與 Busy 控制
    // =========================================================================
    reg [11:0] clk_cnt;
    
    always @(posedge clk or posedge rst) begin
        if (rst) 
            clk_cnt <= 12'd0;
        else if (clk_cnt < 12'd2500) // 預留足夠的 Cycle 處理最後一組資料
            clk_cnt <= clk_cnt + 12'd1;
    end

    // 接收 2400 筆資料 (0~2399)。當收滿後拉高 busy，停止接收
    assign busy = (clk_cnt >= 12'd2400) ? 1'b1 : 1'b0;

    // =========================================================================
    // 2. 第一級：16-tap Moving Average (MA) 移位暫存器
    // =========================================================================
    reg [9:0] SR_X [0:15];
    integer i;

    always @(posedge clk) begin
        if (clk_cnt == 12'd0) begin
            // 系統啟動第一筆資料 x(0)，瞬間填滿 16 個暫存器 (解決邊界條件)
            for (i = 0; i < 16; i = i + 1) begin
                SR_X[i] <= din;
            end
        end 
        else if (clk_cnt <= 12'd2399) begin
            // 正常管線推動
            SR_X[0] <= din;
            for (i = 1; i < 16; i = i + 1) begin
                SR_X[i] <= SR_X[i-1];
            end
        end
    end

    // =========================================================================
    // 3. 組合邏輯計算 MV(n) 與 Remove DC-Bias
    // =========================================================================
    wire [13:0] sum16 = SR_X[0]  + SR_X[1]  + SR_X[2]  + SR_X[3]  +
                        SR_X[4]  + SR_X[5]  + SR_X[6]  + SR_X[7]  +
                        SR_X[8]  + SR_X[9]  + SR_X[10] + SR_X[11] +
                        SR_X[12] + SR_X[13] + SR_X[14] + SR_X[15];

    // Del_DC(n) = x(n) - MV(n)
    // 擴充為帶符號數，避免相減時的 Underflow，精準保留負數
    wire signed [15:0] Del_DC_comb = $signed({1'b0, SR_X[0]}) - $signed({1'b0, sum16[13:4]});

    // =========================================================================
    // 4. 第二級：15-tap Windowing FIR Filter 移位暫存器
    // =========================================================================
    reg signed [15:0] SR_D [0:14];

    always @(posedge clk) begin
        if (clk_cnt == 12'd1) begin
            // 當算出第一筆 Del_DC(0) 時，瞬間填滿 15 個暫存器 (解決 FIR 左邊界條件)
            for (i = 0; i < 15; i = i + 1) begin
                SR_D[i] <= Del_DC_comb;
            end
        end
        else if (clk_cnt <= 12'd2400) begin
            // 正常管線推動
            SR_D[0] <= Del_DC_comb;
            for (i = 1; i < 15; i = i + 1) begin
                SR_D[i] <= SR_D[i-1];
            end
        end
        else if (clk_cnt <= 12'd2408) begin
            // 超過 2400 後的 FIR 右邊界填補：用最後一筆 Del_DC(2399) 持續輸入
            SR_D[0] <= SR_D[0];
            for (i = 1; i < 15; i = i + 1) begin
                SR_D[i] <= SR_D[i-1];
            end
        end
    end

    // =========================================================================
    // 5. 無乘法器移位加法樹 (Shift-Add Tree) 計算 WF(n)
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

    // C[0:14] = [1, 2, 3, 4, 5, 6, 7, 8, 7, 6, 5, 4, 3, 2, 1]
    // 採用極值代換，省略除以 64，完全無損保留小數精度用於比對
    wire signed [21:0] WF_comb = 
          (s0) + (s14)
        + (s1 <<< 1) + (s13 <<< 1)
        + (s2 + (s2 <<< 1)) + (s12 + (s12 <<< 1))
        + (s3 <<< 2) + (s11 <<< 2)
        + (s4 + (s4 <<< 2)) + (s10 + (s10 <<< 2))
        + ((s5 <<< 1) + (s5 <<< 2)) + ((s9 <<< 1) + (s9 <<< 2))
        + ((s6 <<< 3) - s6) + ((s8 <<< 3) - s8)
        + (s7 <<< 3);

    // =========================================================================
    // 6. Ping-Pong Buffer 寫入與 R 點即時追蹤
    // =========================================================================
    // WF 資料自 cycle 9 開始有效，到 cycle 2408 結束 (共 2400 筆)
    wire wf_valid = (clk_cnt >= 12'd9 && clk_cnt <= 12'd2408);
    
    reg [6:0] buf_id;   // 0~119，表示每個 Beat 內的相對位置
    reg [4:0] beat_id;  // 0~19，表示目前是第幾個 Beat

    // 雙緩衝區 (Ping-Pong Buffer)
    reg signed [21:0] bank0 [0:119];
    reg signed [21:0] bank1 [0:119];
    wire bank_sel = beat_id[0]; // 偶數 Beat 存 Bank0，奇數 Beat 存 Bank1

    reg signed [21:0] R_val_wr;
    reg [6:0]         R_idx_wr;
    reg               search_req;
    reg [4:0]         search_beat_id;
    reg               search_bank_sel;
    reg [6:0]         search_R_idx;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            buf_id <= 7'd0;
            beat_id <= 5'd0;
            search_req <= 1'b0;
        end 
        else if (wf_valid) begin
            // 寫入緩衝區
            if (bank_sel == 1'b0) bank0[buf_id] <= WF_comb;
            else                  bank1[buf_id] <= WF_comb;

            // 即時追蹤 R 點 (Global Max)
            if (buf_id == 7'd0) begin
                R_val_wr <= WF_comb;
                R_idx_wr <= 7'd0;
            end 
            else if (WF_comb > R_val_wr) begin
                R_val_wr <= WF_comb;
                R_idx_wr <= buf_id;
            end

            // 當 Beat 收滿 120 點時，推進計數並觸發搜尋
            if (buf_id == 7'd119) begin
                buf_id <= 7'd0;
                beat_id <= beat_id + 5'd1;
                search_req <= 1'b1; // 發出 1 cycle 脈衝喚醒搜尋狀態機
                search_beat_id <= beat_id;
                search_bank_sel <= bank_sel;
                search_R_idx <= (WF_comb > R_val_wr) ? 7'd119 : R_idx_wr;
            end 
            else begin
                buf_id <= buf_id + 7'd1;
                search_req <= 1'b0;
            end
        end 
        else begin
            search_req <= 1'b0;
        end
    end

    // =========================================================================
    // 7. Q, S 特徵點搜尋狀態機 (完全隱藏於資料輸入時間內)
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

    // 動態讀取當前鎖定的 Bank 資料
    wire signed [21:0] val_q      = (bank_sel_latched == 1'b0) ? bank0[q_ptr]   : bank1[q_ptr];
    wire signed [21:0] val_q_prev = (bank_sel_latched == 1'b0) ? bank0[q_ptr-1] : bank1[q_ptr-1];
    wire signed [21:0] val_s      = (bank_sel_latched == 1'b0) ? bank0[s_ptr]   : bank1[s_ptr];
    wire signed [21:0] val_s_next = (bank_sel_latched == 1'b0) ? bank0[s_ptr+1] : bank1[s_ptr+1];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            valid <= 1'b0;
            Q <= 12'd0; R <= 12'd0; S <= 12'd0;
        end 
        else begin
            case (state)
                IDLE: begin
                    valid <= 1'b0;
                    if (search_req) begin
                        beat_id_latched  <= search_beat_id;
                        bank_sel_latched <= search_bank_sel;
                        R_idx_latched    <= search_R_idx;
                        
                        // 處理 R 在邊界的防呆保護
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
                    // 尋找 Local Min。若平坦則依靠 >= 停止，完美對應「距離 R 最近」規格
                    if (q_ptr == 7'd0 || val_q_prev >= val_q) begin
                        final_q <= q_ptr;
                        if (R_idx_latched == 7'd119) begin
                            final_s <= 7'd119;
                            state <= DONE;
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
                    // 往右尋找 Local Min
                    if (s_ptr == 7'd119 || val_s_next >= val_s) begin
                        final_s <= s_ptr;
                        state   <= DONE;
                    end 
                    else begin
                        s_ptr <= s_ptr + 7'd1;
                    end
                end

                DONE: begin
                    // 輸出資料，並產生 1 cycle 的 valid
                    valid <= 1'b1;
                    // 將相對座標 (0~119) 轉換為絕對座標 (0~2399)
                    Q <= (beat_id_latched * 12'd120) + {5'd0, final_q};
                    R <= (beat_id_latched * 12'd120) + {5'd0, R_idx_latched};
                    S <= (beat_id_latched * 12'd120) + {5'd0, final_s};
                    
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule