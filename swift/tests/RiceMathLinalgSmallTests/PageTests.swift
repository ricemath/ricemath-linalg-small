import XCTest
@testable import RiceMathLinalgSmall

final class PageTests: XCTestCase {
    private func block(_ text: String, _ language: String) -> String? {
        guard let section = text.range(of: "\n## Example") else { return nil }
        guard let start = text.range(of: "```\(language)\n", range: section.upperBound..<text.endIndex) else { return nil }
        guard let end = text.range(of: "```", range: start.upperBound..<text.endIndex) else { return nil }
        return String(text[start.upperBound..<end.lowerBound])
    }

    func testPageStructureAndExample() throws {
        // Given swift/README.md, when it is read, then it is a finished page and its example is the example program.
        let page = try readText("swift/README.md")
        XCTAssertFalse(page.contains("<!-- package: in preparation -->"))
        XCTAssertTrue(page.contains("<!-- user-page -->") && page.contains("**Languages:**"))
        for section in ["## Install", "## Example", "## Errors", "## Functions", "## Release notes"] {
            XCTAssertTrue(page.contains("\n\(section)"), "Page lacks \(section)")
        }
        let code = try XCTUnwrap(block(page, "swift"), "Complete example missing")
        XCTAssertNotNil(block(page, "text"), "Example output missing")
        let program = try readText("swift/Sources/RiceMathLinalgSmallExample/main.swift")
        XCTAssertEqual(code, program, "The example of the page is not the example program")
    }
}
