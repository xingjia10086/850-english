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
                    LabeledContent("已完成关卡", value: "\(progress.stats.lastCompletedLevel) / 15")
                }

                Section("会员") {
                    LabeledContent("状态", value: membershipText)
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
                    Text("Basic 850 是独立的 iOS 学习应用，课程内容离线可用。Android 版仍保留在仓库的原有目录中。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
