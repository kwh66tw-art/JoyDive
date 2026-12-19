// ImportFileTypesTests.swift — JD2-LogbookTests
// v1.5（PM 2026-12-19，E2）：系統「打開方式」直接匯入——Info.plist 宣告必須與匯入支援的副檔名一致，
// 識別碼用自家前綴、對外描述不含品牌（總指揮 12-19 法務要求）。

import XCTest
import UniformTypeIdentifiers
@testable import JoyDive_

final class ImportFileTypesTests: XCTestCase {

    private var info: [String: Any] { Bundle.main.infoDictionary ?? [:] }

    private var importedTypes: [[String: Any]] {
        info["UTImportedTypeDeclarations"] as? [[String: Any]] ?? []
    }

    private var documentTypes: [[String: Any]] {
        info["CFBundleDocumentTypes"] as? [[String: Any]] ?? []
    }

    private func contentTypes(rank: String) -> Set<String> {
        Set(documentTypes.filter { $0["LSHandlerRank"] as? String == rank }
            .flatMap { $0["LSItemContentTypes"] as? [String] ?? [] })
    }

    /// 宣告的副檔名＝支援匯入的副檔名扣掉「只能選檔」的那幾個。
    func testDeclaredExtensionsMatchSupportedExtensions() {
        let imported = importedTypes.flatMap {
            (($0["UTTypeTagSpecification"] as? [String: Any])?["public.filename-extension"] as? [String]) ?? []
        }
        XCTAssertEqual(Set(imported), ImportFileTypes.diveSpecificExtensions, "自行宣告的＝潛水專用副檔名")
        XCTAssertEqual(imported.count, Set(imported).count, "不重複宣告")

        let declared = ImportFileTypes.diveSpecificExtensions.union(ImportFileTypes.systemTypeIdentifiers.keys)
        XCTAssertEqual(declared, ImportFileTypes.extensions.subtracting(ImportFileTypes.pickerOnlyExtensions))
        XCTAssertTrue(ImportFileTypes.pickerOnlyExtensions.isSubset(of: ImportFileTypes.extensions))
    }

    /// 潛水專用 ⇒ Default；系統型別 ⇒ Alternate（不搶系統預設開啟程式）。
    func testHandlerRanks() {
        let ownIDs = Set(ImportFileTypes.diveSpecificExtensions.map { "com.jd2logbook.\($0)" })
        XCTAssertEqual(contentTypes(rank: "Default"), ownIDs)
        XCTAssertEqual(contentTypes(rank: "Alternate"), Set(ImportFileTypes.systemTypeIdentifiers.values))
        XCTAssertEqual(documentTypes.count, 2)
    }

    /// 自行宣告的型別：識別碼自家前綴、描述只有中性的「Dive Log File」（Finder「種類」欄會顯示）。
    func testImportedTypesUseOwnPrefixAndNeutralDescription() {
        XCTAssertEqual(importedTypes.count, ImportFileTypes.diveSpecificExtensions.count)
        for type in importedTypes {
            let id = type["UTTypeIdentifier"] as? String ?? ""
            XCTAssertTrue(id.hasPrefix("com.jd2logbook."), id)
            XCTAssertEqual(type["UTTypeDescription"] as? String, "Dive Log File", id)
        }
        for docType in documentTypes {
            XCTAssertEqual(docType["CFBundleTypeName"] as? String, "Dive Log File")
        }
    }

    /// 執行期真的認得：副檔名對應到自家宣告的型別（plist 寫錯鍵名時這裡會變成 dyn.*）。
    func testRuntimeResolvesDeclaredTypes() {
        for ext in ImportFileTypes.diveSpecificExtensions {
            XCTAssertEqual(UTType(filenameExtension: ext)?.identifier, "com.jd2logbook.\(ext)", ext)
        }
        for (ext, id) in ImportFileTypes.systemTypeIdentifiers {
            XCTAssertEqual(UTType(filenameExtension: ext)?.identifier, id, ext)
        }
    }

    /// 系統交付到 App Documents 底下的副本才刪；使用者自己的檔案、名稱相近的資料夾不刪。
    func testIsSystemDeliveredCopy() {
        let docs = URL(fileURLWithPath: "/tmp/app/Documents")
        XCTAssertTrue(ImportFileTypes.isSystemDeliveredCopy(URL(fileURLWithPath: "/tmp/app/Documents/Inbox/a.uddf"), documentsDirectory: docs))
        XCTAssertFalse(ImportFileTypes.isSystemDeliveredCopy(URL(fileURLWithPath: "/tmp/user/Downloads/a.uddf"), documentsDirectory: docs))
        XCTAssertFalse(ImportFileTypes.isSystemDeliveredCopy(URL(fileURLWithPath: "/tmp/app/Documents2/a.uddf"), documentsDirectory: docs))
    }

    func testOpenFileRequestTakeClears() {
        let request = OpenFileRequest()
        request.receive(URL(fileURLWithPath: "/tmp/a.uddf"))
        request.receive(URL(string: "https://example.com/a.uddf")!)
        XCTAssertEqual(request.pendingURLs.count, 1, "只收檔案 URL")
        XCTAssertEqual(request.take().map(\.lastPathComponent), ["a.uddf"])
        XCTAssertTrue(request.pendingURLs.isEmpty)
    }
}
