# Build 2 plan (every AI reads this whole file first)

You are one AI in a chain. Each AI does ONE task, records what it did in this
file, and the next AI carries on from here. The last task reviews everything.

## The user

- New to GitHub and app building. Uses an Android phone only (wide screen,
  2460x1080). Uses ZArchiver for files.
- Explain in plain words, with exact taps. Ask them to do as little as possible.
- Wants no bugs. Be careful, and never claim something works if you did not check it.

## The project

- NovaFlare Engine 1.2.5 Christmas, a Friday Night Funkin' engine in Haxe,
  based on Psych Engine. Goal: Roblox Funky Friday style play, offline.
- Upstream: https://github.com/NovaFlare-Engine-Concentration/FNF-NovaFlare-Engine
- Fork: https://github.com/teindelgh/FNF-NovaFlare-Engine
- Work branch: `build2`. It starts from `new-options`, which holds the first
  round of settings.
- Mods live in `/storage/emulated/0/.NovaFlare Engine/` (hidden folder), unless
  the user chose a custom storage folder.
- Android builds are signed with `key.keystore` from the repo, so a new build
  should install over the old one. Still remind the user to back up mods.

### Already added (keep these working)

| Setting | Menu | Behavior |
| --- | --- | --- |
| Underlay Alpha | Game UI > Arrows | Dark strip behind the player's arrows, 0 is off |
| Arrow Size | Game UI > Arrows | 50-150%, scroll speed changes with it |
| Arrow Spacing | Game UI > Arrows | 50-150% |
| Arrow Height | Game UI > Arrows | Moves arrows toward the middle, upscroll and downscroll |
| Hide Black Bars | Graphics > Screen | Full screen |
| Screen Mode | Graphics > Screen | Fit, Stretch, Zoom, Balanced |
| Timing Preset | Gameplay > Judgement | Default, osu!mania lazer, osu!mania standard, Funky Friday |
| osu! OD | Gameplay > Judgement | 0-10, default 8, only used by the osu! presets |
| Hide N/A | User Interface | Hides missing composer and charter in Freeplay, default on |

Main files: `source/games/backend/ArrowSettings.hx`,
`source/games/objects/LaneUnderlay.hx`,
`source/general/backend/ScreenScaleMode.hx`,
`source/options/groupData/UIGroup.hx` and `GraphicsGroup.hx`,
labels in `assets/shared/language/`.

Known limits: Zoom hides parts of the on-screen buttons, including most of the
pause button. With high Arrow Height, missed notes can vanish while still on
screen. Large Arrow Size with wide Spacing can make both sides overlap. These
settings apply only to the regular NovaFlare mode.

## Rules

1. Work only on `build2`. Never commit to `main` or `new-options`, never
   force-push, never open a pull request into `main`.
2. Never start MobileBuild. The user starts it once, after the final review.
3. Pull the newest `build2` before you start. Do only the first task in the
   list below that is not DONE or SKIPPED. If it says IN PROGRESS, an earlier
   AI stopped halfway: check its commits and finish it.
4. Before changing code, mark your task IN PROGRESS and push. Check this file
   against the code, then tell the user your plan. If you need answers, ask them
   all at once at the start. If the user does not know, pick the safest choice
   and write it down here.
5. Keep existing settings, mods and saved scores working. A new option should
   default to the current behavior unless its task says otherwise.
6. Everything new must look built into NovaFlare: same fonts, colors,
   animations, menu categories and wording.
7. Commit in small steps with clear messages. Do not reformat or "clean up" code
   outside your task. Do not add debug text to the screen.
8. After pushing code, wait for the **QuickCheck** action on `build2` to pass
   (about 10 minutes). It type-checks without building the APK; it was tested to
   fail on a deliberate type error. Fix it until it is green. If you
   cannot see Actions results, ask the user to check the Actions tab.
9. Before finishing, review your own diff line by line, looking for: upscroll
   and downscroll, hold notes, pixel stages, touch controls, all four screen
   modes, 1 to 10 keys, empty or missing data, and old save data. For pure
   logic (sorting, timing math, search), write a throwaway test and run it if
   you can.
10. You cannot run the game on a phone. List what is untested.
11. If a part cannot be made to work, undo its commits, mark it SKIPPED with the
    reason, and do not hold up the rest.
12. If you cannot push to GitHub, tell the user immediately and stop.

When you finish: set your task to DONE, fill in your handoff entry at the bottom,
push, and tell the user in a few plain sentences what you did and that they can
now start the next AI chat with the same message.

## Removed from this build

**Cut-off main menu.** The user believes their installed mods cause it. An
earlier temporary fix (and its debug text) has been reverted. Do not work on it.

## Tasks, in order

