import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

/// Redraws and re-plans when an alarm or intent opens the app (kept separate to keep RootView's body type-checkable).
///
/// Kompass 7: every way the app can become usable (scene active, UIKit did-become-active, unlock, an intent
/// posting its route) funnels into one `activate` closure. A long-running task must never read `scenePhase`:
/// it captures the value of the first body evaluation, which is `.background` after an alarm launched the app,
/// so routes and popups stayed pending until the app was closed and reopened.
private struct IntentRefreshModifier: ViewModifier {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase
    @Binding var appearedInBackground: Bool
    let activate: () -> Void

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: .therapyIntentRoute)) { _ in
                store.resumeProtectedStorage()
                if store.storageReady { store.consumeRoutineAlarmRoute() }
                activate()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                if appearedInBackground {
                    // Launched by an alarm or intent while not visible: the first visible frame must be rebuilt.
                    appearedInBackground = false
                    store.refreshAfterIntent(force: true)
                }
                activate()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in activate() }
            .onChange(of: store.waitingForProtectedData) { _, waiting in if !waiting { activate() } }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active && store.storageReady { store.sessionController.prepareForBackground() }
                if phase == .active { activate() }
            }
    }
}

private enum RootModal: Identifiable {
    case apple(String), ai, permissions, session, checkIn(GuidedCheckIn), task(WeeklyTask), routine(UUID), showers, widgetSetup, routines, reminders, therapy, mood, energy, whatsNew, quiet, tasks
    var id: String {
        switch self {
        case .apple(let page): "apple-" + page
        case .ai: "ai"; case .permissions: "permissions"; case .session: "session"
        case .checkIn(let entry): "check-in-" + entry.id.uuidString
        case .task(let task): "task-" + task.id.uuidString
        case .routine(let id): "routine-" + id.uuidString
        case .showers: "showers"; case .widgetSetup: "widget-setup"; case .routines: "routines"; case .reminders: "reminders"; case .therapy: "therapy"; case .mood: "mood"; case .energy: "energy"; case .whatsNew: "whats-new"; case .quiet: "quiet"; case .tasks: "tasks"
        }
    }
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var modal: RootModal?
    @State private var lastReminderRefresh = Date()
    @AppStorage("therapy.permissions3000") private var permissionSetupDone = false
    @State private var showPermissions = false
    @State private var showSplash = !TherapyDesign.isUITesting
    @State private var appearedInBackground = false
    @AppStorage("therapy.lastSeenVersion") private var lastSeenVersion = ""
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var store: AppStore

