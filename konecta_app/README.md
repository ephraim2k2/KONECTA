# KONECTA Mobile App (Flutter / Dart)

Cross-platform **iOS & Android** scaffold for **KONECTA** (Ride Abuja, Emergency SOS, Stay Abuja, Plans & Roadmap).

This folder is kept separate from the root web prototype (`index.html`, `styles.css`, `app.js`) so your Vercel deployment continues to work untouched.

## Why no `android/` or `ios/` folders yet?
To save disk space on your 2015 Mac (only ~1.2 GB free), this scaffold contains only the lightweight Dart source files. The included [`../codemagic.yaml`](../codemagic.yaml) automatically runs:

```bash
flutter create . --org com.konecta.app --platforms android,ios
```

in the cloud when building on Codemagic.

## Cloud Build Steps (Recommended for 2015 Mac)
1. Push this folder and `codemagic.yaml` to your GitHub repo (`ephraim2k2/KONECTA`).
2. Sign in at https://codemagic.io with GitHub and select `ephraim2k2/KONECTA`.
3. Pick **KONECTA Android Build** (`.apk` / `.aab`) or **KONECTA iOS Build** (`.app`, then add your Apple Developer signing certificates to publish `.ipa` to TestFlight / App Store).

## Local Preview (after freeing 5–10 GB disk space)
```bash
cd konecta_app
flutter create . --org com.konecta.app --platforms web,android,ios
flutter pub get
flutter run -d chrome
```
