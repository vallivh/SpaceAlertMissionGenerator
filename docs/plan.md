# Migration plan

State of the migration and open steps. Finished steps stay listed as an overview.

## Done

- Mission generator with all rules from the [specification](mission-generator.md)
- Sound lengths per voice from the real recordings
- Mission player: clock, timeline, audio output
- Setup screen (`SetupViewController`), see below
- About (`AboutViewController`), see below
- Mission screen (`RunningViewController` without post-mission walkthrough), see below
- Sound effects (`alert`, alarm sounds, `early_hyperspace`) shared by all voices, see the [specification](mission-generator.md) under "Swift implementation"
- Release as version 2.0, an update of the existing app, see below

## Setup screen

Taken over as in the original:

- A mission type sets all five values, "Custom" changes nothing.
- Every change to a single value switches to "Custom", even if the values then match a mission type.
- In short missions (up to 8 minutes), the threat level is at most 4. If the mission is shortened, it drops to 4 and doesn't go back up when the mission is lengthened.
- Default on first launch: Standard Mission, 5 Players, voice English – Simone.

Intentionally different from the original:

- No difficulty bonus. The original only displays it, it has no effect on the mission.
- Settings, mission type and voice are saved and restored on the next launch. The original resets them on every launch.
- Native controls: steppers for length, threat level, data and transfers, a slider for the communications outage. The possible values are the same as in the original.
- Mission type and voice are picked in a separate list. "Custom" stands on its own at the top there, in the original between "Lone Wolf" and "Training Mission".
- Mission type and player count are picked separately. The mission types are grouped into the base game (Training (2 Phases), Simulation, Standard) and Double Action from The New Frontier (Easy Double Action, Standard Double Action). The player count is 1, 2–4 or 5. Values in the [specification](mission-generator.md) under "Presets".
- Changing the player count applies the preset again. With "Custom" it changes no value, and a single change keeps the player count.
- With 1 player, incoming data, data transfer and communications outage are hidden and left out of the mission. The stored values stay for when the player count changes again.
- The original's "Advanced" is gone, "Lone Wolf" is now Standard with 1 player. Selections saved by version 2.0 are migrated: Standard and Training keep their type, "Lone Wolf" becomes Standard with 1 player, "Advanced" becomes "Custom" with its old values, so nobody is moved to a Double Action mission without the expansion.
- With a mission type selected, the values always come from the current preset table, not from storage. Changed preset values therefore reach everyone who has that type selected.
- The threat level also shows the current maximum, e.g. "8/16" or in short missions "3/4".
- No tab for the mission. Setup is the only screen, About opens as a sheet, the mission full screen.
- New voice "Swedish – Simon". Its recordings were already in the repo, but the original doesn't offer it. All mission announcements are recorded; only the walkthrough recordings are not mapped yet.
- "Spanish – Daniel" is missing. The original offers it, but its recordings are not in the repo.

## About

Taken over as in the original:

- Note on the author and publisher, links to Space Alert, The New Frontier and the app's page.
- Five sound samples in the chosen voice with the same sequences of announcements. As in the original, the static is missing its first 14 seconds.
- A new sound sample stops the one that is playing.

Intentionally different from the original:

- Links use `https` instead of `http`.
- Sound samples also play when the phone is muted, like the mission. Closing the sheet stops the sound sample.
- About no longer pauses a running mission, because About can't be reached during the mission.

## Mission screen

Taken over as in the original:

- The mission starts right after it is generated, without another tap.
- Clock in `m:ss`, current event in one line, below it the log with `m:ss` before each entry, newest at the bottom.
- Event texts in the language of the voice, not of the device: French, German, Spanish, Italian, Czech, Russian, all other voices English (including Swedish). The tables and the structure of the threat texts ("T+3 Threat zone red") come from the original.
- Pause stops the clock and sounds, "Paused" is shown. The screen stays on while the mission is running.

Intentionally different from the original:

- Full screen instead of a tab. Abort and Pause/Resume are buttons at the bottom instead of tabs.
- Abort asks for confirmation. In the original, a tap on the Setup tab aborts at once.
- After "Operation has ended", the screen stays with the whole log, "Close" goes back to Setup. The original starts the post-mission walkthrough after 10 seconds and shows a hyperspace button from phase 3; both belong to the post-mission walkthrough (see below).
- The log fills from the top. The original pre-fills 100 empty rows so the first entries are at the bottom.
- The mission is prepared on the Setup screen: "Start Mission" shows a progress indicator meanwhile, and the mission screen only opens once the mission is ready. The original switches at once and shows ". . ." and "preparing mission"; this text is dropped.
- If the sounds can't be loaded, a message appears on the Setup screen.
- The background alarm starts louder (0.5 instead of 0.2) and is turned down under other sounds instead of being cut off by them. Details in the [specification](mission-generator.md) under "Swift implementation".
- Russian "синий сектор" with Cyrillic "с"; the original has a Latin "c" there.
- Debug builds only: a button at the top right opens the whole timeline with all events and their sounds. A tap on an event jumps there, a slider to any second (`MissionPlayer.seek(to:)`). The playing announcement is cut off, everything before the target goes into the log without sound.

## Release

- Version 2.0 with the bundle ID of the existing app, `com.playagaingames.spacealert`, so it ships as an update. Requires iOS 17; older devices stay on 1.8.1.
- `SpaceAlertSwift` is the only app target, signed automatically with the owner's team. The old Objective-C target is removed. Its sources in `Classes/` stay in the repo as the reference for the port.
- Privacy manifest for `UserDefaults` (saved settings only). The app collects no data.
- New app icon `AppIcon.icon`, made with Icon Composer.

## Open

1. **Spanish – Daniel**: the recordings are needed from the owner of the original app. Then add them as `Resources/Voices/Spanish -- Daniel` and enable the case in `VoicePack.swift`.
2. **Shared T numbers for Double Action**: official Double Action missions put an internal and an external threat on the same T number. The generator allows one threat per T number, so its Double Action missions have fewer but more serious threats. A logic change of its own, see [Official missions](official-missions.md).
3. **Swedish voice**: map the numbered recordings `01.mp3` to `32.mp3` to the cues (TODO in `VoicePack.swift`). Only the post-mission walkthrough needs them.

## Left out of version 2.0: post-mission walkthrough

After the mission, the original guides step by step through the post-mission walkthrough (`walkThrough`, `nextStep`, `showMultiButton`, `hyperspaceButton`). Version 2.0 leaves it out to keep the first version small. So far only the voice choice (`VoicePack.walkthroughVoice`) has been taken over.

Whether it comes back is up to the owner of the original app. A visual summary of the mission's threats might be enough instead. If it is rebuilt, first specify the logic, as with the mission generator.
