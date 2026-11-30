import Foundation

/// Shared helpers so every screen reads and writes dates and amounts the same way.
enum LedgerFormatters {

    /// The API's wire format ("yyyy-MM-dd"). POSIX locale + Gregorian calendar
    /// keep it stable no matter the device's language or calendar settings.
    private static func makeAPIDateFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }

    static func date(from apiString: String) -> Date? {
        makeAPIDateFormatter().date(from: apiString)
    }

    static func apiString(from date: Date) -> String {
        makeAPIDateFormatter().string(from: date)
    }

    /// Friendly display date for lists, e.g. "Nov 22, 2026".
    static func displayDate(from apiString: String) -> String {
        guard let date = date(from: apiString) else { return apiString }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}

enum AmountInput {

    /// Parses what the user typed. Uses the device locale first (so "8,50" works
    /// where a comma is the decimal separator), then falls back to a "." format.
    static func parse(_ text: String) -> Decimal? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        for locale in [Locale.current, Locale(identifier: "en_US_POSIX")] {
            let formatter = NumberFormatter()
            formatter.locale = locale
            formatter.numberStyle = .decimal
            formatter.generatesDecimalNumbers = true

            if let number = formatter.number(from: trimmed) as? NSDecimalNumber {
                return number.decimalValue
            }
        }
        return nil
    }

    /// The API accepts at most two decimal places.
    static func hasAtMostTwoDecimals(_ amount: Decimal) -> Bool {
        var source = amount
        var rounded = Decimal()
        NSDecimalRound(&rounded, &source, 2, .plain)
        return rounded == amount
    }

    /// Text to pre-fill an amount field when editing (locale-aware, no grouping).
    static func editableString(from amount: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.locale = .current
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter.string(from: amount as NSDecimalNumber) ?? "\(amount)"
    }
}
