# Testkonzept – TicTacTest

**Version:** 2.1
**Stand:** 9. Dezember 2026
**Geltungsbereich:** Anwendung, Web-Konsole, Release-Promotion und Betriebsprüfungen. Das Umgebungskonzept und die dort definierten Abläufe stehen in [docs/environments.md](docs/environments.md); dieses Dokument beschreibt Testumfang und Freigabekriterien, nicht nochmals die Umgebungen.

## Änderungshistorie

| Version | Datum | Änderung |
| --- | --- | --- |
| 1.0 | 21.10.2026 | Bestehendes Testkonzept zu Spielregeln, Testklassen und lokalen Qualitätsprüfungen. |
| 2.0 | 02.12.2026 | Teststufen für vier Lauforte, TZ-Referenzen, messbare Gates, Fehlerklassen, Release-/Rollback-Freigabe und theoretische Kapazitätsplanung ergänzt; Bezug zu staging und prod hergestellt. |
| 2.1 | 09.12.2026 | JUnit-Umgebungsprüfungen, Abnahme-Testsuite und Umsetzung der Gates ergänzt. |

## 1. Ziele und Testziele

**Verifikation** prüft die Übereinstimmung mit Anforderungen und Spezifikation. **Validierung** prüft mit Nutzenden, ob TicTacTest verständlich und für den Zweck geeignet ist. Eine grüne Verifikation ersetzt keine menschliche Produktabnahme.

| ID | Testziel | Nachweis |
| --- | --- | --- |
| TZ-01 | Spielregeln: legaler Zug, Sieg, Remis und Spielerwechsel sind korrekt. | JUnit/AssertJ und jqwik |
| TZ-02 | Greedy- und Minimax-Spieler wählen ein freies Feld; Minimax verliert bei optimalem Spiel nicht. | JUnit, jqwik |
| TZ-03 | Konsoleneingaben, Meldungen und Partien funktionieren einschliesslich ungültiger Eingaben und EOF. | JUnit Pioneer, JAR-Smoke-Test |
| TZ-04 | Webserver und ttyd/WebSocket ermöglichen getrennte, vollständige Spielsitzungen. | Python-Integrationstest, Browser-E2E/Smoke |
| TZ-05 | Release-Dateien, Manifest, Herkunft und SHA-256 stimmen; nur freigegebene Tags werden deployed. | Release- und Deployment-Regressionstests |
| TZ-06 | Installation, Dienst, Frontend, Backend und öffentlich gemeldete Version entsprechen dem gewählten Release. | SSM-Protokoll, HTTP-Smoke, Versionsendpunkte |
| TZ-07 | Staging und Prod erfüllen ihre Umgebungsanforderungen und sind eindeutig unterscheidbar. | JUnit-Task `environmentTest`, TZ-U01 bis TZ-U05 |
| TZ-08 | prod bleibt erreichbar und korrekt, wird nur nach Freigabe verändert und kann auf einen zulässigen Release zurückgesetzt werden. | Deployment-Protokoll, HTTP-Smoke, manuelle Freigabe |
| TZ-09 | Kapazitätsanforderung für parallele Sitzungen ist messbar und sicher auf staging prüfbar. | Geplanter, noch nicht ausgeführter Lasttest in Abschnitt 7 |
| TZ-10 | Nutzende verstehen Bedienung und gewünschte Spielwirkung. | Moderierte Validierung/UAT auf staging |

## 2. Testumfang pro Laufort

