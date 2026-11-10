# Gummy Joy: match 3 for players with intellectual disabilities

An iOS match-3 game where nothing is hard to understand. The app is called **Gummy Joy** (display name and App Store name, product `GummyJoy.app`, bundle id `io.anes.gummyjoy`, unlock product `io.anes.gummyjoy.unlock`); the Xcode target, module and folders keep their working name `Match3`. Candy-themed: glossy candy icons
on a soft cream-to-pink background.

## Design rules (do not break these)

- **One gesture only**: swipe a tile toward a neighbor. No tap-to-select, no double tap, no long press.
- **Never lose**: no move limits, timers, lives or fail screens. A stuck board reshuffles silently. Playability is guaranteed, not probable: fresh boards and shuffles re-color at random until a move exists, and if that ever fails `Board.plantMove` writes an "A A B A" move in; `BoardTests` plays every level/assist/color-cap combination and the smallest boards with six colors to prove it.
- **Progress = steps**: a swipe's match is worth 1 step for three candies, 1.5 for four, 2 for five or more (`GameSession.stepValue`); a group that matches on its own in a cascade is worth half of that (`cascadeCredit`). `goalMatches` is the step count (12 to 48). Refills avoid free matches so levels do not play themselves, but big matches and chains are visibly rewarded.
- **No text or numbers in play, in any language**: the Play button is a big candy (random from the pack, picked per launch) with a play icon on top, the Good Job screen is a star, sounds and the next level's new candy zooming in, spinning and bursting (its reveal; it is then the bonus candy on the bar of the level that follows). Nothing the player sees needs reading, so there is nothing to localize outside the caregiver panel. Progress is a filling bar that ends in this level's new candy with a gold star badge (`BonusBadge`): the candy the previous level did not have scores half as much again (`GameSession.bonusMultiplier`), bursts bigger with a gold ring and a rising star (`BonusPopView`), and every match of it puts one wildcard star on the board (`Power.wild`, drawn by `WildStarView`, placed by `GameSession.spawnWildcard` where it completes no line) that joins a line of any color and is cleared with it; only one star is ever on the board, nothing more is earned until it is used. Never a counter or score. The one number on screen is the level badge bottom left (`LevelBadge`, mirrors the home button), there for caregivers; nothing depends on reading it. The candy glows and spins when the bar is full.
- **No objectives that need reading or reasoning**: no "collect 10 red", no blockers, no boosters. Special candies exist but are optional extras (`Power` in core), introduced one per tier (`LevelConfig.powerUnlocks`): from level 10 a match of four leaves a wrapped candy that bursts its 8 neighbors when matched; from 15 five in a line leaves a striped candy that clears its whole row and column (the stripe direction is only artwork); from 30 an L or T of five or more leaves a rainbow candy (the jazzle: no color, never part of a line, swiping it toward any neighbor clears that neighbor's color, always a valid move); from 40 six or more in any shape leave a bomb (the swirl in the match's color) that clears a 5x5; from 50 two specials swiped into each other combine (`Board.comboRemoval`). A match too good for the unlocked kinds earns the best available one (`MatchGroup.earnedPower(allowed:)`). They match by color like any candy (except the rainbow), are never needed to finish a level, hint like any move (`findAnyMove` prefers plain matches), shiver on the board so they stand out, and when they go off add a quarter step per extra candy they clear (at least one step each, at most 8 per blast, `GameSession.powerCandyCredit`), with their own sounds (`striped.caf`, `wrapped.caf`; rainbow and bomb reuse them plus the big-match sound), a heavy haptic, a `ShockwaveView` ring sized by kind, a `BoardFlashView` (rainbow or white) for the big ones and a board punch. Caregiver toggle `powerUpsEnabled` (read at level start); Debug builds add a caregiver switch "All special candies from level 1" (`Settings.debugAllPowers`). **Lessons** (`Lesson` in `GameSession`, planting in core `Tutorial.swift`): on the level a special first appears the board is rewritten so one swipe earns it (`Board.plantPowerSpawn`), the hand shows that swipe and only it is accepted (others slide back); once the special sits on the board its neighbors are recolored with a twinkle so dragging the special itself makes a match (`plantPowerTrigger`; a rainbow just needs any neighbor), the hand shows that, then play is ordinary. The combo level plants a striped and a wrapped side by side (`plantCombo`). `TutorialTests` proves every lesson fits every board from level 10 to 60.
- **Orientation**: all orientations. `LevelScreen` switches to a landscape layout (vertical bar + board) when width > height; other screens scale with the short side.
- **Flow**: Play button -> current level -> Good Job -> next level, forever. No world map, no menus. A round house button (bottom right of the level screen) returns to Play; the unfinished level is dropped. A matching disc bottom left shows the level number. A caregiver session timer can end a session gently after a Good Job (good-night screen, back to Play).
- **Difficulty** grows only via board size, board shape and number of colors (`LevelConfig`). Levels start tiny (4x4, 3 colors, 12 steps), go non-square at level 5, grow slowly (ten sizes over the first 50 levels, each lasting four to seven levels, `LevelConfig.openingSizes`; from level 51 one size step every five levels, cycling `laterSizes`, all 7x7 or bigger) and masked shapes get a taller grid (`LevelConfig.grown`, applied after the screen clamp: rows up to what the screen shows, then columns up to 7) so a diamond or triangle keeps about as many candies as the rectangle it replaces (`testMaskedShapesKeepMostOfTheirCandies`) and unlock shapes one at a time (`shapeUnlocks`: rounded 13, diamond 29, triangle 32, cross 46, heart 48, octagon 51, circle 56; the newest shows on its unlock level, then the unlocked shapes take turns); shapes have minimum sizes (`BoardShape.fits`) so they never degenerate. Boards are never wider than 7 columns (candies get too small on a phone) but grow to 9 rows; `BoardFit` tells `AppFlow` how many rows the current screen can show at the 7-column candy size and levels are clamped to that when they start. `AssistPolicy` (core) quietly softens the next level after a struggle (fewer colors, smaller board, lower goal) and relaxes after smooth levels; stored as `assist` in Progress.
- **Feedback is gentle**: invalid swap = slide back + wiggle. No error sounds or red flashes.
- Respect the system Reduce Motion setting (`Motion.reduceMotion`). There is no in-app calm mode.

