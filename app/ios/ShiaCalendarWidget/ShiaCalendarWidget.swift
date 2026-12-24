import WidgetKit
import SwiftUI

private let appGroup = "group.bh.shiacalendar.shia_calendar"

struct WidgetEntry: TimelineEntry {
    let date: Date
    let hijri: String
    let gregorian: String
    let nextPrayer: String
    let eventTitle: String
    let stale: Bool
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> WidgetEntry {
        WidgetEntry(
            date: Date(),
            hijri: "تقويم شيعة",
            gregorian: "",
            nextPrayer: "افتح التطبيق للتحديث",
            eventTitle: "",
            stale: true
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (WidgetEntry) -> Void) {
        completion(readEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WidgetEntry>) -> Void) {
        let now = Date()
        var entries = [readEntry(for: now)]
        entries.append(contentsOf: readFutureEntries(after: now))

        var nextUpdate = Calendar.current.date(byAdding: .day, value: 1, to: now)!
        nextUpdate = Calendar.current.startOfDay(for: nextUpdate)
        entries.append(contentsOf: [
            WidgetEntry(
                date: nextUpdate,
                hijri: readEntry(for: nextUpdate).hijri,
                gregorian: Self.formatGregorian(nextUpdate),
                nextPrayer: readEntry(for: nextUpdate).nextPrayer,
                eventTitle: readEntry(for: nextUpdate).eventTitle,
                stale: readEntry(for: nextUpdate).stale
            )
        ])
        completion(Timeline(entries: entries, policy: .after(nextUpdate)))
    }

    private func readFutureEntries(after now: Date) -> [WidgetEntry] {
        guard let snapshot = readSnapshot(),
              let rawEntries = snapshot["entries"] as? [[String: Any]] else {
            return []
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        var timelineEntries: [WidgetEntry] = []
        for raw in rawEntries {
            guard let dateText = raw["date"] as? String,
                  let date = formatter.date(from: dateText),
                  date >= Calendar.current.startOfDay(for: now) else {
                continue
            }
            let prayers = raw["prayer_times"] as? [String: NSNumber] ?? [:]
            for prayerName in ["fajr", "sunrise", "dhuhr", "maghrib"] {
                guard let minutes = prayers[prayerName]?.intValue else { continue }
                let hour = minutes / 60
                let minute = minutes % 60
                if let at = Calendar.current.date(
                    bySettingHour: hour,
                    minute: minute,
                    second: 0,
                    of: date
                ), at >= now {
                    timelineEntries.append(
                        WidgetEntry(
                            date: at,
                            hijri: raw["hijri"] as? String ?? "",
                            gregorian: Self.formatGregorian(at),
                            nextPrayer: "\(prayerName) \(Self.formatPrayer(minutes))",
                            eventTitle: raw["event_title"] as? String ?? "",
                            stale: false
                        )
                    )
                }
            }
        }
        return timelineEntries.sorted { $0.date < $1.date }
    }

    private func readEntry(for date: Date) -> WidgetEntry {
        guard let snapshot = readSnapshot() else {
            return staleEntry(for: date)
        }
        guard let generatedText = snapshot["generated_at"] as? String,
              let generated = ISO8601DateFormatter().date(from: generatedText),
              Date().timeIntervalSince(generated) <= 24 * 60 * 60,
              let entries = snapshot["entries"] as? [[String: Any]] else {
            return staleEntry(for: date)
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let dateText = formatter.string(from: date)
        guard let raw = entries.first(where: {
            $0["date"] as? String == dateText
        }) else {
            return staleEntry(for: date)
        }

        return WidgetEntry(
            date: date,
            hijri: raw["hijri"] as? String ?? "",
            gregorian: Self.formatGregorian(date),
            nextPrayer: raw["next_prayer"] as? String ??
                "افتح التطبيق للتحديث",
            eventTitle: raw["event_title"] as? String ?? "",
            stale: false
        )
    }

    private func readSnapshot() -> [String: Any]? {
        guard let defaults = UserDefaults(suiteName: appGroup),
              let json = defaults.string(forKey: "widget_snapshot"),
              let data = json.data(using: .utf8),
              let snapshot = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any] else {
            return nil
        }
        return snapshot
    }

    private func staleEntry(for date: Date) -> WidgetEntry {
        WidgetEntry(
            date: date,
            hijri: "افتح التطبيق للتحديث",
            gregorian: Self.formatGregorian(date),
            nextPrayer: "",
            eventTitle: "",
            stale: true
        )
    }

    static func formatGregorian(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func formatPrayer(_ minutes: Int) -> String {
        let hour = minutes / 60
        let minute = minutes % 60
        let displayHour = hour % 12 == 0 ? 12 : hour % 12
        let period = hour >= 12 ? "م" : "ص"
        return String(format: "%d:%02d %@", displayHour, minute, period)
    }
}

struct WidgetView: View {
    var entry: Provider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.hijri)
                .font(.headline)
                .lineLimit(1)
            if !entry.gregorian.isEmpty {
                Text(entry.gregorian)
                    .font(.caption)
            }
            if !entry.nextPrayer.isEmpty {
                Text(entry.nextPrayer)
                    .font(.subheadline)
            }
            if !entry.eventTitle.isEmpty {
                Text(entry.eventTitle)
                    .font(.caption)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(10)
    }
}

@main
struct ShiaCalendarWidget: Widget {
    let kind = "ShiaCalendarWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WidgetView(entry: entry)
        }
        .configurationDisplayName("تقويم شيعة")
        .description("التاريخ الهجري والميلادي ومواقيت الصلاة")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}
