# 2026-12-19 macOS 實機驗證（希臘文、日誌視窗最窄寬度）

- 對象：audit 測試版（獨立 bundle id，非正式版、非 PM Dev 版），Debug build，HEAD `e2b64aa`
- 基準測試：`run_tests.sh logbook` 308/0/1（DiveKit v9.21.0／DiveImportKit v0.10.0）
- 測試資料：audit store 以 sqlite 臨時改造（一筆改自由潛水 45 秒、一筆改 `csv-profile`、編號打亂並把最舊一筆設 #300）；測完以備份還原
- 只驗證、不改程式碼

| # | 項目 | 程式位置 | 截圖 | 結果 |
|---|---|---|---|---|
| 1 | 開啟自動編號 → 編號不按時間順序提示；選「依日期從 #1 重編」 | `SettingsView.swift:114` | 01a、01b | ✅ 標題／內文／兩個按鈕與預測逐字相同；重編後 sqlite：水肺 103 筆＝1…103、無重號、依日期排序不符 0 筆，自由潛水維持空白 |
| 2 | 編輯頁深度 314,7 → 紅字、存檔擋下；自由潛水分＋秒欄位 | `DiveLogEditSheet.swift:386` | 02a、02b、02c | ✅ 紅字「Εισαγάγετε τιμή από 0m έως 200m.」；按儲存不關閉；store 深度仍 16.03；分欄 0、秒欄 45、單位 s |
| 3 | 45 秒自由潛水顯示「45s」 | `DiveRowView.swift:32`、`DiveLogDetailView.swift:39`、`DiveSiteSheetView.swift:47` | 03a、03b | 🟡 列表、詳細頁 ✅；水肺維持「40 min」✅。**地圖地點卡未驗**：背景操作點不開地圖群集（兩次後停手），與列表共用 `DiveTimeDisplay.minutesSecondsText` |
| 4 | 選檔視窗可選 .zip／.db | `ImportWizardView.swift:119`、`:121` | 04 | ✅ test.db、test.zip 皆非灰色、可同時選取、「Άνοιγμα」可按；未匯入、已取消（截圖裁掉側欄） |
| 5 | csv-profile 日期未知提示 | `DiveAnalysisView.swift:138` | 05a、05b | ✅ 逐字相同；來源格式顯示 csv-profile。註：第一次挑的那筆氣體被判為未知（測試資料缺匯入標記，`DiveReplayInput.swift:78`），不重放、提示不出現屬正確行為；補上標記後才觸發 |
| 6 | 編號大於下一筆 → 擋下 | `DiveLogEditSheet.swift:1162`（分流 `:1109-1140`） | 06a、06b、06c | ✅ 加「日期換位置」後出現「…της επόμενης κατάδυσης (#103). Ελέγξτε την ημερομηνία και την ώρα.」並擋下。註：只改編號、與下一筆連號時，依 PM 12-14 設計是詢問「往後推號（+49）」（06a），不是擋下——開工預測的觸發條件寫錯，非程式問題 |

- 還原：audit store SHA-256 測前＝測後 `128a016c…8d101`；正式 store 測前＝測後 `446dbd2c…af8a4`（未變）；audit 自動編號設定還原為關
- 截圖來源：螢幕操作工具的截圖（`screencapture -l` 在此環境無法擷取視窗）；全螢幕截圖已裁成 App 視窗
- 環境：macOS 背景操作無法對編輯頁、選檔視窗送鍵盤，第 2、4、6 項改用經 PM 授權的全螢幕操作
