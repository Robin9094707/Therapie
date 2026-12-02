import Foundation
import SwiftUI
import AlarmKit
import AppIntents
import CryptoKit

struct OpenRoutineIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Routine öffnen"
    static var openAppWhenRun = true
    @Parameter(title: "Routine") var routineID: String
    init() {}
    init(routineID: UUID) { self.routineID = routineID.uuidString }
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(routineID, forKey: "therapy.routine.open")
        TherapyIntentSignal.post()
        return .result()
    }
}
struct OpenCompanionReminderIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Erinnerung öffnen"
    static var openAppWhenRun = true
    @Parameter(title: "Eintrag") var route: String
    init() {}
    init(route: String) { self.route = route }
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(route, forKey: "therapy.companion.open")
        TherapyIntentSignal.post()
        return .result()
    }
}
struct OpenWakeChallengeIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Aufsteh-Aufgabe öffnen"
    static var openAppWhenRun = true

    @Parameter(title: "Aufgabe") var route: String
    @Parameter(title: "Wecker") var slotID: String

    init() {}
    init(slot: CompanionAlarmSlot) {
        route = slot.route
        slotID = slot.id
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let store = TherapyIntentRuntime.store()
        let rearmed = store.rearmWakeChallenge(route: route, slotID: slotID)
        UserDefaults.standard.set(route, forKey: "therapy.companion.open")
        TherapyIntentSignal.post()
        if rearmed { await RoutineAlarmCoordinator.shared.refresh(store) }
        return .result()
    }
}

