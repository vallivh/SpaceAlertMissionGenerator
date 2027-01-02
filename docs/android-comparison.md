# Comparison of the mission logic: iOS and Android

As of: 02.01.2027

The iOS generator remains the better base for the Swift version. It always hits the chosen difficulty exactly and gets by without repeated failed attempts. Three ideas from the Android app are worth taking: windows per threat type, a real clock and stored fixed missions.

The Android generator should not be ported directly, for two reasons:

- **Bugs:** With default settings, about 72% of missions are missing a planned threat.
- **License:** The code is under GPL-3.0, the iOS repo under MIT.

Compared were [SpaceAlert](https://github.com/jacob-davenport/SpaceAlert) (iOS, commit bfb8959) and [SpaceAlertMissionGenerator](https://github.com/nibuen/SpaceAlertMissionGenerator) (Android, commit 6d19c15). The Android generator is a port of [JSpaceAlertMissionGenerator](https://github.com/mkalus/JSpaceAlertMissionGenerator).

## Basic principle

iOS hands out points step by step by fixed rules, and the result is always valid. Android first rolls a composition, checks it afterwards and starts over on a violation, up to about 100 times.

| Aspect | iOS | Android |
| --- | --- | --- |
| Time unit | 1/100 second | whole seconds |
| Length of announcements | from the audio file | fixed in code, e.g. 15 s per threat |
| Randomness | not reproducible | seed available, but does not apply to communications outages |
| Mission length | 7–14 min, exact | 9–14 min as a lower bound, up to 45 s longer |
| Short missions without phase 3 | yes, up to 8 min | only as fixed test missions |

## Phases

Example for a 10-minute mission:

| Phase | iOS | Android |
| --- | --- | --- |
| 1 | 205–241 s | 240–255 s |
| 2 | 180–226 s | 210–225 s |
| 3 | rest up to exactly 600 s | 150–165 s |

For longer missions, Android stretches all phases proportionally. iOS lengthens phase 1 and phase 3, phase 2 stays the same.

## Threats

| Rule | iOS | Android |
| --- | --- | --- |
| Difficulty | 1–16 points | 1–14 points, 1 point less with fewer than 5 players |
| Balance of the phases | points differ by at most 1 | count differs by at most 1 |
| Serious external threat | T+1 to T+8, on T+1 always zone white | T+2 to T+7 |
| Normal external threat | T+1 to T+8 | T+1 to T+8 |
| Normal internal threat | T+1 to T+8 | T+2 to T+7 |
| Serious internal threat | T+2 to T+8 | T+3 to T+6 |
| Internal share | from the zone list, at most 2 | 1–3 points, never two in a row |
| Zone choice | shuffled block, every zone gets an equal turn | never the same one twice, but the next zone is 2/3 predictable |
| Double threat (external and internal in one slot) | no | optional |
| Unconfirmed reports | no | optional |

**Ambush:** Both allow at most one per mission, on T+4 or T+8 and only with normal external threats. The chance is 33% (iOS) and 39% (Android).

This is the effect at difficulty 8 and 10 minutes, as planned, before the bugs in the next section:

| Share of missions | iOS | Android |
| --- | --- | --- |
| 4 serious threats | 5% | 9% |
| 2 serious threats | 53% | 20% |
| no serious threat | 1% | 8% |
| Serious internal threat outside T+3 to T+6 | 21% | 0% |

So Android varies more between many small and few big threats. iOS gives more even missions, but more often a very late internal threat.

## Data, transfers and communications outage

| Rule | iOS | Android |
| --- | --- | --- |
| Incoming data | exact count, 0–5 | random from a range within 1–6 |
| Data transfer | exact count, 0–10 | always 3 or 4, not adjustable |
| Distribution | fixed window per sequence number | limited per phase: 2–4 data events in phase 1 and 2, up to 3 in phase 3 |
| First transfer of a phase | random within the window | shortly after the last threat wave |
| Total communications outage | adjustable, 0–100 s | fixed, 45–60 s intended |
| Single outage | 2–14 s | 9–20 s intended |

## Flow and playback

Android has the more robust flow, iOS offers more after the mission.

| Aspect | iOS | Android |
| --- | --- | --- |
| Clock | counts timer ticks of 10 ms, can fall behind | computes the time from the system clock |
| Two announcements overlap | the second cuts off the first | the second waits until the first is done |
| Background alarm | three levels, gets louder | one level |
| Actions during the mission | early hyperspace jump from phase 3 | pause only |
| Post-mission walkthrough | guided, turn by turn | none |
| Fixed missions | none | 34, including 12 with double actions at the standard level |
| Languages of the announcements | seven | English only |
| Separation of logic and UI | everything in one view controller | separate package, with tests |

## Bugs in the Android generator

The numbers come from the real Kotlin code, run with small stand-ins for the Android classes: 3,000 missions per setting. The app itself was not run. Unless stated otherwise, the setting is 9 minutes, difficulty 8 and 5 players.

| Bug | Cause | Frequency |
| --- | --- | --- |
| Threat on T+4 is missing, except as an ambush | Loop in `PhasesGenerator.kt` ends at T+3. The Java original runs up to T+4. | 72%, always at 14 minutes and difficulty 14 |
| Events overlap | `checkTime` always reports "free" at the end of the mission. The bug is already in the Java original. | about 80%, 66% at 10 minutes |
| Final announcement is missing | Another event lands on the same second and overwrites it. | about 7% |
| Communications outage longer than intended | The remainder is wrongly added to the last block, up to 40 s in one go and 79 s in total. | about 45% over 60 s |
| Crash in the generator | Double threats at difficulty 1 | always |

The missing T+4 threat makes missions easier than set. A test in the repo allows up to 2 missing points and so hides the bug.

The overlaps mostly don't lose an announcement, because playback waits. But announcements then come late or in the middle of a communications outage.

With the loop fixed and the check fixed, there were no more overlaps in the test run. A threat was still missing in at most 0.1% of missions. In exchange, sometimes not every communications outage fit into the mission.

The help text also describes unconfirmed reports the opposite way from the code. In the code, they become normal threats with 5 players and are dropped with fewer players. That matches the rulebook.

## Check against the official scenario cards

The windows of the Android app match the official missions exactly. All 16 cards (S1-1 to S2-8) were compared with the mission data in the Android code. All threats match in T time, strength, zone and clock time.

| Threat | Cards S1-3 to S2-8 | Android | iOS original |
| --- | --- | --- | --- |
| Serious, external | T+2 to T+7 | T+2 to T+7 | T+1 to T+8 |
| Normal, internal | T+2 to T+7 | T+2 to T+7 | T+1 to T+8 |
| Serious, internal | T+3 to T+6 | T+3 to T+6 | T+2 to T+8 |

The rulebook names no such limits, and neither does the one for The New Frontier. The official Double Action missions go beyond them: serious external and normal internal threats up to T+8, serious internal ones up to T+7. See [Official missions](official-missions.md).

In five missions, other events differ from the card:

| Mission | Card | Android |
| --- | --- | --- |
| Mission 3 | Communications outage 8:15–8:25 | missing, dropped because of an overlap |
| Mission 8 | Communications outage 8:50–9:10 | missing, the code says 8:40 |
| Mission 5 | Communications outage 8:20–8:40 | ends 8:30 |
| Advanced Simulation 2 | Communications outage 2:00–2:15 | 15 s later |
| Simulation 1 | three final announcements | each 5 s earlier |

In missions 1 to 8, a communications outage lasts 5 to 30 s, just under 15 s on average, 45 to 65 s in total per mission. At 2 to 14 s, the outages of the iOS original are too short.

Of these eight missions, two have 1 serious threat each, four have 2 and two have 3. That is closer to the iOS distribution than to the widely spread Android distribution.

## Recommendations for the Swift version

The base remains the specification [Mission generator: specification and test cases](mission-generator.md). The following points add to it.

**Build in during the migration**, because they don't change the behavior:

1. **Real clock.** Compute the mission time from `ContinuousClock` and subtract pauses. Query due events by time, not by hitting the exact tick.
2. **Keep measured sound lengths.** Android assumes 10 s for the final announcement, the file lasts 13.2 s.
3. **One random number generator for everything.** Communications outages must also use the passed-in generator, otherwise no seed is reproducible.
4. **Store events as a list**, not as a dictionary with the time as the key. That way no event can overwrite another.

All four are done in the Swift version.

**Build in after the migration**, as a logic change. Windows and longer communications outages are already in the specification under "Later changes":

- **Never cut off announcements.** The original stops the playing sound as soon as the next one starts. Later: if something runs late, the next announcement waits. Only the background alarm and static may end at once.
- **Windows per threat type.** For example, they avoid serious internal threats on T+7 and T+8. Implementation: roll the iOS distribution, check the windows, roll again on a violation, with a fixed upper limit of attempts.
- **Longer communications outages.** 5 to 30 s per outage instead of 2 to 14 s, as on the official cards.

**Prepare the data model now, the feature later:**

- **Fixed missions.** The generator and fixed missions return the same type `Mission`. Playback doesn't know the difference. Fixed missions skip the slot check, and their times come from the scenario cards, not from the Android app.
- **Double threats.** A slot holds a list of threats instead of exactly one. By the rules of [The New Frontier](new-frontier.md), that is at most one external and one internal threat, and only in Double Action missions.
- **Unconfirmed reports.** A field `isConfirmed` on the threat is enough. The point deduction for 4 players is already in the iOS presets, with 7 instead of 8 points.

Not done yet: `Threat` holds exactly one threat per slot and has no `isConfirmed`.

**Don't take over:**

- the zone choice, because it is predictable
- the fixed number of transfers, because iOS makes it adjustable
- rolling the composition, because it makes missions very uneven

## Additional test cases

- [x] Every planned threat is in the timeline exactly once, including the ones on T+4 and T+8
- [x] The points in the finished timeline match the difficulty exactly, with no tolerance
- [x] The final announcement is present in every mission
- [ ] The slot check detects a collision with the last event of the mission
- [x] The sum of communications outages never exceeds the set value
- [ ] The lowest difficulty works with all options
- [x] After a pause, the mission time is still correct

## License

Since version 3.6.0, the Android app is under GPL-3.0 or later, because its generator derives from a GPL project. Anyone who translates code from it very likely creates a derivative work and would have to put their own app under the GPL too. That fits badly with an MIT license and is also considered problematic for the App Store.

In practice this means: use the rules and ideas from this document, but don't carry over the Kotlin or Java code, not even with AI help. This is not legal advice. Before a release, someone with expert knowledge should check this.
