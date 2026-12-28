import Foundation
@testable import RiceMathLinalgSmall

/// The top folder of the repository, found from this file: swift/tests/RiceMathLinalgSmallTests/.
let repositoryRoot: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()

/// Read a text file of the repository. A missing file is a failure of the test.
func readText(_ path: String) throws -> String {
    try String(contentsOf: repositoryRoot.appendingPathComponent(path), encoding: .utf8)
}

func int64s(_ text: String) -> [Int64] {
    text.isEmpty ? [] : text.split(separator: ",").map { Int64($0)! }
}

func int128s(_ text: String) -> [Int128] {
    text.isEmpty ? [] : text.split(separator: ",").map { Int128($0)! }
}

func joined(_ values: [Rational]) -> String { values.map(\.description).joined(separator: ",") }

/// Rows of a fixture file: the first two lines are the comment and the header.
func fixtureRows(_ path: String) throws -> [[String]] {
    try readText(path).split(separator: "\n", omittingEmptySubsequences: true).dropFirst(2).map {
        $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
    }
}

/// C function names in the header, without the prefix.
func headerNames(_ text: String) -> [String] {
    let pattern = try! NSRegularExpression(pattern: #"int32_t rm_(?:linalgsmall|python)_(\w+)\("#)
    let range = NSRange(text.startIndex..., in: text)
    return pattern.matches(in: text, range: range).map { String(text[Range($0.range(at: 1), in: text)!]) }
}

func camel(_ name: String) -> String {
    let words = name.split(separator: "_").map(String.init)
    return words[0] + words.dropFirst().map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
}

/// Names with no call in the source and no line in the reason file.
func uncovered(_ names: [String], source: String, reasons: String) -> [String] {
    let listed = Set(reasons.split(separator: "\n").filter { !$0.hasPrefix("#") && !$0.isEmpty }
        .map { String($0.split(separator: "\t", omittingEmptySubsequences: false)[0]) })
    return names.filter { name in
        let call = source.range(of: #"\brm_(linalgsmall|python)_"# + name + #"\b"#, options: .regularExpression) != nil
        return !call && !listed.contains(name) && !listed.contains("rm_linalgsmall_" + name)
            && !listed.contains("rm_python_" + name)
    }
}

func sourceText() throws -> String {
    let folder = repositoryRoot.appendingPathComponent("swift/Sources/RiceMathLinalgSmall")
    let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".swift") }.sorted()
    return try files.map { try String(contentsOf: folder.appendingPathComponent($0), encoding: .utf8) }.joined(separator: "\n")
}
