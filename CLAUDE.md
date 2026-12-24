# Space Alert: Swift-Umbau

Die App erzeugt Missionen für das Brettspiel Space Alert und spielt sie als Ansagen ab. Die alte Objective-C-App wird in Swift neu aufgebaut, nicht Klasse für Klasse übersetzt.

## Aufbau

- `SpaceAlertSwift/`: neue SwiftUI-App
- `SpaceAlertSwiftTests/`: Tests mit Swift Testing (`@Test`, `#expect`)
- `Classes/`: alte Objective-C-App, nur als Referenz. Nicht ändern.

## Grundsatz: erst migrieren, dann ändern

- Die Swift-Version übernimmt zuerst die Logik des Originals unverändert, auch dort, wo sie fragwürdig ist. Logikänderungen kommen erst nach der Migration, jede für sich.
- Moderne Swift-Praxis ist erwünscht, wo sie das Verhalten nicht ändert: `Duration` statt Zeit-Ticks, Typen statt Strings, übergebene Abhängigkeiten, Tests.
- Lässt sich das Original nicht exakt nachbilden, die Abweichung in der Spezifikation unter „Umsetzung in Swift“ festhalten.
- Ideen für Logikänderungen nicht umsetzen, sondern in der Spezifikation unter „Spätere Änderungen“ sammeln.

## Dokumentation

- `docs/missionsgenerator.md`: Regeln und Testfälle des Missionsgenerators
- `docs/vergleich-android.md`: Vergleich mit der Android-App
- `docs/README.md`: Übersicht und Links zu Regelheft und Szenariokarten

Lies `docs/missionsgenerator.md`, bevor du am Missionsgenerator arbeitest. Referenz für die Logik ist der Objective-C-Code, die Spezifikation beschreibt ihn. Passen beide nicht zusammen, sag es, statt still einer Seite zu folgen.

## Regeln für den Missionsgenerator

- Kein UIKit, SwiftUI oder AVFoundation im Generator.
- Zeiten als `Duration`, im Code in Sekunden oder Millisekunden geschrieben. Die Spezifikation notiert sie in Sekunden. Das Original rechnet in Hundertstelsekunden, davon bleiben nur die Würfe in Schritten von 10 ms.
- Jeder Zufall kommt aus dem übergebenen `RandomNumberGenerator`.
- Sound-Längen werden von außen übergeben.
- Sounds immer über `SoundCue` ansprechen, nie über Dateinamen.
- Ereignisse als sortierte Liste speichern, nicht als Dictionary mit der Zeit als Schlüssel.
- Vor `Int.random(in:using:)` prüfen, dass der Bereich nicht leer ist.

## Grenzen

- `CLAUDE.md` und `docs/` gehören nur in den Fork `vallivh/SpaceAlertMissionGenerator`, nicht in das Original `jacob-davenport/SpaceAlert`. Pull Requests an das Original ohne diese Dateien stellen.
- Keinen Code aus der Android-App (`nibuen/SpaceAlertMissionGenerator`) oder aus `JSpaceAlertMissionGenerator` übernehmen oder übersetzen. Beide stehen unter GPL-3.0, dieses Repo unter MIT.
- Regelheft und Szenariokarten nicht ins Repo legen. Sie sind Material des Verlags. Links stehen in `docs/README.md`.
