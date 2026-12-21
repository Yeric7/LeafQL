# LeafQL build specification

Draft 0.1 · 21 December 2026 · Proposed defaults for the first Mac build

## 1. What should feel different

A developer scanning a long README in Finder should be able to find the installation section, read the commands and move to the next file without launching another app. A writer checking a short note should see the note immediately, even when the Finder preview pane is narrow. The document occupies the entire available surface. No custom toolbar, branding, welcome message or configuration prompt in a preview.

**First release target** — local UTF-8 files ending in .md or .markdown, macOS 14 or later. Start on Apple silicon. Validate the minimum OS before advertising support. The host app exists for installation and troubleshooting. Nothing needs to run in the menu bar.

### Reference and constraints

The reference Mac has QLMarkdown 1.5.2 enabled. Its extension declares a data-based preview and many Markdown variants. A local UniformTypeIdentifiers query returned both net.daringfireball.markdown and com.unknown.md for .md and .markdown. This is a machine-specific observation. File associations can vary. Test the actual file type on a clean installation too.

[QLMarkdown](https://github.com/sbarex/QLMarkdown) documents a system-wide read exception for local images. LeafQL will initially show image descriptions. This keeps ordinary reading independent of access to neighbouring files. Build an independent implementation using public APIs and original styles.

## 2. Reading experience

| Content | First release behaviour |
| --- | --- |
| Body | System font, 16 CSS px, 1.55 line height, centred column up to 76ch, fluid side margins from 12 to 40 px. Keep short notes aligned near the top. |
| Structure | Preserve h1–h6 and list nesting. Use 28, 23 and 19 px for the largest headings. Distinguish smaller levels with weight and spacing. No automatic title duplication. |
| Quotes and rules | Subtle leading border and inset for quotes. Use a thin divider for thematic breaks. |
| Code | System monospace, 14 px. Tint inline code. Preserve whitespace inside fences, wrap long lines within the block, show optional language as escaped text. Highlight keywords, literals and comments for common languages with a bounded local tokenizer. |
| Tables | Semantic header cells, alignment and light row separators. Wrap cells where possible. Confine horizontal overflow to the table. |
| Tasks | Render checked and unchecked markers with accessible text equivalents. No interactive controls. Support strikethrough. |
| Links and images | HTTP(S) links and remote image captions open on click. Keep section navigation inside the preview. Local paths and unsupported destinations remain text. |
| Front matter | If the first line is three dashes and a closing delimiter occurs within 8 KiB with a key/value line between, present the block as compact preformatted metadata. Otherwise use normal Markdown. Never evaluate YAML. |
| Embedded HTML | Display as escaped source. Unsupported syntax stays readable. Preserve Unicode, accented text and bidirectional content. |

Support automatic light and dark appearance with system fonts, explicit foreground/background pairs and at least 4.5:1 body contrast. Test widths of 300, 640 and 1100 points. No page-wide horizontal scrolling. Check VoiceOver heading order, list state and table headers in Finder. Verify selection and copying in each host surface before promising them. Finder owns keyboard shortcuts, window placement and navigation.

## 3. Implementation plan

The prototype uses swiftc and clang with two signed bundles. Run scripts/build.sh to compile, test and package with Command Line Tools alone. Swift Package Manager failed to link its manifest on the development Mac. Keep PreviewCore independent of Finder.

| Component | Responsibility |
| --- | --- |
| LeafQL.app | SwiftUI setup window with a sample file, enablement instructions, version and troubleshooting. Embed the extension. No default editor registration, launch agent or shared preferences. |
| LeafQLPreview.appex | Thin QuickLookUI adapter. Read the provided file, invoke PreviewCore, return a reply. No mutable shared document state. |
| PreviewCore | Bounded decoding, metadata detection, Markdown parsing, HTML emission, built-in CSS and fallback documents. Test with the standalone test executable. |

### First integration experiment

1. Select Apple Command Line Tools. The reference Mac currently selects Command Line Tools with Swift 6.4.4. Confirm the selected SDK and signing team. Use distinct reverse-DNS bundle IDs under the same team.
2. Add the macOS Quick Look Preview Extension target. Set NSExtensionPointIdentifier to com.apple.quicklook.preview and NSExtensionPrincipalClass to LeafQLProvider. Under NSExtensionAttributes set QLIsDataBasedPreview to true and QLSupportedContentTypes initially to net.daringfireball.markdown and com.unknown.md. Omit the storyboard entry. Do not claim public.text, public.plain-text or public.data.
3. Subclass QLPreviewProvider, conform to QLPreviewingController and implement providePreview(for:completionHandler:). Return a QLPreviewReply with HTML content type, UTF-8 encoding and a suggested 800 × 900 size. Start with a distinctive static heading and one wide table. Verify HTML, inline CSS, scrolling, colour scheme and accessibility in both Finder surfaces.
4. Check the file’s actual content type using mdls and URL resource values. If a clean Mac lacks a Markdown mapping, test an imported type declaration for net.daringfireball.markdown with both suffixes in the host. Verify .txt and the default editor remain unchanged. Add identifiers only for reproduced failures.
5. If the HTML host cannot meet core reading or accessibility requirements, prototype a view-based QLPreviewingController with a native text view and compare the same fixtures before replacing the adapter.

### Rendering contract

For each request, accept only a regular file supplied by Quick Look. Read in chunks off the main thread up to 2 MiB plus one byte. Never rely on metadata alone. Strip a UTF-8 BOM, normalise CRLF and CR, and reject invalid UTF-8 or NUL bytes with a short status document. An empty or whitespace-only file displays “Empty Markdown file”.

The prototype links [cmark-gfm](https://github.com/github/cmark-gfm) directly, using the pinned commit in scripts/deps.sh. It rewrites link, image and raw HTML nodes before safe-mode HTML rendering. The following additional hardening remains a release target. Verify tables, tasks and strikethrough against the pinned version. Walk the tree with an allowlist of semantic elements. Escape every document-derived text value, including code, metadata and destinations. Generate classes from fixed enums only. Use cmark escaping for approved link destinations. No raw HTML passthrough, scripts, web fonts or external styles. If a node cannot be represented, escape its source range or fall back to escaped text.

Use a fixed HTML shell with UTF-8 metadata and a restrictive content security policy allowing only built-in inline styles. Treat the policy as additional protection. Allow only HTTP(S) and document fragments in anchors. Emit no external resource loads. Sandbox both targets without network entitlements or broad filesystem exceptions. Never retain file bodies, paths or rendered previews in app storage, telemetry or logs. Finder may manage its own caches.

### Resource and error policy

- Above 2 MiB show the first 64 KiB as escaped text, trimming a partial trailing UTF-8 sequence and labelling the preview as truncated. Never parse the full document.
- Limit tree traversal to 128 levels and generated HTML to 8 MiB during emission. On overflow use the same bounded text fallback. These limits apply after parsing. Profile pathological inputs separately and lower the input threshold if necessary.
- Handle file disappearance and permission failure with “File unavailable” and an action to retry in Finder. Never prompt for wider access. Do not initiate downloads of remote files.
- Finish each request exactly once. Isolate concurrent requests, check for cancellation where available between stages and discard temporary buffers promptly. Test rapid changes for stale output. Do not assume a synchronous parser can be interrupted.

## 4. Verification and release

| Gate | Evidence required |
| --- | --- |
| Registration | Signed host embeds the extension. Finder Space and Preview pane show the distinctive test reply for both suffixes. Verify on a clean account and with QLMarkdown installed. |
| Rendering | [Reading sample](../Fixtures/Reading.md) shows readable metadata, nested tasks, aligned numbers, literal code and a labelled image. Compare both appearances and all three widths. |
| Privacy | [Safety sample](../Fixtures/Safety.md) keeps the final paragraph visible. Assert no executable nodes or resource attributes in generated DOM. Observe no document-triggered network requests or sibling file reads during preview. |
| Resilience | Generate empty, BOM, CRLF, invalid UTF-8, deeply nested, huge single-line and 2 MiB ± 1 byte cases. Test deletion during read and 50 rapid file changes. No crash, stale document or silent truncation. |
| Performance | Release build on the reference Mac. Record OS, hardware and file sizes. Target warm p95 below 100 ms for 100 KiB and 500 ms for 1 MiB across 30 core runs. Measure cold Finder time separately, targeting first readable content within 1 second for 100 KiB. Record peak memory. These are goals, not measurements. |
| Compatibility | Verify oldest supported and current macOS releases. Confirm .txt, unrelated formats, double-click associations and the previous provider after rollback. |

For manual testing, record the current Quick Look extension choices in System Settings. Install a single signed app copy in Applications, launch it once and check the Quick Look section under Login Items & Extensions. If Finder selects another provider, temporarily disable only the competing Markdown extension with the tester’s agreement. Reopen Finder previews with a fresh file. Restore the previous selection after testing. Never toggle competitors programmatically.

**Delivery sequence**

1. Prove registration and the static reply. Save results for both Finder surfaces and identify any host limitations.
2. Build PreviewCore with fixture tests, then connect the adapter. Verify security boundaries and performance before adding preferences.
3. Polish typography and the setup window. Complete compatibility, accessibility and rollback checks.
4. For external distribution, verify dependency notices, sign with Developer ID, enable hardened runtime, notarize and staple the distribution artifact. Test a downloaded copy on a clean Mac. Until then, publish ad hoc signed builds only as prereleases, with the Open Anyway steps stated.

**Deferred decisions** — local images require a scoped access design and strict byte/pixel limits. Investigate CID attachments only after establishing permitted access. Consider diagrams, math, custom themes, Finder thumbnails and additional suffixes separately after v1. Editing and conversion are outside the product scope.

## 5. Engineering references

- [Apple — QLPreviewProvider](https://developer.apple.com/documentation/quicklookui/qlpreviewprovider) explains provider configuration and the request/reply contract.
- [Apple — QLPreviewReplyAttachment](https://developer.apple.com/documentation/quicklookui/qlpreviewreplyattachment) demonstrates HTML replies and CID resources. An attachment mechanism does not grant file access.
- [GitHub Flavored Markdown specification](https://github.github.com/gfm/) provides parser examples for regression tests. LeafQL deliberately restricts active content.
- [Apple — Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) covers the external release process.
