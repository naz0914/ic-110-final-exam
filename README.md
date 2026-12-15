# CAD/VLSI Circuit Design 期末專題：心電圖特徵偵測引擎 (ECG Detection Engine, EDE)

- **專題題目**：教育部 110 學年度全國大學校院積體電路設計競賽 (2022 IC Design Contest) 研究所組決賽題目 —— **ECG Detection Engine (EDE)**
- **所屬單位**：國立中興大學
- **採用製程**：TSMC N16ADFP (16 nm FinFET 虛擬製程)

---

## 實作成果總覽 (RTL-to-GDSII Signoff Results)

| 驗證與效能指標 | 實測結果 (TSMC N16ADFP 16 nm FinFET) | 備註 |
| :--- | :--- | :--- |
| **工作頻率 / 時脈週期** | **100 MHz (10.0 ns)** | Post-Route Setup WNS `+3.292 ns`、Hold WNS `+0.004 ns` |
| **功能模擬 (RTL / Pre-Sim / Post-Sim)** | **20 / 20 ECG Beats PASS (0 Errors)** | 總週期 `2,438 cycles`（真實物理時間 `24,380 ns` / `24.38 µs`） |
| **邏輯合成面積 (Synopsys DC)** | **13,451.858 µm²** | Comb: `7,902.179 µm²` / Seq: `5,549.679 µm²`、0 Latch、0 assign/tri |
| **邏輯合成總功耗 (@ 100 MHz)** | **1.393 mW** | Internal: `1.349 mW` / Switching: `0.0435 mW` / Leakage: `190.451 nW` |
| **最終實體 Die 尺寸與面積 (Innovus 23.34)** | **159.21 × 158.30 µm = 25,203.58 µm²** | Core Area: `19,222.272 µm²`、StdCell: `13,509.037 µm²` (Core Util. `70.28%`) |
| **面積時間乘積 (Die Area × Time)** | **6.1446 × 10⁸ µm²·ns** | `25,203.58 µm² × 24,380 ns` (`0.6145 mm²·ms`) |
| **Calibre nmDRC 錯誤總數量** | **0 Errors (CLEAN)** | 2,081 條前/後段幾何規則，32 種雙高度 SVT+LVT Filler |
| **APR Tool LVS 錯誤總數量** | **0 Violations (0 Warnings)** | Innovus `check_connectivity -type regular` 驗證通過 |

---

## 課程規範與期末報告檢核表 (Course Requirements Checklist)

依據課程《期末報告說明 (2026)》與助教繳交規範，本專題已完成全流程實作並逐項達成：

- [x] **完整 RTL-to-GDSII Cell-Based 流程**：完成 RTL 設計、Synopsys DC 邏輯合成、VCS Pre-Sim、Cadence Innovus 23.34 Stylus Macro APR、Siemens Calibre nmDRC / APR LVS 零錯誤簽核與 VCS Post-Sim。
- [x] **先進製程加分項**：採用台積電 **TSMC N16ADFP (16 nm FinFET)** 虛擬製程，完整植入 16 nm Endcap、棋盤狀 Well Tap 與 32 種雙高度 SVT+LVT Filler。
- [x] **無損定點數運算 (Bit-Exact)**：保留 4-bit 移動平均小數精度並免除視窗濾波 `/64` 截斷，以 22-bit 帶符號整數執行極值比較，100% 吻合浮點 Golden Model（成功修正 Beat 17 截斷誤差）。
- [x] **零乘法器微架構**：採用對稱折疊移位加法樹（Symmetric Folding Shift-Add FIR）與 `(beat<<7)-(beat<<3)` 座標映射，全晶片達成 0 實體乘法器。
- [x] **雙緩衝延遲隱藏 (Ping-Pong Buffer)**：以兩組 120×22-bit 緩衝區交替讀寫，搭配即時 R 點追蹤與背景 Q/S 搜尋 FSM，維持 `busy=0` 滿載吞吐率（1 Sample/Cycle）。
- [x] **一鍵重跑專案結構**：於 `EDE_project/` 整理 `01_RTL`、`02_SYN`、`03_APR`、`04_POST` 相對路徑腳本與測試樣本。
- [x] **期末書面報告與繳交表格**：包含完整七大章節、自繪波形與收斂圖表、標準 `[1]` 參考文獻格式，以及合併於最底部的官方繳交檢核表。
- [x] **個人隱私保護**：公開 README 文件不揭露個人姓名、學號、Email 或指導教授資訊。

---

## 目錄架構與重要檔案

```text
├── EDE_project/                        # 完整一鍵可跑工作站專案結構 (相對路徑)
│   ├── 01_RTL/                         # EDE.v, testfixture.v, PAT1.dat, GOLD1.dat, run_rtl.sh
│   ├── 02_SYN/                         # EDE_DC.sdc, syn.tcl, run_presim.sh
│   ├── 03_APR/                         # Innovus 23.34 Stylus Macro APR 設定與檢查清單
│   └── 04_POST/                        # run_postsim.sh (Post-layout SDF 模擬腳本)
├── EDE.v                               # 最終 Bit-Exact 無乘法器 RTL 設計檔
├── testfixture.v                       # Gate-Level / Post-Sim 相容測試平台 (10'd0, negedge 採樣)
├── PAT1.dat / GOLD1.dat                # 自建 2,400 點生理 ECG 測試樣本與 20 Beats 黃金答案
├── ede_simulator.py                    # Python 黃金演算法參考模型
├── EDE 期末專題完整實作流程指南_最終定稿版.pdf  # N16ADFP Stylus 完整實作流程手冊
├── 110年決賽競賽題目 (研究所組) (1).pdf # 競賽官方題目與規格書
├── 期末報告說明 (1).pdf                 # 課程期末報告規範與評分要求
├── 數位IC_期末報告繳交格式 (1).docx      # 助教官方繳交檢核表格範本
└── README.md                           # 專案成果與規格檢核文件
```