    @ViewBuilder private var rootContent: some View {
            if store.waitingForProtectedData {
                VStack(spacing: 16) {
                    TherapyLogoMark(size: 72)
                    ProgressView("Deine Daten werden geöffnet …")
                    Text("Nach dem Entsperren geht es automatisch weiter.").font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(28)
                .therapyGlass(in: RoundedRectangle(cornerRadius: TherapyDesign.cardRadius, style: .continuous))
                .padding()
            } else if store.loadError != nil {
                SettingsView()
            } else if store.data.profile.onboardingCompleted {
                if ProcessInfo.processInfo.arguments.contains("--show-routines") { NavigationStack { RoutineHubView() }.safeAreaInset(edge: .bottom) { UndoChangesButton() } } else {
                    // A new identity after an alarm or intent redraws every tab from current data instead of the
                    // snapshot iOS captured while the app was launched in the background.
                    MainTabView().id(store.surfaceRevision)
                }
            } else {
                OnboardingView()
            }
    }

    var body: some View {
        rootContent
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { AppBackground() }
        .tint(Color.accentColor)
        .accessibilityIdentifier("therapy.root")
        .sheet(item: $modal, onDismiss: presentRequested) { modalContent($0) }
        .onOpenURL { url in
            guard url.scheme == "therapie" else { return }
            showSplash = false
            switch url.host {
            case "emergency", "medicalpass", "alarms", "apple", "methods", "grounding": store.notificationApplePage = url.host
            case "wake": store.notificationApplePage = "wake|" + url.pathComponents.dropFirst().joined(separator: "|")
            case "showers": store.notificationShowers = true
            case "widgetsetup": store.notificationWidgetSetup = true
            case "session": store.notificationSession = true
            case "today": store.selectedTab = TherapyTab.today
            case "alltag": store.selectedTab = TherapyTab.everyday
            case "archive": store.selectedTab = 3
            case "appointments": store.notificationTherapy = true
            case "routines": store.notificationRoutines = true
            case "reminders": store.notificationReminders = true
            case "quiet": store.notificationQuietCenter = true
            case "bewo": store.openAssistedLiving()
            case "routine": if let id = UUID(uuidString: url.lastPathComponent), store.data.routines.contains(where: { $0.id == id }) { store.notificationRoutineID = id } else { store.notificationRoutines = true }
            case "task": if let id = UUID(uuidString: url.lastPathComponent), store.data.weeklyTasks.contains(where: { $0.id == id }) { store.notificationTaskID = id } else { store.notificationReminders = true }
            default: break
            }
        }
        .modifier(IntentRefreshModifier(appearedInBackground: $appearedInBackground, activate: activate))
        .onChange(of: presentationRequestKey) { _, _ in
            if store.notificationApplePage != nil || store.notificationSession { showSplash = false }
            presentRequested()
        }
        .onAppear {
            if UIApplication.shared.applicationState == .background {
                // An alarm or intent launched the app invisibly: no splash, rebuild on the first visible frame.
                appearedInBackground = true; showSplash = false
            }
            if Self.hasPendingRoute || reduceMotion || store.waitingForProtectedData || store.loadError != nil {
                showSplash = false
            }
            presentRequested()
        }
        .task {
            activate()
            if store.storageReady && modal == nil { await store.aiController.refreshWeeklyReview(); await store.aiController.refreshSuggestion() }
            var watchedQuietEnd = QuietPolicy.resumeDate(store.data.quietMode)
            while !Task.isCancelled {
                store.resumeProtectedStorage()
                let visible = UIApplication.shared.applicationState == .active
                if store.storageReady && visible { store.sessionController.reconcile(); store.consumeRoutineAlarmRoute(); presentRequested() }
                // A timed pause ran out while the app is open: bring repeating reminders and alarms back at once
                // instead of after the next five-minute refresh.
                if let end = watchedQuietEnd, Date() >= end, store.storageReady {
                    TaskNotificationCoordinator.shared.refresh(store)
                    store.sessionController.synchronize()
                }
                watchedQuietEnd = store.storageReady ? QuietPolicy.resumeDate(store.data.quietMode) : watchedQuietEnd
                if visible && Date().timeIntervalSince(lastReminderRefresh) >= 300 && store.storageReady && store.lastSaveError == nil {
                    lastReminderRefresh = Date()
                    AppleRemindersService.shared.refresh(store)
                    store.pruneUndo()
                    TaskNotificationCoordinator.shared.refresh(store)
                    TherapyWidgetBridge.refresh(store)
                    if modal == nil { await store.aiController.refreshWeeklyReview(); await store.aiController.refreshSuggestion() }
                }
                do { try await Task.sleep(for: .seconds(1)) } catch { break }
            }
        }
        .overlay { TherapyCelebrationOverlay() }
        .overlay {
            if showSplash && !reduceMotion {
                TherapySplashView {
                    showSplash = false
                    presentRequested()
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { showSplash = false }
        }
        .onChange(of: reduceMotion) { _, enabled in
            if enabled { showSplash = false; presentRequested() }
        }
        .transaction { if reduceMotion { $0.animation = nil } }
        .task {
            if !permissionSetupDone && !ProcessInfo.processInfo.arguments.contains("--ui-testing") {
                showPermissions = true
            }
        }
        .safeAreaInset(edge: .top) {
            if let error = store.lastSaveError {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Daten nicht gespeichert", systemImage: "exclamationmark.triangle.fill").bold()
                        .foregroundStyle(.orange)
                    Text(error).font(.caption)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .therapyGlass(in: RoundedRectangle(cornerRadius: 20, style: .continuous), tint: Color.orange.opacity(0.22))
                .padding(.horizontal, 12)
                .padding(.bottom, 4)
            }
        }
        .environment(\.dynamicTypeSize, ProcessInfo.processInfo.arguments.contains("--large-text") ? .accessibility2 : dynamicTypeSize)
        .overlay {
            if ProcessInfo.processInfo.arguments.contains("--ui-testing") {
                GeometryReader { geometry in
                    Text("\(Int(geometry.size.width + geometry.safeAreaInsets.leading + geometry.safeAreaInsets.trailing))x\(Int(geometry.size.height + geometry.safeAreaInsets.top + geometry.safeAreaInsets.bottom))")
                        .font(.system(size: 1))
                        .accessibilityIdentifier("therapy.viewport")
                        .allowsHitTesting(false)
                        .onChange(of: geometry.size, initial: true) { _, _ in
                            recordViewport(width: geometry.size.width + geometry.safeAreaInsets.leading + geometry.safeAreaInsets.trailing,
                                           height: geometry.size.height + geometry.safeAreaInsets.top + geometry.safeAreaInsets.bottom)
                        }
                }
            }
        }
    }

    private func modalContent(_ route: RootModal) -> AnyView {
        switch route {
        case .apple(let page): return AnyView(NavigationStack { ApplePageDestination(page: page).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Schließen") { modal = nil } } } })
        case .ai: return AnyView(NavigationStack { AIBuddyView().toolbar { ToolbarItem(placement: .cancellationAction) { Button("Schließen") { modal = nil }.disabled(!store.visibleAIComposerIDs.isEmpty || !store.activeBuddyVoiceIDs.isEmpty) } } }.interactiveDismissDisabled(!store.visibleAIComposerIDs.isEmpty || !store.activeBuddyVoiceIDs.isEmpty))
        case .permissions: return AnyView(PermissionSetupView())
        case .session: return AnyView(NavigationStack {
            SessionConductorView().toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fertig") { modal = nil }.disabled(!store.activeBuddyVoiceIDs.isEmpty) } }.interactiveDismissDisabled(!store.activeBuddyVoiceIDs.isEmpty)
                .sheet(item: $store.pendingGuidedCheckIn) { GuidedCheckInDestination(entry: $0) }
        })
        case .checkIn(let entry): return AnyView(GuidedCheckInDestination(entry: entry))
        case .task(let task): return AnyView(WeeklyTaskEditorView(task: task))
        case .routine(let id): return AnyView(RoutineDetailView(routineID: id))
        case .showers: return AnyView(NavigationStack { ShowerDaysView().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { modal = nil } } } })
        case .widgetSetup: return AnyView(WidgetSetupHelpView())
        case .routines: return AnyView(NavigationStack { RoutineHubView() })
        case .reminders: return AnyView(NavigationStack { ReminderCenterView().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { modal = nil } } } })
        case .therapy: return AnyView(TherapyAppointmentsView())
        case .mood: return AnyView(MoodEditorView())
        case .energy: return AnyView(WeeklyEnergyEditorView())
        case .whatsNew: return AnyView(WhatsNewView())
        case .quiet: return AnyView(NavigationStack { QuietCenterView().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { modal = nil } } } })
        case .tasks: return AnyView(NavigationStack { TasksView().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { modal = nil } } } })
        }
    }
    private var presentationRequestKey: String {
        let flags = [showPermissions, store.notificationSession, store.notificationAIHub, store.notificationShowers, store.notificationWidgetSetup, store.notificationRoutines, store.notificationReminders, store.notificationTherapy, store.notificationMood, store.openEnergyReview, store.notificationQuietCenter, store.notificationTasks]
        let flagKey = flags.map { $0 ? "1" : "0" }.joined()
        let parts: [String] = [
            store.notificationApplePage ?? "", flagKey,
            store.pendingGuidedCheckIn?.id.uuidString ?? "",
            store.notificationTaskID?.uuidString ?? "",
            store.notificationRoutineID?.uuidString ?? ""
        ]
        return parts.joined()
    }

    /// Routes an intent stored before the UI existed (alarm stop, alarm button, shortcut).
    private static var hasPendingRoute: Bool {
        ["therapy.apple.shortcut", "therapy.companion.open", "therapy.routine.open"].contains { UserDefaults.standard.string(forKey: $0) != nil }
    }

    /// Single entry for "the app is (again) usable": unlock storage, consume stored intent routes, re-plan and
    /// present whatever is waiting. Safe to call often; every step is idempotent.
    private func activate() {
        store.resumeProtectedStorage()
        guard store.storageReady else { return }
        if UIApplication.shared.applicationState != .background {
            store.sessionController.synchronize()
            store.consumeRoutineAlarmRoute()
            store.refreshTherapyCalendar(force: false)
            TaskNotificationCoordinator.shared.refresh(store)
            AppleRemindersService.shared.refresh(store)
            TherapyWidgetBridge.refresh(store, force: true)
            lastReminderRefresh = Date()
        } else {
            store.consumeRoutineAlarmRoute()
        }
        presentRequested()
    }

    private func presentRequested() {
        // One stable presentation owner. Other requests wait for this sheet to close. UIKit's state is read
        // directly because a captured `scenePhase` can be stale inside long-running tasks.
        guard !showSplash, store.storageReady, UIApplication.shared.applicationState != .background else { return }
        if case .apple(let current)? = modal, current.hasPrefix("wake|"), store.notificationApplePage == current {
            store.notificationApplePage = nil
        }
        guard modal == nil else { return }
        if let page = store.notificationApplePage { store.notificationApplePage = nil; modal = .apple(page) }
        else if showPermissions { showPermissions = false; modal = .permissions }
        else if store.notificationSession { store.notificationSession = false; modal = .session }
        else if let entry = store.pendingGuidedCheckIn { store.pendingGuidedCheckIn = nil; modal = .checkIn(entry) }
        else if store.notificationAIHub { store.notificationAIHub = false; modal = .ai }
        else if let id = store.notificationTaskID { store.notificationTaskID = nil; if let task = store.data.weeklyTasks.first(where: { $0.id == id }) { modal = .task(task) } }
        else if let id = store.notificationRoutineID { store.notificationRoutineID = nil; modal = .routine(id) }
        else if store.notificationShowers { store.notificationShowers = false; modal = .showers }
        else if store.notificationWidgetSetup { store.notificationWidgetSetup = false; modal = .widgetSetup }
        else if store.notificationRoutines { store.notificationRoutines = false; modal = .routines }
        else if store.notificationReminders { store.notificationReminders = false; modal = .reminders }
        else if store.notificationTherapy { store.notificationTherapy = false; modal = .therapy }
        else if store.notificationMood { store.notificationMood = false; modal = .mood }
        else if store.openEnergyReview { store.openEnergyReview = false; modal = .energy }
        else if store.notificationQuietCenter { store.notificationQuietCenter = false; modal = .quiet }
        else if store.notificationTasks { store.notificationTasks = false; modal = .tasks }
        else if shouldShowWhatsNew { lastSeenVersion = TherapyDesign.appVersion; modal = .whatsNew }
    }

    /// Shown once after an update for people who already use the app; new installs mark it seen in onboarding.
    private var shouldShowWhatsNew: Bool {
        !TherapyDesign.isUITesting && store.loadError == nil && store.data.profile.onboardingCompleted
            && lastSeenVersion.split(separator: ".").first != TherapyDesign.appVersion.split(separator: ".").first
    }

    private func recordViewport(width: CGFloat, height: CGFloat) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1))
            guard let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene }).flatMap(\.windows)
                .first(where: { $0.isKeyWindow }) else { return }
            let report: [String: Double] = [
                "viewportWidth": Double(width), "viewportHeight": Double(height),
                "windowWidth": Double(window.bounds.width), "windowHeight": Double(window.bounds.height),
                "nativeWidth": Double(window.screen.nativeBounds.width),
                "nativeHeight": Double(window.screen.nativeBounds.height),
                "nativeScale": Double(window.screen.nativeScale)
            ]
            if let bytes = try? JSONSerialization.data(withJSONObject: report, options: [.sortedKeys]) {
                try? bytes.write(to: store.rootURL.appendingPathComponent("ui-viewport.json"), options: .atomic)
            }
        }
    }
}

// MARK: - Onboarding

struct OnboardingView: View {
    @EnvironmentObject private var store: AppStore
    @State private var userName = ""
    @State private var therapistName = ""
    @State private var showBackup = false
    @AppStorage("therapy.lastSeenVersion") private var lastSeenVersion = ""

