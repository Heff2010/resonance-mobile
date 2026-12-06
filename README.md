<p align="center"><img src="images/finamp_cropped.png" width="96" alt="Resonance icon"></p>

# Resonance for iPhone and Android

> **EXPERIMENTAL:** Resonance is an early, experimental project. Expect bugs and breaking changes between versions, and use it at your own risk.

> **This repo is only the phone app.** It's the mobile frontend for Resonance, a self-hosted music project whose server parts (the sonic-analysis engine and the Jellyfin plugin) are **currently private**. Without them, this app still works as a plain Jellyfin music player, but the Resonance features (Mix, Drift and Keep playing) won't be available.

Resonance is a music-first player for your own library on a [Jellyfin](https://jellyfin.org) server. It's built for listening to music, with no movies or TV anywhere.

## Based on Finamp

This app started from [Finamp](https://github.com/jmshrv/finamp), the open-source Jellyfin music player by James Harvey and the Finamp contributors, at commit [`c5038f6`](https://github.com/jmshrv/finamp/commit/c5038f6d66ac679bf84bec8df13b3a78de660fc7). Thank you to everyone who built it. Resonance has its own name, icon and look, adds the Resonance features, and removes parts it doesn't need. It isn't affiliated with or endorsed by the Finamp project, so please don't report Resonance bugs to Finamp.

Like Finamp, this app is licensed under the [Mozilla Public License 2.0](LICENSE). See [NOTICE](NOTICE).

## What it does

- Signs in to your Jellyfin server, with a password or Quick Connect.
- Browses and plays your music, in the background and from the lock screen.
- Downloads music for offline listening.
- **Coming next:** Mix (songs that sound like the one you picked), Drift (a playlist that travels from one song to another), and Keep playing (when the queue ends, it rolls into a Mix). These need the Resonance Jellyfin plugin.

## Installing

There's no App Store or Play Store version. Every build makes two files:

| File | For | How to install |
| --- | --- | --- |
| `Resonance.ipa` | iPhone | Unsigned. Sign and install it with [Feather](https://github.com/khcrysalis/Feather) and your own Apple developer certificate. |
| `Resonance.apk` | Android | Open it on the phone and allow installing from your browser when asked. |

Get them from the [Releases](../../releases) page, or from the **Artifacts** section of a run on the [Actions](../../actions) tab (you need to be signed in to GitHub).

### iPhone, with Feather

1. In Safari, download `Resonance.ipa`. If you get a `.zip`, tap it in the Files app to unpack it.
2. In Feather, open the **Library** tab › **Import** › pick `Resonance.ipa`.
3. Under **Downloaded Apps**, tap Resonance › **Sign**.
4. Tap **Install** and confirm.
5. Open Resonance and enter your Jellyfin server's address, for example `http://192.168.1.10:8096`.

To update, repeat the same steps with the new file. Your sign-in and downloads stay.

**Not included:** CarPlay and Siri. Apple only allows those in App Store apps. Lock-screen, Bluetooth and car steering-wheel controls still work.

## Building it yourself

The [Build workflow](.github/workflows/build.yml) builds both files on GitHub's machines, so you don't need a Mac. To build locally, install the Flutter version named in `.flutter-version`, then:

```sh
flutter pub get
flutter build apk --release                 # Android
flutter build ios --release --no-codesign   # iPhone (needs a Mac)
```
