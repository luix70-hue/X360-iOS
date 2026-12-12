import XCTest
@testable import X360Core

final class X360CoreTests: XCTestCase {
    func testXbox360ContentDirectoryScannerRecognizesBO2DLCAndTitleID() {
        let result = Xbox360ContentDirectoryScanner.inspect(path: "/Content/0000000000000000/415608C3/00000002")
        XCTAssertEqual(result?.kind, .downloadableContent)
        XCTAssertEqual(result?.titleID, "415608C3")
    }

    func testXbox360ContentDirectoryScannerRecognizesTitleUpdates() {
        let result = Xbox360ContentDirectoryScanner.inspect(path: "Content/0000000000000000/415608C3/000B0000")
        XCTAssertEqual(result?.kind, .titleUpdate)
        XCTAssertEqual(result?.titleID, "415608C3")
    }

    func testXbox360ContentDirectoryScannerRecognizesSavedGames() {
        let result = Xbox360ContentDirectoryScanner.inspect(path: "Content/0000000000000000/415608C3/00000001")
        XCTAssertEqual(result?.kind, .savedGame)
        XCTAssertEqual(result?.titleID, "415608C3")
    }

    func testXbox360ContentDirectoryScannerIgnoresUnrelatedPaths() {
        XCTAssertNil(Xbox360ContentDirectoryScanner.inspect(path: "Downloads/00000002/file.bin"))
    }

    func testXEX2HeaderParsesFixedFieldsAndOptionalHeaders() throws {
        var bytes = Array(repeating: UInt8(0), count: 40)
        bytes.replaceSubrange(0..<4, with: Array("XEX2".utf8))
        func put(_ value: UInt32, at offset: Int) {
            for index in 0..<4 {
                bytes[offset + index] = UInt8((value >> ((3 - index) * 8)) & 0xFF)
            }
        }
        put(0x1234, at: 4)
        put(0x200, at: 8)
        put(0x80, at: 16)
        put(2, at: 20)
        put(0x0001_0100, at: 24)
        put(0x8200, at: 28)
        put(0x0001_0201, at: 32)
        put(0x8200_0000, at: 36)

        let header = try XEX2Header.parse(Data(bytes))
        XCTAssertEqual(header.moduleFlags, 0x1234)
        XCTAssertEqual(header.peDataOffset, 0x200)
        XCTAssertEqual(header.securityInfoOffset, 0x80)
        XCTAssertEqual(header.entryPoint, 0x8200)
        XCTAssertEqual(header.imageBaseAddress, 0x8200_0000)
    }

    func testXEX2HeaderRejectsInvalidMagicAndTruncatedTables() {
        XCTAssertThrowsError(try XEX2Header.parse(Data(repeating: 0, count: 24)))
        var bytes = Array(repeating: UInt8(0), count: 24)
        bytes.replaceSubrange(0..<4, with: Array("XEX2".utf8))
        bytes[23] = 1
        XCTAssertThrowsError(try XEX2Header.parse(Data(bytes)))
    }
}