| Laufort | Teststufen und Arten | Bewusst nicht ausgeführt | Verantwortlich / Automatisierung | Werkzeuge | Testdaten |
| --- | --- | --- | --- | --- | --- |
| Lokal / dev | Unit, Property, Mutation, Konsolen-Smoke, Webserver-Integration; schnelle Fehlerreproduktion | Öffentliche Netzwerk-, AWS-, IAM- und Produktionsprüfungen | Entwicklerin automatisch; Entwicklerin prüft Befunde | Gradle, JUnit, AssertJ, Pioneer, jqwik, JaCoCo, PIT, Python unittest, Browser | Synthetische Bretter/Eingaben; keine realen Nutzerdaten oder Secrets |
| CI | Clean Build, Unit/Property/Mutation, JAR-Smoke, Web-Integration, Deployment-/Release-Regression | Keine produktiven AWS-Aufrufe; kein echter externer Browserpfad, keine menschliche UAT | GitHub Actions automatisch; Reviewer prüft Änderungen | Gradle, JaCoCo, PIT, Python unittest, GitHub Actions | Isolierte Fixtures und temporäre Artefakte; keine Kundendaten/Cloud-Credentials |
| staging | Deployment-Smoke, HTTP/Versionsprüfung, Browser-E2E samt WebSocket, Umgebungsprüfungen, fachliche Abnahme/UAT; geplanter Lasttest | Keine produktiven Daten; kein ungeprüfter zerstörerischer Last- oder Fehler-Injektionstest | Smoke und Umgebungsworkflow automatisch; Tester/PO/Beta manuell | Browser, HTTP, `scripts/check_terminal.py`, GitHub Actions, später Lasttestwerkzeug | Ausschliesslich synthetische Sitzungen. Falls Rangliste/Spielstände entstehen: künstliche, erkennbare Daten; keine echten Prod-Datensätze oder Kopien |
| prod | Deployment-Smoke nach freigegebener Promotion, Read-only Erreichbarkeit/Version, Monitoring und kleine kontrollierte Verfügbarkeitsprüfung | Keine Unit-/Mutation-/Lasttests, keine Testpartien mit persistierten Testdaten, keine destruktiven oder unkontrollierten E2E | Pipeline automatisch; Betrieb/Freigebende manuell | Deployment-Protokoll, HTTP-Checks, öffentliche Versionsendpunkte, Monitoring | Nur echte Produktivdaten, falls später vorhanden; keine künstlichen Einträge. TicTacTest persistiert derzeit keine Partie |

Auf prod erzeugte Testdaten wären bei einer späteren Rangliste sichtbar, analytisch irreführend und könnten echte Spielstände verfälschen; deshalb sind sie verboten. staging enthält keine echten Daten. Bei einer späteren Persistenz muss Datenminimierung und synthetische Testdaten weiterhin gelten.

### Fehler, die CI nicht zuverlässig findet

1. Eine Security Group oder Route blockiert Port 8080 bzw. den Rückweg; CI kann das reale AWS-Netz nicht belegen.
2. nginx leitet `/terminal/` falsch weiter oder entfernt Upgrade-Header; ein lokaler Java-/JUnit-Test prüft den echten WebSocket-Hop nicht.
3. ttyd startet das JAR mit falschem Pfad, Benutzer oder Laufzeitberechtigung; lokaler JAR-Smoke läuft nicht zwingend unter dem systemd-Dienstkonto.
4. staging-Konfiguration zeigt auf einen falschen Bucket/SSM-Target oder falsche Versionsdatei; Build-Tests kennen die Environment-Variablen nicht.
5. Browser-Caching oder die öffentliche DNS-/TLS-/HTTP-Strecke liefert veraltete Oberfläche trotz korrektem CI-Artefakt.

## 3. Quality Gates

Ein Gate ist nur bestanden, wenn **alle** Kriterien der Zeile erfüllt und die Nachweise verfügbar sind. Fehlgeschlagene Gates stoppen die Promotion. Eine Ausnahme ist nur für geringfügige, dokumentierte Abweichungen ohne Sicherheits-, Datenintegritäts-, Spielbarkeit- oder Release-Herkunftsrisiko zulässig; sie benötigt eine schriftliche Risikoakzeptanz durch Product Owner und Betrieb. Kritische und hohe Befunde sind nie dispensierbar. Ein Ausnahmeentscheid ersetzt keine gesetzliche oder technische Mindestanforderung.

