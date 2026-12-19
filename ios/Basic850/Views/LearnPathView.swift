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
                    todayCard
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
            .onAppear { progress.refreshTodayIfNeeded() }
        }
    }

    private var todayReviewCount: Int {
        progress.reviewQueue(maxLevel: model.maxAccessibleLevel).count
    }

    private var weakCount: Int {
        progress.weakWords(maxLevel: model.maxAccessibleLevel).count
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

    private var todayCard: some View {
        let learned = progress.learnedCount(maxLevel: model.maxAccessibleLevel)
        let total = progress.accessibleWordCount(maxLevel: model.maxAccessibleLevel)
        let nextLevel = min(progress.stats.lastCompletedLevel + 1, 15)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("今日学习")
                        .font(.title3.bold())
                        .foregroundStyle(AppTheme.ink)
                    Text("先复习到期词，再闯下一关。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Gauge(value: Double(min(progress.todayCompletedUnits, progress.stats.dailyGoal)), in: 0...Double(progress.stats.dailyGoal)) {
                    EmptyView()
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(AppTheme.teal)
                .frame(width: 52, height: 52)
            }

            HStack(spacing: 10) {
                metric("待复习", "\(todayReviewCount)")
                metric("错词", "\(weakCount)")
                metric("已学", "\(learned)/\(total)")
            }

            Button {
                if todayReviewCount > 0 {
                    model.startStudy(.dailyReview)
                } else {
                    previewLevel = min(nextLevel, model.maxAccessibleLevel)
                }
            } label: {
                Label(todayReviewCount > 0 ? "开始今日复习 · \(todayReviewCount) 词" : "继续第 \(min(nextLevel, 15)) 关", systemImage: todayReviewCount > 0 ? "arrow.triangle.2.circlepath" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.teal)
            .controlSize(.large)
            .accessibilityIdentifier("start_review_button")

            HStack {
                Button("错词加练") {
                    if weakCount > 0 {
                        model.startStudy(.weakWords)
                    }
                }
                .disabled(weakCount == 0)
                .accessibilityIdentifier("start_weak_button")

                Spacer()

                Button("闪卡记忆") {
                    model.startStudy(.flashcards)
                }
                .accessibilityIdentifier("start_flashcard_button")
            }
            .font(.subheadline.weight(.semibold))
            .tint(AppTheme.teal)
        }
        .padding(18)
        .background(
            LinearGradient(colors: [AppTheme.card, AppTheme.mist], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline).foregroundStyle(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppTheme.card.opacity(0.8), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
        let levelWords = WordCatalog.words(forLevel: level.id)
        let learnedInLevel = levelWords.filter { progress.progress(for: $0.id).masteryState > 0 }.count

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
                    Text(lockedByPaywall ? "会员关卡 · 含复习与闪卡" : "\(level.subtitle) · \(learnedInLevel)/\(levelWords.count)")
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
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    let level: Int

    var body: some View {
        NavigationStack {
            List(WordCatalog.words(forLevel: level)) { word in
                let state = progress.progress(for: word.id)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(word.word).font(.headline)
                        Text(word.ipa).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Text(word.translation).foregroundStyle(AppTheme.teal)
                    }
                    Text(word.exampleSentence).font(.subheadline)
                    Text(word.exampleTranslation).font(.caption).foregroundStyle(.secondary)
                    Text(state.masteryState >= 2 ? "已掌握" : (state.masteryState == 1 ? "复习中" : "未学习"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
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
