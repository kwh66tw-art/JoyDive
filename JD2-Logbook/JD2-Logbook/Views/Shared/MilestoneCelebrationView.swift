// MilestoneCelebrationView.swift — JD2-Logbook/Views/Shared/
// v1.5 潛水次數里程碑慶祝（PM 2026-12-12 Q1「可以，先試作」：圖示＋一句話，點一下就關）
//
// 觸發規則在 `DiveNumbering`（只在匯入／手動新增時；第一次匯入不慶祝；一次跨多個門檻只慶祝最高的）。
// 本檔只負責呈現。

import SwiftUI

private struct MilestoneCelebrationModifier: ViewModifier {
    @Environment(AppLanguageManager.self) private var languageManager
    @Binding var milestone: Int?

    func body(content: Content) -> some View {
        content.overlay {
            if let milestone {
                ZStack {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                    VStack(spacing: 12) {
                        Image(systemName: "party.popper.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                        Text(verbatim: languageManager.localized("Congratulations!"))
                            .font(.title2.weight(.bold))
                        Text(verbatim: String(format: languageManager.localized("You've reached dive #%lld."),
                                              locale: languageManager.locale, milestone))
                            .font(.body)
                            .multilineTextAlignment(.center)
                    }
                    .padding(28)
                    .frame(maxWidth: 320)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(24)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint(languageManager.localized("Close"))
                }
                .contentShape(Rectangle())
                .onTapGesture { self.milestone = nil }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: milestone)
    }
}

extension View {
    /// `milestone` 非 nil 時蓋一層慶祝卡片；點任意處關閉（設回 nil）。
    func milestoneCelebration(_ milestone: Binding<Int?>) -> some View {
        modifier(MilestoneCelebrationModifier(milestone: milestone))
    }
}