| Übergang | Überprüfbares Eintritts-/Austrittskriterium | TZ | Prüfer / automatisch oder Mensch | Nachweis | Umsetzung in der Pipeline |
| --- | --- | --- | --- | --- | --- |
| Commit / PR → main | Clean `build pitest` grün; JaCoCo Branch-Coverage ≥90 %; kein überlebender PIT-Mutant; alle Python-Regressionstests grün; Review ohne offene kritische/hohe Findings | TZ-01–06 | Build/Test automatisch; Reviewer Mensch | Actions Checks und PR Review | CI-Workflow und Branch Protection. Reviewer beurteilt fachliche Findings. |
| main → Release-Tag | Tag ist exakt `vVERSION`, VERSION stimmt; Commit ist Vorfahr von main; datierter Changelog mit Added/Changed/Fixed; Release-Build, JAR-Smoke, Webtest, Regressionstests und Checksummen erfolgreich | TZ-01–06 | Release-Workflow automatisch; Release-Verantwortliche prüft Tag | Release-Workflow und Release-Artefakte | Release-Workflow prüft Tag, Herkunft, Changelog und Build. Hotfix-Tags prüfen zusätzlich die Basis. |
| Release → staging | Veröffentlichter, nicht abgelehnter SemVer-Release; JAR/ZIP/Manifest-Hashes stimmen; CI-Ergebnisse des Tags grün; Deployment-Ziel sind ausschliesslich staging-Werte; nach Deployment Frontend und Backend HTTP 200 und erwartete Version; vollständige Terminalpartie erfolgreich | TZ-03–07 | Pipeline automatisch; Testperson prüft Benutzerfluss | Actions Deployment, Smoke-/Versionsbericht | Deploy-Workflow prüft Release, Hashes, Versionen, HTTP-Smoke und JUnit. Spielpartie in der Abnahme. |
| staging → prod | Alle staging-Smokes und Umgebungsprüfungen bestanden; kein offener kritisch/hoch; UAT schriftlich akzeptiert; Release nicht abgelehnt; gleiche Tag- und Artefakt-Hashes wie staging; aktuelle prod-Baseline/Kompatibilität geprüft; Vier-Augen-Freigabe | TZ-04–10 | Pipeline automatisch für Hash/Status/Smoke; PO und zweite freigebende Person manuell | Deployment Summary, UAT-Protokoll, Freigabevermerk | Gate prüft Staging-Nachweis, Hash und Abnahmeprotokoll. GitHub Required Reviewers geben Prod frei. PO bewertet UAT und Befunde. |
| prod → Rollback / Rückkehr zum Normalbetrieb | Störung begründet Rollback; Zielrelease war früher freigegeben, nicht abgelehnt und kompatibel; Berechtigte Person löst aus, zweite Person bestätigt vor der Ausführung; nach Rollback Versionen, HTTP-Erreichbarkeit und Terminalpartie erfolgreich | TZ-05, TZ-06, TZ-08 | Runbook/Betrieb Mensch, Smoke automatisch | Incident- und Deployment-Protokoll | Rollback prüft früheren erfolgreichen Prod-Lauf und Hash. Incident und Kompatibilität prüft Betrieb. GitHub-Freigabe vor Deploy. |

Die erfolgreiche fachliche Abnahme ist bei einer normalen Promotion höchstens 24 Stunden gültig. Der Job zeigt den Prüfbericht und den Manifest-Hash. Im Teammodell übernehmen GitHub Required Reviewers die zweite Freigabe.

### Fehlerklassifikation

| Klasse | TicTacTest-Beispiel | prod-Freigabe |
| --- | --- | --- |
| Kritisch | Falsche Release-Datei/Checksumme, State-/Deployment-Ziel verwechselt, Datenverlust, Fernzugriff auf prod durch staging-Job | Immer blockiert; sofortiger Incident |
| Hoch | Web-Konsole nicht erreichbar, Zug auf besetztes Feld wird akzeptiert, Version entspricht nicht freigegebenem Tag, WebSocket-Spiel nicht möglich | Blockiert bis Behebung und vollständiger Regression |
| Mittel | Selektiver Frontend-Hinweis fehlt oder Darstellung auf kleinem Bildschirm ist eingeschränkt, Kernpartie funktioniert | Nur nach dokumentierter Risikoabwägung von PO und Betrieb; Termin zur Behebung |
| Gering | Tippfehler in nicht kritischer Hilfe ohne Missverständnis im Spielablauf | Kann mit dokumentierter Zustimmung und Nachverfolgung freigegeben werden |

## 4. Validierung und Freigabe nach prod

### Rollen (Team-Szenario, 5–8 Personen)

