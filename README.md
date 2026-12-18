# 心電圖特徵偵測引擎 (ECG Detection Engine, EDE) — 16 nm FinFET 數位 ASIC 設計與實體實現

> **CAD/VLSI Circuit Design (2026) 期末專題** ｜ 國立中興大學  
> **題目來源**：教育部 110 學年度全國大學校院積體電路設計競賽決賽（研究所組）— *ECG Detection Engine (EDE)*  
> **採用製程**：**TSMC N16ADFP (16 nm FinFET 虛擬製程，11-Metal)**  
> **實作成果**：`100 MHz` ｜ Die Area `25,203.58 µm²` ｜ Power `1.393 mW` ｜ **Calibre nmDRC `0` / APR LVS `0`** ｜ **Post-Sim `20/20 PASS`**

---

## 零、老師與助教繳交要求總檢核表（最新進度與剩餘缺口）

> 依據課程《期末報告說明 (2026)》與《數位期末報告繳交方式》逐項盤點；已完成打勾 `[x]`，尚未完成標註 **`未完成`**。
>
> **📌 實作驗證重要確認**：助教官方表格明確要求 **`Calibre DRC 錯誤總數量`**（已達 **`0`**）與 **`APR Tool LVS 錯誤總數量`**（Innovus `check_connectivity` 已達 **`0`**），**無須額外補跑 Calibre LVS**；所有模擬與實體簽核皆已 100% 過關，目前僅剩下方 **4 項收尾與繳交工作**。

### ⭐ 目前還缺什麼？（僅剩 5 項收尾清單）

- [ ] **【缺口 1｜最優先】確認 GitHub 倉庫 `ic-110-final-exam` 已設為 `Private`（私人）** — **未完成**
  - 12/31 驗收結束前請勿公開，避免觸犯課程防抄襲規定及避免報告 PDF 內個資曝光。
- [ ] **【缺口 2｜高優先】工作站備份完整 P&R log、同步 DB/`apr.tcl`、補收 `drc_macro.rule`、重跑 `check_connectivity` 並瘦身打包抽測** — **未完成**
  - ① **先備份完整 P&R log**（`cp 03_APR/<最大innovus.log> 03_APR/EDE_apr.log`）避免重開 Innovus 搞混；
  - ② 進 Innovus 檢查 `dbs/EDE_final.enc` 是否已含 LVT Filler（`llength [get_db insts *FILL*LVT*]`；若為 0 須重補 32 種 SVT+LVT Filler 並 `write_db dbs/EDE_final.enc` 覆蓋存檔），同時確認 `03_APR/apr.tcl` 已寫入 32 種混合 Filler、`add_fillers_check_drc true` 與 `write_stream -unit 1000`；
  - ③ 將 `/tmp/drc_macro.rule` 複製進 `03_APR/` 並全副檔名掃描無殘留 `/home/` 與 `/tmp/` 絕對路徑；
  - ④ 對最終版圖 `dbs/EDE_final.enc` 重跑 `check_connectivity -type regular -out_file EDE.conn.rpt` 確認 `Found no problems or warnings.` 與時間戳記同步；
  - ⑤ 檢查 `df -h /home/VLSI_CAD` 與 `du -sh`，以 `tar --exclude` 排除模擬暫存／波形檔後重打包（保留 `dbs/EDE_final.enc`、`.synopsys_dc.setup` 與 `EDE_apr.log`），並於 `/tmp` 獨立目錄解壓**三關全測 RTL、Pre-Sim 與 Post-Sim**。
- [x] **【缺口 3｜已完成】將工作站實機截圖補入期末報告第五章（同步融合面積對照圖與細部檔名）**
  - 已完成嵌入：**Post-Sim PASS 終端機**、**Calibre nmDRC=0 + RVE `No Results Found`**、**Innovus Layout GUI 全貌圖**、**Innovus `check_connectivity` 0 違規畫面**，以及**合成 vs. 實體佈局面積對照圖**，正式產出 14 頁定稿 PDF！
