// DiveInputLimits.swift — JD2Core/Models
// 手動輸入／編輯潛水紀錄的合理範圍（外部稽核 R-09⑤，PM 2026-12-19 定值）。
//
// 出處：**本專案決定**（PM 2026-12-19 逐欄給定；氣瓶壓力、水溫、氣溫沿用 App-lb 提案值）。
// 理由：擋下鍵盤可輸入的負值與明顯打錯的數字（macOS 鍵盤可輸入負號，iOS 數字鍵盤不行）；
// 不是潛水安全或裝置規格的門檻，沒有外部出處。
// 範圍一律以公制儲存值判斷（英制輸入先換算再比）。
// 只檢查「新增」或「這次有改」的欄位：匯入的舊值超出範圍不擋存檔（否則只改備註也存不了）。

import Foundation

enum DiveInputLimits {
    /// 最大深度（m）。0 另由「必填」處理（0 m 不是有效潛水深度）。
    static let maxDepthMeters: ClosedRange<Double> = 0...200
    /// 潛水時間（s）：1 秒～3 小時。
    static let diveTimeSeconds: ClosedRange<Int> = 1...10_800
    /// 自由潛水「秒」欄位。
    static let secondsField: ClosedRange<Int> = 0...59
    static let weightKg: ClosedRange<Double> = 0...12
    static let visibilityMeters: ClosedRange<Double> = 0...80
    static let cylinderPressureBar: ClosedRange<Double> = 0...350
    static let waterTemperatureCelsius: ClosedRange<Double> = -2...40
    static let airTemperatureCelsius: ClosedRange<Double> = -50...60

    /// 分＋秒換成秒；溢位回 nil（macOS 鍵盤可輸入超長數字，`分 × 60` 在 64-bit Int 也會溢位）。
    static func totalSeconds(minutes: Int, seconds: Int) -> Int? {
        let (m, o1) = minutes.multipliedReportingOverflow(by: 60)
        guard !o1 else { return nil }
        let (t, o2) = m.addingReportingOverflow(seconds)
        return o2 ? nil : t
    }

    /// 結束壓力高於開始壓力（兩者都有填才判斷）。
    static func endPressureExceedsStart(start: Double?, end: Double?) -> Bool {
        guard let start, let end else { return false }
        return end > start
    }
}