| Rolle | Aufgabe bei Promotion |
| --- | --- |
| Entwicklerin/Entwickler | Fix, Regressionstest, nachvollziehbarer PR, Release-Kandidat und technische Erläuterung; keine alleinige prod-Freigabe des eigenen Releases |
| Testerin/Test Engineer | Testfälle ausführen, Gate-Nachweise und Abweichungen prüfen, UAT koordinieren |
| Product Owner | Anforderungen priorisieren, fachliche Akzeptanz/UAT-Entscheid und Restrisiko verantworten |
| Betrieb/Release-Verantwortliche | Environment-Ziel, Rechte, Hashes, Wartungsfenster, Deployment und Rollback-Fähigkeit prüfen |
| Beta-Testende / interne Spielende | Bedienbarkeit und Spielgefühl in staging anhand realistischer Aufgaben bewerten |
| Security/Reviewer (bei Bedarf) | Berechtigungen, Geheimnisse, Isolation und Sicherheitsbefunde beurteilen |

### Kriterien staging → prod: Verifikation oder Validierung

Verifikation sind reproduzierbare Soll-Ist-Prüfungen; Validierung braucht echte Nutzende und bewertet Eignung. Die Gate-Prüfungen zu Checksummen, CI, Version, Erreichbarkeit, Konfigurationsisolation und dokumentiertem UAT-Nachweis sind Verifikation. Das UAT selbst – verständliche Bedienung, passende Schwierigkeit, erwartete Nutzung – ist Validierung. PO wertet UAT aus; Testerin dokumentiert Durchführung und Beobachtungen; Betrieb prüft Deployment-Sicherheit. Kein einzelnes automatisiertes Ergebnis ersetzt den menschlichen UAT-Entscheid.

### staging-Validierung und Freigabe

Für einen Release-Kandidaten spielen mindestens zwei Personen, die nicht die Änderung implementiert haben, je eine Partie mit Greedy und Perfect. Sie erledigen vorgegebene Aufgaben ohne zusätzliche Anleitung und beantworten danach kurze Fragen zu Gegnerwahl, Zugauswahl, Fehlermeldungen und Versionserkennung. Richtwert: 30–60 Minuten pro Kandidat; Rückmeldungen mit Release-Tag, Aufgabe, Beobachtung, Schweregrad und Entscheidung in einem datierten Abnahmeprotokoll/Issue. Keine realen Nutzerdaten.

Prod-Freigabe setzt Workflow-Nachweise, Testprotokoll, UAT-Entscheid und Rückmeldungen voraus. Gültig ist sie 24 Stunden und nur für denselben unveränderten Tag/Artefakt-Hash; nach Änderungen an Kandidat, Artefakten, Konfiguration, kritischen Findings oder Ablauf der Frist erneut abnehmen. Nach manueller Freigabe einer zweiten Person wird deployt. Release-Ersteller oder alleinige UAT-abnehmende Person darf im Teammodell nicht allein die prod-Freigabe erteilen (Vier-Augen-Prinzip).

Für diese Einzelarbeit ist der Projektverantwortliche als alleiniger GitHub-Reviewer eingetragen. Vor der manuellen Freigabe prüft er den verlinkten Staging-Workflow, dessen Smoke- und Umgebungsberichte sowie den Manifest-Hash. Die Pipeline verlangt einen erfolgreichen Staging-Lauf mit passender Quittung innerhalb der letzten 24 Stunden, prüft erneut auf abgelehnte Tags und wartet auf die protokollierte Bestätigung in GitHub. Das dokumentiert eine Selbstprüfung. Das Vier-Augen-Prinzip des Teammodells setzt eine zweite Person voraus.

Bei verwirrender Bedienung trotz grüner Verifikation: keine prod-Freigabe, bis PO das Feedback bewertet, die Bedienung korrigiert oder schriftlich als akzeptables Restrisiko begründet hat. Kritische/high UAT-Befunde blockieren zwingend.

Ein staging-abgelehnter Tag wird in einem versionierten Sperrverzeichnis (z. B. `.github/rejected-releases.txt`) als abgelehnt dokumentiert und bleibt in GitHub Release als prerelease bzw. gesperrt. Deployment-Workflows müssen diese Sperrliste **auch bei manueller Ausführung und erzwungenem Re-Deploy** zuerst prüfen; ein neues Patch-Tag wird ab main oder freigegebenem Fix erstellt. Ein fehlender Sperrmechanismus blockiert die prod-Promotion. Der lokale Workflow prüft die Sperrliste des ausgecheckten Stands. Vor prod muss auch bei Auswahl eines alten Tags die aktuelle Freigabeentscheidung geprüft werden.

## 5. Rollback

