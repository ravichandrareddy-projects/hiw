# HIW v3 | Product requirements and implementation plan

**Status** — Planning only. No feature in this document is approved for implementation by this document alone.  
**Baseline** — Android-first Flutter project, commit `eddd620`, reviewed 30 December 2026.  
**Audience** — Product owner, design, engineering agents and QA. “v3” names the roadmap. Leave the published version code and app identity alone until release planning.

## 1. Read this first

The goal is to let someone record a meal from the Android home screen, follow their fitness with or without a wearable, and take their history to another phone without paying for cloud storage.

| Owner decision | What the user must experience |
|---|---|
| Nutrition stays home | Ordinary launch lands on Nutrition. Keep the current five main tabs. No Nutrition/Fitness switch. A labeled Fitness button floats at bottom right above the main navigation. |
| Fitness opens separately | Open a full-screen Fitness area with its own bottom navigation. Hide the main bar while inside. Back returns to the same Nutrition position. |
| Voice comes first | Build the recording and review path before fitness screens. Finalize Fitness designs with the owner before coding those screens. |
| Two independent installations | HIWT exposes experiments. HIW ships only finished features. Installing or updating either must preserve the other and its records. |
| Local by default | Core tracking and restore work offline without a HIW account or paid server. No automatic uploads. User-controlled encrypted export stays free. |
| Existing avatar | Confirmed logs update existing stats. Leave Blender, rendering, character assets and Gaming World outside this scope. |

This supersedes the earlier segmented-switch proposal. Four Fitness tabs, the HIWT spelling, the `.hiwsave` extension and the engineering choices below are proposed defaults. Changes to those details should preserve the owner decisions above.

**Agent handoff** — When implementation is requested, pick the first incomplete authorized milestone in section 9. Inspect the current branch and existing changes. Keep changes scoped to that milestone. Report files changed, tests run, device evidence, remaining risks and the next milestone. Never uninstall either app, clear user storage, replace signing keys or publish a build as a shortcut to resolving an installation problem.

## 2. User journeys and navigation

```text
Main app     Foodity | Nutrition (default) | Scanner | History | Avatar
                         └─ Fitness button above the bar, bottom right
                              └─ Today | Workouts | Sleep | Progress

Android widget    Daily summary → Mic → Review → Confirm → Updated summary
                  Bedtime prompt → Start → Wake up → Review → Save

Settings          Data & Backup | Connected devices | Sleep reminders
HIWT only         Developer Center
```

**Navigation details** — Keep the Fitness button reachable above gesture insets. Add space below Nutrition content so it never covers the final action. Hide it during keyboard entry, modal review and scanning. Use one Fitness route with independent tab state. Back dismisses a detail first, then exits Fitness from a tab root. Preserve an in-progress workout across tabs and exit. A direct widget action returns to the launcher after completion.

### F1–F4. Four Fitness screens

| Screen | Visible first | Details and actions |
|---|---|---|
| **F1 · Today** | Date, activity summary, log activity button, one recent workout and last night's sleep summary | Steps, active minutes, distance and estimated active energy where available. Tap a summary to reach its detail. Show data source and last sync. |
| **F2 · Workouts** | Start workout, log completed activity, saved routines and recent sessions | Walking, running, cycling, strength, yoga, swimming, sports and custom activities. Cardio uses duration and optional distance. Strength uses sets, reps, load, previous values and optional rest timer. Save a routine or repeat a session. |
| **F3 · Sleep** | Start bedtime or wake up, last session, weekly timeline | Enter sleep/wake times manually, review interruptions, edit or discard, add a nap. Display wearable stages only when supplied. Distinguish time in bed, self-reported sleep and device estimates. |
| **F4 · Progress** | Weight chart, workout frequency and a 7/30/90-day selector | Plot raw measurements and a labeled seven-day average using available daily values. Show data gaps and sample count. Drill into activity minutes, distance, strength records and sleep consistency. Optional measurements can follow. |

Keep each screen focused. Put charts and long lists behind the appropriate detail action. Use large tap targets, readable text scaling, accessible labels, reduced motion and a lightweight layout. Missing data reads “No entry” or “Connect device” with a manual alternative. Avoid invented zeros, fabricated sensor values or promises of specific weight loss. Keep intake and estimated expenditure separate.

