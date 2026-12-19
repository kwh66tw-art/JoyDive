# 2026-12-19 E2：系統開啟檔案直接匯入（Mac＋iPhone，PM 12-19 裁示）

- 起點 `dc8afcf`；`run_tests.sh logbook` **314/0/1**（基準 308/0/1，新增 `ImportFileTypesTests` 6 支）；macOS audit build、iOS 模擬器 build 皆 SUCCEEDED
- 樣本：手寫最小 UDDF（1 筆潛水；UDDF 為開放標準）
- 改動：`Info.plist`（文件類型 2 組、自行宣告型別 8 個、`LSSupportsOpeningDocumentsInPlace`＝YES）、`InfoPlist.xcstrings`（「Dive Log File」18 語，17 語 needs_review）、`JD2_LogbookApp.swift`（`onOpenURL`；macOS `handlesExternalEvents`）、`MainTabView.swift`（切匯入分頁）、`ImportWizardView.swift`（選檔與開檔共用 `importFiles`）、新檔 `OpenFileRequest.swift`、`JD2Core/Utilities/ImportFileTypes.swift`

| 項 | 驗收 | 證據 | 結果 |
|---|---|---|---|
| a | Mac 冷啟動開 .uddf → 匯入分頁、成功 1 筆 | 01、04 | ✅ |
| b | Mac 已開啟再開同檔 → 跳過重複 1 筆 | 03 | ✅ |
| c | 通用副檔名預設程式不變 | `NSWorkspace.urlForApplication(toOpen:)` 前後比對 txt／json／zip／xml／csv／sql：全部相同；只有 .uddf 改由本 App | ✅（以系統 API 比對，未截 Finder「簡介」畫面）|
| c' | .xml 出現在「打開方式」 | `urlsForApplications(toOpen:)` 列出本 App；05＝以「打開方式」送入、同視窗匯入分頁 | ✅ 送達。05 顯示「格式不支援」是樣本問題：UDDF 內容存成 .xml，Kit 的 UDDF 解析器只認 `.uddf`（DiveImportKit `UDDFParser.swift:33-35`），與開檔路徑無關 |
| d | 不開第二個視窗 | 第 1 版只有 `onOpenURL` ⇒ 已開啟時多開一個視窗（02）；第 2 版加 `handlesExternalEvents` ⇒ 已開啟、冷啟動皆 1 個視窗（03、04） | ✅（第 2 次修正） |
| e | 測試 | 314/0/1 | ✅ |
| f | iOS build | SUCCEEDED | ✅ |
| g | iPhone 開 .uddf → 匯入分頁、成功；冷啟動；副本不殘留 | 06、07（`simctl openurl`，執行中，匯入 1 筆）、08（同法冷啟動，跳過重複）；**「檔案」App 長按 → 分享 → App**：09（分享表列出 App，種類顯示「潛水日誌檔」）、10（送達、跳過重複——同一筆潛水）。分享路徑系統把副本放進 App 的 `Documents/Inbox`，匯入後 Documents／tmp 檔案數 0；「檔案」App 裡的原檔仍在 | ✅ |
| g' | 通用副檔名的分享表 | 11：.txt 分享表也列出 App（Alternate 等級），種類仍是系統的「文字文件」 | ✅；通用檔分享時出現本 App 選項＝✅ 定案（PM 12-19，經家族總指揮轉述：接受，維持 Alternate 註冊） |
| h | iOS 選檔流程沒退化 | 12、13：匯入分頁 → 選檔 → 選 .uddf → 打開 → 結果頁（跳過重複）；原檔未被刪。另：第一次點選檔按鈕後約 2 秒沒出現選檔器、再點一次才出現；重測時點一次、4 秒內正常出現 | ✅ 選檔匯入可用；🟡 **未驗證：「第一次點沒出現」是否為退化**——沒有用 `dc8afcf` 在同一台模擬器冷啟動對照 |
| — | 種類名稱在地化 | LaunchServices 登錄資料：`localizedDescription` en＝Dive Log File、zh-Hant＝當時實驗值（已改為「潛水日誌檔」，對齊 App 內「日誌」用詞） | 🟡 登錄資料確認；Finder「種類」欄畫面未截 |

## 實驗中查到的平台限制（皆以實測或建置錯誤為證）
- `LSSupportsOpeningDocumentsInPlace = NO` 在 macOS 建置直接失敗（錯誤訊息：not supported on macOS）⇒ 設 YES；iOS 因此拿到原始檔 URL，沿用既有 security-scope 開關配對（`NSURL.h:92-94`）＋先複製到暫存再匯入。系統若仍交付副本到 App 的 Documents（如郵件附件），匯入後刪除。
- 放在 `/private/tmp` 的 App 不會被 LaunchServices 列為開啟程式；複製到 `~/Applications` 測試後已移除並取消登錄。
- `.sql` 的 `org.iso.sql` 只在 macOS 有宣告，iOS 是動態型別（單元測試在 iOS 抓到）⇒ `.sql` 改為只能選檔。
- 不註冊（只能選檔）：`.fit`、`.dat`、`.db`、`.sqlite`、`.sql`——系統沒有通用宣告，自行宣告會把無關檔案的「種類」標成潛水紀錄檔（✅ PM 12-19 裁示定案，經家族總指揮轉述：只用選檔匯入，不註冊雙擊）。

## 還原
- Mac：audit store SHA-256 還原為 `128a016c…`；正式 store `446dbd2c…` 前後相同；測試用 App 複本已刪、已取消登錄。
- iOS：模擬器 `JD2-LB-SE3 iOS27` 多了 1 筆測試潛水（106 筆，自動編號開啟下觸發重編）、「檔案」App 下載項目多 2 個測試檔（Safari 從本機臨時伺服器下載，伺服器已停），測試專用、未還原。
- 先前「檔案」App 看不到檔案的原因：手動複製時放錯 App Group 資料夾，不是平台限制。
