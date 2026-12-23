import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        Group {
            if progress.stats.hasSeenOnboarding {
                mainTabs
            } else {
                OnboardingView()
            }
        }
        .fullScreenCover(isPresented: $model.showPaywall) {
            PaywallView()
        }
        .fullScreenCover(item: Binding(
            get: { model.activeLesson.map { LessonCover(session: $0) } },
            set: { if $0 == nil { model.activeLesson = nil } }
        )) { cover in
            LessonView(session: cover.session)
        }
        .fullScreenCover(item: Binding(
            get: { model.activeStudy.map { StudyCover(session: $0) } },
            set: { if $0 == nil { model.activeStudy = nil } }
        )) { cover in
            ReviewView(session: cover.session)
        }
    }

    private var mainTabs: some View {
        TabView(selection: $model.selectedTab) {
            LearnPathView()
                .tabItem { Label("学习", systemImage: "map") }
                .tag(AppModel.AppTab.learn)
                .accessibilityIdentifier("tab_learn")

            WordLibraryView()
                .tabItem { Label("词库", systemImage: "book") }
                .tag(AppModel.AppTab.words)
                .accessibilityIdentifier("tab_words")

            PracticeView()
                .tabItem { Label("练习", systemImage: "bubble.left.and.bubble.right") }
                .tag(AppModel.AppTab.practice)
                .accessibilityIdentifier("tab_practice")

            ProfileView()
                .tabItem { Label("我的", systemImage: "person.crop.circle") }
                .tag(AppModel.AppTab.me)
                .accessibilityIdentifier("tab_me")
        }
        .tint(AppTheme.teal)
    }
}

private struct LessonCover: Identifiable {
    let session: LessonSession
    var id: ObjectIdentifier { ObjectIdentifier(session) }
}

private struct StudyCover: Identifiable {
    let session: StudySession
    var id: ObjectIdentifier { ObjectIdentifier(session) }
}