- [ ] **【缺口 4｜截止 12/28 24:00】雙軌完成正式繳交（iLearning 交 PDF ＋ 工作站交 ADFP 壓縮檔）** — **未完成**
  - ① **iLearning**：上傳最終定稿 `115CAD_學號_姓名.pdf`（遲交書面報告分數 × 0.8）；
  - ② **工作站 ADFP 上傳**：將一鍵可跑壓縮檔放入 `/home/VLSI_CAD/<學號>/`，執行 `chmod 700 <學號>` 並以 `ls -all` 確認權限顯示 **`drwx------`**。
- [ ] **【缺口 5｜12/29～12/31】準備現場／線上驗收口頭解說（3 分鐘架構、Testbench 與 16nm 除錯重點）** — **未完成**

---

### 1. 老師規定：書面報告、規格與行政繳交事項

- [x] **Cell-Based 數位電路流程與先進製程加分**：採用 **TSMC N16ADFP (16 nm FinFET)** 完成 RTL → Synthesis → APR → DRC/LVS → Post-Sim
- [x] **時脈控制與題目獨立性**：全同步時脈 `100 MHz (10.0 ns)`；選用 110 學年度 IC 設計競賽決賽題目（EDE），並經助教確認可自行設計 Testbench 與改寫製程設定檔
- [x] **11/3 構想說明書（佔 10%）與規格對齊**：已完成 6 頁構想說明書，期末報告已與構想說明書逐項對齊查核並說明優化改良
- [x] **書面報告必備七大章節（PDF 電子檔）**：完整包含「前言、簡介、目的、原理及方法、設計與模擬結果、討論與結論、參考資料」
- [x] **參考資料格式規範**：依課本 pp. 699~730 學術格式，中括號 `[ ]` 內以阿拉伯數字 `[1]` ~ `[8]` 編號並於內文對應引用
- [x] **官方檔名格式與檢核表合併**：已產出 `115CAD_學號_姓名.pdf`，並於報告最底部（第 12 頁）完整合併助教官方繳交表格（含紅字標示、使用製程、各階段檔名、CYCLE Time、DRC/LVS 錯誤數、Email 與備註）
- [ ] **於 12/28 24:00 前正式上傳期末報告 PDF 至 iLearning**（遲交書面報告分數 × 0.8）— **未完成**
- [ ] **依官方指南於工作站上傳 ADFP 檢查檔案**：將壓縮檔放入 `/home/VLSI_CAD/<學號>/` 並執行 `chmod 700 <學號>` 確認權限為 `drwx------` — **未完成**
- [ ] **參與 12/29、12/30、12/31 現場／線上驗收檢查**（確切時段依公告）— **未完成**

### 2. 數據、波形圖表與工作站實機截圖檢核

