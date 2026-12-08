import XCTest
@testable import X360Core

final class GDFXVolumeMetadataTests: XCTestCase {
    func testParsesKnownXboxDiscMarkerAndRootGeometry() throws {
        let url = try makeDiscImage(rootSector: 40, rootSize: 13)
        defer { try? FileManager.default.removeItem(at: url) }

        let metadata = try GDFXVolumeMetadata.parse(fileURL: url)
        XCTAssertEqual(metadata.gamePartitionOffset, 0)
        XCTAssertEqual(metadata.rootDirectorySector, 40)
        XCTAssertEqual(metadata.rootDirectorySize, 13)
        XCTAssertEqual(metadata.rootDirectoryOffset, 81_920)
    }

    func testInspectorPrefersGDFXOverGenericISOExtension() throws {
        let url = try makeDiscImage(rootSector: 40, rootSize: 13, extension: "iso")
        defer { try? FileManager.default.removeItem(at: url) }

        let result = Xbox360GameFormatInspector.inspect(url: url)
        XCTAssertEqual(result.format, .gdfx)
        XCTAssertTrue(result.isRecognized)

        let plan = try Xbox360LoadPlan.prepare(url: url)
        XCTAssertEqual(plan.format, .gdfx)
        XCTAssertEqual(plan.gdfxMetadata?.rootDirectorySector, 40)
        XCTAssertEqual(plan.blocker, .gdfxFilesystemAndExecutableDiscoveryRequired)
        XCTAssertFalse(plan.canExecute)
    }

    func testRejectsRootDirectoryOutsideImage() throws {
        let url = try makeDiscImage(rootSector: 500, rootSize: 13, padToRoot: false)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertThrowsError(try GDFXVolumeMetadata.parse(fileURL: url)) { error in
            XCTAssertEqual(error as? GDFXVolumeMetadataError, .invalidOrMissingVolume)
        }
    }

    func testRejectsRootDirectorySizeOutsideSupportedBounds() throws {
        let url = try makeDiscImage(rootSector: 40, rootSize: 32 * 1_024 * 1_024 + 1)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertThrowsError(try GDFXVolumeMetadata.parse(fileURL: url)) { error in
            XCTAssertEqual(error as? GDFXVolumeMetadataError, .invalidOrMissingVolume)
        }
    }

    private func makeDiscImage(
        rootSector: UInt32,
        rootSize: UInt32,
        extension fileExtension: String = "bin",
        padToRoot: Bool = true
    ) throws -> URL {
        let sectorSize = 2_048
        let rootOffset = Int(rootSector) * sectorSize
        let minimumSize = 32 * sectorSize + 28
        let fileSize = padToRoot ? max(minimumSize, rootOffset + Int(rootSize)) : minimumSize
        var bytes = [UInt8](repeating: 0, count: fileSize)
        let headerOffset = 32 * sectorSize
        bytes.replaceSubrange(headerOffset..<(headerOffset + 20), with: Array("MICROSOFT*XBOX*MEDIA".utf8))
        putLittleEndian(rootSector, into: &bytes, at: headerOffset + 20)
        putLittleEndian(rootSize, into: &bytes, at: headerOffset + 24)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(fileExtension)
        try Data(bytes).write(to: url)
        return url
    }

    private func putLittleEndian(_ value: UInt32, into bytes: inout [UInt8], at offset: Int) {
        for index in 0..<4 {
            bytes[offset + index] = UInt8((value >> (index * 8)) & 0xFF)
        }
    }
}
