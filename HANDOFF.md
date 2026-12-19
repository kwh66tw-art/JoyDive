# HANDOFF — JD2-Logbook

> 交接文件（固定檔名滾動式）。前一版：`docs/handoff-archive/HANDOFF_2026-12-16.md`（再前：`HANDOFF_2026-12-14.md`）。

## 交接時間
2026-12-19（產生方式：/handoff skill，session JD2-lb_CC01）

## 目前狀態
- **里程碑**：線上 **v1.4（5）** iOS＋macOS。**v1.5 開發中**（未排程送審）：評分邀請、macOS 工具列固定、潛水編號、列表卡片 #N、新增頁灰字提示、12-16 外部稽核修正、殘氮前導鏈、**12-19：App Icon 改 JD、稽核第二／三組、自潛時間分＋秒**。細節 `CHANGELOG.md` [Unreleased]；送審前待辦 `docs/SUBMISSION_CHECK_NEXT.md` 最上段。
- **git**：程式最後一筆 `c5851c7`（自潛分＋秒），已推送（origin/main＝`c5851c7`，12-19 推送 `9bbbf11..c5851c7`）。本交接＋送審檢查＋12-19 文件複查（CHANGELOG 段落錯置、ARCHITECTURE 檔案表與 schema）為其後的文件變更（提交／推送狀態以 `git status`、`git log origin/main..HEAD` 為準）。
- **測試**：`run_tests.sh logbook` **308／0／1**（12-19；家族總指揮 JD2-Fami_03 重跑相符；唯一 skip＝StoreKit 價格測試）。inject（提交後乾淨樹）：編號 `index + 1→+2` RED、`weightKg 0...12→0...13` RED、秒補零拿掉 RED。
- **共用層**：DiveKit **v9.21.0**、DiveImportKit **v0.10.0**（12-19 `describe --tags` 核對）。
- **版號**：產物仍 1.4（5）；v1.5 送審時改 1.5（6）。
- **macOS**：12-19 只驗 BUILD SUCCEEDED，**新編輯頁／重編號提示／自潛顯示未在 Mac 上實機看**。PM 的 `~/Applications/JoyDive² Dev.app` 仍是 12-16 11:46 的 build（早於 `881e868` 提交 12:04；內容是否與 `881e868` 完全相同未驗證；12-19 三筆未裝）。

## 12-19 完成（皆已提交、已推送）
| 提交 | 內容 | 驗證 |
|---|---|---|
| `72fc7ce` | App Icon：JD² → JD、Icon Composer `.icon` 分層（B 版整組垂直置中）；決策 `docs/decisions/D-2026-12-19-App-Icon改JD與Icon-Composer分層.md` | iOS 模擬器主畫面、ictool 三外觀、macOS 圖示（`docs/screenshots/2026-12-19_app-icon-JD/`）；**未驗**：Mac Dock、iOS 17／macOS 14 實機 |
| `29bd95b` | 稽核 R-09①（編號從 #1，「#0」訊息）、R-09④（開自動編號時順序顛倒才問：保留舊號／依日期從 #1 重編）、R-09⑤（自潛分＋秒輸入；欄位範圍防呆 `DiveInputLimits`：深度 0–200 m、時間 1 s–3 h、配重 0–12 kg、能見度 0–80 m 等，紅字提示＋擋存）、W-01、W-05、W-14、R-10（v1.5 新字串＋上升速率兩句補齊 18 語）、R-11（Slight／Sunny／Wetsuit／Time 誤譯） | 305/0/1；SE 希臘文截圖 `docs/screenshots/2026-12-19_audit-R09/01–03` |
| `c5851c7` | 自潛時間一律分＋秒（PM 定寫法 `1min30s`／`45s`，秒補零）：列表、詳細頁、地圖卡片；讀屏用系統 `DateComponentsFormatter` 完整單字；編輯頁讀屏改 `Duration: %@` | 308/0/1；`04`、`05` 截圖；**地圖卡片未截圖**（同函式） |

## 進行中的決策（尚未定案）
- **翻譯審稿**：`Localizable.xcstrings` 目前 **462 條／35 鍵** `needs_review`（R-10／R-11、v1.5 新字串、`Duration: %@`），PM 審完才改 `translated`。未翻：`AL100 (14L)`、`Developer Tools`。
- **UNIT_FORMAT 空格**（家族總指揮 12-19 記錄，非本批、不要順手改）：列表統計「83h 12m」「41,8 m」、水肺「36 min」有空格；依艦隊規則在送審前多語校閱時帶到。
- **App-u／App-i 同類問題**（只查未改，已報家族總指揮）：App-u `JD2UltraApp/Data/DiveLogEntry.swift:384` `roundedMinutes` 四捨五入（45 s→「1min」）、App-u 小工具 `PhoneWidgets.swift:269` `dur / 60` 截斷（45 s→「0'」）、App-i `DiveLogEntry.swift:235` 同函式。自潛是否走這些路徑未驗證。
- 品牌（PM 12-16）：App 顯示名改 **JoyDive-lb** 的範圍（`CFBundleDisplayName`、ASC 名稱、App 內字串、隱私頁）未盤點。
- 前版遺留：清空潛水時間時出水時間顯示是否改「–」（PM 未回覆）；What's New v1.5、P23／A19 措辭、iOS 英文關鍵字——見 `SUBMISSION_CHECK_NEXT.md` 最上段。

