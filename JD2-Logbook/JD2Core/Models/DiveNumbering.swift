// DiveNumbering.swift — JD2Core/Models/DiveNumbering.swift
// v1.5 潛水編號（Dive #）規則（PM 2026-12-12，`docs/decisions/D-2026-12-12-潛水編號規格.md`）
//
// 純函式：對呼叫端 fetch 好的 `[DiveLog]` 運算、直接改 `diveNumber`；存檔由呼叫端負責。
// 所有寫入路徑（啟動補號、匯入、備份還原、手動新增、編輯）都走這裡，不各自寫一份。

import Foundation
import SwiftData

enum DiveNumbering {

    /// 慶祝門檻（PM 2026-12-12 暫定；4＝完成 OW 課程）。遞增排列。
    static let milestones = [4, 10, 30, 50, 100, 200, 300, 500, 1000]

    /// 只有水肺紀錄編號（Q7「只算水肺」）。
    static func isEligible(_ dive: DiveLog) -> Bool { dive.diveModeValue == .scuba }

    /// 時間由舊到新；同時間以建立時間排序（排序穩定，結果可重現）。
    static func chronological(_ dives: [DiveLog]) -> [DiveLog] {
        dives.sorted { ($0.dateTime, $0.createdAt) < ($1.dateTime, $1.createdAt) }
    }

    /// 目前最大編號；沒有任何編號＝0。
    static func maxNumber(in dives: [DiveLog]) -> Int {
        dives.compactMap { isEligible($0) ? $0.diveNumber : nil }.max() ?? 0
    }

    // MARK: - 設定「自動編號」

    /// 設定頁「自動編號」開關（PM 2026-12-12：「在設定裡加一個『自動編號』的選項，有開啟才自動編序號」）。
    /// 關閉時：不補號、新增／匯入不帶號；使用者仍可手動填號，既有編號保留不清。
    static let autoNumberingKey = "diveNumbering.autoEnabled"
    /// 設定值還沒寫入時的後備值（正常情況下 `resolveAutoNumberingDefault` 在啟動時已寫入，用不到）。
    static let autoNumberingDefault = true
    static var isAutoNumberingEnabled: Bool {
        UserDefaults.standard.object(forKey: autoNumberingKey) as? Bool ?? autoNumberingDefault
    }

    /// 決定「自動編號」初始值（PM 2026-12-12：「首次安裝預設開啟，從舊版（沒這個功能的版本）升級則預設關閉」）。
    /// 只在設定**從未寫入**時寫一次；之後一律照使用者的選擇。
    /// - Parameter isUpgrade: 這次啟動前磁碟上已有資料檔（＝裝過舊版）。由 `DiveLogDatabase` 在開檔前判斷。
    static func resolveAutoNumberingDefault(isUpgrade: Bool, defaults: UserDefaults = .standard) {
        guard defaults.object(forKey: autoNumberingKey) == nil else { return }
        defaults.set(!isUpgrade, forKey: autoNumberingKey)
    }

    /// 補號：水肺且沒有編號者，依時間由舊到新接在目前最大編號之後（(b)「最大編號＋1」）；
    /// 非水肺的編號清掉（使用者把水肺改成自由潛水時）。
    /// - 升級後第一次開檔（全部 nil）⇒ 依時間編 1…N（(a)）。
    /// - 已有編號的紀錄**不動**（刪除不補號、手動跳號保留）。
    /// - `autoAssign` false（設定「自動編號」關閉）⇒ 只清非水肺的編號，不補號。
    /// - Returns: 有改動的筆數（0＝不用存檔）。
    @discardableResult
    static func assignMissing(in dives: [DiveLog], autoAssign: Bool = isAutoNumberingEnabled) -> Int {
        var next = maxNumber(in: dives) + 1
        var changed = 0
        for dive in chronological(dives) {
            if !isEligible(dive) {
                if dive.diveNumber != nil { dive.diveNumber = nil; changed += 1 }
            } else if autoAssign, dive.diveNumber == nil {
                dive.diveNumber = next
                next += 1
                changed += 1
            }
        }
        return changed
    }

    // MARK: - 慶祝

    /// `(oldMax, newMax]` 區間內最高的門檻；沒有＝nil。一次跨過多個門檻只慶祝最高的一個。
    static func milestone(from oldMax: Int, to newMax: Int) -> Int? {
        milestones.last { $0 > oldMax && $0 <= newMax }
    }

    /// 匯入的慶祝：匯入前沒有任何編號（第一次匯入）不慶祝（Q2）。
    static func importMilestone(previousMax: Int, newMax: Int) -> Int? {
        previousMax == 0 ? nil : milestone(from: previousMax, to: newMax)
    }

    // MARK: - 編輯

