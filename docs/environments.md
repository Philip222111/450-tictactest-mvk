# TicTacTest in dev, staging und prod

## 1. Weshalb eine zweite AWS-Umgebung?

Im heutigen Stand versorgt ein Release ein einzelnes AWS-Ziel. Das GitHub Environment hiess bisher `production`. Die bestehende Installation wurde inzwischen erfolgreich als `staging` uebernommen; die fruehere Aussage, sie solle erst migriert werden, ist damit ueberholt.

| Bestandteil | Bedeutung für eine laufende Partie |
| --- | --- |
| Infrastruktur | EC2 führt für die Web-Konsole das Spiel aus. nginx leitet die Terminalverbindung an ttyd weiter. Elastic IP und Security Group bestimmen die Erreichbarkeit. Ein privater S3-Bucket stellt die Deployment-Dateien bereit. |
| Konfiguration | Instanz-ID, Region, Bucket, öffentliche URL und Frontend-Konfiguration bestimmen das Ziel. Die systemd-Unit steuert den Konsolendienst. |
| Artefakte | Das veröffentlichte JAR enthält die Spielregeln. Das Frontend-ZIP enthält die statische Oberfläche. Ein Manifest und SHA-256-Prüfsummen identifizieren die Komponenten. |
| Daten | Jede JVM hält das Brett ihrer Sitzung im Speicher. Bei einem Neustart endet die Partie. Release-Dateien und Versionsinformationen haben einen anderen Lebenszyklus. |
| Berechtigungen | Spielende verwenden den Browser. Der Deployment-Job braucht S3- und SSM-Rechte. Der Betrieb verwaltet Infrastruktur, Logs und administrativen Zugang. |

**Fruehere Web-App-Auftraege.** Die lokale Spiel- und Web-Konsole konnte eine falsche Java-Laufzeit oder ungueltige Eingaben sichtbar machen. Sie prueft jedoch keine Cloud-Security-Group, keine tatsaechliche oeffentliche Route, kein WebSocket-Upgrade an nginx/ttyd und keine Berechtigung zum SSM-Deployment. Ein Fehler in einem dieser Uebergaenge kann auftreten, obwohl das JAR lokal funktioniert. Eine vorab nutzbare staging-Umgebung faengt solche Deployment- und Integrationsfehler ab. Sie verhindert weder fehlerhafte Spielregeln noch den Ausfall eines gemeinsam genutzten AWS-Kontos oder einen Fehler, der erst unter echter Nutzung auftritt.

**Isolation.** Ein falsches nginx-Routing kann das Terminal trotz erfolgreichem JAR-Test unbrauchbar machen. Auf staging bemerkt das die abnehmende Person beim ersten Zug. Ein unabhängiges prod bedient während der Korrektur weiterhin die Spielenden. Wer den gleichen Fehler auf prod erstmals ausprobiert, unterbricht möglicherweise echte Partien. Eine zweite Umgebung allein behebt weder Fehler im Minimax-Algorithmus noch einen Ausfall des gemeinsam verwendeten Lab-Kontos.

**Produktionsnähe (dev/prod parity).** Die Entwicklung prüft das JAR lokal mit Java 25. Ein lokaler Sieg prüft weder die öffentliche Security Group noch das WebSocket-Upgrade durch nginx oder den SSM-Zugriff. staging bildet diese Strecke mit der produktiven Laufzeit nach. Fachliche Abnahme und Betrieb bemerken Fehler dort vor der Freigabe. Auf prod bemerken sie der Betrieb über Erreichbarkeitsprüfungen und die Spielenden über abgebrochene oder fehlerhafte Partien.

**Build once, deploy many.** Der Release-Job erstellt JAR und ZIP einmal. Bei der Promotion wird genau das geprüfte Paket anhand von Tag und Prüfsummen ausgewählt. Zieladresse und Bucket kommen aus der Umgebung. Während die Abnahme v1.3.0 prüft, darf auf prod weiterhin v1.2.0 laufen.

