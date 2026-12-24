# Missionsgenerator: Spezifikation und Testfälle

Stand: 24.12.2026

Der Generator macht aus fünf Einstellungen und den Sound-Längen einen fertigen Zeitplan. Er braucht weder UIKit noch AVFoundation und lässt sich deshalb vollständig testen. Grundlage ist `setupMission` in `RunningViewController.m` aus dem Repo [SpaceAlert](https://github.com/jacob-davenport/SpaceAlert).

## Aufbau dieses Dokuments

Die Swift-Version übernimmt zuerst die Logik des Originals unverändert. Danach folgen Logikänderungen, jede für sich.

- **Regeln** beschreiben das Verhalten des Originals. Danach richtet sich die Migration.
- **Umsetzung in Swift** listet technische Unterschiede, die sich nicht vermeiden lassen oder bessere Praxis sind. Am Verhalten ändern sie nichts Spürbares.
- **Spätere Änderungen** sammelt Korrekturen und neue Regeln für die Zeit nach der Migration, mit eigenen Testfällen.

Abgehakte Testfälle sind in `SpaceAlertSwiftTests/` umgesetzt.

## Schnittstelle

Zeiten sind im Code `Duration`. Dieses Dokument notiert sie in Sekunden (s), mit Komma als Dezimaltrennzeichen. Das Original rechnet intern in Hundertstelsekunden: Im Code steht dort zum Beispiel 20500 für 205 s. Der Name `missionMilliSeconds` im Original ist deshalb irreführend.

`r(x)` steht für eine zufällige Dauer von 0 bis unter `x`, in Schritten von 0,01 s. `r(36 s)` liefert also 0 bis 35,99 s.

| Eingabe | Bereich | Bedeutung |
| --- | --- | --- |
| `missionLength` | 7–14 | Minuten |
| `threatLevel` | 1–16 | Summe der Bedrohungspunkte |
| `incomingData` | 0–5 | Anzahl „Incoming data“ |
| `dataTransfer` | 0–10 | Anzahl „Data transfer“ |
| `communicationsDown` | 0–100 | Sekunden Funkausfall insgesamt |
| `duration(sound)` | `Duration` | Länge eines Sounds, von außen übergeben |
| Zufallsgenerator | – | `inout some RandomNumberGenerator`, im Test mit Seed |

Die Bereiche entsprechen den Schiebereglern in `SetupViewController.xib`. Die Sound-Längen gehören zu den Eingaben, weil sie bestimmen, wo noch Platz ist. „Data transfer“ dauert je nach Sprache zwischen 9,1 und 13,5 Sekunden.

**Ausgabe** ist eine `Mission` aus `MissionGenerator.generate(settings:soundDuration:using:)`:

- Ereignisse als nach Zeit sortierte Liste mit Zeitpunkt, Art und Sounds. Die Art ist ein `enum` ohne übersetzten Text. Ereignisse mit gleichem Zeitpunkt behalten die Reihenfolge, in der sie entstanden sind.
- Bedrohungen mit T-Nummer, Stärke, Zone, Zeitpunkt und Hinterhalt, für die spätere Auswertung
- Phasengrenzen `p2`, `p3` und `end`
- entfallene Ereignisse, siehe „Umsetzung in Swift“
- belegte Bereiche, nur für Tests und Fehlersuche. Der Player braucht sie nicht.

**Voreinstellungen** aus dem Setup-Bildschirm, praktisch als Testeingaben:

| Mission | Länge | Bedrohung | Daten | Transfers | Funkausfall |
| --- | --- | --- | --- | --- | --- |
| Training | 7 | 3 | 2 | 2 | 0 |
| Standard, 4 Spieler | 10 | 7 | 2 | 3 | 45 |
| Standard, 5 Spieler | 10 | 8 | 2 | 3 | 45 |
| Advanced, 4 Spieler | 14 | 10 | 2 | 6 | 50 |
| Advanced, 5 Spieler | 14 | 12 | 2 | 6 | 50 |
| Lone Wolf | 10 | 7 | 0 | 0 | 0 |

## Regeln: Phasen und feste Ansagen

Eine Mission mit höchstens 8 Minuten ist **kurz**. Sie hat nur Bedrohungen in Phase 1 und keine Ansagen zu Phase 3.

Phasengrenzen in Sekunden:

1. `p2 = 205 + r(36 s)`
2. `p3 = p2 + 180 + r(46 s)`
3. `end = missionLength × 60`
4. Ab 11 Minuten: `p2` und `p3` jeweils um `(missionLength − 10) × 20` erhöhen. Phase 2 bleibt dadurch gleich lang.

Auch kurze Missionen berechnen `p3`. Es dient dort als Fenstergrenze für Daten, Transfers und Hintergrundsound und kann nach `end` liegen.

| Ereignis | Zeitpunkt | Sounds | Kurz? |
| --- | --- | --- | --- |
| Phase 1 beginnt | 0 | `begin_first_phase` | ja |
| Phase 1 endet in 1 Minute | p2 − 63 | `first_phase_ends_in_1_minute` | ja |
| Phase 1 endet in 20 Sekunden | p2 − 23 | `first_phase_ends_in_20_seconds` | ja |
| Phase 1 endet in 7 Sekunden | p2 − 10 | `first_phase_ends`, `second_phase_begins` | ja |
| Phase 2 beginnt | p2 − 3 | nur Text | ja |
| Phase 2 endet in 1 Minute | p3 − 63 | `second_phase_ends_in_1_minute` | nein |
| Phase 2 endet in 20 Sekunden | p3 − 23 | `second_phase_ends_in_20_seconds` | nein |
| Phase 2 endet in 7 Sekunden | p3 − 11 | `second_phase_ends`, `third_phase_begins` | nein |
| Phase 3 beginnt | p3 − 3 | nur Text | nein |
| Mission endet in 1 Minute | end − 60 | `operation_ends_in_1_minute` | ja |
| Mission endet in 20 Sekunden | end − 20 | `operation_ends_in_20_seconds` | ja |
| Mission endet in 7 Sekunden | end − 7 | `operation_ends` | ja |
| Mission beendet | end | nur Text | ja |

**Belegte Bereiche:** Jede Ansage belegt die Zeit von ihrem Start bis zum Ende des letzten Sounds. Mehrere Sounds laufen nacheinander, jeder zählt mit `Dauer + 0,1 s`. Reine Textereignisse belegen nichts, Alarmsounds (`red_alert_1` bis `red_alert_3`) ebenfalls nicht.

Beim Abspielen stoppt jeder neue Sound den gerade laufenden. Überschneiden sich zwei Sounds, wird der frühere abgeschnitten.

## Regeln: Bedrohungen verteilen

Es gibt acht Plätze, T+1 bis T+8. T+1 bis T+4 gehören zu Phase 1, T+5 bis T+8 zu Phase 2. Ein Platz mit 1 Punkt ist eine normale Bedrohung, mit 2 Punkten eine ernste.

1. Kurze Missionen: `threatLevel` auf höchstens 4 begrenzen und nur T+1 bis T+4 verwenden.
2. Maximum pro Platz: 2 Punkte bei `threatLevel` über 4, sonst 1 Punkt. Bei 16 sind alle Plätze ernst.
3. Den ersten Punkt zufällig auf einen der acht Plätze legen.
4. Jeden weiteren Punkt abwechselnd in die andere Phase legen, dort auf einen zufälligen Platz. In kurzen Missionen entfällt der Wechsel.
5. Ist der Platz voll, neu würfeln, in derselben Phase.

## Regeln: Zonen

1. Zwei Blöcke bilden, die jeweils intern, weiß, rot und blau genau einmal enthalten, und jeden Block mischen. In kurzen Missionen fehlt „intern“, ein Block hat dann drei Einträge.
2. Blöcke aneinanderhängen. Sind Eintrag 4 und 5 gleich, Eintrag 5 mit Eintrag 6 tauschen. Die Prüfung gilt auch für kurze Missionen, obwohl die Blockgrenze dort zwischen Eintrag 3 und 4 liegt.
3. Die besetzten Plätze von T+1 an durchgehen und jeweils den vordersten Eintrag entnehmen.
4. **Ausnahme T+1:** Ist T+1 ernst und der vorderste Eintrag nicht weiß, bekommt T+1 die Zone Weiß. Entnommen wird dann das erste „weiß“ ab Eintrag 2, der vorderste Eintrag bleibt stehen.

## Regeln: Zeitpunkt der Bedrohungen

`k` zählt die besetzten Plätze innerhalb der Phase, beginnend bei 0.

- Phase 1: `(2k + 1) × p2 / 16 + r(10 s)`
- Phase 2: `p2 + (2k + 1) × (p3 − p2) / 16 + r(10 s)`

**Hinterhalt:** Statt der Formel gilt `Phasenende − 50 + r(10 s)`, wenn alles zutrifft:

- der Platz ist T+4 oder T+8
- die Bedrohung ist normal und nicht intern
- es gab in dieser Mission noch keinen Hinterhalt
- die Mission ist nicht kurz
- ein Wurf mit Wahrscheinlichkeit 1/3 gelingt

**Sounds:** `alert`, Ansage, `repeat`, Ansage. Die Ansage besteht aus `time_t_plus_N`, dann `threat` oder `serious_threat`, dann `zone_white`, `zone_red` oder `zone_blue`. Bei internen Bedrohungen folgt auf `time_t_plus_N` nur `internal_threat` oder `serious_internal_threat`.

## Regeln: freien Platz suchen

Daten, Transfers und Funkausfälle liegen an zufälligen Stellen in einem Fenster `[a, b]`. Sie dürfen keinen belegten Bereich berühren.

1. `t = a + r(b − Dauer − a)` würfeln. Gesucht wird mit der reinen Sound-Länge, ohne den Zuschlag von 0,1 s.
2. Kollision mit einem Bereich `[x, y]` besteht, wenn `t + Dauer ≥ x` und `t ≤ y`. Gleichheit zählt also als Kollision.
3. Bei Kollision neu würfeln. Nach 22 erfolglosen Versuchen entfällt das Ereignis ersatzlos. Swift sucht hier anders, siehe „Umsetzung in Swift“.
4. Bei Erfolg den Bereich sofort als belegt eintragen, nun mit `Dauer + 0,1 s`.

Die Fenster werden nicht auf `end` begrenzt. Ereignisse können also nach dem Missionsende liegen und werden dann nie abgespielt.

Die Reihenfolge ist wichtig: erst feste Ansagen und Bedrohungen, dann Daten, dann Transfers, zuletzt Funkausfälle.

## Regeln: Daten und Transfers

Bei Anzahl `n` werden die ersten `n` Zeilen der jeweiligen Tabelle abgearbeitet. Feste Grenzen in Sekunden.

| Incoming data Nr. | von | bis |
| --- | --- | --- |
| 1 und 2 | 0,3 | p2 |
| 3 und 4 | p2 | p3 |
| 5 | p3 | end |

| Data transfer Nr. | von | bis |
| --- | --- | --- |
| 1 | p2 | p3 |
| 2 | 240 | p2 + 240 |
| 3 | 120 | p2 + 120 |
| 4 und 5 | p3 | end |
| 6 | p2 | p3 |
| 7 | 120 | p2 + 240 |
| 8 | 120 | p3 |
| 9 | p2 | p3 |
| 10 | 120 | end |

Zu jedem Transfer kommt 10 s nach dem Start das Textereignis „Data transfer complete“.

## Regeln: Funkausfall

`rest` startet bei `communicationsDown` Sekunden. Solange `rest` größer als 2 s ist:

1. `länge = 2 + r(6 s) + r(6 s)`, also 2 bis 13,98 s.
2. Ist `rest` kleiner als `länge`: `länge = rest` und `rest = 0`. Sonst `rest` um `länge` verringern.
3. Platz suchen im Fenster `[60, end]` mit der Dauer `communications_down + länge + communications_restored`, ohne Zuschläge.
4. Ohne Platz entfällt dieser Ausfall, die Schleife läuft weiter.
5. Mit Platz bei `t`: `communications_down` bei `t`, `white_noise` in Schleife bei `t + down + 0,1`, `communications_restored` bei `t + down + 0,1 + länge`. Der ganze Block belegt einen einzigen Bereich bis `t + down + 0,1 + länge + restored + 0,1`.

Ein Rest von höchstens 2 s verfällt. Werte von 1 oder 2 erzeugen deshalb keinen Ausfall, 3 erzeugt einen von 2 bis 3 s.

## Regeln: Hintergrundsound

Am Ende jedes belegten Bereichs startet ein Alarmsound in Schleife, der bis zur nächsten Ansage läuft. Er entfällt, wenn dort bereits ein Sound startet oder `end` erreicht ist. Das gilt auch für Sounds mitten in einer Ansage. Swift spielt den Alarm stattdessen durchgehend und stellt ihn unter anderen Sounds leiser, siehe „Umsetzung in Swift“.

- vor p2: `red_alert_1`, vor p3: `red_alert_2`, danach `red_alert_3`
- Auch kurze Missionen wechseln nach `p3` zu `red_alert_3`, obwohl sie keine Phase 3 haben. Bei 8 Minuten passiert das immer, weil `p3` höchstens 466,98 s ist. Das bleibt bewusst so, weil die Steigerung zum Ende Spannung aufbaut.
- Lautstärke: `0,2 + 0,7 × Zeitpunkt / end`
- `white_noise` läuft mit Lautstärke 0,4

Fehlt ein Sound in der gewählten Sprache, gilt die Datei aus „English -- Simone“. Das betrifft unter anderem alle Alarmsounds außerhalb der beiden englischen Ordner.

## Umsetzung in Swift

Diese Punkte weichen technisch vom Original ab. Am Verhalten ändern sie nichts Spürbares.

| Punkt | Original | Swift |
| --- | --- | --- |
| Zeiten | ganze Hundertstelsekunden, Divisionen und Sound-Längen abgeschnitten | `Duration`, exakt. Würfe bleiben in Schritten von 0,01 s. Abweichung unter 0,01 s |
| Zeitplan | Dictionary mit der Zeit als Schlüssel. Zwei Ereignisse in derselben Hundertstelsekunde: das spätere überschreibt | sortierte Liste, beide bleiben. Im Original sehr selten |
| Ereignisse | übersetzter Text und Dateinamen | `enum` für die Art, `SoundCue` für Sounds. Der Text entsteht in der Oberfläche |
| Zufall | `arc4random` | übergebener Generator. Gleicher Seed, gleicher Zeitplan. Die Zeitpläne des Originals lassen sich nicht nachstellen |
| Leeres oder negatives Fenster (`b − Dauer − a ≤ 0`) | `arc4random() % negativ` liefert eine unsinnige Zeit weit außerhalb der Mission, das Ereignis wird nie gespielt. Bei genau 0 liegt es am Fensteranfang | Ereignis entfällt |
| Ereignisse nach `end` | stehen im Zeitplan, der Timer stoppt bei „Mission beendet“. Der laufende Sound spielt weiter | stehen im Zeitplan. Ab `end` startet nichts mehr, der laufende Sound spielt zu Ende. Wichtig, weil `operation_ends` in allen Sprachen über `end` hinausreicht, um 1,1 bis 8,4 s |
| Eingaben außerhalb der Bereiche | durch die Schieberegler ausgeschlossen | `MissionSettings` begrenzt jeden Wert auf seinen Bereich |
| Kurze Mission, `threatLevel` über 4 | Generator schreibt 4 in die Einstellungen zurück | Generator begrenzt nur intern |
| Platzsuche (bewusst vorgezogen) | bis zu 22 Würfe. Danach entfällt das Ereignis, auch wenn im Fenster noch Platz ist | berechnet alle freien Startzeiten im Raster von 0,01 s und wählt eine davon gleichverteilt. Das Ereignis entfällt nur, wenn wirklich kein Platz ist. Findet das Original einen Platz, ist die Verteilung dieselbe |
| Entfallene Ereignisse (bewusst vorgezogen) | verschwinden stillschweigend | stehen in einer eigenen Liste, damit Tests und Oberfläche sie sehen |
| Hintergrundsound (bewusst vorgezogen) | startet am Ende jedes belegten Bereichs neu, bleibt bis zur nächsten Ansage und wird von ihr gestoppt. Lautstärke steigt in Stufen, je Start fest. Kann eine Ansage abschneiden, siehe „Fehler im Original“ | läuft von 0 bis `end` durchgehend in Schleife und ist nicht im Zeitplan. Wechselt genau bei p2 und p3. Lautstärke steigt stetig nach derselben Formel. Während ein anderer Sound läuft, auch `white_noise`, sinkt sie auf 30 % (Wert nach Gehör, nicht aus dem Original). Schneidet keine Ansage mehr ab |
| Missionsuhr im Player | zählt Timer-Ticks von 0,01 s. Ist der Hauptthread beschäftigt, fallen Ticks aus und die Uhr läuft langsamer als die echte Zeit | folgt der echten Zeit seit dem Start, abzüglich der Pausen. Eine Aktualisierung alle 10 ms holt alles nach, was seit der letzten fällig wurde. Von mehreren nachgeholten Sounds spielt nur der neueste, denn jeder hätte den vorigen gestoppt |
| Fortsetzen nach einer Pause (bewusst vorgezogen) | `play` auf dem zuletzt gestarteten Sound, auch wenn er schon zu Ende war. `AVAudioPlayer` spielt ihn dann von vorn, die letzte Ansage ist also noch einmal zu hören | setzt nur fort, was pausiert wurde. Ein Sound, der schon zu Ende war, bleibt still |
| Unterbrechung durch das System | Anruf, Siri oder Wecker halten den Sound an, die Uhr läuft weiter. Die Mission läuft stumm weiter | Hält das System den Ton an (Unterbrechung der Audio-Session, Kopfhörer abgezogen), pausiert der Player wie über die Pause-Taste. Fortgesetzt wird nur von Hand |
| Kurze Mission, `threatLevel` über 4: Maximum pro Platz | berechnet das Maximum vor der Begrenzung, also 2 Punkte. Über die Oberfläche nicht erreichbar, weil sie `threatLevel` unter 9 Minuten auf 4 begrenzt | begrenzt zuerst, also höchstens 1 Punkt, wie in den Regeln |

## Testfälle: feste Werte

Diese Tests brauchen keinen Zufall. Dafür die Zufallswerte als Parameter in kleine, reine Funktionen geben. Alle Zeiten in Sekunden.

**Phasen**, Eingabe sind Länge und die beiden Würfe für p2 und p3:

| Länge | Wurf p2 | Wurf p3 | p2 | p3 | end |
| --- | --- | --- | --- | --- | --- |
| 7 | 0 | 0 | 205 | 385 | 420 |
| 10 | 0 | 0 | 205 | 385 | 600 |
| 10 | 35,99 | 45,99 | 240,99 | 466,98 | 600 |
| 12 | 1 | 2 | 246 | 428 | 720 |
| 14 | 0 | 0 | 285 | 465 | 840 |

**Bedrohungszeiten** ohne den Zuschlag `r(10 s)`, bei vier besetzten Plätzen je Phase. Die Werte sind exakt, weil Swift nicht abschneidet:

| p2 / p3 | Phase 1, k = 0 bis 3 | Phase 2, k = 0 bis 3 | Hinterhalt T+4 / T+8 |
| --- | --- | --- | --- |
| 205 / 385 | 12,8125 · 38,4375 · 64,0625 · 89,6875 | 216,25 · 238,75 · 261,25 · 283,75 | 155 / 335 |
| 240,99 / 466,98 | 15,061875 · 45,185625 · 75,309375 · 105,433125 | 255,114375 · 283,363125 · 311,611875 · 339,860625 | 190,99 / 416,98 |
| 285 / 465 | 17,8125 · 53,4375 · 89,0625 · 124,6875 | 296,25 · 318,75 · 341,25 · 363,75 | 235 / 415 |

**Zonenliste** (I = intern, W = weiß, R = rot, B = blau):

| Fall | Eingabe | Erwartet |
| --- | --- | --- |
| Gleiche Zone an der Blockgrenze | I W R B · B I W R | I W R B I B W R |
| Keine Änderung nötig | I W R B · W I R B | unverändert |
| Kurz, gleiche Zone an der Blockgrenze | W R B · B W R | unverändert, die Prüfung greift nicht |
| Ernste Bedrohung auf T+1 | B W I R · I W R B | T+1 in W, Rest: B I R I W R B |
| Normale Bedrohung auf T+1 | B W I R · I W R B | T+1 in B, Rest: W I R I W R B |

**Kollision** mit dem belegten Bereich `[10, 20]` bei Dauer 5:

| Start | Kollision? |
| --- | --- |
| 4,99 | nein |
| 5 | ja |
| 15 | ja |
| 20 | ja |
| 20,01 | nein |

**Fenster und Funkausfall:**

- [x] Fenster `[410, 420]` mit Dauer 10,65 liefert „kein Platz“ und stürzt nicht ab
- [x] Vollständig belegtes Fenster liefert „kein Platz“, ohne zu würfeln
- [x] Ein Fenster mit genau einer freien Startzeit liefert genau diese
- [x] Eine Lücke von 0,5 s unter 99 s Startzeiten wird immer gefunden. Das Original findet sie mit 22 Würfen nur etwa jedes zehnte Mal
- [x] Ein Ereignis ohne Platz steht in der Liste der entfallenen Ereignisse
- [x] `communicationsDown` 0 bis 2 erzeugen keinen Ausfall
- [x] `communicationsDown` 3 erzeugt genau einen Ausfall von 2 bis 3 s, wenn Platz ist

## Testfälle: Eigenschaften über viele Seeds

Jede Eigenschaft mit etwa 500 Seeds je Voreinstellung prüfen, dazu mit den Extremwerten 7 Minuten / 10 Transfers / 5 Daten / 100 Sekunden Funkausfall und mit `threatLevel` 16 bei 14 Minuten. Die Sound-Längen dabei fest vorgeben, zum Beispiel 10,21 s für `data_transfer` und 3,81 s für `incoming_data`.

- [x] Gleicher Seed ergibt den gleichen Zeitplan
- [x] Bereiche aus der Platzsuche überschneiden andere belegte Bereiche um höchstens 0,1 s, Funkausfälle um höchstens 0,2 s
- [x] Kein Ereignis liegt vor 0
- [x] Die Bedrohungspunkte ergeben zusammen `threatLevel`, in kurzen Missionen höchstens 4
- [x] In langen Missionen unterscheiden sich die Punkte beider Phasen um höchstens 1
- [x] Kein Platz hat mehr als 2 Punkte, bis `threatLevel` 4 höchstens 1 Punkt
- [x] Eine ernste Bedrohung auf T+1 liegt immer in Zone Weiß
- [x] Höchstens zwei interne Bedrohungen, in kurzen Missionen keine
- [x] Höchstens ein Hinterhalt, in kurzen Missionen keiner
- [x] Kurze Missionen enthalten keine Ansage zu Phase 3

Für die Funkausfälle zusätzlich, geprüft vor der Platzsuche:

- [x] Jeder Ausfall dauert 2 bis 13,98 s
- [x] Die Längen ergeben zusammen höchstens `communicationsDown` Sekunden und mindestens 2 s weniger

## Testfall: Verteilung

Bei „Standard, 4 Spieler“ enthalten etwa 20,6 % der Missionen einen Hinterhalt. Das ergab eine Nachbildung von Verteilung, Zonen und Hinterhalt des Originals mit 200.000 Missionen. Ein Test mit 5.000 festen Seeds und einer Toleranz von 18 bis 23 % erkennt eine falsche Wahrscheinlichkeit, ohne zufällig fehlzuschlagen.

Konkrete Zeitpläne pro Seed besser nicht als erwartetes Ergebnis speichern. Schon eine andere Reihenfolge der Würfe ändert sie, obwohl alle Regeln stimmen.

## Spätere Änderungen

Erst nach der Migration umsetzen, jede Änderung für sich mit ihren Testfällen. Die Häufigkeiten stammen aus einer Python-Nachbildung des Originals mit den echten Sound-Längen, 5.000 Missionen je Voreinstellung. Die App selbst lief dafür nicht.

### Fehler im Original

| Problem | Häufigkeit | Empfehlung |
| --- | --- | --- |
| Fenster reichen über das Missionsende hinaus. Transfers entfallen dann stillschweigend. | rund 20 % der Trainingsmissionen | Obergrenze immer auf `min(b, end)` setzen |
| In kurzen Missionen kann `p3` nach `end` liegen, das Fenster wird negativ. | nur bei mindestens 4 Transfers oder 5 Daten, vor allem bei 7 Minuten Länge | in der Migration schon abgefangen, siehe „Umsetzung in Swift“. Mit `min(b, end)` erledigt |
| Die Platzsuche rechnet ohne den Zuschlag von 0,1 s je Sound. Ein Alarmsound kann so die nächste Ansage abschneiden. | 7–9 % der Standard- und Advanced-Missionen | Für den Alarm erledigt, weil Swift ihn nur leiser stellt, siehe „Umsetzung in Swift“. Zwei Ansagen können sich trotzdem bis auf 0,01 s nähern, siehe „Mindestabstand zwischen Ansagen“ |
| In kurzen Missionen folgt oft zweimal dieselbe Zone, weil die Prüfung auf Viererblöcke ausgelegt ist. | rund ein Drittel bei 4 Bedrohungen | Optional, denn offizielle Missionen wiederholen Zonen auch: Eintrag 3 gegen 4 prüfen, Tausch von 4 mit 5 |

Für Transfers sollte die gesuchte Länge mindestens 10 s betragen, damit auch „complete“ vor dem Missionsende liegt.

### Ansage nach einer Pause wiederholen

Wurde mitten in einer Ansage pausiert, beginnt sie beim Fortsetzen von vorn statt an der unterbrochenen Stelle. Die Missionsuhr springt dafür auf den Start der Ansage zurück, damit alle späteren Zeiten stimmen. Gemeint ist die ganze Ansage, also bei Bedrohungen ab `alert`, nicht nur der einzelne Sound. Pausen außerhalb einer Ansage setzen fort wie bisher.

Testfall: Pause 2 s nach dem Start einer Ansage, Fortsetzen. Die Ansage startet sofort von vorn, die Uhr steht auf dem Start der Ansage, das nächste Ereignis kommt 2 s später als ohne Pause.

### Pause nach Missionsende

Pausiert der Player nach `end`, etwa weil der Missionsbildschirm verschwindet, hält er `operation_ends` an und setzt es nie fort. So macht es auch das Original, weil „Fortsetzen“ nur während der laufenden Mission wirkt. Besser: Nach `end` lässt `pause` den Sound weiterlaufen oder `resume` setzt ihn fort.

### Zeitfenster je Bedrohungsart

Lange Missionen sollen diese Grenzen einhalten:

| Bedrohung | Erlaubte Plätze |
| --- | --- |
| Normal, extern | T+1 bis T+8 |
| Ernst, extern | T+2 bis T+7 |
| Normal, intern | T+2 bis T+7 |
| Ernst, intern | T+3 bis T+6 |

Verletzt eine Bedrohung ihr Fenster, Punkte und Zonen komplett neu würfeln, höchstens 100-mal. In der Simulation reichten im Schnitt 2 und höchstens 31 Versuche. Schlagen alle 100 fehl, einen Fehler melden statt eine ungültige Mission zu liefern.

Damit hängen zusammen:

- T+1 und T+8 bekommen in langen Missionen nie mehr als 1 Punkt. `threatLevel` geht dann nur bis 14.
- Die Ausnahme „ernste Bedrohung auf T+1 in Zone Weiß“ entfällt.

Die Neuwürfe verändern die Verteilung. Den erwarteten Anteil an Hinterhalten danach neu bestimmen. Eine frühere Angabe von 28 % stammte vermutlich aus einer solchen Version, belegt ist das nicht.

Die Grenzen stehen nicht im Regelheft. Sie passen aber zu allen 14 offiziellen Missionen ab Simulation 1, abgeglichen mit den Szenariokarten S1-3 bis S2-8.

### Längere Funkausfälle

Ein einzelner Ausfall dauert 5 bis 30 Sekunden, wie auf den offiziellen Karten. Das Original erzeugt nur 2 bis 14 Sekunden und unterbricht dadurch häufiger.

`rest` startet bei `communicationsDown` Sekunden. Solange `rest` mindestens 5 s ist:

1. `länge = 5 + r(12,51 s) + r(12,51 s)`, höchstens `rest`.
2. Bleiben nach Abzug von `länge` weniger als 5 s übrig: `länge = rest`, wenn `rest` höchstens 30 s ist, sonst `länge = rest − 5`. `rest` meint hier den Wert vor dem Abzug. Danach `rest` um `länge` verringern.
3. Platz suchen und eintragen wie im Original.

Bei 45 Sekunden ergibt das meist 3 Ausfälle von im Schnitt 16 Sekunden. Die acht vollen offiziellen Missionen haben zusammen je 45 bis 65 Sekunden, die Voreinstellung liegt also am unteren Rand.

### Mindestabstand zwischen Ansagen

Die Platzsuche verbietet nur, dass sich Ansagen berühren. Zwei Ansagen dürfen also 0,01 s nacheinander folgen, und die Spieler hören zwei Meldungen ohne Pause. Optional einen Mindestabstand einführen, zum Beispiel 1 bis 2 s: Jeder belegte Bereich wird bei der Suche zusätzlich um diesen Abstand verbreitert. Der Wert ist noch offen und verändert das Spielgefühl, deshalb vorher ausprobieren.

Testfall: Mit Mindestabstand `m` liegt zwischen dem Ende eines belegten Bereichs und dem Start eines gesuchten Ereignisses immer mindestens `m`.

### Countdown an der Phasengrenze ausrichten

`first_phase_ends` startet bei `p2 − 10`, `second_phase_ends` bei `p3 − 11`. Der Grund für die Asymmetrie steht nirgends. Vermutlich wurden beide Werte nach Gehör auf „English -- Original“ abgestimmt: Dort ist `second_phase_ends` 0,6 s länger, und beide Countdowns enden höchstens 0,3 s neben der Grenze.

In den anderen Sprachen passt das nicht. Gemessen an der Dateilänge endet der Countdown je nach Stimme zwischen 3,35 s vor und 1,21 s nach der Grenze, in Phase 2 meist rund 1 s früher als in Phase 1. Stille am Dateiende ist dabei nicht abgezogen, der gesprochene Countdown endet also womöglich noch früher.

Empfehlung: `first_phase_ends` bei `p2 − Dauer(first_phase_ends)` starten, `second_phase_ends` bei `p3 − Dauer(second_phase_ends)`. Der Sound zu „Phase beginnt“ folgt wie bisher. Vorher anhören, ob die Dateien Stille am Ende haben. Wenn ja, die Stille kürzen oder pro Stimme einen Ausgleich festlegen.

Die Ansage „endet in 20 Sekunden“ bleibt frei: Sie dauert höchstens 4,83 s und endet damit spätestens bei `p − 18`, der längste Countdown beginnt bei `p − 11,42`.

### Ergebnis in der Nachbildung

Mit allen Korrekturen, den Zeitfenstern und den längeren Funkausfällen gab es keine Überschneidungen, keine Ereignisse nach Missionsende und keine Verstöße gegen die Zeitfenster. Geprüft wurden 33.600 Missionen über alle Längen und Schwierigkeiten mit den deutschen Sounds von Claudia.

### Testfälle für die späteren Änderungen

Feste Werte:

- [ ] Zonenliste kurz, mit optionaler Korrektur: W R B · B W R ergibt W R B W B R
- [ ] Zonenliste mit ernster Bedrohung auf T+1, B W I R · I W R B: ungültig, neu würfeln
- [ ] `communicationsDown` 0 bis 4 erzeugen keinen Ausfall
- [ ] `communicationsDown` 5 erzeugt genau einen Ausfall von 5 s, wenn Platz ist
- [ ] Mit den Sound-Längen jeder Stimme enden `first_phase_ends` genau bei `p2` und `second_phase_ends` genau bei `p3`

Eigenschaften über viele Seeds:

- [ ] Belegte Bereiche überschneiden sich nie
- [ ] Kein Ereignis liegt nach `end`
- [ ] In langen Missionen hält jede Bedrohung ihr Zeitfenster ein
- [ ] In langen Missionen folgt nie direkt zweimal dieselbe Zone, in kurzen nur mit der optionalen Korrektur
- [ ] Trainingsmissionen enthalten genau 2 Transfers
- [ ] Jeder Ausfall dauert 5 bis 30 s
- [ ] Die Längen ergeben zusammen genau `communicationsDown` Sekunden, sofern der Wert mindestens 5 ist

Offizielle Szenariokarten S1-3 bis S2-8. Die Daten dafür von den Karten übernehmen, nicht aus der Android-App:

- [ ] Die Prüfung der Zeitfenster akzeptiert alle 14 Missionen
- [ ] Missionen 1 bis 8 haben je 8 Punkte, davon 1 Punkt unbestätigt
- [ ] Missionen 1 bis 8 haben 2 oder 3 Mal „Incoming data“ und 3 oder 4 Transfers
- [ ] Die Funkausfälle der Missionen 1 bis 8 dauern in Sekunden zusammen: 55, 50, 60, 55, 50, 45, 50, 65

Diese Missionen nicht durch die Platzsuche schicken. In Mission 3 beginnt ein Funkausfall 10 Sekunden nach einem Transfer, dessen Ansage je nach Sprache über 13 Sekunden dauert.