    enum EditOption: Equatable {
        /// 只改這一筆（只能改進前後兩筆之間的空號）
        case onlyThis
        /// 這筆之後（時間較晚）的每一筆加上同一個差值
        case shiftFollowing
    }

    /// 這筆前後（時間順序）最近的編號。
    static func neighbors(of dive: DiveLog, in dives: [DiveLog]) -> (previous: Int?, next: Int?) {
        let sorted = chronological(dives.filter(isEligible))
        guard let index = sorted.firstIndex(where: { $0 === dive }) else { return (nil, nil) }
        let previous = sorted[..<index].compactMap(\.diveNumber).max()
        let next = sorted[(index + 1)...].compactMap(\.diveNumber).min()
        return (previous, next)
    }

    /// 改成 `newNumber` 時可用的選項。
    /// - 空陣列：不合法（< 1，或 ≤ 前一筆的編號——編號依時間遞增，Q3）。
    /// - `[.onlyThis]`：後面沒有編號的紀錄，兩個選項結果相同，不用問。
    /// - 有後續紀錄時：`.shiftFollowing` 一定可用；`.onlyThis` 只在新編號仍小於下一筆時可用。
    static func allowedOptions(newNumber: Int, for dive: DiveLog, in dives: [DiveLog]) -> [EditOption] {
        guard newNumber >= 1 else { return [] }
        let (previous, next) = neighbors(of: dive, in: dives)
        if let previous, newNumber <= previous { return [] }
        guard let next else { return [.onlyThis] }
        return newNumber < next ? [.onlyThis, .shiftFollowing] : [.shiftFollowing]
    }

    /// 新增紀錄時手動填的編號檢查結果。
    enum NewNumberCheck: Equatable {
        case ok
        /// 不大於前一筆（依時間）的編號；附前一筆編號（沒有前一筆＝0，即輸入 < 1）。
        case notAbovePrevious(Int)
    }

    /// 新增紀錄手動填編號：只要大於前一筆（依時間）就合法；撞到後面的編號由 `insert` 往後推。
    /// `newDive` 尚未 insert 也可以（只用時間排序與身分比對）。
    static func checkNewNumber(_ number: Int, for newDive: DiveLog, existing: [DiveLog]) -> NewNumberCheck {
        let previous = neighbors(of: newDive, in: existing.filter { $0 !== newDive } + [newDive]).previous
        if number < 1 || number <= (previous ?? 0) { return .notAbovePrevious(previous ?? 0) }
        return .ok
    }

    /// 新增紀錄填入編號 `number`，後續（依時間）撞號的往後推，遇到空號就停。PM 2026-12-12 兩次補充：
    /// 「新增到未紀錄跳號的位置，後續編號不動」（#25–29 沒紀錄時新增 #26，原 #30 之後不動）；
    /// 「連續值，後面的序號就往後推；新值後有跳號，空[號]之後都不變動」。
    /// 例：既有 24、25、26、30，新增 #25（時間在 24 與 25 之間）⇒ 25→26、26→27，30 不動。
    /// 回傳被往後推的筆數。呼叫前應先 `checkNewNumber` 為 `.ok`。
    @discardableResult
    static func insert(number: Int, for newDive: DiveLog, existing: [DiveLog]) -> Int {
        newDive.diveNumber = number
        let sorted = chronological((existing.filter { $0 !== newDive } + [newDive]).filter(isEligible))
        guard let index = sorted.firstIndex(where: { $0 === newDive }) else { return 0 }
        var floor = number
        var shifted = 0
        for later in sorted[(index + 1)...] {
            guard let current = later.diveNumber else { continue }
            if current > floor { break }        // 空號：之後都不動
            floor += 1
            later.diveNumber = floor
            shifted += 1
        }
        return shifted
    }

    /// 套用編號修改。`.shiftFollowing`：PM 例——#1 改 #61 ⇒ 之後每筆 +60；#25 改 #28 ⇒ #1–#24 不變、原 #25 之後 +3。
    /// 呼叫前應先用 `allowedOptions` 確認選項合法。
    static func apply(newNumber: Int, to dive: DiveLog, in dives: [DiveLog], option: EditOption) {
        if option == .shiftFollowing, let old = dive.diveNumber {
            let delta = newNumber - old
            let sorted = chronological(dives.filter(isEligible))
            if delta != 0, let index = sorted.firstIndex(where: { $0 === dive }) {
                for later in sorted[(index + 1)...] {
                    if let number = later.diveNumber { later.diveNumber = number + delta }
                }
            }
        }
        dive.diveNumber = newNumber
    }

    // MARK: - 資料庫

    /// 全部紀錄（不排序；規則函式自己排）。讀取失敗＝空陣列（編號是附加資訊，不擋主流程）。
    @MainActor
    static func allDives(in context: ModelContext) -> [DiveLog] {
        (try? context.fetch(FetchDescriptor<DiveLog>())) ?? []
    }
}