**Aufwand und Nutzen.** Zwei EC2-Instanzen und öffentliche IPv4-Adressen beanspruchen zusätzliches Lab-Budget. Zwei Konfigurationen können auseinanderlaufen. Betrieb und Entwicklung müssen Ziel, Berechtigungen und deployte Komponentenstände pro Umgebung nachführen. Hinzu kommen Terminabsprachen, wenn Abnahme und Hotfix gleichzeitig staging benötigen. Für eine kurzlebige lokale Demonstration ohne externe Spielende und ohne Verfügbarkeitsanforderung genügt eine Umgebung.

**Gruppenarbeit und Plenum.** Als eigene Diskussionsgrundlage dienen drei Gründe: laufende Partien schützen, den echten Browserpfad prüfen und die Freigabe vom Erstellen des Releases trennen. Der zusätzliche Aufwand für getrennte Konfigurationen ist ein Gegenargument. Die tatsächlichen Gruppenantworten, drei priorisierten Gründe der Gruppe, Plenumsergebnisse und der Vergleich der Matrix mit einer anderen Gruppe sind nach der Durchführung manuell zu ergänzen.

## 2. Umgebungsmatrix

**Projekt** bezeichnet eine bestehende oder im Auftrag herzustellende Eigenschaft. **Konzept** bezeichnet eine Betriebsregel oder hypothetische Erweiterung. Die Umsetzung wird im Fortschrittsprotokoll nachgewiesen.

| Kriterium | dev | staging | prod | Geltung |
| --- | --- | --- | --- | --- |
| Zweck | Entwickeln und reproduzieren | Release technisch und fachlich abnehmen | Freigegebenes Spiel anbieten | Projekt |
| Benutzer | Entwicklung | Entwicklung, Test und ausgewählte Spielende | Spielende und Betrieb | Konzept |
| Ausführungsort | Lokal oder Devcontainer | Bestehendes AWS-Lab-Ziel | Zweites AWS-Lab-Ziel | Projekt |
| Infrastruktur | JVM und lokaler Webstarter | EC2 mit nginx/ttyd, EIP, privater Artefakt-Bucket, SSM | Gleicher Aufbau mit eigenen Ressourcen | Projekt |
| Artefakte | Lokales JAR oder Release für Vergleich | JAR und ZIP des veröffentlichten Tags | Dieselben geprüften Dateien | Projekt |
| Auslöser | Lokaler Start | Veröffentlichung eines gültigen Anwendungstags über Release-Workflow | Manueller Auftrag nach dokumentierter Freigabe | Projekt |
| Debug-Ausgaben | Für Entwicklung zuschaltbar | Intern zur Diagnose | Öffentlich ausgeschaltet | Konzept |
| Fehlermeldungen | Ursache und Stacktrace lokal | Technische Details im internen Log | Verständlicher Hinweis für Spielende, Details intern | Konzept |
| Log-Level | DEBUG bei Bedarf | INFO, befristet DEBUG für Analyse | INFO und schwerere Meldungen | Konzept |
| Daten und Verlust | Synthetische Spielstände verwerfbar | Nur synthetische Ranglisten und Partien, zurücksetzbar | Hypothetische gespeicherte Spielstände und Ranglisten erhalten | Konzept |
| Backups | Fixtures genügen | Reproduzierbare Testdaten | Versionierte Sicherungen und getesteter Restore vor Formatwechsel | Konzept |
| Zugriff | Eigener Rechner | Testgruppe spielt, Betrieb liest Logs und deployt | Öffentlichkeit spielt, Betrieb erhält begrenzte Adminrechte | Konzept |
| SSH | Lokal entbehrlich | Eigener Adminschlüssel und begrenzter Quellbereich | Eigener Adminschlüssel, enger Quellbereich oder nur SSM | Projekt |
| Infrastrukturgrösse | Rechner der Entwicklung | Lab-kompatible Micro-Instanz | Für Vergleich ebenfalls Micro, Anpassung nach Kapazitätsnachweis | Projekt |
| Abbau | Jederzeit | Nach Abstimmung und ausdrücklicher Freigabe | Nur geplanter Betriebsentscheid mit Wiederanlaufplan und Freigabe | Konzept |
| Erkennbarkeit | localhost | Eigene URL, Environment staging im Job, optional STAGING im Frontend | Eigene URL und Environment prod | Projekt |
| Secrets | Lokaler geschützter Zugriff | Zielwerte in staging, temporäre Lab-Credentials gemäss Deployment-Konzept | Zielwerte in prod, separate administrative Schlüssel | Projekt |
| Überwachung | Prozessausgabe | Prüfprotokoll pro Release für Frontend, WebSocket und Version | Erreichbarkeit und Störungen für Betrieb sichtbar | Konzept |
| Löschschutz | Entbehrlich | Eigener State und Prüfung des Plans | Eigener State, Planprüfung durch zweite Person | Konzept |

