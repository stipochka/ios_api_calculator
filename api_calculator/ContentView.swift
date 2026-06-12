import SwiftUI

struct ContentView: View {
    @State private var appVM = AppViewModel()

    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            ProvidersView()
                .tabItem {
                    Label("Providers", systemImage: "building.2.fill")
                }

            CalculatorView()
                .tabItem {
                    Label("Calculator", systemImage: "function")
                }
        }
        .environment(appVM)
    }
}

#Preview {
    ContentView()
}
