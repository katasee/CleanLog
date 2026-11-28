# App Store Readiness Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Publish a privacy policy and a support page on GitHub Pages, and make the app's archive
acceptable to App Store Connect: a privacy manifest, the export-compliance answer, and a privacy
policy link in Settings.

**Architecture:** A static `site/` folder deployed by a GitHub Actions workflow (only that folder
reaches Pages). In the app: a resource file and one Info.plist key, both pinned by tests that read
the built bundle; the policy URL is a constant on `AppDependencies`, passed into `SettingsViewModel`
through `init` and shown as a `Link` row.

**Tech Stack:** HTML + CSS (no scripts, no external fonts), GitHub Actions, SwiftUI, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-11-29-app-store-readiness-design.md`

## Global Constraints

- Policy URL, exactly: `https://katasee.github.io/CleanLog/privacy/`; support URL:
  `https://katasee.github.io/CleanLog/support/`.
- Contact on the pages: `kotalov.developer@gmail.com`.
- Pages are Ukrainian first, then English, on the same page; `<html lang="uk">`, the English part
  inside an element with `lang="en"`. Policy effective date: 29 November 2026.
- Site colours (light / dark): background `#E6F7F8` / `#0B0F11`, card `#FFFFFF` / `#1A2124`, text
  `#0B1215` / `#F2F5F6`, secondary text `#4F5D65` / `#A3B0B7`, accent `#0B7A75` / `#3FC2B7`. System
  font stack, no web fonts, no JavaScript, no analytics.
- Privacy manifest: `NSPrivacyTracking` false, `NSPrivacyTrackingDomains` empty,
  `NSPrivacyCollectedDataTypes` empty, one `NSPrivacyAccessedAPITypes` entry:
  `NSPrivacyAccessedAPICategoryUserDefaults` with reasons `["CA92.1"]`.
- `ITSAppUsesNonExemptEncryption` = `NO`.
- Catalog key `settings.privacy.link`: uk «Політика приватності», en "Privacy policy".
- Every convention in `.claude/conventions/` applies: no comments, no force unwrap, strings through the
  generated catalog symbols, colours through the colorset symbols.

## Review Focus

1. **The resource is not in the bundle.** A `.xcprivacy` that sits in the tree but is not copied
   into `CleanLog.app` fails App Store validation silently until upload. The manifest tests load it
   from `Bundle.main`, so they fail if it is missing.
2. **Pages not switched to GitHub Actions.** The deploy job fails on the first push to `main`. CL-62
   asks the user to switch it before its PR is merged, and checks the URLs after.
3. **A large Dynamic Type size in Settings.** The privacy row must wrap rather than clip; the row is
   a `Label` with no fixed width. Checked by eye in the preview at
   AX5.
4. **Dark mode on the site.** Text must stay readable with the phone in dark mode; checked by
   opening the page in Safari's dark appearance on the simulator.
5. **A narrow phone.** The pages must not scroll sideways at 320 pt; `max-width` plus padding, long
   email wraps (`overflow-wrap: anywhere`).

---

## Branch CL-62 — the site (`feature/CL-62-privacy-site`, base `main`)

### Task 1: Privacy and support pages with their publishing workflow

**Files:**
- Create: `site/style.css`, `site/index.html`, `site/privacy/index.html`, `site/support/index.html`
- Create: `.github/workflows/pages.yml`

**Interfaces:**
- Produces: the two public URLs from Global Constraints, used by Task 3.

- [ ] **Step 1: Write `site/style.css`** — the colour tokens from Global Constraints as CSS custom
  properties on `:root`, redefined under `@media (prefers-color-scheme: dark)`; `body` with an
  explicit background, `-apple-system, system-ui, sans-serif`, `max-width: 40rem`, `16px` side
  padding; content in a card (`border-radius: 16px`); links in the accent colour;
  `overflow-wrap: anywhere` on the contact line.
