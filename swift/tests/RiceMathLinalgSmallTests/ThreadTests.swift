import XCTest
@testable import RiceMathLinalgSmall

final class ThreadTests: XCTestCase {
    func testFourThreadsGetTheSameResults() async throws {
        // Given four tasks that call the library at the same time, when each ends, then all results are right.
        let results = try await withThrowingTaskGroup(of: Bool.self) { group -> [Bool] in
            for thread in 0..<4 {
                group.addTask {
                    for round in 0..<200 {
                        let k = Int64(thread + round % 5 + 1)
                        let d = try LinalgSmall.determinant([k, 0, 0, k], n: 2)
                        guard d.value == Int128(k * k) else { return false }
                        let inverse = try LinalgSmall.inverse([k, 0, 0, k], n: 2)
                        guard inverse.first?.denominator.value == Int128(k) else { return false }
                        do { _ = try LinalgSmall.solve([0], n: 1, b: [1]); return false } catch let e as LinalgError {
                            guard e.kind == .input, e.reason == "the matrix is singular" else { return false }
                        }
                    }
                    return true
                }
            }
            var all: [Bool] = []
            for try await ok in group { all.append(ok) }
            return all
        }
        XCTAssertEqual(results, [true, true, true, true])
    }
}
