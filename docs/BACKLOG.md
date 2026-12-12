# JD2-Logbook Backlog（下一版以後）

> 2026-12-12 建立。v1.1／v1.2 的 backlog 見根目錄 `V1_1_BACKLOG.md`、`V1_2_BACKLOG.md`（歷史）。
> 本檔只登記「已同意要做、但還沒排進版本」的功能；排進版本後移到該版工作計劃，這裡標註去向。
> 送審前檢查事項不放這裡，放 `docs/SUBMISSION_CHECK_NEXT.md`。

| # | 項目 | 狀態 | 細節 |
|---|---|---|---|
| B-01 | 潛水編號（Dive #）＋次數里程碑慶祝 | 🔧 實作中（Q1–Q7＋新增填空缺補充已答覆，2026-12-12；待 PM build 確認） | 規格：`docs/decisions/D-2026-12-12-潛水編號規格.md`。PM 2026-12-12 提出並裁示 (a)–(d)。 |
| B-02 | iOS 拍照紙本日誌，自動解析新增紀錄 | ⏸ PM 2026-12-12：登記 backlog，下一版再排 | 見下方「B-02 細節」。 |

## B-02 細節：拍照紙本日誌

- **PM 原話（2026-12-12）**：「iOS版，可拍照紙本 dive log 自動解析新增紀錄。這個會需要 ai 功能嗎？」「gemma4 可以用嗎？」「如果使用者自己有下載安裝，我們的 app 可以透過什麼方法呼叫使用嗎？」「先登記到 backlog，下一版再排」。
- **已討論的路線**（2026-12-12，皆未實測）：
  | 做法 | 下載量 | 手寫 | 資料離開手機 | 機型 |
  |---|---|---|---|---|
  | 系統文字辨識（Vision）＋欄位規則 | 0 | 弱（未查證） | 否 | 全部 |
  | Apple 裝置上模型（Foundation Models） | 0 | 未查 | 否 | 限 Apple Intelligence 機型（未查證確切清單） |
  | Gemma 4 E2B／E4B（LiteRT-LM） | 2.58／3.65 GB（Google 官方頁） | 待實測 | 否 | 待實測 |
  | 雲端 AI | 0 | 強 | 是（要改隱私政策與 App Privacy 標示） | 全部 |
- **使用者自備模型的呼叫方式**：iOS 沙盒讀不到別的 App 的檔案（App Group 只限同開發者）。可行：
  A. 使用者把模型檔放進「檔案」App，本 App 用檔案選取器取得並記住位置（App 只內建執行環境）——**主建議**；
  B. 對方 App 若開放捷徑／App Intents 動作——依賴第三方，不建議當主路線；
  C. iPhone 透過區域網路呼叫使用者 Mac 上的本機模型伺服器——進階使用者用。
  macOS 版：使用者若已在跑本機模型伺服器（HTTP 介面），加對外連線權限即可呼叫。
- **排進版本前必做**：
  1. 小實驗（不動 App）：PM 提供 3–5 張真實紙本日誌照片（印刷＋手寫），在 Mac 上分別跑系統文字辨識與 Gemma 4 E2B，逐欄比對日期／深度／時間／水溫／氣體讀對幾格。
  2. 法務：讀 Gemma 4 授權全文（Google 稱 Apache 2.0；確認是否另有使用政策）與 LiteRT-LM 授權，寫成決策檔給 PM 裁示；App 內開源授權頁要補。
  3. 審核規範：查 App Review Guidelines 2.5.2（下載後改變功能的程式碼）原文，確認「使用者自備模型權重」的定位。
  4. 平台：`sdkdoc.sh` 查 Vision 文字辨識支援語言／手寫、Foundation Models 是否接受影像與機型限制、LiteRT-LM 能否直接讀「檔案」App 裡的檔案。
- **設計原則（已向 PM 提出，待確認）**：辨識結果一律先進表單讓使用者確認再存，不直接寫入——深度、時間讀錯會影響組織負荷計算。
- 出處：Google [Gemma 4 — LiteRT-LM](https://developers.google.com/edge/litert-lm/models/gemma-4)（檔案大小、iPhone 17 Pro 速度，Google 自報數字）；Google 部落格〈Gemma 4: Byte for byte, the most capable open models〉（版本、授權）。涵蓋邊界：未涵蓋 iOS 整合步驟、最低機型、手寫準確度。
