## Update 10000.1.0 · Sanfterer App-Start

- Das Kompass-Logo geht ohne Positionssprung vom iOS-Startbild in eine kurze Animation über; ein sanfter Farbring blendet zur bereits aufgebauten App über.
- Bei „Bewegung reduzieren“, bei Wecker-Aktionen und bei direkten App-Links wird die Animation übersprungen.
- Keine Änderung an gespeicherten Daten, Backups oder der App-ID.

## Update 10000.0.0 · Kompass 10

- Alltag: Tagesüberblick mit nächstem Eintrag, Filter für Aufgaben, Termine und Wecker, direkte Datumsauswahl und aufgeräumte Wochenvorschau.
- Wecker: nächste Weckzeit als eigener Bereich, aktive und ausgeschaltete Wecker getrennt, einmaliges Aussetzen mit Bestätigung und zuletzt bestätigte Aufgaben zuerst.
- Keine Änderung am Datenschema, der App-ID oder dem Backupformat.

## Update 7100.0.0 · Kompass 7, vollendet

- Therapie-Tab als ruhige Listen (Stunde, Gesprächsliste, Therapieraum, Rund um die Therapie); laufende Stunde ohne Vorlagen-Ballast, frühere Stunden auf eigener Seite.
- Ablaufende Ruhe plant Erinnerungen und Wecker sofort neu; weniger Neuzeichnen im Leerlauf; Karte direkt im Verlauf. Details in `UPDATE-7100.md`.

## Update 7000.0.0 · Kompass 7

- Ruhigere Heute-Seite (Als Nächstes, Wochenaufgaben mit direktem Hinzufügen, Routinen, Schnell festhalten), klareres Liquid Glass mit deckenden Flächen, kompaktes BeWo, Ort-Anzeige im Verlauf.
- Therapiestunde: Schritte mit Bestätigung überspringen, direkt springen oder schon beim Start auslassen.
- Fixes: App nach einem Wecker sofort bereit; Pause stoppt alle Wecker der Stunde; gleichzeitige Wecker klingeln nur einmal. Details in `UPDATE-7000.md`.

## Update 6100.0.0 · Das große KI-Update

- Neue KI-Aktionen für Betreutes Wohnen (Termine, Themen, Absprachen, Ziele, Zusammenfassungen) und Ruhe; automatische Terminerkennung.
- Interaktive Aktionskarten mit „Übernehmen“ und „Alle übernehmen“; KI-Kurzwege auf Heute, in Therapie, BeWo, Mitteilungen & Wecker und Suche.
- Lokale Terminerkennung in „Schnell festhalten“ auch ohne KI; sparsamer Kontext und Prompt-Caching. Details in `UPDATE-6100.md`.

## Update 6000.0.0 · Kompass 6

- Therapie heißt jetzt **Kompass** (Bundle-ID und Datenordner unverändert). Tabs: Heute, Therapie, BeWo, Verlauf und Suche; Alltag liegt auf Heute.
- **Mitteilungen & Wecker**: Ruhe (z. B. 24 Stunden) mit vorzeitigem Ende, Bereiche und einzelne Erinnerungen stummschalten, tägliche Ruhezeiten, Übersicht aller kommenden Mitteilungen und AlarmKit-Wecker.
- **Betreutes Wohnen**: Termine (auch regelmäßig), Gesprächsthemen, Gesprächsbegleitung, Absprachen, Ziele, Erinnerungen.
- **Sanftes Glas** als ruhiger Standard; Deckkraft, Tönung und Hintergrund einstellbar. „Schnell festhalten“ auf Heute.
- Fixes: aktueller Stand sofort nach Wecker-Stopp; keine überlappenden Symbole in der Live-Aktivität.
- Daten: Schema 19 mit additiven Defaults, einmalige Kopie `therapy-data.pre-6000.json`. Details in `UPDATE-6000.md`.

## Update 5000.0.0 · Therapie 5

- Neue Struktur: Heute, Therapie, Alltag, Verlauf und der native Such-Tab mit einem Verzeichnis aller Funktionen; Profil über den Avatar oben rechts. Mehr Symbole, durchgehend Liquid Glass.
- Dynamic Island: Live-Aktivität startet synchron, wird beim Verlassen der App aktualisiert, nie bei noch nicht geladenen Daten beendet und zeichnet Abschnittswechsel und Ende über Stale-Zeitpunkte und eine Hintergrundaktualisierung auch ohne geöffnete App neu. Mini-Leiste über der Tableiste während der Stunde.
- KI: Lagebild in jeder Anfrage, klarere Denkweise, einstellbare Denktiefe (Standard „Ausgewogen“).
- Daten: Schema 18 bleibt, ein additives Feld `aiSettings.thinking`; einmalige Kopie `therapy-data.pre-5000.json`. Details in `UPDATE-5000.md`.

## Update 3010.0.0 · Interaktiver Begleiter

- Nachrichten werden unmittelbar nach lokalem Speichern aus dem Editor entfernt. Ein synchroner Sendezustand verhindert doppelte Taps. Fehlgeschlagene Antworten können ohne erneute Nutzernachricht wiederholt werden. Native Tipp-Punkte ersetzen die Lade-Karte.
- Ein Präsentationszustand pro Ebene hält untergeordnete Check-ins, Einstellungen und Aktionsvorschauen stabil. Der Check-in-Einstieg wechselt seinen Modus nicht während einer laufenden Präsentation.
- KI-Aktionen: vorhandene Check-ins passend zum Zeitfenster öffnen/fortsetzen, Akku-Punkte, Aufgaben und Erinnerungen, endliche wöchentliche Aufgabenserien (bis 52), Routineintervalle/Ende, konkrete Änderungen/Löschungen an Aufgaben und Routinen sowie eine Liste unterstützter Einstellungen. Immer Vorschau und ausdrückliche Bestätigung; geänderte Vorschauziele werden erneut geprüft. Bei Routinen mit mehreren Uhrzeiten werden Zeitänderungen über den Routine-Editor vorgenommen.
- Check-in-Rückfragen können beim aktuellen Schritt bleiben. Kontext enthält vorhandene Fenster/Abschlüsse, erinnerte Aktionen, Aufgabenzeiten, Routine- und Einstellungswerte. Modellwahl bleibt unverändert.
- Leere neue Chats verschwinden beim Verlassen. Ungesendeter Text und bearbeitete Notizen, Aufgaben, Routinen, Themen, Ziele, Ordner, Medienmetadaten, Stimmung/Schlagwörter, Energie-Checks und Rückblicke können ausdrücklich als Entwurf gespeichert werden. Entwürfe im Profil; Schema 12 mit Defaults für ältere Daten, vollständig in verschlüsselten und lesbaren Backups. Lesbare Entwurfstexte enthalten ihren Inhalt statt nur Base64.
- Die Rückgängig-Schaltfläche verschwindet zehn Sekunden nach der letzten Änderung; die lokale Wiederherstellung hält gelöschte Anhänge weiterhin bis zu zehn Minuten zurück.
- Optionaler Wochenrückblick einmal pro Kalenderwoche beim Öffnen der App, mit klarer Freigabe für API-Kosten. Maximal ein automatischer Versuch pro Tag; kein garantierter Hintergrundzeitpunkt.
- Schneller Standardbuild: native iPhone-Kompilierung und Bundle-Prüfung sowie einmal kompilierte Modelle mit vier Kernprüfungen (Migration, AI/Idempotenz, verschlüsselte und lesbare Backups). PDFs und vollständige UI-/Domain-Regressionssammlung sind optional per workflow_dispatch. Für dieses Update zwei gezielte native Smoke-Tests für echtes Senden und verschachtelte Menüs.

