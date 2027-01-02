# Official missions: event matrix and what it means for the generator

As of: 02.01.2027

This document lists what the 34 official English recordings announce and when, and compares it with the rules in [Mission generator: specification and test cases](mission-generator.md). Every single event is in [official-missions.csv](official-missions.csv). Nothing here is implemented yet. It is input for "Later changes".

## Main findings

1. **Everything sits on a 5-second grid.** Threats, data, transfers and outages all start on multiples of 5 s, and outages last multiples of 5 s.
2. **The threat windows only hold for the 10-minute missions.** All 14 of those respect the windows under "Window per threat type". The 18 Double Action missions do not.
3. **Long missions stretch phase 2.** Officially it lasts 250–290 s in 12½ to 14 minute missions. The generator keeps it at 180–226 s and puts the extra time into phases 1 and 3.
4. **Threats spread further into the phase.** The generator places all regular threats in the first half of a phase. Officially, 17–39 % come in the second half.
5. **Long missions need more communications outage.** Double Action missions have 55–80 s in total. The "Advanced" presets use 50 s.
6. **Two threats can share one T slot.** 17 of the 18 Double Action missions do this, always one internal and one external threat.

## Sources and reliability

- **Sets:** S1 = test runs and simulations (8), S2 = missions 1–8, E = Easy Double Action (6), D = Standard Double Action (12). The website's Mission Generator plays the same recordings.
- **Method:** speech recognition with timestamps, then conversion into events. The recordings start up to 2.6 s late or 0.5 s early. This offset is removed per recording, and times are rounded to the 5-second grid.
- **Check against the cards:** all 34 recordings have a scenario card, and every card has a recording. All 1053 events on the cards were found in the recordings, with the same T number, strength, zone and confirmation, and there are no extra events. Each recording was compared with all 34 cards, and only one fits.
- **Cards used:** the base set (S1, S2) and the two New Frontier PDFs, "scenarios" (S3) and "additional scenarios" (S4).

The cards number the Double Action missions differently from this document. On the cards, "Easy" is called "easier":

| ID here | Recording | Card |
| --- | --- | --- |
| E1 | easy-mission-01.mp3 | S3-1 |
| E2 | easy-mission-02.mp3 | S3-2 |
| D1 | standard-mission-01.mp3 | S3-3 |
| D2 | standard-mission-02.mp3 | S3-4 |
| D3 | standard-mission-03.mp3 | S3-5 |
| D4 | standard-mission-04.mp3 | S3-6 |
| E3 | easy-mission-03.mp3 | S4-1 |
| E4 | easy-mission-04.mp3 | S4-2 |
| E5 | easy-mission-05.mp3 | S4-3 |
| E6 | easy-mission-06.mp3 | S4-4 |
| D5 | standard-mission-05.mp3 | S4-5 |
| D6 | standard-mission-06.mp3 | S4-6 |
| D7 | standard-mission-07.mp3 | S4-7 |
| D8 | standard-mission-08.mp3 | S4-8 |
| D9 | standard-mission-09.mp3 | S4-9 |
| D10 | standard-mission-10.mp3 | S4-10 |
| D11 | standard-mission-11.mp3 | S4-11 |
| D12 | standard-mission-12.mp3 | S4-12 |

## Where recording and card differ

The players hear the recording, so fixed missions should use its times.

| Mission | Event | Card | Recording |
| --- | --- | --- | --- |
| S2-3 | Communications outage | 8:15–8:25 | 8:20–8:30 |
| S2-4 | Communications outage | 8:55–9:10 | 8:50–9:05 |
| S2-6 | Data transfer | 9:40 | 9:35 |
| S2-8 | Communications outage | 8:50–9:10 | 8:45–9:05 |
| all 34 | Phase end announcements, all phases | – | about 5 s earlier than on the card |
| S1-6 to S2-8 | Mission end announcements | – | about 10 s earlier instead of 5 s |

For all Double Action missions, every threat, data, transfer and outage time matches the card.

The S2-3 change resolves the overlap noted at the end of the specification: on the recording, the outage starts just after "Data transfer complete".

## Overview per mission

- **Phase 2, Phase 3, End:** phase boundaries, defined as 10 s after the start of the countdown, like `p2` in the specification.
- **Points:** total, with the unconfirmed part in brackets. Unconfirmed threats only count with 5 players.
- **Data, Transfers:** number in phase 1 / 2 / 3.
- **Outages:** seconds, in order.