**Design checkpoint** — After the recording milestone, show the owner two visual treatments for all four screens, including empty, manual, connected and low-end states. Both must preserve this navigation. Obtain the screen selection before implementation.

### Two ways to log, in the same screens

1. **Manual, always available.** Speak, type or select an activity. “I walked 30 minutes and did three sets of 15 push-ups” produces two editable activities. Ask about unclear dates, amounts or units. Confirm once. No wearable or sensor permission required.
2. **Connected, optional.** Start with read-only Android Health Connect. The vendor app syncs supported data from a watch or ring. A person can still add untracked activities manually. Keep source and last sync visible. Offer separate permission choices for activity, sleep, weight and heart rate. Device, vendor, membership and permissions determine availability.

Use Health Connect aggregates where appropriate for overlapping activity and sleep. Keep provider record IDs and origin for individual sessions. Apply updates and deletions, handle expired sync tokens, refresh on foreground and provide manual refresh. Flag overlapping manual and imported sessions for review before counting twice. Preserve manual history on disconnect. Show what imported data will remain and offer removal. Never write simulated HIWT data to a real health store. Start with Samsung Health, Oura and Garmin compatibility tests. Defer direct Bluetooth, live watch streaming and iOS HealthKit.

## 3. Recording and widget

### V1. One flow across entry points

Use Android speech-to-text where on-device recognition and the requested language are available. Check capabilities and language availability before listening. Offer model installation when supported. Aim for under 10 MB of additional bundled voice assets. Treat installed system models and optional downloads separately. Measure the actual release size. If offline speech is unavailable, offer typing and selection. Never silently route voice to an online recognizer.

Use short user-started sessions with visible stop, cancel and an elapsed timer. Allow “Add more” to append another sentence without losing the draft. Stop microphone access on completion, cancellation, timeout or interruption. Discard raw audio and clear temporary transcripts after review. Long uninterrupted dictation and mixed Telugu-English accuracy require device trials.

**Pipeline** — Speech or text → normalize units, language and corrections → identify items → match local foods → calculate portions → editable review → single commit. Reuse the parser for the widget, food search, scanner text mode and explicit Foodity logging. Ordinary chat never creates a log by itself.

| Example | Required behavior |
|---|---|
| “Rice with 25 grams of chicken, 100 grams of curd and a banana. I drank 500 ml of water.” | Show four foods and water. Ask how much rice. Keep the other quantities intact. Offer preparation choices where they affect the match. Calculate meal totals from the selected food records. |
| “Morning rendu idli, oka dosa tinna.” | Propose two idlis and one dosa for breakfast. If recognition is uncertain, show editable choices or typed input. |
| “Actually, make that two bananas.” | Update the existing draft line instead of appending a duplicate. |
| “Half a litre of water.” | Propose 500 ml. Save hydration only, with no meal award. |
| “Yesterday at dinner…” | Show the resolved local date before confirmation. A backdated entry must leave today's unrelated records intact. |

Support grams, millilitres, pieces, bowls, glasses, bottles, plates and regional units. Offer a remembered serving as a visible suggestion. Resolve missing or ambiguous values before saving. Never invent a food match or silently drop an unmatched item.

### W1. Android home-screen widget

Start with a resizable 4×2 rectangle. The right side holds the microphone. Use Kotlin and Android widget APIs with a small bridge to the shared logging logic. The widget reads a compact dated summary. It must work when the Flutter UI is closed and must avoid loading the avatar, camera or full food index.

| State | Content | Actions |
|---|---|---|
| Today | Calories eaten, protein in grams, water in ml/L, right-side mic | Record, quick water, open Nutrition |
| Listening | Recording indicator, elapsed time, lightweight animated indicator where supported | Stop, Cancel |
| Review | This meal's items, portions, estimated calories, protein and water, distinct from daily totals | Confirm, Edit, Cancel. Expand long or uncertain drafts into a compact review panel. |
| Saved | Acknowledgment followed by refreshed daily totals | Undo, then return to Today |
| Bedtime / active sleep | Suggested bedtime action or start time and Wake up | Start, Later, Dismiss, Wake up. Keep food logging reachable. |
| Unavailable | Specific reason such as missing permission, language pack or storage | Fix, Type, Retry or Cancel |

Request microphone permission visibly on first use. Where supported, use a user-triggered microphone foreground service with a visible notification and Stop control. If a launcher, Android version or recognizer prevents the expected interaction, use a small visible recorder panel with the full waveform. Keep ordinary confirmation inside the widget whenever possible. Never run a permanent listening service.