| 類別 | 老師／助教與報告佐證項目 | 狀態 | 備註／實測數據 |
| :--- | :--- | :---: | :--- |
| **演算法驗證** | Python Golden Model (`ede_simulator.py`) 與自建樣本 (`PAT1.dat` / `GOLD1.dat`) | ✅ 已完成 | 2,400 samples、20 Beats 全數驗證 |
| **波形圖表** | ECG 生理圖、四階段濾波波形圖、Beat 17 Bit-Exact 無損誤差放大對照圖 | ✅ 已完成 | 已內嵌於報告第五章與本 README |
| **RTL 數據** | Synopsys VCS 功能模擬數據（20/20 Beats 座標表與總模擬時間） | ✅ 已完成 | `20/20 PASS`、`0 errors`、`2,438 cycles (24,380 ns)` |
| **合成數據** | Synopsys DC 時序、面積、功耗與 Netlist 檢查數據 | ✅ 已完成 | Setup WNS `+3.36 ns`、Area `13,451.86 µm²`、Power `1.393 mW`、0 Latch、0 assign/tri |
| **Pre-Sim 數據** | Gate-Level SDF 反標註模擬數據 | ✅ 已完成 | `Doing SDF annotation ...... Done`、`20/20 PASS` |
| **APR 數據** | Innovus 23.34 Stylus 各階段時序收斂、密度、面積與利用率數據 | ✅ 已完成 | Die `25,203.58 µm²`、Core Util `70.28%`、Setup `+3.292 ns` / Hold `+0.004 ns` |
| **DRC / LVS 數據** | Calibre nmDRC（2,081 條規則）與 APR Tool LVS 錯誤數 | ✅ 已完成 | **Calibre DRC = `0`**、**APR LVS = `0`** |
| **Post-Sim 數據** | Post-Layout SDF 反標註全時序模擬數據與 `Area × Time` 指標 | ✅ 已完成 | `20/20 PASS`、`24,380 ns`、`Die Area × Time = 6.1446 × 10⁸ µm²·ns` |
| **實機截圖 1** | 工作站 **Post-Layout Simulation PASS 終端機截圖**（含 SDF 反標註、Beat 0~19 PASS 與 `Time: 24380000 ps`） | ✅ 已完成 | 已修整裁切並嵌入報告第五章（圖十） |
| **實機截圖 2** | 工作站 **Innovus Stylus 晶片實體版圖（Layout GUI）全貌圖**（Power Ring/Stripes/Pin/繞線） | ✅ 已完成 | 已修整裁切並嵌入報告第五章（圖八左）與下方 README |
| **實機截圖 3** | 工作站 **Innovus APR Tool LVS (`check_connectivity`) 0 違規畫面**（最終混合 Filler 版圖重跑確認） | ✅ 已完成 | `Verification Complete : 0 Viols. 0 Wrngs.`，已嵌入報告（圖八右） |
| **實機截圖 4** | 工作站 **Calibre nmDRC 零違規與 RVE 畫面截圖**（`TOTAL DRC Results Generated: 0` + `No Results Found`） | ✅ 已完成 | `drc.summary` + RVE 雙圖合成已嵌入報告第五章（圖九） |
| **圖表補強** | 報告第五章補入「合成 vs. 實體佈局面積對照條形圖」與官方表格細部檔名更新 | ✅ 已完成 | 已嵌入報告第五章（圖七）並補齊 `Library name` 與 `EDE_apr.log` |

### 3. 助教指定繳交檔案清單（解壓縮後須可直接一鍵重跑）

> 註：工作站產出之製程相關大檔（如 `.synopsys_dc.setup`、合成/繞線網表、SDF、GDS、Innovus DB）因授權與容量限制保留於工作站打包檔中，未公開上傳至 GitHub。

- **RTL category（紅字必交）**
  - [x] 使用之 HDL 名稱：`Verilog`
  - [x] RTL 檔：`01_RTL/EDE.v`（本機、工作站、GitHub 皆已備妥）
  - [x] Testbench 檔：`01_RTL/testfixture.v`（本機、工作站、GitHub 皆已備妥）
  - [x] 跑模擬之 script 與測試樣本：`01_RTL/run_rtl.sh`、`01_RTL/PAT1.dat`、`01_RTL/GOLD1.dat`（工作站另含 `rtl_sim.log`）
- **Gate-Level category（紅字必交）**
  - [x] Gate-Level Netlist 檔：`02_SYN/EDE_syn.v`（工作站已產出並打包）
  - [x] Pre-layout SDF 檔：`02_SYN/EDE_syn.sdf`（工作站已產出並打包）
  - [x] Gate-Level Simulation CYCLE Time：`10.0 ns`（100 MHz）
  - [x] 合成環境與腳本檔：`02_SYN/.synopsys_dc.setup`（隱藏檔，工作站已打包）、`02_SYN/EDE_DC.sdc`、`02_SYN/syn.tcl`（工作站另含 `syn.log`）
  - [x] 跑合成後模擬腳本：`02_SYN/run_presim.sh`（工作站已填入 N16ADFP 路徑並通過模擬，含 `presim.log`）