| ID | Phase 2 | Phase 3 | End | Points | Points P1 / P2 | Serious | Internal | Data | Transfers | Outages |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S1-1 | 4:10 | – | 7:00 | 3 (0) | 3 / 0 | 0 | 0 | 0 / 1 | 2 / 1 | – |
| S1-2 | 3:40 | – | 7:00 | 3 (0) | 2 / 1 | 0 | 0 | 1 / 1 | 1 / 1 | – |
| S1-3 | 3:40 | 7:30 | 10:00 | 6 (1) | 3 / 3 | 2 | 0 | 1 / 1 / 0 | 2 / 1 / 1 | 15 + 10 = 25 |
| S1-4 | 3:40 | 7:30 | 10:00 | 6 (1) | 3 / 3 | 2 | 0 | 1 / 1 / 0 | 2 / 1 / 1 | 10 + 10 + 10 = 30 |
| S1-5 | 4:00 | 7:30 | 10:00 | 6 (1) | 3 / 3 | 1 | 0 | 1 / 1 / 0 | 1 / 2 / 1 | 10 + 10 + 15 + 5 = 40 |
| S1-6 | 4:00 | 7:30 | 9:55 | 6 (1) | 3 / 3 | 1 | 2 | 1 / 1 / 0 | 1 / 2 / 1 | 10 + 20 + 10 = 40 |
| S1-7 | 4:10 | 7:30 | 9:55 | 6 (1) | 5 / 1 | 2 | 1 | 1 / 1 / 0 | 1 / 1 / 2 | 15 + 30 + 10 = 55 |
| S1-8 | 4:10 | 7:40 | 9:55 | 6 (1) | 4 / 2 | 1 | 2 | 1 / 1 / 0 | 1 / 1 / 1 | 10 + 15 + 10 + 10 = 45 |
| S2-1 | 3:45 | 7:30 | 9:55 | 8 (1) | 4 / 4 | 2 | 2 | 1 / 1 / 0 | 1 / 2 / 1 | 10 + 15 + 20 + 10 = 55 |
| S2-2 | 4:00 | 7:45 | 10:15 | 8 (1) | 4 / 4 | 1 | 2 | 1 / 2 / 0 | 1 / 1 / 2 | 20 + 30 = 50 |
| S2-3 | 3:50 | 7:30 | 9:55 | 8 (1) | 3 / 5 | 2 | 2 | 1 / 1 / 0 | 1 / 2 / 1 | 10 + 20 + 20 + 10 = 60 |
| S2-4 | 3:45 | 7:20 | 9:35 | 8 (1) | 4 / 4 | 3 | 1 | 1 / 2 / 0 | 1 / 1 / 1 | 10 + 10 + 20 + 15 = 55 |
| S2-5 | 3:50 | 7:30 | 9:55 | 8 (1) | 5 / 3 | 2 | 2 | 1 / 0 / 1 | 1 / 2 / 1 | 5 + 25 + 20 = 50 |
| S2-6 | 3:50 | 7:45 | 10:15 | 8 (1) | 4 / 4 | 1 | 2 | 3 / 0 / 0 | 0 / 2 / 1 | 10 + 30 + 5 = 45 |
| S2-7 | 3:40 | 7:30 | 9:55 | 8 (1) | 5 / 3 | 2 | 1 | 1 / 1 / 1 | 1 / 2 / 0 | 10 + 5 + 10 + 25 = 50 |
| S2-8 | 3:25 | 7:15 | 9:35 | 8 (1) | 3 / 5 | 3 | 1 | 2 / 0 / 0 | 0 / 2 / 1 | 10 + 15 + 10 + 10 + 20 = 65 |
| E1 | 4:50 | 9:00 | 12:30 | 10 (2) | 6 / 4 | 3 | 1 | 2 / 1 / 0 | 2 / 2 / 2 | 10 + 20 + 15 + 20 = 65 |
| E2 | 4:50 | 9:00 | 13:00 | 10 (2) | 4 / 6 | 2 | 2 | 1 / 1 / 0 | 2 / 2 / 2 | 20 + 10 + 30 = 60 |
| E3 | 4:40 | 8:50 | 12:30 | 10 (2) | 5 / 5 | 3 | 2 | 1 / 1 / 0 | 2 / 2 / 2 | 20 + 15 + 15 + 5 + 15 = 70 |
| E4 | 4:50 | 9:10 | 13:00 | 10 (2) | 5 / 5 | 2 | 2 | 1 / 2 / 0 | 2 / 1 / 2 | 15 + 20 + 20 = 55 |
| E5 | 5:00 | 9:30 | 13:30 | 10 (2) | 4 / 6 | 1 | 3 | 2 / 0 / 0 | 2 / 2 / 2 | 15 + 15 + 25 + 10 = 65 |
| E6 | 4:50 | 9:10 | 13:00 | 10 (2) | 5 / 5 | 3 | 2 | 2 / 1 / 0 | 2 / 2 / 2 | 25 + 15 + 10 + 10 + 10 + 10 = 80 |
| D1 | 4:50 | 9:00 | 13:30 | 12 (2) | 5 / 7 | 4 | 2 | 1 / 1 / 0 | 1 / 2 / 1 | 10 + 20 + 20 + 10 = 60 |
| D2 | 4:50 | 9:40 | 13:30 | 12 (2) | 6 / 6 | 3 | 2 | 1 / 1 / 0 | 2 / 2 / 2 | 10 + 15 + 15 + 30 = 70 |
| D3 | 4:55 | 9:20 | 13:00 | 12 (2) | 6 / 6 | 4 | 3 | 1 / 1 / 0 | 2 / 2 / 2 | 20 + 10 + 25 + 15 = 70 |
| D4 | 5:10 | 10:00 | 14:00 | 12 (2) | 6 / 6 | 2 | 3 | 2 / 0 / 0 | 2 / 2 / 2 | 5 + 15 + 10 + 10 + 10 + 20 = 70 |
| D5 | 4:50 | 9:10 | 13:00 | 12 (2) | 6 / 6 | 4 | 2 | 1 / 1 / 0 | 2 / 2 / 2 | 15 + 15 + 15 + 15 = 60 |
| D6 | 5:00 | 9:30 | 13:30 | 12 (2) | 7 / 5 | 3 | 2 | 1 / 2 / 0 | 2 / 1 / 2 | 15 + 10 + 30 + 15 = 70 |
| D7 | 5:10 | 9:50 | 14:00 | 12 (2) | 6 / 6 | 2 | 3 | 2 / 0 / 0 | 1 / 3 / 2 | 10 + 10 + 15 + 10 + 15 + 20 = 80 |
| D8 | 5:00 | 9:30 | 13:30 | 12 (2) | 6 / 6 | 3 | 3 | 2 / 1 / 0 | 2 / 2 / 1 | 20 + 5 + 30 + 20 = 75 |
| D9 | 4:50 | 9:10 | 13:00 | 12 (2) | 6 / 6 | 4 | 2 | 1 / 2 / 0 | 3 / 1 / 2 | 10 + 20 + 10 + 30 = 70 |
| D10 | 5:00 | 9:30 | 13:30 | 12 (2) | 5 / 7 | 3 | 2 | 0 / 0 / 1 | 3 / 2 / 2 | 15 + 20 + 25 + 10 = 70 |
| D11 | 5:10 | 9:50 | 14:00 | 12 (2) | 6 / 6 | 2 | 2 | 1 / 2 / 0 | 2 / 1 / 2 | 10 + 15 + 30 + 10 = 65 |
| D12 | 5:00 | 9:30 | 13:30 | 12 (2) | 5 / 7 | 3 | 3 | 2 / 1 / 0 | 1 / 2 / 3 | 20 + 30 + 20 = 70 |

