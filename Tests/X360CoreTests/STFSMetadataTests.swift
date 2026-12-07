import XCTest
@testable import X360Core

final class STFSMetadataTests: XCTestCase {
    func testParsesCONMetadataFields() throws {
        var bytes = [UInt8](repeating: 0, count: 0x364)
        bytes.replaceSubrange(0..<4, with: Array("CON ".utf8))
        put(0x00000002, into: &bytes, at: 0x344)
        put(0x415608C3, into: &bytes, at: 0x360)

        let metadata = try STFSMetadata.parse(Data(bytes))
        XCTAssertEqual(metadata.signature, "CON ")
        XCTAssertEqual(metadata.contentType, 2)
        XCTAssertEqual(metadata.titleID, 0x415608C3)
        XCTAssertEqual(metadata.titleIDHex, "415608C3")
    }

    func testParsesLIVEAndPIRSSignatures() throws {
        for signature in ["LIVE", "PIRS"] {
            var bytes = [UInt8](repeating: 0, count: 0x364)
            bytes.replaceSubrange(0..<4, with: Array(signature.utf8))
            XCTAssertEqual(try STFSMetadata.parse(Data(bytes)).signature, signature)
        }
    }

    func testRejectsUnknownSignature() {
        XCTAssertThrowsError(try STFSMetadata.parse(Data(repeating: 0, count: 0x364))) { error in
            XCTAssertEqual(error as? STFSMetadataError, .invalidSignature)
        }
    }

    func testRejectsTruncatedHeader() {
        XCTAssertThrowsError(try STFSMetadata.parse(Data("CON ".utf8))) { error in
            XCTAssertEqual(error as? STFSMetadataError, .truncatedHeader)
        }
    }

    private func put(_ value: UInt32, into bytes: inout [UInt8], at offset: Int) {
        for index in 0..<4 {
            bytes[offset + index] = UInt8((value >> ((3 - index) * 8)) & 0xFF)
        }
    }
}