Rollback ist eine Incident-Massnahme. Betriebsverantwortliche dürfen bei erheblicher Störung stoppen und auf den letzten kompatiblen, zuvor für Prod freigegebenen und nicht abgelehnten Release zurückgehen. Auch ein Rollback wartet auf die ausdrückliche GitHub-Freigabe. Für Einzelarbeit gilt die oben beschriebene Selbstprüfung. Standardziel ist der zuletzt produktive bekannte gute Tag. Bei möglicher Dateninkompatibilität zuerst eine Vorwärtskorrektur prüfen.

Nach Rücknahme: tatsächliche Backend-/Frontend-Version getrennt prüfen, HTTP-Smoke, statische Startseite, Versionsendpunkte, Terminal/WebSocket und eine vollständige synthetische Partie; danach Logs/SSM-Status und Kundenwirkung kontrollieren, Incident schliessen und Ursachenanalyse/Regressionstest erstellen. Deployment-Ergebnisse und Rollback-Ziel-Hashes archivieren.

## 6. Bestehende Testbasis und Ausführung

Spielregeln und Eingabe/Ausgabe laufen mit JUnit, AssertJ, Pioneer und jqwik; Parameterized Tests und BoardFixtures vermeiden duplizierte Logik. JaCoCo misst Branch-Coverage (Gate ≥90 %); PIT prüft die Empfindlichkeit der Assertions. Python-Regressionstests decken Paketierung, Checksummen, Deployment-Sicherheit, Runtime-Installation und Berichtsauswertung ab. Der echte Webserver-Test prüft getrennte Sitzungen und eine vollständige Partie. `scripts/check_terminal.py` prüft die laufende AWS-Web-Konsole end-to-end.

```powershell
.\gradlew.bat --no-daemon clean build pitest
python -m unittest discover -s scripts -p 'test_*.py' -v
$env:TEST_JAR = 'build/libs/tictactest-1.4.0.jar'
python -m unittest discover -s web -p 'test_server.py' -v
python scripts/smoke_jar.py build/libs/tictactest-1.4.0.jar
```

Reale lokale/Learner-Lab-Nachweise und Zeitpunkte sind in [docs/implementation-progress.md](docs/implementation-progress.md) festgehalten; Sollkriterien oben sind keine Behauptung, dass ein offener UAT-/Prod-Schritt bereits stattgefunden habe.

## 7. Kapazität: Anforderung und theoretischer Testplan

**Messbare Produktanforderung:** Auf der kleinsten vorgesehenen Instanz muss prod 5 gleichzeitige Web-Konsole-Partien für 10 Minuten bedienen. In jeder Sitzung ist ein erfolgreicher erster Zug innerhalb von 5 Sekunden nach Verbindung erforderlich; mindestens 99 % der Zugantworten müssen innerhalb 2 Sekunden liegen; keine Verbindung darf durch Out-of-Memory oder Prozessabbruch enden. Fünf parallele Partien sind eine vorsichtige Lernprojekt-Baseline für geringe Nutzung, keine aus Messwerten abgeleitete Prod-Garantie. Der tatsächliche prod-Wert ist vor echtem Betrieb mit Betrieb/PO zu bestätigen.

Pro Sitzung startet eine eigene JVM. Die JVM ist mit `-Xmx48m` begrenzt; dazu kommen JVM-Metadaten, Thread/Stack, ttyd/PTY, Webserver, nginx und Betriebssystem. Für fünf Sitzungen allein sind maximal 240 MiB Java-Heap reserviert. Konservative Planungsannahme: zusätzlich 40–80 MiB je Prozess für Nicht-Heap/Stack und etwa 150–300 MiB für Dienste/OS; Gesamtbedarf grob 550–850 MiB, zuzüglich Sicherheitsreserve. Das ist eine **theoretische Obergrenzen-Abschätzung**, kein gemessener Verbrauch. Für eine belastbare Zahl braucht man EC2-Instanztyp und RAM (AWS-Instanzdaten), Prozess-RSS/PSS und cgroup-Messung unter repräsentativer Last, JVM-Heap-Daten sowie Betriebssystemreserve. Ein 1-GiB-Host könnte fünf Sitzungen damit bereits knapp finden.

