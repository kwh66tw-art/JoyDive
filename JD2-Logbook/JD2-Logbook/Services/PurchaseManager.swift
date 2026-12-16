// PurchaseManager.swift — JD2-Logbook/Services/
// Week 11 — StoreKit 2 IAP：$1.99 買斷，移除廣告
//
// Product ID:  com.jd2logbook.premium
// 類型:        Non-Consumable（買斷）
// 功能解鎖:    isPremium == true → 隱藏廣告
//
// 架構說明：
//   - 使用 Swift 5.9 @Observable（iOS 17+）取代 ObservableObject + @Published
//   - View 側改用 @State var purchase = PurchaseManager.shared 觀察
//   - 修正：listenForTransactions() 對所有交易呼叫 finish()，防止 StoreKit 重複投遞
//   - 修正：isPremium 使用 UserDefaults 快取初始值，避免冷啟動閃爍

import Foundation
import StoreKit

// MARK: - UserDefaults Cache Key

private extension UserDefaults {
    static let premiumCacheKey = "com.jd2logbook.isPremiumCached"

    var cachedIsPremium: Bool {
        get { bool(forKey: Self.premiumCacheKey) }
        set { set(newValue, forKey: Self.premiumCacheKey) }
    }
}

// MARK: - PurchaseManager

@MainActor
@Observable
final class PurchaseManager {

    // MARK: Singleton
    static let shared = PurchaseManager()

    // MARK: Observable State
    //
    // @Observable 會自動追蹤所有 stored properties 的變化，
    // View 側使用 @State var pm = PurchaseManager.shared 即可訂閱更新。
    //
    // isPremium 初始值從 UserDefaults 讀取快取，冷啟動時付費用戶不會看到廣告閃爍。
    private(set) var isPremium: Bool = UserDefaults.standard.cachedIsPremium
    private(set) var isLoading     = false
    private(set) var premiumProduct: Product?

    /// 顯示用價格字串（含幣別符號、依 App Store 帳號所在地區）。
    /// nil = StoreKit 商品尚未載入完成——**本專案決定**：不回填任何寫死的幣別/金額
    /// （原本 `?? "$1.99"` 對非美元區使用者顯示的是錯的幣別＋錯的數字，且與真實
    /// 價格無從區分，屬送審合規風險，見 `app-store-submission-guide` skill §2.2／
    /// Guideline 2.3 Accurate Metadata）。呼叫端未載入時應顯示 loading 狀態或
    /// 「—」佔位，不得顯示任何幣別數字。
    var premiumPriceString: String? {
        Self.priceString(displayPrice: premiumProduct?.displayPrice)
    }

    /// 由商品的 `displayPrice` 決定要顯示的價格字串。
    ///
    /// 🔴 **抽成純函式的唯一理由是可測性**（2026-09-09，稽核發現②）。
    /// 這條規格真正危險的狀態是**商品尚未載入**（`displayPrice == nil`）——
    /// 此時若回傳任何寫死字串（例如舊版的 `?? "$1.99"`），非美元區使用者會看到
    /// 錯誤價格，屬送審合規風險。
    ///
    /// 但 `Product` 是 StoreKit 型別、**單元測試無法建構**，所以原本守這條規格的
    /// 測試只能寫成 `XCTSkipUnless(premiumProduct == nil)`——**StoreKit 一旦載入到
    /// 商品就整支跳過**。稽核實測：注入 `?? "$1.99"` 後 140 支測試全綠，
    /// 因為那支被 skip、而另一支「不變量」測試在商品已載入時 `??` 分支根本不觸發。
    /// **兩支測試的盲區是同一個狀態**，所以在該狀態下防護是 0 而不是 2。
    ///
    /// 把判斷抽到只吃 `String?` 的純函式後，「未載入」這個危險狀態
    /// **可以被直接、確定地測到**，不再依賴 StoreKit 的執行期行為。
    static func priceString(displayPrice: String?) -> String? {
        displayPrice
    }

    // MARK: Constants
    static let premiumProductID = "com.jd2logbook.premium"

    // MARK: Transaction Listener
    private var transactionListenerTask: Task<Void, Never>?