## 下一步（按順序）
1. 開工先核：`git status`、`git log origin/main..HEAD`、兩個 Kit `describe --tags`、`bash /Users/kevin/Documents/AppProject/_JD2-family/scripts/run_tests.sh logbook` 對照 308/0/1。
2. Mac 實機看 12-19 三項（用 audit bundle，不動 PM 的 Dev app）：開自動編號時的重編號提示、編輯頁範圍紅字＋自潛秒欄、自潛「45s」顯示。
3. 畫面補驗（前版遺留）：`.zip`／`.db` 選檔、詳細頁「日期不明」說明句、大於後一筆擋存提示框、地圖卡片自潛時間；PM iPhone 重裝最新 build 真機重驗。
4. PM 審翻譯（462 條）→ 改 `translated`。
5. 送審前：版號 1.5（6）、What's New 定稿、iOS 英文關鍵字（需 PM 文字）。
6. `CLAUDE.md` v1.5 行測試數仍寫 295/0/1（現為 308/0/1）——改 `CLAUDE.md` 要 PM 在本 session 同意，尚未改。

## 陷阱提醒
**12-19 新增**
- 🔴 **開工三欄先交家族總指揮審過才動手**（含 PM 直接裁示的批次；修正類加 ④）——12-19 第一批先做後交被點名。
- zsh 不會拆 `$P` ⇒ `commit_gate.sh`／`git add` 的路徑清單用 `bash` 陣列（`"${P[@]}"`），否則什麼都沒 stage。
- xcstrings：不要整份重排序（會改寫全檔）；新 key 單點插入、語言內字母序、round-trip 腳本後 JSON 對 HEAD 比對 0 條既有值變動。
- `run_tests.sh` 偶發 failed=1＝UI 測試 runner 安裝失敗（`Unknown application display identifier …xctrunner`），環境問題：`xcrun simctl shutdown all` 後重跑。
- macOS：`@State` 宣告不可放在 `#if os(iOS)` 內卻在共用程式碼用（12-19 macOS build 失敗一次）。
- iOS 模擬器（非美式鍵盤）：`select_all` 不可用、第一下點擊常被吃、數字鍵盤無 return ⇒ 捲動內容收鍵盤。
- 測試資料直接改 SwiftData SQLite：`<container>/Library/Application Support/default.store`，表 `ZDIVELOG`（`ZDIVENUMBER`、`ZDIVEMODE`、`ZDIVETIMESECONDS`、`ZMAXDEPTH`）。
- 家族總指揮地址：`to: "JD2-Fami_03 [2da40c]"`（以 `ListAgents` 為準）。

**沿用（細節見 `docs/handoff-archive/HANDOFF_2026-12-16.md`）**
- 提交：`bash scripts/commit_gate.sh <路徑…>`（GATE_OK 才提交）、逐檔 `git add`；提交／推送／電腦操作／改 `CLAUDE.md` 要 PM 在本 session 直接同意。
- `hasUnknownDateTime` 是計算屬性，不能進 `#Predicate`（前導鏈不得改回 `fetchLimit`）。
- `inject.sh` 要乾淨工作樹 ⇒ 只能排到提交後。
- macOS：自測只用 audit bundle；換 PM Dev app 前 `pgrep`、舊版 `mv` 到 scratchpad、`ditto` 後 `diff -rq Contents/MacOS`。
- 真機資料備份用 `devicectl copy from`／複製 Mac container（備份 UI 隱藏中）。

## 專用模擬器與測試資料（可刪）
- iOS：**`JD2-LB-SE3 iOS27`（`0B83B7BA-F926-41C9-9AB8-5537C312CD73`，iPhone SE 第 3 代，12-19 新建）**——105 筆 mock 潛水，`Z_PK 55` 改 #300、`Z_PK 58` 改自潛 45 s，12-19 已執行一次「依日期從 #1 重編」（水肺 1…104）。`JD2-verify iPhone 17`（`4B362ADA-0B20-461F-8D2C-F129E783E49A`，iOS 27）用於 App Icon 主畫面截圖。前版列的 `JD2-LB-Audit`／`B1-SE`／`FreshInstall`／`Upgrade*`／`Shots` 已不在 `simctl list`；`JD2-verify iPhone 17 iOS26.2` 顯示 runtime 不可用。
- macOS：`~/Library/Containers/com.jd2logbook.JD2-Logbook.audit`。
- 截圖：`docs/screenshots/2026-12-19_audit-R09/`（01–05）、`docs/screenshots/2026-12-19_app-icon-JD/`（01–05）。

## 開場指令建議（給下一個 session）
先讀本檔與 `docs/SUBMISSION_CHECK_NEXT.md` 最上段；跑 `bash /Users/kevin/Documents/AppProject/_JD2-family/scripts/run_tests.sh logbook`（`set -o pipefail`）對照 308/0/1。
