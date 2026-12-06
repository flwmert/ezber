import SwiftUI

@main
struct EzberApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environment(\.theme, model.theme)
                .preferredColorScheme(model.theme.scheme)
                .tint(model.theme.accent)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: model.didBecomeActive()
            case .background: model.didEnterBackground()
            default: break
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            if model.data.onboardingDone {
                MainTabs()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: model.data.onboardingDone)
        .overlay(alignment: .top) { ToastHost() }
        .onOpenURL { model.handle($0) }
        .fullScreenCover(item: $model.activePlan) { plan in
            LessonView(plan: plan) { model.closeLesson() }
                .environmentObject(model)
                .environment(\.theme, model.theme)
        }
        .sheet(isPresented: $model.showStreak) {
            StreakSheet()
                .environmentObject(model)
                .environment(\.theme, model.theme)
        }
        .sheet(isPresented: $model.showWhatsNew) {
            WhatsNewView()
                .environmentObject(model)
                .environment(\.theme, model.theme)
                .interactiveDismissDisabled()
        }
        .sheet(isPresented: $model.showPlacement) {
            PlacementTestView(mode: .retake)
                .environmentObject(model)
                .environment(\.theme, model.theme)
        }
    }
}

struct MainTabs: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme

    var body: some View {
        TabView(selection: $model.tab) {
            Tab("Öğren", systemImage: "map.fill", value: AppTab.learn) {
                PathView().tabBarStyle(theme)
            }
            Tab("Antrenman", systemImage: "dumbbell.fill", value: AppTab.practice) {
                PracticeView().tabBarStyle(theme)
            }
            .badge(model.data.dueCount)
            Tab("Kelimeler", systemImage: "book.closed.fill", value: AppTab.words) {
                WordsView().tabBarStyle(theme)
            }
            Tab("Profil", systemImage: "person.crop.circle.fill", value: AppTab.profile) {
                ProfileView().tabBarStyle(theme)
            }
        }
        .onChange(of: model.tab) { _, _ in Haptics.tap() }
    }
}

extension View {
    /// Sayfa (sheet) içeriğine model ve temayı açıkça aktarır
    func ezberEnvironment(_ model: AppModel) -> some View {
        self.environmentObject(model)
            .environment(\.theme, model.theme)
    }
}

private extension View {
    func tabBarStyle(_ theme: AppTheme) -> some View {
        self
            .toolbarBackground(theme.surface, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(theme.scheme, for: .tabBar)
    }
}

/// Ekranın üstünde kısa süre görünen bildirimler
struct ToastHost: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            if let item = model.toasts.first {
                ToastView(text: item.text)
                    .id(item.id)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onTapGesture { model.popToast(item.id) }
                    .task(id: item.id) {
                        try? await Task.sleep(nanoseconds: 2_600_000_000)
                        model.popToast(item.id)
                    }
            }
        }
        .allowsHitTesting(!model.toasts.isEmpty)
    }
}