- **Physical category（紅字必交）**
  - [x] 使用之 P&R Tool：`Cadence Innovus 23.34 (Stylus)`
  - [x] 設計資料庫檔案名稱（Library name）：`03_APR/dbs/EDE_final.enc`（含 `03_APR/EDE_pr.gds`，工作站已產出並打包）
  - [x] Calibre DRC 錯誤總數量：`0`（`03_APR/drc.summary`）
  - [x] APR Tool LVS 錯誤總數量：`0`（`check_connectivity -type regular`）
  - [x] Post-layout Simulation CYCLE Time：`10.0 ns`（100 MHz）
  - [x] 跑 P&R 之 tcl / log 檔：`03_APR/apr.tcl`、`03_APR/mmmc.view.stylus`、`03_APR/innovus.log*`（工作站已產出並打包）
  - [x] Post-layout Netlist 檔：`04_POST/EDE_pr.v`（另附 PG Netlist `03_APR/EDE_pr_pg.v`，工作站已產出並打包）
  - [x] Post-layout SDF 檔：`04_POST/EDE_pr.sdf`（慢角 `ss0p72vm40c`，工作站已產出並打包）
  - [x] 跑 Post-sim 腳本：`04_POST/run_postsim.sh`（工作站已填入 N16ADFP 路徑並通過模擬，含 `postsim.log`）
- **壓縮打包與備份驗證**
  - [ ] **確認 `dbs/EDE_final.enc` 與 `03_APR/apr.tcl` 皆已同步 32 種雙高度 SVT+LVT 混合 Filler、`add_fillers_check_drc true` 與 `-unit 1000`** — **未完成**
  - [ ] **將 `/tmp/drc_macro.rule` 複製收進 `03_APR/` 並確認相對路徑 `LAYOUT PATH "EDE_pr.gds"`** — **未完成**
  - [ ] **對最終版圖 `dbs/EDE_final.enc` 重跑 `check_connectivity -type regular -out_file EDE.conn.rpt` 更新報告時間戳記** — **未完成**
  - [x] 工作站全相對路徑一鍵可跑壓縮檔初版（約 19 MB，已確認無 `/home/` 絕對路徑且含隱藏檔 `.synopsys_dc.setup`）
  - [ ] **確認目錄無舊 Lab 夾／`.fsdb`、重打包後於獨立目錄解壓抽測 RTL / Pre-Sim / Post-Sim 三關，並上傳至 `/home/VLSI_CAD/<學號>/` 執行 `chmod 700`（確認 `drwx------`）** — **未完成**

---

## 一、專題簡介與生理訊號處理原理

心電圖（Electrocardiogram, ECG）中由 **Q、R、S** 構成之 QRS 複合波代表心室去極化歷程，是臨床計算心率（Heart Rate）、心率變異度（HRV）及診斷心律不整的核心依據。實際穿戴式感測環境下，原始 10-bit ECG 訊號常受到低頻 **基線漂移（Baseline Wander / DC-Bias）** 與高頻 **肌電雜訊（EMG Noise）** 干擾。

<p align="center">
  <img src="fig_p1_1.png" width="460" alt="ECG Beat Schematic"/>
  <br/>
  <sub><b>圖一、典型心電圖波形（ECG Beat）與 P 波、QRS 複合波、T 波關鍵特徵點示意圖</b></sub>
</p>

本專題實作之 **EDE 數位硬體加速器** 接收 2,400 筆 10-bit ECG 串流資料（每 120 筆構成 1 個 Beat，共 20 個 Beats），於晶片內串行完成以下四階段處理，並同步輸出各 Beat 之 12-bit 座標 `Q[11:0]`、`R[11:0]`、`S[11:0]`：

