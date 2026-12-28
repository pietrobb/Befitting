import SwiftUI
import WidgetKit

private let ink = Color(red: 0x23 / 255, green: 0x11 / 255, blue: 0x2F / 255)
private let pink = Color(red: 1, green: 0xC4 / 255, blue: 0xDA / 255)
private let tomato = Color(red: 1, green: 0x6A / 255, blue: 0x48 / 255)
private let mint = Color(red: 0x58 / 255, green: 0xD3 / 255, blue: 0xA0 / 255)

struct TodayEntry: TimelineEntry {
  let date: Date
  let today: Today
}

struct TodayProvider: TimelineProvider {
  func placeholder(in context: Context) -> TodayEntry { TodayEntry(date: Date(), today: Today(kcal: 1240)) }

  func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
    let now = Date()
    completion(context.isPreview ? placeholder(in: context) : TodayEntry(date: now, today: Today.load().on(now)))
  }

  /// Zmeny hlási appka. Sám sa widget prekreslí len o 4:00, keď sa začne nový deň.
  func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
    let today = Today.load()
    let entries = [Date(), DayKey.end(after: Date())].map { TodayEntry(date: $0, today: today.on($0)) }
    completion(Timeline(entries: entries, policy: .atEnd))
  }
}

struct TodayView: View {
  @Environment(\.widgetFamily) private var family
  let today: Today

  var body: some View {
    Group {
      if family == .systemSmall {
        total
      } else {
        HStack(spacing: 12) {
          total
          VStack(spacing: 8) {
            button("widget_meal", "fork.knife", tomato, "meal")
            button("action_go_out", "figure.walk", mint, "goOut")
          }
          .frame(maxWidth: 160)
        }
      }
    }
    .foregroundColor(ink)
    .widgetURL(URL(string: "befitting://food"))
  }

  private var total: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(Language.text("widget_kcal", Today.grouped(today.kcal)))
        .font(.title2.weight(.heavy))
        .minimumScaleFactor(0.6)
        .lineLimit(1)
      Text(
        today.goal > 0
          ? Language.text("widget_goal", Today.grouped(today.goal)) : Language.text("widget_today")
      )
      .font(.footnote.weight(.semibold))
      .minimumScaleFactor(0.7)
      .lineLimit(2)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }

  private func button(_ text: String, _ icon: String, _ color: Color, _ opens: String) -> some View {
    Link(destination: URL(string: "befitting://\(opens)")!) {
      Label(Language.text(text), systemImage: icon)
        .font(.subheadline.weight(.bold))
        .minimumScaleFactor(0.6)
        .lineLimit(1)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(color, in: RoundedRectangle(cornerRadius: 18))
    }
  }
}

extension View {
  /// Od iOS 17 kreslí pozadie aj okraje systém, predtým si ich widget robí sám.
  @ViewBuilder fileprivate func onPink() -> some View {
    if #available(iOS 17, *) { containerBackground(pink, for: .widget) } else { padding().background(pink) }
  }
}

/// Dnešný súčet, Pridať jedlo a Idem von.
@main
struct TodayWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "today", provider: TodayProvider()) { TodayView(today: $0.today).onPink() }
      .configurationDisplayName("Befitting")
      .description(Language.text("widget_about"))
      .supportedFamilies([.systemSmall, .systemMedium])
  }
}
