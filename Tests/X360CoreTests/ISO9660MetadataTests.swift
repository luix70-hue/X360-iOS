import XCTest
@testable import X360Core

final class ISO9660MetadataTests: XCTestCase {
    func testParsesPrimaryVolumeDescriptorMetadata() throws {
        let data = makeDescriptor()
        let metadata = try ISO9660VolumeMetadata.parsePrimaryVolumeDescriptor(Data(data))

        XCTAssertEqual(metadata.volumeIdentifier, "BLACK_OPS_II")
        XCTAssertEqual(metadata.volumeSpaceSize, 123_456)
        XCTAssertEqual(metadata.logicalBlockSize, 2_048)
        XCTAssertEqual(metadata.rootDirectoryExtent, 42)
        XCTAssertEqual(metadata.rootDirectorySize, 2_048)
    }

    func testRejectsMismatchedEndianVolumeSize() {
        var bytes = [UInt8](makeDescriptor())
        bytes[87] = 0
        XCTAssertThrowsError(try ISO9660VolumeMetadata.parsePrimaryVolumeDescriptor(Data(bytes))) { error in
            XCTAssertEqual(error as? ISO9660MetadataError, .mismatchedEndianFields)
        }
    }

    func testRejectsRootDirectoryOutsideDeclaredVolume() {
        var bytes = [UInt8](makeDescriptor())
        put32(999_999, at: 158, in: &bytes)
        put32(999_999, at: 162, in: &bytes, bigEndian: true)
        XCTAssertThrowsError(try ISO9660VolumeMetadata.parsePrimaryVolumeDescriptor(Data(bytes))) { error in
            XCTAssertEqual(error as? ISO9660MetadataError, .rootDirectoryOutsideVolume)
        }
    }

    func testRejectsRootRecordWithoutDirectoryFlag() {
        var bytes = [UInt8](makeDescriptor())
        bytes[181] = 0
        XCTAssertThrowsError(try ISO9660VolumeMetadata.parsePrimaryVolumeDescriptor(Data(bytes))) { error in
            XCTAssertEqual(error as? ISO9660MetadataError, .invalidRootDirectoryRecord)
        }
    }

    func testRejectsInvalidRootDirectoryRecord() {
        var bytes = [UInt8](makeDescriptor())
        bytes[156] = 10
        XCTAssertThrowsError(try ISO9660VolumeMetadata.parsePrimaryVolumeDescriptor(Data(bytes))) { error in
            XCTAssertEqual(error as? ISO9660MetadataError, .invalidRootDirectoryRecord)
        }
    }

    func testFileReaderFindsPrimaryDescriptorAfterBootRecord() throws {
        var image = [UInt8](repeating: 0, count: 18 * 2_048)
        let boot = makeDescriptor(type: 0)
        let primary = makeDescriptor()
        image.replaceSubrange((16 * 2_048)..<(17 * 2_048), with: boot)
        image.replaceSubrange((17 * 2_048)..<(18 * 2_048), with: primary)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".iso")
        try Data(image).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertEqual(try ISO9660VolumeMetadata.parse(fileURL: url).volumeIdentifier, "BLACK_OPS_II")
    }

    private func makeDescriptor(type: UInt8 = 1) -> [UInt8] {
        var b = [UInt8](repeating: 0, count: 2_048)
        b[0] = type
        b.replaceSubrange(1...5, with: Array("CD001".utf8))
        b[6] = 1
        b.replaceSubrange(40...51, with: Array("BLACK_OPS_II".utf8))
        put32(123_456, at: 80, in: &b)
        put32(123_456, at: 84, in: &b, bigEndian: true)
        put16(2_048, at: 128, in: &b)
        put16(2_048, at: 130, in: &b, bigEndian: true)
        b[156] = 34
        b[181] = 0x02
        put32(42, at: 158, in: &b)
        put32(42, at: 162, in: &b, bigEndian: true)
        put32(2_048, at: 166, in: &b)
        put32(2_048, at: 170, in: &b, bigEndian: true)
        b[188] = 1
        b[189] = 0
        return b
    }

    private func put32(_ value: UInt32, at offset: Int, in bytes: inout [UInt8], bigEndian: Bool = false) {
        for index in 0..<4 {
            let shift = bigEndian ? (3 - index) * 8 : index * 8
            bytes[offset + index] = UInt8((value >> UInt32(shift)) & 0xff)
        }
    }

    private func put16(_ value: UInt16, at offset: Int, in bytes: inout [UInt8], bigEndian: Bool = false) {
        for index in 0..<2 {
            let shift = bigEndian ? (1 - index) * 8 : index * 8
            bytes[offset + index] = UInt8((value >> UInt16(shift)) & 0xff)
        }
    }
}
