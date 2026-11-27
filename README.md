# Eclipse Shift — Godot 4.3 Android starter

A small procedural 3D lane-shifting arcade game made for Godot 4.3 and the Mobile/GL Compatibility renderer. It uses generated meshes and materials, so no external asset ZIP is required to run the starter project.

## Included
- Godot 4.3 project and main scene
- Procedural 3D eclipse arena, rotating rings, character, light orbs and void shards
- Touch swipe/tap and keyboard lane controls
- Android export preset
- GitHub Actions workflow to import, export, align, sign and upload a debug-signed APK
- Termux helper script to dispatch the workflow and download the artifact

## Build on GitHub
1. Create an empty GitHub repository.
2. Upload/push the contents of this ZIP to its `main` branch (the `.github` folder must be at repository root).
3. Open **Actions** and enable workflows if GitHub asks.
4. Run **Build Eclipse Shift Android APK** manually, or push a commit.
5. Download the `Eclipse-Shift-Android-APK` artifact from the successful run.

The workflow creates an Android **debug-signed** APK for testing. It is installable on Android, but it is not a Play Store release signature. For a production release, create a private release keystore and store its credentials as GitHub Actions secrets; never commit that keystore or passwords.

## Trigger from Termux
Install Termux from a trusted source, clone your repository, then:

```bash
pkg update
pkg install git curl jq unzip termux-api
termux-setup-storage
git clone https://github.com/OWNER/REPOSITORY.git
cd REPOSITORY
chmod +x termux/build.sh
./termux/build.sh OWNER/REPOSITORY
```

The script asks for a GitHub token. Use a fine-grained token limited to this repository with Actions read/write and Contents read permissions. The workflow downloads the artifact to `/sdcard/Download/Unrealia.apk` and opens the Android installer.

## Local editor
Open this folder in Godot 4.3. Select the Android preset named `Android` when exporting.

## Notes
- The APK is arm64-v8a only in this starter preset.
- The game is a playable prototype: collect cyan light orbs and avoid magenta void shards by shifting between three lanes.
- Generated geometry intentionally replaces imported meshes/audio until you add your own assets.