@MainActor
final class RoutineAlarmCoordinator {
    static let shared = RoutineAlarmCoordinator()
    private let storageKey = "therapy.routine.alarms"
    private var revision = 0
    private var worker: Task<Void, Never>?
    private var refreshRequested = false
    func requestAccess(_ store: AppStore) async {
        do {
            let granted = try await AlarmService.shared.requestAuthorization()
            store.routineAlarmStatus = granted ? "Wecker sind freigegeben." : "Bitte Wecker in den iPhone-Einstellungen erlauben."
            await refresh(store)
        } catch { store.routineAlarmStatus = error.localizedDescription }
    }
    func refresh(_ store: AppStore) async {
        refreshRequested = true
        if let worker { await worker.value; return }
        // This unstructured worker owns its lifetime. A canceled notification refresh
        // cannot abort alarm reconciliation or discard a newer queued snapshot.
        let task = Task { @MainActor [weak self, weak store] in
            guard let self, let store else { return }
            defer { self.worker = nil }
            repeat {
                self.refreshRequested = false
                await self.reconcile(store)
            } while self.refreshRequested
        }
        worker = task
        await task.value
    }
    private func reconcile(_ store: AppStore) async {
        let generation = revision
        guard store.lastSaveError == nil, store.loadError == nil else { return }
        if !store.data.schedule.alarmIDs.isEmpty {
            do {
                try AlarmService.shared.cancel(ids: store.data.schedule.alarmIDs)
                var snapshot = store.data
                if snapshot.schedule.therapyAlarmsEnabled == nil { snapshot.schedule.therapyAlarmsEnabled = true }
                snapshot.schedule.alarmIDs = []; store.data = snapshot
                guard store.lastSaveError == nil else { return }
            } catch { store.routineAlarmStatus = "Alte Therapie-Wecker konnten noch nicht entfernt werden: " + error.localizedDescription; return }
        }
        let candidates = CompanionAlarmPlanner.coalesced(CompanionAlarmPlanner.candidates(store.data))
        let desired = CompanionAlarmPlanner.admitted(candidates)
        var owned = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: String] ?? [:]
        func wakeAlarm(for slot: CompanionAlarmSlot) -> WakeAlarm? {
            let parts = slot.route.split(separator: "|")
            guard parts.count == 3, parts[0] == "wake", let id = UUID(uuidString: String(parts[1])) else { return nil }
            return store.data.wakeAlarms.first { $0.id == id }
        }
        func opensOnStop(_ slot: CompanionAlarmSlot) -> Bool {
            guard let alarm = wakeAlarm(for: slot) else { return true }
            return alarm.challenge != .none || alarm.followUpCount > 0
        }
        func buttonTitle(_ slot: CompanionAlarmSlot) -> String {
            guard let alarm = wakeAlarm(for: slot), opensOnStop(slot) else { return "In App öffnen" }
            return alarm.buttonTitle.isEmpty ? "Aufgabe öffnen" : String(alarm.buttonTitle.prefix(30))
        }
        func key(_ slot: CompanionAlarmSlot) -> String {
            let behavior = slot.wakeQuickRetry ? "wake-rearm" : (opensOnStop(slot) ? "open" : "system-stop")
            let signature = [slot.title, slot.route, buttonTitle(slot), behavior, String(Int(slot.fireAt.timeIntervalSince1970))].joined(separator: "|")
            let digest = SHA256.hash(data: Data(signature.utf8)).map { String(format: "%02x", $0) }.joined()
            return slot.id + "." + digest
        }
        let valid = Set(desired.map(key))
        let inventory = try? AlarmManager.shared.alarms
        let alarms = inventory ?? []
        let alerting = Set(alarms.filter { $0.state == .alerting }.map(\.id))
        if inventory != nil {
            let live = Set(alarms.map(\.id))
            for (key, raw) in owned where UUID(uuidString: raw).map({ !live.contains($0) }) ?? true { owned.removeValue(forKey: key) }
        }
        var cancellationFailures = 0
        for (key, raw) in owned where !valid.contains(key) {
            if let id = UUID(uuidString: raw) {
                // Passing its fire time never means that a ringing alarm should be dismissed.
                // Explicit completion/removal may cancel it; ordinary refreshes leave it ringing.
                if alerting.contains(id) && AlarmOwnershipPolicy.keepAlerting(key: key, data: store.data) { continue }
                do { try AlarmManager.shared.cancel(id: id); owned.removeValue(forKey: key) }
                catch { cancellationFailures += 1 }
            } else { owned.removeValue(forKey: key) }
        }
        UserDefaults.standard.set(owned, forKey: storageKey)
        guard AlarmManager.shared.authorizationState == .authorized else {
            store.routineAlarmStatus = desired.isEmpty ? "Keine optionalen Wecker geplant." : "Wecker benötigen deine AlarmKit-Freigabe. Mitteilungen und Wecker haben getrennte Freigaben."
            return
        }
        guard cancellationFailures == 0 else {
            store.routineAlarmStatus = "\(cancellationFailures) alte Wecker konnten nicht entfernt werden. Neue Wecker werden erst nach erfolgreicher Bereinigung ergänzt."
            return
        }
        do {
            for slot in desired where owned[key(slot)] == nil {
                guard generation == revision else { return }
                let id = UUID()
                let button = AlarmButton(text: LocalizedStringResource(stringLiteral: buttonTitle(slot)), textColor: .white, systemImageName: "arrow.up.forward.app")
                let alert = AlarmPresentation.Alert(title: LocalizedStringResource(stringLiteral: String(slot.title.prefix(100))), secondaryButton: button, secondaryButtonBehavior: .custom)
                let attributes = AlarmAttributes(presentation: AlarmPresentation(alert: alert), metadata: TherapyAlarmMetadata(category: "companion", offsetMinutes: 0), tintColor: store.data.accentTheme.color)
                guard slot.fireAt > Date() else { continue }
                let open: any LiveActivityIntent = slot.wakeQuickRetry
                    ? OpenWakeChallengeIntent(slot: slot)
                    : OpenCompanionReminderIntent(route: slot.route)
                let configuration = AlarmManager.AlarmConfiguration<TherapyAlarmMetadata>.alarm(
                    schedule: .fixed(slot.fireAt), attributes: attributes, stopIntent: (slot.wakeQuickRetry || opensOnStop(slot)) ? open : nil, secondaryIntent: open
                )
                _ = try await AlarmManager.shared.schedule(id: id, configuration: configuration)
                guard generation == revision else {
                    do { try AlarmManager.shared.cancel(id: id) }
                    catch { var retained = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: String] ?? [:]; retained[key(slot)] = id.uuidString; UserDefaults.standard.set(retained, forKey: storageKey) }
                    return
                }
                owned[key(slot)] = id.uuidString
                UserDefaults.standard.set(owned, forKey: storageKey)
            }
            let earliest = desired.first?.fireAt.formatted(date: .abbreviated, time: .shortened) ?? "–"
            let latest = desired.last?.fireAt.formatted(date: .abbreviated, time: .shortened) ?? "–"
            store.routineAlarmStatus = desired.isEmpty ? "Keine optionalen Wecker geplant." : "\(desired.count) Wecker beim iPhone eingeplant. Als Nächstes: \(earliest). Letzter: \(latest)."
            if candidates.count > desired.count {
                store.routineAlarmStatus += " Die Weckerliste ist voll. Öffne die App regelmäßig, damit weitere Zeiten eingeplant werden."
            }
        } catch { store.routineAlarmStatus = "Wecker konnten nicht vollständig eingerichtet werden: " + error.localizedDescription }
    }
    func cancel() {
        revision += 1
        refreshRequested = false
        var owned = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: String] ?? [:]
        for (key, raw) in owned {
            guard let id = UUID(uuidString: raw) else { owned.removeValue(forKey: key); continue }
            do { try AlarmManager.shared.cancel(id: id); owned.removeValue(forKey: key) } catch { /* Retain ownership for the next cleanup. */ }
        }
        UserDefaults.standard.set(owned, forKey: storageKey)
    }
}