## Threat matrix

**S** = serious, `?` = unconfirmed, int = internal. The time is the start of the announcement.

| ID | T+1 | T+2 | T+3 | T+4 | T+5 | T+6 | T+7 | T+8 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S1-1 | blue 0:15 | white 1:00 | red 2:15 | – | – | – | – | – |
| S1-2 | white 0:10 | red 1:20 | – | blue 3:45 | – | – | – | – |
| S1-3 | – | red 0:10 | **S** white 1:30 | – | ?red 3:50 | **S** blue 4:50 | – | – |
| S1-4 | – | **S** blue 0:20 | – | white 1:40 | – | **S** red 4:10 | ?white 5:30 | – |
| S1-5 | blue 0:10 | – | red 1:05 | ?blue 3:05 | **S** white 4:10 | – | red 5:20 | – |
| S1-6 | – | int 0:10 | white 1:00 | ?red 2:20 | int 4:10 | – | **S** blue 5:20 | – |
| S1-7 | – | **S** white 0:20 | ?blue 1:15 | **S** int 2:35 | – | – | red 4:45 | – |
| S1-8 | red 0:10 | – | **S** int 1:40 | blue 3:20 | ?white 4:20 | int 5:20 | – | – |
| S2-1 | – | **S** white 0:10 | ?int 0:55 | blue 1:50 | int 4:00 | blue 4:50 | **S** red 5:50 | – |
| S2-2 | ?red 0:10 | int 0:35 | white 1:30 | red 2:35 | white 4:15 | **S** int 4:50 | – | blue 6:15 |
| S2-3 | – | int 0:10 | blue 1:15 | int 2:15 | – | **S** white 4:00 | **S** blue 4:55 | ?red 5:55 |
| S2-4 | red 0:10 | – | ?white 1:00 | **S** red 1:55 | **S** int 4:10 | **S** blue 5:00 | – | – |
| S2-5 | – | **S** blue 0:20 | **S** int 1:30 | red 2:55 | – | red 4:30 | ?int 5:05 | white 6:00 |
| S2-6 | blue 0:20 | int 0:45 | **S** white 1:10 | – | blue 3:55 | int 4:45 | ?white 5:20 | red 6:50 |
| S2-7 | ?blue 0:10 | – | **S** red 0:35 | **S** int 1:45 | white 3:45 | – | red 4:25 | white 5:20 |
| S2-8 | – | – | int 0:10 | **S** blue 1:10 | **S** white 3:30 | – | **S** red 4:55 | ?blue 6:20 |
| E1 | – | **S** white 0:10 | ?red 0:45<br>**S** int 1:30 | blue 3:20 | – | blue 5:55 | ?white 6:45 | **S** red 7:15 |
| E2 | red 0:10 | int 1:00 | white 2:30 | red 3:55 | white 5:00 | – | ?**S** red 6:05<br>int 6:40 | **S** blue 7:25 |
| E3 | blue 0:10 | – | white 0:45<br>**S** int 1:40 | blue 3:20 | ?**S** white 5:10 | int 6:20 | **S** red 7:15 | – |
| E4 | red 0:15 | int 1:10 | **S** blue 1:55 | ?red 3:00 | int 5:10 | **S** white 6:10 | red 7:10 | ?blue 8:15 |
| E5 | white 0:10 | red 0:40<br>?int 1:30 | blue 2:45 | – | red 5:05<br>**S** int 5:50 | ?blue 6:40 | white 7:10 | int 8:35 |
| E6 | – | – | **S** blue 0:40<br>**S** int 1:05 | red 4:05 | – | white 5:20 | int 6:20<br>?**S** white 6:55 | red 7:35 |
| D1 | – | **S** white 0:15<br>int 1:00 | blue 1:55 | int 3:05 | red 5:00 | ?**S** white 5:20 | **S** blue 6:30 | **S** red 7:30 |
| D2 | red 0:15 | **S** blue 1:05 | ?white 2:00 | **S** int 3:55 | blue 5:05 | **S** red 5:45 | int 6:50<br>white 7:20 | ?blue 8:05 |
| D3 | – | int 0:15<br>**S** red 0:40 | **S** white 2:35 | red 4:00 | ?**S** int 5:05 | **S** blue 6:00 | int 7:30 | white 8:25 |
| D4 | ?red 0:10 | int 0:40 | **S** white 1:30 | blue 2:30<br>int 3:25 | red 5:25 | **S** white 5:50 | blue 6:50<br>?int 7:10 | red 8:15 |
| D5 | blue 0:10 | **S** white 1:15 | – | **S** int 2:35<br>blue 4:05 | **S** red 5:10 | white 6:10 | ?**S** int 7:05 | red 8:15 |
| D6 | ?blue 0:10 | red 0:40 | **S** int 2:25<br>blue 2:50 | **S** red 4:05 | ?white 5:25 | int 6:25<br>**S** white 7:20 | red 8:00 | – |
| D7 | red 0:10 | ?int 1:10<br>white 1:55 | **S** blue 3:30 | white 4:20 | **S** int 5:30 | ?red 6:25 | white 7:30 | int 8:00<br>blue 8:55 |
| D8 | – | int 0:10<br>blue 0:35 | white 2:20 | **S** red 3:20<br>int 4:10 | blue 5:15 | ?**S** white 6:15 | int 7:25 | **S** blue 8:05 |
| D9 | white 0:25 | **S** red 1:05<br>int 1:55 | ?**S** blue 3:20 | – | int 5:20 | **S** red 5:55 | white 6:50 | **S** blue 7:45 |
| D10 | – | red 0:25 | **S** int 1:15<br>white 2:35 | blue 3:25 | **S** white 5:05 | ?**S** red 5:35 | blue 6:15 | int 8:00<br>white 8:40 |
| D11 | white 0:20 | ?blue 1:05 | int 2:10<br>**S** white 2:50 | red 4:25 | **S** blue 5:20 | ?white 6:05 | int 7:20<br>red 7:45 | white 8:55 |
| D12 | – | white 0:10<br>?int 0:40 | blue 1:40 | **S** int 3:35 | red 5:20 | **S** white 5:50 | ?red 7:10<br>**S** int 7:40 | blue 8:45 |

