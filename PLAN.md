# Tension — blood-pressure tracker (Flutter, Android + iOS)

## Decisions (from the grilling session, 2026-12-17)

| Topic | Decision |
|---|---|
| Stack | Flutter (Dart), single codebase Android + iOS |
| Users | Personal / family use, no store publishing, no accounts |
| OCR | On-device only: Google ML Kit text recognition (`google_mlkit_text_recognition`) |
| Storage | Local SQLite on the phone (`sqflite`); data leaves only through CSV export |
| Capture flow | Photo → OCR → **always** a confirmation screen (editable values) → save |
| Fields | datetime, systolic, diastolic, pulse, arm (left/right), optional note |
| Results | Line chart SYS/DIA/PULSE over time, period selector, reference lines 120/80 & 140/90, period averages, table of readings (edit/delete) |
| Export | Standard CSV: comma separator, ISO 8601 datetime, English headers, shared via the OS share sheet |
| Language | French + English, follows phone locale (fallback English) |
| Reminders | None in v1 |
| Photos | Not kept after OCR |

## Monitor being photographed

Omron upper-arm monitor (see `pictures/`). Seven-segment LCD, three stacked rows,
each with a label on the left: `SYS mmHg`, `DIA mmHg`, `PULSE /min`. Other glyphs
may appear (user icon "1", `OK` badge, `SYS/DIA ▲` indicator, battery, `-:--` clock).
Sample values: 110/74/78, 123/89/66, 136/91/73, 136/94/73.

## Architecture

```
lib/
  main.dart                     app, theme, localization delegates, routes
  l10n/app_en.arb, app_fr.arb   strings (flutter gen-l10n)
  models/reading.dart           Reading {id, takenAt, systolic, diastolic, pulse, arm, note}; enum Arm {left, right}
  data/reading_repository.dart  sqflite CRUD + query by period
  data/csv_exporter.dart        List<Reading> -> CSV string (pure) + write file & share
  ocr/ocr_types.dart            OcrElement {text, Rect box}; OcrResult {systolic?, diastolic?, pulse?, confidence}
  ocr/reading_parser.dart       PURE Dart: List<OcrElement> -> OcrResult (all the smarts, fully unit-tested)
  ocr/mlkit_reader.dart         thin wrapper: image path -> ML Kit -> List<OcrElement> -> parser
  state/                        Riverpod providers (repository, readings for period, last-used arm)
  ui/home_screen.dart           latest reading card + big "New measurement" button + nav to results
  ui/confirm_screen.dart        editable SYS/DIA/PULSE, Left/Right toggle (defaults to last used), date/time (default now, editable), note, Save
  ui/results_screen.dart        period chips (7d/30d/90d/all), chart, averages card, readings list, Export button
  ui/widgets/bp_chart.dart      fl_chart line chart + reference lines
test/
  reading_parser_test.dart      fixtures that mimic ML Kit output for the 4 sample photos + edge cases
  csv_exporter_test.dart
  reading_repository_test.dart  (sqflite_common_ffi)
```

### Packages
`google_mlkit_text_recognition`, `image_picker`, `sqflite`, `sqflite_common_ffi` (dev, tests),
`path_provider`, `share_plus`, `csv`, `fl_chart`, `flutter_riverpod`, `intl`, `flutter_localizations`,
`shared_preferences` (last-used arm).

### How photos are read (updated after testing with real photos)
ML Kit alone read **0 of the 4** sample photos: it finds the printed labels but not the LCD digits. So:
1. ML Kit locates the `SYS` / `DIA` / `PULSE` labels (two of three are enough).
2. `lib/ocr/seven_segment.dart` uses them to straighten the display, removes shadows and reflections, and checks which
   segments are dark. The digit layout is measured on this Omron model; another monitor needs its own constants.
3. An unclear row is left empty for the user to type, rather than guessed.
4. If the labels are not found, the text parser below is used as a fallback, never with `high` confidence.

Check on real photos: `./tool/gen_sample_photos.sh`, then
`flutter test integration_test/ocr_samples_test.dart -d <device>`.

ML Kit on iOS comes through Swift Package Manager and needs two manual settings, both in the repo:
`ios/Runner/LatinOCRResources.bundle` (the model; match the plugin's `google-mlkit-swiftpm` version when upgrading)
and the `-ObjC` linker flag in `ios/Flutter/*.xcconfig`. Without them the app crashes at the first photo.

### Fallback text parser strategy
ML Kit struggles with seven-segment digits, so the parser must be forgiving:
1. **Normalize confusables** in candidate tokens: `O o D Q → 0`, `l I i | ! → 1`, `Z z → 2`,
   `S s → 5`, `G b → 6`, `T → 7`, `B → 8`, `g q → 9`; strip spaces inside a token.
2. **Anchor on labels**: find `SYS`, `DIA`, `PULSE` (fuzzy: `5YS`, `DlA`, `PUL5E`…). For each label take the numeric
   token whose box vertical centre is closest to the label's and lies to its right.
3. **Fallback by layout**: if labels are missing, take numeric tokens of 2–3 digits, ignore tiny ones
   (height < 40 % of the largest), sort by vertical position → top = SYS, middle = DIA, bottom = PULSE.
4. **Plausibility**: SYS 60–260, DIA 30–160, PULSE 30–220, SYS > DIA. Discard implausible values (leave field empty).
5. Return confidence: `high` (all 3 found via labels and plausible), `partial`, `none`.

The confirm screen highlights empty or suspicious fields. If OCR finds nothing, the fields are empty and the user types the values.

### CSV format
```
datetime,systolic,diastolic,pulse,arm,note
2026-12-17T08:02:00+01:00,123,89,66,left,"after coffee"
```
RFC 4180 quoting; file name `tension_YYYY-MM-DD.csv`; exports the currently selected period.

## Build order / agent split
1. **Phase 1 — scaffold + data (1 agent).** `flutter create` (org `com.tension`, Android + iOS only), add all
   packages, platform setup (camera permission strings in Info.plist, iOS min 15.5 for ML Kit, Android minSdk 21+),
   l10n setup, model, repository, CSV exporter, tests. Must pass `flutter analyze` and `flutter test`.
2. **Phase 2 — in parallel, disjoint folders:**
   - **OCR agent**: `lib/ocr/**` + `test/reading_parser_test.dart`.
   - **UI agent**: `lib/ui/**`, `lib/state/**`, `lib/main.dart`, ARB strings. Uses the `OcrResult` interface from phase 1 stubs.
3. **Phase 3 — integration (me).** `flutter analyze`, `flutter test`, wire-up fixes, then you test on a real phone.

## Out of scope for v1
Reminders, cloud sync, multiple profiles, keeping photos, gallery import, PDF report, Bluetooth monitor import.
