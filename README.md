<img src="assets/icon/icon-512.png" width="96" alt="TensioSnap icon">

# TensioSnap

A blood-pressure logbook for iPhone and Android that reads the monitor with the camera. In English and French.

| Home | Live scan | Check | Results |
| --- | --- | --- | --- |
| <img src="docs/screenshots/en-home.png" width="200" alt="Home screen with the latest reading"> | <img src="docs/screenshots/en-scan.png" width="200" alt="Live scan of a blood-pressure monitor with all three values confirmed"> | <img src="docs/screenshots/en-confirm.png" width="200" alt="Form to check the values, arm, date and note"> | <img src="docs/screenshots/en-results.png" width="200" alt="Chart, averages and list of readings"> |

*The scan is a real photo read by the app; the history is invented.*

- Point the phone at the monitor: values appear over the display as they are confirmed, from 1/3 to 3/3.
- Check the values, choose the left or right arm, add a note if you like.
- Chart, averages for each arm, and CSV export and import.
- Readings stay on the phone. No account, no ads. [Privacy policy](docs/privacy/en.md) ([français](docs/privacy/fr.md))

**Not a medical device.** TensioSnap does not measure blood pressure and does not diagnose, treat, cure or prevent any medical condition. Always compare the values with your monitor, and consult a healthcare professional for medical advice.

## Status

- iPhone: works, tested on an iPhone 15.
- Android: builds and starts in an emulator. Scanning has not been tested on a real phone yet.
- Scanning is tuned for one Omron upper-arm monitor. Other models may not be read; typing the values always works.

## How scanning works

Google ML Kit finds the printed SYS, DIA and PULSE labels, on the device. It cannot read the LCD digits, so the app uses the labels to locate the display and reads the digits with its own seven-segment decoder (`lib/ocr/seven_segment.dart`). During a live scan, a value is confirmed only after several frames agree (`lib/scan/scan_tracker.dart`).

## Development

Needs Flutter 3.50 or later.

```sh
flutter pub get
flutter run
flutter analyze
flutter test
./tool/screenshots.sh <simulator-udid> <photo.jpeg>   # redraws docs/screenshots
```

Some tests use personal photos that are not in the repository; they are skipped without them.

## Android builds

The [Android APK workflow](.github/workflows/android.yml) runs the tests, builds an APK, starts it in an emulator, and publishes it under Releases. It runs on every push to `main` that changes the app, or by hand from the Actions tab.

Publishing needs two repository secrets, `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEYSTORE_PASSWORD` (a PKCS12 keystore with the alias `tensiosnap`). Always keep the same key: Android refuses updates signed with another one.

Design notes are in [PLAN.md](PLAN.md), store texts in [docs/store](docs/store).

## Licence

[MIT](LICENSE). Google ML Kit, used to find the text on the monitor, has its own [terms](https://developers.google.com/ml-kit/terms).