Für einen Kandidaten gelten dieselben Artefakt-Prüfsummen bei der Freigabe. Beide AWS-Ziele sollen dieselbe explizite AMI, Java-25-Laufzeit, ttyd 1.7.7, systemd-Unit und nginx-Konfiguration verwenden. Der Netzwerkpfad Browser → nginx → ttyd → JVM und die Regeln für HTTP/WebSocket müssen vergleichbar sein. Eine identische Instanzgrösse verbessert die Aussagekraft von Kapazitätstests.

IDs, IPs, DNS-Namen, Bucket, Schlüssel und State müssen getrennt sein. Unterschiede bei Instanzgrösse oder SSH-Quellnetzen sind Infrastrukturparameter. URLs und ein allfälliger STAGING-Hinweis stammen aus der Zielkonfiguration. Vor einer Testpartie öffnet die Testperson die im staging-Deployment hinterlegte URL und vergleicht Host und angezeigte Komponentenstände mit dem Deployment-Protokoll. Unklare Zuordnung stoppt den Test.

## 3. Vier Release-Szenarien

Die Tabellen sind Fallbeispiele. Ein Tag bezeichnet den logischen Release-Stand der Umgebung. Bei selektiven Deployments können unveränderte Komponenten ihren älteren Versionsmarker behalten. Der tatsächliche Komponentenstand gehört ins Deployment-Protokoll.

### A – Kandidat besteht die Abnahme

| Schritt | main | dev | staging | prod |
| --- | --- | --- | --- | --- |
| Ausgangslage | v1.2.0 | Entwicklung für 1.3 | v1.2.0 | v1.2.0 |
| PR geprüft und integriert | Kandidat 1.3 | Kandidat 1.3 | v1.2.0 | v1.2.0 |
| Tag v1.3.0, Build und Veröffentlichung | v1.3.0 | v1.3.0 | v1.3.0 automatisch deployt | v1.2.0 |
| Abnahme dokumentiert | v1.3.0 | Release-Artefakt 1.3.0 | v1.3.0 freigegeben | v1.2.0 |
| Betrieb promotet das geprüfte Paket | v1.3.0 | v1.3.0 | v1.3.0 | v1.3.0 |

Der Tag löst den Release-Build aus. Nach bestandenem Build, Tests und Veröffentlichung übernimmt staging die Release-Dateien. Nach dokumentierter Abnahme und Freigabe wählt der Betrieb denselben Tag und dieselben Prüfsummen für prod. Ein erneuter Build würde einen zusätzlichen, ungeprüften Kandidaten erzeugen.

### B – Abgelehntes Backend, nächste Freigabe mit Frontend

| Schritt | main | dev | staging | prod |
| --- | --- | --- | --- | --- |
| Ausgangslage | v1.2.0 | Backendänderung | v1.2.0 | v1.2.0 |
| Backend abgelehnt | v1.3.0 | Reproduktion 1.3 | v1.3.0 gesperrt | v1.2.0 |
| Korrektur integriert, Frontend fertig | Kandidat 1.4 | Release-Artefakt 1.4.0 | v1.3.0 gesperrt | v1.2.0 |
| Release und Abnahme | v1.4.0 | Release-Artefakt 1.4.0 | v1.4.0 freigegeben | v1.2.0 |
| Promotion | v1.4.0 | Release-Artefakt 1.4.0 | v1.4.0 | v1.4.0 |

prod braucht **JAR und Frontend-ZIP aus v1.4.0**. Seit seinem letzten Deployment haben sich beide Komponenten geändert. Selbst wenn ein Manifest gegenüber dem vorherigen Tag nur das Frontend markieren würde, fehlte prod das korrigierte Backend.

