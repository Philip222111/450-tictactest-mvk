# Fortschritt TicTacTest

Stand 2. Dezember 2026. Ausgangspunkt ist Commit `e121d2b` auf `docs/new-learner-lab-2026-11-25`. Der übergeordnete Ordner enthält den Checkout `450-tictactest-mvk`.

## 0.1 – Bestand aller drei Aufträge · PASSED

**Ziel und Prüfkriterien.** Projektwurzel, Arbeitsbaum, Architektur, Testbestand, Auslieferung und Werkzeuge aus Projektdateien ermitteln. Die drei Originalaufträge vollständig einlesen.

**Prüfung.** `git status --short --branch` zeigte vor Beginn einen sauberen Arbeitsbaum. `git ls-files` ergab 90 Dateien. `git branch -a`, `git tag --list` und `git rev-parse --short HEAD` bestätigten den Arbeitsbranch, main, frühere Aufgabenbranches, Anwendungstags bis v1.4.0 und separate Devcontainer-Tags bis v1.0.3. Die Inventur mit rg fand im Projekt keine AGENTS.md. Python/pypdf extrahierte die drei PDFs (7, 5 und 5 Seiten). Eigene Dateiänderung in diesem Schritt ist ausschliesslich dieses Protokoll.

| Bereich | Befund |
| --- | --- |
| Anwendung | Java-Konsolenspiel mit Greedy- und Minimax-Gegner, ausführbares JAR 1.4.0 gemäss VERSION. Gradle-Wrapper 9.7.0, Java-Toolchain 25. |
| Web | Statisches HTML, CSS und JavaScript in frontend. In AWS liefert nginx das Frontend und vermittelt /terminal/ zu ttyd 1.7.7 und dem JAR. web/server.py bietet daneben einen lokalen HTTP-Spielserver. |
| Testbasis | TESTKONZEPT.md vom 21. Oktober beschreibt Spielregeln, Spieler, Konsole und Testgruppen. Keine nummerierten TZ-/TC-Referenzen gefunden. Acht Java-Testklassen, Fixtures, JUnit mit AssertJ, Pioneer für Ein-/Ausgabe und jqwik. JaCoCo fordert 90 % Branch-Coverage. PIT erzeugt Mutationsberichte. Python prüft u. a. Release-Pakete und Deployment. web/test_server.py verwendet einen echten Server und ein echtes JAR. scripts/smoke_jar.py spielt eine Partie. |
| CI und Auslieferung | ci.yml prüft Gradle und Python im Build-Prozess. container.yml verwaltet das Containerimage. release.yml prüft die Herkunft von Anwendungstags. release_assets.py vergleicht mit einem vorherigen Release und packt Frontend-ZIP, JAR, Manifest und Prüfsummen. deploy.yml verwendet production, S3 und SSM. Die Laufzeit installiert Komponenten gemäss Manifest. |
| Infrastruktur | Ein OpenTofu-Root unter infrastructure mit EC2, Key Pair, Security Group, Elastic IP samt Zuordnung, SSM-Dokument und Association. Der Artefakt-Bucket wird separat bereitgestellt. Tofu verwaltet Zugriffssperre, Versionierung und Verschlüsselung. Bestehende Betriebs- und Nachweisdokumente liegen u. a. in docs/deployment.md, docs/webkonsole.md und CLOUD_NACHWEIS.md. Historische Nachweise belegen keinen heutigen Live-Zustand. |
| Konfiguration | Lokale Backend-Konfiguration, tfvars, State, Backup und Pläne vorhanden. git check-ignore bestätigte den Ausschluss der geprüften Beispiele. Deployment liest Region, Instanz, URL und Bucket über GitHub-Variablen sowie temporäre AWS-Credentials über Secrets. |
| Werkzeuge | Git, Java 17 im PATH, Gradle-Toolchain mit Java 25 im Benutzerprofil, Python 3.12, Node/npm, OpenTofu, AWS CLI, Docker CLI und Bash vorhanden. gh, actionlint, markdownlint und mmdc im PATH nicht gefunden. Devcontainer-Imageversion v1.0.3. |