T+1 to T+4 are always announced in phase 1 and T+5 to T+8 in phase 2. The only exception is the second test run (S1-2), which has T+4 in phase 2. No threat is ever announced in phase 3.

## Comparison with the generator

"10 min" means S1-3 to S2-8 (14 missions, 9:35 to 10:15). "Double Action" means E and D (18 missions, 12:30 to 14:00).

### Phases

| Length in s | Generator, 10 min | Official, 10 min | Generator, 14 min | Official, Double Action |
| --- | --- | --- | --- | --- |
| Phase 1 | 205–241 | 205–250 | 285–321 | 280–310 |
| Phase 2 | 180–226 | 200–235 | 180–226 | 250–290 |
| Phase 3 | 134–215 | 135–150 | 293–375 | 210–270 |

Phase 1 fits well at both lengths. In 14-minute missions, phase 2 is too short and phase 3 too long. In 10-minute missions, phase 3 can also get too long.

### Threat points

| | S1-3 to S1-8 | S2 | E | D |
| --- | --- | --- | --- | --- |
| Points with 5 players | 6 | 8 | 10 | 12 |
| Unconfirmed points | 1 | 1 | 2 | 2 |
| Points with 4 players | 5 | 7 | 8 | 10 |
| Serious threats | 1–2 | 1–3 | 1–3 | 2–4 |
| Internal threats | 0–2 | 1–2 | 1–3 | 2–3 |

