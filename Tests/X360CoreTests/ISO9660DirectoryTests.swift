import XCTest
@testable import X360Core

final class ISO9660DirectoryTests: XCTestCase {
    func testParsesDirectoryAndFileEntries() throws {
        let bytes = makeRecord(name: "default.xex;1", extent: 77, size: 9_216, flags: 0)
        let directory = makeRecord(name: "media", extent: 88, size: 2_048, flags: 0x02)
        let records = try ISO9660DirectoryRecord.parseRecords(Data(bytes + directory))

        XCTAssertEqual(records.count, 2)
        XCTAssertEqual(records[0].name, "default.xex")
        XCTAssertEqual(records[0].extentLocation, 77)
        XCTAssertEqual(records[0].dataLength, 9_216)
        XCTAssertFalse(records[0].isDirectory)
        XCTAssertEqual(records[1].name, "media")
        XCTAssertTrue(records[1].isDirectory)
    }

    func testZeroLengthRecordSkipsToNextLogicalBlock() throws {
        let file = makeRecord(name: "one.bin;1", extent: 3, size: 10, flags: 0)
        var bytes = [UInt8](repeating: 0, count: 2_048)
        bytes.replaceSubrange(0..<file.count, with: file)
        let second = makeRecord(name: "two.bin;1", extent: 4, size: 20, flags: 0)
        bytes.append(contentsOf: second)

        let records = try ISO9660DirectoryRecord.parseRecords(Data(bytes))
        XCTAssertEqual(records.map(\.name), ["one.bin", "two.bin"])
    }

    func testRejectsDirectoryReadAboveConfiguredLimit() {
        let volume = ISO9660VolumeMetadata(
            volumeIdentifier: "TEST",
            volumeSpaceSize: 10_000,
            logicalBlockSize: 2_048,
            rootDirectoryExtent: 10,
            rootDirectorySize: 4_096
        )
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        XCTAssertThrowsError(try ISO9660DirectoryRecord.readRootDirectory(fileURL: url, volume: volume, maximumBytes: 1)) { error in
            XCTAssertEqual(error as? ISO9660DirectoryError, .directoryTooLarge)
        }
    }


    func testReadsRootDirectoryAtDeclaredExtent() throws {
        let entry = makeRecord(name: "default.xex;1", extent: 77, size: 9_216, flags: 0)
        var image = [UInt8](repeating: 0, count: 20 * 2_048)
        image.replaceSubrange((10 * 2_048)..<(10 * 2_048 + entry.count), with: entry)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".iso")
        try Data(image).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let volume = ISO9660VolumeMetadata(
            volumeIdentifier: "TEST",
            volumeSpaceSize: 20,
            logicalBlockSize: 2_048,
            rootDirectoryExtent: 10,
            rootDirectorySize: 2_048
        )
        let entries = try ISO9660DirectoryRecord.readRootDirectory(fileURL: url, volume: volume)
        XCTAssertEqual(entries.first?.name, "default.xex")
        let candidates = try ISO9660DirectoryRecord.findXEXFiles(fileURL: url, volume: volume)
        XCTAssertEqual(candidates.first?.path, "default.xex")
    }

    private func makeRecord(name: String, extent: UInt32, size: UInt32, flags: UInt8) -> [UInt8] {
        let identifier = Array(name.utf8)
        let length = 33 + identifier.count + (identifier.count % 2 == 0 ? 1 : 0)
        var b = [UInt8](repeating: 0, count: length)
        b[0] = UInt8(length)
        put32(extent, at: 2, in: &b)
        put32(extent, at: 6, in: &b, bigEndian: true)
        put32(size, at: 10, in: &b)
        put32(size, at: 14, in: &b, bigEndian: true)
        b[25] = flags
        b[28] = 1
        b[30] = 0
        b[31] = 1
        b[32] = UInt8(identifier.count)
        b.replaceSubrange(33..<(33 + identifier.count), with: identifier)
        return b
    }

    private func put32(_ value: UInt32, at offset: Int, in bytes: inout [UInt8], bigEndian: Bool = false) {
        for index in 0..<4 {
            let shift = bigEndian ? (3 - index) * 8 : index * 8
            bytes[offset + index] = UInt8((value >> UInt32(shift)) & 0xff)
        }
    }
}