### Task 1: Timing presets. Status: DONE

Add a preset option in Timings: Default, osu!mania lazer, osu!mania standard,
Funky Friday.

Look at `source/games/backend/Rating.hx`, `judgeNote` in
`source/general/backend/Conductor.hx`,
`source/options/groupData/GamePlayGroup.hx`, and every other use of the window
settings (ResultsScreen, Replay, PlayState, editors).

Current defaults in ms: marvelous 15, sick 45, good 90, bad 135, safeFrames 10.
Window options are integers from 0 to 166. **Default** must restore these exactly.

osu!mania windows are +/- ms and depend on OD. "Standard" is assumed to mean
osu!stable. The six tiers marvelous, sick, good, bad, shit, miss map to osu's six.

| Judgement | Stable | Lazer at OD 0 / 5 / 10 |
| --- | --- | --- |
| MAX | 16 | 22.4 / 19.4 / 13.9 |
| 300 | 64 - 3*OD | 64 / 49 / 34 |
| 200 | 97 - 3*OD | 97 / 82 / 67 |
| 100 | 127 - 3*OD | 127 / 112 / 97 |
| 50 | 151 - 3*OD | 151 / 136 / 121 |
| Miss | 188 - 3*OD | 188 / 173 / 158 |

Sources: https://osu.ppy.sh/wiki/en/Gameplay/Judgement/osu!mania and
https://github.com/ppy/osu/blob/master/osu.Game.Rulesets.Mania/Scoring/ManiaHitWindows.cs
(check them again).

- Lazer interpolates between the OD points, floors and adds 0.5.
- At OD 8 both have the same effective windows. Add an OD choice, default 8.
- Accuracy differs: stable counts MAX and 300 equally (then 200, 100, 50, out of
  300). Lazer counts MAX as 305 and 300, 200, 100, 50 out of 305.
- Miss limits exceed the current options at low OD. Check the hit zone allows it.
- Funky Friday: no official values were found. One forum comment says Sick is
  +/-50 ms (unverified). Do not invent the rest. Ask the user for values, or
  label the preset "approximate".

### Task 2: Redesign Freeplay. Status: DONE

- Songs sorted and grouped by mod name (`SongMetadata.folder`, or the mod's
  `pack.json` name).
- Search finds song name OR mod name (`startSearch` now does name and composer).
- A "Hide N/A" on/off option in the most fitting Options category, default on.
  "N/A" is the fallback when a week file has no composer (4th item of a song
  entry) or charters (5th). On: hide each empty field or line, including
  "mapped by N/A" and "Charter: N/A". Off: as now. Real names always show.
- Sentence case instead of all lower case, **for display only**. Internal names
  load charts and save scores.
- Less bland, but still clearly NovaFlare.
- Test scrolling, search, random, replays and the mod button with 662+ songs.

Files: `source/states/freeplayState/` (FreeplayState.hx,
objects/song/SongRect.hx, objects/song/DiffRect.hx). The user may attach a
screenshot of the current screen if you ask.

### Task 3: More note skins. Status: DONE

- More skins, preferably osu!mania style (for example circle, bar, diamond).
  Make original art. Do not copy a community skin without permission.
- Cover hold notes, receptors, splashes and all key counts.
- Current list: `assets/shared/images/noteSkins/list.txt` (Future, Chip, Classic,
  Stepmania). Files are `NOTE_assets-name.png` and `.xml`.
- Likely bug, confirm it: `getNoteSkinPostfix` in `Note.hx` lower-cases the skin
  name, but the Classic and Stepmania files are capitalized, so they probably do
  not load on Android.
- Show the user pictures of the new skins before finishing.

### Task 4: Extra keys and mod mechanics. Status: DONE

- Extra keys already exist: `assets/shared/data/extrakeys.json` covers 1 to 10
  keys. Check them (touch controls, arrow settings, note skins) before writing
  anything new.
- Lua and HScript are enabled, so many mechanics may already work. Ask the user
  which mods fail and for the error each shows.
- Mechanics written into another engine's compiled code must be ported one by one.
  Ask which ones matter.

### Task 5: Play other engines' mods without switching. Status: SKIPPED

The user wants mods made for other engines to work inside regular NovaFlare,
including PC-only mods where possible.

- Say honestly that no engine can promise every mod works, and agree on two or
  three specific mods first.
- Psych mods (0.7.3 to 1.0.4) already work from `mods/`.
- Options > General > Switch engine offers Origin Funkin (V-Slice) and CodeName.
  Both fail with "folder does not exist" because
  `Funkin/OriginFunkin/assets/` and `Funkin/CodeName/assets/` are missing in the
  storage folder. Adding the official assets may fix switching without a build
  (untested). Checks are in `OriginFunkinMode.hx` and `CodeNameMode.hx`.
