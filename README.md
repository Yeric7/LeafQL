# LeafQL

An experimental Markdown Quick Look extension for macOS. Select a .md file in Finder and press Space. The host app can reveal a sample file.

## Local build

Run `./scripts/build.sh` from this repository or choose **Build & test LeafQL** in T3. Requires macOS, Apple Command Line Tools, Git, Python 3 with venv and internet access on first build. Tested on Apple silicon with Swift 6.4.4. No full Xcode installation required.

The script installs CMake into a project-local environment, compiles [cmark-gfm](https://github.com/github/cmark-gfm) at a pinned revision, runs rendering checks, builds the app and extension, then signs and verifies both. The parser's COPYING file is bundled. The default ad hoc signature is for local experiments only. Set SIGN_IDENTITY to use an available signing identity.

- Open `.build/Reading.html` for the renderer output independently of Finder.
- Run `open .build/LeafQL.app` or **Open LeafQL** in T3. Check registration with `pluginkit -m -A -D -i ch.yeric.LeafQL.Preview -vv`.
- If another Markdown previewer is active, Finder may still use it. Check Quick Look in System Settings → General → Login Items & Extensions. Restore your previous selection after testing.

## Prototype status

Local build, signature verification, registration and rendering checks passed. Finder rendering remains unverified. On the development Mac, qlmanage -p -o terminated in ExtensionFoundation before returning output. QLMarkdown remained enabled. Test LeafQL in isolation before release.

[Build specification](docs/build-spec.md) · [Reading sample](Fixtures/Reading.md) · [Safety sample](Fixtures/Safety.md)
