import SwiftUI

struct NewForecastView: View {
    @EnvironmentObject var store: Store

    @State private var home = ""
    @State private var away = ""
    @State private var date = Date()
    @State private var mode = 0
    @State private var lh = "1.5"
    @State private var la = "1.1"
    @State private var dH = ""
    @State private var dD = ""
    @State private var oH = ""
    @State private var oD = ""
    @State private var oA = ""
    @State private var err = 5.0
    @State private var showLocked = false

    var mine: [Double]? {
        if mode == 0 {
            guard let a = num(lh), let b = num(la), a > 0, b > 0 else { return nil }
            return Maths.scoreProbs(lh: a, la: b)
        } else {
            guard let h = num(dH), let d = num(dD), h > 0, d > 0, h + d < 100 else { return nil }
            return [h / 100, d / 100, 1 - (h + d) / 100]
        }
    }

    var odds: [Double]? {
        guard let a = num(oH), let b = num(oD), let c = num(oA), a > 1, b > 1, c > 1 else { return nil }
        return [a, b, c]
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Match") {
                    TextField("Home team", text: $home)
                    TextField("Away team", text: $away)
                    DatePicker("Kickoff", selection: $date)
                }

                Section("Your forecast") {
                    Picker("Input", selection: $mode) {
                        Text("Expected goals").tag(0)
                        Text("Direct %").tag(1)
                    }
                    .pickerStyle(.segmented)
                    if mode == 0 {
                        TextField("Home expected goals", text: $lh).keyboardType(.decimalPad)
                        TextField("Away expected goals", text: $la).keyboardType(.decimalPad)
                    } else {
                        TextField("Home win %", text: $dH).keyboardType(.decimalPad)
                        TextField("Draw %", text: $dD).keyboardType(.decimalPad)
                    }
                }

                Section("Market odds at your lock time (decimal)") {
                    TextField("Home odds", text: $oH).keyboardType(.decimalPad)
                    TextField("Draw odds", text: $oD).keyboardType(.decimalPad)
                    TextField("Away odds", text: $oA).keyboardType(.decimalPad)
                    Stepper("Model error: ±\(fmt(err, 0)) pts", value: $err, in: 1...15)
                }

                if let p = mine, let o = odds {
                    Section("Edge check") {
                        Text("Margin in these odds: \(fmt(Maths.overround(o) * 100))%")
                            .font(.caption)
                        let fair = Maths.fairProbs(o)
                        outcomeRow("Home", p[0], fair[0], o[0])
                        outcomeRow("Draw", p[1], fair[1], o[1])
                        outcomeRow("Away", p[2], fair[2], o[2])
                    }
                }

                Section {
                    Button("Lock forecast") { lock() }
                        .disabled(mine == nil || odds == nil || home.isEmpty || away.isEmpty)
                } footer: {
                    Text("Locked forecasts cannot be edited. Only the result can be added later.")
                }
            }
            .navigationTitle("New forecast")
            .alert("Forecast locked", isPresented: $showLocked) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    func outcomeRow(_ name: String, _ p: Double, _ fair: Double, _ odd: Double) -> some View {
        let ask = 1 / odd
        let edge = (p - ask) * 100
        let k = Maths.kelly(p: p, c: ask) * 0.25 * 100
        let ok = edge > err
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(name).bold()
                Spacer()
                Text("you \(fmt(p * 100))%  market \(fmt(fair * 100))%")
            }
            HStack {
                Text("edge \(fmt(edge)) pts")
                Spacer()
                Text(ok ? "quarter Kelly \(fmt(k))%" : "skip")
                    .foregroundColor(ok ? .green : .secondary)
            }
            .font(.caption)
        }
    }

    func lock() {
        guard let p = mine, let o = odds, !home.isEmpty, !away.isEmpty else { return }
        let f = Maths.fairProbs(o)
        store.items.append(Forecast(
            date: date, home: home, away: away,
            pH: p[0], pD: p[1], pA: p[2],
            mH: f[0], mD: f[1], mA: f[2],
            result: nil, lockedAt: Date()))
        home = ""
        away = ""
        showLocked = true
    }
}
