import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var subscriptions: SubscriptionStore

    var body: some View {
        NavigationStack {
            Form {
                Section("学习进度") {
                    LabeledContent("连续学习", value: "\(progress.stats.streak) 天")
                    LabeledContent("积分", value: "\(progress.stats.xp) XP")
                    LabeledContent("金币", value: "\(progress.stats.goldCoins)")
                    LabeledContent("已完成关卡", value: "\(progress.stats.lastCompletedLevel) / 15")
                    LabeledContent("已学单词", value: "\(progress.learnedCount(maxLevel: model.maxAccessibleLevel)) / \(progress.accessibleWordCount(maxLevel: model.maxAccessibleLevel))")
                    LabeledContent("已掌握", value: "\(progress.masteredCount(maxLevel: model.maxAccessibleLevel))")
                    LabeledContent("今日复习", value: "\(progress.stats.reviewsDoneToday)")
                    LabeledContent("到期待复习", value: "\(progress.dueWords(maxLevel: model.maxAccessibleLevel).count)")
                }

                Section("会员") {
                    LabeledContent("状态", value: membershipText)
                    Text(subscriptions.isPremium ? "会员可复习全部 15 关词汇，并使用完整错词本与闪卡。" : "免费版可学习并复习前 3 关。开通后，复习范围扩展到全部 150 词。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if let expiry = subscriptions.expirationDate {
                        LabeledContent("到期", value: expiry.formatted(date: .abbreviated, time: .omitted))
                    }
                    Button("查看订阅方案") { model.showPaywall = true }
                        .accessibilityIdentifier("profile_open_paywall")
                    Button("恢复购买") {
                        Task { await subscriptions.restore() }
                    }
                    .accessibilityIdentifier("profile_restore")
                }

                Section("可选 Gemini") {
                    SecureField("粘贴你自己的 Gemini API Key", text: $model.geminiKeyDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("gemini_key_field")
                    Button("保存到钥匙串") { model.saveGeminiKey() }
                    Text("密钥只保存在本机钥匙串，不会写进安装包。未填写时，伴聊和评阅走离线模式。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("关于") {
                    Text("Basic 850 帮助你学习 Ogden 基础英语核心词。课程、复习和离线练习都可以在没有网络时使用。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Link("隐私政策", destination: LegalLinks.privacy)
                    Link("使用条款", destination: LegalLinks.terms)
                    Link("支持与反馈", destination: LegalLinks.support)
                }
            }
            .navigationTitle("我的")
        }
    }

    private var membershipText: String {
        if subscriptions.isInTrial { return "免费试用中" }
        if subscriptions.isPremium { return "已订阅" }
        return "免费版 · 前 3 关"
    }
}
