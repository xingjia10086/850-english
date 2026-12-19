import SwiftUI

struct ReviewView: View {
    @ObservedObject var session: StudySession
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var speech: SpeechService

    var body: some View {
        NavigationStack {
            Group {
                if session.finished {
                    finishedView
                } else {
                    cardView
                }
            }
            .background(AppTheme.cream.ignoresSafeArea())
            .navigationTitle(session.mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { model.activeStudy = nil }
                        .accessibilityIdentifier("review_close")
                }
            }
        }
    }

    private var cardView: some View {
        VStack(spacing: 18) {
            ProgressView(value: Double(session.index), total: Double(session.total))
                .tint(AppTheme.teal)
            Text("\(session.index + 1) / \(session.total)")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                session.flip()
            } label: {
                VStack(spacing: 16) {
                    if session.flipped {
                        Text(session.current.translation)
                            .font(.largeTitle.bold())
                            .foregroundStyle(AppTheme.teal)
                        Text(session.current.exampleSentence)
                            .font(.title3)
                            .multilineTextAlignment(.center)
                        Text(session.current.exampleTranslation)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(session.current.word)
                            .font(.system(size: 42, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .accessibilityIdentifier("review_word")
                        Text(session.current.ipa)
                            .foregroundStyle(.secondary)
                        Text("先回忆中文意思，再点卡片翻面")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, minHeight: 280)
                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("review_flip")

            HStack {
                Button {
                    speech.speak(session.current.word)
                } label: {
                    Label("听发音", systemImage: "speaker.wave.2.fill")
                }
                Button {
                    speech.speak(session.current.word, slow: true)
                } label: {
                    Label("慢速", systemImage: "tortoise.fill")
                }
            }
            .tint(AppTheme.teal)

            Spacer()

            if session.flipped {
                HStack(spacing: 8) {
                    gradeButton(.again, color: AppTheme.danger)
                    gradeButton(.hard, color: .orange)
                    gradeButton(.good, color: AppTheme.teal)
                    gradeButton(.easy, color: AppTheme.success)
                }
            } else {
                Text("翻面后再选择记得程度，系统会安排下次复习时间。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(20)
    }

    private func gradeButton(_ grade: ReviewGrade, color: Color) -> some View {
        Button(grade.title) {
            session.grade(grade, progress: progress)
            if !session.finished {
                speech.speak(session.current.word)
            }
        }
        .buttonStyle(.borderedProminent)
        .tint(color)
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("review_\(grade.rawValue)")
    }

    private var finishedView: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 72))
                .foregroundStyle(AppTheme.success)
            Text("本轮复习完成")
                .font(.largeTitle.bold())
            Text("已安排 \(session.gradedCount) 个词的下次复习。明天回来，记忆会更牢。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button("返回") { model.activeStudy = nil }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.teal)
                .controlSize(.large)
                .accessibilityIdentifier("review_done_button")
        }
        .padding(24)
    }
}
