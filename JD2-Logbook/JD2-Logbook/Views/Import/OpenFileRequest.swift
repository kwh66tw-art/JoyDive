// OpenFileRequest.swift — JD2-Logbook/Views/Import/
// v1.5（PM 2026-12-19，E2）：從系統開啟檔案（macOS Finder 雙擊／「打開方式」、iOS「檔案」App 分享）
// ⇒ App 收到 URL（`onOpenURL`）⇒ 切到匯入分頁，交給 `ImportWizardView` 走與選檔相同的匯入流程。
// 比照 `MapFocusRequest`：放在環境裡，處理者取走即清空。

import Foundation
import Observation

@Observable
final class OpenFileRequest {
    /// 待匯入的檔案；`ImportWizardView` 取走後清空。匯入進行中收到的檔案留到下一輪。
    private(set) var pendingURLs: [URL] = []

    func receive(_ url: URL) {
        guard url.isFileURL else { return }
        pendingURLs.append(url)
    }

    /// 取走全部待匯入檔案（取走即清空，同一批只處理一次）。
    func take() -> [URL] {
        defer { pendingURLs = [] }
        return pendingURLs
    }
}