Active recording and unsaved review take priority over bedtime suggestions. Preserve an existing sleep start while logging food. Refresh all widget instances on commit, undo, restore, date change and reopening. Discard expired drafts safely. Include a privacy option to hide totals. Smaller and larger widgets can follow after 4×2 passes QA.

## 4. Sleep without a watch

**S1. Bedtime suggestion.** Let users enable reminders, set a bedtime window, choose days and adjust for shift work. After enough confirmed nights, offer a typical bedtime based on local history. Start with the configured window. Never infer sleep solely from the clock. Show “Going to sleep?” with Start, Later or Dismiss. Suppress repeated prompts for that night after dismissal.

**S2. Start and finish.** Start saves a durable pending session immediately. It survives app closure and ordinary reboot. The widget shows “Bedtime started” and Wake up. Wake up opens a review of start, end and duration, with Edit, Save and Discard. If the user forgets, offer a review on next use. Keep the end time unconfirmed until reviewed. Handle naps, midnight, time-zone changes and overlapping sessions. Attribute the night to the wake date and retain both timestamps and offsets.

**S3. Optional phone activity check.** Default off. Explain Android Usage Access separately before opening system settings. With consent, query only the pending interval on wake where supported. Reduce relevant interactive/non-interactive transitions to a temporary summary. Never persist app names, browsing activity, notifications, messages or a raw event timeline. No continuous polling, accessibility service, microphone or camera monitoring for sleep.

Example prompt — “Your phone was active during part of this session. Adjust your bedtime?” Allow Keep, Edit or Dismiss. Screen state cannot establish whether a person was asleep. A phone may play audio, be shared or sit unused while the owner is awake. No automatic subtraction, accusation or score penalty. If permission is declined or events are incomplete, manual review still works.

**S4. Wearable reconciliation.** If a ring or watch later reports the same night, show both sources. Offer the device estimate, manual entry or edited times as the primary session. Count the night once. Keep device stages linked to their original interval.

## 5. Data & Backup | Portable save files

**User promise** — HIW saves progress on this phone after each confirmed change. A user can export an encrypted file and restore it on a different phone without a HIW server. A reboot preserves app data. Clearing app storage, uninstalling, losing the phone or factory resetting it can destroy every internal copy. A separate copy outside the device is essential for recovery.

### B1. Automatic local protection

- Commit every confirmed create, edit, deletion, undo and relevant setting change to durable local storage. Include pending sleep starts and explicitly saved workout drafts. Assign a stable ID and monotonically increasing revision. Never rely on app shutdown to save.
- Keep an encrypted private recovery file plus a short change journal. Record the pending recovery change atomically with the underlying write. Advance the recovery copy after each change, batching closely spaced updates. Compact periodically so one water log does not rewrite years of history. Replay pending changes after interruption.
- Write a temporary checkpoint, validate it, then replace the prior checkpoint atomically. Retain one previous verified copy if space allows. Ensure deleted records cannot silently return on normal recovery. On deliberate erase-all, remove the recovery copies, journal, private keys, drafts and widget data too.
- Keep recovery data outside disposable cache. If storage runs low, evict rebuildable caches first. Show “Recovery copy out of date” and retry if checkpointing fails. If the primary commit fails, report the failure and keep the draft. Never report an unsaved entry as saved.
- Configure and test Android cloud backup and device-transfer exclusions for sensitive stores, keys and recovery files. Check the merged release manifest, legacy backup rules and modern data extraction rules. Test on multiple manufacturers before making privacy claims.

### B2. What people see in Settings → Data & Backup

| Control | Expected behavior |
|---|---|
| Saved on this phone | Last committed change, last verified recovery copy, health of the copy and storage used |
| Export my progress | Show categories, estimated size and last export. Create an encrypted file such as `HIW-2026-12-30.hiwsave`. Save through the system picker or share through Android's share sheet. |
| Share a copy | User selects Files, Drive, email, WhatsApp or another compatible destination. Explain that the selected recipient or provider receives a copy. Never auto-send or include the password in the message. |
| Restore from file | Also available during first-run setup before creating a new profile. Select file, enter passphrase, verify, preview and confirm. |
| Backup reminder | Optional local reminder after a user-selected interval or number of new entries. Display “Changes since last export” so users know an older file is a snapshot. |
| Storage manager | Separate personal records, recovery copies, downloaded food packs, optional media and disposable cache. Show reclaimable bytes before cleanup. |