1. **16-tap 移動平均濾波（Moving Average）**：估測低頻基線趨勢 $MV(n)$，左邊界補值 $x(0)$。
2. **無損去除基線漂移（Remove DC-Bias）**：計算 $Del\_DC_{scaled}(n) = (x(n) \ll 4) - Sum_{16}(n)$，完整保留 4-bit 小數（16-bit Signed，零截斷）。
3. **15-tap 三角視窗 FIR（Windowing Filter）**：對稱係數 `[1,2,3,4,5,6,7,8,7,6,5,4,3,2,1]`，以對稱折疊移位加法樹實現 **0 實體乘法器**，並免除 `/64` 除法截斷（22-bit Signed）。
4. **Q、R、S 特徵點定位引擎**：每 Beat 內即時追蹤全域最大值 **R 點**，並向左右搜尋局部波谷 **Q、S 點**（平坦波谷採距離 R 點最近之平手仲裁規則）。

---

## 二、硬體微架構設計 (Hardware Microarchitecture)

為極小化 **Area × Time**，本架構揚棄儲存 2,400 筆資料之大型靜態記憶體，採用 **「串流管線（Streaming Pipeline）+ 對稱折疊無乘法器 FIR + Ping-Pong 雙緩衝延遲隱藏」** 設計，將前 19 個 Beat 之 Q/S 搜尋時間完全隱藏於下一 Beat 寫入期間，維持 `busy = 0`（1 Sample/Cycle 滿載吞吐率）。

<p align="center">
  <img src="assets/fig_ede_arch.svg" width="100%" alt="EDE Hardware Microarchitecture"/>
  <br/>
  <sub><b>圖二、EDE 系統硬體微架構方塊圖（串流移位暫存器、無乘法器折疊 FIR、Ping-Pong 雙緩衝與延遲隱藏 FSM）</b></sub>
</p>

---

## 三、數位積體電路 Cell-Based ASIC 完整設計流程

本專題採用 **TSMC N16ADFP (16 nm FinFET)** 虛擬製程，完整貫穿前端演算法建模、RTL 設計、邏輯合成、自動佈局繞線（Macro Layout）、實體驗證（DRC / LVS）至佈局後全時序模擬（Post-Layout Simulation）：

<p align="center">
  <img src="assets/fig_asic_flow.svg" width="100%" alt="TSMC N16ADFP ASIC Design Flow"/>
  <br/>
  <sub><b>圖三、TSMC N16ADFP (16 nm FinFET) 完整 Cell-Based ASIC 設計與簽核流程總覽</b></sub>
</p>

```mermaid
flowchart TD
    A["階段 0：演算法建模與自建樣本<br/>Python Golden Model (ede_simulator.py)<br/>PAT1.dat (2,400 samples) / GOLD1.dat (20 Beats)"] --> B
    B["階段 1：RTL 設計與功能模擬 (01_RTL)<br/>Synopsys VCS | EDE.v + testfixture.v<br/>Bit-Exact 22-bit / 0 乘法器 / 20/20 PASS"] --> C
    C["階段 2：邏輯合成 (02_SYN)<br/>Synopsys Design Compiler (compile_ultra)<br/>100 MHz (10.0 ns) | Area 13,451.86 µm² | WNS +3.36 ns"] --> D
    D["階段 3：佈局前閘級模擬 (Pre-Sim)<br/>Synopsys VCS + EDE_syn.v / EDE_syn.sdf<br/>SDF 反標註成功 | 20/20 Beats PASS"] --> E
    E["階段 4：自動佈局與繞線 APR (03_APR)<br/>Cadence Innovus 23.34 (Stylus Macro Layout)<br/>Floorplan → M3/M4 Pins → M8/M9 Power Ring/Stripe<br/>16nm Endcap/Well Tap → Place → CTS → Route (SI+OCV+CPPR)<br/>32 種雙高度 SVT+LVT Filler → GDSII (-unit 1000)"] --> F
    F["階段 5：實體驗證與簽核 (Signoff)<br/>Innovus APR LVS: 0 Violations<br/>Siemens Calibre nmDRC (2,081 rules): 0 Errors"] --> G
    G["階段 6：佈局後閘級模擬 (04_POST)<br/>Synopsys VCS + EDE_pr.v / EDE_pr.sdf (SS Corner)<br/>20/20 Beats PASS | 2,438 cycles (24,380 ns)"]
```

