# LeafQL

Read Markdown in Finder. Select a `.md` or `.markdown` file and press **Space**. Move through neighbouring documents with the arrow keys.

LeafQL renders headings, tables, task lists, quotes and code in a single reading column that follows your Mac’s appearance. GitHub-style alerts get distinct labels and colours. Front matter stays separate from the document title.

## Reading and navigation

- Click an HTTP or HTTPS link to open the default browser. Markdown references and plain web addresses work too. Hover over a web link to inspect its destination.
- Expand **On this page** to jump between headings. The outline appears with four or more headings at levels 1–3. Follow footnote numbers and use ↩ to return.
- Fenced code blocks get language labels and lightweight colour highlighting for common languages. Large snippets fall back to plain code.
- Remote images appear as clickable captions. Local images appear as descriptions. No document assets are fetched to build a preview.
- Local paths, custom app schemes and raw HTML remain inactive. Files over 2 MiB get a limited text preview.

Try the [interactive sample](Fixtures/Links.md) in Finder.

## Build on macOS

The prototype targets macOS 14 and later. It was tested on Apple silicon with macOS 27.3 and Swift 6.4.4. Install Apple Command Line Tools, Git and Python 3 with venv. Full Xcode is optional.

```sh
git clone https://github.com/Yeric7/LeafQL.git
cd LeafQL
./scripts/build.sh
open .build/LeafQL.app
```

The first build downloads CMake into a local environment and builds a pinned revision of [cmark-gfm](https://github.com/github/cmark-gfm). The script runs the renderer tests, builds the host and extension, and verifies their signatures. The default ad hoc signature is for local use. For a signing identity already in your keychain, set `SIGN_IDENTITY`.

## Test in Finder

Choose **Show Sample** in the host app and press Space in Finder. If a different viewer opens, check **System Settings → General → Login Items & Extensions → Quick Look**. Enable LeafQLPreview and temporarily deselect other Markdown viewers. Restore your previous selection after testing.

Try the [guide](Fixtures/Guide.markdown), [reading sample](Fixtures/Reading.md) and [safety sample](Fixtures/Safety.md). The guide should show Tip and Note callouts. The reading sample has a single main title. The safety sample displays script tags literally.

## Export a preview

```sh
.build/leafql-html Fixtures/Guide.markdown > .build/example.html
open .build/example.html
```

This uses the same renderer as the extension. It works independently of Finder and avoids a crash observed in Apple's `qlmanage -p -o` on the test Mac.

## Licence

[MIT](LICENSE) © 2026 Yeric Gollut. The bundled parser retains its [upstream notices](THIRD-PARTY-NOTICES).