**Geplanter Test (nicht ausführen, weil Aufgabe ausdrücklich theoretisch):** staging, nach vorheriger Kontrolle von Instanztyp und Budget. Werkzeug: k6 mit WebSocket-Unterstützung (offizielle k6-Dokumentation: https://grafana.com/docs/k6/latest/using-k6/protocols/websockets/). Szenario: 1, 2, 3, 4 und 5 unabhängige Browser-/WebSocket-Sitzungen, Rampe 1 VU pro 30 Sekunden, danach 10 Minuten konstant; jede Sitzung wählt den Gegner, sendet legale Züge und beendet oder startet eine neue synthetische Partie. Keine Prod-Verbindung und keine dauerhaften Testdaten. Messen: erfolgreiche Verbindungen/Upgrades, Zeit bis erster Zug, Antwortlatenz p50/p95/p99, Disconnects/Fehler, Prozess-RSS/PSS, Heap und OOM/Restart. Bestanden, wenn bei 5 VUs über 10 Minuten alle Sessions stabil bleiben, erster Zug ≤5 s, ≥99 % der Züge ≤2 s und kein OOM/Restart. Sofortiger Abbruch bei OOM, Dienstneustart, >5 % Verbindungsfehler in 1 Minute, p95 >5 s über 2 Minuten oder Beeinträchtigung anderer staging-Prüfungen.

Ist staging kleiner als prod, belegt ein bestandener Test nur die geprüfte staging-Konfiguration und die gemeinsame Softwarestrecke. Er beweist keine prod-Kapazität; eine kleinere Umgebung ist höchstens ein konservativer Hinweis, falls Konfiguration und Limits identisch sind. Ressourcen-/Netzwerkunterschiede verlangen einen kontrollierten Prod-Smoke und Kapazitätsmessung ohne Lastspitze. Mehr Anfragen als Kapazität können Warteschlangen, Timeout, abgewiesene Verbindungen oder OOM/Neustarts verursachen. Wünschenswert sind klare Wartemeldung/Begrenzung und kontrollierte Ablehnung, während bestehende Partien weiterlaufen; das ist noch keine implementierte Zusicherung.

## 8. Status und manuelle Abnahmen

Die ausgeführten Infrastrukturprüfungen stehen im Fortschrittsprotokoll. Der Lasttest in Abschnitt 7 ist eine theoretische Planung.

### Umgebungsprüfungen

| Ziel | Staging | Prod | Prüfung |
| --- | --- | --- | --- |
| TZ-U01 | Ja | Ja | Die vom Frontend geladene `config.js` verweist auf die Konsole und den Backend-Versionsendpunkt derselben Umgebung. |
| TZ-U02 | Ja | Übersprungen | Staging-Konfiguration aktiviert den STAGING-Hinweis. Die Browserdarstellung wird bei der Abnahme geprüft. |
| TZ-U03 | Übersprungen | Ja | Prod-Konfiguration lässt den STAGING-Hinweis verborgen. |
| TZ-U04 | Übersprungen | Ja | Externer TCP-Verbindungsversuch auf Port 22 wird abgewiesen oder läuft in den Timeout. |
| TZ-U05 | Übersprungen | Ja | Die geprüften öffentlichen Antworten enthalten keine Versionsangabe des Webservers, Stacktraces oder internen Pfade. nginx liefert versteckte Dateien nicht aus. |

```sh
./gradlew environmentTest -Penvironment=staging -PappUrl="$APP_URL" -PconsoleUrl="$CONSOLE_URL"
```

Für Prod lautet der Parameter `-Penvironment=prod`. JUnit begrenzt jeden Fall zeitlich. Die Pipeline archiviert HTML und JUnit-XML. Ein externer Test prüft keine IAM-Rollen, Backend-Keys, S3-Versionierung oder State-Zuordnung. Diese Eigenschaften werden anhand des OpenTofu-Plans, der AWS-Konfiguration und des Isolationstests abgesichert. Die Artefaktherkunft belegen Manifest und Deployment-Berichte.

**Kontrollierter Fehler am 9. Dezember 2026.** Ein lokaler HTTP-Testserver lieferte das Frontend mit `environment: "staging"`, während der Gradle-Task gegen `prod` lief. Genau TZ-U03 schlug fehl, TZ-U02 wurde übersprungen. Nach Korrektur auf `prod` bestanden die vier anwendbaren Prüfungen. Die korrekte Staging-Konfiguration bestand mit zwei angewandten und drei übersprungenen Prüfungen.

### Abnahme-Testsuite auf Staging

| ID | Ziel | Manuelle Prüfung und erwartetes Ergebnis |
| --- | --- | --- |
| AB-01 | TZ-06, TZ-U02 | Startseite im Desktop- und schmalen Browserfenster öffnen. STAGING, beide erwarteten Versionen und alle Bedienelemente sind sichtbar. |
| AB-02 | TZ-01 bis TZ-04 | In der Web-Konsole Greedy wählen und 0, 4, 8 spielen. Brett und Züge sind lesbar, X gewinnt. |
| AB-03 | TZ-02, TZ-04 | Mit «Neues Spiel» neu starten und Perfect wählen. Terminal lädt, die neue Partie beginnt mit leerem Brett. Die Gegenseite blockiert eine direkte Gewinnlinie. |
| AB-04 | TZ-10 | Eine Testperson wählt die Gegner ohne Hinweise, spielt und startet erneut. Sie beschreibt Unklarheiten bei Gegnerwahl, Eingabe oder Rückmeldung. |

Die Auswahl deckt Browserdarstellung, den tatsächlichen Weg durch nginx und ttyd und die Verständlichkeit der Bedienung ab. Für jeden Release liegt das Protokoll unter `docs/abnahme/<tag>.md`. Es enthält Version, Ziel, Datum, testende Person, Laufzeit, Workflow- und Reportlinks sowie je Fall ID, Testziel, Soll, Ist und Ergebnis. Befunde erhalten Fehlerklasse und Begründung. Für eine freigegebene Promotion verarbeitet die Pipeline zusätzlich die Zeilen `Entscheid: freigegeben`, `Staging-Lauf: <ID>`, `Manifest-SHA256: <Hash>` und `Freigabezeit (UTC): <ISO-8601>`.

### Reflexion

Die Abnahmedauer wird pro Release im Protokoll erfasst. Automatisierbar sind Versionsanzeige, Erreichbarkeit, Darstellung ausgewählter Elemente und gleichbleibende Spielzüge. Die Verständlichkeit der Bedienung und die Bewertung von Rückmeldungen bleiben Teil der manuellen Abnahme. Eine Person ausserhalb der Entwicklung erkennt eher Bedienprobleme und ermöglicht die unabhängige Entscheidung.

Auf Prod bleiben die Prüfungen auf wenige zeitlich begrenzte HTTP-Anfragen und einen einzelnen Verbindungsversuch beschränkt. Zusätzliche JVMs, Lasttests und absichtlich veränderte Prod-Konfiguration werden vermieden, da sie Spielsitzungen oder Ressourcen anderer Nutzender beeinträchtigen können.

## Testgruppen

| Testklasse | Gegenstand |
| --- | --- |
| TicTacToeMainTest | Gewinnerkennung, leeres Board und Gegenbeispiele |
| WinningLinesTest | Acht Linien fuer beide Farben, jeweils vollstaendig und an jeder Position unterbrochen |
| TicTacToeGameTest | X-/O-Sieg, Remis, Spielerwechsel, ungueltige Zuege und defensive Board-Kopien |
| TicTacToePlayerTest | Erster freier Platz, volles Board und Gegnerzuordnung |
| ConsoleTest | Pioneer StdIn/StdOut: 0, 8, Text, Eingabeende, Board, Sieg und Remis |
| PerfectPlayerTest | Gewinnen, Blockieren, Remis, Argumentfehler und bereits beendete Spiele |
| PlayerPropertiesTest | jqwik: 150 generierte Zugreihenfolgen mit festem Seed |

ParameterizedTest mit MethodSource, CsvSource, ValueSource und EnumSource
vermeidet wiederholte Testlogik. BoardFixtures stellt lesbare Boards bereit;
ScriptedPlayer liefert kontrollierte Zuege und protokolliert den Spielzustand.
Jeder Spieltest startet mit einem frischen Board.

PerfectPlayer verwendet Minimax. Der Test durchlaeuft fuer beide Farben alle
gegnerischen Fortsetzungen bei den deterministischen Zuegen des perfekten
Spielers und prueft, dass keine Niederlage eintritt. Ein Spiel gegen sich
selbst muss remis enden. jqwik prueft auf legalen Spielstaenden, dass beide
Computerspieler ein freies Feld waehlen und das uebergebene Board nicht aendern.
Generierte Partien enden nach Sieg oder neun Zuegen.
