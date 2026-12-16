/// Prefix match on the first preferred language tag. Anything else is English.
public func languageCode(preferred: String?) -> String {
    let lang = preferred?.lowercased() ?? "en"
    if lang.hasPrefix("ko") { return "ko" }
    if lang.hasPrefix("ja") { return "ja" }
    if lang.hasPrefix("zh") { return "zh" }
    if lang.hasPrefix("es") { return "es" }
    if lang.hasPrefix("de") { return "de" }
    if lang.hasPrefix("fr") { return "fr" }
    return "en"
}

public func localizedString(_ strings: [String: String], code: String) -> String {
    strings[code] ?? strings["en"] ?? ""
}
