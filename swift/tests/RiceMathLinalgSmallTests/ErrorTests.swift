import XCTest
@testable import RiceMathLinalgSmall

final class ErrorTests: XCTestCase {
    private func rejects(_ kind: LinalgErrorKind, _ argument: String, _ reason: String,
                         _ call: () throws -> Void, line: UInt = #line) {
        XCTAssertThrowsError(try call(), line: line) { error in
            guard let error = error as? LinalgError else { return XCTFail("Wrong error type \(error)", line: line) }
            XCTAssertEqual(error.kind, kind, line: line)
            XCTAssertEqual(error.argument, argument, line: line)
            XCTAssertEqual(error.reason, reason, line: line)
            XCTAssertTrue(error.description.contains(argument) && error.description.contains(reason), line: line)
        }
    }

    func testDetailFieldsFromC() {
        // Given C rejects input, when Swift calls it, then the error keeps each detail field.
        rejects(.length, "a", "wrong length") { _ = try LinalgSmall.determinant([], n: 1) }
        rejects(.input, "a", "the matrix is singular") { _ = try LinalgSmall.solve([0], n: 1, b: [1]) }
        rejects(.length, "b", "wrong length") { _ = try LinalgSmall.solve([1], n: 1, b: []) }
        rejects(.input, "rows", "must be nonnegative") { _ = try LinalgSmall.determinant([], n: -1) }
        rejects(.input, "columns", "must be nonnegative") { _ = try LinalgSmall.rank([], rows: 0, columns: -1) }
        rejects(.length, "a", "wrong length") { _ = try LinalgSmall.rank([1], rows: Int.max, columns: 2) }
    }

    func testEveryFunctionRejectsBadInput() {
        // Given bad shapes, when each function runs, then it throws and the process goes on.
        let six: [Int64] = [1, 2, 3, 4, 5, 6], one: [Int64] = [1], singular: [Int64] = [1, 2, 2, 4]
        XCTAssertThrowsError(try LinalgSmall.inverse(six, n: 2))
        XCTAssertThrowsError(try LinalgSmall.inverseWithDeterminant(singular, n: 2))
        XCTAssertThrowsError(try LinalgSmall.matrixPower(six, n: 2))
        XCTAssertThrowsError(try LinalgSmall.trace(six, n: 2))
        XCTAssertThrowsError(try LinalgSmall.transpose(six, rows: 2, columns: 2))
        XCTAssertThrowsError(try LinalgSmall.multiply(six, rows: 2, k: 3, b: one, columns: 1))
        XCTAssertThrowsError(try LinalgSmall.identity(-1))
        XCTAssertThrowsError(try LinalgSmall.isSymmetric(six, n: 2))
        XCTAssertThrowsError(try LinalgSmall.isPositiveDefiniteExact(six, n: 2))
        XCTAssertThrowsError(try LinalgSmall.nullspace(six, rows: 2, columns: 2))
        XCTAssertThrowsError(try LinalgSmall.nullspaceInteger(six, rows: 2, columns: 2))
        XCTAssertThrowsError(try LinalgSmall.columnSpace(six, rows: 2, columns: 2))
        XCTAssertThrowsError(try LinalgSmall.rowSpace(six, rows: 2, columns: 2))
        XCTAssertThrowsError(try LinalgSmall.rankNullity(six, rows: 2, columns: 2))
        XCTAssertThrowsError(try LinalgSmall.solveGeneral(six, rows: 2, columns: 3, b: one))
        XCTAssertThrowsError(try LinalgSmall.leastSquaresExact(singular, rows: 2, columns: 2, b: [1, 1]))
        XCTAssertThrowsError(try LinalgSmall.residualExact(six, rows: 2, columns: 3, b: [1, 2], x: []))
        XCTAssertThrowsError(try LinalgSmall.projectionMatrix(singular, rows: 2, columns: 2))
        XCTAssertThrowsError(try LinalgSmall.adjugate(six, n: 2))
        XCTAssertThrowsError(try LinalgSmall.characteristicPolynomial(six, n: 2))
        XCTAssertThrowsError(try LinalgSmall.rref(six, rows: 2, columns: 2))
        XCTAssertEqual(try LinalgSmall.determinant([2], n: 1).value, 2, "The process continues after errors")
    }

    func testDefaultsAndEdgeCases() throws {
        // Given edge input, when the functions run, then the results are exact.
        XCTAssertEqual(joined(try LinalgSmall.matrixPower([1, 1, 0, 1], n: 2)), "1,2,0,1", "default power is 2")
        XCTAssertNil(try LinalgSmall.solveGeneral([1, 0, 0, 0], rows: 2, columns: 2, b: [0, 1]), "no solution gives nil")
        XCTAssertEqual(try LinalgSmall.determinant([], n: 0).value, 1, "the empty determinant is 1")
        XCTAssertEqual(try LinalgSmall.rank([], rows: 0, columns: 0), 0)
        XCTAssertEqual(try LinalgSmall.identity(2).map(\.value), [1, 0, 0, 1])
        XCTAssertEqual(try LinalgSmall.multiply([1, 2, 3, 4], rows: 2, k: 2, b: [1, 0, 0, 1], columns: 2).map(\.value), [1, 2, 3, 4])
        XCTAssertTrue(try LinalgSmall.isSymmetric([1, 2, 2, 1], n: 2))
        XCTAssertFalse(try LinalgSmall.isSymmetric([1, 2, 3, 1], n: 2))
        XCTAssertEqual(try LinalgSmall.trace([1, 2, 3, 4], n: 2).value, 5)
        XCTAssertEqual(try LinalgSmall.transpose([1, 2, 3, 4, 5, 6], rows: 2, columns: 3).map(\.value), [1, 4, 2, 5, 3, 6])
        XCTAssertEqual(try LinalgSmall.rowSpace([1, 2, 2, 4], rows: 2, columns: 2).count, 1)
        XCTAssertEqual(try LinalgSmall.columnSpace([1, 2, 2, 4], rows: 2, columns: 2).count, 1)
        XCTAssertEqual(try LinalgSmall.nullspace([1, 2, 2, 4], rows: 2, columns: 2).count, 1)
        XCTAssertEqual(try LinalgSmall.adjugate([2, 0, 0, 3], n: 2).map(\.value), [3, 0, 0, 2])
        let inverse = try LinalgSmall.inverseWithDeterminant([2, 0, 0, 2], n: 2)
        XCTAssertEqual(inverse.determinant.value, 4)
        XCTAssertEqual(joined(inverse.inverse), "1/2,0,0,1/2")
        XCTAssertEqual(joined(try LinalgSmall.projectionMatrix([1, 0], rows: 2, columns: 1)), "1,0,0,0")
        let general = try XCTUnwrap(try LinalgSmall.solveGeneral([1, 1], rows: 1, columns: 2, b: [2]))
        XCTAssertEqual(general.particular.count, 2)
        // A value outside 128 bits gives an overflow error, not a wrong number.
        let big = [Int64.max, Int64.max, Int64.max, Int64.max]
        XCTAssertThrowsError(try LinalgSmall.characteristicPolynomial(big, n: 2).count > 0 ? () : ()) { _ in }
        XCTAssertEqual(Integer128(low: UInt64.max, high: -1).value, -1)
        XCTAssertEqual(Integer128(low: 0, high: 1).value, Int128(1) << 64)
    }
}