- [ ] **Step 2: Write `site/privacy/index.html`** — `<title>CleanLog — Privacy</title>`, viewport
  meta, the stylesheet via `../style.css`. Sections in this order, each in Ukrainian then English:
  what the app stores (apartments, days, times, earnings) and where (the phone; the user's private
  iCloud database when iCloud is on, readable only by them, under Apple's iCloud terms); what it does
  not do (no server, account, analytics, ads, tracking, data collection); reminders are local
  notifications; the report opens WhatsApp with the text the user sends themselves; how to delete
  (delete the app; iCloud data in the iPhone's iCloud settings); not directed at children; changes
  are published here with a date; contact. Effective date line at the top.
- [ ] **Step 3: Write `site/support/index.html`** — same frame; a few lines on what CleanLog does
  (plan the day, tick apartments off, see earnings and time, send the monthly report to WhatsApp),
  the contact email as a `mailto:` link, a link to the privacy page. Both languages.
- [ ] **Step 4: Write `site/index.html`** — a two-link page (the builder's call in the spec): app
  name, one line of description, links to `privacy/` and `support/`.
- [ ] **Step 5: Check the pages locally**

  Run: `python3 -m http.server 8000 -d site` and open `http://localhost:8000/privacy/` in the iOS
  simulator's Safari, light and dark.
  Expected: all three pages render, links between them work, no sideways scroll, text readable in
  both appearances.
- [ ] **Step 6: Write `.github/workflows/pages.yml`** — name `Pages`; triggers: `push` to `main`
  with `paths: [site/**, .github/workflows/pages.yml]`, and `workflow_dispatch`; permissions
  `contents: read`, `pages: write`, `id-token: write`; `concurrency: group: pages,
  cancel-in-progress: false`; one `deploy` job on `ubuntu-latest` in environment `github-pages`
  (url from the deploy step's `page_url`) with steps `actions/checkout`, `actions/configure-pages`,
  `actions/upload-pages-artifact` (`path: site`), `actions/deploy-pages` (id `deployment`). Use each
  action's current major version at implementation time.
- [ ] **Step 7: Commit**

  ```bash
  git add site .github/workflows/pages.yml
  git commit -m "Add the privacy policy and support pages and publish them to GitHub Pages"
  ```
- [ ] **Step 8: Before merging the PR** — the user switches repository Settings → Pages → Source to
  GitHub Actions. After the merge: `gh run list --workflow pages.yml --limit 1` shows success, and
  `curl -sI https://katasee.github.io/CleanLog/privacy/` and `…/support/` return `200`.

---

## Branch CL-63 — the app side (`feature/CL-63-release-config`, base `main` after CL-62 merges)

### Task 2: Privacy manifest and export-compliance key

**Files:**
- Create: `CleanLog/Resources/PrivacyInfo.xcprivacy`
- Modify: `Config/CleanLog-Info.plist`
- Test: `CleanLogTests/App/ReleaseConfigurationTests.swift`

- [ ] **Step 1: Write the failing tests** in `struct ReleaseConfigurationTests`:

  ```swift
  @Test func declaresOnlyExemptEncryption() {
      #expect(Bundle.main.object(forInfoDictionaryKey: "ITSAppUsesNonExemptEncryption") as? Bool == false)
  }

  @Test func privacyManifestDeclaresNoTrackingAndNoCollectedData() throws {
      let manifest = try privacyManifest()
      #expect(manifest["NSPrivacyTracking"] as? Bool == false)
      #expect((manifest["NSPrivacyTrackingDomains"] as? [String])?.isEmpty == true)
      #expect((manifest["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
  }

  @Test func privacyManifestGivesTheReasonForUserDefaults() throws {
      let types = try #require(try privacyManifest()["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
      #expect(types.count == 1)
      #expect(types.first?["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults")
      #expect(types.first?["NSPrivacyAccessedAPITypeReasons"] as? [String] == ["CA92.1"])
  }
  ```

  `privacyManifest() throws -> [String: Any]` is a private helper: `#require` the URL from
  `Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy")`, read `Data`, decode with
  `PropertyListSerialization`, `#require` the cast to `[String: Any]`. (`Bundle.main` is the host app
  in this test target.)
- [ ] **Step 2: Run them to see them fail**

  Run: `xcodebuild -scheme CleanLog -destination 'platform=iOS Simulator,name=iPhone 16' test -only-testing:CleanLogTests/ReleaseConfigurationTests`
  Expected: 3 failures (key missing, manifest not found).
- [ ] **Step 3: Add the manifest and the key** — `PrivacyInfo.xcprivacy` as an XML plist with the
  values from Global Constraints; `<key>ITSAppUsesNonExemptEncryption</key><false/>` in
  `Config/CleanLog-Info.plist`.
- [ ] **Step 4: Run the tests again** — same command. Expected: 3 passed (loading from `Bundle.main`
  proves the manifest is copied into the app).
- [ ] **Step 5: Commit** — `git commit -m "Add the privacy manifest and the export-compliance answer"`

### Task 3: Privacy policy link in Settings

**Files:**
- Modify: `CleanLog/App/AppDependencies.swift`
- Modify: `CleanLog/Features/Settings/SettingsViewModel.swift`, `SettingsView.swift`,
  `SettingsPreviewData.swift`
- Modify: `CleanLog/Resources/Localizable.xcstrings`
- Test: `CleanLogTests/Features/Settings/SettingsViewModelTests.swift`,
  `CleanLogTests/App/AppDependenciesTests.swift`

**Interfaces:**
- Consumes: the policy URL from Task 1.
- Produces: `AppDependencies.privacyPolicyURL: URL` (internal `static let`);
  `SettingsViewModel.init(settings:permission:cloudAccount:version:privacyPolicyURL:calendar:locale:)`
  and `let privacyPolicyURL: URL` on it.

- [ ] **Step 1: Write the failing tests**

  ```swift
  @Test func privacyPolicyPointsAtTheSite() {
      #expect(AppDependencies.privacyPolicyURL.absoluteString == "https://katasee.github.io/CleanLog/privacy/")
  }
  ```
  in `AppDependenciesTests`, and in `SettingsViewModelTests` (add a `privacyPolicyURL:` parameter to
  `makeViewModel`, default `URL(filePath: "/policy")`):

  ```swift
  @Test func exposesThePrivacyPolicyItWasGiven() {
      let policy = URL(filePath: "/elsewhere")
      #expect(makeViewModel(privacyPolicyURL: policy).privacyPolicyURL == policy)
  }
  ```
- [ ] **Step 2: Run them to see them fail** — `-only-testing:CleanLogTests/SettingsViewModelTests
  -only-testing:CleanLogTests/AppDependenciesTests`. Expected: compile errors on the missing members.
- [ ] **Step 3: Implement** — `static let privacyPolicyURL: URL` on `AppDependencies`, built from the
  literal with `guard let … else { preconditionFailure(…) }`; the new `init` parameter and stored
  `let` on `SettingsViewModel`; `SettingsView.init(dependencies:)` passes
  `AppDependencies.privacyPolicyURL`; `SettingsPreviewData` passes the same constant.
- [ ] **Step 4: Run the tests again.** Expected: pass.
- [ ] **Step 5: Add the row** — catalog key `settings.privacy.link` (both languages, Global
  Constraints); `private struct SettingsPrivacySection: View` with `let url: URL`: a `Section` with
  one `Link(destination: url)` whose label is `Label { Text(.settingsPrivacyLink) } icon: {
  Image(systemName: "hand.raised") }` — the same `Label` shape as the iCloud row, text and glyph in
  the accent colour — and `listRowBackground(Color.card)`. Placed in `body` right before `SettingsVersionFooter`.
- [ ] **Step 6: Build, check the preview** in light, dark and AX5 (the row wraps, no clipping).
- [ ] **Step 7: Commit** — `git commit -m "Link the privacy policy from Settings"`

### Branch review (CL-63)

`swiftui-pro` on the Settings diff; the SOLID / clean-code pass and `.claude/conventions/`. Then the
full test run, lint, and a Release build:
`xcodebuild -scheme CleanLog -configuration Release -destination 'generic/platform=iOS' build`.

## Plan review (2026-11-29)

`swiftui-pro` on Task 3: one fix folded in — the row was an `HStack` with a `Spacer` and a trailing
`arrow.up.right`; a glyph beside text is a `Label`, and the iCloud row in the same list is already
`Label { Text } icon: { Image }`, so the privacy row uses the same shape with `hand.raised`. Nothing
else: the URL reaches the view model through `init`, the view only routes, the subview is a `struct`.
No concurrency in the plan, so no `swift-concurrency-pro` pass.
