<div align="center">

# 🎸 MiniTuner

**A small, simple guitar tuner that does one thing well: helps you sound good.**

Built with Flutter · Android & iOS

<!-- Add a logo or screenshot here, e.g.:
<img src="screenshots/home.png" width="260" alt="MiniTuner home screen" />
-->

</div>

---

## Why MiniTuner?

Every guitarist knows the moment: you pick up the guitar, play a chord, and something just sounds *off*.
You don't need a huge app full of menus and ads to fix that. You need a tuner that opens fast, listens, and tells you what to do.

That's MiniTuner. Small, quick, and out of your way, so you can get back to playing.

## ✨ Features

<!-- Edit this list to match what the app really does today. -->

- 🎤 **Listens through your microphone** and detects the pitch of the string you play
- 🎯 **Shows the note and how far off you are**, so you know whether to tighten or loosen
- 🪶 **Lightweight and simple**: one screen, no clutter
- 📱 **Cross-platform**: one codebase with Flutter

## 📸 Screenshots

<!-- Drop your screenshots in a /screenshots folder and uncomment:

| Home | Tuning |
| :---: | :---: |
| <img src="screenshots/home.png" width="240" /> | <img src="screenshots/tuning.png" width="240" /> |
-->

*Coming soon.*

## 🚀 Getting started

### Requirements

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel)
- Android Studio or VS Code with the Flutter extension
- A real device is recommended: microphone input is unreliable on most emulators

### Run it

```bash
# 1. Clone the repo
git clone https://github.com/sobhanbahramidev/MiniTuner.git
cd MiniTuner

# 2. Install dependencies
flutter pub get

# 3. Run on a connected device
flutter run
```

### Build a release

```bash
# Android APK
flutter build apk --release

# Android App Bundle (for Google Play)
flutter build appbundle --release
```

## 🔐 Permissions

MiniTuner needs **microphone access** to hear your guitar. Audio is processed on your device for pitch detection only.

<!-- If this is true for your app, keep the sentence above. If you store or send audio anywhere, update it. -->

## 🗂 Project structure

```
MiniTuner/
├── lib/          # App source code
├── assets/       # Images, sounds, fonts
├── android/      # Android platform files
├── ios/          # iOS platform files
├── test/         # Tests
└── pubspec.yaml  # Dependencies and app config
```

## 🛣 Roadmap

<!-- Keep only what you actually plan to do. -->

- [ ] Alternate tunings (Drop D, DADGAD, Open G…)
- [ ] Support for other instruments (ukulele, bass)
- [ ] Reference tone playback for each string
- [ ] Dark / light theme

Got an idea? Open an issue. I'd love to hear it.

## 🤝 Contributing

Contributions, bug reports, and suggestions are all welcome.

1. Fork the repo
2. Create your branch: `git checkout -b feature/my-idea`
3. Commit your changes: `git commit -m "Add my idea"`
4. Push to the branch: `git push origin feature/my-idea`
5. Open a Pull Request

## 📄 License

<!-- Choose a license and add a LICENSE file. MIT is a popular, permissive choice. -->

Distributed under the MIT License. See `LICENSE` for details.

## 💛 Author

Made with care (and a slightly out-of-tune guitar) by [@sobhanbahramidev](https://github.com/sobhanbahramidev).

If MiniTuner helped you, a ⭐ on the repo would make my day.
