# Missionsgenerator: Spezifikation und Testfälle

Stand: 24.12.2026

Der Generator macht aus fünf Einstellungen und den Sound-Längen einen fertigen Zeitplan. Er braucht weder UIKit noch AVFoundation und lässt sich deshalb vollständig testen. Grundlage ist `setupMission` in `RunningViewController.m` aus dem Repo [SpaceAlert](https://github.com/jacob-davenport/SpaceAlert).

## Schnittstelle

Alle Zeiten sind ganze Hundertstelsekunden (cs). Der Name `missionMilliSeconds` im Original ist irreführend: 100 Einheiten sind eine Sekunde.

| Eingabe | Bereich | Bedeutung |
| --- | --- | --- |
| `missionLength` | 7–14 | Minuten |
| `threatLevel` | 1–14 | Summe der Bedrohungspunkte |
| `incomingData` | 0–5 | Anzahl „Incoming data“ |
| `dataTransfer` | 0–10 | Anzahl „Data transfer“ |
| `communicationsDown` | 0–100 | Sekunden Funkausfall insgesamt |
| `duration(sound)` | cs | Länge eines Sounds, von außen übergeben |
| Zufallsgenerator | – | `inout some RandomNumberGenerator`, im Test mit Seed |

Die Sound-Längen gehören zu den Eingaben, weil sie bestimmen, wo noch Platz ist. „Data transfer“ dauert je nach Sprache zwischen 9,1 und 13,5 Sekunden.

**Ausgabe** ist eine nach Zeit sortierte Liste von Ereignissen mit Zeitpunkt, Art und Sounds. Die Art ist ein `enum` ohne übersetzten Text. Dazu kommt die Liste der Bedrohungen mit T-Nummer, Stärke und Zone, die später die Auswertung braucht.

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

Phasengrenzen, mit `r(n)` als Zufallszahl von 0 bis n−1:

1. `p2 = 20500 + r(3600)`
2. `p3 = p2 + 18000 + r(4600)`
3. `end = missionLength × 6000`
4. Ab 11 Minuten: `p2` und `p3` jeweils um `(missionLength − 10) × 2000` erhöhen. Phase 2 bleibt dadurch gleich lang.

| Ereignis | Zeitpunkt | Sounds | Kurz? |
| --- | --- | --- | --- |
| Phase 1 beginnt | 0 | `begin_first_phase` | ja |
| Phase 1 endet in 1 Minute | p2 − 6300 | `first_phase_ends_in_1_minute` | ja |
| Phase 1 endet in 20 Sekunden | p2 − 2300 | `first_phase_ends_in_20_seconds` | ja |
| Phase 1 endet in 7 Sekunden | p2 − 1000 | `first_phase_ends`, `second_phase_begins` | ja |
| Phase 2 beginnt | p2 − 300 | nur Text | ja |
| Phase 2 endet in 1 Minute | p3 − 6300 | `second_phase_ends_in_1_minute` | nein |
| Phase 2 endet in 20 Sekunden | p3 − 2300 | `second_phase_ends_in_20_seconds` | nein |
| Phase 2 endet in 7 Sekunden | p3 − 1100 | `second_phase_ends`, `third_phase_begins` | nein |
| Phase 3 beginnt | p3 − 300 | nur Text | nein |
| Mission endet in 1 Minute | end − 6000 | `operation_ends_in_1_minute` | ja |
| Mission endet in 20 Sekunden | end − 2000 | `operation_ends_in_20_seconds` | ja |
| Mission endet in 7 Sekunden | end − 700 | `operation_ends` | ja |
| Mission beendet | end | nur Text | ja |

**Belegte Bereiche:** Jede Ansage belegt die Zeit von ihrem Start bis zum Ende des letzten Sounds. Mehrere Sounds laufen nacheinander, jeder zählt mit `Dauer + 10`. Reine Textereignisse belegen nichts.

## Regeln: Bedrohungen verteilen

Es gibt acht Plätze, T+1 bis T+8. T+1 bis T+4 gehören zu Phase 1, T+5 bis T+8 zu Phase 2. Ein Platz mit 1 Punkt ist eine normale Bedrohung, mit 2 Punkten eine ernste.

1. Kurze Missionen: `threatLevel` auf höchstens 4 begrenzen und nur T+1 bis T+4 verwenden.
2. Maximum pro Platz: 2 Punkte bei `threatLevel` über 4, sonst 1 Punkt. T+1 und T+8 bekommen in langen Missionen nie mehr als 1 Punkt. Deshalb ist 14 die höchste Schwierigkeit.
3. Den ersten Punkt zufällig auf einen der acht Plätze legen.
4. Jeden weiteren Punkt abwechselnd in die andere Phase legen, dort auf einen zufälligen Platz. In kurzen Missionen entfällt der Wechsel.
5. Ist der Platz voll, neu würfeln, in derselben Phase.

## Regeln: Zonen

1. Zwei Blöcke bilden, die jeweils intern, weiß, rot und blau genau einmal enthalten, und jeden Block mischen. In kurzen Missionen fehlt „intern“, ein Block hat dann drei Einträge.
2. Blöcke aneinanderhängen. Sind Eintrag 4 und 5 gleich, Eintrag 5 mit Eintrag 6 tauschen.
3. Die besetzten Plätze von T+1 an durchgehen und jeweils den vordersten Eintrag entnehmen.

## Regeln: Zeitfenster je Bedrohungsart

Lange Missionen müssen diese Grenzen einhalten:

| Bedrohung | Erlaubte Plätze |
| --- | --- |
| Normal, extern | T+1 bis T+8 |
| Ernst, extern | T+2 bis T+7 |
| Normal, intern | T+2 bis T+7 |
| Ernst, intern | T+3 bis T+6 |

Verletzt eine Bedrohung ihr Fenster, Punkte und Zonen komplett neu würfeln, höchstens 100-mal. In der Simulation reichten im Schnitt 2 und höchstens 31 Versuche. Schlagen alle 100 fehl, einen Fehler melden statt eine ungültige Mission zu liefern.

Die Grenzen stehen nicht im Regelheft. Sie passen aber zu allen 14 offiziellen Missionen ab Simulation 1, abgeglichen mit den Szenariokarten S1-3 bis S2-8. Das iOS-Original kennt sie nicht und verlegt stattdessen ernste Bedrohungen auf T+1 in Zone Weiß. Diese Ausnahme entfällt.

## Regeln: Zeitpunkt der Bedrohungen

`k` zählt die besetzten Plätze innerhalb der Phase, beginnend bei 0. Alle Divisionen sind ganzzahlig.

- Phase 1: `(2k + 1) × p2 / 16 + r(1000)`
- Phase 2: `p2 + (2k + 1) × (p3 − p2) / 16 + r(1000)`

**Hinterhalt:** Statt der Formel gilt `Phasenende − 5000 + r(1000)`, wenn alles zutrifft:

- der Platz ist T+4 oder T+8
- die Bedrohung ist normal und nicht intern
- es gab in dieser Mission noch keinen Hinterhalt
- die Mission ist nicht kurz
- ein Wurf mit Wahrscheinlichkeit 1/3 gelingt

**Sounds:** `alert`, Ansage, `repeat`, Ansage. Die Ansage besteht aus `time_t_plus_N`, dann `threat` oder `serious_threat`, dann `zone_white`, `zone_red` oder `zone_blue`. Bei internen Bedrohungen folgt auf `time_t_plus_N` nur `internal_threat` oder `serious_internal_threat`.

## Regeln: freien Platz suchen

Daten, Transfers und Funkausfälle liegen an zufälligen Stellen in einem Fenster `[a, b]`. Sie dürfen keinen belegten Bereich berühren.

1. `t = a + r(b − Dauer − a)` würfeln.
2. Kollision mit einem Bereich `[x, y]` besteht, wenn `t + Dauer ≥ x` und `t ≤ y`. Gleichheit zählt also als Kollision.
3. Bei Kollision neu würfeln. Nach 22 erfolglosen Versuchen entfällt das Ereignis ersatzlos.
4. Bei Erfolg den Bereich sofort als belegt eintragen.

Die Reihenfolge ist wichtig: erst feste Ansagen und Bedrohungen, dann Daten, dann Transfers, zuletzt Funkausfälle.

## Regeln: Daten und Transfers

Bei Anzahl `n` werden die ersten `n` Zeilen der jeweiligen Tabelle abgearbeitet.

| Incoming data Nr. | von | bis |
| --- | --- | --- |
| 1 und 2 | 30 | p2 |
| 3 und 4 | p2 | p3 |
| 5 | p3 | end |

| Data transfer Nr. | von | bis |
| --- | --- | --- |
| 1 | p2 | p3 |
| 2 | 24000 | p2 + 24000 |
| 3 | 12000 | p2 + 12000 |
| 4 und 5 | p3 | end |
| 6 | p2 | p3 |
| 7 | 12000 | p2 + 24000 |
| 8 | 12000 | p3 |
| 9 | p2 | p3 |
| 10 | 12000 | end |

Zu jedem Transfer kommt 1000 cs nach dem Start das Textereignis „Data transfer complete“.

## Regeln: Funkausfall

Ein einzelner Ausfall dauert 5 bis 30 Sekunden, wie auf den offiziellen Karten. Das iOS-Original erzeugt nur 2 bis 14 Sekunden und unterbricht dadurch häufiger.

`rest` startet bei `communicationsDown × 100`. Solange `rest` mindestens 500 ist:

1. `länge = 500 + r(1251) + r(1251)`, höchstens `rest`.
2. Blieben danach weniger als 500 übrig: `länge = rest`, wenn `rest` höchstens 3000 ist, sonst `länge = rest − 500`. Danach `rest` um `länge` verringern.
3. Platz suchen im Fenster `[6000, end]` für Ausfallansage, `länge` und Entwarnung zusammen.
4. Ohne Platz entfällt dieser Ausfall, die Schleife läuft weiter.
5. Mit Platz: `communications_down`, danach `white_noise` in Schleife für `länge`, danach `communications_restored`. Der ganze Block belegt einen einzigen Bereich.

Bei 45 Sekunden ergibt das meist 3 Ausfälle von im Schnitt 16 Sekunden. Die acht vollen offiziellen Missionen haben zusammen je 45 bis 65 Sekunden, die Voreinstellung liegt also am unteren Rand.

## Regeln: Hintergrundsound

Am Ende jedes belegten Bereichs startet ein Alarmsound in Schleife, der bis zur nächsten Ansage läuft. Er entfällt, wenn dort bereits ein Sound startet oder `end` erreicht ist.

- vor p2: `red_alert_1`, vor p3: `red_alert_2`, danach `red_alert_3`
- Lautstärke: `0,2 + 0,7 × Zeitpunkt / end`
- `white_noise` läuft mit Lautstärke 0,4

Fehlt ein Sound in der gewählten Sprache, gilt die Datei aus „English -- Simone“. Das betrifft unter anderem alle Alarmsounds außerhalb der beiden englischen Ordner.

## Fehler im Original und empfohlene Abweichungen

Vier Stellen sollte die Swift-Version anders machen. Die Häufigkeiten stammen aus einer Python-Nachbildung des Originals mit den echten Sound-Längen, 5.000 Missionen je Voreinstellung. Die App selbst lief dafür nicht.

| Problem | Häufigkeit | Empfehlung |
| --- | --- | --- |
| Fenster reichen über das Missionsende hinaus. Transfers entfallen dann stillschweigend. | rund 20 % der Trainingsmissionen | Obergrenze immer auf `min(b, end)` setzen |
| In kurzen Missionen kann `p3` nach `end` liegen, das Fenster wird negativ. `Int.random(in:)` würde abstürzen. | nur bei mindestens 4 Transfers oder 5 Daten, vor allem bei 7 Minuten Länge | Leeres Fenster: Ereignis entfällt |
| Die Platzsuche rechnet ohne den Zuschlag von 10 cs je Sound. Ein Alarmsound kann so die nächste Ansage abschneiden. | 7–9 % der Standard- und Advanced-Missionen | Mit der wirklich belegten Länge suchen, also `Dauer + 10` je Sound |
| In kurzen Missionen folgt oft zweimal dieselbe Zone, weil die Prüfung auf Viererblöcke ausgelegt ist. | rund ein Drittel bei 4 Bedrohungen | Optional, denn offizielle Missionen wiederholen Zonen auch: Eintrag 3 gegen 4 prüfen, Tausch von 4 mit 5 |

Für Transfers sollte die gesuchte Länge mindestens 1000 cs betragen, damit auch „complete“ vor dem Missionsende liegt.

Mit allen Korrekturen, den Zeitfenstern und den längeren Funkausfällen gab es in der Nachbildung keine Überschneidungen, keine Ereignisse nach Missionsende und keine Verstöße gegen die Zeitfenster. Geprüft wurden 33.600 Missionen über alle Längen und Schwierigkeiten mit den deutschen Sounds von Claudia.

Zeitfenster und längere Funkausfälle sind bewusste Änderungen gegenüber dem Original. Sie folgen den offiziellen Szenariokarten.

## Testfälle: feste Werte

Diese Tests brauchen keinen Zufall. Dafür die Zufallswerte als Parameter in kleine, reine Funktionen geben.

**Phasen**, Eingabe sind Länge und die beiden Würfe für p2 und p3:

| Länge | Wurf p2 | Wurf p3 | p2 | p3 | end |
| --- | --- | --- | --- | --- | --- |
| 7 | 0 | 0 | 20500 | 38500 | 42000 |
| 10 | 0 | 0 | 20500 | 38500 | 60000 |
| 10 | 3599 | 4599 | 24099 | 46698 | 60000 |
| 12 | 100 | 200 | 24600 | 42800 | 72000 |
| 14 | 0 | 0 | 28500 | 46500 | 84000 |

**Bedrohungszeiten** ohne den Zuschlag `r(1000)`, bei vier besetzten Plätzen je Phase:

| p2 / p3 | Phase 1, k = 0 bis 3 | Phase 2, k = 0 bis 3 | Hinterhalt T+4 / T+8 |
| --- | --- | --- | --- |
| 20500 / 38500 | 1281, 3843, 6406, 8968 | 21625, 23875, 26125, 28375 | 15500 / 33500 |
| 24099 / 46698 | 1506, 4518, 7530, 10543 | 25511, 28336, 31161, 33986 | 19099 / 41698 |
| 28500 / 46500 | 1781, 5343, 8906, 12468 | 29625, 31875, 34125, 36375 | 23500 / 41500 |

**Zonenliste** (I = intern, W = weiß, R = rot, B = blau):

| Fall | Eingabe | Erwartet |
| --- | --- | --- |
| Gleiche Zone an der Blockgrenze | I W R B · B I W R | I W R B I B W R |
| Keine Änderung nötig | I W R B · W I R B | unverändert |
| Kurz, mit optionaler Korrektur | W R B · B W R | W R B W B R |
| Ernste Bedrohung auf T+1 | B W I R · I W R B | ungültig, neu würfeln |
| Normale Bedrohung auf T+1 | B W I R · I W R B | T+1 in B, Rest: W I R I W R B |

**Kollision** mit dem belegten Bereich `[1000, 2000]` bei Dauer 500:

| Start | Kollision? |
| --- | --- |
| 499 | nein |
| 500 | ja |
| 1500 | ja |
| 2000 | ja |
| 2001 | nein |

**Fenster und Funkausfall:**

- [ ] Fenster `[41000, 42000]` mit Dauer 1065 liefert „kein Platz“ und stürzt nicht ab
- [ ] Vollständig belegtes Fenster liefert nach 22 Versuchen „kein Platz“
- [ ] `communicationsDown` 0 bis 4 erzeugen keinen Ausfall
- [ ] `communicationsDown` 5 erzeugt genau einen Ausfall von 500 cs, wenn Platz ist

## Testfälle: Eigenschaften über viele Seeds

Jede Eigenschaft mit etwa 500 Seeds je Voreinstellung prüfen, dazu mit den Extremwerten 7 Minuten / 10 Transfers / 5 Daten / 100 Sekunden Funkausfall. Die Sound-Längen dabei fest vorgeben, zum Beispiel 1021 cs für `data_transfer` und 381 cs für `incoming_data`.

- [ ] Gleicher Seed ergibt den gleichen Zeitplan
- [ ] Belegte Bereiche überschneiden sich nie
- [ ] Kein Ereignis liegt vor 0 oder nach `end`
- [ ] Die Bedrohungspunkte ergeben zusammen `threatLevel`, in kurzen Missionen höchstens 4
- [ ] In langen Missionen unterscheiden sich die Punkte beider Phasen um höchstens 1
- [ ] Kein Platz hat mehr als 2 Punkte, bis `threatLevel` 4 höchstens 1 Punkt
- [ ] In langen Missionen hält jede Bedrohung ihr Zeitfenster ein
- [ ] Höchstens zwei interne Bedrohungen, in kurzen Missionen keine
- [ ] Höchstens ein Hinterhalt, in kurzen Missionen keiner
- [ ] Kurze Missionen enthalten keine Ansage zu Phase 3
- [ ] In langen Missionen folgt nie direkt zweimal dieselbe Zone, in kurzen nur mit der optionalen Korrektur
- [ ] Trainingsmissionen enthalten immer genau 2 Transfers

Für die Funkausfälle zusätzlich, geprüft vor der Platzsuche:

- [ ] Jeder Ausfall dauert 500 bis 3000 cs
- [ ] Die Längen ergeben zusammen genau `communicationsDown × 100`, sofern der Wert mindestens 5 ist

## Testfälle: offizielle Szenariokarten

Die Karten S1-3 bis S2-8 prüfen, ob die Regeln zu echten Missionen passen. Die Daten dafür von den Karten übernehmen, nicht aus der Android-App.

- [ ] Die Prüfung der Zeitfenster akzeptiert alle 14 Missionen
- [ ] Missionen 1 bis 8 haben je 8 Punkte, davon 1 Punkt unbestätigt
- [ ] Missionen 1 bis 8 haben 2 oder 3 Mal „Incoming data“ und 3 oder 4 Transfers
- [ ] Die Funkausfälle der Missionen 1 bis 8 dauern in Sekunden zusammen: 55, 50, 60, 55, 50, 45, 50, 65

Diese Missionen nicht durch die Platzsuche schicken. In Mission 3 beginnt ein Funkausfall 10 Sekunden nach einem Transfer, dessen Ansage je nach Sprache über 13 Sekunden dauert.

## Testfall: Verteilung

Bei „Standard, 4 Spieler“ enthalten etwa 28 % der Missionen einen Hinterhalt. Ein Test mit 5.000 festen Seeds und einer Toleranz von 25 bis 31 % erkennt eine falsche Wahrscheinlichkeit, ohne zufällig fehlzuschlagen.

Konkrete Zeitpläne pro Seed besser nicht als erwartetes Ergebnis speichern. Schon eine andere Reihenfolge der Würfe ändert sie, obwohl alle Regeln stimmen.