Im Checkout sucht `scripts/release_assets.py` den zuletzt veröffentlichten erreichbaren Vorfahren und vergleicht dessen Pfade mit dem neuen Tag. Eine Backendkorrektur unter src/main wird dabei ebenfalls markiert. Das Manifest allein beschreibt die Differenz zum tatsächlichen prod-Stand nur dann zuverlässig, wenn seine Basis dort läuft. Die bestehende Laufzeit in `infrastructure/runtime/deploy_release.py` prüft bereits den lokalen State-Tag gegen `previous_tag` und installiert bei Abweichung beide Komponenten. Manueller Force-Modus installiert ebenfalls beide. Diese Absicherung für jedes Ziel erhalten und beide Versionsendpunkte nach dem Deployment prüfen.

### C – Dringender Fix bei belegtem staging

| Schritt | main | dev | staging | prod |
| --- | --- | --- | --- | --- |
| Fehlerbericht | v1.3.0 + unfertige Commits | Arbeit an 1.4 | v1.3.0 in Abnahme | v1.2.0 |
| Branch ab prod-Tag | gleicher Stand | hotfix/1.2.1 ab v1.2.0 | v1.3.0 | v1.2.0 |
| Kandidat getaggt, Abnahme pausiert | gleicher Stand | v1.2.1 | v1.2.1 | v1.2.0 |
| Fix freigegeben und promotet | weiterhin v1.3.0 plus unfertige Commits | Release-Artefakt 1.2.1 | v1.2.1 geprüft | v1.2.1 |
| staging wiederhergestellt, Fix integriert | Entwicklung 1.4 mit Fix | Entwicklung 1.4 mit Fix | v1.3.0 für Diagnose, gesperrt | v1.2.1 |
| Neuer Kandidat mit Regressionstest | v1.4.0 mit Fix | Release-Artefakt 1.4.0 | v1.4.0 in neuer Abnahme | v1.2.1 |

**Strategiewahl.** Ein Fix direkt auf main wäre mit einem einzelnen Entwicklungszweig einfach nachzuführen. Ein Release von dessen Spitze würde aber unfertige Änderungen ausliefern. Deshalb beginnt der Patch am Commit des verifizierten prod-Tags v1.2.0. Auf `hotfix/1.2.1` werden Fehler und Regressionstest bearbeitet, VERSION und Changelog aktualisiert und der geprüfte Patch-Commit als v1.2.1 getaggt. Ein reiner Cherry-Pick in main ist möglich, verlangt jedoch eine Prüfung der fachlichen Gleichwertigkeit bei Konflikten. Bevorzugt wird ein Merge per PR mit Regressionstest und Erhalt der nächsten main-Version.

**Testort.** Ein koordiniertes Zeitfenster auf staging nutzt die vorhandene echte AWS-Strecke und vermeidet eine dritte Instanz. Dazu Kandidat und Prüfsummen der laufenden Abnahme festhalten, Abnahme pausieren, Patch testen und nach der Freigabe den vorherigen staging-Stand aus seinen Artefakten wiederherstellen. Laufende Testsitzungen müssen neu beginnen. Eine kurzlebige separate Testumgebung erhält die laufende Abnahme, beansprucht aber zusätzliche Ressourcen, Zugangskonfiguration und Budget. Für das Learner Lab ist das Zeitfenster die erste Wahl.

```mermaid
gitGraph
    commit id: "Produktionsbasis" tag: "v1.2.0"
    branch hotfix/1.2.1
    checkout main
    commit id: "Kandidat" tag: "v1.3.0"
    commit id: "Unfertige Arbeit"
    checkout hotfix/1.2.1
    commit id: "Fix und Regressionstest" tag: "v1.2.1"
    checkout main
    merge hotfix/1.2.1
    commit id: "Naechster Kandidat" tag: "v1.4.0"
```

Der Tag v1.3.0 bleibt unverändert. Er verliert die Berechtigung zur Promotion, weil ihm der produktive Fix fehlt. Soll die 1.3-Linie dennoch erscheinen, braucht sie einen neuen Patch-Tag mit übernommenem Fix und frischer Abnahme. Beim nächsten Release müssen Regressionstest und Integration des Fixes nachgewiesen sein.

