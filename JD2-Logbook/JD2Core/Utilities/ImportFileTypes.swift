// ImportFileTypes.swift — JD2-Logbook/JD2Core/Utilities/
// v1.5（PM 2026-12-19）：系統「打開方式」直接匯入（E2）——匯入支援的副檔名集中在這裡，
// 選資料夾枚舉與 Info.plist 文件類型宣告共用同一份（`ImportFileTypesTests` 比對 Info.plist，防兩邊漂移）。

import Foundation

enum ImportFileTypes {
    /// 匯入支援的全部副檔名（小寫）。選資料夾時只收這些（`ImportWizardView.enumerateSupportedFiles`）。
    static let extensions: Set<String> = [
        "uddf", "ssrf", "xml", "json", "csv", "fit", "zip",
        "sml", "sde", "dl7", "zxu", "zxl", "dlf", "dat",
        "sql", "sqlite", "db", "txt",
    ]

    /// 只有潛水紀錄會用的副檔名：系統沒有宣告型別 ⇒ Info.plist 自行宣告（`UTImportedTypeDeclarations`，
    /// 識別碼 `com.jd2logbook.<副檔名>`），雙擊預設由本 App 開啟（`LSHandlerRank` = Default）。
    static let diveSpecificExtensions: Set<String> = [
        "uddf", "ssrf", "sml", "sde", "dl7", "zxu", "zxl", "dlf",
    ]

    /// 系統已有宣告型別的通用副檔名：只加入「打開方式」（`LSHandlerRank` = Alternate），不改系統預設開啟程式。
    /// 型別識別碼經 `UTType(filenameExtension:)` 於 macOS 27.3 與 iOS 模擬器查證（2026-12-19；`.sql` 的 `org.iso.sql`
    /// 只在 macOS 有宣告、iOS 是動態型別 ⇒ 移到 `pickerOnlyExtensions`）。
    static let systemTypeIdentifiers: [String: String] = [
        "xml": "public.xml",
        "json": "public.json",
        "csv": "public.comma-separated-values-text",
        "txt": "public.plain-text",
        "zip": "public.zip-archive",
    ]

    /// 支援匯入、但這版**不**註冊為可開啟的副檔名：系統沒有宣告型別，且不是潛水專用
    /// （`.dat`／`.db`／`.sqlite`／`.sql` 很常見；`.fit` 也用於一般運動紀錄）——自行宣告會讓 Finder 把無關檔案的「種類」
    /// 也標成潛水紀錄檔。本專案決定（2026-12-19），待 PM 裁示；這些格式仍可從匯入頁選檔。
    static let pickerOnlyExtensions: Set<String> = ["fit", "dat", "db", "sqlite", "sql"]

    /// 從系統「打開方式」／分享收到的檔案若是系統交付的副本（iOS 放在 App 的 Documents 底下，如 `Documents/Inbox`），
    /// 匯入完就刪掉，避免累積、也避免進備份。使用者自己的原始檔（不在 App 容器內）不刪。
    static func isSystemDeliveredCopy(_ url: URL, documentsDirectory: URL) -> Bool {
        let file = url.standardizedFileURL.resolvingSymlinksInPath().path
        let docs = documentsDirectory.standardizedFileURL.resolvingSymlinksInPath().path
        return file.hasPrefix(docs.hasSuffix("/") ? docs : docs + "/")
    }
}
