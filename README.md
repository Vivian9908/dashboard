# Vivis Life Dashboard – Anleitung

Dein Dashboard als eigene Web-App. Ohne Cloud-Sync liegen die Daten nur im Browser. Mit Supabase sind Handy und Laptop synchron, und Apple Health sowie Apple Kalender liefern Werte.

## Inhalt des Ordners
- index.html (die App)
- manifest.webmanifest, sw.js und die Icons (für das Symbol auf dem Home-Bildschirm)
- supabase-setup.sql (Einrichtung der Datenbank)
- README.md (diese Anleitung)

## Teil 1: Auf GitHub Pages veröffentlichen
1. Auf github.com einloggen, oben rechts + und dann "New repository".
2. Namen vergeben, zum Beispiel `dashboard`. Sichtbarkeit "Public" (Pages für private Repos braucht meist einen bezahlten Plan).
3. "uploading an existing file" klicken. Den Inhalt des entpackten Ordners hineinziehen und "Commit changes" klicken.
4. Settings, Pages. Bei "Branch" `main` und `/ (root)` wählen, Save.
5. Nach ein bis zwei Minuten ist die App erreichbar unter `https://DEIN-NAME.github.io/dashboard/`.

Die Seite ist öffentlich, enthält aber keine persönlichen Daten. Lade nie eine Sicherungsdatei oder Schlüssel ins Repository.

## Teil 2: Supabase einrichten (Cloud-Sync)
1. Auf supabase.com ein kostenloses Konto anlegen (Login mit GitHub geht).
2. "New project": Namen vergeben, ein Datenbank-Passwort festlegen und notieren, Region in Europa (zum Beispiel Frankfurt) wählen. Warten, bis das Projekt fertig ist.
3. Links "SQL Editor", "New query". Den Inhalt von `supabase-setup.sql` einfügen und "Run" klicken. Es sollte "Success" erscheinen.
4. Links "Authentication", dann bei den Anbietern "Email": Die Option "Confirm email" ausschalten, damit du dich direkt anmelden kannst. Die Bezeichnungen können je nach Supabase-Version leicht abweichen.
5. Links "Project Settings", "API" (oder "Data API"). Dort stehen die Project URL und der Schlüssel "anon public" (neuere Projekte nennen ihn "Publishable key"). Beides brauchst du gleich.
6. Deine Angaben eintragen: Öffne in deinem GitHub-Repository die Datei `config.js`, klicke auf das Stiftsymbol und trage zwischen den Anführungszeichen ein: `url` (Project URL), `key` (Publishable oder anon Key) und `email` (deine E-Mail). Klicke "Commit changes". Diese Werte sind für Browser gedacht und dürfen dort stehen. Den "secret" oder "service_role" Schlüssel trägst du nie ein. Alternativ schickst du mir die drei Werte, und ich baue sie in die Datei ein.
7. Passwort festlegen: Öffne die Seite. Sie zeigt nur ein Passwortfeld. Gib dein gewünschtes Passwort ein (mindestens 8 Zeichen), klappe "Erstmals einrichten" auf und klicke "Eingegebenes Passwort festlegen". Das geht nur einmal. Danach schaltest du in Supabase unter Authentication das Anlegen neuer Konten aus ("Allow new users to sign up"), damit sich niemand sonst registrieren kann.
8. Auf dem Handy: dieselbe Seite öffnen, dein Passwort eingeben, "Öffnen". Mehr ist nicht nötig, weil URL, Schlüssel und E-Mail schon in der Seite stehen.

Passwortschutz: Die Seite zeigt beim Öffnen immer zuerst nur ein Passwortfeld. Erst nach dem Passwort erscheint das Dashboard. Du meldest dich nirgends an und gibst nirgends eine URL ein: Die Angaben stehen in config.js, die App fragt nur nach deinem Passwort. Das Passwort wird als Passwort deines einzigen Kontos in Supabase gespeichert (dort nur als Hash).
- Die App sperrt sich bei jedem frischen Start und nach 5 Minuten im Hintergrund. In der Karte Cloud-Sync sperrst du sie mit "Sperren" sofort.
- Das Passwort schützt auch die Daten in Supabase. Es ist dort das Passwort deines einzigen Kontos.
- Passwort vergessen: In Supabase unter Authentication, Users beim Konto "Send password recovery" oder das Konto löschen und neu einrichten. Eine Sicherung (Daten sichern) vorher herunterladen.
- Grenzen: Solange die App entsperrt ist, ist sie offen. Nutze die Bildschirmsperre des Handys. Die lokalen Daten liegen unverschlüsselt im Browser des Geräts.

