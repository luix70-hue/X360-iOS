import XCTest
@testable import X360Core

final class Xbox360ContentDirectoryScannerTests: XCTestCase {
    func testRecognizesWindowsStyleDLCPathAndNormalizesCase() {
        let result = Xbox360ContentDirectoryScanner.inspect(
            path: #"C:\Xbox\Content\0000000000000000\415608c3\00000002"#
        )

        XCTAssertEqual(result?.kind, .downloadableContent)
        XCTAssertEqual(result?.titleID, "415608C3")
        XCTAssertEqual(result?.contentDirectory, "00000002")
    }

    func testRecognizesWindowsStyleTitleUpdatePath() {
        let result = Xbox360ContentDirectoryScanner.inspect(
            path: #"D:\Content\0000000000000000\415608C3\000B0000"#
        )

        XCTAssertEqual(result?.kind, .titleUpdate)
        XCTAssertEqual(result?.titleID, "415608C3")
    }

    func testRecognizesSavedGamePathWithRepeatedSeparators() {
        let result = Xbox360ContentDirectoryScanner.inspect(
            path: "/Content//0000000000000000/415608C3/00000001/"
        )

        XCTAssertEqual(result?.kind, .savedGame)
        XCTAssertEqual(result?.titleID, "415608C3")
    }

    func testDoesNotTreatMarkerWithoutTitleIDAsContent() {
        XCTAssertNil(Xbox360ContentDirectoryScanner.inspect(path: #"C:\Downloads\00000002\file.bin"#))
        XCTAssertNil(Xbox360ContentDirectoryScanner.inspect(path: "/Content/not-a-title/00000002"))
    }
}
