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
        XCTAssertEqual(plan.format, .xex)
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

    func testSTFSLoadPlanExposesHeaderMetadataWithoutClaimingExecution() throws {
        var bytes = [UInt8](repeating: 0, count: 0x364)
        bytes.replaceSubrange(0..<4, with: Array("LIVE".utf8))
        let fields: [(Int, UInt32)] = [(0x344, 2), (0x360, 0x415608C3)]
        for (offset, value) in fields {
            for index in 0..<4 {
                bytes[offset + index] = UInt8((value >> ((3 - index) * 8)) & 0xFF)
            }
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("live")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(bytes).write(to: url)

        let plan = try Xbox360LoadPlan.prepare(url: url)
        XCTAssertEqual(plan.format, .stfs)
        XCTAssertEqual(plan.stfsMetadata?.signature, "LIVE")
        XCTAssertEqual(plan.stfsMetadata?.titleIDHex, "415608C3")
        XCTAssertEqual(plan.blocker, .stfsMetadataAndTrustValidationRequired)
        XCTAssertFalse(plan.canExecute)
    }
}
