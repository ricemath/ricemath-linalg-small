import XCTest
@testable import RiceMathLinalgSmall

/// Replays the fixture files that the Java tests replay. The tolerance is 0: all results are exact.
final class ReplayTests: XCTestCase {
    func testReplayValues() throws {
        // Given tests/fixtures/values.tsv, when Swift calls the library, then each result agrees exactly.
        var rows = 0
        for fields in try fixtureRows("tests/fixtures/values.tsv") {
            let line = fields.joined(separator: "\t")
            let name = fields[0]
            let args = fields[1].split(separator: ";", omittingEmptySubsequences: false).map(String.init)
            let n = Int(args[0])!
            let rectangular = name == "rank" || name == "rref"
            let columns = rectangular ? Int(args[1])! : n
            let a = int64s(args[rectangular ? 2 : 1])
            let expected = fields[2].isEmpty ? fields[3] : ""
            do {
                switch name {
                case "determinant":
                    let r = try LinalgSmall.determinant(a, n: n)
                    XCTAssertEqual(fields[2], "", "Expected error: \(line)")
                    XCTAssertEqual(r.value, Int128(expected), line)
                case "solve":
                    let r = try LinalgSmall.solve(a, n: n, b: int64s(args[2]))
                    let want = int128s(expected)
                    XCTAssertEqual(r.numerators.map(\.value), Array(want.dropLast()), line)
                    XCTAssertEqual(r.denominator.value, want.last, line)
                case "adjugate":
                    XCTAssertEqual(try LinalgSmall.adjugate(a, n: n).map(\.value), int128s(expected), line)
                case "rank":
                    XCTAssertEqual(try LinalgSmall.rank(a, rows: n, columns: columns), Int(expected), line)
                case "rref":
                    let r = try LinalgSmall.rref(a, rows: n, columns: columns)
                    XCTAssertEqual(joined(r.values), expected, line)
                    XCTAssertEqual(r.rank, try LinalgSmall.rank(a, rows: n, columns: columns), line)
                case "characteristic_polynomial":
                    XCTAssertEqual(try LinalgSmall.characteristicPolynomial(a, n: n).map(\.value), int128s(expected), line)
                default:
                    XCTFail("Unknown fixture \(name)")
                }
                XCTAssertTrue(fields[2].isEmpty, "Expected error: \(line)")
            } catch let error as LinalgError {
                XCTAssertFalse(fields[2].isEmpty, "Unexpected error: \(line) \(error)")
                let overflow = fields[2] == "overflow"
                XCTAssertEqual(error.kind, overflow ? .overflow : .input, line)
                XCTAssertEqual(error.argument, overflow ? name : "a", line)
                XCTAssertEqual(error.reason, overflow ? "the value does not fit" : "the matrix is singular", line)
            }
            rows += 1
        }
        XCTAssertGreaterThan(rows, 0, "No values rows")
        print("replay: \(rows) values rows agree exactly (tolerance 0, as in the Java test)")
    }

    func testReplaySpaces() throws {
        // Given tests/fixtures/spaces.tsv, when Swift calls the library, then each result agrees exactly.
        var checked = 0
        for fields in try fixtureRows("tests/fixtures/spaces.tsv") {
            let line = fields.joined(separator: "\t")
            let args = fields[1].split(separator: ";", omittingEmptySubsequences: false).map(String.init)
            let want = fields[3]
            switch fields[0] {
            case "inverse":
                if !fields[2].isEmpty { continue }
                XCTAssertEqual(joined(try LinalgSmall.inverse(int64s(args[1]), n: Int(args[0])!)), want, line)
            case "rank_nullity":
                let r = try LinalgSmall.rankNullity(int64s(args[2]), rows: Int(args[0])!, columns: Int(args[1])!)
                XCTAssertEqual("\(r.rank),\(r.nullity)", want, line)
            case "nullspace_integer":
                let columns = Int(args[1])!
                let r = try LinalgSmall.nullspaceInteger(int64s(args[2]), rows: Int(args[0])!, columns: columns)
                let vectors = (0..<r.count).map { joined(Array(r.values[($0 * columns)..<(($0 + 1) * columns)])) }
                XCTAssertEqual(vectors.joined(separator: "|"), want, line)
            case "least_squares":
                let rows = Int(args[0])!, columns = Int(args[1])!
                let a = int64s(args[2]), b = int64s(args[3])
                if !fields[2].isEmpty {
                    XCTAssertThrowsError(try LinalgSmall.leastSquaresExact(a, rows: rows, columns: columns, b: b), line)
                } else {
                    let x = try LinalgSmall.leastSquaresExact(a, rows: rows, columns: columns, b: b)
                    let parts = want.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
                    XCTAssertEqual(joined(x), parts[0], line)
                    let r = try LinalgSmall.residualExact(a, rows: rows, columns: columns, b: b, x: x)
                    XCTAssertEqual(joined(r.residual), parts[1], line)
                    XCTAssertEqual(r.squaredNorm.description, parts[2], line)
                }
            case "positive_definite":
                XCTAssertEqual(try LinalgSmall.isPositiveDefiniteExact(int64s(args[1]), n: Int(args[0])!), want == "true", line)
            default:
                XCTFail("Unknown fixture \(fields[0])")
            }
            checked += 1
        }
        XCTAssertGreaterThan(checked, 100, "Spaces rows")
        print("replay: \(checked) spaces rows agree exactly (tolerance 0, as in the Java test)")
    }

    func testFunctionsWithNoReplayData() throws {
        // Given the headers and the fixtures, when the names are compared, then each function with no row is named.
        let fixtureNames = Set((try fixtureRows("tests/fixtures/values.tsv") + fixtureRows("tests/fixtures/spaces.tsv")).map { $0[0] })
        let covered = fixtureNames.union(["inverse_with_determinant", "least_squares_exact", "residual_exact",
                                          "is_positive_definite_exact", "rank_nullity"])
        let names = headerNames(try readText("capi/include/ricemath_linalg_small.h"))
        XCTAssertFalse(names.isEmpty)
        for name in names where !covered.contains(name) {
            print("replay: no replay data for \(name): the fixtures hold no row for it; the error test calls it")
        }
        print("replay: the library has no float or double calls, so there is no data in `float`")
    }
}
