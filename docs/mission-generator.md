# Mission generator: specification and test cases

As of: 02.01.2027

The generator turns five settings and the sound lengths into a finished schedule. It needs neither UIKit nor AVFoundation and can therefore be fully tested. It is based on `setupMission` in `RunningViewController.m` from the repo [SpaceAlert](https://github.com/jacob-davenport/SpaceAlert).

## Structure of this document

The Swift version first takes over the logic of the original unchanged. Logic changes follow after that, each on its own.

- **Rules** describe the behavior of the original. The migration follows them.
- **Swift implementation** lists technical differences that cannot be avoided or are better practice. They change nothing noticeable in the behavior, except the rows marked "deliberately done early" and the louder start of the background alarm.
- **Later changes** collects fixes and new rules for the time after the migration, with their own test cases.

Checked test cases are implemented in `SpaceAlertSwiftTests/`.

## Interface

In the code, times are `Duration`. This document writes them in seconds (s), with a decimal point. Internally, the original calculates in hundredths of a second: there the code has, for example, 20500 for 205 s. The name `missionMilliSeconds` in the original is therefore misleading.

`r(x)` stands for a random duration from 0 to below `x`, in steps of 0.01 s. So `r(36 s)` returns 0 to 35.99 s.

| Input | Range | Meaning |
| --- | --- | --- |
| `missionLength` | 7–14 | minutes |
| `threatLevel` | 1–16 | sum of threat points |
| `incomingData` | 0–5 | number of "Incoming data" |
| `dataTransfer` | 0–10 | number of "Data transfer" |
| `communicationsDown` | 0–100 | seconds of communications outage in total |
| `duration(sound)` | `Duration` | length of a sound, passed in from outside |
| Random number generator | – | `inout some RandomNumberGenerator`, seeded in tests |

The ranges match the sliders in `SetupViewController.xib`. The sound lengths are part of the inputs because they decide where there is still room. "Data transfer" lasts between 9.1 and 13.5 seconds, depending on the language.

**Output** is a `Mission` from `MissionGenerator.generate(settings:soundDuration:using:)`:

- events as a list sorted by time, with time, kind and sounds. The kind is an `enum` without translated text. Events with the same time keep the order in which they were created.
- threats with T number, strength, zone, time and ambush, for a possible post-mission walkthrough (not in version 2.0)
- phase boundaries `p2`, `p3` and `end`
- dropped events, see "Swift implementation"
- busy ranges, only for tests and debugging. The player does not need them.

**Presets** from the setup screen, handy as test inputs. The user picks a mission type and a player count. The values with 5 players:

| Mission type | Length | Threat | Data | Transfers | Communications outage | Unconfirmed points |
| --- | --- | --- | --- | --- | --- | --- |
| Training (2 Phases) | 7 | 3 | 2 | 2 | 0 | 0 |
| Simulation | 10 | 6 | 2 | 4 | 40 | 1 |
| Standard | 10 | 8 | 2 | 3 | 45 | 1 |
| Easy Double Action | 13 | 10 | 2 | 6 | 65 | 2 |
| Standard Double Action | 14 | 12 | 2 | 6 | 70 | 2 |

- **2–4 players:** the threat level drops by the unconfirmed points, because unconfirmed reports are ignored with fewer than 5 players.
- **1 player:** as 2–4 players, plus data, transfers and communications outage are 0. Solo players ignore these announcements (basic rulebook, "Solo Space Alert"). The setup screen hides the three settings and also sends 0 for "Custom".

The values follow the official missions in [Official missions](official-missions.md) and the threat counts in [The New Frontier](new-frontier.md). Double Action missions need the expansion. The generator still puts at most one threat on each T number, so it cannot build their shared slots yet.

The original app had "Standard" and "Advanced" for 4 and 5 players, "Lone Wolf" and "Training". "Standard" and "Training" are unchanged, "Lone Wolf" is Standard with 1 player. "Advanced" (14 / 10 or 12 / 2 / 6 / 50) is dropped. Its threat values are those the New Frontier rulebook gives full Double Action missions, 10 (12 with five players), so it was a Double Action mission without the name. Those are designed for the action cards from that expansion.

## Rules: phases and fixed announcements

A mission of at most 8 minutes is **short**. It has threats only in phase 1 and no announcements about phase 3.

Phase boundaries in seconds:

1. `p2 = 205 + r(36 s)`
2. `p3 = p2 + 180 + r(46 s)`
3. `end = missionLength × 60`
4. From 11 minutes on: raise `p2` and `p3` each by `(missionLength − 10) × 20`. Phase 2 therefore keeps the same length.

Short missions also calculate `p3`. There it serves as a window boundary for data, transfers and background alarm, and it can lie after `end`.

| Event | Time | Sounds | Short? |
| --- | --- | --- | --- |
| Phase 1 begins | 0 | `begin_first_phase` | yes |
| Phase 1 ends in 1 minute | p2 − 63 | `first_phase_ends_in_1_minute` | yes |
| Phase 1 ends in 20 seconds | p2 − 23 | `first_phase_ends_in_20_seconds` | yes |
| Phase 1 ends in 7 seconds | p2 − 10 | `first_phase_ends`, `second_phase_begins` | yes |
| Phase 2 begins | p2 − 3 | text only | yes |
| Phase 2 ends in 1 minute | p3 − 63 | `second_phase_ends_in_1_minute` | no |
| Phase 2 ends in 20 seconds | p3 − 23 | `second_phase_ends_in_20_seconds` | no |
| Phase 2 ends in 7 seconds | p3 − 11 | `second_phase_ends`, `third_phase_begins` | no |
| Phase 3 begins | p3 − 3 | text only | no |
| Mission ends in 1 minute | end − 60 | `operation_ends_in_1_minute` | yes |
| Mission ends in 20 seconds | end − 20 | `operation_ends_in_20_seconds` | yes |
| Mission ends in 7 seconds | end − 7 | `operation_ends` | yes |
| Mission over | end | text only | yes |

**Busy ranges:** Each announcement occupies the time from its start to the end of its last sound. Several sounds play one after the other, each counts with `duration + 0.1 s`. Pure text events occupy nothing, and neither do alarm sounds (`red_alert_1` to `red_alert_3`).

During playback, each new sound stops the one currently playing. If two sounds overlap, the earlier one is cut off.

## Rules: distributing threats

There are eight slots, T+1 to T+8. T+1 to T+4 belong to phase 1, T+5 to T+8 to phase 2. A slot with 1 point is a normal threat, with 2 points a serious one.

1. Short missions: limit `threatLevel` to at most 4 and use only T+1 to T+4.
2. Maximum per slot: 2 points if `threatLevel` is above 4, otherwise 1 point. At 16, all slots are serious.
3. Put the first point on one of the eight slots at random.
4. Put each further point alternately into the other phase, on a random slot there. In short missions there is no alternating.
5. If the slot is full, roll again, in the same phase.

## Rules: zones

1. Build two blocks that each contain internal, white, red and blue exactly once, and shuffle each block. In short missions "internal" is missing, so a block has three entries.
2. Append the blocks. If entries 4 and 5 are the same, swap entry 5 with entry 6. The check also applies to short missions, even though the block boundary there lies between entries 3 and 4.
3. Go through the occupied slots starting at T+1 and take the front entry for each.
4. **Exception T+1:** If T+1 is serious and the front entry is not white, T+1 gets the zone white. In that case the first "white" from entry 2 on is taken, and the front entry stays.

## Rules: time of the threats

`k` counts the occupied slots within the phase, starting at 0.

- Phase 1: `(2k + 1) × p2 / 16 + r(10 s)`
- Phase 2: `p2 + (2k + 1) × (p3 − p2) / 16 + r(10 s)`

**Ambush:** Instead of the formula, `phase end − 50 + r(10 s)` applies if all of these are true:

- the slot is T+4 or T+8
- the threat is normal and not internal
- there has been no ambush yet in this mission
- the mission is not short
- a roll with probability 1/3 succeeds

**Sounds:** `alert`, announcement, `repeat`, announcement. The announcement consists of `time_t_plus_N`, then `threat` or `serious_threat`, then `zone_white`, `zone_red` or `zone_blue`. For internal threats, `time_t_plus_N` is followed only by `internal_threat` or `serious_internal_threat`.

## Rules: free-slot search

Data, transfers and communications outages lie at random places in a window `[a, b]`. They must not touch any busy range.

1. Roll `t = a + r(b − duration − a)`. The search uses the pure sound length, without the 0.1 s extra.
2. There is a collision with a range `[x, y]` if `t + duration ≥ x` and `t ≤ y`. So equality counts as a collision.
3. On a collision, roll again. After 22 failed attempts, the event is dropped without replacement. Swift searches differently here, see "Swift implementation".
4. On success, enter the range as busy right away, now with `duration + 0.1 s`.

The windows are not limited to `end`. So events can lie after the end of the mission and are then never played.

The order matters: first fixed announcements and threats, then data, then transfers, and communications outages last.

## Rules: data and transfers

For a count `n`, the first `n` rows of the respective table are processed. Fixed boundaries in seconds.

| Incoming data no. | from | to |
| --- | --- | --- |
| 1 and 2 | 0.3 | p2 |
| 3 and 4 | p2 | p3 |
| 5 | p3 | end |

| Data transfer no. | from | to |
| --- | --- | --- |
| 1 | p2 | p3 |
| 2 | 240 | p2 + 240 |
| 3 | 120 | p2 + 120 |
| 4 and 5 | p3 | end |
| 6 | p2 | p3 |
| 7 | 120 | p2 + 240 |
| 8 | 120 | p3 |
| 9 | p2 | p3 |
| 10 | 120 | end |

For each transfer, the text event "Data transfer complete" comes 10 s after the start.

## Rules: communications outage

`rest` starts at `communicationsDown` seconds. As long as `rest` is greater than 2 s:

1. `length = 2 + r(6 s) + r(6 s)`, so 2 to 13.98 s.
2. If `rest` is less than `length`: `length = rest` and `rest = 0`. Otherwise reduce `rest` by `length`.
3. Search for a free slot in the window `[60, end]` with the duration `communications_down + length + communications_restored`, without extras.
4. If there is no room, this outage is dropped and the loop continues.
5. With room at `t`: `communications_down` at `t`, `white_noise` looping at `t + down + 0.1`, `communications_restored` at `t + down + 0.1 + length`. The whole block occupies a single range up to `t + down + 0.1 + length + restored + 0.1`.

A rest of at most 2 s is lost. Values of 1 or 2 therefore create no outage, 3 creates one of 2 to 3 s.

## Rules: background alarm

At the end of each busy range, an alarm sound starts looping and runs until the next announcement. It is skipped if a sound already starts there or `end` is reached. This also applies to sounds in the middle of an announcement. Swift instead plays the alarm continuously and turns it down under other sounds, see "Swift implementation".

- before p2: `red_alert_1`, before p3: `red_alert_2`, after that `red_alert_3`
- Short missions also switch to `red_alert_3` after `p3`, even though they have no phase 3. At 8 minutes this always happens, because `p3` is at most 466.98 s. This stays on purpose, because the build-up towards the end creates tension.
- Volume: `0.2 + 0.7 × time / end` (Swift: `0.5 + 0.4 × time / end`, see "Swift implementation")
- `white_noise` plays at volume 0.4

If a sound is missing in the chosen language, the file from "English -- Simone" is used. Among other things, this affects all alarm sounds outside the two English folders. Swift uses one shared set of sound effects for all voices instead, see "Swift implementation".

## Swift implementation

These points differ technically from the original. They change nothing noticeable in the behavior, except the rows marked "deliberately done early" and the louder start of the background alarm.

| Point | Original | Swift |
| --- | --- | --- |
| Times | whole hundredths of a second, divisions and sound lengths truncated | `Duration`, exact. Rolls stay in steps of 0.01 s. Difference below 0.01 s |
| Schedule | dictionary with the time as key. Two events in the same hundredth of a second: the later one overwrites | sorted list, both stay. Very rare in the original |
| Events | translated text and file names | `enum` for the kind, `SoundCue` for sounds. The text is created in the UI |
| Randomness | `arc4random` | generator passed in. Same seed, same schedule. The original's schedules cannot be reproduced |
| Empty or negative window (`b − duration − a ≤ 0`) | `arc4random() % negative` returns a nonsensical time far outside the mission, and the event is never played. At exactly 0 it lies at the start of the window | event is dropped |
| Events after `end` | are in the schedule, the timer stops at "Mission over". The current sound keeps playing | are in the schedule. From `end` on nothing new starts, the current sound plays to the end. Important because `operation_ends` reaches past `end` in all languages, by 1.1 to 8.4 s |
| Inputs outside the ranges | ruled out by the sliders | `MissionSettings` limits each value to its range |
| Short mission, `threatLevel` above 4 | generator writes 4 back into the settings | generator limits only internally |
| Free-slot search (deliberately done early) | up to 22 rolls. After that the event is dropped, even if there is still room in the window | calculates all free start times on the 0.01 s grid and picks one of them uniformly. The event is dropped only if there really is no room. When the original finds a slot, the distribution is the same |
| Dropped events (deliberately done early) | disappear silently | are in a separate list, so tests and UI can see them |
| Background alarm (deliberately done early) | restarts at the end of each busy range, stays until the next announcement and is stopped by it. Volume rises in steps, fixed per start. Can cut off an announcement, see "Bugs in the original" | plays continuously in a loop from 0 to `end` and is not in the schedule. Switches exactly at p2 and p3. Volume rises steadily by `0.5 + 0.4 × time / end`, so it starts louder (0.5 instead of 0.2) and still reaches 0.9 at `end` (values chosen by ear, not from the original). While another sound plays, including `white_noise`, it drops to 30 % (value chosen by ear, not from the original). No longer cuts off any announcement |
| Mission clock in the player | counts timer ticks of 0.01 s. If the main thread is busy, ticks are lost and the clock runs slower than real time | follows real time since the start, minus the pauses. An update every 10 ms catches up on everything that became due since the last one. Of several caught-up sounds, only the newest plays, because each would have stopped the previous one |
| Resuming after a pause (deliberately done early) | `play` on the last started sound, even if it had already finished. `AVAudioPlayer` then plays it from the beginning, so the last announcement is heard again | only resumes what was paused. A sound that had already finished stays silent |
| Sound effects `alert`, `red_alert_1` to `red_alert_3`, `early_hyperspace` (deliberately done early) | stored per voice, with the fallback to "English -- Simone". Only "English -- Original" (alert and alarm sounds) and "German -- Original" (alert) have their own. So all other voices use the alert recorded with Simone | one shared set for all voices in `Resources/Background`: `alert` and the alarm sounds from "English -- Original", `early_hyperspace` from Simone. The alarm sounds and the German alert were identical copies and sound as before. The alert changes for all voices except the two "Original" ones. Its length goes into every threat announcement, so those busy ranges change slightly |
| Interruption by the system | a call, Siri or an alarm clock stops the sound, the clock keeps running. The mission continues silently | If the system stops the audio (audio session interruption, headphones unplugged), the player pauses as if the pause button had been pressed. Resuming is manual only |
| Short mission, `threatLevel` above 4: maximum per slot | calculates the maximum before the limit, so 2 points. Not reachable through the UI, because it limits `threatLevel` to 4 below 9 minutes | limits first, so at most 1 point, as in the rules |

## Test cases: fixed values

These tests need no randomness. For that, pass the random values as parameters into small, pure functions. All times in seconds.

**Phases**, input is the length and the two rolls for p2 and p3:

| Length | Roll p2 | Roll p3 | p2 | p3 | end |
| --- | --- | --- | --- | --- | --- |
| 7 | 0 | 0 | 205 | 385 | 420 |
| 10 | 0 | 0 | 205 | 385 | 600 |
| 10 | 35.99 | 45.99 | 240.99 | 466.98 | 600 |
| 12 | 1 | 2 | 246 | 428 | 720 |
| 14 | 0 | 0 | 285 | 465 | 840 |

**Threat times** without the `r(10 s)` extra, with four occupied slots per phase. The values are exact because Swift does not truncate:

| p2 / p3 | Phase 1, k = 0 to 3 | Phase 2, k = 0 to 3 | Ambush T+4 / T+8 |
| --- | --- | --- | --- |
| 205 / 385 | 12.8125 · 38.4375 · 64.0625 · 89.6875 | 216.25 · 238.75 · 261.25 · 283.75 | 155 / 335 |
| 240.99 / 466.98 | 15.061875 · 45.185625 · 75.309375 · 105.433125 | 255.114375 · 283.363125 · 311.611875 · 339.860625 | 190.99 / 416.98 |
| 285 / 465 | 17.8125 · 53.4375 · 89.0625 · 124.6875 | 296.25 · 318.75 · 341.25 · 363.75 | 235 / 415 |

**Zone list** (I = internal, W = white, R = red, B = blue):

| Case | Input | Expected |
| --- | --- | --- |
| Same zone at the block boundary | I W R B · B I W R | I W R B I B W R |
| No change needed | I W R B · W I R B | unchanged |
| Short, same zone at the block boundary | W R B · B W R | unchanged, the check does not apply |
| Serious threat on T+1 | B W I R · I W R B | T+1 in W, rest: B I R I W R B |
| Normal threat on T+1 | B W I R · I W R B | T+1 in B, rest: W I R I W R B |

**Collision** with the busy range `[10, 20]` at duration 5:

| Start | Collision? |
| --- | --- |
| 4.99 | no |
| 5 | yes |
| 15 | yes |
| 20 | yes |
| 20.01 | no |

**Window and communications outage:**

- [x] Window `[410, 420]` with duration 10.65 returns "no room" and does not crash
- [x] A fully busy window returns "no room" without rolling
- [x] A window with exactly one free start time returns exactly that one
- [x] A gap of 0.5 s among 99 s of start times is always found. The original finds it with 22 rolls only about one time in ten
- [x] An event without room is in the list of dropped events
- [x] `communicationsDown` 0 to 2 create no outage
- [x] `communicationsDown` 3 creates exactly one outage of 2 to 3 s, if there is room

## Test cases: properties over many seeds

Check each property with about 500 seeds per preset, plus with the extreme values 7 minutes / 10 transfers / 5 data / 100 seconds of communications outage and with `threatLevel` 16 at 14 minutes. Fix the sound lengths for this, for example 10.21 s for `data_transfer` and 3.81 s for `incoming_data`.

- [x] Same seed gives the same schedule
- [x] Ranges from the free-slot search overlap other busy ranges by at most 0.1 s, communications outages by at most 0.2 s
- [x] No event lies before 0
- [x] The threat points add up to `threatLevel`, in short missions at most 4
- [x] In long missions, the points of the two phases differ by at most 1
- [x] No slot has more than 2 points, up to `threatLevel` 4 at most 1 point
- [x] A serious threat on T+1 is always in zone white
- [x] At most two internal threats, none in short missions
- [x] At most one ambush, none in short missions
- [x] Short missions contain no announcement about phase 3

In addition, for the communications outages, checked before the free-slot search:

- [x] Each outage lasts 2 to 13.98 s
- [x] The lengths add up to at most `communicationsDown` seconds and at least 2 s less

## Test case: distribution

With "Standard, 2–4 players", about 20.6 % of missions contain an ambush. This came from a simulation of the original's distribution, zones and ambush with 200,000 missions. A test with 5,000 fixed seeds and a tolerance of 18 to 23 % detects a wrong probability without failing by chance.

Better not store concrete schedules per seed as expected results. Even a different order of the rolls changes them, although all rules are correct.

## Later changes

Implement only after the migration, each change on its own with its test cases. The frequencies come from a Python simulation of the original with the real sound lengths, 5,000 missions per preset. The app itself did not run for this.

### Bugs in the original

| Problem | Frequency | Recommendation |
| --- | --- | --- |
| Windows reach past the end of the mission. Transfers are then dropped silently. | around 20 % of training missions | always set the upper bound to `min(b, end)` |
| In short missions, `p3` can lie after `end`, and the window becomes negative. | only with at least 4 transfers or 5 data, mostly at 7 minutes length | already caught in the migration, see "Swift implementation". Settled with `min(b, end)` |
| The free-slot search calculates without the 0.1 s extra per sound. An alarm sound can thus cut off the next announcement. | 7–9 % of Standard and Advanced missions | Settled for the alarm, because Swift only turns it down, see "Swift implementation". Two announcements can still come as close as 0.01 s, see "Minimum gap between announcements" |
| In short missions, the same zone often comes twice in a row, because the check is designed for blocks of four. | around a third with 4 threats | Optional, because official missions repeat zones too: check entry 3 against 4, swap 4 with 5 |

For transfers, the searched length should be at least 10 s, so that "complete" also lies before the end of the mission.

### Repeat the announcement after a pause

If the player was paused in the middle of an announcement, it starts over from the beginning on resume instead of at the interrupted point. For this, the mission clock jumps back to the start of the announcement, so that all later times stay correct. This means the whole announcement, so for threats from `alert` on, not just the single sound. Pauses outside an announcement resume as before.

Test case: pause 2 s after the start of an announcement, resume. The announcement starts over right away, the clock is at the start of the announcement, and the next event comes 2 s later than without the pause.

### Pause after the end of the mission

If the player pauses after `end`, for example because the mission screen disappears, it stops `operation_ends` and never resumes it. The original does the same, because "resume" only works while the mission is running. Better: after `end`, `pause` lets the sound keep playing, or `resume` continues it.

### Window per threat type

Missions of about 10 minutes should keep these limits. Double Action missions need wider ones, see below.

| Threat | Allowed slots |
| --- | --- |
| Normal, external | T+1 to T+8 |
| Serious, external | T+2 to T+7 |
| Normal, internal | T+2 to T+7 |
| Serious, internal | T+3 to T+6 |

If a threat breaks its window, roll points and zones again completely, at most 100 times. In the simulation, 2 attempts were needed on average and 31 at most. If all 100 fail, report an error instead of returning an invalid mission.

Related to this:

- With these limits, T+1 and T+8 never get more than 1 point. `threatLevel` then only goes up to 14.
- The exception "serious threat on T+1 in zone white" is dropped.

The rerolls change the distribution. Determine the expected share of ambushes again afterwards. An earlier figure of 28 % probably came from such a version, but this is not confirmed.

The limits are not in the rulebook. But they fit all 14 official missions from simulation 1 on, checked against the scenario cards S1-3 to S2-8.

They are too narrow for the 18 official Double Action missions as a group (12:30 to 14:00, cards S3-1 to S4-12). There, serious external and normal internal threats go up to T+8, and serious internal ones up to T+7. Only the lower limits are the same. With the wider limits, T+8 can hold a serious threat. Where to switch between the two sets is open, because there are no official missions between 10:15 and 12:30. Details in [Official missions](official-missions.md).

### Longer communications outages

A single outage lasts 5 to 30 seconds, as on the official cards. The original only creates 2 to 14 seconds and therefore interrupts more often.

`rest` starts at `communicationsDown` seconds. As long as `rest` is at least 5 s:

1. `length = 5 + r(12.51 s) + r(12.51 s)`, at most `rest`.
2. If less than 5 s remain after subtracting `length`: `length = rest` if `rest` is at most 30 s, otherwise `length = rest − 5`. `rest` here means the value before subtracting. Then reduce `rest` by `length`.
3. Search for a free slot and enter it as in the original.

At 45 seconds this usually gives 3 outages of 16 seconds on average. The eight full official missions each have 45 to 65 seconds in total, so the preset is at the lower end. The 18 Double Action missions have 55 to 80 seconds; their presets use 65 and 70 seconds.

### Double Action missions

The official missions for The New Frontier differ from the 10-minute missions in more than length. To generate missions like them, these points would be needed in addition to the wider windows and longer outages above:

- **Two threats with the same T number:** at most one external and one internal threat per T number, because the expansion has one set of number tokens for each. 17 of the 18 official missions use this. The basic set has only one set of tokens, so this is for Double Action missions only. It needs the data model change in [Comparison of the mission logic](android-comparison.md).
- **Longer phase 2:** officially 250 to 290 s. The rules above keep it at 180 to 226 s at every length.

Background: [The New Frontier](new-frontier.md) for the rules, [Official missions](official-missions.md) for the measured values.

### Minimum gap between announcements

The free-slot search only forbids announcements from touching. So two announcements may follow each other 0.01 s apart, and the players hear two messages without a pause. Optionally introduce a minimum gap, for example 1 to 2 s: during the search, each busy range is additionally widened by this gap. The value is still open and changes the feel of the game, so try it out first.

Test case: with minimum gap `m`, there is always at least `m` between the end of a busy range and the start of a searched event.

### Align the countdown with the phase boundary

`first_phase_ends` starts at `p2 − 10`, `second_phase_ends` at `p3 − 11`. The reason for the asymmetry is not written down anywhere. Probably both values were tuned by ear to "English -- Original": there `second_phase_ends` is 0.6 s longer, and both countdowns end at most 0.3 s off the boundary.

In the other languages this does not fit. Measured by file length, the countdown ends between 3.35 s before and 1.21 s after the boundary, depending on the voice, and in phase 2 usually around 1 s earlier than in phase 1. Silence at the end of the file is not subtracted here, so the spoken countdown may end even earlier.

Recommendation: start `first_phase_ends` at `p2 − duration(first_phase_ends)`, `second_phase_ends` at `p3 − duration(second_phase_ends)`. The sound for "phase begins" follows as before. Listen first whether the files have silence at the end. If so, trim the silence or set an offset per voice.

The announcement "ends in 20 seconds" stays clear: it lasts at most 4.83 s and so ends at `p − 18` at the latest, while the longest countdown begins at `p − 11.42`.

### Rolls without a grid

All rolls lie on the 0.01 s grid, because the original calculates in hundredths of a second. This is not audible. But it costs code: the free-slot search counts start times on the grid and needs exact integer arithmetic on `Duration` for that (`floorSteps`, `ceilSteps`), because `Duration / Duration` only returns a `Double`. Any fixed grid would need this calculation, no matter how fine.

Proposal: drop the grid completely. `r(x)` then returns any duration from 0 to below `x`. The free-slot search builds the free start ranges as `Duration` intervals, adds up their lengths and picks a point in them uniformly. Downside: rolls go through `Double`, and tests can no longer expect exact values like 35.99 s, only ranges. The gain is modest, so low priority.

The 0.1 s extra after each sound stays. It is the only pause between the sounds of an announcement and a reserve for the fact that the player stops each sound when the next one starts: without it, the end of a sound could be cut off by measurement inaccuracy or audio latency.

Test cases:

- [ ] A window with exactly one free range always returns a start time in this range
- [ ] Over many seeds, the start times spread across two equally long free ranges about half each
- [ ] Without a free range: "no room", without rolling

### Result in the simulation

With all fixes, the windows and the longer communications outages, there were no overlaps, no events after the end of the mission and no violations of the windows. 33,600 missions were checked across all lengths and difficulties with the German sounds by Claudia.

### Test cases for the later changes

Fixed values:

- [ ] Zone list short, with optional fix: W R B · B W R gives W R B W B R
- [ ] Zone list with serious threat on T+1, B W I R · I W R B: invalid, roll again
- [ ] `communicationsDown` 0 to 4 create no outage
- [ ] `communicationsDown` 5 creates exactly one outage of 5 s, if there is room
- [ ] With the sound lengths of each voice, `first_phase_ends` ends exactly at `p2` and `second_phase_ends` exactly at `p3`

Properties over many seeds:

- [ ] Busy ranges never overlap
- [ ] No event lies after `end`
- [ ] In long missions, each threat keeps the window for its mission type
- [ ] In long missions, the same zone never comes twice in a row, in short ones only with the optional fix
- [ ] Training missions contain exactly 2 transfers
- [ ] Each outage lasts 5 to 30 s
- [ ] The lengths add up to exactly `communicationsDown` seconds, provided the value is at least 5

Official scenario cards S1-3 to S2-8. Take the data for this from the cards, not from the Android app:

- [ ] The window check accepts all 14 missions
- [ ] Missions 1 to 8 have 8 points each, 1 point of them unconfirmed
- [ ] Missions 1 to 8 have 2 or 3 "Incoming data" and 3 or 4 transfers
- [ ] The communications outages of missions 1 to 8 last, in seconds, in total: 55, 50, 60, 55, 50, 45, 50, 65

Official scenario cards S3-1 to S4-12, Double Action missions:

- [ ] The check with the wider windows accepts all 18 missions
- [ ] The 6 easier missions have 10 points each, the 12 standard ones 12, 2 points of them unconfirmed
- [ ] No T number has more than one external and one internal threat

Do not send these missions through the free-slot search. On the card of mission 3, a communications outage begins 10 seconds after a transfer whose announcement lasts over 13 seconds, depending on the language. On the official recording, the outage starts 5 seconds later than on the card. All such differences are listed in [Official missions](official-missions.md).