**Fehler und Korrektur.** Ein Windows-Dateimuster für die HCL-Suche war ungültig. Die wiederholte Suche mit rg über das Verzeichnis und dem Glob *.tf lieferte Ressourcen und Outputs.

## 0.2 – Ausgangszustand · PASSED

Prüfkriterien sind ein frischer erfolgreicher Build, bestandene bestehende Tests und Prüfung der lokalen Infrastruktur-, Frontend- und Deployment-Konfiguration.

## Reihenfolge der Aufträge

324-1 (1.1–1.4), 324-2 (2.1–2.12), 450-1 (3.1–3.8 gemäss Auftragstext) und Gesamtprüfung (4.1–4.4) folgen in der vorgegebenen Reihenfolge.


**Prüfprotokoll 0.2.** Geändert wurde nur dieses Protokoll. Alle folgenden abschliessenden Prüfungen endeten mit Exit-Code 0.

| Befehl | Ergebnis |
| --- | --- |
| `.\gradlew.bat --no-daemon --rerun-tasks build pitest` | Sieben Tasks frisch ausgeführt. JUnit-XML: 116 Ausführungen, keine Fehler oder Skips. JaCoCo-XML: 109/109 Branches. PIT: 85/85 Mutationen erkannt. |
| `python -m unittest discover -s scripts -p 'test_*.py'` | Auf Windows 38 bestanden, vier plattformbedingt übersprungen. Wiederholung im lokalen Docker-Image python:3.13-slim mit read-only Checkout und ohne Netzwerk: 42/42 bestanden. Das Java-Devcontainer-Image enthielt kein python3 (Exit 1). Der Python-Container löste die Ausführungsabhängigkeit. |
| `python -m unittest discover -s web -p test_server.py -v` | Mit TEST_JAR auf das gebaute JAR und Java 25 im PATH: eine vollständige Partie mit zweiter isolierter Sitzung, ungültigem Zug und unbekannter Sitzung bestanden. |
| `python scripts/smoke_jar.py build/libs/tictactest-1.4.0.jar` | Gegnerwahl und Partie über stdin bis zum X-Sieg bestanden. |
| `tofu -chdir=infrastructure fmt -check -recursive -diff` und `validate` | Bestehender Root formatiert und valide. |
| `node --check frontend/app.js`, Git Bash `bash -n` für gradlew, deploy/install.sh und infrastructure/runtime/provision.sh | Syntax gültig. Das statische Frontend benötigt keinen Compiler. |
| `actionlint -shellcheck= -pyflakes=` im lokalen Docker-Image auf allen vier Workflow-Dateien | Keine Findings. Optionale externe ShellCheck- und Pyflakes-Analyse ausgenommen. |
| `git status --short` | Ausschliesslich dieses neue Protokoll. |

## 1.1 – Grundlagen (324-1) · PASSED

Ziel und Änderung: die fünf Bestandteile, Prinzipien, Nutzen, Grenzen, Rollen und Kosten in docs/environments.md am Spiel erklären. Python prüfte die Abschnitts- und Themenanker (Exit 0). Inhalt mit deploy.yml, Release-Paketierung und Laufzeit verglichen. Gruppen- und Plenumsbeiträge sind offen ausgewiesen. Keine Fehler oder Infrastrukturänderungen.

## 1.2 – Umgebungsmatrix (324-1) · PASSED

docs/environments.md ergänzt. Python zählte 19 Kriterien mit je drei Umgebungswerten und einer Einordnung als Projekt oder Konzept (Exit 0). Fachlich geprüft: Gleichheit von Paket und Laufzeit, getrennte Zielkonfiguration, hypothetische Spieldaten und Verwechslungsprüfung. Keine Fehler oder Korrekturen.

## 1.3 – Szenarien (324-1) · PASSED

docs/environments.md um vier Fälle, Versionstabellen und Hotfix-Graph ergänzt. Vergleich mit release.yml, release_assets.py und beiden Deployment-Skripten bestätigt den bestehenden vollständigen Deployment-Fallback. Versionsverlauf, abgelehnte Tags und Rücksprungziel fachlich geprüft. Markdown-it erkannte vier Versionstabellen, Mermaid 11 parste und renderte den Git-Graph in headless Chrome (Node-Prüfung, Exit 0). Temporäre Prüfwerkzeuge liegen ausserhalb des Repositorys. Keine Fehler.