Export is one visible action with necessary password and destination prompts. A successful share-sheet handoff does not prove remote delivery. Distinguish “File created” from “Saved externally.” Before a reset, encourage testing the file with **Verify backup**, which checks it without changing live data. Explain that deleting app data cannot delete copies already shared elsewhere.

### B3. File contents and protection

Use a **versioned portable data format**. The extension identifies the file. Compression controls size and authenticated encryption protects the contents. The first archive format can be version 1 even though the product roadmap is v3.

| Include by default | Separate opt-in or reconnect | Always exclude |
|---|---|---|
| Local profile, goals, meal timestamps, food names and nutrient snapshots, portions, water, favorites, recipes, routines, workouts, manual sleep, weight, habits, streaks, avatar progress, approved preferences and reminders | Private journal/chat history and selected media require explicit choice. Reconnect Health Connect for provider data. Explain possible gaps before export. Recheck permissions and purchases on the destination. | Login credentials, tokens, billing grants, tester flags, API keys, device keys, raw recordings, phone-usage events, debugging logs, caches, bundled models and global food database |

Preserve user-created foods and their historical values even if a regional pack is absent or a food ID changes. Include all other user-created progress discovered in the storage inventory or disclose exclusions before export. Never silently lose records. Keep theme presets separate from health backups.

**Proposed engineering defaults**

1. Use a maintained library for authenticated file encryption. Protect the private recovery key with Android Keystore. For export, use a portable passphrase-derived key with a fresh salt, independent of the original device. Explain that HIW cannot recover a forgotten passphrase. Never require the old phone to unlock a portable file.
2. Stream a consistent snapshot through compression and authenticated encryption. A candidate is libsodium Argon2id password derivation and secretstream with a required final tag. Use established library APIs. Benchmark resource settings on low-end devices. Keep only essential format and key-derivation metadata outside the encrypted payload and authenticate it.
3. Store an encrypted manifest containing format/schema versions, app version, environment, creation time, revision, sections, counts and integrity information. Use stable IDs, explicit units, source and timestamps. Keep filenames free of personal details. Clean temporary shares after a bounded lifetime.
4. Show measured size. A small text-only history may fit in kilobytes. Years of data or media can require megabytes. No fixed 100 KB or 1 MB promise. Never truncate history to meet a size target.

### B4. Restore without losing existing progress

1. Validate the format, supported version, input lengths, resource limits and free space before processing. Reject excessive password-derivation costs, oversized decompression, invalid paths and unsupported future versions. No arbitrary object deserialization.
2. Authenticate and decode into private staging storage. Verify all sections, IDs, counts and relationships. Migrate older schemas on the staged copy. Reject incomplete, altered or wrong-password files without touching live records.
3. Preview backup date, included and excluded sections, counts and current-device changes that would be replaced. For v3 use **restore into an empty profile** or **replace after explicit confirmation**. Offer export of current progress before replacement. Defer automatic merging.
4. Pause concurrent writes, verify the live revision has not changed since preview, save a rollback checkpoint and switch to the validated data atomically. Recover to one complete version after process death. Never partially mix both profiles.
5. Rebuild derived totals, widget snapshots, local reminders and progress without replaying rewards. Show restored counts, reconnect prompts and any unavailable sections. Reimporting the same archive cannot duplicate meals, workouts or XP.
6. Separate HIWT fixtures from real progress. Production rejects test archives. Provide a deliberate, tested migration for genuine data from the existing pre-flavor installation before any signing transition. Never depend on uninstalling the old app to obtain its data.

### B5. Future cloud option

The first release needs no HIW cloud backup infrastructure. Manual save, verification and restore remain free. Later, offer optional encrypted cloud copies with explicit consent, visible last success, retention controls, download, disable and delete. Premium eligibility alone never initiates an upload. Full bidirectional sync requires a separate conflict-resolution design.

Use available free space and a user-controlled cache budget to adjust optional country packs, thumbnails and other replaceable data. Do not infer consent from storage capacity. Clearing cache must preserve personal data and never trigger an upload.

## 6. HIW and HIWT