    #if DEBUG
    // MARK: - Debug-only ad override（僅供截圖/開發測試用）
    //
    // ⚠️ 不要綁在 isPremium 本身：先前版本的 Toggle getter 直接讀 isPremium，
    // 但 refreshPurchaseStatus() 每次啟動都會用 Transaction.currentEntitlements
    // 覆寫 isPremium，一旦這台裝置的 Apple ID 真的購買過（含 sandbox），
    // 開關會被強制打回 true 且永遠關不掉（見 docs/ADMOB_IAP_SETUP.md）。
    // 這裡改用完全獨立的 UserDefaults key + property，不經過 setIsPremium()，
    // refreshPurchaseStatus() 不會碰到它。
    private static let debugForceHideAdsKey = "DEBUG_forceHideAds"
    private(set) var debugForceHideAds: Bool = UserDefaults.standard.bool(forKey: debugForceHideAdsKey)

    func setDebugForceHideAds(_ value: Bool) {
        debugForceHideAds = value
        UserDefaults.standard.set(value, forKey: Self.debugForceHideAdsKey)
    }
    #endif

    // MARK: - Init

    private init() {
        // 必須在 app 啟動時立即建立監聽，確保不遺漏任何交易
        transactionListenerTask = Task { [weak self] in
            await self?.listenForTransactions()
        }
        Task {
            await loadProducts()
            await refreshPurchaseStatus()
        }
    }

    // deinit 已移除：
    //   PurchaseManager 是 singleton（static let shared），App 生命週期內永遠不會 deinit。
    //   Swift 6 中 deinit 強制 nonisolated，無法存取 @MainActor 屬性，
    //   且對 singleton 加 deinit 毫無意義。

    // MARK: - Load Products

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let products = try await Product.products(for: [Self.premiumProductID])
            premiumProduct = products.first(where: { $0.id == Self.premiumProductID })
        } catch {
            print("[PurchaseManager] loadProducts failed: \(error)")
        }
    }

    // MARK: - Purchase

    func purchase() async {
        if premiumProduct == nil { await loadProducts() }
        guard let product = premiumProduct else { return }
        await performPurchase(product)
    }

    private func performPurchase(_ product: Product) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else { return }
                await transaction.finish()
                setIsPremium(true)

            case .userCancelled:
                break

            case .pending:
                // Ask to Buy：父母核准後由 Transaction Listener 處理
                break

            @unknown default:
                break
            }
        } catch {
            print("[PurchaseManager] purchase failed: \(error)")
        }
    }

    // MARK: - Refresh Purchase Status

    func refreshPurchaseStatus() async {
        var foundPremium = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == Self.premiumProductID
               && transaction.revocationDate == nil {
                foundPremium = true
                break
            }
        }
        setIsPremium(foundPremium)
    }

    // MARK: - Transaction Listener
    //
    // ✅ Bug Fix：無論 productID 是否符合，都必須呼叫 finish()。
    //    若只在 premiumProductID 時 finish，其他未完成交易會讓 StoreKit
    //    在每次啟動或網路重連時反覆重送，造成背景阻塞與 App Store 審核被拒。

    private func listenForTransactions() async {
        for await result in Transaction.updates {
            let transaction: Transaction
            switch result {
            case .verified(let t):
                transaction = t
            case .unverified(let t, let error):
                // 稽核 R-01（2026-12-16）：驗證失敗的交易只結束、不改付費狀態——與 performPurchase／
                // refreshPurchaseStatus 一致（原本照樣 setIsPremium，等於未驗證也解鎖）。
                print("[PurchaseManager] Unverified transaction \(t.productID): \(error)")
                await t.finish()
                continue
            }

            // 先處理業務邏輯，再 finish（不可反轉順序）
            if transaction.productID == Self.premiumProductID {
                setIsPremium(transaction.revocationDate == nil)
            }

            // ✅ 對所有交易呼叫 finish，不論 productID
            await transaction.finish()
        }
    }

    // MARK: - Helpers

    private func setIsPremium(_ value: Bool) {
        isPremium = value
        UserDefaults.standard.cachedIsPremium = value
    }
}
