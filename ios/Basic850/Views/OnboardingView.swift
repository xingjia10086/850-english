import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var model: AppModel
    @State private var page = 0

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: page == 0 ? "text.book.closed.fill" : page == 1 ? "arrow.triangle.2.circlepath" : "crown.fill")
                .font(.system(size: 64))
                .foregroundStyle(AppTheme.teal)
                .accessibilityHidden(true)

            Text(title)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(AppTheme.ink)

            Text(subtitle)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 28)

            Spacer()

            Button(page == 2 ? "开始学习" : "继续") {
                if page < 2 {
                    page += 1
                } else {
                    progress.markOnboardingSeen()
                    model.showPaywall = true
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.teal)
            .controlSize(.large)
            .accessibilityIdentifier("onboarding_continue")

            if page == 2 {
                Button("先体验免费关卡") {
                    progress.markOnboardingSeen()
                }
                .accessibilityIdentifier("onboarding_skip")
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.cream.ignoresSafeArea())
    }

    private var title: String {
        switch page {
        case 0: return "Basic 850"
        case 1: return "学会之后还要记住"
        default: return "免费试用，再订阅"
        }
    }

    private var subtitle: String {
        switch page {
        case 0:
            return "用 Ogden Basic English 的核心词汇，按关卡练习听说读写。每天几分钟，就能把日常英语说清楚。"
        case 1:
            return "150 个精选词、例句和发音都在本地。学完一关后，到期词会进入每日复习、错词加练和闪卡。"
        default:
            return "前 3 关免费，含复习。之后可试用 7 天，解锁全部 15 关和完整记忆计划。可随时恢复购买。"
        }
    }
}