- S2 matches the "Standard" presets (7 and 8). D matches the "Advanced" presets (10 and 12).
- The New Frontier rulebook confirms both: full missions have a threat count of 7 (8 with five players), full Double Action missions 10 (12 with five players).
- The two unconfirmed points are either two normal threats or one serious one.
- The points of the two phases differ by 0 or 2, once by 4 (S1-7). The generator allows at most 1, so official missions are a bit less balanced.

### Windows per threat type

| Threat | Proposed in the specification | Official, 10 min | Official, Double Action |
| --- | --- | --- | --- |
| Normal, external | T+1 to T+8 | T+1 to T+8 | T+1 to T+8 |
| Serious, external | T+2 to T+7 | T+2 to T+7 | T+2 to **T+8** |
| Normal, internal | T+2 to T+7 | T+2 to T+7 | T+2 to **T+8** |
| Serious, internal | T+3 to T+6 | T+3 to T+6 | T+3 to **T+7** |

Common to all 34: T+1 is always a normal external threat. The old exception "serious threat on T+1 in zone white" never occurs.

### Threat times

| | Generator | Official, 10 min | Official, Double Action |
| --- | --- | --- | --- |
| First threat of phase 2 after the boundary | 11–24 s | 5–40 s | 5–65 s |
| Shortest gap between two threats | about 13 s | 25 s | 20 s |
| Threats in the second half of the phase | only as an ambush | 17–20 % | 30–39 % |
| Latest threat before the end of the phase | 40–50 s (ambush) | 50 s | 45 s |

The last threat of a phase therefore comes later than in the generator, even when it is not an ambush.

