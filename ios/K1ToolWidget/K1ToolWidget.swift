// K1TOOL widgets: Home Screen (small, medium), Lock Screen
// (inline, rectangular, circular) and StandBy.
//
// They compute nothing and make no network calls: they show a ready snapshot
// that the app writes to the App Group after every data refresh
// (lib/home_widget/home_widget_snapshot.dart). So the numbers match
// the app, and the update time is shown.
//
// Styling follows the system: iPhone light/dark theme, tinted and
// clear ("glass") modes — there the system strips colors, so
// status meaning is duplicated by SF Symbols icons.

import SwiftUI
import WidgetKit

private let appGroupId = "group.com.untramp.f1anker.k1"
private let snapshotKey = "snapshot"
private let snapshotVersion = 1

/// Data older than this is marked as stale.
private let staleAfter: TimeInterval = 3 * 60 * 60

// MARK: - Data

struct WidgetCoin: Decodable, Hashable {
    let symbol: String
    let value: String
}

struct WidgetSnapshot: Decodable {
    let v: Int
    let state: String
    let message: String?
    let demo: Bool?
    let demoLabel: String?
    let balanceLabel: String?
    let balance: String?
    let day: String?
    let dayTone: String?
    let dayLabel: String?
    let month: String?
    let monthLabel: String?
    let workersLabel: String?
    let workersOnline: Int?
    let workersTotal: Int?
    let workersTone: String?
    let updated: String?
    let updatedTime: String?
    let updatedAt: Double?
    let coins: [WidgetCoin]?
    let trend: [Double]?

    var isPortfolio: Bool { state == "portfolio" && balance != nil }

    var updatedDate: Date? {
        updatedAt.map { Date(timeIntervalSince1970: $0 / 1000) }
    }

    static func load() -> WidgetSnapshot? {
        guard let json = UserDefaults(suiteName: appGroupId)?.string(forKey: snapshotKey),
              let data = json.data(using: .utf8),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data),
              snapshot.v == snapshotVersion
        else { return nil }
        return snapshot
    }

    /// For the widget gallery and placeholder, until the app has written anything.
    static let sample = WidgetSnapshot(
        v: snapshotVersion, state: "portfolio", message: nil,
        demo: false, demoLabel: nil,
        balanceLabel: String(localized: "sample_balance_label"),
        balance: "$1 284.50",
        day: "+$42.18", dayTone: "positive",
        dayLabel: String(localized: "sample_day_label"),
        month: "$1 096.30",
        monthLabel: String(localized: "sample_month_label"),
        workersLabel: String(localized: "sample_workers_label"),
        workersOnline: 10, workersTotal: 10, workersTone: "positive",
        updated: nil, updatedTime: "14:20", updatedAt: nil,
        coins: [
            WidgetCoin(symbol: "KAS", value: "$612.40"),
            WidgetCoin(symbol: "ETC", value: "$388.15"),
            WidgetCoin(symbol: "ERG", value: "$201.92"),
        ],
        trend: [31, 34, 33, 36, 35, 38, 37, 36, 39, 41, 40, 42, 41, 44, 43, 45, 44, 47, 46, 48]
    )

    static let signedOutFallback = WidgetSnapshot(
        v: snapshotVersion, state: "signedOut",
        message: String(localized: "sign_in"),
        demo: nil, demoLabel: nil, balanceLabel: nil, balance: nil, day: nil,
        dayTone: nil, dayLabel: nil, month: nil, monthLabel: nil,
        workersLabel: nil, workersOnline: nil, workersTotal: nil,
        workersTone: nil, updated: nil, updatedTime: nil, updatedAt: nil,
        coins: nil, trend: nil
    )
}

// MARK: - Timeline

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot

    /// The app hasn't refreshed the data in a while — the time is highlighted.
    var isStale: Bool {
        guard let updated = snapshot.updatedDate else { return false }
        return date.timeIntervalSince(updated) >= staleAfter
    }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: Date(), snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        let snapshot = WidgetSnapshot.load()
        // In the gallery without data — a sample, not a sign-in prompt.
        let shown = snapshot ?? (context.isPreview ? .sample : .signedOutFallback)
        completion(SnapshotEntry(date: Date(), snapshot: shown))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let now = Date()
        let snapshot = WidgetSnapshot.load() ?? .signedOutFallback
        var entries = [SnapshotEntry(date: now, snapshot: snapshot)]
        // The second entry is the moment the data becomes stale: the widget
        // highlights the time on its own, without launching the app.
        if let updated = snapshot.updatedDate {
            let staleAt = updated.addingTimeInterval(staleAfter)
            if staleAt > now { entries.append(SnapshotEntry(date: staleAt, snapshot: snapshot)) }
        }
        // New data comes from the app (WidgetCenter.reloadTimelines).
        completion(Timeline(entries: entries, policy: .never))
    }
}