## Update 3009.0.0 · KI im Alltag

- Getrennte lokale Chats: neu beginnen, öffnen, löschen und ganze Gespräche im Tagebuch speichern. Bisheriger Verlauf wird in einen Chat übernommen; Schema 11 und vollständige verschlüsselte/lesbare Backups.
- Check-ins optional standardmäßig KI-geführt: die acht bestehenden Fragebereiche, strukturierte Entwürfe, persönliche Formulierungen, jederzeit normal fortsetzen und erst nach Prüfung abschließen. Aufgaben entstehen ausschließlich beim bestätigten Abschluss.
- KI-Zugänge direkt in Heute und Profil statt eines sechsten Tabs mit iOS-Mehr-Menü. Moderne Chatblasen und eine feste Nachrichtenleiste mit direkt übernommener Texteingabe über der Tastatur; Rückgängig ist im Chat über die Werkzeugleiste erreichbar, ohne das Eingabefeld zu überlagern. Eingabe bleibt bei Fehlern erhalten. Kontext aus der Nachricht oder 1–90 Tage per Slider, sichtbare Datenbegrenzung, getrennte Chat-Historien.
- KI direkt in Heute, Check-ins, Notizeditor und Therapiebegleitung. Notizvorschläge werden in den bearbeitbaren Entwurf übernommen.
- Gemeinsame Hashtags für Notizen, Materialien und Check-ins; anklickbare Archivübersicht, bekannte Namen im KI-Kontext.
- Widgets redigieren einzelne persönliche Inhalte statt der gesamten Ansicht. Fehlender gemeinsamer Zugriff zeigt einen konkreten Einrichtungshinweis. Der Widget-Zugriff benötigt weiterhin korrekt signierte App-Group-Entitlements; manuelle Konfiguration bleibt verfügbar.

## Update 3008.0.0 · Dein Begleiter, deine Gedanken

- Vier Standard-Tagesfenster: morgens, mittags, abends und nachts. Eigene Fenster und zusätzliche Einträge sind konfigurierbar. Bereits vorhandene Entwürfe/Einträge werden wieder geöffnet. Eine zentrale Speicherprüfung verhindert doppelte Einträge; alte Duplikate bleiben bearbeitbar.
- Bis zu 20 gespeicherte Änderungen zehn Minuten lang rückgängig machen, solange die App geöffnet bleibt. Lokale Anhänge werden erst nach Ablauf dieser Frist entfernt. Import, Wiederherstellung und vollständiges Zurücksetzen beginnen einen neuen Verlauf.
- Heute-Routinen bestätigen zuverlässig mit eigenständigem Bestätigungszustand und Erfolgskonfetti; reduzierte Bewegung und Konfetti-Einstellungen werden berücksichtigt.
- Offene Gesprächspunkte aus Check-ins, Wochenrückblicken und aktuellen Themen erscheinen mit Datum am Therapietag und im Stundenmodus. Besprochene Punkte werden markiert, ihre Originaleinträge bleiben erhalten.
- Flexible Therapie: alle N Tage, Wochen oder Monate, weitere Wochentermine und einzelne Zusatztermine. Der bisherige Wochenplan bleibt bei der Migration unverändert. Neue Absagen betreffen einen genauen Termin; ältere Absagen bleiben Tagesabsagen. Kalender, Wecker und Widgets verwenden denselben Datumsresolver.
- AlarmKit-Aktualisierungen laufen seriell und lassen bereits klingelnde Wecker aktiv. Nur ausdrückliche Erledigung/Deaktivierung oder Entfernen bereinigt deren Routinen. Echte Routine-Titel sind im Wecker voreingestellt; neutrale Titel bleiben wählbar.
- Widgets sind über „Widget bearbeiten“ konfigurierbar: App-Daten, Titel-Filter oder ein klar gekennzeichneter manueller Termin/Hinweis. Der Einrichtungslink öffnet eine Hilfsansicht mit Aktualisierung und Status. Automatische Daten benötigen die App-Gruppe `group.eu.rjuhas.therapie` beim Signieren sowohl in App als auch Erweiterung. Ein Sideload-Signer kann diese Berechtigung entfernen; eine Widget-Einstellung kann sie nicht ersetzen.
- Optionaler KI-Tab: persönliche OpenAI-API, GPT-5.6 Luna als Standard, GPT-6 Luna als günstigere Auswahl, weitere kompatible Modelle. Schlüssel ausschließlich im lokalen iPhone-Schlüsselbund, niemals in Exporten. Keine API-Aufrufe im Hintergrund.
- Interaktiver Chat mit sichtbarem Zeitraum, begrenztem Kontext, Tages-/Wochenrückblicken, sauberer Darstellung, nativen Vorschlägen und Tagebuchspeicherung. Strukturierte Aktionen werden geprüft, vor dem Speichern bearbeitet und gegen Doppelausführung geschützt. Ein begrenzter Wiederholungsversuch und sichere manuelle Schaltflächen dienen als Fallback.
- Eigene Gedanken einsprechen: Aufnahme bis zwei Minuten, ausdrücklicher Upload an das ausgewählte Transkriptionsmodell, erkannter Text vor Chatversand bearbeitbar. Fotoanalyse nur optional nach zusätzlicher Bestätigung, verkleinert und ohne automatische Archiv-Uploads.
- Neue Einstellungen, Gesprächsmarkierungen und Chat-/Tagebuchdaten sind Bestandteil des vollständigen verschlüsselten Backups, lesbaren ZIPs und der Textdateien. Schema 1–9 bleibt importierbar; neue Daten verwenden Schema 10. Die kryptografische Container-Version bleibt unverändert.