So funktioniert der Sync:
- Jede Änderung wird nach wenigen Sekunden hochgeladen. Beim Öffnen der App wird der Stand der Cloud geholt.
- Ohne Internet speicherst du weiter lokal. Beim nächsten Mal wird nachgeholt.
- Haben sich beide Seiten geändert, fragt die App, welcher Stand gelten soll. Lade vorher bei Bedarf eine Sicherung herunter.
- Der Anon-Schlüssel ist öffentlich gedacht. Geschützt sind deine Daten durch dein Login und die Zugriffsregeln aus der SQL-Datei.
- PDFs (Kalkofen, Job Search) liegen weiter nur im Browser des jeweiligen Geräts und sind nicht in Sicherung oder Cloud.
- Die Sicherung (Daten sichern auf der Startseite) bleibt als zusätzliche Absicherung nützlich.

## Teil 3: Garmin, Apple Health und Apple Kalender
Der Weg: Garmin Connect schreibt in Apple Health. Ein Kurzbefehl auf deinem iPhone schickt die Werte an deine Datenbank. Das Dashboard zeigt sie an.

### Garmin in Apple Health
In der Garmin-Connect-App in den Einstellungen unter den verbundenen Apps Apple Health aktivieren und die Kategorien Schritte, Schlaf, Gewicht und Ruhepuls erlauben. Der Menüpfad kann je nach App-Version abweichen.

### Zugangscode erzeugen
In der App bei Cloud-Sync auf "Zugang für Kurzbefehle" tippen. Es erscheinen URL, Schlüssel und ein Zugangscode. Den Code notieren, er wird nur einmal angezeigt. Ein neuer Code macht den alten ungültig.

### Kurzbefehl 1: Gesundheitswerte
In der Kurzbefehle-App einen neuen Kurzbefehl anlegen, mit diesen Schritten:
1. Health-Daten suchen: Typ Schritte, Startdatum ist heute. Statistik berechnen: Summe. Ergebnis merken.
2. Optional Schlaf, Gewicht und Ruhepuls auf dieselbe Art. Bei Gewicht und Ruhepuls reicht der neueste Wert. Schlaf in Stunden umrechnen (Minuten geteilt durch 60).
3. "Inhalt von URL abrufen":
   - URL: `https://DEIN-PROJEKT.supabase.co/rest/v1/rpc/ingest`
   - Methode: POST
   - Header: `apikey` = dein Anon-Schlüssel, `Content-Type` = `application/json`
   - Anfragetext (JSON): `p_token` (Zugangscode), `p_day` (heutiges Datum, Format yyyy-MM-dd), `p_steps`, `p_sleep`, `p_weight`, `p_rhr`. Felder ohne Wert weglassen. Weggelassene Felder überschreiben nichts.
4. Unter Automation einen täglichen Auslöser anlegen, zum Beispiel abends, und "Sofort ausführen" wählen.

### Kurzbefehl 2: Kalender
1. "Kalenderereignisse suchen": Beginn ist in den nächsten 30 Tagen.
2. "Inhalt von URL abrufen" auf `.../rest/v1/rpc/calendar_clear`, gleiche Header, JSON mit `p_token`, `p_from` (heute) und `p_to` (heute plus 30 Tage), beide im Format yyyy-MM-dd. Das leert den Zeitraum.
3. "Für jedes Element wiederholen": "Inhalt von URL abrufen" auf `.../rpc/calendar_add` mit `p_token`, `p_day` (Startdatum, yyyy-MM-dd), `p_time` (Startzeit, HH:mm) und `p_title` (Titel).
4. Auch hier eine tägliche Automation anlegen.

Hinweise:
- Dein TimeTree-Kalender erscheint hier, sobald er mit dem Apple Kalender verknüpft ist.
- Die Termine werden im Dashboard nur angezeigt und nicht bearbeitet.
- Apple Health ist bei gesperrtem iPhone nicht lesbar. Wähle für die Automation eine Uhrzeit, zu der du das Handy meist benutzt, oder starte den Kurzbefehl per Symbol auf dem Home-Bildschirm.
- Schlaf wird dem Tag zugeordnet, den du als p_day mitschickst. Schick die Nacht, die an diesem Morgen endete.
- Die Aktionsnamen in der Kurzbefehle-App ändern sich zwischen iOS-Versionen.

## Auf dem iPhone als App
Adresse in Safari öffnen, Teilen, "Zum Home-Bildschirm". Auf dem iPhone haben Safari und die App vom Home-Bildschirm getrennte lokale Speicher. Mit Cloud-Sync spielt das keine Rolle, weil du dich in beiden anmeldest.

## Wetter
Das Wetter kommt von Open-Meteo. Der Ortsname, den du eingibst, wird dorthin gesendet.