## 1.4 – Promotion und Prüfung 324-1 · PASSED

docs/environments.md enthält Regeln für normale Releases, Hotfix und Rollback mit Link auf das vorhandene Testkonzept. Markdown-it und Mermaid 11 unter Chrome renderten den Git-Graph und beide Ablaufdiagramme (Exit 0). Python bestätigte Tabellenköpfe, Themenanker und Linkziel. Die inhaltliche Kontrolle umfasste alle Teile und die Checkliste von 324-1. Der externe Gruppenvergleich und die Plenumsresultate bleiben als manuelle Ergänzung ausgewiesen. git diff --exit-code für Infrastruktur und Workflows war leer (0). Keine Korrektur erforderlich.

## 2.1 – Architekturwahl (324-2) · PASSED

docs/environments.md ergänzt. Gemeinsames Modul mit getrennten Roots und Backend-Keys gewählt. Gegen Workspaces auf Bedienfehler, Zielwerte, Wiederverwendung und Migration geprüft. Python-Inhaltsprüfung und Vergleich mit den bestehenden Root-Ressourcen und dem extern bereitgestellten Bucket bestanden (Exit 0). Entscheidung ist konzeptionell, die Migration ist ausstehend.

## 2.2 – Bestehende AWS-Umgebung und State sichern (324-2) · BLOCKED

**Erfolgskriterien.** Autoritativen State geschützt ausserhalb des Checkouts sichern, Ressourcen und IDs mit AWS abgleichen, URLs und Version live prüfen und den Ausgangsplan analysieren. Der aktive Root und seine Initialisierungsmetadaten verweisen beide auf S3.

| Prüfung | Ergebnis |
| --- | --- |
| Backend-Typ aus backend.tf und lokalen Initialisierungsmetadaten selektiv gelesen | Beide nennen S3. terraform.tfstate im Root umfasst 0 Byte. Ein erster JSON-Leseversuch auf dieser Datei schlug fehl. Die separate lokale Backup-Datei enthält 19 988 Byte und hat keinen bestätigten aktuellen Bezug zum Remote-State. |
| aws sts get-caller-identity, Standard-Credential-Chain sowie explizites Profil default | Exit 254, ExpiredToken. |
| aws sts get-caller-identity --profile learner-lab | Exit 254, InvalidClientTokenId. |
| tofu -chdir=infrastructure state list -no-color | Exit 1, STS 403 ExpiredToken. Keine autoritative Ressourcenliste erhalten. |

**Offen.** Aktuelle Ressourcen, URLs, Komponentenstände, gesicherter Remote-State und Ausgangsplan sind unverifiziert. Für die Fortsetzung eine aktive Sitzung des vorgesehenen Learner Labs lokal konfigurieren. Bei Wiederaufnahme STS und Konto-/Lab-Zuordnung prüfen, danach den S3-State in einen zugriffsbeschränkten Ordner ausserhalb von Repository und OneDrive sichern und die Sicherung validieren. Erst dann Bestand abgleichen und Plan auswerten. Die Planung einer State-Migration setzt diesen Nachweis voraus.

**Änderungen.** In diesem Schritt wurde ausschliesslich dieses Protokoll ergänzt. Der Git-Status am Haltepunkt zeigt zwei neue Dokumente, docs/environments.md und docs/implementation-progress.md. Alle getrackten Dateien entsprechen dem Ausgangsstand. Schritte 2.3–2.12 sowie Phasen 3 und 4 bleiben PENDING.

### Wiederaufnahme 2.2 · PASSED

Das Profil default aus der lokalen Credentials-Datei bestand den STS-Aufruf. Der Test mit head-bucket und expected-bucket-owner bestätigte die Kontoinhaberschaft am konfigurierten S3-Backend in us-east-1. Prozesslokal wurden alternative Credential-Umgebungsvariablen entfernt. Weder Backend noch Provider erzwingen das frühere Profil. Der Workspace ist default.

