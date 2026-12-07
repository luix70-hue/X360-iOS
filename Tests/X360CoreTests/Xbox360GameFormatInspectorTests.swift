import XCTest
@testable import X360Core

final class Xbox360GameFormatInspectorTests: XCTestCase {
    func testRecognizesISO9660DescriptorWithCorrectFieldOffsets() throws {
        var bytes = [UInt8](repeating: 0, count: 32_775)
        bytes[32_768] = 1
        bytes.replaceSubrange(32_769...32_773, with: Array("CD001".utf8))
        bytes[32_774] = 1

        let url = try makeTemporaryFile(data: Data(bytes), extension: "iso")
        defer { try? FileManager.default.removeItem(at: url) }

        let result = Xbox360GameFormatInspector.inspect(url: url)
        XCTAssertEqual(result.format, .iso)
        XCTAssertTrue(result.isRecognized)
    }

    func testDoesNotAcceptSignatureAtDescriptorTypeByte() throws {
        var bytes = [UInt8](repeating: 0, count: 32_775)
        bytes.replaceSubrange(32_768...32_772, with: Array("CD001".utf8))
        bytes[32_773] = 1
        bytes[32_774] = 1

        let url = try makeTemporaryFile(data: Data(bytes), extension: "iso")
        defer { try? FileManager.default.removeItem(at: url) }

        let result = Xbox360GameFormatInspector.inspect(url: url)
        XCTAssertEqual(result.format, .iso)
        XCTAssertFalse(result.isRecognized)
    }

    func testRejectsISO9660DescriptorWithUnsupportedVersion() throws {
        var bytes = [UInt8](repeating: 0, count: 32_775)
        bytes[32_768] = 1
        bytes.replaceSubrange(32_769...32_773, with: Array("CD001".utf8))
        bytes[32_774] = 2

        let url = try makeTemporaryFile(data: Data(bytes), extension: "iso")
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertFalse(Xbox360GameFormatInspector.inspect(url: url).isRecognized)
    }

    private func makeTemporaryFile(data: Data, extension fileExtension: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(fileExtension)
        try data.write(to: url)
        return url
    }
}
