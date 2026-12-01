import XCTest

final class TherapieUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    func testNativeViewportAndNavigation() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard"]
        app.launch()
        let viewport = app.staticTexts["therapy.viewport"]
        XCTAssertTrue(viewport.waitForExistence(timeout: 15))
        let screen = app.windows.firstMatch.frame
        XCTAssertEqual(viewport.label, "\(Int(screen.width))x\(Int(screen.height))",
                       "The SwiftUI viewport must fill the native iPhone window, including safe areas.")
        XCTAssertGreaterThan(screen.height, 700, "A modern iPhone must not use a legacy 480/568-point viewport.")
        capture("Dashboard portrait")
        for tab in ["Alltag", "Therapie", "BeWo", "Verlauf"] {
            let button = app.tabBars.buttons[tab]
            XCTAssertTrue(button.waitForExistence(timeout: 5))
            button.tap()
            let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: button)
            XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 10), .completed)
            capture(tab)
        }
        app.tabBars.buttons["Heute"].tap()
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(viewport.waitForExistence(timeout: 5))
        let rotation = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            app.windows.firstMatch.frame.width > app.windows.firstMatch.frame.height
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [rotation], timeout: 10), .completed)
        let rotated = app.windows.firstMatch.frame
        XCTAssertTrue(waitForViewport(viewport, width: Int(rotated.width), height: Int(rotated.height)))
        capture("Dashboard landscape")
    }

    @MainActor
    func testOnboardingAndLargeText() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--large-text"]
        app.launch()
        let name = app.textFields["onboarding.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 15))
        let start = app.buttons["Therapiebegleiter starten"]
        XCTAssertFalse(start.isEnabled)
        name.tap()
        name.typeText("Robin")
        for _ in 0..<4 where !start.isHittable { app.swipeUp() }
        XCTAssertTrue(start.isEnabled)
        capture("Onboarding large text")
        start.tap()
        XCTAssertTrue(app.tabBars.buttons["Heute"].waitForExistence(timeout: 10))
        capture("Dashboard large text")
    }

    @MainActor
    func testCheckInTaskRemovalWithKeyboardAndMultipleRows() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--show-checkin-tasks"]
        app.launch()
        let count = app.staticTexts["checkin.tasks.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 15))
        let add = app.buttons["checkin.task.add"]
        let fields = app.textFields.matching(NSPredicate(format: "identifier BEGINSWITH %@", "checkin.task.title."))
        let removeButtons = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "checkin.task.remove."))
        func tapVisible(_ element: XCUIElement) {
            if !element.isHittable { for _ in 0..<4 { app.swipeDown() } }
            for _ in 0..<10 where !element.isHittable { app.swipeUp() }
            XCTAssertTrue(element.isHittable); element.tap()
        }
        tapVisible(add)
        let first = fields.firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5)); tapVisible(first); first.typeText("Aus Versehen")
        tapVisible(removeButtons.firstMatch)
        XCTAssertTrue(count.waitForExistence(timeout: 5)); XCTAssertEqual(count.label, "0 Aufgaben")
        tapVisible(add)
        let firstID = fields.firstMatch.identifier
        tapVisible(add)
        let twoTasks = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "2 Aufgaben"), object: count)
        XCTAssertEqual(XCTWaiter.wait(for: [twoTasks], timeout: 5), .completed)
        // Scroll views can omit off-screen accessibility fields; locate rows by identity.
        let second = fields.matching(NSPredicate(format: "identifier != %@", firstID)).firstMatch
        for _ in 0..<8 where !second.exists { app.swipeUp() }
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        let remainingID = second.identifier
        let firstRemovalID = firstID.replacingOccurrences(of: "checkin.task.title.", with: "checkin.task.remove.")
        tapVisible(app.buttons[firstRemovalID])
        XCTAssertEqual(fields.count, 1)
        XCTAssertEqual(fields.firstMatch.identifier, remainingID)
        tapVisible(fields.firstMatch); fields.firstMatch.typeText("Bleibt erhalten")
        tapVisible(removeButtons.firstMatch)
        XCTAssertEqual(count.label, "0 Aufgaben")
        tapVisible(add); tapVisible(removeButtons.firstMatch)
        XCTAssertEqual(count.label, "0 Aufgaben")
        capture("Check-in tasks removed safely")
        app.buttons["Schließen"].tap()
        XCTAssertTrue(app.tabBars.buttons["Heute"].waitForExistence(timeout: 5))
        let resume = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Morgen-Check-in fortsetzen")).firstMatch
        tapVisible(resume)
        XCTAssertTrue(count.waitForExistence(timeout: 5)); XCTAssertEqual(count.label, "0 Aufgaben")
    }

    @MainActor
    func testSavedCheckInOpensReadOnlyAndEditsExplicitly() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--show-saved-checkin"]
        app.launch()
        let edit = app.buttons["checkin.detail.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 15))
        XCTAssertEqual(app.textFields.count, 0, "Viewing a saved check-in must not open editable input fields.")
        XCTAssertEqual(app.sliders.count, 0)
        XCTAssertTrue(app.staticTexts["Mein gespeicherter Rückblick"].exists)
        capture("Saved check-in read-only overview")
        edit.tap()
        let text = app.textFields["Ein Gedanke zum Einstieg"]
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        text.tap(); text.typeText(" Ergänzt")
        let editedText = try XCTUnwrap(text.value as? String)
        XCTAssertNotEqual(editedText, "Mein gespeicherter Rückblick")
        XCTAssertTrue(editedText.contains("Ergänzt"))
        app.buttons["checkin.keyboard.done"].tap()
        let progress = app.staticTexts["checkin.step"]
        for next in 2...8 {
            app.buttons["Weiter"].tap()
            let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "\(next) / 8"), object: progress)
            XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 5), .completed)
        }
        XCTAssertTrue(app.buttons["Check-in speichern"].waitForExistence(timeout: 5))
        app.buttons["Check-in speichern"].tap()
        XCTAssertTrue(edit.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts[editedText].waitForExistence(timeout: 5), "The exact edited text must appear in the overview, regardless of caret position.")
        XCTAssertEqual(app.textFields.count, 0)
        capture("Updated saved check-in overview")
    }

    @MainActor
    func testNoteAttachmentsKeepParentOpenAndReopenReadOnly() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--show-note"]
        app.launch()
        let attach = app.buttons["note.attach.audio"]
        XCTAssertTrue(app.buttons["Speichern"].waitForExistence(timeout: 15))
        reveal(attach, in: app)
        for _ in 0..<3 {
            attach.tap()
            let close = app.buttons["audio.record.close"]
            XCTAssertTrue(close.waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["audio.record.toggle"].exists)
            close.tap()
            XCTAssertTrue(app.buttons["Speichern"].waitForExistence(timeout: 5), "Only the recorder closes; the unsaved parent note stays open.")
            reveal(attach, in: app)
        }
        for id in ["22222222-2222-2222-2222-222222222222", "33333333-3333-3333-3333-333333333333"] {
            let archive = app.buttons["note.attach.archive"]
            reveal(archive, in: app); archive.tap()
            let choose = app.buttons["note.archive.choose." + id]
            XCTAssertTrue(choose.waitForExistence(timeout: 5)); choose.tap()
            let open = app.buttons["note.attachment.open." + id]
            reveal(open, in: app); open.tap()
            let close = app.buttons["media.detail.close"]
            XCTAssertTrue(close.waitForExistence(timeout: 5))
            if id.hasPrefix("333") { XCTAssertTrue(app.buttons["media.audio.play"].waitForExistence(timeout: 5)) }
            capture("Note attachment " + id)
            close.tap()
            XCTAssertTrue(app.buttons["Speichern"].waitForExistence(timeout: 5))
            reveal(open, in: app)
            XCTAssertTrue(app.buttons["note.attachment.detach." + id].exists, "Opening must never activate the sibling detach action.")
        }
        app.buttons["Speichern"].tap()
        XCTAssertTrue(app.staticTexts["therapy.countdown"].waitForExistence(timeout: 10))
        capture("Updated home with therapy countdown")
        XCTAssertTrue(app.tabBars.buttons["Verlauf"].waitForExistence(timeout: 10)); app.tabBars.buttons["Verlauf"].tap()
        let overview = app.buttons["Übersicht öffnen"].firstMatch
        XCTAssertTrue(overview.waitForExistence(timeout: 5)); overview.tap()
        XCTAssertTrue(app.navigationBars["Deine Notiz"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields.count, 0, "Saved notes first open read-only.")
        for id in ["22222222-2222-2222-2222-222222222222", "33333333-3333-3333-3333-333333333333"] {
            let open = app.buttons["note.detail.attachment." + id]
            reveal(open, in: app); open.tap()
            XCTAssertTrue(app.buttons["media.detail.close"].waitForExistence(timeout: 5)); app.buttons["media.detail.close"].tap()
            XCTAssertTrue(app.navigationBars["Deine Notiz"].waitForExistence(timeout: 5), "Archive media closes back to the saved note.")
        }
        capture("Saved note with photo and playable audio")
    }

    @MainActor
    func testTherapyCancellationAndRestore() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--show-appointments"]
        app.launch()
        let cancel = app.buttons["therapy.cancel"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 15)); cancel.tap()
        XCTAssertTrue(app.navigationBars["Termin absagen"].waitForExistence(timeout: 5))
        app.buttons["Speichern"].tap()
        let restore = app.buttons["therapy.restore"].firstMatch
        XCTAssertTrue(restore.waitForExistence(timeout: 5))
        capture("Canceled weekly appointment")
        restore.tap()
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "therapy.restore").count, 0)
        capture("Restored weekly appointment")
    }

    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<7 { if element.exists && element.isHittable { return }; app.swipeUp() }
        XCTAssertTrue(element.exists && element.isHittable, "Expected action is reachable: " + element.identifier)
    }

    @MainActor
    func testGuidedTherapyAndDailyProgressWithoutModelControlFields() throws {
        for therapy in [true, false] {
            let app = XCUIApplication()
            app.launchArguments = ["--ui-testing", "--show-dashboard", "--buddy-network-fixture", "--buddy-guided-fixture", "--buddy-guide-missing-control-fixture"] + (therapy ? ["--buddy-therapy-fixture"] : [])
            app.launch()
            let input = app.textViews["ai.composer"].firstMatch
            XCTAssertTrue(input.waitForExistence(timeout: 25))
            XCTAssertTrue(app.buttons["ai.checkin.reply.0"].exists, "Answer buttons exist before the first model response")
            input.tap(); input.typeText("Mila und Geld beschäftigen mich."); app.buttons["ai.send"].tap()
            XCTAssertTrue(app.staticTexts["Check-in · 2 / 8"].waitForExistence(timeout: 10), "A thought must never get stuck waiting for missing model flags")
            func choose(_ index: Int, step: Int, question: String) {
                let button = app.buttons["ai.checkin.reply.\(index)"]
                let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND enabled == true"), object: button)
                XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 10), .completed)
                button.tap()
                XCTAssertTrue(app.staticTexts["Check-in · \(step) / 8"].waitForExistence(timeout: 10))
                XCTAssertTrue(app.staticTexts[question].firstMatch.waitForExistence(timeout: 10))
            }
            choose(1, step: 3, question: "Wie voll fühlt sich dein Gefühlsakku gerade an (0–100 %)?")
            if therapy {
                choose(1, step: 3, question: "Was lädt deinen Gefühlsakku auf und was kostet dich Energie?")
                choose(0, step: 4, question: "Wie stark ist dein Stress gerade (1–5)?")
                choose(1, step: 4, question: "Wie stark belasten dich Reize gerade (1–5)?")
                choose(1, step: 4, question: "Wie viele Stunden hast du zuletzt geschlafen? Du darfst auch überspringen.")
                choose(1, step: 5, question: "Was ist heute wichtig? Gab es einen kleinen Erfolg, wie zufrieden bist du (1–5) und was brauchst du jetzt?")
                choose(0, step: 6, question: "Welche nächsten Schritte sollen in die Übersicht – oder möchtest du keine Aufgabe?")
                choose(0, step: 7, question: "Welches Thema soll für deine nächste Therapie stehen – oder gibt es heute keines?")
                choose(0, step: 8, question: "Deine Übersicht ist bereit. Prüfe sie und bestätige dort das Speichern.")
                app.buttons["ai.checkin.pinned.overview"].tap()
                XCTAssertTrue(app.staticTexts["checkin.step"].waitForExistence(timeout: 10))
                XCTAssertEqual(app.staticTexts["checkin.step"].label, "8 / 8")
                app.buttons["Check-in speichern"].firstMatch.tap()
                XCTAssertTrue(input.waitForExistence(timeout: 10))
                XCTAssertFalse(app.buttons["ai.checkin.pinned.overview"].exists, "Only confirmed review completes the draft")
            } else {
                XCTAssertTrue(app.buttons["ai.checkin.reply.1"].isHittable, "Daily check-ins use the same working native answer controls")
            }
            capture(therapy ? "Therapie-Check-in vollständig bestätigt ohne KI-Steuerfelder" : "Tages-Check-in schreitet mit Antwortknöpfen fort")
            app.terminate()
        }
    }

    @MainActor
    func testTherapyAppointmentChildrenKeepParentOpen() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard"]
        app.launch()
        let manage = app.buttons["therapy.manage"]
        XCTAssertTrue(manage.waitForExistence(timeout: 20)); manage.tap()
        let parent = app.navigationBars["Deine Therapietermine"]
        XCTAssertTrue(parent.waitForExistence(timeout: 10))
        let rhythm = app.buttons["therapy.recurrence.edit"]
        rhythm.tap()
        XCTAssertTrue(app.navigationBars["Therapie-Rhythmus"].waitForExistence(timeout: 10))
        let addWeekly = app.buttons["Weiteren Wochentermin ergänzen"]
        reveal(addWeekly, in: app); addWeekly.tap()
        app.buttons["Speichern"].firstMatch.tap()
        XCTAssertTrue(parent.waitForExistence(timeout: 10), "Saving rhythm dismisses only the editor")
        XCTAssertTrue(app.staticTexts["2 Termine in jeder aktiven Woche"].waitForExistence(timeout: 5))
        app.buttons["therapy.extra.add"].tap()
        XCTAssertTrue(app.navigationBars["Zusatztermin"].waitForExistence(timeout: 10))
        let title = app.textFields["Bezeichnung"]
        title.tap(); title.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: (title.value as? String)?.count ?? 0) + "Mein Zusatztermin")
        app.buttons["Speichern"].firstMatch.tap()
        XCTAssertTrue(parent.waitForExistence(timeout: 10), "Saving an extra appointment preserves appointment management")
        let extra = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "therapy.extra.edit.")).firstMatch
        XCTAssertTrue(extra.waitForExistence(timeout: 5)); extra.tap()
        XCTAssertTrue(app.navigationBars["Zusatztermin"].waitForExistence(timeout: 10))
        app.buttons["Abbrechen"].firstMatch.tap()
        XCTAssertTrue(parent.waitForExistence(timeout: 10))
        let cancel = app.buttons["therapy.cancel"].firstMatch
        reveal(cancel, in: app); cancel.tap()
        XCTAssertTrue(app.navigationBars["Termin absagen"].waitForExistence(timeout: 10))
        app.buttons["Abbrechen"].firstMatch.tap()
        XCTAssertTrue(parent.waitForExistence(timeout: 10))
        cancel.tap()
        XCTAssertTrue(app.navigationBars["Termin absagen"].waitForExistence(timeout: 10))
        app.buttons["Speichern"].firstMatch.tap()
        XCTAssertTrue(parent.waitForExistence(timeout: 10))
        let restore = app.buttons["therapy.restore"].firstMatch
        reveal(restore, in: app); restore.tap()
        XCTAssertTrue(parent.exists)
        for _ in 0..<8 where !rhythm.isHittable { app.swipeDown() }
        rhythm.tap()
        XCTAssertTrue(app.navigationBars["Therapie-Rhythmus"].waitForExistence(timeout: 10))
        app.buttons["Abbrechen"].firstMatch.tap()
        XCTAssertTrue(parent.waitForExistence(timeout: 10), "Repeated nested navigation never returns to the home screen")
        capture("Rhythmus, Zusatztermin und Absage erhalten die Terminverwaltung")
        app.buttons["therapy.manage.close"].tap()
        XCTAssertTrue(manage.waitForExistence(timeout: 10))
    }

    private func waitForViewport(_ element: XCUIElement, width: Int, height: Int) -> Bool {
        let predicate = NSPredicate(format: "label == %@", "\(width)x\(height)")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: 5) == .completed
    }

    @MainActor
    func testTodayRoutineCompletionCancelAndConfirm() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--personalization-fixture"]
        app.launch()
        let complete = app.buttons["today.routine.complete"].firstMatch
        XCTAssertTrue(app.tabBars.buttons["Heute"].waitForExistence(timeout: 20))
        for _ in 0..<8 where !complete.isHittable { app.swipeUp() }
        XCTAssertTrue(complete.isHittable)
        complete.tap()
        XCTAssertTrue(app.alerts["Routine wirklich erledigt?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Abbrechen"].tap()
        XCTAssertTrue(complete.isHittable, "Cancel leaves the same occurrence open")
        complete.tap()
        XCTAssertTrue(app.alerts["Routine wirklich erledigt?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Ja, ich habe sie erledigt"].tap()
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: complete)], timeout: 10), .completed)
        capture("Routine direkt von Heute bestätigt")
    }

    @MainActor
    func testTodayCustomizationRoutineConfirmationAndArchiveFilters() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--personalization-fixture"]
        app.launch()
        let customize = app.buttons["today.customize"]
        XCTAssertTrue(app.tabBars.buttons["Heute"].waitForExistence(timeout: 20))
        for _ in 0..<8 where !customize.exists { app.swipeUp() }
        XCTAssertTrue(customize.waitForExistence(timeout: 10))
        customize.tap()
        XCTAssertTrue(app.navigationBars["Heute gestalten"].waitForExistence(timeout: 10))
        capture("Heute gestalten mit Kartenreihenfolge")
        app.buttons["Speichern"].tap()
        let complete = app.buttons["today.routine.complete"].firstMatch
        for _ in 0..<5 where !complete.isHittable { app.swipeUp() }
        XCTAssertTrue(complete.waitForExistence(timeout: 10))
        complete.tap()
        XCTAssertTrue(app.alerts["Routine wirklich erledigt?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Abbrechen"].tap()
        XCTAssertTrue(complete.exists, "Cancel must not record a completion")
        complete.tap()
        app.alerts.buttons["Ja, ich habe sie erledigt"].tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: complete)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 10), .completed, "Completed routine must leave the due list")
        capture("Heute nach bestätigter Routine")
        let undo = app.buttons["input.undo"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 5)); undo.tap()
        XCTAssertTrue(complete.waitForExistence(timeout: 10), "Undo restores the due routine")
        complete.tap(); app.alerts.buttons["Ja, ich habe sie erledigt"].tap()
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: complete)], timeout: 10), .completed)
        capture("Routine nach Rückgängig erneut bestätigt")
        app.tabBars.buttons["Verlauf"].tap()
        XCTAssertTrue(app.staticTexts["Deine Zeitreise"].waitForExistence(timeout: 10))
        capture("Archiv Timeline nach Tagen")
        app.buttons["Kalender öffnen"].tap()
        XCTAssertTrue(app.switches["Nur ausgewählten Tag anzeigen"].waitForExistence(timeout: 5))
        capture("Archiv mit Datumsauswahl")
        app.buttons["Kalender schließen"].tap()
        let entry = app.buttons["Heute festgehalten"].firstMatch
        for _ in 0..<4 where !entry.isHittable { app.swipeUp() }
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        entry.tap()
        XCTAssertTrue(app.buttons["Bearbeiten"].waitForExistence(timeout: 10))
        capture("Archiveintrag bleibt bearbeitbar")
    }

    @MainActor
    func testAIBuddyNativeActionsAndJournal() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--buddy-fixture"]
        app.launch()
        let action = app.buttons["ai.action.note"].firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 25))
        capture("KI-Begleiter mit sichtbarem Kontext und Aktionen")
        for _ in 0..<4 where !action.isHittable { app.swipeUp() }
        action.tap()
        XCTAssertTrue(app.navigationBars["KI-Vorschlag bearbeiten"].waitForExistence(timeout: 10))
        capture("Bearbeitbarer KI-Vorschlag")
        app.buttons["Speichern"].tap()
        XCTAssertTrue(app.buttons["ai.action.note"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["ai.action.note"].firstMatch.isEnabled, "Saved action cannot run twice")
        let summary = app.buttons["ai.save.summary"].firstMatch
        for _ in 0..<4 where !summary.isHittable { app.swipeUp() }
        summary.tap()
        XCTAssertFalse(app.buttons["ai.save.summary"].firstMatch.isEnabled)
        capture("KI-Rückblick im Tagebuch gespeichert")
    }

    @MainActor
    func testChatSendWithKeyboardNewChatAndReopen() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--buddy-network-fixture"]
        app.launch()
        XCTAssertTrue(app.buttons["ai.new.chat"].waitForExistence(timeout: 25))
        app.buttons["ai.new.chat"].tap()
        let input = app.textViews["ai.composer"].firstMatch
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        input.tap(); input.typeText("Meine Schwester hilft mir heute.")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        XCTAssertEqual(input.value as? String, "Meine Schwester hilft mir heute.")
        capture("Chat-Nachricht mit geöffneter Tastatur")
        app.buttons["ai.send"].tap()
        XCTAssertEqual(input.value as? String, "", "Accepted message clears the composer immediately")
        XCTAssertFalse(app.buttons["ai.send"].isEnabled, "The same input cannot be sent twice")
        XCTAssertTrue(app.staticTexts["Deine Nachricht ist angekommen. Möchtest du sie im Tagebuch festhalten?"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["ai.send"].exists, "Fixed composer survives response")
        input.tap(); input.typeText("Ein zweiter Gedanke.")
        XCTAssertEqual(input.value as? String, "Ein zweiter Gedanke.")
        app.buttons["ai.send"].tap()
        XCTAssertTrue(app.staticTexts["Ein zweiter Gedanke."].waitForExistence(timeout: 10))
        capture("Chatblasen nach zwei echten Sendevorgängen")
        app.buttons["ai.chat.close"].tap()
        XCTAssertTrue(app.buttons["ai.new.chat"].waitForExistence(timeout: 10))
        app.buttons["ai.new.chat"].tap()
        XCTAssertFalse(app.staticTexts["Ein zweiter Gedanke."].exists, "New chat does not leak previous history")
        app.buttons["ai.chat.close"].tap()
        let saved = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'ai.chat.'")).allElementsBoundByIndex
        XCTAssertEqual(saved.count, 1, "An untouched new chat is removed")
        saved.first!.tap()
        XCTAssertTrue(app.staticTexts["Ein zweiter Gedanke."].waitForExistence(timeout: 10), "Reopening preserves the whole conversation")
        app.buttons["ai.chat.menu"].tap()
        app.buttons["ai.chat.journal"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Eintrag prüfen"].waitForExistence(timeout: 10))
        app.buttons["Speichern"].firstMatch.tap()
        XCTAssertTrue(app.textViews["ai.composer"].waitForExistence(timeout: 10))
        capture("Wieder geöffnetes Gespräch im Tagebuch gespeichert")
    }

    @MainActor
    func testGuidedAIKeepsDraftWhenSwitchingToNormal() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--buddy-network-fixture", "--buddy-guided-fixture"]
        app.launch()
        let input = app.textViews["ai.composer"].firstMatch
        XCTAssertTrue(input.waitForExistence(timeout: 25))
        input.tap(); input.typeText("Meine Schwester gibt mir Sicherheit.")
        app.buttons["ai.send"].tap()
        XCTAssertTrue(app.staticTexts["Check-in · 2 / 8"].waitForExistence(timeout: 10))
        capture("KI-geführter Check-in mit gespeichertem Entwurf")
        let manual = app.buttons["ai.checkin.manual"]
        for _ in 0..<5 where !manual.isHittable { app.swipeDown() }
        manual.tap()
        XCTAssertTrue(app.staticTexts["checkin.step"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["checkin.step"].label, "2 / 8")
        app.buttons["Zurück"].tap()
        let summary = app.textFields["Ein Gedanke zum Einstieg"].firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: 10))
        XCTAssertEqual(summary.value as? String, "Meine Schwester gibt mir Sicherheit.")
        capture("Normaler Check-in behält die KI-Antwort")
        app.buttons["checkin.close"].tap()
        XCTAssertTrue(app.alerts["Bearbeitung beenden?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Als Entwurf speichern"].tap()
        XCTAssertTrue(app.textViews["ai.composer"].waitForExistence(timeout: 10), "Closing child editor keeps its parent chat open")
        app.buttons["ai.chat.menu"].tap()
        XCTAssertTrue(app.buttons["ai.chat.settings"].waitForExistence(timeout: 5))
        app.buttons["ai.chat.settings"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["KI-Begleiter"].waitForExistence(timeout: 10))
        app.buttons["Fertig"].firstMatch.tap()
        XCTAssertTrue(app.textViews["ai.composer"].waitForExistence(timeout: 10), "Closing nested settings never dismisses parent chat")
        input.tap(); input.typeText("Bitte den Check-in speichern.")
        app.buttons["ai.send"].tap()
        XCTAssertTrue(app.staticTexts["Check-in · 8 / 8"].waitForExistence(timeout: 10), "Save intent goes directly to review, without skipping remaining questions")
        let overview = app.buttons["ai.checkin.pinned.overview"].firstMatch
        XCTAssertTrue(overview.isHittable, "Progress and review stay pinned above long chat")
        overview.tap()
        XCTAssertTrue(app.staticTexts["checkin.step"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["checkin.step"].label, "8 / 8")
        app.buttons["Check-in speichern"].firstMatch.tap()
        XCTAssertTrue(app.textViews["ai.composer"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["ai.checkin.pinned.overview"].exists, "Confirmed check-in leaves draft mode")
    }

    @MainActor
    func testFeatureTimelineAndLocationFilters() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--feature-ui-fixture"]
        app.launch()
        let timeline = app.buttons["To-do-Timeline"].firstMatch
        XCTAssertTrue(timeline.waitForExistence(timeout: 25)); timeline.tap()
        XCTAssertTrue(app.navigationBars["To-do-Timeline"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Zweiter Wochen-Schritt"].waitForExistence(timeout: 10))
        app.segmentedControls.buttons["Therapie"].tap()
        XCTAssertTrue(app.staticTexts["Meine nächste Therapiefrage"].waitForExistence(timeout: 5))
        capture("Gemeinsame Timeline mit Therapieanker")
        app.navigationBars.buttons.firstMatch.tap()
        let map = app.buttons["Meine Eintragskarte"].firstMatch
        XCTAssertTrue(map.waitForExistence(timeout: 10)); map.tap()
        XCTAssertTrue(app.navigationBars["Meine Eintragskarte"].waitForExistence(timeout: 10))
        app.segmentedControls.buttons["Alle"].tap()
        XCTAssertTrue(app.staticTexts["1 von 1 Einträgen auf der Karte"].waitForExistence(timeout: 10))
        capture("Eintragskarte mit Filter und ohne erfundene Altstandorte")
    }
    @MainActor
    func testReplayableChatAudioAndAttachmentWarning() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-dashboard", "--feature-ui-fixture", "--buddy-network-fixture"]
        app.launch()
        let savedChat = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "ai.chat.")).firstMatch
        XCTAssertTrue(savedChat.waitForExistence(timeout: 25)); savedChat.tap()
        capture("Geöffnetes Gespräch mit gesicherter Sprachnachricht")
        XCTAssertTrue(app.textViews["ai.composer"].firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(app.staticTexts["Meine Audio bleibt abspielbar."].firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        let play = app.buttons["Audio abspielen"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 10), app.debugDescription); play.tap()
        XCTAssertTrue(app.buttons["Audio pausieren"].firstMatch.waitForExistence(timeout: 3))
        app.buttons["Audio pausieren"].firstMatch.tap()
        XCTAssertTrue(app.sliders["Audioposition"].firstMatch.exists)
        let add = app.buttons["Datei oder Bild anhängen"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5)); add.tap()
        app.buttons["Textdatei / PDF"].tap()
        XCTAssertTrue(app.alerts["Datei für die KI vorbereiten?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Abbrechen"].tap()
        XCTAssertTrue(app.textViews["ai.composer"].firstMatch.exists)
        capture("Dauerhafte Chat-Audio und rechter Mikrofonbereich")
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
