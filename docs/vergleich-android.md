# Vergleich der Missionslogik: iOS und Android

Stand: 24.12.2026

Der iOS-Generator bleibt die bessere Basis für die Swift-Version. Er trifft die eingestellte Schwierigkeit immer genau und kommt ohne wiederholte Fehlversuche aus. Aus der Android-App lohnen sich drei Ideen: Zeitfenster je Bedrohungsart, eine echte Uhr und fest hinterlegte Missionen.

Den Android-Generator sollte man nicht direkt portieren, aus zwei Gründen:

- **Fehler:** Bei Standardeinstellungen fehlt in rund 72 % der Missionen eine geplante Bedrohung.
- **Lizenz:** Der Code steht unter GPL-3.0, das iOS-Repo unter MIT.

Verglichen wurden [SpaceAlert](https://github.com/jacob-davenport/SpaceAlert) (iOS, Commit bfb8959) und [SpaceAlertMissionGenerator](https://github.com/nibuen/SpaceAlertMissionGenerator) (Android, Commit 6d19c15). Der Android-Generator ist ein Port von [JSpaceAlertMissionGenerator](https://github.com/mkalus/JSpaceAlertMissionGenerator).

## Grundprinzip

iOS verteilt Punkte Schritt für Schritt nach festen Regeln, das Ergebnis ist immer gültig. Android würfelt zuerst eine Zusammensetzung aus, prüft sie danach und beginnt bei einem Verstoß von vorn, bis zu rund 100-mal.

| Aspekt | iOS | Android |
| --- | --- | --- |
| Zeiteinheit | 1/100 Sekunde | ganze Sekunden |
| Länge der Ansagen | aus der Audiodatei | fest im Code, z. B. 15 s je Bedrohung |
| Zufall | nicht reproduzierbar | Seed vorhanden, gilt aber nicht für Funkausfälle |
| Missionslänge | 7–14 min, exakt | 9–14 min als Untergrenze, bis zu 45 s länger |
| Kurze Missionen ohne Phase 3 | ja, bis 8 min | nur als feste Testmissionen |

## Phasen

Beispiel für eine Mission mit 10 Minuten:

| Phase | iOS | Android |
| --- | --- | --- |
| 1 | 205–241 s | 240–255 s |
| 2 | 180–226 s | 210–225 s |
| 3 | Rest bis genau 600 s | 150–165 s |

Bei längeren Missionen streckt Android alle Phasen anteilig. iOS verlängert Phase 1 und Phase 3, Phase 2 bleibt gleich.

## Bedrohungen

| Regel | iOS | Android |
| --- | --- | --- |
| Schwierigkeit | 1–16 Punkte | 1–14 Punkte, bei weniger als 5 Spielern 1 Punkt Abzug |
| Balance der Phasen | Punkte unterscheiden sich höchstens um 1 | Anzahl unterscheidet sich höchstens um 1 |
| Ernste externe Bedrohung | T+1 bis T+8, auf T+1 immer Zone Weiß | T+2 bis T+7 |
| Normale externe Bedrohung | T+1 bis T+8 | T+1 bis T+8 |
| Normale interne Bedrohung | T+1 bis T+8 | T+2 bis T+7 |
| Ernste interne Bedrohung | T+2 bis T+8 | T+3 bis T+6 |
| Anteil intern | aus der Zonenliste, höchstens 2 | 1–3 Punkte, nie zwei direkt nacheinander |
| Zonenwahl | gemischter Block, jede Zone kommt gleichmäßig dran | nie zweimal dieselbe, die nächste Zone ist aber zu 2/3 vorhersagbar |
| Doppelbedrohung (extern und intern auf einem Platz) | nein | optional |
| Unbestätigte Meldungen | nein | optional |

**Hinterhalt:** Beide erlauben höchstens einen pro Mission, auf T+4 oder T+8 und nur mit normalen externen Bedrohungen. Die Chance liegt bei 33 % (iOS) und 39 % (Android).

So wirkt sich das bei Schwierigkeit 8 und 10 Minuten aus, geplant vor den Fehlern im nächsten Abschnitt:

| Anteil der Missionen | iOS | Android |
| --- | --- | --- |
| 4 ernste Bedrohungen | 5 % | 9 % |
| 2 ernste Bedrohungen | 53 % | 20 % |
| keine ernste Bedrohung | 1 % | 8 % |
| Ernste interne Bedrohung außerhalb T+3 bis T+6 | 21 % | 0 % |

Android streut also stärker zwischen vielen kleinen und wenigen großen Bedrohungen. iOS liefert gleichmäßigere Missionen, aber öfter eine sehr späte interne Bedrohung.

## Daten, Transfers und Funkausfall

| Regel | iOS | Android |
| --- | --- | --- |
| Incoming data | genaue Anzahl, 0–5 | Zufall aus einem Bereich innerhalb 1–6 |
| Data transfer | genaue Anzahl, 0–10 | immer 3 oder 4, nicht einstellbar |
| Verteilung | festes Zeitfenster je laufender Nummer | je Phase begrenzt: 2–4 Datenereignisse in Phase 1 und 2, bis zu 3 in Phase 3 |
| Erster Transfer einer Phase | zufällig im Fenster | kurz nach der letzten Bedrohungswelle |
| Funkausfall gesamt | einstellbar, 0–100 s | fest 45–60 s vorgesehen |
| Einzelner Ausfall | 2–14 s | 9–20 s vorgesehen |

## Ablauf und Wiedergabe

Android hat den robusteren Ablauf, iOS den größeren Umfang nach der Mission.

| Aspekt | iOS | Android |
| --- | --- | --- |
| Uhr | zählt Timer-Ticks von 10 ms, kann nachgehen | berechnet die Zeit aus der Systemuhr |
| Überschneidung zweier Ansagen | die zweite bricht die erste ab | die zweite wartet, bis die erste fertig ist |
| Hintergrundsound | drei Stufen, wird lauter | eine Stufe |
| Aktionen in der Mission | früher Hyperraumsprung ab Phase 3 | nur Pause |
| Auswertung nach der Mission | geführt, Zug für Zug | keine |
| Feste Missionen | keine | 34, darunter 12 mit Doppelaktionen in der Standardstufe |
| Sprachen der Ansagen | sieben | nur Englisch |
| Trennung von Logik und Oberfläche | alles in einem View Controller | eigenes Paket, mit Tests |

## Fehler im Android-Generator

Die Zahlen stammen aus dem echten Kotlin-Code, der mit kleinen Platzhaltern für die Android-Klassen lief: 3.000 Missionen je Einstellung. Die App selbst lief nicht. Wo nichts anderes steht, gelten 9 Minuten, Schwierigkeit 8 und 5 Spieler.

| Fehler | Ursache | Häufigkeit |
| --- | --- | --- |
| Bedrohung auf T+4 fehlt, außer als Hinterhalt | Schleife in `PhasesGenerator.kt` endet bei T+3. Das Java-Vorbild läuft bis T+4. | 72 %, bei 14 Minuten und Schwierigkeit 14 immer |
| Ereignisse überschneiden sich | `checkTime` meldet am Missionsende immer „frei“. Der Fehler steckt schon im Java-Vorbild. | rund 80 %, bei 10 Minuten 66 % |
| Schlussansage fehlt | Ein anderes Ereignis landet auf derselben Sekunde und überschreibt sie. | rund 7 % |
| Funkausfall länger als vorgesehen | Der Rest wird falsch auf den letzten Block addiert, bis zu 40 s am Stück und 79 s gesamt. | rund 45 % über 60 s |
| Absturz im Generator | Doppelbedrohungen bei Schwierigkeit 1 | immer |

Die fehlende T+4-Bedrohung macht Missionen leichter als eingestellt. Ein Test im Repo lässt bis zu 2 fehlende Punkte zu und verdeckt den Fehler dadurch.

Die Überschneidungen verlieren meist keine Ansage, weil die Wiedergabe wartet. Ansagen kommen dann aber verspätet oder mitten im Funkausfall.

Mit korrigierter Schleife und korrigierter Prüfung gab es im Testlauf keine Überschneidungen mehr. Eine Bedrohung fehlte noch in höchstens 0,1 % der Missionen. Dafür passte manchmal nicht jeder Funkausfall in die Mission.

Der Hilfetext beschreibt unbestätigte Meldungen zudem umgekehrt zum Code. Im Code werden sie bei 5 Spielern zu normalen Bedrohungen und entfallen bei weniger Spielern. Das entspricht dem Regelheft.

## Abgleich mit den offiziellen Szenariokarten

Die Zeitfenster der Android-App passen genau zu den offiziellen Missionen. Verglichen wurden alle 16 Karten (S1-1 bis S2-8) mit den Missionsdaten im Android-Code. Alle Bedrohungen stimmen bei T-Zeit, Stärke, Zone und Uhrzeit überein.

| Bedrohung | Karten S1-3 bis S2-8 | Android | iOS-Original |
| --- | --- | --- | --- |
| Ernst, extern | T+2 bis T+7 | T+2 bis T+7 | T+1 bis T+8 |
| Normal, intern | T+2 bis T+7 | T+2 bis T+7 | T+1 bis T+8 |
| Ernst, intern | T+3 bis T+6 | T+3 bis T+6 | T+2 bis T+8 |

Das Regelheft nennt keine solchen Grenzen. In den Doppelaktions-Missionen der Android-App gelten sie nicht streng.

Bei fünf Missionen weichen andere Ereignisse von der Karte ab:

| Mission | Karte | Android |
| --- | --- | --- |
| Mission 3 | Funkausfall 8:15–8:25 | fehlt, wegen Überschneidung verworfen |
| Mission 8 | Funkausfall 8:50–9:10 | fehlt, im Code steht 8:40 |
| Mission 5 | Funkausfall 8:20–8:40 | endet 8:30 |
| Fortgeschrittene Simulation 2 | Funkausfall 2:00–2:15 | 15 s später |
| Simulation 1 | drei Schlussansagen | je 5 s früher |

In den Missionen 1 bis 8 dauert ein Funkausfall 5 bis 30 s, im Schnitt knapp 15 s, zusammen 45 bis 65 s je Mission. Die Ausfälle des iOS-Originals sind mit 2 bis 14 s zu kurz.

Von diesen acht Missionen haben zwei je 1 ernste Bedrohung, vier haben 2 und zwei haben 3. Das liegt näher an der iOS-Verteilung als an der stark gestreuten Android-Verteilung.

## Empfehlungen für die Swift-Version

Grundlage bleibt die Spezifikation [Missionsgenerator: Spezifikation und Testfälle](missionsgenerator.md). Die folgenden Punkte ergänzen sie.

**Schon bei der Migration einbauen**, weil sie das Verhalten nicht ändern:

1. **Echte Uhr.** Die Missionszeit aus `ContinuousClock` berechnen und Pausen abziehen. Fällige Ereignisse nach Zeit abfragen, nicht nach exakt getroffenem Tick.
2. **Gemessene Sound-Längen behalten.** Android nimmt für die Schlussansage 10 s an, die Datei dauert 13,2 s.
3. **Ein Zufallsgenerator für alles.** Auch Funkausfälle müssen den übergebenen Generator nutzen, sonst ist kein Seed reproduzierbar.
4. **Ereignisse als Liste speichern**, nicht als Dictionary mit der Zeit als Schlüssel. So kann kein Ereignis ein anderes überschreiben.

**Nach der Migration einbauen**, als Logikänderung. Zeitfenster und längere Funkausfälle stehen schon in der Spezifikation unter „Spätere Änderungen“:

- **Ansagen nie abbrechen.** Das Original stoppt den laufenden Sound, sobald der nächste startet. Später: Verspätet sich etwas, wartet die nächste Ansage. Nur Hintergrundsound und Rauschen dürfen sofort enden.
- **Zeitfenster je Bedrohungsart.** Sie vermeiden zum Beispiel ernste interne Bedrohungen auf T+7 und T+8. Umsetzung: iOS-Verteilung würfeln, Fenster prüfen, bei Verstoß neu würfeln, mit fester Obergrenze an Versuchen.
- **Längere Funkausfälle.** 5 bis 30 s je Ausfall statt 2 bis 14 s, wie auf den offiziellen Karten.

**Datenmodell jetzt vorbereiten, Funktion später:**

- **Feste Missionen.** Generator und feste Missionen liefern denselben Typ `MissionTimeline`. Die Wiedergabe kennt den Unterschied nicht. Feste Missionen überspringen die Platzprüfung, und ihre Zeiten kommen von den Szenariokarten, nicht aus der Android-App.
- **Doppelbedrohungen.** Ein Platz enthält eine Liste von Bedrohungen statt genau einer.
- **Unbestätigte Meldungen.** Ein Feld `isConfirmed` an der Bedrohung genügt. Der Punkt Abzug bei 4 Spielern steckt schon in den iOS-Voreinstellungen mit 7 statt 8 Punkten.

**Nicht übernehmen:**

- die Auswahl der Zonen, weil sie vorhersagbar ist
- die feste Anzahl der Transfers, weil iOS sie einstellbar macht
- das Auswürfeln der Zusammensetzung, weil die Missionen dadurch sehr ungleich werden

## Zusätzliche Testfälle

- [ ] Jede geplante Bedrohung steht genau einmal im Zeitplan, auch die auf T+4 und T+8
- [ ] Die Punkte im fertigen Zeitplan entsprechen genau der Schwierigkeit, ohne Toleranz
- [ ] Die Schlussansage ist in jeder Mission vorhanden
- [ ] Die Platzprüfung erkennt eine Kollision mit dem letzten Ereignis der Mission
- [ ] Die Summe der Funkausfälle überschreitet nie den eingestellten Wert
- [ ] Die niedrigste Schwierigkeit funktioniert mit allen Optionen
- [ ] Nach einer Pause stimmt die Missionszeit weiterhin

## Lizenz

Die Android-App steht seit Version 3.6.0 unter GPL-3.0 oder später, weil ihr Generator von einem GPL-Projekt abstammt. Wer Code daraus übersetzt, erstellt sehr wahrscheinlich ein abgeleitetes Werk und müsste die eigene App ebenfalls unter die GPL stellen. Das passt schlecht zu einer MIT-Lizenz und gilt auch für den App Store als problematisch.

Praktisch heißt das: die Regeln und Ideen aus diesem Dokument nutzen, den Kotlin- oder Java-Code aber nicht übertragen, auch nicht mit KI-Hilfe. Das ist keine Rechtsberatung. Vor einer Veröffentlichung sollte das jemand mit Fachkenntnis prüfen.
