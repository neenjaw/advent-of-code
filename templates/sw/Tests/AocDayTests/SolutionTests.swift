import Foundation
import XCTest
@testable import AocDay

final class SolutionTests: XCTestCase {
    func testInputFileExists() {
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let inputURL = packageRoot.appendingPathComponent("input.txt")
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(
            atPath: inputURL.path,
            isDirectory: &isDirectory
        )
        XCTAssertTrue(
            exists && !isDirectory.boolValue,
            "Missing puzzle input: \(inputURL.path)"
        )
    }

    func testPart1Sample() throws {
        let input = try loadSample("part1")
        XCTAssertEqual(Solution.part1(input), "3")
    }

    func testPart2Sample() throws {
        let input = try loadSample("part2")
        XCTAssertEqual(Solution.part2(input), "10")
    }

    func testPart1Input() throws {
        try XCTSkipIf(true, "Set the expected answer to enable this test")
        let input = try loadInput()
        XCTAssertEqual(Solution.part1(input), "TODO")
    }

    func testPart2Input() throws {
        try XCTSkipIf(true, "Set the expected answer to enable this test")
        let input = try loadInput()
        XCTAssertEqual(Solution.part2(input), "TODO")
    }

    private func loadSample(_ name: String) throws -> String {
        guard let url = Bundle.module.url(forResource: name, withExtension: "txt") else {
            throw SampleError.notFound(name)
        }

        return try String(contentsOf: url, encoding: .utf8)
    }

    private func loadInput() throws -> String {
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let inputURL = packageRoot.appendingPathComponent("input.txt")
        return try String(contentsOf: inputURL, encoding: .utf8)
    }
}

private enum SampleError: Error {
    case notFound(String)
}
