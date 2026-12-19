//
//  JD2_LogbookApp.swift
//  JD2-Logbook
//
//  Created by Kevin on 2026/5/17.
//

import SwiftUI
import SwiftData
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

@main
struct JD2_LogbookApp: App {

    @State private var languageManager = AppLanguageManager()
    /// v1.5（E2）：從系統開啟的檔案（Finder 雙擊／分享）⇒ 匯入分頁處理。
    @State private var openFileRequest = OpenFileRequest()

    init() {
        #if canImport(GoogleMobileAds)
        // v1.2：DEBUG build 已改用 Google 官方測試 Ad Unit ID（見 AdBannerView.swift
        // 的 AdUnitID），不需要再靠 testDeviceIdentifiers 註冊特定裝置——原本那個做法
        // 每次整個刪除重裝 App 後裝置 ID 就會變，追著加裝置 ID 沒有意義。
        MobileAds.shared.start { _ in }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            // v1.3（D2）：資料庫打不開 ⇒ 只顯示錯誤頁（不載入日誌、不寫入），磁碟上的資料檔保持原樣。
            Group {
                if let error = DiveLogDatabase.shared.openError {
                    DatabaseOpenErrorView()
                        .onAppear { print("[Database] 開啟失敗，已保留資料檔：\(error)") }
                } else {
                    MainTabView()
                }
            }
            .environment(languageManager)
            .environment(\.locale, languageManager.locale)
            .environment(openFileRequest)
            .onOpenURL { url in openFileRequest.receive(url) }
            #if os(macOS)
            // macOS：已開啟的視窗接手外部開檔，不另開新視窗（未加時 Finder 開檔會多開一個視窗，2026-12-19 實測）。
            .handlesExternalEvents(preferring: ["*"], allowing: ["*"])
            #endif
        }
        .modelContainer(DiveLogDatabase.shared.modelContainer)
        #if os(macOS)
        // 視窗最小尺寸 = 內容最小尺寸，讓各 pane 宣告的 minWidth/minHeight
        // 真正生效（否則視窗會無視 min 直接縮小並裁切內容）
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1280, height: 800)
        #endif
    }
}