**Grenze des heutigen Workflows.** release.yml verlangt, dass der Tag-Commit Vorfahr von origin/main ist. Ein eigenständiger Hotfix scheitert vor dem Merge. VERSION und datierter Changelog-Abschnitt mit Added, Changed und Fixed müssen zum Patch-Tag passen. Beim Rückführen sind konkurrierende Versionsnummern und Changelog-Einträge aufzulösen. Ein Veröffentlichungszeitpunkt oder die GitHub-Markierung «Latest» identifiziert weder die richtige Release-Linie noch den produktiven Stand. Die spätere Pipeline muss Patch-Herkunft, Zieltag und Freigabe explizit prüfen.

### D – Fehler nach Promotion

| Schritt | main | dev | staging | prod |
| --- | --- | --- | --- | --- |
| Fehler nach Promotion | v1.4.0 | Reproduktion 1.4 | v1.4.0 | v1.4.0 gestört |
| Rücksprungziel geprüft | v1.4.0 | Diagnose | v1.4.0 | v1.4.0 |
| Kompatibler Rollback, Beispiel nach C | v1.4.0 | Wiederherstellung des freigegebenen Artefakts 1.2.1 | v1.4.0 | v1.2.1 |
| Korrektur geprüft | v1.4.1 | v1.4.1 | v1.4.1 freigegeben | v1.2.1 |
| Freigegebener Fix | v1.4.1 | v1.4.1 | v1.4.1 | v1.4.1 |

Ein Rollback eignet sich, wenn ein früherer, nachweislich freigegebener und kompatibler Release den Dienst wiederherstellt. v1.3.x kommt nur infrage, wenn genau dieser Patch freigegeben war und sämtliche weiterhin nötigen Fixes enthält. In der Fallfolge B/C ist v1.3.0 gesperrt. Die Auswahl fällt hier auf den früher produktiven Hotfix v1.2.1.

Der Betrieb dokumentiert Störung, Zieltag, Kompatibilität und Entscheid. Beide geprüften Zielartefakte explizit auf prod einspielen, Vorwärts-Differenz aus dem Manifest übergehen, Prüfsummen, Frontend, Versionsendpunkte und eine Terminalpartie kontrollieren. Das ist meist schneller als eine neue Korrektur mit Abnahme. Der Rücksprung entfernt auch spätere Funktionen und beendet möglicherweise Sitzungen. Ein Hotfix ab dem betroffenen produktiven Stand ist nötig, wenn frühere Stände den Fehler ebenfalls haben oder das Zurücksetzen Daten beschädigen würde.

Bei hypothetisch geänderten Spielstandformaten zuerst die Lesbarkeit mit der alten Version klären. Ein Daten-Restore kann neuere Partien verlieren und verlangt einen gesonderten Entscheid samt Sicherung. Bei inkompatiblen Daten und fehlendem verlustfreiem Rückweg den Fehler vorwärts korrigieren.

## 4. Verbindlicher Ablauf

Die folgenden Regeln gelten als Entwurf für die späteren Promotion-Jobs. Die konkreten messbaren Kriterien, Verantwortlichen und Abnahmeprotokolle gehören ins [Testkonzept](../TESTKONZEPT.md), das in Auftrag 450-1 erweitert wird.

```mermaid
flowchart TD
    dev["dev: lokal entwickeln und testen"] --> pr{"PR und CI bestanden?"}
    pr -->|Nein| dev
    pr -->|Ja| main["In main integrieren"]
    main --> tag{"Version und Changelog freigegeben?"}
    tag -->|Ja| build["Anwendungstag setzen und Release bauen"]
    build --> assets{"Tests und Paketprüfung bestanden?"}
    assets -->|Ja| staging["Release automatisch nach staging deployen"]
    staging --> accept{"Technische und fachliche Abnahme bestanden?"}
    accept -->|Nein| reject["Tag sperren und auf dev korrigieren"]
    accept -->|Ja| approval{"Freigabe für diesen Tag dokumentiert?"}
    approval -->|Ja| prod["Identische Release-Artefakte manuell nach prod"]
    approval -->|Nein| hold["Auf staging belassen"]
    tag -->|Nein| holdTag["Tag zurückstellen"]
    assets -->|Nein| stopBuild["Veröffentlichung stoppen"]
```

