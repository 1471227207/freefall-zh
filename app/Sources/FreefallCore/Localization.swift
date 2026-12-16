import Foundation

public struct AppLanguage: Identifiable, Hashable, Sendable {
    public let code: String
    public let name: String
    public var id: String { code }

    public init(code: String, name: String) {
        self.code = code
        self.name = name
    }
}

public enum AppLocalization {
    public static let defaultCode = "zh-Hans"
    public static let defaultsKey = "uiLanguage"

    public static var currentCode: String {
        guard let code = UserDefaults.standard.string(forKey: defaultsKey), !code.isEmpty else {
            return defaultCode
        }
        return code
    }

    public static var current: AppLanguage {
        let code = currentCode
        return AppLanguage(code: code, name: nativeName(for: code))
    }

    public static var available: [AppLanguage] {
        discoveredCodes().map { AppLanguage(code: $0, name: nativeName(for: $0)) }
    }

    public static func setLanguage(_ code: String) {
        UserDefaults.standard.set(code, forKey: defaultsKey)
    }

    public static func nativeName(for code: String) -> String {
        if let name = Locale(identifier: code).localizedString(forIdentifier: code), !name.isEmpty {
            return name
        }
        switch code {
        case "en": return "English"
        case "zh-Hans": return "简体中文"
        default: return code
        }
    }

    public static func translate(_ key: String) -> String {
        translationTable(for: currentCode)[key] ?? key
    }

    private static let cacheLock = NSLock()
    private static var tables: [String: [String: String]] = [:]

    private static func translationTable(for code: String) -> [String: String] {
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if let table = tables[code] {
            return table
        }
        let table = loadTable(for: code)
        tables[code] = table
        return table
    }

    private static func loadTable(for code: String) -> [String: String] {
        guard let path = Bundle.main.path(
            forResource: "Localizable",
            ofType: "strings",
            inDirectory: nil,
            forLocalization: code
        ), let dictionary = NSDictionary(contentsOfFile: path) else {
            return [:]
        }

        var table: [String: String] = [:]
        for (key, value) in dictionary {
            if let key = key as? String, let value = value as? String {
                table[key] = value
            }
        }
        return table
    }

    private static func discoveredCodes() -> [String] {
        var codes: [String] = []
        for code in Bundle.main.localizations where code != "Base" {
            guard Bundle.main.path(
                forResource: "Localizable",
                ofType: "strings",
                inDirectory: nil,
                forLocalization: code
            ) != nil else {
                continue
            }
            if !codes.contains(code) {
                codes.append(code)
            }
        }

        guard !codes.isEmpty else {
            return ["en", "zh-Hans"]
        }

        let preferred = ["en", "zh-Hans"].filter(codes.contains)
        let remaining = codes.filter { !preferred.contains($0) }.sorted()
        return preferred + remaining
    }
}

public func L(_ key: String) -> String {
    AppLocalization.translate(key)
}

public func LF(_ format: String, _ args: CVarArg...) -> String {
    let translated = AppLocalization.translate(format)
    guard !args.isEmpty else {
        return translated
    }
    return String(format: translated, arguments: args)
}
