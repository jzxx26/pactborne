# Releasing Pactborne on Android

The `pactborne-android` artifact is a debug build signed with a throwaway key kept in the CI cache. If that cache is evicted, the next build gets a new key and Android refuses to install it over the old one. Public builds need one permanent key.

## One-time setup (project owners)
1. On a computer with Java, create the key. Choose a strong password and use the same one for the store and the key:

       keytool -genkeypair -v -keystore pactborne-release.keystore -alias pactborne -keyalg RSA -keysize 4096 -validity 10000

2. Store the file and password in two safe places, such as both owners' password managers. **A lost key cannot be replaced:** nobody could update the installed game again.
3. In GitHub, open Settings > Secrets and variables > Actions and add:
   - `ANDROID_RELEASE_KEYSTORE_B64`: the output of `base64 -w0 pactborne-release.keystore` (macOS: `base64 -i pactborne-release.keystore`)
   - `ANDROID_RELEASE_KEY_ALIAS`: `pactborne`
   - `ANDROID_RELEASE_KEY_PASSWORD`: the password
4. Never commit the keystore. `.gitignore` already excludes `*.keystore` and `*.jks`.

The next CI run then also uploads `pactborne-android-release`. Until the secrets exist, that step is skipped.

## Moving testers from debug to release builds
Android treats the two keys as different publishers, so the debug build must be uninstalled first, and that deletes its save. Before uninstalling: Settings > Copy save code, and paste it into a note. After installing the release: Settings > Paste save code.

## Each release
1. Raise `version/code` and `version/name` in `export_presets.cfg`, and `config/version` in `project.godot` (the smoke test checks that the names match).
2. Merge to `main` with CI green, install the signed APK on a phone and play it.
3. Tag the commit `vX.Y.Z`.