### 各設計階段工具、關鍵配置與簽核紀錄表

| 設計階段 | 使用 EDA 工具 | 關鍵輸入 / 產出檔案 | 核心設計與約束配置 | 實測驗證結果 |
| :--- | :--- | :--- | :--- | :--- |
| **1. RTL 模擬** | Synopsys VCS | `EDE.v`, `testfixture.v`, `PAT1.dat`, `GOLD1.dat`, `run_rtl.sh` | 100 MHz (`10.0 ns`)；`10'd0` 驅動與 `negedge clk` 採樣防呆 | **20/20 Beats PASS** (`0 errors`, `2,438 cycles`) |
| **2. 邏輯合成** | Synopsys Design Compiler | `.synopsys_dc.setup`, `EDE_DC.sdc`, `syn.tcl` → `EDE_syn.v`, `.sdf` | `compile_ultra`、`verilogout_no_tri`、`fix_multiple_port_nets`、Setup Uncertainty `0.1 ns` | Setup WNS **`+3.36 ns`**、Area **`13,451.86 µm²`**、Power **`1.393 mW`**、0 Latch |
| **3. Pre-Sim** | Synopsys VCS | `EDE_syn.v`, `EDE_syn.sdf`, `N16ADFP_StdCell.v`, `run_presim.sh` | `+define+SDF +maxdelays -negdelay +neg_tchk` | SDF 反標註成功、**20/20 Beats PASS** |
| **4. 實體設計 (APR)** | Cadence Innovus 23.34 (Stylus) | `mmmc.view.stylus`, `apr.tcl`, `dbs/EDE_final.enc`, `EDE_pr.v/.sdf/.gds` | Macro Layout、M3/M4 Pin、M8/M9 2µm Power Ring/Stripes、1,242 Endcap + 244 Well Tap、`clock_opt_design`、SI+OCV+CPPR、32 種 SVT+LVT Filler、`-unit 1000` | Die **`25,203.58 µm²`**、Core Util **`70.28%`**、Setup **`+3.292 ns`**、Hold **`+0.004 ns`** |
| **5. 實體驗證 (DRC/LVS)** | Siemens Calibre nmDRC & Innovus | `EDE_pr.gds` (42 MB), `drc.summary`, `innovus.log*` | Calibre Macro 規則（完整保留 2,081 條前/後段幾何規則）與 `check_connectivity -type regular` | **Calibre nmDRC = `0` Errors**、**APR LVS = `0` Violations** |
| **6. Post-Sim** | Synopsys VCS | `EDE_pr.v` (3.2 MB), `EDE_pr.sdf` (33 MB, `ss0p72vm40c`), `run_postsim.sh` | 最差角點寄生 RC 延遲反標註全時序模擬 | **20/20 Beats PASS** (`0 errors`, **`24,380 ns`** / `24.38 µs`) |

---

## 四、模擬波形與實體收斂驗證圖表

### 4.1 實際 ECG 測試樣本 (`PAT1.dat`) 四階段處理波形與 QRS 定位

<p align="center">
  <img src="assets/fig_sim_pipeline.png" width="94%" alt="3-Stage ECG Signal Processing Waveform"/>
  <br/>
  <sub><b>圖四、實際測試樣本 PAT1.dat (Beats 0 ~ 3) 通過 EDE 四階段處理之波形與自動偵測 Q、R、S 特徵點</b></sub>