## Layout

- `Packages/Match3Core` – pure Swift game rules, no UI. `Board` (swap, matches, gravity, shuffle), `BoardShape` (masks; every column must be vertically contiguous), `LevelConfig` (level number -> rows/cols/shape/colors/goal, deterministic), `SeededRandom`.
- `Match3/` – SwiftUI app. `AppFlow` is the screen state machine (`Progress` and `UnlockStore` are `@Observable`, so lock/unlock state refreshes live), `GameSession` runs one level and drives tile animations, `UI/` holds the screens, `Monetization/` holds `UnlockStore`: `StoreKitUnlockStore` (StoreKit 2, one non-consumable `io.anes.gummyjoy.unlock`, entitlements are the truth with a UserDefaults cache, listens to `Transaction.updates` for Ask to Buy / family / refunds; `restore()` = `AppStore.sync()`). The caregiver panel shows price, Buy (behind a parental gate: a multiplication alert) and Restore. `Match3.storekit` at the repo root is the local App Store for the Simulator (set on the scheme's run action, so headless `simctl` launches have no products and the Buy button stays disabled). No ads, ever. The first `AppFlow.freeLevels` (20) levels are free, and at most `AppFlow.freeCompletions` (40) levels finished in total (`Progress.lifetimeCompleted`, which survives the caregiver reset, so resetting cannot extend the free part); after that Good Job shows a lock where the candy burst and the Play button turns into a lock until a caregiver unlocks (or, before the lifetime cap, resets to level 1).
- `project.yml` – XcodeGen spec. The `.xcodeproj` is generated and git-ignored.

## Art

- Candy icons are Robert Brooks's paid "Match three candy" pack (gamedeveloperstudio license: commercial use OK, no attribution, no redistribution). They live only in `Match3/Resources/Assets.xcassets/Candy/<name>.imageset` as single-scale universal images. Do not publish the repo publicly with them in it.
- `CandyArt` maps tile colors to images through a per-level `Palette`: each level plays a
  random mix of candy types (7 silhouettes x 6 colors) with distinct colors and distinct shapes,
  seeded by the level number, and every level has at least one type the previous level did not
  (`Palette.random(level:count:avoiding:)`, slot 0). `AppFlow` prepares the next level's palette
  while the current one is played; its newcomer is revealed on the Good Job screen and is the
  bonus candy (bar badge, 1.5x) of that next level, so the promise is kept. Board effects take their particle color from the palette. The classic
  six (`tileImages`) are used off-board (Play screen, sleepy candy). The pack's pieces without
  finish variants (`decorations`: swirls, icing, liquorice, coconut wheels, chocolate, jazzle) never
  play as plain candies; they are reserved as the art for future special candies (see ROADMAP). The pack's finishes mark
  the special candies (`Power.finish`): wrapper = wrapped, stripes = striped; plain candies are
  always plain. `SweepView` is the striped flash, `ShockwaveView` the ring.
- `Theme` holds all colors/gradients. `CandyBackground` is the shared animated backdrop.
- Code-drawn art lives in `Match3/UI/Art/` (sleeping candy, hint arrow, app icon). `Tools/render-art.sh` renders them to PNG for review and writes the app icon; it needs only Command Line Tools. Any view that shows a candy image must go through `CandyArt.load` so the tool can swap in file loading.
- Caregiver panel: `CaregiverPanel` (sheet over Play, opened by holding two fingers on the logo for 3 s: `TwoFingerHold`, a UIKit view that owns every touch on the logo, because a pass-through hit test hands the first finger to the view below and a multi-touch recognizer then never fires; Debug builds add a one-finger recognizer on the same view for the Simulator), edits `Settings` (sound, haptics, high contrast, color cap, session length) and can reset `Progress`. High contrast (`Settings.highContrastActive`, also on under iOS Increase Contrast) gives `TileView` a dark rim traced from the candy's own silhouette, cocoa cells in `BoardView` and fades the background candies. `Motion.reduceMotion` follows the system Reduce Motion setting only.
- Swipe demo: `SwipeDemoView` (hand image `hand_point`, Kenney CC0) driven by `GameSession.demo`; shown until `Progress.hasEverSwiped`.
- Sounds: `Match3/Resources/Sounds/*.caf` played by `SoundPlayer`; the Good Job screen is not spoken (the level-done sounds carry it), only "See you soon!" on the good-night screen uses `AVSpeechSynthesizer`. Mute = UserDefaults `soundEnabled`. Sources live in `sounds/` at the repo root (Kenney CC0 for the short effects, license text alongside the `.caf` files; `level_done_0`/`level_done_1` were supplied by the owner and always play layered together via `playLevelDone`; `striped`/`wrapped` are the special-candy sounds). Convert with ffmpeg to mono 44.1 kHz Int16 `.caf`, trimming silence at -55 dB and peak-normalizing (about -1 dB for effects, -4 dB for each level-done layer so the sum has headroom).
- Music: `Match3/Resources/Music/*.m4a` (Pizza Doggy's free "Cozy Tunes" pack from itch.io, optional donation, no attribution required; AAC 96 kbps, loudness-normalized to -20 LUFS with ffmpeg `loudnorm`; the `.ogg` sources are not in the repo; license PDF alongside the tracks) played by `MusicPlayer` at low volume. `AppFlow.screen` drives it: every Play screen visit and every new level moves to the next track with a crossfade, Good Job fades it out in 0.3 s so the level-done sounds play alone, good-night fades it out slowly. Caregiver toggle `musicEnabled`; silent when another app plays audio. Tracks are discovered from the bundle, so adding a loop is just dropping in an `.m4a`.
- Animations are procedural (no sprite sheets): entrance drop-in, swap lift, pop + particle
  `BurstView`, spring falls, reshuffle twirl, level-complete wave, progress shimmer/pulse,
  Good Job sunburst + candy rain, floating candies. All honor Reduce Motion via `Motion`.

## Skill

The whole workflow used to build and ship this app (project layout, headless simulator verification, UI tests, StoreKit, naming, store assets, preview video, publishing) is captured as the project skill `.claude/skills/ios-app-shipping/` so it can be reused for other apps. Its `scripts/` are copies of `Tools/`; when a tool here changes, update the copy.

## Roadmap

Planned features, asset shopping list and testing plan live in `ROADMAP.md`. Check items off there as they ship. Store texts (privacy policy, description, keywords, review notes) live in `Store/`; `AppLinks` holds the public URLs the caregiver panel links to. Every manual step to reach the App Store (account, name, App Store Connect, screenshots, upload) is tracked in `PUBLISH.md`; keep it current when anything release-related changes (bundle id, product id, assets, licenses).

## Build / run / test

```sh
brew install xcodegen            # once
xcodegen generate                # creates Match3.xcodeproj
open Match3.xcodeproj            # run the Match3 scheme on an iPhone simulator

# Core logic only (works without Xcode, Command Line Tools are enough):
cd Packages/Match3Core && swift build

# Tests (need Xcode for XCTest):
cd Packages/Match3Core && swift test
# or from the project: xcodebuild -scheme Match3 -destination 'platform=iOS Simulator,name=iPhone 16' test
```

Swift language mode is 5 on purpose (prototype; avoids strict-concurrency churn). iOS 17+.

### Headless simulator verification

Xcode 27.1 on this machine ships without Simulator.app, so drive the simulator with `simctl`:

```sh
xcodebuild -project Match3.xcodeproj -scheme Match3 -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/match3-dd CODE_SIGNING_ALLOWED=NO build
UDID=<the "match3-test (Claude)" device from: xcrun simctl list devices>   # never the device Xcode uses for manual testing
xcrun simctl boot $UDID; xcrun simctl uninstall $UDID io.anes.gummyjoy; xcrun simctl install $UDID /tmp/match3-dd/Build/Products/Debug-iphonesimulator/GummyJoy.app
# Uninstall first: `simctl install` over an existing app sometimes silently keeps the old build.
# Values written with `simctl spawn $UDID defaults write io.anes.gummyjoy ...` survive an uninstall: delete them afterwards (`defaults delete io.anes.gummyjoy <key>`).
# When in doubt compare `stat` of the built binary with `xcrun simctl get_app_container $UDID io.anes.gummyjoy`.
SIMCTL_CHILD_MATCH3_AUTOSTART=1 SIMCTL_CHILD_MATCH3_AUTOPLAY=1 xcrun simctl launch $UDID io.anes.gummyjoy
xcrun simctl io $UDID screenshot --display=1 shot.png   # --display=1 is the main screen on the iPhone Duo device; the default is its cover display
```

Debug-only launch flags (see `DebugFlags.swift`, ignored in Release): `MATCH3_AUTOSTART=1` skips
the Play screen, `MATCH3_AUTOPLAY=1` plays valid moves by itself, `MATCH3_LEVEL=n` starts at level n, `MATCH3_FORGET_SWIPE=1` makes the swipe demo show again, `MATCH3_MUTE=1` silences that launch, `MATCH3_ASSIST=n` forces the assist level, `MATCH3_PANEL=1` opens the caregiver panel, `MATCH3_SESSION_SECONDS=n` ends the session after n seconds, `MATCH3_FREE_LEVELS=n` sets the free-level count, `MATCH3_FREE_COMPLETIONS=n` the lifetime cap (the headless workflow uninstalls first, so the counter starts at 0; on a long-lived simulator use `MATCH3_UNLOCKED=1`), `MATCH3_UNLOCKED=1` simulates the purchase, `MATCH3_HIGH_CONTRAST=1` forces the high-contrast look, `MATCH3_POWER_DEMO=1` plants a striped, a wrapped, a rainbow and a bomb candy on every fresh board. To test every special headlessly flip the Debug caregiver switch (`xcrun simctl spawn $UDID defaults write io.anes.gummyjoy debugAllPowers -bool YES`, and delete it afterwards). Never persist a mute into the simulator's defaults: the same simulator is used for manual testing.
Saved progress lives in the app's UserDefaults key `currentLevel`.
The simulator sometimes paints the Duo's cover camera as a solid black disc at the top right of screenshots (over the end of the progress bar). It is not drawn by the app; ignore it.

Layout note: the iPhone Duo's folded cover screen reports a large one-sided horizontal
safe-area inset (84pt on the right). SwiftUI hit-testing stops at the safe-area edge, so
`RootView` ignores the safe area entirely and re-applies only the top/bottom insets as
padding; the insets are published as `\.screenInsets` for views that must keep clear of
the camera (the progress bar). Never use `ignoresSafeArea` on a child to "center" content.

UI tests: `Match3UITests` drives real touches (`xcodebuild ... -only-testing:Match3UITests test`);
`PowerTests` plays the level 10 lesson by autoplay (a special goes off within two swipes), launches with `MATCH3_POWER_DEMO` and autoplay and checks a special candy goes off, and swipes the planted rainbow (tiles carry their special kind as accessibility value) to check it goes off without a match (`debug.counters` reads `swipes N matches M points P powers T`, P in quarter steps). `PanelTests` holds the logo (the Debug one-finger path of `TwoFingerHold`) and checks the panel opens, and that a short touch does nothing. `ScreenshotTests` is a helper, not a test: with `TEST_RUNNER_MATCH3_HOLD_PANEL=1` in xcodebuild's environment it opens the caregiver panel with the local store attached and holds the Buy row on screen for two 15 s poses so `simctl io screenshot` can capture it with the price (skipped otherwise). Store screenshots are composed from such captures by `Tools/compose-screenshot.swift` (`swiftc -O` it; args: out, width, height, capture, caption, optional crop x y w h) into `Store/screenshots/`, and the landscape product-page header/search assets by `Tools/compose-banner.swift` (out, width, height, capture, candy asset dir); both write PNG without alpha, which App Store Connect requires; the App Store preview video comes from `Tools/make-preview-from-recording.sh` (a screen recording made on a real iPhone, trimmed, scaled to 886 x 1920, re-encoded to spec, optional music loop and a 4 s text overlay from `preview-caption.swift`); App Review rejects previews with any framing around the capture, which is what `Tools/make-preview.sh` (headless Duo recording on the gradient) produced, so that script is kept only for its recording and `preview-clean` disc-patching steps; the simulator's black camera disc blinks, so capture a short series and keep a frame without it (in high contrast it never goes away: crop the bar off). `PurchaseTests` buys the unlock through `SKTestSession` (local store, no sheet; clear the simulator's `allLevelsUnlocked` default before and after; the first run after a bundle-id or `.storekit` change fails with the price not loading, the StoreKit test daemon still holds the old configuration; the second run passes). `SwipeTests` checks every column accepts a swipe and that a caregiver reset unlocks Play without a relaunch (that test expects the simulator's saved level to be past the free count; the runner sets `currentLevel` first). Tiles carry `tile.<row>.<col>` identifiers
and `debug.counters` exposes swipe/match counts in Debug builds.