| Area | HIW production | HIWT testing |
|---|---|---|
| Identity | Keep `com.valtooy.hiw` and normal icon | `com.valtooy.hiw.test`, visible T badge, distinct widget label |
| Controls | Curated design and approved settings | Existing testing tools plus Developer Center |
| Data | Real local progress, no test grants | Separate sandbox, synthetic fixtures and isolated integrations |
| Distribution | Proper release signing, no activation gate | Independently updateable test build, with profile builds for measurements |

Use Flutter/Android product flavors from one repository. Separate app labels, signing configuration, file authorities, OAuth callbacks, notification/widget actions, credentials and any backend projects. Test and production can both be granted access to the same system health store, so default HIWT to fixtures. Require explicit enablement for read-only real data. Never store real health data in diagnostic exports.

**HIWT Developer Center**

- **Design lab** — Color, opacity, blur, spacing, typography, navigation, animation speed, widget sizes, dark/light and low-end modes. Save, compare and export allowlisted visual presets. Promote reviewed design values only.
- **Voice lab** — Locale and offline capability, item and quantity matches, ambiguities, correction rate and latency. Default to synthetic utterances. Inspect real transcripts only transiently during a deliberate test.
- **Fitness simulator** — Manual days, missing permissions, duplicate sources, late sync, night shifts, naps, incomplete sessions, disconnected devices and time-zone changes.
- **Performance lab** — Cold launch, frame timings, FPS, peak memory, database queries, widget responsiveness and backup time/size. Compare profile or release builds on physical devices.
- **Recovery lab** — Synthetic large histories, legacy archives, interrupted writes, low disk, wrong password, corrupt files and a restore dry run. Destructive test controls operate only on clearly labeled fixtures.

Exclude developer routes, commands, mock purchases, tester codes, test assets and unrestricted theme controls from production builds. Verify the release artifact as well as the visible UI.

## 7. Existing code and data contracts

| Baseline evidence | Required change |
|---|---|
| `lib/main.dart` starts the main shell at index 1 and checks tester verification. `lib/screens/food_screen.dart` is the active Nutrition surface. | Integrate the Fitness button in the active shell. Do not build against the unused `home_screen.dart` alone. Remove the production tester dependency. |
| `lib/screens/food_result_screen.dart`, `lib/screens/food_screen.dart` and `lib/avatar/avatar_store.dart` separate saving and rewards. | Use one confirmation command with a stable operation ID and a single local writer. Route widget, voice, text and scanner through it. |
| `lib/core/nutrition_store.dart` clears older daily items. `lib/core/history_store.dart` reconstructs historical macros as zero. | Preserve durable per-item nutrient and portion snapshots before daily cleanup. Migrate recoverable values and mark unavailable legacy values unknown. Never invent old protein totals. |
| `lib/core/water_store.dart` counts glasses, blocks repeats for an hour and caps daily ticks at 16. | Store actual volume in ml with time and source. Separate game reward limits from recording. Preserve legacy glass counts with known conversion settings or label estimates. Update habits, widgets and avatar consumers. |
| `lib/hive/hive_init.dart`, other Hive boxes and SharedPreferences hold different parts of progress. | Inventory every store before migration. Define a versioned export allowlist and a test proving each included field round-trips. Never copy the entire sandbox. |
| `lib/services/analytics_service.dart`, `lib/services/cloud_sync_service.dart`, `lib/core/nutrition_store.dart` and `lib/main.dart` include Firebase initialization and optional remote writes. | Disable unsolicited collection and cloud writes at native initialization and in Dart. Audit AI, barcode, auth, analytics, OS backup and logging paths. Clearly disclose any separately invoked online feature. |
| `android/app/build.gradle.kts` uses debug signing for release. The manifest and `lib/core/auth_service.dart` use common callback schemes. | Check installed IDs and signing certificates before upgrades. Split callbacks and test both installations together. |

**Single-write rule** — Prefer a transactional local store for new durable logs. One transaction records the event, revision, recovery journal entry and pending side effects. Apply projections and awards once per operation ID. A meal with four ingredients grants one meal event. Water is tracked independently. Undo reverses the same event including effects. An edit replaces it. Retries, midnight rollover and imports never duplicate records. Prevent independent widget and Flutter writers from opening conflicting stores.

**Scale** — The checkout declares 996,783 country records. The owner's separate 3.5-million dataset is the target, pending import and validation. Replace startup loading and full-table scanning in `lib/core/food_nutrition_database.dart` and `lib/core/food_search_service.dart` with a benchmarked disk index such as SQLite FTS5. Prioritize local favorites, recent and regional names. Offer verified optional offline packs and incremental updates. Preserve manual custom foods. Keep the catalog and indexes out of save files.

