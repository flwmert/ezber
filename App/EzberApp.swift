import SwiftUI

@main
struct EzberApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            StudyView()
                .tabItem { Label("Çalış", systemImage: "rectangle.on.rectangle.angled") }
            PracticeView()
                .tabItem { Label("Alıştırma", systemImage: "bolt.fill") }
            DecksView()
                .tabItem { Label("Desteler", systemImage: "square.stack.3d.up.fill") }
            StatsView()
                .tabItem { Label("Profil", systemImage: "person.crop.circle.fill") }
        }
        .tint(Theme.accent)
        .overlay(alignment: .top) {
            if let toast = model.toasts.first {
                ToastView(text: toast)
                    .id(toast + "\(model.toasts.count)")
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task {
                        try? await Task.sleep(nanoseconds: 2_300_000_000)
                        withAnimation(.easeInOut) { model.popToast() }
                    }
                    .onTapGesture { withAnimation { model.popToast() } }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: model.toasts)
        .fullScreenCover(isPresented: Binding(get: { !model.data.onboardingDone },
                                              set: { _ in })) {
            OnboardingView().environmentObject(model)
        }
        .onChange(of: scenePhase) { _, phase in
            // Widget'ta çalıştığın kartlar uygulamaya da yansısın
            if phase == .active { model.reload() }
        }
    }
}

struct ToastView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Theme.accent.opacity(0.5), lineWidth: 1))
            .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
            .padding(.horizontal, 20)
            .padding(.top, 8)
    }
}