Die Originalbytes des S3-Objekts wurden mit s3api get-object in einen neuen, ausschliesslich für das Windows-Benutzerkonto berechtigten Ordner unter LocalAppData gesichert. Prüfsumme separat abgelegt. State-Pull und Sicherung stimmen in Lineage und Serial (1) überein. Speicherort für Wiederaufnahme: %LOCALAPPDATA%/TicTacTest-Backup-c7cc2700a46246e0a62c14bd832b6b51/original.tfstate.

State-Liste: fünf Datenquellen (AMI, Instanzprofil, Subnetz, Subnetze, VPC) und zehn verwaltete Ressourcen (EIP, EIP-Zuordnung, Instanz, Key Pair, Security Group, S3-Zugriffssperre, Verschlüsselung, Versionierung, SSM-Dokument und Association). Instanz läuft. Instanz-ID, öffentliche IPv4, Security Group und SSH-Key-Zuordnung wurden mit EC2 abgeglichen. Frontend, Terminal und beide Versionsendpunkte lieferten HTTP 200. Beide Komponenten melden 1.4.0. Eine echte Partie mit scripts/check_terminal.py endete mit CROSS-Sieg (Exit 0).

Der geschützte Ausgangsplan mit -detailed-exitcode ergab Exit 0 und zehn no-op-Aktionen. Der Refresh meldete abweichende berechnete Netzattribute der EIP/Instanz, Root-Volume-Metadaten sowie Tags bzw. Berechtigungsmetadaten bei Schlüssel, Security Group und SSM. Keine dieser Beobachtungen löste eine Änderung an AWS aus. Infrastruktur-IDs, URLs und Planinhalte verbleiben im geschützten Verzeichnis.

## 2.3 – Gemeinsames Infrastrukturmodul · PASSED

**Ziel und Änderung.** Die zehn Ressourcendefinitionen und fünf gemeinsamen Datenquellen liegen unter infrastructure/modules/tictactest. Der bisherige Root bleibt als staging-Einstieg erhalten. infrastructure/envs/prod ist der eigenständige zweite Root. Beide Roots liefern die öffentlichen Deployment-Outputs. prod verwaltet die Instanz über SSM und öffnet nur den Browserport. Die staging-Zuordnungen stehen in infrastructure/moved.tf. Angepasst wurden die Root-Konfiguration, das tfvars-Beispiel, der Architekturentscheid und die Quelldateireferenzen in zwei bestehenden Python-Tests. Die Assertionen zum Laufzeitverhalten blieben erhalten.

**Verifikation.** init mit bestehendem Provider und unveränderter Versionssperre sowie validate liefen für beide Roots mit Exit 0. Der erste rekursive Formatcheck fand Ausrichtungsunterschiede in der neuen lokalen prod-tfvars. Nach fmt bestand fmt -check -recursive. Beide endgültigen plan-Aufrufe mit -detailed-exitcode ergaben 2 (Änderungen geplant). Die geschützten Binärpläne und Planprotokolle liegen beim State-Backup. Python prüfte die JSON-Pläne und den SHA-256-Wert des Backups (Exit 0). Im Linux-Container bestanden alle 42 Infrastrukturtests. git diff --check bestand.

| Plan | Nachweis |
| --- | --- |
| staging | Alle zehn verwalteten Ressourcen mit bisheriger Adresse und identischer ID zugeordnet. Sechs In-place-Updates betreffen ausschliesslich Tags, einschliesslich der Tags des Root-Volumes. Vier no-op, null neue Ressourcen, null Ersetzungen, null Löschungen. Alle zehn bestehenden Outputs unverändert. |
| prod | Neun neue Ressourcen: Instanz, Security Group, EIP und Zuordnung, drei S3-Bucket-Einstellungen, SSM-Dokument und Association. Der Bucket selbst ist separat bereitzustellen. Eigener Backend-Key, eigener Artefakt-Bucket, kein EC2-Key-Pair und kein Port 22. Kein Apply ausgeführt. |

## 2.4 – staging-Migration · BLOCKED (Freigabe ausstehend)

