//
//  ReviewPromptPolicy.swift
//  JD2-Logbook
//
//  v1.5（PM 2026-12-12「內建評分邀請先做」）：何時呼叫系統評分邀請（SwiftUI `\.requestReview`）。
//
//  出處：App Review Guidelines 5.6.1「Use the provided API to prompt users to review your app …
//  we will disallow custom review prompts」（2026-12-12 讀官方頁）⇒ 只用系統 API，不做自訂評分畫面。
//  API 介面：`_StoreKit_SwiftUI` `RequestReviewAction`／`EnvironmentValues.requestReview`，
//  iOS 16.0／macOS 13.0 起可用（iPhoneOS27.2 SDK swiftinterface）；本 App 最低 iOS 17／macOS 14。
//  涵蓋邊界：介面檔只宣告 `callAsFunction()`，**不保證每次呼叫都會顯示**——顯示與否、頻率上限由系統決定，
//  本檔只決定「什麼時候提出請求」。
//
//  觸發時機（本專案決定，採用 `R-2026-12-11` 成長報告 §3.2.2 的建議，PM 12/12 同意先做）：
//  ① 匯入完成且至少新增 1 筆潛水，使用者在完成頁按「完成」時；
//  ② 手動新增潛水存檔後，手動紀錄累計達 `manualDiveThreshold` 筆——**新增頁關閉後**才請求
//     （`DiveLogEditSheet.swift` 的 `newDiveSheet(isPresented:)`；在頁內請求，模擬器實測視窗不出現）。
//  報告另提「且開啟過剖面圖」「延遲 1.2 秒」兩個條件——前者需要另存狀態、後者是無出處的常數，這版不採用。
//  頻率：同一個 App 版本最多提出一次（本專案決定；版本更新後才會再問）。

import Foundation

enum ReviewPromptTrigger: Equatable {
    /// 匯入完成；`newDives`＝本次實際新增（不含重複略過）的潛水數
    case importFinished(newDives: Int)
    /// 手動新增一筆潛水後；`totalManualDives`＝存檔後的手動紀錄總數
    case manualDiveCreated(totalManualDives: Int)
}

enum ReviewPromptPolicy {
    /// UserDefaults：上次提出評分請求時的 App 版本（`CFBundleShortVersionString`）
    static let lastPromptedVersionKey = "jd2logbook.reviewPrompt.lastPromptedVersion"

    /// 手動紀錄累計幾筆才問（本專案決定，取自成長報告 §3.2.2「累計手動建立達第 3 支」）
    static let manualDiveThreshold = 3

    /// 純判斷（可測）：這次觸發要不要提出評分請求。
    static func shouldRequest(trigger: ReviewPromptTrigger,
                              currentVersion: String,
                              lastPromptedVersion: String?) -> Bool {
        guard lastPromptedVersion != currentVersion else { return false }
        switch trigger {
        case .importFinished(let newDives):
            return newDives > 0
        case .manualDiveCreated(let totalManualDives):
            return totalManualDives >= manualDiveThreshold
        }
    }

    /// 呼叫端用：判斷＋記錄版本。回傳 true 時呼叫端應立刻呼叫 `requestReview()`。
    static func consume(_ trigger: ReviewPromptTrigger,
                        defaults: UserDefaults = .standard,
                        bundle: Bundle = .main) -> Bool {
        let version = (bundle.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "unknown"
        guard shouldRequest(trigger: trigger,
                            currentVersion: version,
                            lastPromptedVersion: defaults.string(forKey: lastPromptedVersionKey)) else {
            return false
        }
        defaults.set(version, forKey: lastPromptedVersionKey)
        return true
    }
}
