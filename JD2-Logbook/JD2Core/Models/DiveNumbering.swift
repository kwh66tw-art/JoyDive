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

    /// 補號：水肺且沒有編號者，依**時間位置**編號——「時間在它前面那一筆的編號＋1」，
    /// 後面撞號的連號往後推一號，遇到空號就停（同 `insert`）。非水肺的編號清掉（使用者把水肺改成自由潛水時）。
    /// PM 2026-12-13：「相隔序號，序號小一定要比序號大的時間早，否則無法存檔」——12-12 (b) 的「最大編號＋1」
    /// 補登較早的潛水時會變成「時間早、編號大」，改為依時間位置。例：既有 #10（1/10）、#11（2/10），
    /// 補 1/15 ⇒ #11，原 2/10 的 #11 ⇒ #12，之後連號依序往後推到空號為止（PM 2026-12-13 逐字例）。
    /// - 時間是最新的一筆 ⇒ 結果同「最大編號＋1」。
    /// - 升級後第一次開檔（全部 nil）⇒ 依時間編 1…N（(a)）。
    /// - 刪除不補號、空號保留；已有編號只有在撞號時才往後推。
    /// - `autoAssign` false（設定「自動編號」關閉）⇒ 只清非水肺的編號，不補號。
    /// - Returns: 有改動的筆數（0＝不用存檔）。
    @discardableResult
    static func assignMissing(in dives: [DiveLog], autoAssign: Bool = isAutoNumberingEnabled) -> Int {
        var changed = 0
        for dive in dives where !isEligible(dive) && dive.diveNumber != nil {
            dive.diveNumber = nil
            changed += 1
        }
        guard autoAssign else { return changed }
        let sorted = chronological(dives.filter(isEligible))
        var previous = 0                       // 目前位置之前的最大編號
        for (index, dive) in sorted.enumerated() {
            if let number = dive.diveNumber {
                previous = max(previous, number)
                continue
            }
            previous += 1
            dive.diveNumber = previous
            changed += 1
            var floor = previous
            for later in sorted[(index + 1)...] {
                guard let current = later.diveNumber else { continue }
                if current > floor { break }   // 空號：之後都不動
                floor += 1
                later.diveNumber = floor
                changed += 1
            }
        }
        return changed
    }

    /// 全部水肺紀錄依日期時間從 #1 重新連續編號（外部稽核 R-09④，PM 2026-12-19：打開「自動編號」時
    /// 既有編號順序顛倒 ⇒ 問使用者「沿用原來編號」或「依日期時間重新編號（從 #1）」，這是後者）。
    /// 非水肺的編號一併清掉（同 `assignMissing`）。回傳有改動的筆數。
    @discardableResult
    static func renumberAllByDate(in dives: [DiveLog]) -> Int {
        var changed = 0
        for dive in dives where !isEligible(dive) && dive.diveNumber != nil {
            dive.diveNumber = nil
            changed += 1
        }
        for (index, dive) in chronological(dives.filter(isEligible)).enumerated() where dive.diveNumber != index + 1 {
            dive.diveNumber = index + 1
            changed += 1
        }
        return changed
    }

    /// 既有編號的快照（`persistentModelID` → 編號），配合 `firstShiftedNumber` 找出這次從哪一號開始往後推。
    static func numberSnapshot(of dives: [DiveLog]) -> [PersistentIdentifier: Int] {
        var snapshot: [PersistentIdentifier: Int] = [:]
        for dive in dives { if let number = dive.diveNumber { snapshot[dive.persistentModelID] = number } }
        return snapshot
    }

    /// 快照之後被往後推的既有紀錄中，原本最小的編號；沒有人被推＝nil。
    /// PM 2026-12-14：匯入／新增留空／改回水肺依日期插號時，沒有空號可插 ⇒ 往後推＋跳訊息提醒，
    /// 訊息寫「原本 #N 與之後的潛水已依序重新編號」（PM 第二次 12-14 裁示的措辭）。
    static func firstShiftedNumber(since snapshot: [PersistentIdentifier: Int], in dives: [DiveLog]) -> Int? {
        dives.compactMap { dive -> Int? in
            guard isEligible(dive), let old = snapshot[dive.persistentModelID], dive.diveNumber != old else { return nil }
            return old
        }.min()
    }

    /// 新增頁編號欄的灰字提示：留空存檔時會拿到的編號＝時間在 `date` 之前（含同時間）的最大編號＋1。
    static func suggestedNumber(at date: Date, in dives: [DiveLog]) -> Int {
        (dives.filter { isEligible($0) && $0.dateTime <= date }.compactMap(\.diveNumber).max() ?? 0) + 1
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
        /// 緊接在後的連號一起加上同一個差值，遇到空號就停；改大後撞號的再往後推到空號為止（見 `apply`）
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

    /// 新增：填的編號等於下一筆（依時間），但前一筆與下一筆之間還有沒人用的號碼 ⇒ 回傳最小的空號（前一筆＋1）與下一筆編號；否則 nil。
    /// PM 2026-12-14：#19、空號、#21 之間填 #21 ⇒ 擋下並提示 #20。前後是連號 ⇒ nil，照舊撞號往後推。
    static func freeNumberBeforeNext(number: Int, for dive: DiveLog, in dives: [DiveLog]) -> (free: Int, next: Int)? {
        let (previous, next) = neighbors(of: dive, in: dives)
        guard let next, number == next else { return nil }
        let free = (previous ?? 0) + 1
        return free < next ? (free, next) : nil
    }

    /// 編輯（日期沒改）改成 `number` 時，撞到或超過下一筆的檢查。PM 2026-12-14「1、2 照建議改」：
    /// - 原編號後面**緊接**下一筆（原 #20、下一筆 #21）⇒ `.ok`：照 12-13「後續依序變動」可以往後推，不看空號
    ///   （否則 #18、空號、#20、#21 把 #20 改 #21 會被誤擋、還提示比原號小的 #19）。
    /// - 原編號與下一筆之間**隔著空號** ⇒ 比照新增：等於下一筆 ⇒ `.gapBeforeNext`，提示緊接原號的空號；
    ///   大於下一筆 ⇒ `.aboveNext`（否則 #20、空號、#22 改 #23 會把 #22 之後推走、多出三個空號）。
    /// - 沒撞到下一筆 ⇒ `.ok`（其餘由 `allowedOptions` 判斷）。
    static func checkEditNumber(_ number: Int, for dive: DiveLog, in dives: [DiveLog]) -> NewNumberCheck {
        let (previous, next) = neighbors(of: dive, in: dives)
        guard let next, number >= next else { return .ok }
        if let old = dive.diveNumber, next == old + 1 { return .ok }
        let free = dive.diveNumber.map { $0 + 1 } ?? ((previous ?? 0) + 1)
        if number == next { return free < next ? .gapBeforeNext(free: free, next: next) : .ok }
        return .aboveNext(next)
    }

    /// 編號順序檢查（設定頁開發工具，PM 2026-12-14）：依時間排序後，編號沒有比時間在它前面的編號大的水肺紀錄
    /// （順序顛倒或重號）。回傳（前一筆編號、前一筆時間、這筆編號、這筆時間），依時間排序。唯讀，不改資料。
    static func orderViolations(in dives: [DiveLog]) -> [(earlierNumber: Int, earlierDate: Date, laterNumber: Int, laterDate: Date)] {
        let numbered = chronological(dives.filter(isEligible)).filter { $0.diveNumber != nil }
        var result: [(earlierNumber: Int, earlierDate: Date, laterNumber: Int, laterDate: Date)] = []
        for (earlier, later) in zip(numbered, numbered.dropFirst()) {
            guard let a = earlier.diveNumber, let b = later.diveNumber, b <= a else { continue }
            result.append((a, earlier.dateTime, b, later.dateTime))
        }
        return result
    }

    /// 改成 `newNumber` 時可用的選項。
    /// - 空陣列：不合法（< 1，或 ≤ 前一筆的編號——編號依時間遞增，Q3）。
    /// - `[.shiftFollowing]`：新編號 ≥ 下一筆（撞號），只能往後推。
    /// - `[.onlyThis, .shiftFollowing]`：沒撞號、且下一筆緊接在原編號之後（原 #30、下一筆 #31）——
    ///   兩個選項結果不同，要問。
    /// - `[.onlyThis]`：其他情況（後面沒有編號、或原編號之後就是空號）——兩個選項結果相同，不用問。
    static func allowedOptions(newNumber: Int, for dive: DiveLog, in dives: [DiveLog]) -> [EditOption] {
        guard newNumber >= 1 else { return [] }
        let (previous, next) = neighbors(of: dive, in: dives)
        if let previous, newNumber <= previous { return [] }
        guard let next else { return [.onlyThis] }
        if newNumber >= next { return [.shiftFollowing] }
        if let old = dive.diveNumber, next == old + 1 { return [.onlyThis, .shiftFollowing] }
        return [.onlyThis]
    }

    /// 新增紀錄時手動填的編號檢查結果。
    enum NewNumberCheck: Equatable {
        case ok
        /// 不大於前一筆（依時間）的編號；附前一筆編號（沒有前一筆＝0，即輸入 < 1）。
        case notAbovePrevious(Int)
        /// 大於下一筆（依時間）的編號；附下一筆編號。存進去會變成「時間較早、編號較大」，
        /// 違反 PM 2026-12-13「每一個連續序號，序號小一定要比序號大的時間早，否則無法存檔」。
        case aboveNext(Int)
        /// 等於下一筆，但前一筆與下一筆之間還有空號；附第一個空號與下一筆編號。
        /// PM 2026-12-14（選「擋下並提示可用 #20」）：#19、空號、#21 之間新增填 #21 ⇒ 不推，提示改填 #20。
        /// 前後是連號（沒空號）時維持撞號往後推（PM 2026-12-13）。
        case gapBeforeNext(free: Int, next: Int)
    }

    /// 新增紀錄手動填編號：必須「大於前一筆、且不大於下一筆」（依時間）。
    /// 等於下一筆＝撞號，由 `insert` 往後推（PM 2026-12-12 補充二）；大於下一筆擋下（PM 2026-12-13）；
    /// 等於下一筆但前面有空號 ⇒ 擋下、提示空號（PM 2026-12-14）。
    /// `newDive` 尚未 insert 也可以（只用時間排序與身分比對）。
    static func checkNewNumber(_ number: Int, for newDive: DiveLog, existing: [DiveLog]) -> NewNumberCheck {
        let (previous, next) = neighbors(of: newDive, in: existing.filter { $0 !== newDive } + [newDive])
        if number < 1 || number <= (previous ?? 0) { return .notAbovePrevious(previous ?? 0) }
        if let next, number > next { return .aboveNext(next) }
        if let gap = freeNumberBeforeNext(number: number, for: newDive, in: existing.filter { $0 !== newDive } + [newDive]) {
            return .gapBeforeNext(free: gap.free, next: gap.next)
        }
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

    /// 套用編號修改。
    /// `.shiftFollowing`（PM 2026-12-13 修正 12-12 的「之後每筆加同一差值」：**空號之後不動**）：
    /// 1. 緊接在原編號之後的連號（原 #58 ⇒ #59、#60…直到第一個空號）一起加上同一個差值；
    /// 2. 改大時，連號之後若還有撞號的，比照新增往後推一號，遇到空號就停（同 `insert`）。
    /// 例：既有 58、59、60、65、72，#58 改 #59 ⇒ 59→60、60→61，65、72 不動（PM 2026-12-13 真機回報）。
    /// 中間沒有空號時結果與 12-12 例子相同：#1 改 #61 ⇒ 後面每筆 +60；#25 改 #28 ⇒ 原 #25 之後 +3。
    /// 改小：#30 改 #26、後面 31–35 連號、37 起 ⇒ 31–35 變 27–31，37 之後不動。
    /// 呼叫前應先用 `allowedOptions` 確認選項合法。
    static func apply(newNumber: Int, to dive: DiveLog, in dives: [DiveLog], option: EditOption) {
        let old = dive.diveNumber
        dive.diveNumber = newNumber
        guard option == .shiftFollowing else { return }
        let sorted = chronological(dives.filter(isEligible))
        guard let index = sorted.firstIndex(where: { $0 === dive }) else { return }
        var runNext = old.map { $0 + 1 }      // 連號中下一筆應有的原編號；nil＝連號已結束
        let delta = newNumber - (old ?? newNumber)
        var floor = newNumber                 // 目前已用到的最大編號
        for later in sorted[(index + 1)...] {
            guard let current = later.diveNumber else { continue }
            if let expected = runNext, current == expected {
                later.diveNumber = current + delta
                runNext = expected + 1
            } else {
                runNext = nil
                if current > floor { break }  // 空號：之後都不動
                later.diveNumber = floor + 1
            }
            floor = later.diveNumber ?? floor
        }
    }

    // MARK: - 資料庫

    /// 全部紀錄（不排序；規則函式自己排）。讀取失敗＝空陣列（編號是附加資訊，不擋主流程）。
    @MainActor
    static func allDives(in context: ModelContext) -> [DiveLog] {
        (try? context.fetch(FetchDescriptor<DiveLog>())) ?? []
    }
}