- Their mod folders: `Funkin/OriginFunkin/mods-vslice/` and
  `Funkin/CodeName/mods-codename/`. The modes are isolated
  (`source-originFunkin/`, `source-codename/`).
- Possible approach: convert or load V-Slice and Codename charts into regular
  mode (vendored moonchart, converters in `source/developer/editors/converter/`).
  Scripts use other APIs and are unlikely to convert. Windows .exe mods cannot
  run on Android without a port.

### Task 6: Final review and connecting everything. Status: DONE

- Review the whole diff from `new-options` to `build2` as if someone else wrote
  it. Do not trust the handoff notes; check them.
- Check the tasks work together (options menus, saved settings, language files in
  all languages, new skins with every key count, new Freeplay with converted
  songs).
- Ask the user whether to also fix the "Known limits" above.
- Fix what you find. QuickCheck must be green on the last commit.
- Give the user: how to start MobileBuild (Actions > MobileBuild > Run workflow >
  branch `build2`), a reminder to back up mods, and one short phone checklist
  built from the handoff notes, including anything skipped.
- If the build fails, or the user reports bugs from the phone, fix them on
  `build2`.

## Handoff notes

Each AI adds an entry: files changed, choices made, what was checked and how,
what is untested, what the user must check on the phone.

### Task 1: Timing presets (DONE, QuickCheck green on 79d610cc)

**Files:** new `source/games/backend/TimingRules.hx` (all windows and accuracy
weights); `Rating.hx`, `Conductor.hx`, `Note.hx`, `PlayState.hx`,
`JudgementCounter.hx`, both editor playtests, `Replay.hx`, `ResultsScreen.hx`,
`GamePlayGroup.hx`, `ClientPrefs.hx`, `Gameplay.lang` in 4 languages.

**Choices:**
- The user chose to copy osu!'s miss rules: an early press between the 50 and
  Miss windows is a miss (both osu! presets). Standard has no late 50, so a note
  is lost after the 100 window. Lazer allows a late 50.
- The user supplied Funky Friday's windows: Sick 0-50, Good 51-100, Ok 101-150,
  Bad 151-200, Miss 201+ ms. Not official. No Marvelous. They gave no accuracy
  weights, so it uses NovaFlare's: 100, 75, 50, 0%.
- Funky Friday's Ok and Bad use the engine's `bad` and `shit` slots. Counters and
  results say Ok and Bad, but the pop-up pictures still read "Bad" and "Shit".
- Presets override windows while playing and leave the sliders alone. Switching
  from a preset back to Default in Options resets safeFrames and the four windows
  to the factory values.
- Replays and results store the preset and OD. Older records count as Default.
- Scores are saved together whatever the preset.

**Checked:** QuickCheck; a throwaway Haxe test of `TimingRules` (197 checks, all
passed); lazer numbers against `ManiaHitWindows.cs` in ppy/osu (commit fbbb469);
stable numbers against that file and the osu! wiki.

**Untested (never run on a phone):** all gameplay, the menu layout (the name
"osu!mania standard" may be tight), results screen, replays, pixel stages,
1-10 keys, touch controls.

**Limits:** hold notes are judged on the press only. Chart editor playtest uses
the windows and weights but has no early-press miss. Regular NovaFlare mode only.

**Phone checks:** pick each preset and play a song; check the counter, results
screen and a replay; on an osu! preset tap just too early and expect a miss; pick
Default again and check the sliders read 15, 45, 90, 135 and 10.

### Task 2: Redesign Freeplay (DONE, QuickCheck green on f2df81b2)

**Files:** new `freeplayState/backend/FreeplayList.hx` (casing, "N/A", sort and
row positions, plain logic) and `freeplayState/objects/song/ModHeader.hx`;
`FreeplayState.hx`, `SongRect.hx`, `DiffRect.hx`, `FuncButton.hx`,
`BackButton.hx`, `ClientPrefs.hx`, `InterfaceGroup.hx`, `Interface.lang` and
`freeplay.lang` in 4 languages.

**Choices** (no questions asked; safest picks):
- Mods are ordered A-Z by `pack.json` name (folder name if missing or still
  "Name"). Base game is "Friday Night Funkin'" and sorts with the rest. Songs
  inside a mod keep their week order.
- Sentence case changes only text with no capital at all. Display only.
- Search also matches the folder name, and composer as before.
- "Hide N/A" is in User Interface. A row without composer centres the song name.
- Look: a header per mod with song count, and each song's week colour as a glow
  and left edge bar.
- Also fixed: random stays inside search results; the selection is reset if the
  list got shorter (for example after disabling mods).

