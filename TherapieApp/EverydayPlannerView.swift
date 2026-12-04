import SwiftUI
import UniformTypeIdentifiers

struct EverydayPlannerView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var date = Date()
    @State private var mode: Mode = .day
    @State private var focus: EverydayFocus = .all
    @State private var chooseDate = false
    @State private var calendarDraft = Date()
    @State private var pendingWorkdayChange = false
    @State private var draft: DailyRoutine?
    @State private var advancedDraft: DailyRoutine?
    @State private var editingTask: WeeklyTask?
    @State private var alarmDraft: WakeAlarm?
    @State private var pendingPlan: [DailyRoutine]?
    @State private var confirmImport = false
    @State private var importing = false
    @State private var feedback: String?
    @State private var showResolved = false

    private enum Mode: String, CaseIterable, Identifiable {
        case day = "Tag", week = "Woche"
        var id: Self { self }
    }

    private var calendar: Calendar { .therapyCalendar }
    private var days: [Date] { EverydayPlanner.week(containing: date, calendar: calendar) }

    var body: some View {
        TherapyScreen {
            let entries = EverydayPlanner.entries(data: store.data, from: days.first ?? date, days: 7, calendar: calendar)
            let today = entries.filter { calendar.isDate($0.date, inSameDayAs: date) }
            LazyVStack(alignment: .leading, spacing: 16) {
                overview(mode == .day ? today : entries)
                focusPicker
                if mode == .day {
                    let visible = today.filter(focus.includes)
                    if focus == .all || !visible.isEmpty { daySummary(today) }
                    if visible.isEmpty && !today.isEmpty {
                        emptyFocus
                    } else {
                        dayTimeline(visible)
                    }
                } else {
                    let visible = entries.filter(focus.includes)
                    if focus != .all && visible.isEmpty { emptyFocus }
                    else { weekOverview(visible) }
                }
                if let error = store.lastSaveError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.footnote).foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Alltag")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { WakeAlarmHubView() } label: { Label("Wecker", systemImage: "alarm") }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Eintrag planen", systemImage: "plus") { newEntry() }
                    Button("Wecker stellen", systemImage: "alarm.badge.plus") { alarmDraft = WakeAlarm.newDraft() }
                    NavigationLink { TasksView() } label: { Label("Wochenaufgaben", systemImage: "checklist") }
                    NavigationLink { EverydayHubView() } label: { Label("Alltagsfunktionen", systemImage: "ellipsis.circle") }
                    Button("Alltagsplan importieren", systemImage: "square.and.arrow.down") { importing = true }
                    if date >= calendar.startOfDay(for: Date()), mode == .day, !workdayRules.isEmpty {
                        Button(workdaySkipped ? "Arbeitstag wieder einplanen" : "Arbeitstag aussetzen",
                               systemImage: workdaySkipped ? "arrow.uturn.backward" : "calendar.badge.minus") {
                            pendingWorkdayChange = true
                        }
                    }
                } label: { Label("Hinzufügen und Optionen", systemImage: "plus") }
                .accessibilityIdentifier("everyday.add")
            }
        }
        .onChange(of: date) { _, _ in showResolved = false }
        .sheet(isPresented: $chooseDate) {
            NavigationStack {
                Form {
                    DatePicker("Datum", selection: $calendarDraft, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                }
                .environment(\.calendar, calendar)
                .environment(\.timeZone, calendar.timeZone)
                .navigationTitle("Zum Datum springen")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Abbrechen") { chooseDate = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Anzeigen") { date = calendarDraft; chooseDate = false }
                    }
                }
            }
        }
        .confirmationDialog(workdaySkipped ? "Arbeitstag wieder einplanen?" : "Arbeitstag aussetzen?",
                            isPresented: $pendingWorkdayChange, titleVisibility: .visible) {
            Button(workdaySkipped ? "Einplanen" : "Aussetzen") {
                var snapshot = store.data
                EverydayPlanner.setWorkdaySkipped(!workdaySkipped, on: date, in: &snapshot, calendar: calendar)
                if snapshot != store.data { store.data = snapshot }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Das betrifft nur deine Arbeitstagsroutinen am ausgewählten Datum.")
        }
        .sheet(item: $draft) { EverydayEntryEditor(routine: $0, day: date) }
        .sheet(item: $advancedDraft) { RoutineEditorView(routine: $0) }
        .sheet(item: $editingTask) { WeeklyTaskEditorView(task: $0) }
        .sheet(item: $alarmDraft) { WakeAlarmEditor(alarm: $0) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let bytes = try handle.read(upToCount: EverydayPlanImport.maxBytes + 1) ?? Data()
                let existing = Set(store.data.routines.map(\.id))
                let routines = try EverydayPlanImport.routines(from: bytes).filter { !existing.contains($0.id) }
                if routines.isEmpty { feedback = "Alle Einträge aus dieser Datei sind schon in deinem Plan." }
                else { pendingPlan = routines; confirmImport = true }
            } catch {
                feedback = "Der Alltagsplan konnte nicht gelesen werden. Wähle eine gültige Alltag-JSON-Datei."
            }
        }
        .alert("Alltagsplan hinzufügen?", isPresented: $confirmImport) {
            Button("Abbrechen", role: .cancel) { pendingPlan = nil }
            Button("Hinzufügen") { importPlan() }
        } message: {
            Text("\(pendingPlan?.count ?? 0) Einträge kommen zu deinem Plan dazu. Du kannst Wecker und Mitteilungen anschließend selbst einschalten.")
        }
        .alert("Alltag", isPresented: Binding(get: { feedback != nil }, set: { if !$0 { feedback = nil } })) {
            Button("OK", role: .cancel) { feedback = nil }
        } message: { Text(feedback ?? "") }
        .accessibilityIdentifier("everyday.planner")
    }

    private var workdayRules: [DailyRoutine] {
        let weekday = calendar.component(.weekday, from: date)
        return store.data.routines.filter {
            $0.enabled && $0.everydayWorkdayOnly == true && $0.times.contains { $0.weekdays.contains(weekday) }
        }
    }

    private var workdaySkipped: Bool {
        let rules = workdayRules
        return !rules.isEmpty && rules.allSatisfy { rule in
            (rule.everydayExcludedDays ?? []).contains { calendar.isDate($0, inSameDayAs: date) }
        }
    }

    private func overview(_ entries: [EverydayEntry]) -> some View {
        GlassCard(emphasized: true) {
            VStack(alignment: .leading, spacing: 13) {
                Picker("Ansicht", selection: $mode) {
                    ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("everyday.mode")

                HStack(spacing: 8) {
                    arrow(-1)
                    Spacer(minLength: 0)
                    Button {
                        calendarDraft = date
                        chooseDate = true
                    } label: {
                        VStack(spacing: 3) {
                            Text(mode == .day ? date.formatted(.dateTime.weekday(.wide)) : "Kalenderwoche \(date.therapyWeek.week)")
                                .font(.headline)
                            Text(mode == .day ? date.formatted(.dateTime.day().month(.wide).year()) : weekLabel)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .multilineTextAlignment(.center)
                        .frame(minHeight: 44)
                        .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Öffnet die Datumsauswahl")
                    .accessibilityIdentifier("everyday.date")
                    Spacer(minLength: 0)
                    arrow(1)
                }
                if mode == .day && !typeSize.isAccessibilitySize {
                    HStack(spacing: 4) {
                        ForEach(days, id: \.self) { day in
                            let selected = calendar.isDate(day, inSameDayAs: date)
                            Button { date = day } label: {
                                VStack(spacing: 4) {
                                    Text(day.formatted(.dateTime.weekday(.abbreviated))).font(.caption2.weight(.semibold))
                                    Text(day.formatted(.dateTime.day())).font(.subheadline.monospacedDigit().weight(.semibold))
                                }
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(selected ? Color.accentColor.opacity(0.18) : Color.clear, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(selected ? Color.accentColor : Color.primary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                }
                let tasks = entries.filter { $0.isTask && !$0.skipped && $0.moment != .beforeVisit }
                let done = tasks.filter(\.done).count
                HStack(spacing: 10) {
                    if !tasks.isEmpty {
                        Text("\(done) von \(tasks.count) erledigt")
                            .font(.footnote.weight(.semibold))
                            .accessibilityIdentifier("everyday.progress")
                    }
                    Spacer(minLength: 0)
                    Button("Heute") { date = Date(); mode = .day }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                }
                if mode == .day && workdaySkipped {
                    Label("Arbeitstag ausgesetzt", systemImage: "calendar.badge.minus")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                if !tasks.isEmpty {
                    ProgressView(value: Double(done), total: Double(tasks.count))
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private var focusPicker: some View {
        Menu {
            Picker("Plan filtern", selection: $focus) {
                ForEach(EverydayFocus.allCases) { option in Text(option.rawValue).tag(option) }
            }
        } label: {
            Label(focus == .all ? "Alle Einträge" : focus.rawValue, systemImage: "line.3.horizontal.decrease.circle")
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
        }
        .accessibilityIdentifier("everyday.filter")
    }

    private var emptyFocus: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Label("Keine passenden Einträge", systemImage: "line.3.horizontal.decrease.circle").font(.headline)
                Text("In dieser Ansicht gibt es keine Einträge für den gewählten Filter.")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button("Alle anzeigen") { focus = .all }.buttonStyle(.glass)
            }
        }
    }

    @ViewBuilder private func daySummary(_ entries: [EverydayEntry]) -> some View {
        SwiftUI.TimelineView(.periodic(from: .now, by: 60)) { context in
            let summary = EverydayDaySummary(entries: entries, day: date, now: context.date, calendar: calendar)
            if summary.open + summary.completed + summary.skipped > 0 {
                GlassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Tagesüberblick", systemImage: "list.bullet.rectangle")
                            .font(.headline).accessibilityAddTraits(.isHeader)
                        Text("\(summary.open) offen · \(summary.completed) erledigt" +
                             (summary.skipped > 0 ? " · \(summary.skipped) ausgelassen" : ""))
                            .font(.subheadline).foregroundStyle(.secondary)
                        if let next = summary.next, focus.includes(next) {
                            Button { open(next) } label: {
                                Label("Als Nächstes: " + accessibilityTime(next) + " · " + title(next),
                                      systemImage: "clock")
                                    .font(.subheadline.weight(.semibold))
                                    .multilineTextAlignment(.leading)
                                    .frame(minHeight: 44, alignment: .leading)
                            }
                            .buttonStyle(.plain).foregroundStyle(Color.accentColor)
                            .accessibilityIdentifier("everyday.next")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var weekLabel: String {
        guard let start = days.first, let end = days.last else { return "" }
        return start.formatted(.dateTime.day().month()) + " bis " + end.formatted(.dateTime.day().month().year())
    }

    private func arrow(_ step: Int) -> some View {
        Button {
            let component: Calendar.Component = mode == .day ? .day : .weekOfYear
            if let next = calendar.date(byAdding: component, value: step, to: date) { date = next }
        } label: {
            Image(systemName: step < 0 ? "chevron.left" : "chevron.right")
                .font(.subheadline.weight(.semibold))
                .frame(minWidth: 42, minHeight: 42)
        }
        .buttonStyle(.glass)
        .accessibilityLabel(step < 0 ? (mode == .day ? "Vorheriger Tag" : "Vorherige Woche") : (mode == .day ? "Nächster Tag" : "Nächste Woche"))
    }

    @ViewBuilder private func dayTimeline(_ entries: [EverydayEntry]) -> some View {
        let scheduled = entries.filter { $0.moment != .beforeVisit && !$0.done && !$0.skipped }
        let visits = entries.filter { $0.moment == .beforeVisit && !$0.done && !$0.skipped }
        let resolved = entries.filter { $0.done || $0.skipped }

        if entries.isEmpty {
            VStack(spacing: 12) {
                Label("Für diesen Tag ist nichts geplant", systemImage: "calendar")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button("Eintrag planen", systemImage: "plus") { newEntry() }.buttonStyle(.glass)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        }
        if !scheduled.isEmpty {
            SwiftUI.TimelineView(.periodic(from: .now, by: 60)) { context in
                let nextID = EverydayDaySummary(entries: scheduled, day: date, now: context.date, calendar: calendar).next?.id
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(dayGroups(scheduled)) { group in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(group.title).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                                .accessibilityAddTraits(.isHeader)
                            ForEach(group.entries) { entry in row(entry, next: entry.id == nextID) }
                        }
                    }
                }
            }
        }
        if !visits.isEmpty {
            GlassCard {
                DisclosureGroup {
                    ForEach(visits) { entry in row(entry, compact: true) }
                } label: { Label("Vor einem Besuch", systemImage: "house").font(.headline) }
            }
        }
        if !resolved.isEmpty {
            GlassCard {
                DisclosureGroup(isExpanded: $showResolved) {
                    ForEach(resolved) { entry in row(entry) }
                } label: {
                    Label("Erledigt und ausgelassen (\(resolved.count))", systemImage: "checkmark.circle")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
    }

    private struct DayGroup: Identifiable {
        let title: String
        let entries: [EverydayEntry]
        var id: String { title }
    }

    private func dayGroups(_ entries: [EverydayEntry]) -> [DayGroup] {
        let clock = entries.filter { $0.moment == nil }
        func timed(_ hours: Range<Int>) -> [EverydayEntry] { clock.filter { hours.contains(calendar.component(.hour, from: $0.date)) } }
        return [
            DayGroup(title: "Morgens", entries: entries.filter { $0.moment == .afterGettingUp } + timed(0..<12)),
            DayGroup(title: "Nachmittags", entries: timed(12..<18)),
            DayGroup(title: "Abends", entries: timed(18..<24) + entries.filter { $0.moment == .beforeBed })
        ].filter { !$0.entries.isEmpty }
    }

    private func weekOverview(_ entries: [EverydayEntry]) -> some View {
        let byDay = Dictionary(grouping: entries.filter { $0.moment != .beforeVisit }) {
            calendar.startOfDay(for: $0.date)
        }
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(days, id: \.self) { day in
                let dayEntries = byDay[day] ?? []
                let items = dayEntries.filter { !$0.done && !$0.skipped }
                let done = dayEntries.filter(\.done).count
                Button {
                    date = day
                    mode = .day
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        TherapyIconTile(icon: calendar.isDateInToday(day) ? "sun.max.fill" : "calendar")
                        VStack(alignment: .leading, spacing: 5) {
                            Text(calendar.isDateInToday(day) ? "Heute · " + day.formatted(.dateTime.day().month()) :
                                    day.formatted(.dateTime.weekday(.wide).day().month()))
                                .font(.headline)
                            Text(items.isEmpty ? (done == 0 ? "Nichts geplant" : "Alles erledigt") :
                                 "\(items.count) offen" + (done > 0 ? " · \(done) erledigt" : ""))
                                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                            ForEach(items.prefix(3)) { entry in
                                Text(accessibilityTime(entry, short: true) + " · " + title(entry))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                            }
                            if items.count > 3 {
                                Text("+ \(items.count - 3) weitere").font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("everyday.week.day")
                if day != days.last { Divider().padding(.leading, 50) }
            }
        }
    }

    private func row(_ entry: EverydayEntry, compact: Bool = false, next: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 8) {
            if !compact && !typeSize.isAccessibilitySize {
                clock(entry)
                    .frame(width: 62, alignment: .trailing)
                    .padding(.top, 12)
                .accessibilityHidden(true)
            }
            HStack(alignment: .top, spacing: 8) {
                TherapyIconTile(icon: icon(entry), tint: entry.isTask ? .accentColor : .orange)
                    .padding(.top, 10)
                Button { open(entry) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        if !compact && typeSize.isAccessibilitySize { clock(entry) }
                        if next {
                            Text("Als Nächstes").font(.caption.weight(.semibold)).foregroundStyle(Color.accentColor)
                        }
                        Text(title(entry)).font(.headline)
                        if let place = location(entry), !place.isEmpty {
                            Label(place, systemImage: "mappin").font(.footnote).foregroundStyle(.secondary)
                        }
                        if let detail = detail(entry) {
                            Text(detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        }
                        if entry.done || entry.skipped {
                            Text(entry.done ? "Erledigt" : (entry.isTask ? "Ausgelassen" : "Gestoppt"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(entry.done ? Color.green : Color.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 43, alignment: .leading)
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(compact ? "" : accessibilityTime(entry))
                rowAction(entry)
            }
            .padding(.leading, 8)
            .padding(.trailing, 4)
        }
        .padding(.vertical, 3)
        .background(next ? Color.accentColor.opacity(0.10) : .clear, in: RoundedRectangle(cornerRadius: 14))
    }

    private func clock(_ entry: EverydayEntry) -> some View {
        Text(accessibilityTime(entry, short: true))
            .font(.footnote.monospacedDigit().weight(.semibold))
            .foregroundStyle(.secondary)
    }

    private func accessibilityTime(_ entry: EverydayEntry, short: Bool = false) -> String {
        guard let moment = entry.moment else { return entry.date.formatted(.dateTime.hour().minute()) }
        if short && moment == .afterGettingUp { return "Beim Start" }
        if short && moment == .beforeBed { return "Zum Bett" }
        return moment.title
    }

    @ViewBuilder private func rowAction(_ entry: EverydayEntry) -> some View {
        if entry.isTask && !entry.done && !entry.skipped && calendar.isDateInToday(entry.date) {
            Button {
                complete(entry)
            } label: {
                Image(systemName: "circle").font(.system(size: 22)).frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
            .accessibilityLabel("Als erledigt markieren: \(title(entry))")
        } else if case .routine(let routine, let occurrence, _) = entry.source, !entry.done && !entry.skipped,
                  occurrence.due >= calendar.startOfDay(for: Date()) {
            Menu {
                Button("Routine bearbeiten", systemImage: "pencil") { open(entry) }
                if routine.everydayMoment == nil {
                    Button("An diesem Tag auslassen", systemImage: "forward.end") { skipDay(routine, occurrence) }
                }
            } label: {
                Image(systemName: "ellipsis").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Optionen für \(title(entry))")
        }
    }

    private func icon(_ entry: EverydayEntry) -> String {
        switch entry.source {
        case .routine(let routine, _, _): routine.symbol
        case .task: "checklist"
        case .wake: "alarm.fill"
        case .appointment(let appointment): appointment.kind == .therapy ? "calendar.badge.clock" : "person.2.fill"
        }
    }

    private func title(_ entry: EverydayEntry) -> String {
        switch entry.source {
        case .routine(let routine, _, _): routine.title
        case .task(let task): task.title
        case .wake(let occurrence, _): occurrence.alarm.title
        case .appointment(let appointment): appointment.title
        }
    }

    private func detail(_ entry: EverydayEntry) -> String? {
        switch entry.source {
        case .routine(let routine, let occurrence, _):
            let time = routine.times.first { $0.id == occurrence.timeID }?.title ?? ""
            let details = [time, routine.details].filter { !$0.isEmpty }.joined(separator: " · ")
            return details.isEmpty ? nil : details
        case .task(let task):
            return task.smallStep?.isEmpty == false ? task.smallStep : "Wochenaufgabe"
        case .wake(let occurrence, _):
            return occurrence.alarm.challenge == .none ? "Wecker" : occurrence.alarm.challenge.title
        case .appointment(let appointment):
            return appointment.title == appointment.detail ? nil : appointment.detail
        }
    }

    private func location(_ entry: EverydayEntry) -> String? {
        switch entry.source {
        case .routine(let routine, _, _): routine.everydayLocation
        case .appointment(let appointment): appointment.location
        case .task, .wake: nil
        }
    }

    private func open(_ entry: EverydayEntry) {
        switch entry.source {
        case .routine(let routine, _, _):
            if EverydayEntryEditor.supports(routine) { draft = routine }
            else { advancedDraft = routine }
        case .task(let task): editingTask = task
        case .wake(let occurrence, _): alarmDraft = occurrence.alarm
        case .appointment(let appointment):
            if appointment.kind == .therapy { store.notificationTherapy = true }
            else { store.openAssistedLiving() }
        }
    }

    private func complete(_ entry: EverydayEntry) {
        switch entry.source {
        case .routine(_, let occurrence, _):
            var snapshot = store.data
            if RoutineDayMutation.resolve(occurrence, outcome: .done, note: "", in: &snapshot, calendar: calendar) {
                store.data = snapshot
            } else {
                feedback = "Dieser Eintrag lässt sich für den gewählten Tag nicht mehr abhaken."
            }
        case .task(let task):
            if store.data.weeklyTasks.contains(where: { $0.id == task.id && !$0.completed }) {
                store.toggleTask(task.id)
            }
        case .wake, .appointment: break
        }
    }

    private func skipDay(_ routine: DailyRoutine, _ occurrence: RoutineOccurrence) {
        guard let index = store.data.routines.firstIndex(where: { $0.id == routine.id }) else { return }
        var updated = store.data.routines[index]
        let day = calendar.startOfDay(for: occurrence.due)
        let days = updated.everydayExcludedDays ?? []
        guard !days.contains(where: { calendar.isDate($0, inSameDayAs: day) }) else { return }
        updated.everydayExcludedDays = (days + [day]).sorted()
        store.saveRoutine(updated)
    }

    private func newEntry() {
        var routine = DailyRoutine(title: "", remindersEnabled: false, repeatUntilDone: false, appleReminders: false)
        let day = calendar.startOfDay(for: date)
        routine.recurrenceAnchor = day
        routine.endsAt = calendar.date(byAdding: .day, value: 1, to: day)?.addingTimeInterval(-1)
        routine.times = [RoutineTime(weekdays: [calendar.component(.weekday, from: day)], hour: 18, minute: 0)]
        draft = routine
    }

    private func importPlan() {
        defer { pendingPlan = nil }
        guard store.storageReady, let pendingPlan else { return }
        let existing = Set(store.data.routines.map(\.id))
        let new = pendingPlan.filter { !existing.contains($0.id) }
        guard !new.isEmpty else { return }
        var snapshot = store.data
        snapshot.routines.append(contentsOf: new)
        store.data = snapshot
        if store.lastSaveError == nil {
            date = Date()
            mode = .day
            feedback = "\(new.count) Einträge wurden hinzugefügt."
        }
    }
}

private struct EverydayEntryEditor: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State var routine: DailyRoutine
    let day: Date
    @State private var showDelete = false
    private var calendar: Calendar { .therapyCalendar }
    private var weekdays: [Int] { [2, 3, 4, 5, 6, 7, 1] }
    private var location: Binding<String> {
        Binding(get: { routine.everydayLocation ?? "" }, set: { routine.everydayLocation = String($0.prefix(200)) })
    }
    private var once: Bool { routine.recurrenceAnchor != nil && routine.endsAt != nil }
    private var saved: Bool { store.data.routines.contains { $0.id == routine.id } }

    static func supports(_ routine: DailyRoutine) -> Bool {
        guard let time = routine.times.first, routine.times.count == 1, time.weekendHour == nil, time.weekendMinute == nil,
              routine.repeatEveryDays == nil, routine.repeatEveryWeeks == nil else { return false }
        switch (routine.recurrenceAnchor, routine.endsAt) {
        case (nil, nil): return true
        case (let start?, let end?): return Calendar.therapyCalendar.isDate(start, inSameDayAs: end)
        default: return false
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Eintrag") {
                    TextField("Was steht an?", text: $routine.title).accessibilityIdentifier("everyday.title")
                    TextField("Ort (optional)", text: location)
                    TextField("Hinweis oder Checkliste", text: $routine.details, axis: .vertical).lineLimit(2...5)
                    Picker("Symbol", selection: $routine.symbol) {
                        ForEach(symbolOptions) { item in Label(item.title, systemImage: item.symbol).tag(item.symbol) }
                    }
                }
                Section("Wann?") {
                    Picker("Zeitpunkt", selection: $routine.everydayMoment) {
                        Text("Feste Uhrzeit").tag(EverydayMoment?.none)
                        ForEach(EverydayMoment.allCases) { moment in Text(moment.title).tag(Optional(moment)) }
                    }
                    if routine.everydayMoment == nil {
                        DatePicker("Uhrzeit", selection: clock, displayedComponents: .hourAndMinute)
                    }
                    Toggle("Nur an Arbeitstagen", isOn: Binding(get: { routine.everydayWorkdayOnly == true },
                                                                set: { routine.everydayWorkdayOnly = $0 ? true : nil }))
                    Toggle("Jede Woche wiederholen", isOn: Binding(get: { !once }, set: { repeatWeekly in
                        if repeatWeekly { routine.recurrenceAnchor = nil; routine.endsAt = nil }
                        else { applyDay(day) }
                    }))
                    if once {
                        DatePicker("Datum", selection: Binding(get: { routine.recurrenceAnchor ?? day }, set: applyDay), displayedComponents: .date)
                    } else {
                        ForEach(weekdays, id: \.self) { weekday in
                            Toggle(TherapyDateHelper.weekdayName(weekday), isOn: Binding(get: {
                                routine.times[0].weekdays.contains(weekday)
                            }, set: { enabled in
                                routine.times[0].weekdays.removeAll { $0 == weekday }
                                if enabled { routine.times[0].weekdays.append(weekday) }
                            }))
                        }
                    }
                }
                if routine.everydayMoment == nil {
                    Section("Erinnerung") {
                        Toggle("Mitteilung zur Uhrzeit", isOn: $routine.remindersEnabled)
                        if routine.remindersEnabled {
                            Button("Mitteilungen erlauben") { Task { await TaskNotificationCoordinator.shared.requestAccess(store) } }
                            if !store.routineReminderStatus.isEmpty {
                                Text(store.routineReminderStatus).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                if let excluded = routine.everydayExcludedDays, !excluded.isEmpty {
                    Section("Ausgelassene Tage") {
                        ForEach(excluded, id: \.self) { date in
                            Button {
                                routine.everydayExcludedDays?.removeAll { $0 == date }
                            } label: {
                                Label("Wieder einplanen: " + date.formatted(.dateTime.day().month().year()), systemImage: "arrow.uturn.backward")
                            }
                        }
                    }
                }
                if let error = store.lastSaveError { Text(error).foregroundStyle(.red) }
                if saved {
                    Section {
                        Button("Eintrag löschen", role: .destructive) { showDelete = true }
                    }
                }
            }
            .therapyFormStyle()
            .navigationTitle(saved ? "Eintrag bearbeiten" : "Eintrag planen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") { save() }
                        .disabled(routine.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || routine.times[0].weekdays.isEmpty)
                        .accessibilityIdentifier("everyday.save")
                }
            }
            .confirmationDialog("Eintrag aus dem Alltagsplan löschen?", isPresented: $showDelete, titleVisibility: .visible) {
                Button("Eintrag löschen", role: .destructive) {
                    store.deleteRoutine(routine.id)
                    if store.lastSaveError == nil { dismiss() }
                }
            } message: {
                Text("Der Eintrag wird aus dem Plan entfernt. Bestätigungen bleiben im Verlauf.")
            }
        }
    }

    private struct SymbolOption: Identifiable {
        let symbol: String
        let title: String
        var id: String { symbol }
    }

    private var symbolOptions: [SymbolOption] {
        let titles = ["Allgemein", "Wecker", "Morgen", "Zähne", "Kaffee", "Tabletten", "Arbeit", "Duschen",
                      "Schlafen", "Bad", "Aufräumen", "Pflege", "Kartons", "Tasche", "Zuhause", "Besuch",
                      "Bewegung", "Essen", "Trinken", "Lesen", "Pause"]
        var result = zip(EverydayPlanImport.symbols, titles).map { SymbolOption(symbol: $0.0, title: $0.1) }
        if !result.contains(where: { $0.symbol == routine.symbol }) {
            result.append(SymbolOption(symbol: routine.symbol, title: "Vorhandenes Symbol"))
        }
        return result
    }

    private var clock: Binding<Date> {
        Binding(get: {
            let time = routine.times[0].clock(weekday: calendar.component(.weekday, from: day))
            return calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: day) ?? day
        }, set: {
            routine.times[0].hour = calendar.component(.hour, from: $0)
            routine.times[0].minute = calendar.component(.minute, from: $0)
        })
    }

    private func applyDay(_ date: Date) {
        let start = calendar.startOfDay(for: date)
        routine.recurrenceAnchor = start
        routine.endsAt = calendar.date(byAdding: .day, value: 1, to: start)?.addingTimeInterval(-1)
        routine.times[0].weekdays = [calendar.component(.weekday, from: start)]
    }

    private func save() {
        if routine.everydayMoment != nil {
            routine.times[0].hour = 0
            routine.times[0].minute = 0
            routine.remindersEnabled = false
        }
        store.saveRoutine(routine)
        if store.lastSaveError == nil { dismiss() }
    }
}
