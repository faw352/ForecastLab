import SwiftUI

@main
struct ForecastLabApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(store)
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            NewForecastView()
                .tabItem { Label("Forecast", systemImage: "plus.circle") }
            LogView()
                .tabItem { Label("Log", systemImage: "list.bullet") }
            StatsView()
                .tabItem { Label("Track record", systemImage: "chart.bar") }
        }
    }
}