Entwicklung erfolgt auf Arbeitsbranches. Ein geprüfter PR gelangt nach main. Reguläre Anwendungstags folgen `vMAJOR.MINOR.PATCH` und zeigen auf einen geprüften main-Commit mit passender VERSION und Changelog-Eintrag. Ein veröffentlichter Tag ist unveränderlich. Devcontainer-Tags lösen kein Anwendungsdeployment aus. Nur veröffentlichte Pakete mit gültigen Prüfsummen dürfen weiter. Die Zielumgebung und ihr tatsächlich installierter Stand sind vor jedem Deployment festzustellen.

```mermaid
flowchart TD
    report["Fehlerbericht aus prod"] --> base["Aktiven Tag und Komponenten prüfen"]
    base --> branch["hotfix/MAJOR.MINOR.PATCH vom prod-Tag"]
    branch --> fix["Fix und Regressionstest, neuer Patch-Tag"]
    fix --> window["staging-Abnahme pausieren und Stand festhalten"]
    window --> verify{"Patch auf staging geprüft und freigegeben?"}
    verify -->|Nein| deny["Patch sperren, Korrektur mit neuem Tag"]
    verify -->|Ja| deploy["Patch-Artefakte nach prod übernehmen"]
    deploy --> smoke["Versionen und Spiel prüfen"]
    smoke --> restore["Vorherigen staging-Stand wiederherstellen"]
    smoke --> mergeFix["Fix per PR nach main zurückführen"]
    mergeFix --> next["Nächsten Kandidaten mit Regressionstest abnehmen"]
    restore --> next
```

Eine fehlgeschlagene prod-Prüfung eröffnet den Störungsprozess aus Szenario D. Für jede Rücknahme müssen ein freigegebener kompatibler Zieltag, seine Artefakte und der frühere Betriebsnachweis vorliegen. Auch ein manueller Re-Deploy muss die Sperrliste berücksichtigen. Zum Abschluss werden die tatsächlich laufenden Komponenten, die Erreichbarkeit und eine funktionierende Web-Konsole dokumentiert.

## 5. Architekturentscheid für staging und prod

| Gesichtspunkt | Gemeinsames Modul mit getrennten Root-Verzeichnissen | Gemeinsamer Root mit Workspaces |
| --- | --- | --- |
| State-Isolation | Jeder Root erhält einen eigenen Backend-Key und eine eigene Initialisierung. Vor dem Plan Root und Key prüfen. | Jeder Workspace hält eigenen State. Der aktive Workspace im Arbeitsverzeichnis entscheidet über das Ziel. |
| Wiederverwendung und Wartung | Ein Modul enthält EC2, EIP, Netzwerkzugriff, S3-Einstellungen und SSM. Zwei kleine Roots übergeben Zielwerte und exportieren Outputs. | Eine Root-Konfiguration für beide. Werte müssen dem aktiven Workspace sicher zugeordnet werden. |
| Versehentlicher Destroy | Im falschen Root würde der Plan dessen Ressourcen entfernen. Expliziter Pfad, getrennte Berechtigungen und Prüfung von Umgebung, IDs und Plan begrenzen das Risiko. | Ein vergessener Workspace-Wechsel kann trotz korrektem Verzeichnispfad prod treffen. Ein Workspace allein beschränkt keine AWS-Rechte. |
| Migration des Bestands | Den bisherigen Backend-Key für staging beibehalten. Der Wechsel von Root-Ressourcen ins Kindmodul ändert Adressen. Deklarative moved-Blöcke für jede betroffene Adresse im staging-Root vorsehen und gegen gesicherten State planen. | Im bisherigen default-Workspace könnten Adressen bleiben. Beim Wechsel auf einen benannten staging-Workspace ist dessen leerer State explizit und kontrolliert zu initialisieren. |
| Konfiguration und Schutz | Nur Schlüssel, Zielnamen, Kapazität, Netzwerkparameter und Backend-Ziel variieren. prod erhält eigenes Deployment-Ziel und eigene Zugangsregeln. | Abweichungen über Workspace und Variablen verwalten. Zusätzliche Prüfung nötig, damit prod-Werte nicht mit einem staging-State kombiniert werden. |

