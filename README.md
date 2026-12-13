# 🎸 MiniTuner

A guitar tuner app built with Flutter. It tunes your guitar quickly and with high accuracy.

## How to use

1. Tap the mic button.
2. Pluck a string.
3. MiniTuner shows which string it heard, its frequency, and how far off it is in cents.
4. Follow the hint on screen: tighten the string if it's too low, loosen it if it's too high.

When a string stays in tune, it gets a green ring at the top of the screen, so you can see which strings are done.

It's made for standard tuning: E2, A2, D3, G3, B3, E4.

## Install

1. Go to the [Releases page](https://github.com/sobhanbahramidev/MiniTuner/releases/latest).
2. Download the APK file.
3. Open it on your Android phone and install it. If your phone asks, allow installing apps from this source.
4. Allow microphone access when the app asks.

## For developers

### Run the project

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install).

```bash
git clone https://github.com/sobhanbahramidev/MiniTuner.git
cd MiniTuner
flutter pub get
flutter run
```

### How it works

The app records audio from the microphone and detects the pitch with the YIN algorithm. It then picks the closest guitar string and shows the difference in cents on a gauge.

### Contributing

1. Fork the repo
2. Create a branch for your change
3. Commit and push
4. Open a Pull Request

## Author

[Sobhan Bahrami](https://github.com/sobhanbahramidev)
