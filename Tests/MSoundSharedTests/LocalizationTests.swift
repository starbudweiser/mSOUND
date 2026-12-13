import Foundation
import MSoundShared
import XCTest

final class LocalizationTests: XCTestCase {
    func testSystemPreferenceMatching() {
        XCTAssertEqual(InterfaceLanguage.match(["de-DE", "ja-JP", "en-GB"]), .ja)
        XCTAssertEqual(InterfaceLanguage.match(["zh-CN"]), .zhHans)
        XCTAssertEqual(InterfaceLanguage.match(["zh-HK"]), .zhHant)
        XCTAssertEqual(InterfaceLanguage.match(["zh-Hans-TW"]), .zhHans)
        XCTAssertEqual(InterfaceLanguage.match(["zh-Hant-CN"]), .zhHant)
        XCTAssertEqual(InterfaceLanguage.match(["it-CH", "es-419"]), .it)
        XCTAssertEqual(InterfaceLanguage.match(["pt-PT", "de"]), .en)
    }

    func testResourcesHaveMatchingKeysAndPlaceholders() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Sources/MSoundShared/Resources")
        let placeholders = try NSRegularExpression(pattern: "%(?:\\d+\\$)?[@d]")
        func load(_ language: InterfaceLanguage) throws -> [String: String] {
            let url = root.appendingPathComponent("\(language.rawValue).lproj/Localizable.strings")
            return try XCTUnwrap(try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
                                 as? [String: String])
        }

        func signature(_ value: String) -> [String] {
            placeholders.matches(in: value, range: NSRange(value.startIndex..., in: value))
                .compactMap { Range($0.range, in: value).map { String(value[$0]) } }
        }

        let english = try load(.en)
        for language in InterfaceLanguage.allCases where language != .system {
            let table = try load(language)
            XCTAssertEqual(Set(table.keys), Set(english.keys), language.rawValue)
            for (key, value) in english {
                let translated = try XCTUnwrap(table[key])
                XCTAssertFalse(translated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, key)
                XCTAssertEqual(signature(translated), signature(value), "\(language.rawValue): \(key)")
            }
        }
    }
}
