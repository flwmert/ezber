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
            DecksView()
                .tabItem { Label("Desteler", systemImage: "square.stack.3d.up.fill") }
            StatsView()
                .tabItem { Label("İstatistik", systemImage: "chart.bar.fill") }
        }
        .tint(Theme.accent)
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
