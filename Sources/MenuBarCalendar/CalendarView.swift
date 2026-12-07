import SwiftUI
import Combine
import EventKit

/// Модель календаря + события EventKit.
/// Класс, а не @State: в SDK macOS 27 @State стал макросом SwiftUIMacros,
/// плагина которого нет в Command Line Tools (см. память проекта).
final class CalendarModel: ObservableObject {
    @Published var displayedMonth = Date()
    @Published var selectedDate = Date()
    @Published var selectedDayEvents: [EKEvent] = []
    @Published var daysWithEvents: Set<Int> = []
    @Published var accessDenied = false

    // Форма добавления события
    @Published var isAddingEvent = false
    @Published var newTitle = ""
    @Published var newAllDay = false
    @Published var newStart = Date()
    @Published var newEnd = Date().addingTimeInterval(3600)
    @Published var saveError: String?

    let calendar = Calendar.autoupdatingCurrent
    private let store = EKEventStore()

    init() {
        NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged, object: store, queue: .main
        ) { [weak self] _ in self?.loadEvents() }
    }

    // MARK: - Доступ к календарю

    func requestAccessAndLoad() {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess:
            loadEvents()
        case .notDetermined:
            store.requestFullAccessToEvents { [weak self] granted, _ in
                DispatchQueue.main.async {
                    if granted { self?.loadEvents() } else { self?.accessDenied = true }
                }
            }
        default:
            accessDenied = true
        }
    }

    // MARK: - Загрузка событий

    func loadEvents() {
        // События выбранного дня
        let dayStart = calendar.startOfDay(for: selectedDate)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart)!
        let dayPredicate = store.predicateForEvents(withStart: dayStart, end: dayEnd, calendars: nil)
        selectedDayEvents = store.events(matching: dayPredicate).sorted {
            ($0.isAllDay ? 0 : 1) < ($1.isAllDay ? 0 : 1) || $0.startDate < $1.startDate
        }

        // Точки на днях текущего месяца
        if let interval = calendar.dateInterval(of: .month, for: displayedMonth) {
            let monthPredicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: nil)
            var days = Set<Int>()
            for event in store.events(matching: monthPredicate) {
                var day = calendar.startOfDay(for: max(event.startDate, interval.start))
                let last = min(event.endDate, interval.end)
                while day < last {
                    days.insert(calendar.component(.day, from: day))
                    guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                    day = next
                }
            }
            daysWithEvents = days
        }
    }

    // MARK: - Навигация

    func shiftMonth(by value: Int) {
        if let next = calendar.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = next
            loadEvents()
        }
    }

    func select(date: Date) {
        selectedDate = date
        displayedMonth = date // если тапнули день соседнего месяца в будущем расширении
        isAddingEvent = false
        loadEvents()
    }

    // MARK: - Добавление события

    func beginAddingEvent() {
        let day = calendar.startOfDay(for: selectedDate)
        if calendar.isDateInToday(selectedDate),
           let hour = calendar.dateInterval(of: .hour, for: Date()) {
            newStart = hour.start.addingTimeInterval(3600) // ближайший следующий час
        } else {
            newStart = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
        }
        newEnd = newStart.addingTimeInterval(3600)
        newTitle = ""
        newAllDay = false
        saveError = nil
        isAddingEvent = true
    }

    func saveNewEvent() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let target = store.defaultCalendarForNewEvents else {
            saveError = "No writable calendar"
            return
        }
        let event = EKEvent(eventStore: store)
        event.title = trimmed
        event.calendar = target
        event.isAllDay = newAllDay
        event.startDate = newStart
        event.endDate = newAllDay ? newStart : max(newEnd, newStart.addingTimeInterval(900))
        do {
            try store.save(event, span: .thisEvent, commit: true)
            isAddingEvent = false
            loadEvents()
        } catch {
            saveError = error.localizedDescription
        }
    }

    func jumpToToday() {
        displayedMonth = Date()
        selectedDate = Date()
        loadEvents()
    }
}

// MARK: - Вью

struct CalendarView: View {
    @ObservedObject var model: CalendarModel
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    private var calendar: Calendar { model.calendar }

    var body: some View {
        VStack(spacing: 10) {
            header
            weekdayRow
            Divider()
            dayGrid
            Divider()
            eventsSection
        }
        .padding(16)
        .frame(width: 300, height: 520)
    }

    // MARK: Шапка

    private var header: some View {
        HStack {
            Text(monthTitle)
                .font(.system(size: 15, weight: .semibold))
            Spacer()
            Button { model.shiftMonth(by: -1) } label: {
                Image(systemName: "chevron.left")
            }
            Button { model.shiftMonth(by: 1) } label: {
                Image(systemName: "chevron.right")
            }
            .padding(.leading, 2)
            Button("Today") { model.jumpToToday() }
                .padding(.leading, 6)
        }
        .buttonStyle(.borderless)
        .controlSize(.small)
    }