**Entscheid.** Das gemeinsame Modul liegt in `infrastructure/modules/tictactest`. Der bestehende Root `infrastructure/` wird zum staging-Root, `infrastructure/envs/prod/` ist der zweite Root. Der bisherige Aufrufpfad, die lokale Backend-Konfiguration und der S3-Key fuer staging bleiben dadurch erhalten. Die explizite Umgebung im Pfad passt zur späteren Auswahl im Synchronisationsskript. Getrennte Keys schützen vor gegenseitiger State-Verwaltung. Gemeinsame Lab-Infrastruktur wie das Instanzprofil wird weiterhin lesend referenziert. Jeder Artefakt-Bucket braucht ein eigenes Ziel, weil der bestehende Code die Einstellungen eines separat angelegten Buckets verwaltet. Ein Root-Pfad allein schützt prod bei gemeinsam genutzten AWS-Credentials nicht vor Fehlbedienung.

Vor dem Umbau wurden S3-Backend-Typ, State-Key, Ressourcenadressen und externe Abhaengigkeiten am tatsaechlichen Bestand bestaetigt. Der gepruefte staging-Plan erhielt die bisherigen Instanz- und EIP-IDs; es gab keine Ersetzungen. Jede kuenftige geplante Ersetzung erfordert Ursachenanalyse vor einer Freigabe. Fuer prod ist ein eigener, leerer State Voraussetzung.

### Konfiguration und Betriebsstand vom 2. Dezember 2026

Die ursprüngliche Installation läuft mit Frontend und Backend 1.4.0. Eine Partie über das öffentliche Terminal wurde vor der Migration erfolgreich abgeschlossen. Die State-Sicherung und der Referenzplan liegen ausserhalb des Repositorys. Das Fortschrittsprotokoll enthält die Prüfergebnisse.

| Einstellung | staging | prod |
| --- | --- | --- |
| Root relativ zum Repository | `infrastructure` | `infrastructure/envs/prod` |
| S3-State | Bisheriger Key im bestehenden State-Bucket | Gleicher State-Bucket, eigener Key `tictactest/prod/terraform.tfstate` |
| Ressourcen und Parameter | Vorhandene Instanz, AMI, Schlüssel und freigegebene Netze aus lokalen tfvars | Eigene Instanz und EIP. Aktueller Plan verwendet dieselbe AMI und Instanzgrösse. Kein EC2-Schlüssel und keine eingehende SSH-Regel. Administration über SSM. |
| Artefakt-Bucket | Bestehender privater Bucket | Eigenständiger Name aus prod-Präfix, AWS-Konto und Region. Wie beim bisherigen Lab-Deployment ist dessen Bereitstellung Voraussetzung für den Aufbau. |
| Namen | Änderbare Name-Tags auf Instanz und EIP bezeichnen staging. Die physischen Namen von Schlüssel, Security Group und SSM-Dokument behalten ihren historischen Präfix, um Ersetzungen zu vermeiden. | Eigener prod-Präfix und Environment-Tag auf tagfähigen Modulressourcen. |

Beide Roots erben den AWS-Provider ihres jeweiligen Aufrufkontexts. In diesem Lab wird das lokale Profil default verwendet. staging nutzt seine vorhandene S3-Backend-Konfiguration. Für einen neuen Checkout die lokale Konfiguration anhand von backend.tf.example mit den geprüften Werten des bestehenden Backends einrichten. In prod ist der Key fest in backend.tf definiert. Bucket und Region beim Initialisieren angeben. Pro Root eigene lokale terraform.tfvars verwenden. Die prod-Eingaben sind Region, AMI, Instanztyp und optional bestehendes Subnetz und erlaubte Web-Netze. Die Konfiguration referenziert gemeinsame Netz- und IAM-Infrastruktur lesend.

