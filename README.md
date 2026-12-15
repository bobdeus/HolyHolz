# HolyHolz

A portrait arcade game for Android. Drag an 11-centimetre hole through an orchard, timber camp, fishing harbour or lunar freight yard. Eat cherries, acorns or shells, chase wandering creatures, then grow wide enough to swallow the neighbourhood.

## Play

Install the signed APK from [GitHub Releases](https://github.com/bobdeus/HolyHolz/releases/latest) on an Android 7 or newer arm64 or x86-64 device. Allow your browser or file manager to install unknown apps if Android prompts. The package, `com.holyholz.arcade`, and release key support in-place upgrades and preserve the field journal.

Starting with 0.3.5, HolyHolz checks for stable releases when you open the game. Tap the update on the main menu to download the APK. HolyHolz verifies the download and opens the Android installer. You can also check from **Options → Automatic updates**.

For updates while the game is closed, use **Set up in Obtainium** on the same screen. Allow Obtainium to install apps. On Android 12 or newer, install one HolyHolz update through Obtainium and enable background silent installs in its settings. Earlier Android versions prompt you to install available updates. [Obtainium background updates](https://wiki.obtainium.imranr.dev/app_tracking/#background-updates)

Drag anywhere in the clearing to steer. Drag farther to move faster. Lift to stop. On desktop, use the mouse, arrow keys or WASD. The pause button, Android Back and the P key pause the clock.

The field journal holds 24 clearings. Fir Hollow and Cherry Jubilee are both open from the start. Clearing the displayed percentage earns one star and opens the next route. Halfway from the target to a full clear earns two stars. Swallow every prop for three. A star pays 4 coins each time you earn it and another 6 on the first award for that clearing. A perfect new clear pays 30 coins and a perfect replay pays 12. Consecutive swallows within 0.6 seconds multiply the score up to five times. The meter awards clearing progress by size, from 1 unit for a tiny pickup to 21 for a whole building. Score and combos are tracked separately. Both starting clearings give you two minutes to reach 64%.

Before each run, the camp shop sells speed-ups and magnets for 200 coins per charge. Take up to three in any combination. The debit happens when you start the clearing. The clock and boosts start on your first steering input. Each speed-up grants 50% more movement speed for 12 seconds. Each magnet extends your reach and strengthens suction for 12 seconds. Matching charges extend the duration, and different boosts run together. Progress and settings are saved locally in `user://save.cfg`.

## Run from source

Open `project.godot` in Godot 4.8 stable and press F6 with the main scene open, or F5 from anywhere in the project. The project uses GDScript, the Mobile renderer and Jolt physics.

Each clearing has an editable resource in `data/levels/`. Its seed, layout, population, harvest, timer and target feed the shared clearing scene. Each region has an illustrated cast, painted terrain and cover art. All 14 creature species animate their original paintings as they roam. Sound effects are synthesized in-game. See [credits](CREDITS.md).

## Build an APK

Install Godot 4.8 stable and its matching export templates. Configure the Android SDK and JDK in the editor. The workflow uses JDK 17, Android platform 36 and build-tools 36.1.0. The Android preset uses the prebuilt export template.

```sh
mkdir -p build/android
godot --headless --import
godot --headless --export-debug Android build/android/HolyHolz-debug.apk
```

For a local signed build, set `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`, then run the same export with `--export-release`. The release alias is `holyholz`.

## GitHub releases

Pull requests produce a debug APK artifact. On `master`, Conventional Commits feed release-please. Merging its release PR creates the tag and builds, verifies and attaches the signed APK. The release workflow can also rebuild an existing release tag. Anyone can download the signed game from [GitHub Releases](https://github.com/bobdeus/HolyHolz/releases/latest).

Configure repository secrets `ANDROID_KEYSTORE_B64`, `ANDROID_KEYSTORE_ALIAS` and `ANDROID_KEYSTORE_PASSWORD`. Back up the original PKCS#12 key and its password together in a password manager. On the original Windows workstation, the ignored `.signing/` directory holds the key and a password encrypted with Windows DPAPI for the current user. Use the same key for every release. Its public certificate SHA-256 is `a6fcbf113964ae8be6d15b079eb44de43a0fd8096e072bb28e7272bb822b471e`.

Tags use `vMAJOR.MINOR.PATCH`. The Android version code is `major × 10000 + minor × 100 + patch`, with minor and patch limited to 99.
