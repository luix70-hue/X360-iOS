import Foundation
import XCTest
@testable import X360Core

final class Xbox360LoadPlanTests: XCTestCase {
    func testXEXFileProducesMetadataOnlyLoadPlan() throws {
        var bytes = Array(repeating: UInt8(0), count: 24)
        bytes.replaceSubrange(0..<4, with: Array("XEX2".utf8))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("xex")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(bytes).write(to: url)

        let plan = try Xbox360LoadPlan.prepare(url: url)
        XCTAssertEqual(plan.format, .executableXEX)
        XCTAssertNotNil(plan.xexHeader)
        XCTAssertEqual(plan.blocker, .xexImageTransformationRequired)
        XCTAssertFalse(plan.canExecute)
    }

    func testUnknownFileDoesNotBecomeExecutable() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("bin")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data([0, 1, 2, 3]).write(to: url)

        let plan = try Xbox360LoadPlan.prepare(url: url)
        XCTAssertEqual(plan.format, .unknown)
        XCTAssertEqual(plan.blocker, .unsupportedOrUnrecognizedFormat)
        XCTAssertFalse(plan.canExecute)
    }
}
