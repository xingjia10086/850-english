import Foundation
import StoreKit

@MainActor
final class SubscriptionStore: ObservableObject {
    static let monthlyID = "com.basic850.english.premium.monthly"
    static let yearlyID = "com.basic850.english.premium.yearly"
    static let productIDs = [monthlyID, yearlyID]
    static let freeLevelLimit = 3

    @Published private(set) var products: [Product] = []
    @Published private(set) var isPremium = false
    @Published private(set) var isInTrial = false
    @Published private(set) var expirationDate: Date?
    @Published private(set) var activeProductID: String?
    @Published var isBusy = false
    @Published var statusMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                await self?.handle(update)
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func start() async {
        await loadProducts()
        await refreshEntitlements()
    }

    func canAccess(level: Int) -> Bool {
        isPremium || level <= Self.freeLevelLimit
    }

    var maxAccessibleLevel: Int {
        isPremium ? 15 : Self.freeLevelLimit
    }

    func loadProducts() async {
        do {
            products = try await Product.products(for: Self.productIDs).sorted { $0.price < $1.price }
            if products.isEmpty {
                statusMessage = "还没有加载到订阅商品。请确认 Scheme 已启用 Products.storekit，或已在 App Store Connect 创建对应商品。"
            }
        } catch {
            statusMessage = "无法加载订阅商品：\(error.localizedDescription)"
        }
    }

    func purchase(_ product: Product) async {
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                await handle(verification)
                statusMessage = isPremium ? "订阅已生效。" : "购买完成，但尚未获得会员权益。"
            case .userCancelled:
                statusMessage = "已取消购买。"
            case .pending:
                statusMessage = "购买正在等待批准。"
            @unknown default:
                statusMessage = "购买结果未知。"
            }
        } catch {
            statusMessage = "购买失败：\(error.localizedDescription)"
        }
    }

    func restore() async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isPremium ? "已恢复订阅。" : "没有找到可恢复的订阅。"
        } catch {
            statusMessage = "恢复购买失败：\(error.localizedDescription)"
        }
    }

    func refreshEntitlements() async {
        var premium = false
        var trial = false
        var latestExpiry: Date?
        var productID: String?

        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement else { continue }
            guard Self.productIDs.contains(transaction.productID) else { continue }
            if transaction.revocationDate != nil { continue }
            if let expiry = transaction.expirationDate, expiry < Date() { continue }
            premium = true
            productID = transaction.productID
            latestExpiry = transaction.expirationDate
            if transaction.offerType == .introductory {
                trial = true
            }
        }

        isPremium = premium
        isInTrial = trial
        expirationDate = latestExpiry
        activeProductID = productID
    }

    private func handle(_ verification: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = verification else { return }
        await transaction.finish()
        await refreshEntitlements()
    }
}