**Bereit zur Entscheidung.** Der geprüfte staging-Plan schreibt die Adresszuordnung in den bestehenden S3-State und aktualisiert Tags von Instanz samt Root-Volume, EIP, Key Pair, Security Group, SSM-Dokument und SSM-Association. Planmässig bleiben URLs und laufender Dienst erhalten. Es entstehen keine zusätzlichen laufenden Ressourcen. Risiken sind ein Teilfehler bei Tag- oder State-Schreibzugriffen und eine zwischenzeitliche Änderung des Bestands. Bei Teilfehler zuerst State und AWS abgleichen und neu planen. Bei beschädigtem State steht die geschützte, verifizierte Sicherung bereit. Eine Wiederherstellung benötigt einen separaten Entscheid. Vor Ausführung Sitzung, aktuellen State und Plan erneut abgleichen, anschliessend IDs, Outputs, Versionsendpunkte und echte Terminalpartie prüfen. Ausstehend ist die ausdrückliche Freigabe für diesen staging-Plan. Keine Cloud-Migration und kein prod-Deployment ausgeführt. Alle folgenden Schritte sind PENDING.

### 2.4 – staging-Migration · PASSED

Die ausdrückliche Freigabe wurde angewendet. Der zuvor geprüfte Plan blieb unmittelbar davor bei zehn Ressourcen, sechs In-place-Updates, vier no-op, identischen IDs, unveränderten Outputs sowie null Create/Replace/Delete. Apply-Ausgabe: null hinzugefügt, sechs geändert, null zerstört. Der ursprüngliche S3-State-Download in LocalAppData blieb erhalten. Der neue State hat dieselbe Lineage, Serial 2 und 15 Ressourcen-/Datenquelleneinträge. Die zehn verwalteten Ressourcen-IDs stimmen mit der vorab gesicherten Version überein. Ein anschliessender OpenTofu-Plan hatte Exit 0 und meldete keine Änderungen. Web URL, Terminal URL und beide Versions-URLs sind unverändert und lieferten HTTP 200. Frontend und Backend melden 1.4.0. scripts/check_terminal.py spielte eine vollständige Partie über die echte ttyd-WebSocket-Verbindung bis CROSS gewinnt. Die erneute Linux-Ausführung der Infrastrukturtests ergab 42/42 bestanden.

## Auftrag 324-1 – Abschlussprüfung · PASSED mit offener manueller Ergänzung

Nutzerfokus 324-1 erneut vollständig am sieben Seiten umfassenden Original geprüft. docs/environments.md korrigiert: Diskussionsfragen explizit beantwortet, Web-App-Fehlerfälle ergänzt, widersprüchlichen aktuellen AWS-Status bereinigt und Hotfix-Tabellenrollen präzisiert. 19 Matrixkriterien, vier Szenariotabellen, drei Mermaid-Blöcke. Markdown-it und Mermaid-11-Render in Chrome bestanden. git diff --check bestanden. Originalcheckliste zeilenweise in docs/environments.md abgebildet. Nur Gruppendiskussion, Plenum und Fremdgruppenvergleich benötigen reale manuelle Beiträge. Keine AWS-Aktionen. 324-2 und 450-1 nicht fortgesetzt. Keine Git-Operation zum Veröffentlichen ausgeführt.

## Wiederaufnahme aller drei Aufträge

324-1: Gruppenbeiträge offen. 324-2: staging verifiziert. Letzter ausgewerteter prod-Plan mit neun Creates, kein Apply. GitHub-Konfiguration, Live-Prüfung und Isolation offen. 450-1: Testkonzept 2.0 lokal erweitert. Fünf leere Umsetzungseinträge gemäss Aufgabenblatt geprüft, git diff --check bestanden. Gesamtprüfung und Veröffentlichung offen.

Prod-Plan erneut mit AWS-Profil default berechnet und JSON ausgewertet. 9 Creates, 0 Changes, 0 Deletes, t2.micro. Der separate prod-Bucket fehlt laut Kontoinventar. Freigabe angefragt. Szenario C korrigiert und Spaltenzahl aller vier Versionstabellen geprüft. Testgruppen aus dem bisherigen Testkonzept übernommen und prod-Kapazitätsziel präzisiert.

Prod-Aufbau: Konto und vollständige Ressourcenänderungen gegen den geprüften Plan abgeglichen. Privaten Bucket erstellt, gespeicherten Plan erfolgreich angewendet. Nachplan Exit 0. App-Deployment und Isolation separat offen.