// MARK: - Colors (AppPalette from lib/style/theme.dart)

struct Palette {
    let background: Color
    let textPrimary: Color
    let textSecondary: Color
    let textTertiary: Color
    let accent: Color
    let positive: Color
    let negative: Color
    let warning: Color
    let hairline: Color

    static let dark = Palette(
        background: Color(hex: 0x1E2126),
        textPrimary: Color(hex: 0xF4F5F7),
        textSecondary: Color(hex: 0x979DA8),
        textTertiary: Color(hex: 0x818791),
        accent: Color(hex: 0x2DD4C5),
        positive: Color(hex: 0x2ECC71),
        negative: Color(hex: 0xFF5A5F),
        warning: Color(hex: 0xF3B64C),
        hairline: Color.white.opacity(0.08)
    )

    static let light = Palette(
        background: Color(hex: 0xFFFFFF),
        textPrimary: Color(hex: 0x0E1116),
        textSecondary: Color(hex: 0x4A5059),
        textTertiary: Color(hex: 0x686E78),
        accent: Color(hex: 0x0E7D73),
        positive: Color(hex: 0x1A7F37),
        negative: Color(hex: 0xD42A30),
        warning: Color(hex: 0x9A6700),
        hairline: Color.black.opacity(0.08)
    )

    /// In tinted and clear modes and on the Lock Screen, colors are
    /// set by the system: only brightness levels remain.
    static let system = Palette(
        background: .clear,
        textPrimary: .primary,
        textSecondary: .secondary,
        textTertiary: .secondary,
        accent: .primary,
        positive: .primary,
        negative: .primary,
        warning: .primary,
        hairline: Color.primary.opacity(0.2)
    )

