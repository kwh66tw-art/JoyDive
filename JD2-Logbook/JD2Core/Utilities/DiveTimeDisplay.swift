// DiveTimeDisplay.swift — JD2Core/Utilities
// 自由潛水的潛水時間顯示（PM 2026-12-19：自潛一律「分＋秒」；寫法 PM 定「1min30s／45s」）。
//
// 背景：列表、詳細頁、地圖卡片原本都用 `diveTimeSeconds / 60` 整數分鐘（R-022 統一捨去），
// 45 秒的自潛顯示成「0 min」。水肺維持原本整數分鐘，不在本檔。
//
// 寫法依 `_App管理/UNIT_FORMAT.md`：符號緊接數值（規則 1）、全語系同一組；分＋秒的合寫 UNIT_FORMAT
// 沒有定義，**PM 2026-12-19 定**：不滿 1 分省略分（45s）、秒補零兩位（比照規則 2 的 1h05m：2min00s）。
// 讀屏用完整單字：系統 `DateComponentsFormatter`（.full，App 語言 locale）——含各語系單複數，不另建字串。

import Foundation

enum DiveTimeDisplay {
    /// 45 → "45s"；90 → "1min30s"；120 → "2min00s"。負值當 0。
    static func minutesSecondsText(_ seconds: Int) -> String {
        let s = max(0, seconds)
        guard s >= 60 else { return "\(s)s" }
        return "\(s / 60)min" + String(format: "%02d", s % 60) + "s"
    }

    /// 讀屏：完整單字（en 90 → "1 minute, 30 seconds"）。秒為 0 時只唸分。
    static func spokenText(_ seconds: Int, locale: Locale) -> String {
        let formatter = DateComponentsFormatter()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        formatter.calendar = calendar
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.minute, .second]
        formatter.zeroFormattingBehavior = .dropAll
        let s = max(0, seconds)
        if let text = formatter.string(from: TimeInterval(s)), !text.isEmpty { return text }
        return minutesSecondsText(s)   // 0 s 時 .dropAll 可能回空字串
    }
}
