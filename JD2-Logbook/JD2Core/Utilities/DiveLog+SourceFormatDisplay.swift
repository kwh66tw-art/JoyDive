// DiveLog+SourceFormatDisplay.swift — JD2Core/Utilities
// 2026-12-19（外部稽核 W-05）：詳細頁與地圖面板共用的「來源格式」顯示字串。
// 原本兩處各寫一份：詳細頁 18 種、地圖面板只有 7 種，地圖面板會直接顯示 "divesoft-dlf" 這類儲存值。
// 對照表內容＝原 `DiveLogDetailView.sourceFormatDisplayName`，未增刪。
//
// 吃 AppLanguageManager 當參數，理由同 `DiveLog+EnvironmentDisplay.swift`。

import Foundation

extension DiveLog {
    /// `@MainActor`：`AppLanguageManager.localized` 是 main actor 隔離；呼叫端都是 View。
    @MainActor
    func sourceFormatDisplayText(_ languageManager: AppLanguageManager) -> String {
        Self.sourceFormatDisplayName(sourceFormat, languageManager)
    }

    @MainActor
    static func sourceFormatDisplayName(_ raw: String, _ languageManager: AppLanguageManager) -> String {
        switch raw.lowercased() {
        case "uddf":            return "UDDF"
        case "subsurface",
             "subsurfacexml":  return "Subsurface XML"
        case "csv",
             "subsurfacecsv":  return "Subsurface CSV"
        case "suunto",
             "suunto-json":    return "Suunto JSON"
        case "garmin",
             "garmin-fit":     return "Garmin Descent"
        case "garmin-json":    return "Garmin Connect"
        case "suunto-fit":     return "Suunto FIT"
        case "atmos-fit":      return "ATMOS FIT"
        case "seabear",
             "seabear-csv":    return "Seabear CSV"
        case "shearwater":     return "Shearwater XML"
        case "suunto-dm5":     return "Suunto DM5"
        case "suunto-sml":     return "Suunto SML"
        case "dan-dl7":        return "DAN DL7"
        case "divesoft-dlf":   return "Divesoft DLF"
        case "suunto-sde":     return "Suunto SDE"
        case "reefnet-sensus": return "Reefnet Sensus"
        case "divinglog":      return "Diving Log 6.0"
        case "manual":         return languageManager.localized("Manual Entry") // v1.4 C：catalog 已有 18 語
        default:               return raw.isEmpty ? "—" : raw
        }
    }
}
