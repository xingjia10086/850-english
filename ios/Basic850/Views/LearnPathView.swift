import SwiftUI

struct LearnPathView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var subscriptions: SubscriptionStore
    @State private var previewLevel: Int?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    statsBanner
                    Text("Ogden 850 基础词路径")
                        .font(.headline)
                        .foregroundStyle(AppTheme.teal)
                        .padding(.horizontal, 4)

                    ForEach(LevelInfo.all) { level in
                        levelRow(level)
                    }
                }
                .padding(20)
            }
            .background(AppTheme.cream.ignoresSafeArea())
            .navigationTitle("学习")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.showPaywall = true
                    } label: {
                        Label(subscriptions.isPremium ? "会员" : "试用", systemImage: "crown")
                    }
                    .accessibilityIdentifier("open_paywall")
                }
            }
            .sheet(item: Binding(
                get: { previewLevel.map { LevelPreview(id: $0) } },
                set: { previewLevel = $0?.id }
            )) { preview in
                LevelPreviewSheet(level: preview.id)
            }
        }
    }

    private var statsBanner: some View {
        HStack {
            stat(icon: "flame.fill", title: "连续", value: "\(progress.stats.streak) 天", color: .orange)
            Spacer()
            stat(icon: "star.fill", title: "积分", value: "\(progress.stats.xp) XP", color: AppTheme.gold)
            Spacer()
            stat(icon: "circle.hexagongrid.fill", title: "金币", value: "\(progress.stats.goldCoins)", color: .yellow)
        }
        .padding(16)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
    }

    private func stat(icon: String, title: String, value: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.headline)
            }
        }
    }

    private func levelRow(_ level: LevelInfo) -> some View {
        let unlockedByProgress = level.id <= progress.stats.lastCompletedLevel + 1
        let lockedByPaywall = !subscriptions.canAccess(level: level.id)
        let completed = level.id <= progress.stats.lastCompletedLevel
        let enabled = unlockedByProgress || lockedByPaywall

        return Button {
            if lockedByPaywall {
                model.showPaywall = true
            } else if unlockedByProgress {
                previewLevel = level.id
            }
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(completed ? AppTheme.gold : (unlockedByProgress && !lockedByPaywall ? AppTheme.teal : Color.gray.opacity(0.35)))
                        .frame(width: 56, height: 56)
                    if completed {
                        Image(systemName: "checkmark")
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                    } else if lockedByPaywall {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.white)
                    } else {
                        Text("\(level.id)")
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("第 \(level.id) 关 · \(level.title)")
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                    Text(lockedByPaywall ? "会员关卡 · 可免费试用" : level.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .opacity(enabled || completed ? 1 : 0.55)
        }
        .disabled(!unlockedByProgress && !lockedByPaywall)
        .accessibilityIdentifier("level_node_\(level.id)")
    }
}

private struct LevelPreview: Identifiable {
    let id: Int
}

struct LevelPreviewSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let level: Int

    var body: some View {
        NavigationStack {
            List(WordCatalog.words(forLevel: level)) { word in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(word.word).font(.headline)
                        Text(word.ipa).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Text(word.translation).foregroundStyle(AppTheme.teal)
                    }
                    Text(word.exampleSentence).font(.subheadline)
                    Text(word.exampleTranslation).font(.caption).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("第 \(level) 关词汇")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("返回") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("开始练习") {
                        dismiss()
                        model.startLesson(level: level)
                    }
                    .accessibilityIdentifier("start_lesson_button")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
