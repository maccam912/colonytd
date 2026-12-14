# Android releases

The [Android workflow](../.github/workflows/android.yml) runs on pushes to main and manual dispatches from main. Its first job enumerates the new commits in topological order. Each receives a separate build. A single push with two commits on run 7 produces builds 7001 and 7002. A new workflow run advances the thousands place. A rerun of the same run keeps its existing build numbers.

The version code is the run number times 1,000 plus the one-based position in the push. The Android package is `dev.maccam912.lanternwake`. Both ARMv7 and ARM64 are included. The game and package version names use `1.0.<code>`. The code appears in the GitHub release title, tag and APK filename.

The Android job fetches LFS objects, checks Godot download hashes, runs headless tests and exports a signed APK. It verifies the APK signature and package, computes a SHA-256 digest and uploads both files. Only the publication job has permission to write releases. It serializes publication, checks the hashes again and marks the numerically highest full release Latest. A failed sibling build leaves successful builds available. Published assets are kept on reruns. A draft left by an interrupted upload can be finished by rerunning.

## Signing

The release certificate uses the alias `lanternwake`. The keystore and password are kept outside this repository. Actions secrets are named `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEY_PASSWORD`. Keep a secure backup of this original key pair for Android updates. Never commit signing material or ElevenLabs credentials.

For local signed builds set `ANDROID_HOME`, `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` and `GODOT_ANDROID_KEYSTORE_RELEASE_USER` in the environment. In Godot editor settings configure the Android SDK, JDK 17 and matching Android export templates. The verification script uses build-tools 36.1.0. Run the following from the project directory.

```sh
python3 tools/check.py --apk build/Lanternwake.apk
```

For a public release, download both assets into the same directory. Verify the digest with `shasum -a 256 -c SHA256SUMS.txt` on macOS or `sha256sum -c SHA256SUMS.txt` on Linux. Android's `apksigner verify --print-certs` reports the signing certificate for comparison between builds.

The [verification workflow](../.github/workflows/check.yml) runs on pull requests or by manual dispatch. It needs no signing credentials and includes a campaign completion check. The publication workflow runs the shorter model, input and voyage suites on every revision.
