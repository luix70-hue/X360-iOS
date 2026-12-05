import XCTest
@testable import X360Core

final class GameFileInspectorTests: XCTestCase {
    func testRecognizesISOByExtensionWithoutLoadingContents() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("iso")
        try Data([0x01, 0x02, 0x03]).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let result = try GameFileInspector.inspect(url: url)
        XCTAssertEqual(result.format, .discImageISO)
        XCTAssertEqual(result.status, .recognized)
        XCTAssertEqual(result.sizeBytes, 3)
    }

    func testReportsUnsupportedExtension() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("txt")
        try Data([0x01]).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let result = try GameFileInspector.inspect(url: url)
        XCTAssertEqual(result.format, .unknown)
        XCTAssertEqual(result.status, .unsupportedFormat)
    }

    func testReportsConfiguredSizeLimit() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("iso")
        try Data(repeating: 0, count: 8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let result = try GameFileInspector.inspect(url: url, maximumSizeBytes: 4)
        XCTAssertEqual(result.status, .exceedsSizeLimit)
    }
}
