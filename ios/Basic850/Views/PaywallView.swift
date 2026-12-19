import StoreKit
import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var subscriptions: SubscriptionStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Basic 850 Premium")
                        .font(.largeTitle.bold())
                        .accessibilityIdentifier("paywall_title")
                    Text("先免费试用 7 天。付费后，每日复习、错词加练和闪卡会覆盖全部 150 个核心词。")
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 10) {
                        feature("全部 15 关，覆盖完整 150 词路径")
                        feature("每日间隔复习：到期词自动回到今日任务")
                        feature("错词加练与闪卡，专攻容易忘的词")
                        feature("全部 150 词进入每日复习计划")
                        feature("可选 Gemini 伴聊与语法教练")
                        feature("可随时在系统设置中管理或取消订阅")
                    }
                    .padding()
                    .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 18))

                    if subscriptions.products.isEmpty {
                        Text(subscriptions.statusMessage ?? "正在加载订阅商品…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("paywall_status")
                    } else {
                        ForEach(subscriptions.products, id: \.id) { product in
                            productButton(product)
                        }
                    }

                    Button("恢复购买") {
                        Task { await subscriptions.restore() }
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("restore_purchases")

                    if let message = subscriptions.statusMessage, !subscriptions.products.isEmpty {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("paywall_status")
                    }

                    Text("付款将记入 Apple ID。订阅会自动续期，可随时在系统设置中管理或取消。")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 16) {
                        Link("隐私政策", destination: LegalLinks.privacy)
                        Link("使用条款", destination: LegalLinks.terms)
                    }
                    .font(.caption)
                    .accessibilityIdentifier("paywall_legal_links")
                }
                .padding(24)
            }
            .background(AppTheme.cream.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                        .accessibilityIdentifier("paywall_close")
                }
            }
            .task {
                await subscriptions.loadProducts()
            }
        }
    }

    private func feature(_ text: String) -> some View {
        Label(text, systemImage: "checkmark.circle.fill")
            .foregroundStyle(AppTheme.ink)
    }

    private func productButton(_ product: Product) -> some View {
        Button {
            Task { await subscriptions.purchase(product) }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(product.displayName).font(.headline)
                    Spacer()
                    Text(product.displayPrice).font(.headline)
                }
                Text(trialText(for: product))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.teal, in: RoundedRectangle(cornerRadius: 16))
            .foregroundStyle(.white)
        }
        .disabled(subscriptions.isBusy)
        .accessibilityIdentifier("purchase_\(product.id)")
    }

    private func trialText(for product: Product) -> String {
        if let offer = product.subscription?.introductoryOffer, offer.paymentMode == .freeTrial {
            return "含 \(offer.period.value) \(periodName(offer.period.unit)) 免费试用，随后 \(product.displayPrice)"
        }
        return product.description
    }

    private func periodName(_ unit: Product.SubscriptionPeriod.Unit) -> String {
        switch unit {
        case .day: return "天"
        case .week: return "周"
        case .month: return "个月"
        case .year: return "年"
        @unknown default: return ""
        }
    }
}
