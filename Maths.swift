import Foundation

func fmt(_ x: Double, _ d: Int = 1) -> String {
    String(format: "%.\(d)f", x)
}

func num(_ s: String) -> Double? {
    Double(s.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
}

enum Maths {
    /// Remove the overround by proportional scaling (guide section 02).
    static func fairProbs(_ odds: [Double]) -> [Double] {
        let inv = odds.map { 1.0 / $0 }
        let s = inv.reduce(0, +)
        return inv.map { $0 / s }
    }

    static func overround(_ odds: [Double]) -> Double {
        odds.map { 1.0 / $0 }.reduce(0, +) - 1
    }

    static func poisson(_ k: Int, _ lambda: Double) -> Double {
        var p = exp(-lambda)
        if k > 0 {
            for i in 1...k { p *= lambda / Double(i) }
        }
        return p
    }

    /// Home/Draw/Away probabilities from expected goals, with Dixon-Coles low-score correction.
    static func scoreProbs(lh: Double, la: Double, rho: Double = -0.05, maxGoals: Int = 10) -> [Double] {
        var pH = 0.0, pD = 0.0, pA = 0.0, total = 0.0
        for i in 0...maxGoals {
            for j in 0...maxGoals {
                var p = poisson(i, lh) * poisson(j, la)
                if i == 0 && j == 0 { p *= 1 - lh * la * rho }
                else if i == 0 && j == 1 { p *= 1 + lh * rho }
                else if i == 1 && j == 0 { p *= 1 + la * rho }
                else if i == 1 && j == 1 { p *= 1 - rho }
                total += p
                if i > j { pH += p } else if i == j { pD += p } else { pA += p }
            }
        }
        return [pH / total, pD / total, pA / total]
    }

    /// Ranked Probability Score for ordered H/D/A. Lower is better.
    static func rps(_ p: [Double], outcome: Int) -> Double {
        let o = (0..<3).map { $0 == outcome ? 1.0 : 0.0 }
        let c1 = p[0] - o[0]
        let c2 = (p[0] + p[1]) - (o[0] + o[1])
        return 0.5 * (c1 * c1 + c2 * c2)
    }

    /// Kelly share for buying at price c with probability p (guide section 11).
    static func kelly(p: Double, c: Double) -> Double {
        max(0, (p - c) / (1 - c))
    }
}
