# Store rules and declarations

Checked on 17 December 2026. A reading of the published rules, not legal advice.

## Chart lines

The chart used to label 120/80 "Normal" and 140/90 "High". It now shows plain grey lines with numbers only.

- EU guidance [MDCG 2019-11 rev.1](https://health.ec.europa.eu/document/download/b45335c5-1679-4c71-a91c-fc7a4d37f12b_en): software that only stores, formats or archives data is not a medical device. One of its examples of medical device software is blood-pressure self-monitoring software that controls the monitor and "analyses and interprets data". Labels that judge a reading move the app in that direction. Averages are a simple calculation, but they mean the app is not a pure archive either; the guidance does not settle that case.
- The labels were also questionable: 140/90 is the threshold in a doctor's office. The one commonly used at home is [135/85](https://pmc.ncbi.nlm.nih.gov/articles/PMC9904446).

Do not add coloured zones, alerts, risk levels or advice without reviewing this again.

## Apple

- [Guideline 1.4.1](https://developer.apple.com/app-store/review/guidelines/): an app may not claim to measure blood pressure with the phone's sensors. The listing says a monitor is required.
- Guideline 2.3.7: no trademarks in the keywords, so "Omron" appears only in the description, as compatibility information.
- Guideline 5.1.1: privacy policy linked in App Store Connect and in the app (info button).
- Guideline 5.1.3: health data may not be used for advertising or data mining. It is not.
- [Medical device status](https://developer.apple.com/help/app-store-connect/manage-app-information/declare-regulated-medical-device-status) must be declared for Health & Fitness or Medical apps. Planned answer: No.
- Privacy label: not "Data Not Collected", because of ML Kit. Its bundled manifests declare, not linked to the user and without tracking: Device ID, Product Interaction, Performance Data, Other Diagnostic Data, Other User Content, Other Data Types. Purposes: analytics and app functionality.

## Google Play

- [Health policy](https://support.google.com/googleplay/android-developer/answer/16679511): health apps declaration form, public web page for the policy (no PDF), policy in the app, hardware and camera needs in the description, the "not a medical device" sentence, and a reminder to consult a professional. The listing includes these.
- Data safety form: declare ML Kit's data using [Google's list](https://developers.google.com/ml-kit/android-data-disclosure) (encrypted in transit, not shared with third parties).
- [Personal accounts created after 13 November 2023](https://support.google.com/googleplay/android-developer/answer/14151465): a closed test with at least 12 testers for 14 days in a row before release.

## ML Kit

[Google's terms](https://developers.google.com/ml-kit/terms) say images and results are processed on the device and not sent to Google. ML Kit does send usage metrics, and the app must tell its users. The [iOS list](https://developers.google.com/ml-kit/ios-data-disclosure) is the source for the privacy policy.

## Before submitting

- [x] Publisher name and contact e-mail in `docs/privacy/*.md`.
- [x] Privacy policy at a public web address: https://github.com/aluneau/tensiosnap/blob/main/docs/privacy/en.md and https://github.com/aluneau/tensiosnap/blob/main/docs/privacy/fr.md
- [ ] Apple Developer and Google Play accounts.
- [ ] Trademark search for "TensioSnap" (INPI, TMview).
- [ ] Test scanning, saving and export on a real Android phone (the app builds and starts in an emulator).
- [ ] iPad: test and take screenshots, or limit the app to iPhone.
- [ ] Translate the iOS camera permission text into French.
- [ ] Google Play feature graphic (1024 × 500) and Android screenshots.
