# Pulse

An adless, offline music player for Android, built with Flutter. It plays the audio files already on your phone. No ads, no accounts, no tracking: nothing leaves your device.

<img src="assets/logo/pulse-logo-512.png" width="96" alt="Pulse logo">

## Features

- Library scan of the phone's audio files, with a choice of which folders to include
- Songs, Albums, Artists, Playlists and Folders views
- Now Playing with a waveform seek bar, shuffle, repeat and favourites
- Queue: drag to reorder, remove, clear, save as a playlist (long-press any song to queue it)
- Synced lyrics from a `.lrc` file next to the song, or lyrics embedded in MP3 tags
- Search across songs, albums, artists and folders
- Background playback with a media notification and lock-screen controls
- 5-band equalizer, four accent colours

## Build

Requires Flutter 3.50+ and JDK 17 or 21.

```sh
flutter pub get
flutter test
flutter build apk --release
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`. Release builds are signed with the debug key; add your own signing config before publishing to a store.

## License

[MIT](LICENSE)