    private var monthTitle: String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: model.displayedMonth).capitalized
    }

    // MARK: Дни недели

    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    private var weekdayRow: some View {
        LazyVGrid(columns: columns, spacing: 0) {
            // id по индексу: буквы дней повторяются (T, S)
            ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol.uppercased())
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(height: 18)
            }
        }
    }

    // MARK: Сетка дней

    private var dayCells: [DayCell] {
        guard let interval = calendar.dateInterval(of: .month, for: model.displayedMonth),
              let firstWeekday = calendar.dateComponents([.weekday], from: interval.start).weekday,
              let dayCount = calendar.range(of: .day, in: .month, for: interval.start)?.count
        else { return [] }

        let leading = (firstWeekday - calendar.firstWeekday + 7) % 7
        var cells: [DayCell] = (0..<leading).map { DayCell(id: -$0 - 1, date: nil) }
        cells += (1...dayCount).map { day in
            let date = calendar.date(byAdding: .day, value: day - 1, to: interval.start)!
            return DayCell(id: day, date: date)
        }
        return cells
    }

    private var dayGrid: some View {
        LazyVGrid(columns: columns, spacing: 2) {
            ForEach(dayCells) { cell in
                if let date = cell.date {
                    dayCellView(for: date)
                } else {
                    Color.clear.frame(width: 34, height: 38)
                }
            }
        }
    }

    private func dayCellView(for date: Date) -> some View {
        let isToday = calendar.isDateInToday(date)
        let isSelected = calendar.isDate(date, inSameDayAs: model.selectedDate)
        let day = calendar.component(.day, from: date)
        let hasEvents = model.daysWithEvents.contains(day)

        return VStack(spacing: 1) {
            Text("\(day)")
                .font(.system(size: 13, weight: isToday ? .bold : .regular, design: .rounded))
                .foregroundStyle(isToday ? Color.white : Color.primary)
                .frame(width: 30, height: 30)
                .background {
                    if isToday {
                        Circle().fill(Color.accentColor)
                    } else if isSelected {
                        Circle().stroke(Color.accentColor, lineWidth: 1.5)
                    }
                }
            Circle()
                .fill(hasEvents ? Color.accentColor : Color.clear)
                .frame(width: 4, height: 4)
        }
        .frame(width: 34, height: 38)
        .contentShape(Rectangle())
        .onTapGesture { model.select(date: date) }
    }

    // MARK: События выбранного дня

    private var selectedDayTitle: String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateFormat = "EEEE, d MMMM"
        return formatter.string(from: model.selectedDate).capitalized
    }

    private var eventsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(selectedDayTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if !model.accessDenied {
                    Button { model.beginAddingEvent() } label: {
                        Image(systemName: "plus")
                    }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .help("Add event")
                }
            }

            if model.accessDenied {
                Text("Calendar access is off. Enable it in System Settings → Privacy & Security → Calendars.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if model.isAddingEvent {
                addEventForm
            } else if model.selectedDayEvents.isEmpty {
                Text("No events")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(model.selectedDayEvents, id: \.eventIdentifier) { event in
                            eventRow(event)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var addEventForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Event title", text: $model.newTitle)
                .textFieldStyle(.roundedBorder)
                .onSubmit { model.saveNewEvent() }

            Toggle("All day", isOn: $model.newAllDay)
                .controlSize(.small)
                .toggleStyle(.checkbox)

            if !model.newAllDay {
                HStack {
                    DatePicker("From", selection: $model.newStart, displayedComponents: .hourAndMinute)
                    DatePicker("To", selection: $model.newEnd, displayedComponents: .hourAndMinute)
                }
                .labelsHidden()
                .controlSize(.small)
            }

            if let error = model.saveError {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Button("Cancel") { model.isAddingEvent = false }
                Spacer()
                Button("Save") { model.saveNewEvent() }
                    .disabled(model.newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .buttonStyle(.borderless)
            .controlSize(.small)
        }
    }

    private func eventRow(_ event: EKEvent) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(cgColor: event.calendar?.cgColor ?? CGColor(gray: 0.5, alpha: 1)))
                .frame(width: 4, height: 22)
            Text(event.isAllDay ? "all day" : Self.timeFormatter.string(from: event.startDate))
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 52, alignment: .leading)
            Text(event.title ?? "—")
                .font(.system(size: 12))
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
        }
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

private struct DayCell: Identifiable {
    let id: Int
    let date: Date?
}