    var body: some View {
        ZStack {
            AppBackground()

            ScrollView {
                VStack(spacing: 22) {
                    VStack(spacing: 14) {
                        TherapyLogoMark(size: 112)
                            .padding(.bottom, 6)

                        Text("Willkommen bei Kompass")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.82)

                        Text("Therapie, Betreutes Wohnen, Aufgaben, Notizen und Rückblicke – ruhig organisiert an einem Ort.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 460)
                    }
                    .padding(.top, 34)

                    GlassCard(emphasized: true) {
                        VStack(alignment: .leading, spacing: 16) {
                            SectionHeader(
                                title: "Einmal einrichten",
                                icon: "person.2.fill",
                                subtitle: "Du kannst beide Namen später jederzeit ändern."
                            )

                            VStack(spacing: 12) {
                                TextField("Dein Name", text: $userName)
                                    .accessibilityIdentifier("onboarding.name")
                                    .textContentType(.name)
                                    .textInputAutocapitalization(.words)
                                    .padding(13)
                                    .therapyInsetSurface()

                                TextField("Therapeutin / Therapeut", text: $therapistName)
                                    .accessibilityIdentifier("onboarding.therapist")
                                    .textInputAutocapitalization(.words)
                                    .padding(13)
                                    .therapyInsetSurface()
                            }

                            PrimaryActionButton(
                                title: "Kompass starten",
                                icon: "arrow.right.circle.fill"
                            ) {
                                store.data.profile.userName = userName.trimmingCharacters(in: .whitespacesAndNewlines)
                                store.data.profile.therapistName = therapistName.trimmingCharacters(in: .whitespacesAndNewlines)
                                lastSeenVersion = TherapyDesign.appVersion
                                store.data.profile.onboardingCompleted = true
                            }
                            .disabled(userName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }

                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(.secondary)
                        Text("Deine Therapiedaten bleiben standardmäßig lokal auf deinem iPhone. Kalender, Standort, Mikrofon, AlarmKit und Backup werden nur verwendet, wenn du es freigibst.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: 520, alignment: .leading)
                    Button("Vorhandene Sicherung importieren", systemImage: "square.and.arrow.down") { showBackup = true }
                        .buttonStyle(.glass)
                }
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .sheet(isPresented: $showBackup) { BackupCenterView() }
    }
}

// MARK: - Main navigation lives in AppNavigation.swift (Therapie 5).

// MARK: - Dashboard

struct DashboardView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showNote = false
    @State private var showAI = false
    @State private var openedNoteFixture = false
    @State private var showEnergy = false
    @State private var showReflection = false
    @State private var customize = false
    @State private var routineToComplete: RoutineOccurrence?
    @State private var confirmRoutineCompletion = false
    @State private var showPhoto = false
    @State private var showAudio = false
    @State private var showTasks = false
    @State private var showAIPage = false

    private var currentTask: WeeklyTask? {
        let week = Date().therapyWeek
        let tasks = store.data.weeklyTasks.filter {
            $0.weekOfYear == week.week && $0.yearForWeekOfYear == week.year
        }
        return tasks.first { !$0.completed } ?? tasks.first
    }

    var body: some View {
        NavigationStack {
            TherapyScreen {
                LazyVStack(spacing: store.data.dashboard.compactCards ? 10 : 16) {
                    if store.data.dashboard.simpleHome { simpleHome } else { classicHome }
                }
            }
            .navigationTitle("Heute")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $customize) { DashboardCustomizationView(preferences: store.data.dashboard) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { NavigationLink { EmergencyPlanView() } label: { Label("Notfallplan", systemImage: "lifepreserver.fill") }.tint(.red) }
                ToolbarItem(placement: .topBarTrailing) { QuietToolbarButton() }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        if store.data.aiSettings.enabled { Button("KI-Begleiter", systemImage: "sparkles") { showAIPage = true } }
                        Button("Wochenaufgaben", systemImage: "checklist") { showTasks = true }
                        Button("Mitteilungen & Wecker", systemImage: "bell.badge") { store.notificationQuietCenter = true }
                        Button("Routinen", systemImage: "repeat") { store.notificationRoutines = true }
                        Button("Betreutes Wohnen", systemImage: "house") { store.selectedTab = TherapyTab.assistedLiving }
                        Divider()
                        Button("Heute anpassen", systemImage: "slider.horizontal.3") { customize = true }
                        Button("Alle Funktionen", systemImage: "square.grid.2x2") { store.selectedTab = TherapyTab.search }
                    } label: { Label("Mehr", systemImage: "ellipsis") }
                    .accessibilityIdentifier("today.menu")
                }
            }
            .navigationDestination(isPresented: $showAIPage) { AIBuddyView() }
            .therapyRootToolbar()
            .navigationDestination(isPresented: $showTasks) { TasksView() }
            .onAppear { if !openedNoteFixture && ProcessInfo.processInfo.arguments.contains("--show-note") { openedNoteFixture = true; showNote = true } }
            .sheet(isPresented: $showAI) { AIBuddyEntryView() }
            .sheet(isPresented: $showNote) {
                AddNoteView()
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showEnergy) {
                MoodEditorView()
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showReflection) {
                AddReflectionView()
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showPhoto) { AddPhotoView().presentationDetents([.medium, .large]) }
            .sheet(isPresented: $showAudio) { AudioRecordingView().presentationDetents([.medium, .large]) }
            .alert("Routine wirklich erledigt?", isPresented: $confirmRoutineCompletion, presenting: routineToComplete) { occurrence in
                Button("Abbrechen", role: .cancel) { routineToComplete = nil }
                Button("Ja, ich habe sie erledigt") { store.resolveRoutine(occurrence, outcome: .done); routineToComplete = nil }
            } message: { occurrence in
                Text("Bestätige nur, wenn du „\(store.data.routines.first { $0.id == occurrence.routineID }?.title ?? "diese Routine")“ wirklich abgeschlossen hast.")
            }
        }
    }

    /// Kompass 7: the calm default page.
    @ViewBuilder private var simpleHome: some View {
        TodayGreetingHeader()
        QuietStatusBanner()
        TodayNextUpCard()
        WeeklyTasksQuickCard()
        if store.data.routines.contains(where: \.enabled) {
            TodayRoutinesCard { occurrence in routineToComplete = occurrence; confirmRoutineCompletion = true }
        }
        QuickCaptureCard()
        TodayAIStrip()
        ForEach(store.data.dashboard.simpleExtras) { card in
            dashboardCard(card)
                .contextMenu { Button("Von Heute entfernen", systemImage: "minus.circle") { store.data.dashboard.extraCards.removeAll { $0 == card.rawValue } } }
        }
        Button { customize = true } label: { Label("Heute anpassen", systemImage: "slider.horizontal.3") }
            .buttonStyle(.glass)
            .font(.subheadline.weight(.semibold))
            .padding(.top, 4)
            .accessibilityIdentifier("today.customize")
    }

    /// The full, freely arranged card list from Kompass 6 (one switch in "Heute anpassen").
    @ViewBuilder private var classicHome: some View {
        if store.data.dashboard.welcomeFirst && store.data.dashboard.visibleCards.contains(.welcome) { PersonalWelcomeCard() }
        QuietStatusBanner()
        QuickCaptureCard()
        TodayAIStrip()
        if store.data.dashboard.showAIImpulse && store.data.aiSettings.enabled && store.data.suggestionsEnabled != false { BuddySuggestionsCard(controller: store.aiController) }
        ForEach(store.data.dashboard.visibleCards.filter { !(store.data.dashboard.welcomeFirst && $0 == .welcome) }) { card in
            dashboardCard(card)
                .contextMenu {
                    Button(store.data.dashboard.pinnedCards.contains(card.rawValue) ? "Karte lösen" : "Karte oben anpinnen", systemImage: "pin") {
                        var preferences = store.data.dashboard
                        if preferences.pinnedCards.contains(card.rawValue) { preferences.pinnedCards.removeAll { $0 == card.rawValue } }
                        else { preferences.pinnedCards.append(card.rawValue) }
                        store.data.dashboard = preferences
                    }
                    Button("Karte ausblenden", systemImage: "eye.slash") { store.data.dashboard.hiddenCards.append(card.rawValue) }
                    Button("Heute gestalten", systemImage: "slider.horizontal.3") { customize = true }
                }
        }
        if store.data.dashboard.visibleCards.isEmpty {
            ContentUnavailableView("Deine Heute-Seite", systemImage: "slider.horizontal.3", description: Text("Wähle deine Karten über „Heute gestalten“."))
        }
        if store.data.dashboard.showFeatureLinks { EverydayToolsSection().padding(.top, 6) }
        HStack(spacing: 10) {
            Button("Heute gestalten", systemImage: "slider.horizontal.3") { customize = true }
                .accessibilityIdentifier("today.customize")
            Button("Alle Funktionen", systemImage: "square.grid.3x3.fill") { store.selectedTab = TherapyTab.search }
        }
        .buttonStyle(.glass)
        .font(.subheadline.weight(.semibold))
        .padding(.top, 4)
    }

    @ViewBuilder private func dashboardCard(_ card: HomeCard) -> some View {
        switch card {
        case .showers: ShowerTodayCard()
        case .methods: MethodsHomeCard()
        case .appointment: TherapyAppointmentCard()
        case .assistedLiving: AssistedLivingHomeCard()
        case .discussion: TherapyDiscussionCard()
        case .checkIns: CompanionTodayCard()
        case .routines: TodayRoutinesCard { occurrence in routineToComplete = occurrence; confirmRoutineCompletion = true }
        case .overview: TodayOverviewCard()
        case .quickActions: quickActions
        case .session: TodaySessionCard()
        case .pinned: PinnedArchiveCard()
        case .wellness: WellnessProgressCard()
        case .therapy: TherapyTodayCard()
        case .week: WeekOverviewCard()
        case .task: WeeklyTasksHomeCard()
        case .latest: latestCard
        case .reminders: TodayRemindersCard()
        case .goals: TodayGoalsCard()
        case .welcome: PersonalWelcomeCard()
        }
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text("Schnell erfassen").font(.system(.headline, design: .rounded))
            } icon: {
                Image(systemName: "bolt.fill").foregroundStyle(.orange)
            }
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 2)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 12)], spacing: 12) {
                if store.data.aiSettings.enabled { QuickActionButton(title: "Mit KI", subtitle: "Gemeinsam festhalten", icon: "sparkles", tint: .indigo) { showAI = true } }
                QuickActionButton(title: "Notiz", subtitle: "Gedanken", icon: "square.and.pencil", tint: .orange) { showNote = true }
                QuickActionButton(title: "Stimmung", subtitle: "Check-in & Akku", icon: "face.smiling.inverse", tint: .yellow) { showEnergy = true }
                QuickActionButton(title: "Rückblick", subtitle: "Nach der Therapie", icon: "text.bubble.fill", tint: .blue) { showReflection = true }
                QuickActionButton(title: "Foto", subtitle: "Bild mit Notiz", icon: "camera.fill", tint: .pink) { showPhoto = true }
                QuickActionButton(title: "Sprachnotiz", subtitle: "Einsprechen", icon: "mic.fill", tint: .red) { showAudio = true }
            }
        }
    }

    private var weeklyTaskCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 13) {
                SectionHeader(
                    title: "Wochenaufgabe",
                    icon: "checkmark.seal.fill",
                    subtitle: "Kalenderwoche \(Date().therapyWeek.week)"
                )

                if let task = currentTask {
                    Text(task.title)
                        .font(.title3.bold())
                        .fixedSize(horizontal: false, vertical: true)

                    if !task.details.isEmpty {
                        Text(task.details)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Button {
                        guard let index = store.data.weeklyTasks.firstIndex(where: { $0.id == task.id }) else { return }
                        store.toggleTask(store.data.weeklyTasks[index].id)
                    } label: {
                        Label(
                            task.completed ? "Wieder öffnen" : "Als erledigt markieren",
                            systemImage: task.completed ? "arrow.uturn.backward.circle" : "checkmark.circle.fill"
                        )
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.roundedRectangle(radius: 14))
                } else {
                    Text("Für diese Woche ist noch keine Aufgabe eingetragen.")
                        .foregroundStyle(.secondary)

                    NavigationLink {
                        TasksView()
                    } label: {
                        Label("Aufgabe anlegen", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 14))
                }
            }
        }
    }

    private var latestCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Zuletzt festgehalten",
                    icon: "clock.fill",
                    subtitle: "Deine neuesten Notizen"
                )

                if store.data.notes.isEmpty {
                    Text("Noch keine Notizen. Über „Schnell erfassen“ kannst du jederzeit etwas festhalten.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    let latest = Array(store.data.notes.sorted { $0.createdAt > $1.createdAt }.prefix(3))
                    ForEach(latest) { note in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(note.title)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                            Text(note.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if note.id != latest.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Calendar

struct TherapyCalendarView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selectedDate = Date()
    @State private var statusMessage: String?
    @State private var syncing = false

    private var therapyWeekdayMatch: Bool {
        !TherapyDateHelper.appointments(on: selectedDate, schedule: store.data.schedule, includeExcluded: true).isEmpty
    }

    private var dayNotes: [TherapyNote] {
        store.data.notes.filter { $0.createdAt.isSameTherapyDay(as: selectedDate) }
    }

    private var dayMedia: [MediaItem] {
        store.data.media.filter { $0.createdAt.isSameTherapyDay(as: selectedDate) }
    }

    private var dayEnergy: [EnergyEntry] {
        store.data.energyEntries.filter { $0.createdAt.isSameTherapyDay(as: selectedDate) }
    }
    private var dayMoods: [MoodCheckIn] {
        store.data.moodCheckIns.filter { $0.date.isSameTherapyDay(as: selectedDate) }
    }
    private var dayPoints: [BatteryPoint] {
        store.data.batteryPoints.filter { $0.date.isSameTherapyDay(as: selectedDate) }
    }

    var body: some View {
        // Hosted by the tab's or presenter's NavigationStack; a nested stack doubled the bars and broke Back.
        Group {
            TherapyScreen {
                VStack(spacing: 16) {
                    TherapyAppointmentCard()
                    calendarCard
                    selectedDayCard
                    syncCard
                }
            }
            .navigationTitle("Kalender")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var calendarCard: some View {
        VStack(spacing: 0) {
            DatePicker(
                "Datum",
                selection: $selectedDate,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .labelsHidden()
            .padding(8)
            .frame(maxWidth: .infinity)
        }
        .therapyGlass(in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var selectedDayCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 13) {
                SectionHeader(
                    title: "Ausgewählter Tag",
                    icon: "calendar.day.timeline.left",
                    subtitle: selectedDate.formatted(date: .complete, time: .omitted)
                )

                if therapyWeekdayMatch {
                    HStack(spacing: 9) {
                        Image(systemName: "heart.circle.fill")
                        Text(therapyDayLabel)
                            .font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .therapyInsetSurface()
                }

                if dayNotes.isEmpty && dayMedia.isEmpty && dayEnergy.isEmpty && dayMoods.isEmpty && dayPoints.isEmpty && !therapyWeekdayMatch {
                    Text("Für diesen Tag gibt es noch keine Einträge.")
                        .foregroundStyle(.secondary)
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 120), spacing: 10)],
                        spacing: 10
                    ) {
                        if !dayNotes.isEmpty {
                            DayCountTile(title: "Notizen", count: dayNotes.count, icon: "note.text")
                        }
                        if !dayMedia.isEmpty {
                            DayCountTile(title: "Medien", count: dayMedia.count, icon: "photo.on.rectangle.angled")
                        }
                        if !dayEnergy.isEmpty {
                            DayCountTile(title: "Energie", count: dayEnergy.count, icon: "bolt.fill")
                        }
                        if !dayMoods.isEmpty { DayCountTile(title: "Check-ins", count: dayMoods.count, icon: "face.smiling") }
                        if !dayPoints.isEmpty { DayCountTile(title: "Akku-Punkte", count: dayPoints.count, icon: "battery.100percent") }
                    }
                }
                ForEach(dayMoods.sorted { $0.date > $1.date }) { entry in
                    Text("\(entry.face) \(entry.moodTitle) · Akku \(entry.battery)/5").font(.subheadline)
                }
                ForEach(dayPoints.sorted { $0.date > $1.date }) { point in
                    Label(point.title, systemImage: point.direction.symbol).font(.subheadline).foregroundStyle(point.direction == .gives ? .teal : .orange)
                }
            }
        }
    }

    private var syncCard: some View {
        GlassCard(emphasized: true) {
            VStack(alignment: .leading, spacing: 13) {
                SectionHeader(
                    title: "iPhone-Kalender & AlarmKit",
                    icon: "iphone.badge.radiowaves.left.and.right",
                    subtitle: "Einmal tippen, danach hält die App deine Einstellungen synchron."
                )

                Text("Erstellt bzw. aktualisiert deinen wöchentlichen Therapietermin im iPhone-Kalender und richtet die ausgewählten AlarmKit-Erinnerungen ein.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                PrimaryActionButton(
                    title: syncing ? "Synchronisiere …" : "Jetzt synchronisieren",
                    icon: "arrow.triangle.2.circlepath",
                    isBusy: syncing
                ) {
                    syncEverything()
                }
                .disabled(syncing)

                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var therapyDayLabel: String {
        let dates = TherapyDateHelper.appointments(on: selectedDate, schedule: store.data.schedule, includeExcluded: true)
        let labels = dates.map { date -> String in
            let time = date.formatted(date: .omitted, time: .shortened)
            if TherapyDateHelper.cancellation(schedule: store.data.schedule, on: date) != nil { return time + " · abgesagt" }
            if TherapyDateHelper.vacation(schedule: store.data.schedule, at: date) != nil { return time + " · Pause" }
            return time
        }
        return "Therapietag · " + labels.joined(separator: ", ")
    }
    private func syncEverything() {
        syncing = true; statusMessage = nil
        Task { @MainActor in
            do {
                let id = try await CalendarSyncService.shared.sync(schedule: store.data.schedule, profile: store.data.profile)
                store.data.schedule.calendarEventIdentifier = id
                statusMessage = "Kalender synchronisiert · 26 kommende Termine."
            } catch { statusMessage = "Kalender: " + error.localizedDescription }
            store.data.schedule.therapyAlarmsEnabled = true
            await RoutineAlarmCoordinator.shared.requestAccess(store)
            statusMessage = (statusMessage ?? "") + "\n" + store.routineAlarmStatus
            syncing = false
        }
    }

}

struct DayCountTile: View {
    let title: String
    let count: Int
    let icon: String

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(count)")
                    .font(.headline)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(11)
        .therapyInsetSurface()
    }
}

// MARK: - Tasks

struct TasksView: View {
    @State private var taskDraft: WeeklyTask?
    @State private var taskToDelete: UUID?
    @State private var confirmDelete = false
    @State private var onlyOpen = false
    @State private var taskLimit = 40
    @State private var weekScope = "current"
    private var filteredTasks: [WeeklyTask] {
        let current = Date().therapyWeek
        return store.data.weeklyTasks.filter { task in
            (!onlyOpen || !task.completed) && (weekScope == "all" || (weekScope == "current" ? task.weekOfYear == current.week && task.yearForWeekOfYear == current.year : task.weekOfYear != current.week || task.yearForWeekOfYear != current.year))
        }.sorted { ($0.dueDate ?? $0.createdAt) < ($1.dueDate ?? $1.createdAt) }
    }
    @EnvironmentObject private var store: AppStore
    @State private var showAdd = false

    var body: some View {
        // Hosted by the tab's or presenter's NavigationStack; a nested stack doubled the bars and broke Back.
        Group {
            TherapyScreen {
                VStack(spacing: 14) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Picker("Wochen", selection: $weekScope) { Text("Diese Woche").tag("current"); Text("Andere Wochen").tag("other"); Text("Alle").tag("all") }.pickerStyle(.segmented)
                            Toggle("Nur offene Aufgaben", isOn: $onlyOpen)
                            Text("\(filteredTasks.count) Aufgaben · mehrere Aufgaben pro Woche möglich").font(.caption).foregroundStyle(.secondary)
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 10) { reminderLink; timelineLink }
                                VStack(alignment: .leading, spacing: 10) { reminderLink; timelineLink }
                            }
                            if !store.taskReminderStatus.isEmpty { Text(store.taskReminderStatus).font(.caption).foregroundStyle(.secondary) }
                        }
                    }
                    if filteredTasks.isEmpty && !store.data.weeklyTasks.isEmpty { Text("Keine Aufgaben im gewählten Filter. Unter Alle findest du auch andere Wochen.").font(.subheadline).foregroundStyle(.secondary) }
                    if onlyOpen && !store.data.weeklyTasks.isEmpty && store.data.weeklyTasks.allSatisfy(\.completed) {
                        ContentUnavailableView("Alles erledigt", systemImage: "checkmark.seal",
                                               description: Text("Du hast alle eingetragenen Aufgaben abgeschlossen."))
                    }
                    if store.data.weeklyTasks.isEmpty {
                        GlassCard {
                            ContentUnavailableView(
                                "Noch keine Wochenaufgaben",
                                systemImage: "checklist",
                                description: Text("Lege die Aufgabe aus deiner Therapiesitzung für die aktuelle Kalenderwoche an.")
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 26)
                        }
                    } else {
                        ForEach(Array(filteredTasks.prefix(taskLimit))) { task in
                            if !onlyOpen || !task.completed {
                                taskCard(task: identifiedEditorBinding($store.data.weeklyTasks, to: task))
                            }
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { if filteredTasks.count > taskLimit { Button("Weitere 40 Aufgaben") { taskLimit += 40 }.buttonStyle(.glass).padding(8) } }
            .onChange(of: weekScope) { _, _ in taskLimit = 40 }
            .navigationTitle("Wochenaufgaben")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Neue Wochenaufgabe")
                }
            }
            .sheet(isPresented: $showAdd) {
                AddTaskView()
                    .presentationDetents([.medium, .large])
            }
            .sheet(item: $taskDraft) { WeeklyTaskEditorView(task: $0) }
            .alert("Wochenaufgabe löschen?", isPresented: $confirmDelete) {
                Button("Abbrechen", role: .cancel) {}
                Button("Löschen", role: .destructive) { store.data.weeklyTasks.removeAll { $0.id == taskToDelete } }
            } message: { Text("Diese Aufgabe wird endgültig gelöscht.") }
        }
    }

    private var reminderLink: some View {
        NavigationLink { ReminderCenterView() } label: { Label("Erinnerungen", systemImage: "bell.badge") }.buttonStyle(.glass)
    }
    private var timelineLink: some View {
        NavigationLink { TodoTimelineView() } label: { Label("To-do-Timeline", systemImage: "calendar.day.timeline.left") }.buttonStyle(.glass)
    }

    @ViewBuilder
    private func taskCard(task: Binding<WeeklyTask>) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    StatusPill(
                        text: "KW \(task.wrappedValue.weekOfYear) / \(task.wrappedValue.yearForWeekOfYear)",
                        icon: "calendar"
                    )

                    Spacer(minLength: 4)

                    Button {
                        store.toggleTask(task.wrappedValue.id)
                    } label: {
                        Image(systemName: task.wrappedValue.completed ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(task.wrappedValue.completed ? "Als offen markieren" : "Als erledigt markieren")

                    Menu {
                        Button("Aufgabe bearbeiten", systemImage: "pencil") { taskDraft = task.wrappedValue }
                        Button(task.wrappedValue.completed ? "Wieder aufnehmen" : "Als erledigt markieren", systemImage: "checkmark.circle") { store.toggleTask(task.wrappedValue.id) }
                        if !task.wrappedValue.completed {
                            Button("Eine Stunde später erinnern", systemImage: "clock") { store.postponeTask(task.wrappedValue.id, minutes: 60) }
                            Button("Morgen erinnern", systemImage: "sunrise") { store.postponeTask(task.wrappedValue.id, minutes: 1440) }
                        }
                        Button(role: .destructive) {
                            taskToDelete = task.wrappedValue.id
                            confirmDelete = true
                        } label: {
                            Label("Löschen", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                    }
                }

                TextField("Aufgabe", text: task.title)
                    .font(.headline)

                TextField("Beschreibung", text: task.details, axis: .vertical)
                    .foregroundStyle(.secondary)
                    .lineLimit(2...6)
                if let step = task.wrappedValue.smallStep, !step.isEmpty { Label(step, systemImage: "figure.walk").font(.subheadline) }
                if let progress = task.wrappedValue.progress { ProgressView(value: Double(progress), total: 100) { Text("\(progress) % geschafft").font(.caption) } }
                if let due = task.wrappedValue.dueDate { Label("Ziel: " + due.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar").font(.caption).foregroundStyle(.secondary) }
                if let shifted = task.wrappedValue.reminderShiftedAt { Text("Verschoben: " + shifted.formatted(date: .abbreviated, time: .shortened) + ". Die regelmäßige Uhrzeit wurde angepasst.").font(.caption).foregroundStyle(.secondary) }
            }
        }
    }
}

// MARK: - Archive

private enum LibrarySection: String, CaseIterable, Identifiable {
    case timeline = "Timeline"
    case media = "Medien"
    case notes = "Notizen"
    case energy = "Energie"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .timeline: "clock.arrow.circlepath"
        case .media: "photo.on.rectangle.angled"
        case .notes: "note.text"
        case .energy: "bolt.heart.fill"
        }
    }
}

struct LibraryView: View {
    @State private var mediaToDelete: MediaItem?
    @State private var noteToDelete: UUID?
    @State private var energyToDelete: UUID?
    @State private var confirmDelete = false
    @State private var searchText = ""
    @EnvironmentObject private var store: AppStore
    @State private var section: LibrarySection = .timeline
    @State private var showPhoto = false
    @State private var showAudio = false
    @State private var showNote = false
    @State private var showDocument = false
    @State private var viewingMedia: MediaItem?

    var body: some View {
        // Hosted by the tab's or presenter's NavigationStack; a nested stack doubled the bars and broke Back.
        Group {
            TherapyScreen {
                VStack(spacing: 14) {
                    sectionSelector

                    Group {
                        switch section {
                        case .timeline:
                            TimelineView(searchText: searchText)
                        case .media:
                            mediaSection
                        case .notes:
                            notesSection
                        case .energy:
                            energySection
                        }
                    }
                }
            }
            .navigationTitle("Verlauf")
            .alert("Eintrag endgültig löschen?", isPresented: $confirmDelete) {
                Button("Abbrechen", role: .cancel) { mediaToDelete = nil; noteToDelete = nil; energyToDelete = nil }
                Button("Löschen", role: .destructive) {
                    if let item = mediaToDelete { store.deleteMedia(item) }
                    if let id = noteToDelete { store.data.notes.removeAll { $0.id == id } }
                    if let id = energyToDelete { store.data.energyEntries.removeAll { $0.id == id } }
                    mediaToDelete = nil; noteToDelete = nil; energyToDelete = nil
                }
            } message: { Text("Der Eintrag und gegebenenfalls seine lokale Datei werden gelöscht. Das kann nicht rückgängig gemacht werden.") }
            .searchable(text: $searchText, prompt: "Notizen, Medien und Rückblicke suchen")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { EntryMapView() } label: { Label("Karte", systemImage: "map") }
                        .accessibilityIdentifier("history.map")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Foto hinzufügen", systemImage: "photo.badge.plus") {
                            showPhoto = true
                        }
                        Button("Sprachaufnahme", systemImage: "mic.fill") {
                            showAudio = true
                        }
                        Button("Dokument importieren", systemImage: "doc.badge.plus") {
                            showDocument = true
                        }
                        Button("Notiz", systemImage: "square.and.pencil") {
                            showNote = true
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(item: $viewingMedia) { TherapyMediaDetailView(itemID: $0.id) }
            .sheet(isPresented: $showPhoto) {
                AddPhotoView()
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showAudio) {
                AudioRecordingView()
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showNote) {
                AddNoteView()
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showDocument) {
                ImportDocumentView()
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var sectionSelector: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(LibrarySection.allCases) { item in
                        Button {
                            withAnimation(.snappy) {
                                section = item
                            }
                        } label: {
                            Label(item.rawValue, systemImage: item.icon)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(section == item ? Color.accentColor : Color.primary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .therapyGlass(in: Capsule(), tint: section == item ? Color.accentColor.opacity(0.22) : nil, interactive: true)
                        .accessibilityAddTraits(section == item ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }

    private var mediaSection: some View {
        LazyVStack(spacing: 12) {
            if store.data.media.isEmpty {
                GlassCard {
                    ContentUnavailableView(
                        "Noch keine Medien",
                        systemImage: "photo.on.rectangle.angled",
                        description: Text("Speichere Fotos deiner Pläne, Dokumente oder Sprachaufnahmen.")
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 26)
                }
            }

            ForEach(store.data.media.filter { matches([$0.title, $0.note] + $0.tags) }) { item in
                GlassCard {
                    HStack(alignment: .top, spacing: 13) {
                        Button { viewingMedia = item } label: { MediaAttachmentThumbnail(item: item) }.buttonStyle(.plain).accessibilityLabel(item.title + " öffnen")

                        VStack(alignment: .leading, spacing: 5) {
                            Button(item.title) { viewingMedia = item }.font(.headline).multilineTextAlignment(.leading)
                                .lineLimit(2)

                            Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            if !item.tags.isEmpty {
                                Text(item.tags.map { "#" + $0 }.joined(separator: " "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }

                            if let lat = item.latitude, let lon = item.longitude {
                                Label(
                                    String(format: "%.5f, %.5f", lat, lon),
                                    systemImage: "location.fill"
                                )
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                            }
                        }

                        Spacer(minLength: 4)

                        Menu {
                            Button(role: .destructive) {
                                mediaToDelete = item
                                confirmDelete = true
                            } label: {
                                Label("Löschen", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title3)
                        }
                    }
                }
            }
        }
    }

    private var notesSection: some View {
        TherapyNotesCollectionView(searchText: searchText)
    }

    private var energySection: some View {
        LazyVStack(spacing: 12) {
            if store.data.energyEntries.isEmpty {
                GlassCard {
                    ContentUnavailableView("Noch keine Energie-Checks", systemImage: "bolt.heart.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 26)
                }
            }

            ForEach(store.data.energyEntries.filter { matches([$0.note, $0.givesEnergy, $0.takesEnergy, "Energie \($0.level)"]) }) { entry in
                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label(entry.percent.map { "Akku \($0) %" } ?? "Energie \(entry.level)/5", systemImage: "bolt.heart.fill")
                                .font(.headline)
                            Spacer()
                            Text(entry.createdAt.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if !entry.givesEnergy.isEmpty {
                            InsightRow(title: "Gibt Energie", text: entry.givesEnergy, icon: "plus.circle.fill")
                        }
                        if !entry.takesEnergy.isEmpty {
                            InsightRow(title: "Nimmt Energie", text: entry.takesEnergy, icon: "minus.circle.fill")
                        }
                        if !entry.note.isEmpty {
                            Text(entry.note)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Button("Energie-Check löschen", systemImage: "trash", role: .destructive) { energyToDelete = entry.id; confirmDelete = true }
                            .font(.caption)
                    }
                }
            }
        }
    }

    private func matches(_ values: [String]) -> Bool {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty || values.contains { $0.localizedStandardContains(query) }
    }


}

struct InsightRow: View {
    let title: String
    let text: String
    let icon: String

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(text)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct TimelineView: View {
    var searchText = ""
    var body: some View { TherapyEditableTimeline(searchText: searchText) }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    /// Shown when profile & settings open as a sheet from the avatar button.
    var showsCloseButton = false
    @State private var showFolderPicker = false
    @State private var statusMessage: String?
    @State private var deletePhrase = ""
    @State private var showDeleteDialog = false
    @State private var showRestoreDialog = false
    @State private var showBackupCenter = false

    private let deleteConfirmation = "ALLE THERAPIEDATEN LÖSCHEN"

    var body: some View {
        NavigationStack {
            TherapyScreen {
                VStack(spacing: 24) {
                    profileHeader

                    TherapySettingsSection(title: "Ich & meine Therapie") {
                        TherapySettingsLink(title: "Akku & Befinden", icon: "heart.text.clipboard", tint: .pink) { BuddyWellbeingProfileView() }
                        TherapySettingsLink(title: "Therapiepass", icon: "person.text.rectangle", tint: .blue) { MedicalPassView() }
                        TherapySettingsLink(title: "Therapietag & Termin-Erinnerungen", icon: "calendar.badge.clock", subtitle: scheduleSummary, tint: .indigo) {
                            TherapySettingsPage(title: "Therapietag") { scheduleCard; reminderCard }
                        }
                        TherapySettingsLink(title: "Meine Entwürfe", icon: "square.and.pencil", tint: .orange, value: "\(store.data.editorDrafts.count)") { EditorDraftListView() }
                    }

                    TherapySettingsSection(title: "Betreutes Wohnen") {
                        TherapySettingsLink(title: "BeWo-Einstellungen", icon: "house.fill", subtitle: "Betreuung, regelmäßige Termine, Erinnerungen", tint: .brown) { AssistedLivingSettingsView() }
                    }

                    TherapySettingsSection(title: "Alltag & Erinnerungen") {
                        TherapySettingsLink(title: "Mitteilungen & Wecker", icon: "moon.zzz.fill", subtitle: "Ruhe, Stummschalten, alle kommenden Erinnerungen", tint: .indigo, value: QuietPolicy.globalPause(store.data.quietMode) == nil ? nil : "Ruhe") { QuietCenterView() }
                        TherapySettingsLink(title: "Routinen", icon: "repeat", tint: .green, value: "\(store.data.routines.count)") { RoutineHubView() }
                        TherapySettingsLink(title: "Duschtage", icon: "shower.fill", tint: .cyan) { ShowerDaysView() }
                        TherapySettingsLink(title: "Wecker & Aufstehen", icon: "alarm.fill", tint: .orange) { WakeAlarmHubView() }
                        TherapySettingsLink(title: "Aufgaben- & Wochenenergie-Erinnerungen", icon: "bell.badge.fill", tint: .red) { ReminderCenterView() }
                        TherapySettingsLink(title: "Stimmung: Ziele & Freigaben", icon: "face.smiling", tint: .yellow) { WellnessSettingsView() }
                    }

                    TherapySettingsSection(title: "Gestaltung") {
                        TherapySettingsLink(title: "Darstellung & Liquid Glass", icon: "paintpalette.fill", tint: .purple, value: store.data.surface.style.title) {
                            TherapySettingsPage(title: "Darstellung & Glas") { AppearanceCard() }
                        }
                        TherapySettingsLink(title: "Startseite & Widgets", icon: "square.grid.2x2.fill", tint: .teal) {
                            TherapySettingsPage(title: "Startseite & Widgets") { HomeAndWidgetSettingsCard() }
                        }
                        TherapySettingsLink(title: "Apple-Integration & Kurzbefehle", icon: "apple.logo", tint: .gray) { AppleIntegrationView() }
                    }

                    TherapySettingsSection(title: "KI-Begleiter") {
                        TherapySettingsLink(title: "KI-Begleiter", icon: "sparkles", subtitle: "Optional – die App funktioniert vollständig ohne KI.", tint: .indigo, value: store.data.aiSettings.enabled ? "An" : "Aus") {
                            TherapySettingsPage(title: "KI-Begleiter") { AIBuddySettingsCard() }
                        }
                    }

                    TherapySettingsSection(title: "Daten & Privatsphäre", footer: "Deine Therapiedaten bleiben auf deinem iPhone. Keine eigenen Server, kein Tracking.") {
                        Button { showBackupCenter = true } label: {
                            TherapySettingsRow(title: "Sicherung exportieren & importieren", icon: "lock.doc.fill", subtitle: "Passwortsicherung oder lesbares ZIP", tint: .blue)
                        }
                        .buttonStyle(TherapyRowPressStyle())
                        TherapySettingsLink(title: "Automatische Ordnersicherung", icon: "externaldrive.fill", tint: .cyan, value: BackupService.shared.hasSelectedFolder ? "Aktiv" : nil) { backupPage }
                        TherapySettingsLink(title: "Privatsphäre", icon: "lock.shield.fill", tint: .green) {
                            TherapySettingsPage(title: "Privatsphäre") { privacyCard }
                        }
                        NavigationLink { dangerPage } label: {
                            TherapySettingsRow(title: "Alle Daten löschen", icon: "trash.fill", destructive: true)
                        }
                        .buttonStyle(TherapyRowPressStyle())
                    }

                    VStack(spacing: 4) {
                        TherapyLogoMark(size: 36, glow: false)
                        Text("\(TherapyDesign.appName) \(TherapyDesign.appVersion)").font(.caption.weight(.semibold))
                        Text("Mit Sorgfalt für dich gemacht.").font(.caption2)
                    }
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                }
            }
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if showsCloseButton {
                    ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() }.accessibilityIdentifier("profile.close") }
                }
            }
            .sheet(isPresented: $showBackupCenter) { BackupCenterView() }
        }
    }

    private var scheduleSummary: String {
        let time = String(format: "%02d:%02d", store.data.schedule.hour, store.data.schedule.minute)
        return TherapyDateHelper.weekdayName(store.data.schedule.weekday) + " · " + time + " Uhr"
    }

    private var profileHeader: some View {
        let name = store.data.profile.userName.trimmingCharacters(in: .whitespacesAndNewlines)
        let initials = name.split(separator: " ").prefix(2).compactMap(\.first).map { String($0) }.joined().uppercased()
        return GlassCard(emphasized: true) {
            VStack(spacing: 14) {
                Text(initials.isEmpty ? "🙂" : initials)
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 76, height: 76)
                    .background(Color.accentColor.gradient, in: Circle())
                    .overlay { Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1) }
                    .shadow(color: Color.accentColor.opacity(0.35), radius: 12, y: 6)
                    .accessibilityHidden(true)
                VStack(spacing: 10) {
                    TextField("Dein Name", text: $store.data.profile.userName)
                        .font(.system(.title3, design: .rounded, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .textInputAutocapitalization(.words)
                        .padding(10)
                        .therapyInsetSurface(cornerRadius: 13)
                    TextField("Therapeutin / Therapeut", text: $store.data.profile.therapistName)
                        .multilineTextAlignment(.center)
                        .textInputAutocapitalization(.words)
                        .padding(10)
                        .therapyInsetSurface(cornerRadius: 13)
                }
                Text("Die Namen erscheinen nur innerhalb deiner App.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var backupPage: some View {
        TherapySettingsPage(title: "Ordnersicherung") { backupCard }
            .fileImporter(
                isPresented: $showFolderPicker,
                allowedContentTypes: [.folder],
                allowsMultipleSelection: false
            ) { result in
                do {
                    let urls = try result.get()
                    guard let url = urls.first else { return }
                    try BackupService.shared.selectFolder(url)
                    if store.loadError == nil {
                        try store.backupNow()
                        statusMessage = "Backup-Ordner verbunden und erste Sicherung erstellt."
                    } else {
                        statusMessage = "Backup-Ordner verbunden. Bitte stelle deine Daten mit Wiederherstellen wieder her; das vorhandene Backup wurde nicht überschrieben."
                    }
                } catch {
                    statusMessage = error.localizedDescription
                }
            }
            .alert("Backup wiederherstellen?", isPresented: $showRestoreDialog) {
                Button("Abbrechen", role: .cancel) {}
                Button("Wiederherstellen") {
                    do {
                        try store.restoreFromBackup()
                        statusMessage = "Backup wurde wiederhergestellt."
                    } catch {
                        statusMessage = error.localizedDescription
                    }
                }
            } message: {
                Text("Die lokalen Therapiedaten werden durch den Stand aus dem ausgewählten Backup-Ordner ersetzt.")
            }
    }

    private var dangerPage: some View {
        TherapySettingsPage(title: "Daten löschen") { dangerCard }
            .alert("Alle Daten löschen?", isPresented: $showDeleteDialog) {
                TextField(deleteConfirmation, text: $deletePhrase)
                Button("Abbrechen", role: .cancel) {
                    deletePhrase = ""
                }
                Button("Endgültig löschen", role: .destructive) {
                    guard deletePhrase == deleteConfirmation else { return }
                    CalendarSyncService.shared.removeSyncedEvent(identifier: store.data.schedule.calendarEventIdentifier)
                    AlarmService.shared.cancelAllOwnedAlarms()
                    TherapySessionController.endAll()
                    WeeklyReminderService.cancel()
                    BackupService.shared.clearFolder()
                    store.resetAllData()
                    deletePhrase = ""
                }
                .disabled(deletePhrase != deleteConfirmation)
            } message: {
                Text("Tippe exakt „\(deleteConfirmation)“. Fotos, Audios, Notizen, Aufgaben und Rückblicke werden danach lokal gelöscht.")
            }
    }

    private var scheduleCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(
                    title: "Fester Therapietag",
                    icon: "calendar.badge.clock",
                    subtitle: "Wird für Kalender und AlarmKit verwendet."
                )

                LabeledContent("Wochentag") {
                    Picker("Wochentag", selection: $store.data.schedule.weekday) {
                        ForEach(1...7, id: \.self) { day in
                            Text(TherapyDateHelper.weekdayName(day)).tag(day)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }

                DatePicker(
                    "Uhrzeit",
                    selection: therapyTimeBinding,
                    displayedComponents: .hourAndMinute
                )

                Stepper(
                    "Dauer: \(store.data.schedule.durationMinutes) Minuten",
                    value: $store.data.schedule.durationMinutes,
                    in: 30...180,
                    step: 15
                )
                TextField("Ort / Praxis", text: Binding(get: { store.data.schedule.location ?? "" }, set: { store.data.schedule.location = $0 }))
                TextField("Vorbereitung / mitbringen", text: Binding(get: { store.data.schedule.preparation ?? "" }, set: { store.data.schedule.preparation = $0 }), axis: .vertical).lineLimit(2...6)
            }
        }
    }

    private var therapyTimeBinding: Binding<Date> {
        Binding {
            Calendar.current.date(
                from: DateComponents(
                    year: 2001,
                    month: 1,
                    day: 1,
                    hour: store.data.schedule.hour,
                    minute: store.data.schedule.minute
                )
            ) ?? Date()
        } set: { newValue in
            let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            store.data.schedule.hour = components.hour ?? 0
            store.data.schedule.minute = components.minute ?? 0
        }
    }

    private var taskReminderTimeBinding: Binding<Date> {
        Binding {
            Calendar.current.date(
                from: DateComponents(
                    year: 2001,
                    month: 1,
                    day: 1,
                    hour: store.data.schedule.taskReminderHour,
                    minute: store.data.schedule.taskReminderMinute
                )
            ) ?? Date()
        } set: { newValue in
            let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            store.data.schedule.taskReminderHour = components.hour ?? 18
            store.data.schedule.taskReminderMinute = components.minute ?? 0
        }
    }

    private var reminderCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(
                    title: "Erinnerungen",
                    icon: "alarm.fill",
                    subtitle: "Du entscheidest selbst, wie früh du erinnert wirst."
                )

                reminderToggle("1 Tag vorher", minutes: 1440)
                reminderToggle("2 Stunden vorher", minutes: 120)
                reminderToggle("30 Minuten vorher", minutes: 30)
                reminderToggle("10 Minuten vorher", minutes: 10)

                Divider()

                Toggle("Wochenaufgaben-Impulse", isOn: $store.data.schedule.taskReminderEnabled)

                if store.data.schedule.taskReminderEnabled {
                    DatePicker(
                        "Uhrzeit der Impulse",
                        selection: taskReminderTimeBinding,
                        displayedComponents: .hourAndMinute
                    )

                    WeekdaySelection(days: $store.data.schedule.taskReminderWeekdays)
                    Text("Für ältere Aufgaben ohne eigene Einstellung. Neue Aufgaben können eigene Tage und Zeiten erhalten.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func reminderToggle(_ title: String, minutes: Int) -> some View {
        let binding = Binding<Bool>(
            get: {
                store.data.schedule.reminderOffsetsMinutes.contains(minutes)
            },
            set: { enabled in
                if enabled {
                    if !store.data.schedule.reminderOffsetsMinutes.contains(minutes) {
                        store.data.schedule.reminderOffsetsMinutes.append(minutes)
                        store.data.schedule.reminderOffsetsMinutes.sort(by: >)
                    }
                } else {
                    store.data.schedule.reminderOffsetsMinutes.removeAll { $0 == minutes }
                }
            }
        )

        return Toggle(title, isOn: binding)
    }

    private var backupCard: some View {
        GlassCard(emphasized: true) {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(
                    title: "Automatische Ordnersicherung",
                    icon: "icloud.and.arrow.up.fill",
                    subtitle: "Zusätzliche Sicherung ohne Passwortverschlüsselung."
                )

                if let folder = BackupService.shared.selectedFolderName() {
                    StatusPill(text: "Verbunden: " + folder, icon: "checkmark.circle.fill")
                } else {
                    Text("Noch kein Backup-Ordner ausgewählt.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Toggle(
                    "Bei Änderungen automatisch sichern",
                    isOn: $store.data.preferences.autoBackupToSelectedFolder
                )

                ResponsiveButtonRow {
                    Button {
                        showFolderPicker = true
                    } label: {
                        Label("Ordner wählen", systemImage: "folder.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)

                    Button {
                        do {
                            try store.backupNow()
                            statusMessage = "Backup wurde aktualisiert."
                        } catch {
                            statusMessage = error.localizedDescription
                        }
                    } label: {
                        Label("Jetzt sichern", systemImage: "arrow.clockwise.icloud")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                }

                Button {
                    showRestoreDialog = true
                } label: {
                    Label("Backup wiederherstellen", systemImage: "clock.arrow.circlepath")
                }
                .buttonStyle(.glass)
                .disabled(!BackupService.shared.hasSelectedFolder)

                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var privacyCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Privatsphäre",
                    icon: "lock.shield.fill",
                    subtitle: "Keine eigenen Server, kein Tracking-SDK."
                )

                Toggle(
                    "Standort bei neuen Medien mitschreiben",
                    isOn: $store.data.preferences.includeLocationForNewMedia
                )

                Text("Standortdaten werden nur nach iOS-Freigabe gespeichert und bleiben Teil deiner lokalen bzw. selbst gewählten Backup-Daten.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var dangerCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Datenverwaltung",
                    icon: "exclamationmark.triangle.fill",
                    subtitle: "Ein Komplett-Reset braucht einen exakten Sicherheitssatz."
                )

                Button("Alle Therapiedaten löschen", role: .destructive) {
                    showDeleteDialog = true
                }
                .buttonStyle(.glass)
            }
        }
    }
}

// MARK: - Add / edit sheets

struct AddTaskView: View {
    var body: some View { WeeklyTaskEditorView() }
}

struct AddNoteView: View {
    @State private var draft = TherapyNote(title: "", text: "", tags: [])
    var body: some View { TherapyNoteEditorView(note: draft) }
}

struct AddEnergyView: View {
    @State private var draft = EnergyEntry(level: 3, givesEnergy: "", takesEnergy: "", note: "")
    var body: some View { LegacyEnergyEditorView(entry: draft) }
}

struct AddReflectionView: View {
    var body: some View { TherapyReflectionEditorView() }
}

struct AddPhotoView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var location = LocationService()

    @State private var pickerItem: PhotosPickerItem?
    @State private var title = ""
    @State private var note = ""
    @State private var tags = ""
    @State private var errorMessage: String?
    @State private var saving = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Foto") {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(
                            pickerItem == nil ? "Foto auswählen" : "Foto ausgewählt",
                            systemImage: pickerItem == nil ? "photo.badge.plus" : "checkmark.circle.fill"
                        )
                    }
                }

                Section("Beschreibung") {
                    TextField("Name des Fotos", text: $title)
                    TextField("Notiz", text: $note, axis: .vertical)
                        .lineLimit(2...6)
                    TextField("Tags, durch Komma getrennt", text: $tags)
                }

                if store.data.preferences.includeLocationForNewMedia {
                    Section("Standort") {
                        Button("Aktuellen Standort erfassen") {
                            location.requestCurrentLocation()
                        }

                        if let current = location.lastLocation {
                            Text(String(format: "%.5f, %.5f", current.coordinate.latitude, current.coordinate.longitude))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }.therapyFormStyle()
            .navigationTitle("Foto hinzufügen")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saving ? "Speichere …" : "Speichern") {
                        save()
                    }
                    .disabled(pickerItem == nil || saving)
                }
            }
        }
    }

    private func save() {
        guard let pickerItem else { return }
        saving = true

        Task {
            do {
                guard let bytes = try await pickerItem.loadTransferable(type: Data.self) else {
                    throw ServiceError.generic("Das Foto konnte nicht gelesen werden.")
                }

                let ext = pickerItem.supportedContentTypes.first?.preferredFilenameExtension ?? "jpg"
                try store.importPhoto(
                    bytes: bytes,
                    fileExtension: ext,
                    title: title,
                    note: note,
                    tags: parseTags(tags),
                    location: store.data.preferences.includeLocationForNewMedia ? location.lastLocation : nil
                )
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }

            saving = false
        }
    }
}

struct ImportDocumentView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var showImporter = false
    @State private var title = ""
    @State private var tags = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Dokument") {
                    TextField("Titel (optional)", text: $title)
                    TextField("Tags, durch Komma getrennt", text: $tags)

                    Button("Datei auswählen", systemImage: "doc.badge.plus") {
                        showImporter = true
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }.therapyFormStyle()
            .navigationTitle("Dokument importieren")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { dismiss() }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.pdf, .image, .plainText, .rtf, .data],
                allowsMultipleSelection: false
            ) { result in
                do {
                    let urls = try result.get()
                    guard let url = urls.first else { return }
                    try store.importDocument(from: url, title: title, tags: parseTags(tags))
                    dismiss()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

struct AudioRecordingView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recorder = AudioRecorderService()

    var onSaved: ((UUID) -> Void)? = nil
    @State private var currentURL: URL?
    @State private var starting = false
    @State private var startTask: Task<Void, Never>?
    @State private var saved = false
    @State private var title = ""
    @State private var tags = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView {
                    VStack(spacing: 20) {
                        Spacer(minLength: 20)

                        Image(systemName: recorder.isRecording ? "waveform.circle.fill" : "mic.circle.fill")
                            .font(.system(size: 78))
                            .symbolRenderingMode(.hierarchical)

                        VStack(spacing: 5) {
                            Text(recorder.isRecording ? "Aufnahme läuft" : "Sprachaufzeichnung")
                                .font(.title2.bold())

                            Text(durationText(recorder.elapsed))
                                .font(.system(.title3, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }

                        GlassCard {
                            VStack(spacing: 12) {
                                TextField("Titel", text: $title)
                                    .padding(12)
                                    .therapyInsetSurface(cornerRadius: 13)

                                TextField("Tags, durch Komma getrennt", text: $tags)
                                    .padding(12)
                                    .therapyInsetSurface(cornerRadius: 13)

                                PrimaryActionButton(
                                    title: recorder.isRecording ? "Aufnahme beenden" : "Aufnahme starten",
                                    icon: recorder.isRecording ? "stop.fill" : "record.circle"
                                ) {
                                    toggleRecording()
                                }.disabled(starting).accessibilityIdentifier("audio.record.toggle")
                            }
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.footnote)
                                .foregroundStyle(.red)
                        }
                    }
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Audio")
            .accessibilityIdentifier("audio.recorder")
            .interactiveDismissDisabled(recorder.isRecording || starting)
            .onDisappear { startTask?.cancel(); if recorder.isRecording { _ = recorder.stop() }; if !saved, let currentURL, !store.data.media.contains(where: { $0.relativePath == "Recordings/" + currentURL.lastPathComponent }) { try? FileManager.default.removeItem(at: currentURL) } }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") {
                        if recorder.isRecording {
                            _ = recorder.stop()
                        }
                        dismiss()
                    }.disabled(starting).accessibilityIdentifier("audio.record.close")
                }
            }
        }
    }

    private func toggleRecording() {
        if recorder.isRecording {
            let duration = recorder.stop()
            if let currentURL {
                store.commitRecording(
                    url: currentURL,
                    duration: duration,
                    title: title,
                    tags: parseTags(tags)
                )
                if let failure = store.lastSaveError { errorMessage = failure; return }
                if let item = store.data.media.first(where: { $0.relativePath == "Recordings/" + currentURL.lastPathComponent }) { saved = true; onSaved?(item.id); dismiss() }
                else { errorMessage = "Die Aufnahme konnte nicht gespeichert werden." }
            }
        } else {
            let url = store.newRecordingURL()
            currentURL = url

            starting = true
            startTask = Task { @MainActor in
                defer { starting = false }
                do {
                    try await recorder.start(url: url)
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func durationText(_ value: TimeInterval) -> String {
        let total = Int(value)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}

private func parseTags(_ raw: String) -> [String] {
    raw
        .split(separator: ",")
        .map {
            $0
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "#", with: "")
        }
        .filter { !$0.isEmpty }
}