### Rückkehrpunkt

Vor diesem Update: `9c9aa3d1961366fa48651f488324707d801bc581`, Branch `backup/v3007.0.0-before-ai-2026-10-01`. Source-ZIP: `Therapie-v3007.0.0-vor-KI-source.zip`. Ein Code-Rollback auf 3007 benötigt auch ein vor dem Update erstelltes Datenbackup: ältere Apps dürfen Schema 10 nicht überschreiben.

### Prüfung und Installation

GitHub Actions prüft Migrationen, verschlüsselte/lesbare Backups, Datums- und Alarmregeln, Offline-OpenAI-Verträge und Aktionen, kompiliert App/Widget-Erweiterung und validiert die IPA. Fokussierte iPhone-Simulatortests prüfen Check-ins, Anhänge, Termine, Heute-Routinen mit Rückgängig sowie KI-Vorschläge und Tagebuchspeicherung.

Die IPA ist unsigned und muss für das eigene iPhone passend signiert werden. AlarmKit-Klingeln, Mikrofon, echte Widgets/App-Gruppen und OpenAI-Modellzugriff müssen zusätzlich auf dem installierten iPhone geprüft werden. Offline-API-Tests verwenden ausschließlich künstliche Daten und einen Mock-Transport; sie verursachen keine API-Kosten.