**Ambush** here means a threat at most 55 s before the end of the phase, just after "ends in one minute":

- **10 min:** in 5 of 14 missions, at most one each, always a normal external threat on T+4 or T+8. This matches the generator's rule. The generator reaches about 21 % (Standard, 4 players), officially it is 36 %. With 14 missions, that difference can be chance.
- **Double Action:** in 13 of 18 missions, and four of them have two. Serious and internal threats can be ambushes too.

### Zones

- Red, white, blue and internal are used about equally often, as in the generator.
- The same zone comes twice in a row in only 2 of 34 missions (S2-5 and E1). If internal threats in between are ignored, it is 5.
- No mission has more than 2 internal threats at 10 minutes, and none more than 3 in Double Action.

### Data and transfers

| | Official, 10 min | Official, Double Action |
| --- | --- | --- |
| Incoming data | 2–3 | 1–3 |
| Data transfers | 3–4 | 4–7, usually 6 |
| Transfers per phase | at most 2, at least 1 in phase 2 | 1–3, usually 2 |

- With exactly 2 data, one is usually in phase 1 and one in phase 2 (14 of 19 missions). The generator always puts both into phase 1.
- Data is rare in phase 3 (3 of 32 missions).
- The last transfer starts at least 40 s before the end.

### Communications outages

| | Specification, "Later changes" | Official, 10 min | Official, Double Action |
| --- | --- | --- | --- |
| Single outage | 5–30 s, any length | 5–30 s, steps of 5, average 14 s | 5–30 s, steps of 5, average 16 s |
| Number | about 3 | 2–5 | 3–6 |
| Total | 45 s (Standard), 50 s (Advanced) | 25–65 s, in S2 45–65 s | 55–80 s |
| Earliest start | 60 s | 10 s | 10 s |

- 10 s is the most common length, 25 and 30 s are rare.
- Outages increase towards the end: about 20 % are in phase 1, 30 % in phase 2 and 50 % in phase 3. Phase 3 is the shortest, so this is a clear pattern.
- 2 of the 14 short and 4 of the 18 long missions have an outage in the first minute.
- Nothing is ever announced during an outage.

### Gaps between announcements

Announcements never overlap. The shortest pause between two different announcements is 1.2 s, and usually at least about 2 s. That supports the open "Minimum gap between announcements" with a value of 1 to 2 s.

## Suggestions for the specification

Each is a logic change of its own, in order of expected effect:

1. **Stretch phase 2 in long missions.** For example, distribute the extra time from 11 minutes on so that phase 2 reaches 250–290 s at 13 to 14 minutes.
2. **Spread threats over the whole phase.** Threats may start up to about 45 s before the end of the phase, with at least 20–25 s between two starts.
3. **Make the windows depend on the length.** Keep the proposed windows at 10 minutes, use the wider Double Action ones for long missions. Where the switch belongs is open, because there are no official missions between 10:15 and 12:30.
4. **Raise the outage total in "Advanced"** from 50 s to about 70 s, and in "Standard" from 45 s to about 50 s.
5. **Favour phase 3 for outages** and allow them from about 10 s on.
6. **Split 2 data between phases 1 and 2.**
7. **Take fixed missions from the CSV** instead of the scenario cards, see "Where recording and card differ".

Double slots and unconfirmed reports need the data model change already described in [Comparison of the mission logic](android-comparison.md).

A 5-second grid is not a goal in itself. It probably comes from how the missions were written, and players hardly notice it.

These are patterns from a small set of handmade missions, not rules by the publisher. Of these values, only the threat points are known to be in a rulebook.

## CSV columns

| Column | Meaning |
| --- | --- |
| `mission_id`, `mission` | as in the tables above |
| `phase` | 1 to 3. The test runs only have phases 1 and 2 |
| `time_s`, `time` | start of the announcement on the 5-second grid, as heard on the recording |
| `event` | `start`, `threat`, `incoming_data`, `data_transfer`, `comms_down`, `comms_up` or an end-of-phase announcement |
| `t_slot`, `strength`, `location`, `unconfirmed` | only for threats |
| `outage_s` | only for `comms_down`: seconds until "communications restored" |
| `card_time_s` | time on the scenario card |
| `card_id` | number of the scenario card, S1-1 to S4-12 |
