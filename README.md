# android-app-template

Starter for my Android apps: **Kotlin + Jetpack Compose**, signed release APKs built by GitHub Actions on
every push to `main`, published as release `build-N`, and an **in-app self-updater** that installs newer
builds straight from GitHub releases (no Play Store).

## New app in one command

```bash
git clone https://github.com/MohitBurkule/android-app-template
android-app-template/scripts/new-app.sh my-app "My App" com.mohit.myapp
```

This creates `../my-app` with the package renamed, a signing key in `~/.config/my-app/` (back it up),
a public GitHub repo with the `ANDROID_KEYSTORE_B64` / `ANDROID_KEYSTORE_PASS` secrets set, and pushes —
CI then publishes **build-1**. Options: `--private`, `--no-github`.

Install the first APK from the repo's Releases page; after that the app updates itself
(first update asks for "install unknown apps" permission + one confirm tap; later ones are silent on Android 12+).

## What's inside

| Path | Purpose |
|---|---|
| `android/app/.../update/Updater.kt` | Checks `releases/latest` of `BuildConfig.UPDATE_REPO`, streams the APK into a `PackageInstaller` session |
| `android/app/.../update/UpdateCard.kt` | Compose card: "Update available / Up to date / Check for updates" |
| `android/app/.../ui/MainActivity.kt` | Minimal Compose screen with the update card |
| `android/gradle/libs.versions.toml` | Version catalog (AGP 8.7, Kotlin 2.1, Compose BOM) |
| `.github/workflows/android.yml` | Build → sign (`apksigner`, key alias `release`) → release `build-<run_number>` |
| `scripts/new-app.sh` | Clone-and-rename + key + repo + secrets |

Versioning: `versionCode` = CI run number (`-PversionCode`), `versionName` = `0.1.<n>`.
The update repo is injected at build time (`-PupdateRepo=${{ github.repository }}`), so forks update from themselves.

## Local build

```bash
cd android && ./gradlew assembleDebug   # needs JDK 17 + Android SDK (sdk.dir in local.properties)
```
