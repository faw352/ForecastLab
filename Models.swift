import Foundation

struct Forecast: Identifiable, Codable {
    var id = UUID()
    var date: Date
    var home: String
    var away: String
    var pH: Double
    var pD: Double
    var pA: Double
    var mH: Double
    var mD: Double
    var mA: Double
    var result: Int?      // 0 = home, 1 = draw, 2 = away
    var lockedAt: Date
}

final class Store: ObservableObject {
    @Published var items: [Forecast] = [] {
        didSet { save() }
    }

    private let url = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("forecasts.json")

    init() { load() }

    private func load() {
        guard let d = try? Data(contentsOf: url),
              let x = try? JSONDecoder().decode([Forecast].self, from: d) else { return }
        items = x
    }

    private func save() {
        if let d = try? JSONEncoder().encode(items) {
            try? d.write(to: url, options: .atomic)
        }
    }

    var csv: String {
        let iso = ISO8601DateFormatter()
        var s = "locked_at,date,home,away,pH,pD,pA,mktH,mktD,mktA,result\n"
        for f in items {
            let r = f.result.map { String($0) } ?? ""
            s += "\(iso.string(from: f.lockedAt)),\(iso.string(from: f.date)),\"\(f.home)\",\"\(f.away)\","
            s += "\(f.pH),\(f.pD),\(f.pA),\(f.mH),\(f.mD),\(f.mA),\(r)\n"
        }
        return s
    }
}

// MARK: - CSV import (reads forecast_log.csv from football_forecaster.py, or this app's own export)

func parseCSV(_ text: String) -> [[String]] {
    var rows: [[String]] = []
    var row: [String] = []
    var field = ""
    var inQuotes = false
    let chars = Array(text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n"))
    var i = 0
    while i < chars.count {
        let c = chars[i]
        if inQuotes {
            if c == "\"" {
                if i + 1 < chars.count && chars[i + 1] == "\"" {
                    field.append("\"")
                    i += 1
                } else {
                    inQuotes = false
                }
            } else {
                field.append(c)
            }
        } else if c == "\"" {
            inQuotes = true
        } else if c == "," {
            row.append(field)
            field = ""
        } else if c == "\n" {
            row.append(field)
            field = ""
            if !(row.count == 1 && row[0].isEmpty) { rows.append(row) }
            row = []
        } else {
            field.append(c)
        }
        i += 1
    }
    if !field.isEmpty || !row.isEmpty {
        row.append(field)
        rows.append(row)
    }
    return rows
}

func parseDate(_ s: String) -> Date? {
    let t = s.trimmingCharacters(in: .whitespaces)
    if t.isEmpty { return nil }
    if let d = ISO8601DateFormatter().date(from: t) { return d }
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    for pattern in ["yyyy-MM-dd HH:mm", "yyyy-MM-dd", "dd/MM/yyyy", "dd/MM/yy"] {
        f.dateFormat = pattern
        if let d = f.date(from: t) {
            if pattern.contains("HH") { return d }
            return Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: d) ?? d
        }
    }
    return nil
}

func dayKey(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd"
    return f.string(from: d)
}

extension Store {
    /// Adds new forecasts and fills in missing results. Never changes the probabilities of an existing forecast.
    func importCSV(_ raw: String) -> String {
        var text = raw
        if text.hasPrefix("\u{FEFF}") { text.removeFirst() }
        let rows = parseCSV(text)
        guard rows.count > 1 else { return "The file has no data rows." }

        let header = rows[0].map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        func col(_ names: [String]) -> Int? {
            header.firstIndex { names.contains($0) }
        }
        guard let cDate = col(["date"]),
              let cHome = col(["hometeam", "home"]),
              let cAway = col(["awayteam", "away"]),
              let cPH = col(["ph"]), let cPD = col(["pd"]), let cPA = col(["pa"]) else {
            return "Missing columns. Need Date, HomeTeam, AwayTeam, pH, pD, pA."
        }
        let cMH = col(["enth", "mkth"])
        let cMD = col(["entd", "mktd"])
        let cMA = col(["enta", "mkta"])
        let cRes = col(["result"])
        let cLock = col(["locked_at_utc", "locked_at"])

        var fresh: [Forecast] = []
        var updated = 0, duplicates = 0, noMarket = 0, bad = 0

        for r in rows.dropFirst() {
            func get(_ i: Int?) -> String {
                guard let i = i, i < r.count else { return "" }
                return r[i].trimmingCharacters(in: .whitespaces)
            }
            let home = get(cHome)
            let away = get(cAway)
            guard let date = parseDate(get(cDate)), !home.isEmpty, !away.isEmpty else {
                bad += 1
                continue
            }

            var res: Int? = nil
            switch get(cRes).uppercased() {
            case "H", "0": res = 0
            case "D", "1": res = 1
            case "A", "2": res = 2
            default: res = nil
            }

            if let i = items.firstIndex(where: {
                $0.home.lowercased() == home.lowercased()
                && $0.away.lowercased() == away.lowercased()
                && dayKey($0.date) == dayKey(date)
            }) {
                if items[i].result == nil, let res = res {
                    items[i].result = res
                    updated += 1
                } else {
                    duplicates += 1
                }
                continue
            }

            guard let pH = Double(get(cPH)), let pD = Double(get(cPD)), let pA = Double(get(cPA)),
                  pH > 0, pD > 0, pA > 0, abs(pH + pD + pA - 1) < 0.02 else {
                bad += 1
                continue
            }
            guard let mH = Double(get(cMH)), let mD = Double(get(cMD)), let mA = Double(get(cMA)),
                  mH > 0, mD > 0, mA > 0, abs(mH + mD + mA - 1) < 0.02 else {
                noMarket += 1
                continue
            }
            fresh.append(Forecast(date: date, home: home, away: away,
                                  pH: pH, pD: pD, pA: pA, mH: mH, mD: mD, mA: mA,
                                  result: res, lockedAt: parseDate(get(cLock)) ?? Date()))
        }
        if !fresh.isEmpty { items.append(contentsOf: fresh) }

        var msg = "Added \(fresh.count). Updated \(updated) results."
        if duplicates > 0 { msg += " Ignored \(duplicates) already in the log." }
        if noMarket > 0 { msg += " Skipped \(noMarket) with no market odds (fill OddsH, OddsD, OddsA before predicting)." }
        if bad > 0 { msg += " Skipped \(bad) unreadable rows." }
        return msg
    }
}