    func tone(_ tone: String?) -> Color {
        switch tone {
        case "positive": return positive
        case "negative": return negative
        case "warning": return warning
        default: return textTertiary
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Status icons: without color (tinted mode, Lock Screen) the meaning
/// must be readable from the shape.
enum Symbols {
    static func workers(_ tone: String?) -> String {
        switch tone {
        case "positive": return "checkmark.circle.fill"
        case "warning": return "exclamationmark.triangle.fill"
        case "negative": return "xmark.octagon.fill"
        default: return "minus.circle"
        }
    }

    static func day(_ tone: String?) -> String? {
        switch tone {
        case "positive": return "arrow.up.right"
        case "negative": return "arrow.down.right"
        default: return nil
        }
    }
}

// MARK: - Shared parts

private struct WidgetContext {
    let entry: SnapshotEntry
    let palette: Palette
    let fullColor: Bool

    var snapshot: WidgetSnapshot { entry.snapshot }
    var online: Int { snapshot.workersOnline ?? 0 }
    var total: Int { snapshot.workersTotal ?? 0 }
    var workersCount: String { total > 0 ? "\(online)/\(total)" : "0" }
}

/// Header: brand, DEMO badge, update time (yellow if the data is stale).
private struct Header: View {
    let ctx: WidgetContext

    var body: some View {
        HStack(spacing: 5) {
            Text("K1TOOL")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(0.4)
                .foregroundStyle(ctx.palette.accent)
                .widgetAccentable()
            if ctx.snapshot.demo == true, let label = ctx.snapshot.demoLabel {
                Text(label)
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .foregroundStyle(ctx.palette.warning)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .overlay(Capsule().stroke(ctx.palette.warning, lineWidth: 1))
            }
            Spacer(minLength: 4)
            if let time = ctx.snapshot.updatedTime {
                HStack(spacing: 2) {
                    if ctx.entry.isStale {
                        Image(systemName: "clock.badge.exclamationmark")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    Text(time)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                }
                .foregroundStyle(ctx.entry.isStale ? ctx.palette.warning : ctx.palette.textTertiary)
                .lineLimit(1)
            }
        }
    }
}

private struct Balance: View {
    let ctx: WidgetContext
    var size: CGFloat = 30

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(ctx.snapshot.balanceLabel ?? "")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ctx.palette.textSecondary)
                .lineLimit(1)
            // The largest font size at which the amount fits entirely:
            // minimumScaleFactor together with numericText didn't work, and
            // «₽824 660 626 346» was truncated with an ellipsis.
            ViewThatFits(in: .horizontal) {
                ForEach([CGFloat(1), 0.8, 0.65, 0.5], id: \.self) { scale in
                    amount(size: size * scale)
                }
            }
        }
    }

    private func amount(size: CGFloat) -> some View {
        Text(ctx.snapshot.balance ?? "")
            .font(.system(size: size, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(ctx.palette.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .contentTransition(.numericText())
            .widgetAccentable()
    }
}

/// «↗ +$0.12 за 24 часа»: the arrow duplicates the color. A huge amount is
/// not truncated: if it doesn't fit with the label, the label is hidden and
/// the amount scales down.
private struct DayChange: View {
    let ctx: WidgetContext

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(showsLabel: true)
            row(showsLabel: false)
        }
    }

    private func row(showsLabel: Bool) -> some View {
        let tone = ctx.snapshot.dayTone
        let color = tone == "neutral" || tone == nil ? ctx.palette.textPrimary : ctx.palette.tone(tone)
        return HStack(alignment: .firstTextBaseline, spacing: 3) {
            if let symbol = Symbols.day(tone) {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(color)
            }
            Text(ctx.snapshot.day ?? "")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if showsLabel {
                Text(ctx.snapshot.dayLabel ?? "")
                    .font(.system(size: 11))
                    .foregroundStyle(ctx.palette.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
    }
}

/// «✓ 7/7 Аппараты»: icon and color match the badge in the app. The label
/// is hidden if it doesn't fit alongside «9998/10000».
private struct Workers: View {
    let ctx: WidgetContext
    var showsLabel = true

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(showsLabel: showsLabel)
            row(showsLabel: false)
        }
    }

    private func row(showsLabel: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: Symbols.workers(ctx.snapshot.workersTone))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ctx.palette.tone(ctx.snapshot.workersTone))
                .widgetAccentable()
            // «9998/10000» stays on one line and scales down instead of wrapping.
            Text(ctx.workersCount)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(ctx.palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if showsLabel {
                Text(ctx.snapshot.workersLabel ?? "")
                    .font(.system(size: 11))
                    .foregroundStyle(ctx.palette.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
    }
}

/// 30-day sparkline, as on the balance card: a line with a dot at the end.
private struct Sparkline: View {
    let values: [Double]
    let color: Color

    var body: some View {
        GeometryReader { geo in
            let points = Self.points(values, in: geo.size)
            ZStack {
                Self.curve(points)
                    .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                if let last = points.last {
                    Circle()
                        .fill(color)
                        .frame(width: 5, height: 5)
                        .position(last)
                }
            }
        }
        .widgetAccentable()
    }

    static func points(_ values: [Double], in size: CGSize) -> [CGPoint] {
        guard values.count > 1, let low = values.min(), let high = values.max() else { return [] }
        let range = high - low
        let inset: CGFloat = 3
        let height = size.height - inset * 2
        let step = (size.width - inset * 2) / CGFloat(values.count - 1)
        return values.enumerated().map { index, value in
            let y = range > 0 ? CGFloat((value - low) / range) : 0.5
            return CGPoint(x: inset + CGFloat(index) * step, y: inset + height * (1 - y))
        }
    }

    /// Smooth curve through the points (like `isCurved` in fl_chart).
    static func curve(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for index in 1..<points.count {
            let previous = points[index - 1]
            let current = points[index]
            let midX = (previous.x + current.x) / 2
            path.addCurve(
                to: current,
                control1: CGPoint(x: midX, y: previous.y),
                control2: CGPoint(x: midX, y: current.y)
            )
        }
        return path
    }
}

// MARK: - Home Screen

private struct SmallView: View {
    let ctx: WidgetContext

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Header(ctx: ctx)
            Spacer(minLength: 6)
            Balance(ctx: ctx)
            Spacer(minLength: 6)
            DayChange(ctx: ctx)
            Workers(ctx: ctx).padding(.top, 5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct MediumView: View {
    let ctx: WidgetContext

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            SmallView(ctx: ctx)

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(ctx.snapshot.monthLabel ?? "")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(ctx.palette.textSecondary)
                        .lineLimit(1)
                        // «30 дней» is not shortened — the amount scales down instead.
                        .fixedSize()
                    Spacer(minLength: 4)
                    Text(ctx.snapshot.month ?? "")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(ctx.palette.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .layoutPriority(1)
                }
                if let trend = ctx.snapshot.trend, trend.count > 1 {
                    Sparkline(values: trend, color: ctx.palette.accent)
                        .frame(height: 34)
                        .padding(.top, 4)
                }
                Spacer(minLength: 4)
                VStack(spacing: 3) {
                    ForEach(ctx.snapshot.coins ?? [], id: \.self) { coin in
                        HStack(spacing: 6) {
                            // The ticker is at most 52 pt wide; the rest goes to the amount.
                            Text(coin.symbol)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(ctx.palette.textSecondary)
                                .lineLimit(1)
                                .frame(maxWidth: 52, alignment: .leading)
                            Spacer(minLength: 4)
                            Text(coin.value)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(ctx.palette.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

private struct SignedOutView: View {
    let palette: Palette
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("K1TOOL")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(palette.accent)
                .widgetAccentable()
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(palette.accent)
                .widgetAccentable()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Lock Screen

/// «$1.29 · 7/7» above the clock.
private struct InlineView: View {
    let ctx: WidgetContext

    var body: some View {
        if ctx.snapshot.isPortfolio {
            Label {
                Text("\(ctx.snapshot.balance ?? "") · \(ctx.workersCount)")
            } icon: {
                Image(systemName: Symbols.workers(ctx.snapshot.workersTone))
            }
        } else {
            Label("K1TOOL", systemImage: "person.crop.circle.badge.plus")
        }
    }
}

private struct RectangularView: View {
    let ctx: WidgetContext

    var body: some View {
        if ctx.snapshot.isPortfolio {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Text("K1TOOL")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .widgetAccentable()
                    Spacer(minLength: 2)
                    Workers(ctx: ctx, showsLabel: false)
                }
                Text(ctx.snapshot.balance ?? "")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .widgetAccentable()
                HStack(spacing: 3) {
                    if let symbol = Symbols.day(ctx.snapshot.dayTone) {
                        Image(systemName: symbol).font(.system(size: 9, weight: .bold))
                    }
                    Text("\(ctx.snapshot.day ?? "") \(ctx.snapshot.dayLabel ?? "")")
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text("K1TOOL").font(.system(size: 13, weight: .heavy, design: .rounded))
                Text(ctx.snapshot.message ?? String(localized: "sign_in"))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Ring: how many workers are online.
private struct CircularView: View {
    let ctx: WidgetContext

    var body: some View {
        if ctx.total > 0 {
            Gauge(value: Double(ctx.online), in: 0...Double(ctx.total)) {
                Image(systemName: "cpu")
            } currentValueLabel: {
                Text("\(ctx.online)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .widgetAccentable()
        } else {
            ZStack {
                AccessoryWidgetBackground()
                Text("K1")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .widgetAccentable()
            }
        }
    }
}

// MARK: - View

struct K1ToolWidgetView: View {
    let entry: SnapshotEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    var body: some View {
        let fullColor = renderingMode == .fullColor
        let palette = fullColor ? (scheme == .light ? Palette.light : Palette.dark) : Palette.system
        let ctx = WidgetContext(entry: entry, palette: palette, fullColor: fullColor)

        content(ctx)
            // The system removes the background: in tinted and clear modes, on
            // the Lock Screen and in StandBy.
            .containerBackground(for: .widget) {
                if fullColor && showsBackground { palette.background } else { Color.clear }
            }
    }

    @ViewBuilder
    private func content(_ ctx: WidgetContext) -> some View {
        switch family {
        case .accessoryInline:
            InlineView(ctx: ctx)
        case .accessoryRectangular:
            RectangularView(ctx: ctx)
        case .accessoryCircular:
            CircularView(ctx: ctx)
        case .systemMedium where ctx.snapshot.isPortfolio:
            MediumView(ctx: ctx)
        default:
            if ctx.snapshot.isPortfolio {
                SmallView(ctx: ctx)
            } else {
                SignedOutView(
                    palette: ctx.palette,
                    message: ctx.snapshot.message ?? String(localized: "sign_in")
                )
            }
        }
    }
}

// MARK: - Widget

@main
struct K1ToolWidget: Widget {
    /// Matches `PlatformHomeWidgetWriter.iOSName` in Flutter.
    let kind = "K1ToolWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            K1ToolWidgetView(entry: entry)
        }
        .configurationDisplayName("K1TOOL")
        .description(String(localized: "widget_description"))
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryInline, .accessoryRectangular, .accessoryCircular,
        ])
    }
}