Offizielle API-Referenzen: [GPT-5.6 Luna](https://developers.openai.com/api/docs/models/gpt-5.6-luna), [GPT-6 Luna](https://developers.openai.com/api/docs/models/gpt-6-luna), [Structured Outputs](https://developers.openai.com/api/docs/guides/structured-outputs), [Transkription](https://developers.openai.com/api/docs/guides/speech-to-text), [Preise](https://developers.openai.com/api/docs/pricing).

## Update 3007.0.0 · Dein Heute, deine Timeline

- **Archiv-Timeline:** alle Einträge einschließlich Routinenprotokollen, gruppiert nach Tag, ISO-Woche, Monat oder Jahr. Neueste/älteste zuerst, Kalender mit Tagesauswahl, inklusive Datumsbereich, Inhaltstyp, Themen-/Ordnerfilter und Suche einschließlich Medientags. Vorhandene Detailansichten und Bearbeitungen bleiben verfügbar.
- **Heute gestalten:** 15 Karten in eigener Reihenfolge, ausblenden, oben anpinnen, kompakte Abstände; Termin und Check-ins stehen standardmäßig zuerst. Archiveinträge per Stecknadel auf Heute anpinnen. Routinen direkt nach ausdrücklicher Bestätigung erledigen; verschobene Erinnerungen werden angezeigt.
- **Fünf WidgetKit-Widgets:** Heute, nächster Termin, Routinen, Aufgaben-Erinnerungen und laufende Therapiestunde, jeweils klein/mittel und rechteckig auf dem Sperrbildschirm. Die bestehende Live-Aktivität bleibt erhalten. Kalender-Absagen, Urlaub, erledigte Routinen, Ablaufzeiten und Timerabschnitte werden berücksichtigt. Widget-Tipps öffnen die passende App-Ansicht.
- **Privatsphäre:** Widget-Cache enthält keine Notiztexte, Check-in-Antworten oder Dateipfade; neutrale Titel sind Standard. Titel sind in Profil → Heute & iPhone-Widgets separat aktivierbar. Sensible Widget-Ansichten sind mit `privacySensitive()` markiert.
- **Eigene Themen:** bereits unter Therapie → Themen anlegbar; Themen können eigene Namen und Beschreibungen erhalten, eine Neuanlage bestehender Daten ist unnötig.
- **Daten & Backups:** Schema 9 importiert alle bisherigen Schemas 1–8. Layout, Pins, Archivdarstellung und Widget-Einstellungen befinden sich im vollständigen Codable-Snapshot, in verschlüsselten `.therapiebackup`-Sicherungen, lesbarem ZIP und Dateien-Spiegel. Vor Migration wird `therapy-data.pre-3007.json` erhalten. App-ID und Speicherort bleiben erhalten.
- **Rückkehr:** unveränderter Quellstand `a7d0e1be3ec9e53400f9e65905ba7297b0a8d616` im Branch `backup/v3006.1.0-before-timeline-2026-10-01`. Vor einer Rückkehr auch die aktuelle Datensicherung extern sichern: die frühere App unterstützt Schema 9 nicht.
- **Prüfungen:** CI führt alte Modell-, Backup-, ZIP-, Termin-/Alarm- und Live-Activity-Prüfungen sowie neue Einstellungen-/Archiv-/DST-/Widget-Datenschutzprüfungen aus, baut das reale iPhone-Bundle und erstellt IPA + Quellcode-ZIP. Simulator-Tests prüfen Gestaltung, Routinebestätigung und Kalenderansicht; nicht verfügbare Simulatoren werden ausdrücklich dokumentiert.

### Signierung der Widgets

Die Actions-IPA ist wie bisher **unsigniert**. Für aktuelle Widgets müssen App und eingebettete Erweiterung mit der gemeinsamen App-Gruppe `group.eu.rjuhas.therapie` signiert werden. Beide Entitlements-Dateien und XcodeGen-Einstellungen sind enthalten. Das Apple-Provisioning muss diese App-Gruppe erlauben; ein Sideload-Signierer, der Erweiterungen entfernt oder App-Gruppen streicht, kann die Widgets nicht synchronisieren. Die App meldet den tatsächlichen Freigabestatus unter Profil. Ohne gemeinsame Gruppe zeigen Widgets „App einmal öffnen“, statt Zugriff auf Daten vorzutäuschen.

Widgets werden von iOS nach Zeitplan/Budget aktualisiert. Änderungen lösen einen Reload aus; eine garantierte sofortige Hintergrund-Aktualisierung ist nicht möglich. Die bestehende Live-Aktivität ist für die sekundengenaue laufende Stunde weiterhin die primäre Anzeige. Gerätesignierung und tatsächliche Anzeige auf einem physischen iPhone müssen dort geprüft werden.

Apple-Dokumentation: [Widget-Erweiterungen](https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension), [TimelineProvider](https://developer.apple.com/documentation/widgetkit/timelineprovider).

## Update 3006.1.0

- Notizanhänge öffnen über einen stabilen Editor statt über wiederverwendete Formularzeilen. Die neue Notiz behält ihre Identität bei Fensterwechseln. Audio, Archiv-Auswahl und Medienvorschau schließen jeweils nur ihr eigenes Fenster. Explizite Button-Stile verhindern, dass ein Formular beim Öffnen gleichzeitig den benachbarten Lösen-Button ausführt.
- Gespeicherte Notizen öffnen als Übersicht mit ausdrücklichem Bearbeiten. Fotos, Dokumente und Sprachnachrichten öffnen aus Notizen, Materialien und Archiv; Audio hat einen Player mit Pause und Positionsregler. Fehlende Dateien behalten ihre Informationen.
- Live-Aktivitäten zeigen neben der gesamten Restzeit auch die Restzeit des aktuellen benannten Abschnitts. Der benannte Zeitplan zeigt für jeden Abschnitt einen eigenen System-Countdown und das geplante Ende, sodass die Zeiten auch bei veraltetem App-Zustand ablesbar bleiben. Abschnittswecker und Endwecker sind separat optional; Pausieren, Fortsetzen und Beenden aktualisieren ihre AlarmKit-Planung unabhängig von Mitteilungen.
- Die Startseite bündelt den Termin-Countdown in Tagen, Stunden und Minuten, Aufgaben, Check-ins, Routinen, Entwürfe, Notizen und Medien.
- Einzelne Therapietermine lassen sich mit Grund und Hinweis absagen und wiederherstellen. Therapiepausen haben ein einstellbares Anfangs- und Enddatum einschließlich des letzten Tages und können vorzeitig beendet werden. Absagen und Pausen bleiben in Sicherungen erhalten.
- Therapie-Wecker berücksichtigen diese Ausnahmen und ersetzen alte unendliche Wiederholungen. Ein begrenzter Alarmvorrat wird beim Öffnen und Ändern erneuert; Freigabe- und Kapazitätsstatus bleiben sichtbar. Bereits verbundene iPhone-Kalender erhalten 26 tatsächliche kommende Termine und werden nach Änderungen und beim Öffnen erneuert.
- Bestehendes Schema 8 und Bundle-ID bleiben kompatibel. Gerätekennungen werden nicht in portable Sicherungen übernommen. Quellsicherung: `backup/before-3006-1-0-2026-10-01`.

Alarmzustellung, echte Mikrofonaufnahme, Kalenderanbieter und Live-Aktivitäten müssen zusätzlich auf dem iPhone geprüft werden. Native UI-Regressionen prüfen das Öffnen, Schließen, Anhängen und Wiederöffnen einer Notiz sowie Absagen und Wiederherstellen.

## Update 3006.0.1

- Abgeschlossene geführte Check-ins öffnen zuerst eine lesbare Übersicht mit getrennten Bereichen für Werte, Rückblick, Akku-Punkte, Aufgaben und Anhänge. Bearbeiten ist eine ausdrückliche Aktion; Entwürfe werden direkt fortgesetzt.
- Auch gespeicherte Stimmungs-Check-ins öffnen aus Verlauf und Archiv zunächst ihre Übersicht. Die Übersicht liest aktuelle Daten, sodass gespeicherte Änderungen sofort sichtbar werden.
- Live-Aktivitäten zeigen standardmäßig die tatsächlichen Abschnittsnamen. Die Einstellung für neutrale Namen bleibt verfügbar und wird vollständig gesichert.
- Sperrbildschirm und erweiterte Dynamic Island zeigen alle bis zu zwölf Phasen mit Zeitfenstern und zeitgesteuertem Fortschritt. Die offene App aktualisiert die hervorgehobene Phase an ihren Grenzen. Bei veraltetem Systemzustand erscheint der benannte Zeitplan statt eines irreführenden „Jetzt“-Labels. Hintergrundwechsel werden von iOS gesteuert und brauchen einen Gerätetest.
- Bestehende Daten und Bundle-ID bleiben erhalten; Sicherungsbranch: `backup/before-3006-0-1-2026-10-01`.

## Update 3006.0.0

- Insights bündelt Diagramme, persönliche Stimmungsvergleiche, Trends, Akku-Stichwörter und den Einstieg zum Wochenbericht. Das Stimmungsbarometer lässt sich von 0 bis 100 einstellen; frühere Werte bleiben erhalten.
- Morgen (5–11), Mittag (11–14), Nachmittag (14–18) und Abend (18–23) sind standardmäßig aktiv. Nacht (23–5) ist optional. Zeitfenster und eigene Check-ins sind einstellbar. Neue Tages-Check-ins sind außerhalb ihrer Fenster gesperrt; bestehende Entwürfe bleiben bearbeitbar.
- Geführte Check-ins unterstützen einzelne Akku-Stichwörter mit optionalem Satz und Wirkung. Beim Abschließen werden ihre Statistikdaten zusammen mit dem Check-in gespeichert; wiederholtes Speichern dupliziert sie nicht.
- Notizen haben einen größeren Editor, Listenhilfen, Fotos, Sprachaufnahmen und Archivanhänge. Lösen oder Löschen einer Notiz lässt Dateien im Archiv erhalten. Das Archiv nutzt denselben sicheren Notizeditor.
- Wochenberichte sind echte A4-PDFs mit maximal 1–3 Seiten, gewählten Bereichen und bis zu drei bewusst ausgewählten Bildern. Standard ist die letzte Kalenderwoche. Vorschau, Drucken und PDF-Teilen sind integriert. Kürzungen und nicht abgedruckte Einträge werden ausgewiesen; Aufgaben und Ziele zeigen den heutigen Stand.
- AlarmKit ist optional auch für Tages-Check-ins, Aufgaben, Wochenenergie, die wöchentliche Stimmungserinnerung und Therapietimer verfügbar. Öffnen und Änderungen aktualisieren den begrenzten Vorrat unabhängig von der Mitteilungsfreigabe. Erledigte/entfernte Erinnerungen werden bereinigt. Geräte-Alarmkennungen bleiben lokal.
- Profilname und Tageszeit bestimmen die Begrüßung; die Animation berücksichtigt reduzierte Bewegung. Bestehende Verlaufs-, Therapie-, Backup- und Archivfunktionen bleiben erreichbar.
- Schema 8 importiert frühere Daten mit optionalen Ergänzungen. Vor dem Upgrade wird `therapy-data.pre-3006.json` angelegt. Der vorherige Quellstand liegt im Git-Branch `backup/before-3006-2026-10-01`.

CI prüft Migration, vollständige verschlüsselte Sicherungen, lesbaren ZIP-Export, Erinnerungsplanung, Tagesfenster und den tatsächlichen PDF-Renderer. Der iPhone-Build und sein Bundle werden validiert. Alarmzustellung, Mikrofon und Drucker benötigen einen Test auf dem iPhone; ein erfolgreicher Build ersetzt ihn nicht.

# Therapie – Autismus-Therapiebegleiter für iPhone

Eine private, lokal-first iOS-App zur Organisation von Therapieterminen, Wochenaufgaben, Notizen, Fotos, Sprachaufnahmen, Rückblicken und Erinnerungen.

## Schwerpunkte
- SwiftUI + Liquid Glass (iOS 26+)
- AlarmKit für prominente Therapie- und Aufgabenalarme
- EventKit für iPhone-Kalender-Synchronisierung
- Fotos, Dokumente und Sprachaufnahmen lokal in der App
- Optionales Backup in einen selbst gewählten iCloud-Drive-Ordner
- Wochenaufgaben, Energie-Check-ins, Timeline und Kalender
- Standort-Metadaten nur nach ausdrücklicher Berechtigung
- Sicherheitsabfrage vor vollständigem Löschen aller Daten

## Datenschutz
Therapiedaten bleiben standardmäßig auf dem Gerät. Kalender-, Standort- und Alarmzugriff werden nur nach Systemfreigabe verwendet. iCloud-Drive-Backups werden nur in einen vom Benutzer ausgewählten Ordner geschrieben.

## Build
GitHub Actions erzeugt eine unsignierte IPA, die anschließend mit einem eigenen Sideloading-/Signing-Werkzeug signiert/installiert werden kann.

## Update 3003.0.0 – Dateien, lesbare ZIPs und Wochenenergie

- **Profil → Export & Import:** Wahl zwischen passwortgeschützter `.therapiebackup` und **unverschlüsseltem Klartext-ZIP**. Beide enthalten den kompletten Datenstand und portable Darstellungseinstellungen. Fotos, Audios und Dokumente bleiben einzeln wählbar; ausgeschlossene Dateien erhalten bearbeitbare Metadaten. Originale Klartext-ZIPs aus der App können nach vollständiger Prüfung und Bestätigung auch wieder importiert werden.
- ZIP64 im standardisierten Store-Format, ohne Kompression und ohne zusätzliche Bibliothek: gestreamte Dateien, CRC32 und SHA-256 für Anhänge; lesbare `LIES-MICH.txt`, `UEBERSICHT.md` und kategorisierte Einzeldateien in `Eintraege/`. JSON erhält alle IDs, Beziehungen und Daten für die Wiederherstellung. ZIP-Namen, doppelte Einträge, Größen, Prüfsummen und Manifest werden vor Installation geprüft. Andere ZIP-Formate, neu gepackte oder bearbeitete ZIPs werden nicht als App-Sicherung importiert; zum Lesen kann jedes übliche ZIP-Programm verwendet werden.
- **Dateien → Auf meinem iPhone → Therapie → Therapiedaten:** laufende JSON-Daten, Fotos, Dokumente, Audios und automatisch aktualisierte lesbare Einträge. Daten werden verlustfrei aus Application Support verschoben. Bei belegtem Ziel oder Fehler bleiben vorhandene Dateien erhalten. Du kannst den Ordner kopieren, ohne dass die App laufen muss. Er gehört trotzdem zur App und wird bei Deinstallation gelöscht: vorher an einen anderen Speicherort kopieren. Dateien der laufenden App nicht manuell verändern.
- **Aufgaben:** Zieltermin, Fortschritt, kleinster Schritt, Unterstützung und individuelle tägliche oder ausgewählte Erinnerungstage. Mitteilungen wiederholen sich auch bei geschlossener App bis zur Erledigung; Abschluss/Löschen entfernt ausstehende und angezeigte Hinweise. Titel auf Sperrbildschirm standardmäßig verborgen, Ton konfigurierbar. Aktionen: Erledigt, eine Stunde später, Weiterarbeiten; in der App zusätzlich Morgen. Verschieben ändert die regelmäßige Uhrzeit und ergänzt gegebenenfalls den gewählten Tag, wie in der Oberfläche erklärt.
- Benachrichtigungen benötigen iOS-Freigabe. Zukünftige Kalenderwochen-Aufgaben werden beim Öffnen in dieser Woche aktiviert. Maximal 40 Aufgaben-Hinweise lassen Platz für Sitzungen und Wochen-Impulse; tägliche Wiederholung braucht nur einen Hinweis pro Aufgabe. Kapazitäts- und Berechtigungsprobleme werden sichtbar gemeldet. Allgemeine ältere Aufgaben-Alarme werden beim Upgrade durch individuelle Mitteilungen ersetzt. Therapie-Termine bleiben AlarmKit-Alarme; neue Alarme werden zuerst eingerichtet, bevor bisherige gelöscht werden.
- **Wochenenergie:** sieben abgeschlossene Kalendertage bis zum Therapietag, große Akku-Auswahl, einzelne Geber/Nehmer mit Stärke, Kategorie und Notiz, Vorschläge, Übernahme vorhandener Akku-Punkte, Balkendiagramm, Fragen für die Therapeutin und nächster Schritt. Bearbeiten/Löschen in Stimmung → Wochen und im Archiv; zählt zur Wochen-Serie. Optionaler Hinweis folgt Therapietag/Uhrzeit mit einstellbarem Vorlauf.
- Therapieplanung: Ort und Vorbereitung werden im synchronisierten Kalendereintrag mitgeführt. Schema 6 erhält die Daten aus Schemas 1–5; neue Erinnerungsfelder und Wochenenergien werden automatisch in beiden Sicherungsarten mitgenommen.
- CI: bestehende Modellprüfungen, verschlüsselte Vollsicherung mit allen neuen Feldern, Documents-Migration, lesbare Einzeldateien, ZIP-Rundlauf und Manipulationen, unabhängige Python-ZIP64/CRC-Prüfung, Aufgabenplanung und Wochenenergie. Der Geräte-Build prüft zusätzlich die Files-Freigaben im tatsächlichen Bundle. Native Mitteilungsaktionen, Dateien-App-Anzeige und AlarmKit benötigen einen Test auf einem echten iPhone.

## Update 3002.0.0 – verschlüsselte, portable Vollsicherung

- Profil → **Export & Import öffnen**: Eine `.therapiebackup`-Datei mit frei gewähltem Passwort erstellen und über den nativen Dateien-Dialog in iCloud Drive, auf dem iPhone oder bei einem eingebundenen Dateien-Anbieter speichern.
- Standardmäßig sind alle `AppData`-Einträge sowie Darstellung, ruhige Oberfläche, Haptik und Konfetti enthalten. Bilder, Audios und Dokumente lassen sich einzeln ausschließen. Ihre Metadaten bleiben als bearbeitbare Einträge erhalten; ausgelassene Dateien sind klar gekennzeichnet.
- Import auch direkt im Einrichtungsbildschirm nach Neuinstallation. Erst entschlüsseln und vollständig prüfen, dann Datum, Version und Umfang ansehen und das **Ersetzen** ausdrücklich bestätigen. Es wird nicht zusammengeführt. Falsches Passwort oder beschädigte Datei verändern keine aktuellen Daten.
- Container v1: AES-256-GCM, PBKDF2-HMAC-SHA256 mit 600.000 Iterationen und zufälligem 16-Byte-Salt; 256-KiB-Blöcke, authentifizierte Header/Sequenzen, SHA-256 je Datei, Abschlussmarkierung und EOF-Prüfung. Namen, Eintragsdaten, Einstellungen und Anhänge sind verschlüsselt. Passwörter werden nie gespeichert; ohne Passwort gibt es keine Wiederherstellung.
- Anhänge werden gestreamt, auch beim Speichern über einen URL-basierten Dateien-Dialog. Eintrags- und Manifestdaten haben eine ausdrücklich geprüfte Grenze von 64 MiB, maximal 100.000 Anhänge. Die Bilder/Audios/Dokumente zählen nicht zu dieser 64-MiB-Grenze. Import braucht genug freien Platz für die entschlüsselte Sicherung; die vorherigen lokalen Daten bleiben als geschützte Wiederherstellungskopie erhalten.
- Private Zwischendateien und lokale Daten erhalten iOS-Dateischutz. Prüfung und Verschlüsselung laufen abseits der Oberfläche. Währenddessen das iPhone entsperrt lassen. Staging, geprüfte Pfade, Rücknahme bei Installationsfehlern und Wiederaufnahme nach einem unterbrochenen Verzeichnistausch schützen die bestehenden Daten.
- Berechtigungen, Dateien-Bookmarks und OS-Verknüpfungen werden nicht auf andere Geräte übertragen. Kalender/Alarme und automatische Ordnersicherung nach dem Import bei Bedarf erneut verbinden. Der ältere automatische Ordner-Backup ist weiterhin verfügbar und ausdrücklich **nicht passwortverschlüsselt**.
- Schema 5 übernimmt Schemas 1–4; die ursprüngliche Datendatei wird bei Migration als `therapy-data.pre-3002.json` erhalten. Container- und Datenschema sind getrennt versioniert. `AGENTS.md` und CI schreiben Backup-Prüfungen für kommende persistente Funktionen vor.
- Timer- und Archivaktionen passen sich schmalen Ansichten und großer Schrift besser an. Import ohne Bilder erzeugt verständliche Platzhalter statt nicht funktionierender Öffnen-Schaltflächen.
- CI prüft Datenmigration sowie vollständige Sicherung, alle drei Dateitypen einschließlich mehrerer Blöcke und leerer Dateien, Passwort, Manipulation, abgeschnittene/umgeordnete Daten, Pfade, Auslassungen, Darstellungseinstellungen und Unterbrechungswiederherstellung. Die tatsächlichen Dateien-Anbieter und Geräte-Haptik benötigen weiterhin einen Test auf einem echten iPhone.

## Update 3001.0.0 – Therapieraum und Stundenbegleiter

- Verschachtelte Themenordner mit frei wählbaren Symbolen, Umbenennen und Verschieben. Beim Löschen eines Ordners bleiben Inhalte erhalten und rücken eine Ebene nach oben.
- Eigene Themen in zwölf Bereichen, mit Priorität, aktuellem Fokus, hilfreichen Dingen, Hindernissen und nächstem Gesprächsschritt. Status: geplant, in Bearbeitung, pausiert, abgeschlossen; abgeschlossene Themen lassen sich wieder aufnehmen.
- Therapieziele mit selbst eingeschätztem Fortschritt, persönlicher Bedeutung, beobachtbaren Fortschritten, kleinem nächsten Schritt, Unterstützung und optionalem Wunschtermin.
- Wichtige angeheftete Notizen und ein eigener Bereich für Beiträge der Therapeutin/des Therapeuten. Verfasser werden als ich, Therapeutin/Therapeut oder gemeinsam gekennzeichnet; es ist ein lokaler Bereich auf demselben Handy, kein separates Benutzerkonto.
- Materialsammlung mit elf Kategorien, Beschreibung, Quelle, Tags, Thema und Ordner. Fotos, Dokumente und Audio lassen sich über die Systemvorschau öffnen.
- Alle gespeicherten Eintragsarten lassen sich in der Timeline öffnen, bearbeiten und mit Bestätigung löschen. Vorherige Energie-Checks und Rückblicke bleiben bearbeitbar. Verknüpfungen werden bei Löschvorgängen bereinigt.
- Feine abschaltbare Haptik beim Erstellen und Löschen. Kurzes Konfetti bei abgeschlossenen Aufgaben und Zielen; bei reduzierter Bewegung nur eine ruhige Bestätigung. Aufgaben können wieder geöffnet werden.
- Wiederverwendbare, duplizierbare Stundenpläne mit bis zu zwölf Phasen und frei anpassbaren Minuten, Namen, Farben und Reihenfolge. Die Beispielvorlage enthält 5 Minuten Kaffee, 5 Minuten AirTag, 10 Minuten Wochenrückblick und 40 Minuten Therapie.
- Persistenter Timer mit farbigen Zeitsegmenten und Zeiger, Pause/Fortsetzen, aktuellem und nächstem Abschnitt, Sitzungsverlauf und schnellen sitzungsbezogenen Notizen. Die Zeit basiert auf Zeitstempeln, nicht auf einem Hintergrund-Countdown.
- Echte eingebettete WidgetKit-Erweiterung für Live-Aktivitäten auf Sperrbildschirm und Dynamic Island. Restzeit und Gesamtfortschritt werden von iOS zeitgesteuert dargestellt; die ersten vier Phasen erscheinen als zeitgesteuerte Balken auf dem Sperrbildschirm. Standardmäßig neutrale Abschnittsnamen, keine Notizen im Widget. Die aktuelle Phasenbezeichnung wird in der App angezeigt.
- Optionale End- und Phasenmitteilungen. Beim Pausieren werden geplante Mitteilungen entfernt, beim Fortsetzen zeitlich verschoben.
- Migration von älteren Versionen auf Schema 4, mit zusätzlicher Datendatei `therapy-data.pre-3001.json`. Bundle-Kennung bleibt erhalten.

CI prüft die Timergrenzen, Pause/Fortsetzen, Wiederherstellung nach App-Beendigung, verschachtelte Ordner, Löschverknüpfungen und Migration. Die Bundle-Prüfung kontrolliert zusätzlich die tatsächliche Einbettung und Version der Live-Aktivitäts-Erweiterung. Systemfreigaben, Haptik, Sperrbildschirm und Dynamic Island benötigen ergänzend einen Test auf einem echten iPhone.

## Update 3000.0.0

- Eigener Stimmungsbereich mit kurzen und ausführlichen Check-ins: Stimmung, Akku, mehrere Gefühle, freiwilliger Stress, Reizbelastung, Schlaf, kleine Erfolge und nächster Bedarf.
- Beliebig viele einzelne Akku-Geber und -Nehmer, jeweils mit Datum, Kategorie, Wirkung und Notiz. Auch die letzte Woche lässt sich nachtragen.
- Interaktive Swift-Charts-Diagramme für 7, 30, 90 Tage, die letzte Kalenderwoche oder alle Einträge. Tagesmittelwerte, echte Lücken, Akku-Auswertung nach Kategorien und zugängliche Wertelisten.
- Wochen-Serie mit mindestens einem Eintrag pro Woche, längste Serie und freiwilliges Ziel von 1 bis 7 Check-in-Tagen. Eine noch offene aktuelle Woche beendet die bisherige Serie nicht.
- Wochenrückblicke mit hilfreichen und schwierigen Momenten, Erfolg, nächstem Schritt und Therapiefrage; vorhandene Akku-Punkte direkt im Rückblick ansehen.
- Bearbeiten, Favoriten, Suche, Richtungsfilter, Einbindung in Kalender und Timeline sowie CSV-Export für den gewählten Zeitraum.
- Freiwillige wöchentliche Erinnerung mit anpassbarem Tag und Uhrzeit, ohne sensible Inhalte auf dem Sperrbildschirm.
- Einmalige, automatische Einrichtung der benötigten Systemfreigaben beim Öffnen; nach Ablehnung bleibt der lokale Check-in nutzbar. Kein pauschaler Fotomediathek-Zugriff.
- Bestätigung vor dem Löschen von Aufgaben, Notizen, Medien, Check-ins, Akku-Punkten und Wochenrückblicken; Schutz vor dem Verwerfen ungespeicherter Änderungen.
- Bestehende Daten bleiben beim Upgrade erhalten. Vor der ersten neuen Speicherung wird `therapy-data.pre-3000.json` angelegt. Unlesbare oder neuere Daten werden vor automatischem Überschreiben geschützt.

CI prüft Migration, Jahres- und Sommerzeitgrenzen der Wochen-Serie, Diagramm-Aggregation und CSV-Sicherheit mit einem eigenständigen Swift-Testprogramm. Danach wird die iPhone-App gebaut und ihr tatsächlich kompiliertes Bundle auf Vollbild-Konfiguration, Version, Icons und Berechtigungsbeschreibungen geprüft. Die Simulatorprüfung ist wegen wiederholter Boot-Probleme der gehosteten Runner optional über `workflow_dispatch` aktivierbar; ein grüner Standard-Build behauptet deshalb keine ausgeführte UI-Prüfung.


## Version 1.2.0
- Native iPhone launch storyboard and explicit SwiftUI scene configuration.
- Complete opaque app-icon set, including 3x home-screen images; all images are checked in.
- Quiet, readable cards by default, optional glass, system/light/dark appearance.
- Weekly progress and today's latest energy check; open-task filter and archive search.
- Larger touch targets and layouts that adapt to Dynamic Type and rotation.
- CI validates the compiled device bundle, then boots and measures the actual app on two iPhone sizes in light/dark mode and large-text onboarding. Screenshots and viewport reports are available in the UI verification artifact. The XCTest suite remains available for interactive navigation regression checks.

The bundle identifier stays unchanged so an in-place update preserves existing data. The IPA is unsigned and must be signed by your installation tool.

A simulator first-boot timeout is reported separately as infrastructure unavailable; it does not invalidate the compiled device IPA. App launch failures and viewport mismatches still fail verification. Full interactive XCTest navigation checks can be run using the TherapieApp test scheme.

## Update 3004.0.0 – Check-ins und Alltag

- Neuer Eintragbereich auf **Heute**: geführte Morgen-, Abend-, Therapie- und freie Check-ins, Fotos, Stimmung, Akku-Punkte, Notizen und Audio. Acht freiwillige Schritte mit Animation, Zurück, Überspringen, persistiertem Entwurf und Fortsetzen. Ausgelassene Werte bleiben unbekannt. Therapieende (auch manuell) bietet optional einen Check-in an; bei geschlossener App beim nächsten Öffnen. Aufgaben mit Herkunft, kleinstem Schritt und Zieltermin werden beim ersten Abschluss gemeinsam gespeichert. Bilder sind mit dem Check-in verknüpft und bleiben einzelne Archivmaterialien. Check-ins sind bearbeitbar und mit Bestätigung löschbar; bereits erzeugte Aufgaben und Fotos bleiben beim Löschen erhalten.
- Energie-Akku **0–100 %**, direkt ziehbar, mit Slider und VoiceOver-Verstellung. Für ältere Diagramme wird Prozentenergie ausdrücklich auf die bisherige Skala 1–5 umgerechnet (0 % = 1, 100 % = 5); Originalwerte bleiben erhalten. Abgeschlossene Check-ins zählen für die Auswertung, Entwürfe nicht. Einzeln über das System-Teilen-Menü oder zusammen mit der bisherigen CSV-Auswertung teilen; keine automatische Übermittlung an eine Therapeutin.
- **Routinen & Ziele**: eigene Namen, Symbole, Hinweise, mehrere Tageszeiten, Wochentage und alternative Wochenendzeiten, individuelle Pause bis Datum, Urlaubsmodus pro Routine, Verknüpfung mit vorhandenen Zielen. Medikament, Duschen und Frühstück sind ausschließlich editierbare Vorlagen und werden nicht automatisch angelegt. Keine fest gespeicherten Personen- oder Medikamentennamen.
- Offene Termine: ausdrücklich **Erledigt** bestätigen, einmalig eine Stunde verschieben oder bewusst auslassen (getrenntes Protokoll mit optionalem Grund). Bestätigungen betreffen exakt eine Routine-Uhrzeit-Datum-Kombination und lassen Folgetermine aktiv. Erinnerungsabstand 5–180 Minuten, optional ab gewählter Stunde dichter, optionale Nachtruhe. Unbestätigte Termine schließen ihr Erinnerungsfenster zur gleichen Uhrzeit am Folgetag, ohne Erledigt zu behaupten. Keine Einnahme-/Dosierungsempfehlung und keine automatische Nachholaufforderung.
- Endlicher iOS-Vorrat mit sichtbarer Reichweite: maximal 48 gemeinsame Aufgaben-/Routine-/Wochenhinweise, 16 davon für Aufgaben bei aktivierten Routinen; Reserve für Sitzungshinweise. Nächste sieben Tage werden berechnet, zuerst erhält jeder fällige/kommende Termin einen Basis-Hinweis, danach werden die frühesten Wiederholungen ergänzt. Nicht eingeplante Termine und die erste Lücke im vollständigen Wiederholungsplan werden gemeldet. Erneuerung beim Öffnen, Speichern und Mitteilungsaktionen. **Öffnen & bestätigen** und **Eine Stunde später** sind native Mitteilungsaktionen. Maximal acht zusätzliche dringende AlarmKit-Wecker. Ein Stopp öffnet die Routine und bestätigt keine Erledigung; weitere bereits geplante Wecker bleiben aktiv. iOS erlaubt kein unbegrenztes Erzwingen: Mitteilungsfreigabe, Weckerfreigabe, Systemkapazität und regelmäßiges Öffnen bleiben erforderlich.
- Datenschema 7 übernimmt Schemas 1–6, gleicher Bundle-Identifier. Vor Migration bleibt `therapy-data.pre-3004.json` erhalten. Alle neuen Records und Einstellungen sind in verschlüsselten Backups, Klartext-ZIP und automatischem lesbarem Spiegel enthalten. Geräte-Wecker-IDs liegen außerhalb von AppData und reisen nicht durch Exporte.
- Rückkehr zum bisherigen **Quellcode**: Branch `backup/before-guided-update-2026-09-30`, Commit `b8b36d15239c13b6daeaed5f05081c55c9644b77`. Vor einem **App-Downgrade** eine ältere Datensicherung behalten: die vorige App kann Schema 7 nicht lesen. Der gesicherte Quellcode allein setzt keine lokalen Einträge zurück.
- CI prüft neue Migrationen und vollständige Backups, optionale Antworten, 0-%-Akku, stabile Reminder-IDs, exakte Terminbestätigungen, einmaliges Verschieben, Urlaub, Nachtruhe sowie Sommer-/Winterzeit und Jahreswechsel. Gerätebuild und tatsächliches Bundle werden validiert. Haptik, AlarmKit, Sperrbildschirmaktionen und Fotos benötigen zusätzliche Tests am echten iPhone.


### Update 3005.0.0

- Optionale Morgen-/Abend-Check-in-Mitteilungen mit eigenen Wochentagen, Wochenendzeiten und Urlaubspause. Maximal zwei pro Tag für sieben Tage; beim Öffnen und Speichern wird der Vorrat erneuert. Abgeschlossene Check-ins unterdrücken den Tageshinweis. Antippen öffnet den heutigen Entwurf oder den vorhandenen Tages-Check-in.
- Gesamter Routinenverlauf mit Suche, Zeitraum, Statusfilter und historischen Routinen-/Terminnamen. Angabe und Notiz können mit Pflichtgrund korrigiert werden; frühere Werte bleiben im exportierbaren Audit. Korrekturen öffnen keine Erinnerungen erneut.
- Therapieübersicht mit Datumsauswahl, einzeln wählbaren abgeschlossenen Check-ins, Akku-Verlauf und iOS-Teilen-Vorschau. Notizen, Namen und Routinen nur auf ausdrückliche Auswahl. Aufgaben und Ziele zeigen den aktuellen Stand; Fotos/Audio separat teilen. Fehlende Werte werden nicht geschätzt.
- Additive Schema-7-Felder: vorhandene Daten, verschlüsselte Backups und lesbare ZIPs bleiben kompatibel. Frühere Einstellungen lassen neue Erinnerungen ausgeschaltet. Bundle-ID unverändert.
- Quellcode vor diesem Update: Branch `backup/before-3005-2026-10-01`. Eine Quellcode-Sicherung ersetzt kein externes Datenbackup vor App-Deinstallation oder Downgrade.


### Update 3005.0.1

Behebt unsichere Listenbindungen beim Entfernen einer Check-in-Aufgabe: Editoren greifen über die stabile ID zu, verschwundene Zeilen lesen einen sicheren Snapshot und verspätete Tastaturereignisse ändern keine anderen Aufgaben. Dieselbe Absicherung gilt für Routinenzeiten, Wochenaufgaben und verschiebbare Stundenplan-Phasen. Neue Regressionen prüfen entfernte/verschobene Zeilen, nachträgliches Hinzufügen und Abschließen mit leerer Aufgabenliste. Eingabefelder im Check-in erhalten feste Beschriftungen, größere Innenabstände, dezente Konturen und eine sichtbare Fokusmarkierung. Datenformat und Bundle-ID bleiben unverändert. Vorheriger Code: `backup/before-3005-0-1-2026-10-01`.