</p>

### 4.2 Bit-Exact 無損定點架構驗證（Beat 17 截斷誤差對照）

<p align="center">
  <img src="assets/fig_beat17_bitexact.png" width="94%" alt="Beat 17 Bit-Exact vs Truncated"/>
  <br/>
  <sub><b>圖五、Beat 17 Q 波谷局部放大對照：無損架構 WF(2074)=-7.1191 &lt; WF(2075)=-7.1094 精準鎖定 Q=2074 (PASS)，整數截斷則平手誤判 Q=2075 (FAIL)</b></sub>
</p>

### 4.3 APR 時序收斂趨勢與 Calibre nmDRC 除錯歷程

<p align="center">
  <img src="assets/fig_apr_metrics.png" width="94%" alt="APR Timing Convergence and Calibre DRC Reduction"/>
  <br/>
  <sub><b>圖六、(a) 各設計階段 Setup / Hold WNS 收斂趨勢；(b) Calibre nmDRC 三階段除錯收斂歷程 (26,770 → 1,138 → 0)</b></sub>
</p>

### 4.4 TSMC 16 nm FinFET 晶片實體佈局全貌與面積對照

<p align="center">
  <img src="assets/fig_chip_layout.png" width="52%" alt="TSMC N16ADFP 16nm EDE Chip Layout"/>
  <br/>
  <sub><b>圖七、Cadence Innovus 23.34 最終 16 nm FinFET 實體版圖全貌（159.21 × 158.30 µm，Calibre nmDRC = 0、APR LVS = 0）</b></sub>
</p>

<p align="center">
  <img src="assets/fig_area_compare.png" width="82%" alt="Synthesis vs Post-Layout Area Comparison"/>
  <br/>
  <sub><b>圖八、TSMC N16ADFP 邏輯合成與實體佈局各階段面積對照圖</b></sub>
</p>

---

## 五、專題結論與綜合評估總表 (Conclusion Summary)

| 評估構面 | 設計目標 / 挑戰 | 最終實作成果與量化數據 | 核心技術亮點與結論 |
| :--- | :--- | :--- | :--- |
| **演算法與定點精度** | 避免除法截斷導致波谷極值誤判 | **100% Bit-Exact（零捨入誤差）**；20/20 Beats（60 個座標）於 RTL / Pre-Sim / Post-Sim 全數一致 | 以 `10 → 14 → 16 → 22 bits` 無損縮放保留 4-bit 小數並免除 `/64`，徹底根治 Beat 17 截斷誤判問題 |
| **微架構與吞吐效能** | 極小化儲存面積並壓低總運算週期 | **1 Sample/Cycle**（`busy` 常態 Low）、總週期 **`2,438 cycles`**（物理時間 **`24,380 ns`** / `24.38 µs`） | 串流移位暫存器 + `120×2` Ping-Pong 雙緩衝（較全存省 **90% 儲存量**），將 Q/S 搜尋延遲完全隱藏；全晶片 **0 乘法器** |
| **時脈與時序收斂** | 100 MHz (`10.0 ns`) 下通過多角點 SI / OCV / CPPR 簽核 | Post-Route **Setup WNS `+3.292 ns`**、**Hold WNS `+0.004 ns`**、TNS `0.000 ns`、0 違規路徑（共 6,410 條） | 實際最長關鍵路徑僅約 **`6.708 ns`**，具備未來進一步將時脈推升至 **140 ~ 145 MHz** 之優異餘裕 |
| **晶片面積與功耗** | 兼顧精巧佈局與穿戴式醫療低功耗需求 | 合成面積 `13,451.86 µm²`；最終 Die **`159.21 × 158.30 µm = 25,203.58 µm²`**（Core Util. **`70.28%`**）；總功耗 **`1.393 mW`**（Leakage `190.45 nW`） | 達成極佳之綜合指標 **Die Area × Time = `6.1446 × 10⁸ µm²·ns`**（`0.6145 mm²·ms`），靜態漏電佔比僅 `0.014%` |
| **實體設計與驗證簽核** | 克服先進 16 nm FinFET 實體規則與混合臨界電壓植入限制 | **Calibre nmDRC = `0` Errors**（2,081 條規則）、**APR Tool LVS = `0` Violations**、0 Warnings | 成功排除 GDS `-unit 1000` 精度誤差、建立 Macro 驗證規則，並以 **32 種雙高度 SVT+LVT Filler** 解決 `VTS`/`VTL` 植入層違規，圓滿達成 **等級 A（Rank A）** 簽核 |
| **未來改進與擴展** | 邁向更複雜臨床心律變異與超低功耗場域 | 可進一步壓縮週期至 `~7.0 ns`、導入 Clock Gating 與純 HVT/SVT 元件，並擴充 HRV 動態心搏區間測試 (`PAT2.dat`) | 本架構具備高度可擴展性與一鍵重跑再現性，完整驗證從生醫演算法至 16 nm FinFET ASIC 實作之可行性 |