## 8. Release checks

| Test | Pass condition |
|---|---|
| Side by side | Install both, pin both widgets, log distinct meals, update each independently and verify the other app's data, icon and actions. No uninstall. |
| Voice path | From a closed app, review the rice example, correct a portion, confirm twice and see one meal, 500 ml once and correct rewards. Cancel saves nothing. Undo restores the prior state. |
| Offline privacy | Fresh install, reboot, log, sleep, export and restore with no network. Separately inspect network activity with connectivity enabled. No automatic HIW uploads, SDK telemetry or silent network STT in local mode. |
| Sleep and fitness | Permission denied, overnight reboot, missed wake, screen activity, shift work and imported overlap all preserve manual control. No duplicated sessions or invented values. |
| Recovery | Kill the process during a log, snapshot and restore. Test clear-cache versus clear-storage using fixtures. Restore on a second phone offline without the original device key. Compare counts, portions, nutrients, timestamps, water, workouts, preferences and avatar progress. |
| Error handling | Wrong password, truncated file, tampered content, old schema, future schema and low disk leave live data intact. A failed export never replaces the last good copy. |
| Scale and accessibility | Test a physical 3–4 GB RAM device, a current Android device and two launchers. Check text scaling, small widgets, denied permissions, battery use and repeated cold starts. |

Proposed performance targets on the reference low-end device: usable Nutrition within 2 s, indexed food search p95 under 200 ms, draft ready within 1 s of final transcript and widget refreshed within 1 s of a successful commit. Measure with the actual catalog. Publish results and regressions before claiming success.

## 9. Delivery order

| Milestone | Deliverable and exit condition |
|---|---|
| P0 · Protect existing installs | Inventory stores and signing, preserve current user data, create isolated flavors. Both update independently. |
| P1 · Recording first | Demonstrate offline-capable STT, editable multi-item drafts and typed fallback in HIWT. Run an English, Telugu and mixed-language test set. |
| P2 · Durable logging | Implement the shared writer, ml hydration, complete history and automatic recovery journal. Verify retry, undo and restart behavior. |
| P3 · Widget and app | Deliver the 4×2 widget and in-app mic. Test the complete launcher flow on low-end hardware. |
| P4 · Backup and scale | Deliver encrypted export, verification and restore. Prove two-phone recovery. Benchmark indexed search on the supplied catalog. |
| P5 · Fitness design | Present two design directions for the four screens. Get the owner's screen choice before building. |
| P6 · Manual fitness and sleep | Complete F1–F4, manual voice/text/picker entry, workout persistence, bedtime widget and optional activity review. |
| P7 · Wearables | Read-only Health Connect, source attribution, overlap handling, revoked access and physical-device checks. |
| P8 · Release | Validate all section 8 checks, privacy disclosures, signing, exclusions and clean production UI. Record outstanding risks before release. |

## 10. Engineering references

- [Flutter flavors](https://docs.flutter.dev/deployment/flavors) and [Android update identity](https://developer.android.com/google/play/app-updates)
- [SpeechRecognizer](https://developer.android.com/reference/android/speech/SpeechRecognizer), [widget limits](https://developer.android.com/develop/ui/views/appwidgets) and [foreground microphone restrictions](https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start)
- [Usage access](https://developer.android.com/reference/android/app/usage/UsageStatsManager) and [screen state events](https://developer.android.com/reference/android/app/usage/UsageEvents.Event)
- [Health Connect aggregation](https://developer.android.com/health-and-fitness/health-connect/aggregate-data), [synchronization](https://developer.android.com/health-and-fitness/health-connect/sync-data) and [Google Play health data guidance](https://support.google.com/googleplay/android-developer/answer/12991134)
- [Android automatic backups](https://developer.android.com/identity/data/autobackup), [system document picker](https://developer.android.com/training/data-storage/shared/documents-files) and [Android Keystore](https://developer.android.com/privacy-and-security/keystore)
- [Authenticated file encryption](https://doc.libsodium.org/secret-key_cryptography/secretstream), [password-based key derivation](https://doc.libsodium.org/password_hashing/default_phf) and [SQLite FTS5](https://www.sqlite.org/fts5.html)
