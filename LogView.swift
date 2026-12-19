import SwiftUI
import UniformTypeIdentifiers

struct LogView: View {
    @EnvironmentObject var store: Store
    @State private var showImporter = false
    @State private var showMessage = false
    @State private var message = ""

    var sorted: [Forecast] {
        store.items.sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            List {
                if sorted.isEmpty {
                    Text("No forecasts yet. Lock one on the Forecast tab, or tap Import to load forecast_log.csv.")
                        .foregroundColor(.secondary)
                }
                ForEach(sorted) { f in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(f.home) v \(f.away)").font(.headline)
                        Text("\(f.date.formatted(date: .abbreviated, time: .omitted))  you \(fmt(f.pH * 100, 0))/\(fmt(f.pD * 100, 0))/\(fmt(f.pA * 100, 0))  market \(fmt(f.mH * 100, 0))/\(fmt(f.mD * 100, 0))/\(fmt(f.mA * 100, 0))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        if let r = f.result {
                            let mine = Maths.rps([f.pH, f.pD, f.pA], outcome: r)
                            let mkt = Maths.rps([f.mH, f.mD, f.mA], outcome: r)
                            Text("\(["Home win", "Draw", "Away win"][r])  RPS you \(fmt(mine, 3)) vs market \(fmt(mkt, 3))")
                                .font(.subheadline)
                        } else {
                            HStack {
                                ForEach(0..<3) { i in
                                    Button(["Home", "Draw", "Away"][i]) { setResult(f, i) }
                                        .buttonStyle(.bordered)
                                }
                            }
                        }
                    }
                    .swipeActions {
                        if f.result == nil {
                            Button(role: .destructive) { remove(f) } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Forecast log")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Import") { showImporter = true }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    ShareLink(item: store.csv)
                }
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.commaSeparatedText, .plainText]) { result in
                handleImport(result)
            }
            .alert("Import", isPresented: $showMessage) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(message)
            }
        }
    }

    func handleImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        if let text = (try? String(contentsOf: url, encoding: .utf8))
            ?? (try? String(contentsOf: url, encoding: .isoLatin1)) {
            message = store.importCSV(text)
        } else {
            message = "Could not read that file."
        }
        showMessage = true
    }

    func setResult(_ f: Forecast, _ r: Int) {
        if let i = store.items.firstIndex(where: { $0.id == f.id }) {
            store.items[i].result = r
        }
    }

    func remove(_ f: Forecast) {
        store.items.removeAll { $0.id == f.id }
    }
}