**Checked:** QuickCheck; a throwaway Haxe test of `FreeplayList` (33 checks, all
passed, includes 700 songs in 30 mods); own diff review.

**Untested (never run on a phone or PC):** the whole new look, header placement
on screen, scrolling, touch drag, search, random, replays, the mod button, speed
with 662+ songs, all screen modes, Chinese mod names with the English font.

**Phone checks:** open Freeplay and scroll to both ends; open a song and check
headers do not overlap the difficulties; search a mod name and a song name; tap
random during a search; play a replay; disable a mod from the mod button and
come back; turn Hide N/A off and on in User Interface.

### Task 3: More note skins (DONE, QuickCheck green on 93e8b81a)

**Files:** new `NOTE_assets-bar`, `-diamond`, `-block` and `-ring` (.png, .xml) in
`assets/shared/images/noteSkins/`; `list.txt`; Classic and Stepmania files
renamed to lower case.

**Choices:** Chip already is a circle skin. The user asked for more osu!mania
style skins, so Block and Ring were added after Bar and Diamond.
Original art, drawn in red/green/blue so Note RGB tints it per lane. The
Classic/Stepmania bug was confirmed by reading `getNoteSkinPostfix`.

**Checked:** XML parses and has every animation name the default skin has; a
rendered preview with the lane colours from `extrakeys.json`.

**Untested:** in the game. The four new skins have no pixel art, so pixel stages
use the default pixel notes (as Classic and Stepmania do). Splashes are a
separate setting and were not changed.

**Phone checks:** Options > skin menu, pick Bar, Diamond, Block, Ring,
Classic and Stepmania; play with taps and holds, upscroll and downscroll, and a 6 or 9 key song.

The user approved closing the task.

### Task 4: Extra keys and mod mechanics (DONE, QuickCheck green on 22ca15c6)

**User's answers:** wants support for mod mechanics in general, not specific
failures. Mostly plays Vs. Shaggy, QT Termination and many others.

**Files:** `MobileControls.hx`, `MusicBeatState.hx`, `MusicBeatSubstate.hx`,
`PlayState.hx`, both editor playtests, `HScript.hx`, `FunkinLua.hx`,
`ReflectionFunctions.hx`.

**Fixed / added:**
- Touch d-pads have 4 lanes, so other key counts now use the hitbox for that
  song. The saved control setting is unchanged.
- Hitbox with 1-3 keys no longer recolours 4 zones that do not exist.
- HScript `keyboardJustPressed/Pressed/Released` returned false for plain key
  names such as `space`.
- Lua: `addToGroup`, `setCameraScroll`, `addCameraScroll`,
  `setCameraFollowPoint`, `addCameraFollowPoint`, `updateScoreText`; callbacks
  `onKeyPressPre`, `onKeyReleasePre`.

**Checked:** QuickCheck; diff review; compared Lua function names with Psych
Engine 5c67ced; every note skin has the animations for all `extrakeys.json`
colours. No mod was downloaded or run.

**Still not supported:** changing key count in the middle of a song;
`getTranslationPhrase`, `getFileTranslation`, `loadMultipleFrames`; mechanics
compiled into another engine's program.

**Known limit:** the middle lane on 1, 3, 5, 7 and 9 keys is bound to Space, the
same as the extra Space touch button, so either one triggers both.

**Untested (never run on a phone):** all of the above.

### Task 5: Play other engines' mods (SKIPPED)
Skipped at the user's request. No code was changed; the only commit seen marked the task IN PROGRESS.
Mods the user wanted: Sarvente's Mid-Fight Masses, Vs Aflac, Vs Zardy. Psych Engine versions exist; none were tested in NovaFlare.

**Phone checks:** with d-pad controls selected, play a 6 or 9 key song (hitbox
should appear), then a 4 key song (d-pad as before); play a 1-3 key song; in a
dodge mod, tap the Space button.

### Task 6: Final review (DONE, no code changed)

**How it was done:** a chat AI without GitHub access reviewed the
`new-options...build2` diff and the `.hx` files in `source/`. The user makes the
commits.

**Checked by reading the code:** an osu! early press cannot count twice; replays
record it and keep their preset; nothing else expects the old 167 ms miss value;
text skipped by "Hide N/A" is not used elsewhere. A script confirmed that Bar,
Diamond, Block and Ring have every animation `extrakeys.json` needs for 1 to 10
keys.

**Left as is:** the known limits (the user did not ask to change them). Going
from another timing preset back to Default resets the window sliders, as Task 1
asked.

**Not checked:** QuickCheck result (the user checks it before MobileBuild), skin
pictures, the other skins' XML files, MobileBuild, and anything on a phone.
