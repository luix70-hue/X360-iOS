import XCTest
@testable import X360Core

final class GDFXDirectoryReaderTests: XCTestCase {
    func testReadsRootFilesAndFindsDefaultXEX() throws {
        let url = try makeDiscImage()
        defer { try? FileManager.default.removeItem(at: url) }

        let volume = try GDFXVolumeMetadata.parse(fileURL: url)
        let entries = try GDFXDirectoryReader().readRoot(fileURL: url, volume: volume)
        XCTAssertEqual(entries.map(\\.name), ["default.xex"])
        XCTAssertEqual(entries[0].size, 4)
        XCTAssertEqual(entries[0].fileOffset, 41 * 2_048)
        XCTAssertTrue(entries[0].isExecutable)

        let executable = try XCTUnwrap(
            GDFXDirectoryReader().findDefaultXEX(fileURL: url, volume: volume)
        )
        XCTAssertEqual(executable.name, "default.xex")
    }

    func testLoadPlanParsesEmbeddedDefaultXEXHeader() throws {
        let url = try makeDiscImage(fileSize: 24)
        defer { try? FileManager.default.removeItem(at: url) }

        var xex = [UInt8](repeating: 0, count: 24)
        xex.replaceSubrange(0..<4, with: Array("XEX2".utf8))
        let handle = try FileHandle(forWritingTo: url)
        try handle.seek(toOffset: 41 * 2_048)
        try handle.write(contentsOf: Data(xex))
        try handle.close()

        let plan = try Xbox360LoadPlan.prepare(url: url)
        XCTAssertEqual(plan.gdfxDefaultXEX?.name, "default.xex")
        XCTAssertNotNil(plan.gdfxDefaultXEXHeader)
        XCTAssertFalse(plan.canExecute)
    }

    func testRejectsFileEntryWhoseDataRunsPastImageEnd() throws {
        let url = try makeDiscImage(fileSector: 500, fileSize: 64, padFile: false)
        defer { try? FileManager.default.removeItem(at: url) }

        let volume = try GDFXVolumeMetadata.parse(fileURL: url)
        XCTAssertThrowsError(try GDFXDirectoryReader().readRoot(fileURL: url, volume: volume)) { error in
            XCTAssertEqual(error as? GDFXDirectoryReaderError, .outOfBounds)
        }
    }

    func testRejectsCyclicDirectoryTreeLinks() throws {
        let url = try makeDiscImage(leftNode: 6)
        defer { try? FileManager.default.removeItem(at: url) }

        let volume = try GDFXVolumeMetadata.parse(fileURL: url)
        XCTAssertThrowsError(try GDFXDirectoryReader().readRoot(fileURL: url, volume: volume)) { error in
            XCTAssertEqual(error as? GDFXDirectoryReaderError, .directoryCycle)
        }
    }

    private func makeDiscImage(
        fileSector: UInt32 = 41,
        fileSize: UInt32 = 4,
        padFile: Bool = true,
        leftNode: UInt16 = 0
    ) throws -> URL {
        let sectorSize = 2_048
        let rootSector: UInt32 = 40
        let rootSize: UInt32 = 64
        let rootOffset = Int(rootSector) * sectorSize
        let fileOffset = Int(fileSector) * sectorSize
        let imageSize = padFile ? max(fileOffset + Int(fileSize), rootOffset + Int(rootSize)) : rootOffset + Int(rootSize)
        var bytes = [UInt8](repeating: 0, count: imageSize)

        let headerOffset = 32 * sectorSize
        bytes.replaceSubrange(headerOffset..<(headerOffset + 20), with: Array("MICROSOFT*XBOX*MEDIA".utf8))
        putLittleEndian(rootSector, into: &bytes, at: headerOffset + 20)
        putLittleEndian(rootSize, into: &bytes, at: headerOffset + 24)

        putLittleEndian(leftNode, into: &bytes, at: rootOffset)
        putLittleEndian(UInt16(0), into: &bytes, at: rootOffset + 2)
        putLittleEndian(fileSector, into: &bytes, at: rootOffset + 4)
        putLittleEndian(fileSize, into: &bytes, at: rootOffset + 8)
        bytes[rootOffset + 12] = 0
        let name = Array("default.xex".utf8)
        bytes[rootOffset + 13] = UInt8(name.count)
        bytes.replaceSubrange((rootOffset + 14)..<(rootOffset + 14 + name.count), with: name)

        if leftNode != 0 {
            let secondEntry = rootOffset + Int(leftNode) * 4
            putLittleEndian(leftNode, into: &bytes, at: secondEntry)
            putLittleEndian(UInt16(0), into: &bytes, at: secondEntry + 2)
            putLittleEndian(fileSector, into: &bytes, at: secondEntry + 4)
            putLittleEndian(fileSize, into: &bytes, at: secondEntry + 8)
            bytes[secondEntry + 12] = 0
            bytes[secondEntry + 13] = 1
            bytes[secondEntry + 14] = 0x62
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("iso")
        try Data(bytes).write(to: url)
        return url
    }

    private func putLittleEndian(_ value: UInt16, into bytes: inout [UInt8], at offset: Int) {
        bytes[offset] = UInt8(value & 0xFF)
        bytes[offset + 1] = UInt8((value >> 8) & 0xFF)
    }

    private func putLittleEndian(_ value: UInt32, into bytes: inout [UInt8], at offset: Int) {
        for index in 0..<4 {
            bytes[offset + index] = UInt8((value >> (index * 8)) & 0xFF)
        }
    }
}
