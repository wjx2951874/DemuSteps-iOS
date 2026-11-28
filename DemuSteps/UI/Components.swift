import SwiftUI

enum Theme {
    static let accent = Color(red: 0.16, green: 0.52, blue: 1.0)
    static let success = Color(red: 0.20, green: 0.70, blue: 0.40)
    static let danger = Color(red: 0.92, green: 0.26, blue: 0.24)
    static let background = Color(.systemGroupedBackground)
    static let card = Color(.secondarySystemGroupedBackground)
}

// MARK: - 通用小组件

struct CaptionText: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundColor(.secondary)
    }
}

struct KeyValueRow: View {
    let title: String
    let value: String
    var body: some View {
        HStack {
            Text(title).foregroundColor(.primary)
            Spacer()
            Text(value).foregroundColor(.secondary)
        }
        .font(.subheadline)
    }
}

struct StateBadge: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}

struct EmptyHint: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 26))
                .foregroundColor(.secondary)
            Text(title).font(.subheadline)
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }
}

struct PrimaryButton: View {
    let title: String
    let action: () -> Void
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!enabled)
    }
}

// MARK: - 数字输入

struct NumberField: View {
    let placeholder: String
    @Binding var text: String
    var suffix: String? = nil

    var body: some View {
        HStack {
            TextField(placeholder, text: $text)
                .keyboardType(.numberPad)
            if let suffix = suffix {
                Text(suffix).font(.footnote).foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - 刷步进度浮层

struct ProgressOverlay: View {
    let title: String
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.18).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView()
                Text(title).font(.headline)
                Text(message)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .frame(width: 260)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

// MARK: - 时间格式化

enum Fmt {
    static func short(_ raw: String?) -> String {
        guard let raw = raw else { return "" }
        let clean = raw.replacingOccurrences(of: "T", with: " ")
        if clean.count >= 16 { return String(clean.prefix(16)) }
        return clean
    }

    static func dateOnly(_ raw: String?) -> String {
        guard let raw = raw else { return "" }
        if raw.count >= 10 { return String(raw.prefix(10)) }
        return raw
    }

    static func hhmm(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    static func date(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// yyyy-MM-dd
    static func day(_ date: Date) -> String { Fmt.date(date) }

    static func parseDay(_ raw: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.date(from: String(raw.prefix(10)))
    }
}