Die staging-Migration wurde nach State-Sicherung und Planpruefung erfolgreich abgeschlossen. Alle zehn bestehenden Ressourcen-IDs blieben erhalten; es gab keine Neuerstellungen, Ersetzungen oder Loeschungen. Der aktuelle prod-Plan umfasst neun Neuanlagen und wurde nicht angewendet; der Aufbau erfordert eine gesonderte Freigabe. [OpenTofu moved blocks](https://opentofu.org/docs/language/modules/develop/refactoring/) und [OpenTofu state mv](https://opentofu.org/docs/cli/commands/state/mv/)

## 324-1 – Checkliste und Status · PASSED mit manuellen Ergänzungen

Originalaufgabe: PDF 324-1, sieben Seiten. Die vollständigen Diskussionsfragen, Szenarien und Checkliste wurden gegen docs/environments.md abgeglichen.

| Originalanforderung | Nachweis | Ergebnis |
| --- | --- | --- |
| Begriff Umgebung und Infrastruktur, Konfiguration, Artefakte, Daten, Berechtigungen | Abschnitt 1 und Tabelle | Erfüllt |
| Gründe und Grenzen einer zweiten Umgebung anhand der Web-App-Arbeit; lokal testen; nicht auf prod testen | Abschnitt 1, fachliche Antworten | Erfüllt |
| Nutzer und Beobachtung von Fehlern auf staging/prod | Abschnitt 1 | Erfüllt |
| Mindestens drei Nachteile und Beispiel, wann eine Umgebung genügt | Kosten, Drift, Zielverwechslung und Terminaufwand; lokale Demonstration | Erfüllt |
| Isolation, dev/prod parity, build once/deploy many, Promotion, verschiedene Versionen | Abschnitt 1 | Erfüllt |
| Vollständige Matrix dev/staging/prod nach Vorlage | Abschnitt 2 mit 19 Kriterien | Erfüllt |
| Mindestens zwei eigene Matrixzeilen; Projekt/Konzept unterschieden | Überwachung, Löschschutz, Secrets, Backups; letzte Spalte Geltung | Erfüllt |
| hypothetische Spielstände/Rangliste; staging/prod gleich und verschieden; prod-Verwechslung vermeiden | Abschnitt 2 nach Tabelle | Erfüllt |
| A bis D, pro Szenario eine Tabelle mit Schritt/main/dev/staging/prod | Vier Tabellen mit identischen Spalten | Erfüllt |
| A: v1.3, Tag, Deployment, Abnahme, Freigabe, gleiches Artefakt | Abschnitt 3A | Erfüllt |
| B: abgelehntes Backend, v1.4 enthält Korrektur, Zielkomponenten und tatsächliche Release-Basis | Abschnitt 3B und Bestandsanalyse | Erfüllt |
| C: prod-Basis, Hotfix-Branch/Version/Tag, Testoptionen, staging-Wiederherstellung und Rückführung | Abschnitt 3C und Git-Graph | Erfüllt |
| C: zwei Strategien und bestehende Workflow-/Changeloggrenze | Abschnitt 3C | Erfüllt |
| D: Rollback/Hotfix, Tempo, Risiken, Artefakte, Basis und Datenformat | Abschnitt 3D | Erfüllt |
| Promotion- und Hotfix-Diagramm sowie Regeln und Verweis auf 450-1 | Abschnitt 4, zwei Flowcharts | Erfüllt |
| Drei Gründe der Gruppe, Plenum, Vergleich mit anderer Gruppe | Als noch nicht durchgeführt ausgewiesen | Manuell ergänzen |

**Manuell vor der Abgabe.** Die Klasse bzw. Gruppe muss die drei wichtigsten gemeinsam vorgestellten Gründe und einen zusätzlichen Aufwandpunkt in Abschnitt 1 eintragen. Nach dem Vergleich der Matrix mit einer anderen Gruppe deren abweichende Entscheidungen und die begründet übernommenen Ergänzungen eintragen. Tatsächliche Diskussionsergebnisse werden hier nicht vorweggenommen.

**Technische Sichtprüfung.** Markdown-it parste die vollständige Datei und erkannte alle vier Szenario-Versionstabellen. Mermaid 11 parste und renderte den Git-Graph sowie beide Ablaufdiagramme in Chrome. `git diff --check` bestand. Die schon erfolgreichen Infrastrukturtests und der Live-Nachweis der staging-Migration bleiben gemäss Nutzerauftrag gültige Nachweise; AWS wurde in dieser Prüfung nicht verändert.

**Abgabestatus.** Inhaltlich vollständig und konsistent vorbereitet. Die Dokumentdatei ist abgabebereit, sobald die oben genannten echten Gruppen- und Plenumsergebnisse manuell ergänzt sind. Es wurden weder Commit noch Merge oder Push erstellt.
