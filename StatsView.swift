import SwiftUI

struct Summary {
    let n: Int
    let rpsModel: Double
    let rpsMarket: Double
    let skill: Double
    let diff: Double
    let t: Double
    let lo: Double
    let hi: Double
    let verdict: String
}

struct CalRow: Identifiable {
    let id = UUID()
    let label: String
    let said: Double
    let happened: Double
    let n: Int
}

func summarize(_ xs: [Forecast]) -> Summary? {
    guard xs.count >= 2 else { return nil }
    let model = xs.map { Maths.rps([$0.pH, $0.pD, $0.pA], outcome: $0.result ?? 0) }
    let market = xs.map { Maths.rps([$0.mH, $0.mD, $0.mA], outcome: $0.result ?? 0) }
    let d = zip(model, market).map { $0 - $1 }
    let n = Double(xs.count)
    let mean = d.reduce(0, +) / n
    let variance = d.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / (n - 1)
    let se = (variance / n).squareRoot()
    let t = se > 0 ? mean / se : 0
    let lo = mean - 1.96 * se
    let hi = mean + 1.96 * se
    let rm = model.reduce(0, +) / n
    let rk = market.reduce(0, +) / n
    var verdict = "No detectable edge yet."
    if xs.count < 100 {
        verdict = "Too few forecasts to judge. Aim for 200 or more."
    } else if hi < 0 {
        verdict = "You are beating the market, and the interval excludes zero."
    } else if lo > 0 {
        verdict = "The market is better than your model."
    }
    return Summary(n: xs.count, rpsModel: rm, rpsMarket: rk, skill: 1 - rm / rk,
                   diff: mean, t: t, lo: lo, hi: hi, verdict: verdict)
}

func calibration(_ xs: [Forecast]) -> [CalRow] {
    var said = [[Double]](repeating: [], count: 5)
    var hit = [[Double]](repeating: [], count: 5)
    for f in xs {
        let ps = [f.pH, f.pD, f.pA]
        for k in 0..<3 {
            let b = min(4, Int(ps[k] * 5))
            said[b].append(ps[k])
            hit[b].append(f.result == k ? 1 : 0)
        }
    }
    var rows: [CalRow] = []
    for b in 0..<5 where said[b].count >= 5 {
        let n = Double(said[b].count)
        rows.append(CalRow(label: "\(b * 20)-\((b + 1) * 20)%",
                           said: said[b].reduce(0, +) / n,
                           happened: hit[b].reduce(0, +) / n,
                           n: said[b].count))
    }
    return rows
}

struct StatsView: View {
    @EnvironmentObject var store: Store

    var scored: [Forecast] {
        store.items.filter { $0.result != nil }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Scored: \(scored.count) of \(store.items.count) forecasts")
                }
                if let s = summarize(scored) {
                    Section("Model vs market (RPS, lower is better)") {
                        row("Your RPS", fmt(s.rpsModel, 4))
                        row("Market RPS", fmt(s.rpsMarket, 4))
                        row("Skill vs market", "\(fmt(s.skill * 100, 2))%")
                        row("Mean difference", fmt(s.diff, 5))
                        row("95% interval", "\(fmt(s.lo, 5)) to \(fmt(s.hi, 5))")
                        row("t statistic", fmt(s.t, 2))
                        Text(s.verdict).font(.subheadline)
                    }
                    let cal = calibration(scored)
                    if !cal.isEmpty {
                        Section("Calibration (all outcomes pooled)") {
                            ForEach(cal) { c in
                                HStack {
                                    Text(c.label)
                                    Spacer()
                                    Text("said \(fmt(c.said * 100, 0))%  happened \(fmt(c.happened * 100, 0))%  n=\(c.n)")
                                        .font(.caption)
                                }
                            }
                        }
                    }
                } else {
                    Section {
                        Text("Add results in the Log tab. Stats appear after 2 scored forecasts.")
                            .foregroundColor(.secondary)
                    }
                }
                Section("Rule") {
                    Text("The market usually wins. A skill near zero over 200 or more forecasts is a good result. Never edit past forecasts.")
                        .font(.footnote)
                }
            }
            .navigationTitle("Track record")
        }
    }

    func row(_ a: String, _ b: String) -> some View {
        HStack { Text(a); Spacer(); Text(b).foregroundColor(.secondary) }
    }
}
