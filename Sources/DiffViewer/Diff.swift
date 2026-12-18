import Foundation
import SwiftUI

enum Op<T> {
    case same(T)
    case del(T)
    case ins(T)
}

/// LCS table size limit (cells x 4 bytes). Above this the middle section
/// falls back to "all deleted, all inserted" instead of allocating GBs.
private let maxCells = 16_000_000

func diff<T: Equatable>(_ a: [T], _ b: [T]) -> [Op<T>] {
    var s = 0
    while s < a.count, s < b.count, a[s] == b[s] { s += 1 }
    var ea = a.count
    var eb = b.count
    while ea > s, eb > s, a[ea - 1] == b[eb - 1] {
        ea -= 1
        eb -= 1
    }
    let A = Array(a[s..<ea])
    let B = Array(b[s..<eb])
    let n = A.count
    let m = B.count
    let w = m + 1
    var ops: [Op<T>] = a[0..<s].map { .same($0) }

    if n * m > maxCells {
        ops += A.map { Op<T>.del($0) }
        ops += B.map { Op<T>.ins($0) }
        ops += a[ea...].map { Op<T>.same($0) }
        return ops
    }

    var dp = [UInt32](repeating: 0, count: (n + 1) * w)
    if n > 0, m > 0 {
        for i in stride(from: n - 1, through: 0, by: -1) {
            for j in stride(from: m - 1, through: 0, by: -1) {
                dp[i * w + j] =
                    A[i] == B[j]
                    ? dp[(i + 1) * w + j + 1] + 1
                    : max(dp[(i + 1) * w + j], dp[i * w + j + 1])
            }
        }
    }
    var i = 0
    var j = 0
    while i < n, j < m {
        if A[i] == B[j] {
            ops.append(.same(A[i]))
            i += 1
            j += 1
        } else if dp[(i + 1) * w + j] >= dp[i * w + j + 1] {
            ops.append(.del(A[i]))
            i += 1
        } else {
            ops.append(.ins(B[j]))
            j += 1
        }
    }
    while i < n {
        ops.append(.del(A[i]))
        i += 1
    }
    while j < m {
        ops.append(.ins(B[j]))
        j += 1
    }
    ops += a[ea...].map { Op<T>.same($0) }
    return ops
}

enum Mode: String, CaseIterable {
    case word = "Kata"
    case char = "Karakter"
}

func tokenize(_ s: String, _ mode: Mode) -> [String] {
    if mode == .char { return s.map { String($0) } }
    func cls(_ c: Character) -> Int {
        if c.isWhitespace { return 0 }
        if c.isLetter || c.isNumber || c == "_" { return 1 }
        return 2
    }
    var out: [String] = []
    var cur = ""
    var curCls = -1
    for c in s {
        let k = cls(c)
        if k == curCls, k != 2 {
            cur.append(c)
        } else {
            if !cur.isEmpty { out.append(cur) }
            cur = String(c)
            curCls = k
        }
    }
    if !cur.isEmpty { out.append(cur) }
    return out
}

struct Row: Identifiable {
    let id: Int
    var ln: Int?, rn: Int?
    var left: AttributedString?, right: AttributedString?
    var changed: Bool
}

private let delColor = Color(red: 0.99, green: 0.65, blue: 0.65)
private let insColor = Color(red: 0.53, green: 0.94, blue: 0.67)

private func run(_ s: String, _ bg: Color?) -> AttributedString {
    var a = AttributedString(s)
    if let bg { a.backgroundColor = bg }
    return a
}

private func inline(_ l: String, _ r: String, _ mode: Mode) -> (AttributedString, AttributedString)
{
    var hl = AttributedString()
    var hr = AttributedString()
    for o in diff(tokenize(l, mode), tokenize(r, mode)) {
        switch o {
        case .same(let v):
            hl += run(v, nil)
            hr += run(v, nil)
        case .del(let v): hl += run(v, delColor)
        case .ins(let v): hr += run(v, insColor)
        }
    }
    return (hl, hr)
}

/// "\r\n" and lone "\r" become "\n" so CRLF and LF files compare equal.
func splitLines(_ s: String) -> [String] {
    s.replacingOccurrences(of: "\r\n", with: "\n")
        .replacingOccurrences(of: "\r", with: "\n")
        .components(separatedBy: "\n")
}

func buildRows(_ a: String, _ b: String, _ mode: Mode) -> (rows: [Row], changed: Int) {
    let ops = diff(splitLines(a), splitLines(b))
    var rows: [Row] = []
    var ln = 0
    var rn = 0
    var changed = 0
    var k = 0
    while k < ops.count {
        if case .same(let v) = ops[k] {
            ln += 1
            rn += 1
            rows.append(
                Row(
                    id: rows.count, ln: ln, rn: rn, left: run(v, nil), right: run(v, nil),
                    changed: false))
            k += 1
            continue
        }
        var dels: [String] = []
        var inss: [String] = []
        while k < ops.count {
            if case .del(let v) = ops[k] {
                dels.append(v)
            } else if case .ins(let v) = ops[k] {
                inss.append(v)
            } else {
                break
            }
            k += 1
        }
        for x in 0..<max(dels.count, inss.count) {
            changed += 1
            var row = Row(id: rows.count, ln: nil, rn: nil, left: nil, right: nil, changed: true)
            if x < dels.count, x < inss.count {
                let (l, r) = inline(dels[x], inss[x], mode)
                row.left = l
                row.right = r
            } else if x < dels.count {
                row.left = run(dels[x], delColor)
            } else {
                row.right = run(inss[x], insColor)
            }
            if row.left != nil {
                ln += 1
                row.ln = ln
            }
            if row.right != nil {
                rn += 1
                row.rn = rn
            }
            rows.append(row)
        }
    }
    return (rows, changed)
}