> **註（VCS 時間單位說明）**：依據 IEEE Verilog 規範，VCS 取全部編譯檔案中最細之精度作為全域解析度；單跑 RTL 時（`1ns/10ps`）印出 `2438000`（×10 ps），而在 Pre-Sim / Post-Sim 編譯 TSMC `N16ADFP_StdCell.v`（`1ns/1ps`）後全域精度為 **`1 ps`**，故 VCS 報表印出 `Time: 24380000 ps`，兩者換算為真實物理時間皆為 **`24,380 ns`（`24.38 µs`）**，精確對應 `2,438` 個 `10 ns` 時脈週期。

---

## 六、目錄架構與重要檔案

```text
├── assets/                             # README 展示用高解析波形、架構與收斂圖表
│   ├── fig_ede_arch.svg                # EDE 系統硬體微架構向量圖
│   ├── fig_asic_flow.svg               # TSMC N16ADFP ASIC 設計流程向量圖
│   ├── fig_sim_pipeline.png            # PAT1.dat 四階段濾波與 QRS 定位波形圖
│   ├── fig_beat17_bitexact.png         # Beat 17 無損 vs. 截斷誤差放大對照圖
│   └── fig_apr_metrics.png             # APR 時序收斂與 Calibre DRC 除錯歷程圖
├── EDE_project/                        # 完整一鍵可跑工作站專案結構 (全相對路徑)
│   ├── 01_RTL/                         # EDE.v, testfixture.v, PAT1.dat, GOLD1.dat, run_rtl.sh
│   ├── 02_SYN/                         # EDE_DC.sdc, syn.tcl, run_presim.sh
│   ├── 03_APR/                         # Innovus 23.34 Stylus Macro APR 設定與檢查清單
│   └── 04_POST/                        # run_postsim.sh (Post-layout SDF 模擬腳本)
├── EDE.v                               # 最終 Bit-Exact 無乘法器 RTL 設計檔
├── testfixture.v                       # Gate-Level / Post-Sim 相容測試平台
├── PAT1.dat / GOLD1.dat                # 自建 2,400 點生理 ECG 測試樣本與黃金答案
├── ede_simulator.py                    # Python 黃金演算法參考模型
├── EDE 期末專題完整實作流程指南_最終定稿版.pdf  # N16ADFP Stylus 完整實作流程手冊
├── 110年決賽競賽題目 (研究所組) (1).pdf # 競賽官方題目與規格書
├── 期末報告說明 (1).pdf                 # 課程期末報告規範與評分要求
├── 數位IC_期末報告繳交格式 (1).docx      # 助教官方繳交檢核表格範本
└── README.md                           # 繳交檢核清單、設計流程與成果結論文件（不含個資）
```
