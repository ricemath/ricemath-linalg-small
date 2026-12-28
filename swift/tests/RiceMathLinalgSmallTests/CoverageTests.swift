import XCTest
@testable import RiceMathLinalgSmall

final class CoverageTests: XCTestCase {
    func testEveryHeaderFunctionHasACallOrAReason() throws {
        // Given the C headers, when the names are read, then each has a call or a reason line.
        let names = headerNames(try readText("capi/include/ricemath_linalg_small.h"))
        XCTAssertFalse(names.isEmpty, "No header functions found")
        let missing = uncovered(names, source: try sourceText(), reasons: try readText("swift/not-in-this-package.tsv"))
        XCTAssertTrue(missing.isEmpty, "No Swift call and no reason line for: \(missing)")
        print("coverage: \(names.count) header functions checked")
    }

    func testPageNamesEveryHeaderFunction() throws {
        // Given the headers and the page, when the names are read, then the page has a line for each.
        let names = headerNames(try readText("capi/include/ricemath_linalg_small.h"))
        let page = try readText("swift/README.md")
        for name in names {
            XCTAssertTrue(page.contains("`\(camel(name))("), "The page has no line for \(name)")
        }
    }

    func testAMissingCallIsNamed() throws {
        // Given a name with no call and no reason, when the check runs, then it names the function.
        let source = try sourceText()
        XCTAssertEqual(uncovered(["no_such_call"], source: source, reasons: ""), ["no_such_call"])
        XCTAssertEqual(uncovered(["no_such_call"], source: source, reasons: "no_such_call\tnot here\n"), [])
        // A name that is only the start of a longer name has no call of its own.
        XCTAssertEqual(uncovered(["inver"], source: source, reasons: ""), ["inver"])
    }
}
