# App Store readiness — privacy manifest, encryption flag, privacy policy site

Decided with the user on 2026-11-29 (Feature 11, first part). The app icon is already in
`Assets.xcassets/AppIcon.appiconset` (one 1024×1024 PNG without alpha, added by the user).

## Why

The user wants CleanLog submitted to the App Store now. Apple refuses an upload without a privacy
manifest when the app calls a required-reason API (`UserDefaults`), App Store Connect asks the
export-compliance question on every build unless Info.plist answers it, and an app record needs a
public privacy policy URL and a support URL. The product spec also puts the privacy policy link in
Settings.

## Goals

- An archive that App Store Connect accepts without a privacy-manifest or export-compliance stop.
- A privacy policy and a support page at stable public URLs, in Ukrainian and English.
- A "Privacy policy" link in Settings that opens the policy.

## Non-goals

- Screenshots, the App Store description, the App Store Connect record, the CloudKit schema
  deploy to Production and the upload: the next steps of Feature 11.
- A website beyond the two pages: no landing page design, no analytics, no cookies, no third-party
  scripts or fonts.
- Onboarding changes: the Today empty state already offers «Додати квартири»; checking it is a
  separate step.

## Approaches

- **A. GitHub Pages from a `site/` folder, published by a GitHub Actions workflow** — chosen. Clean
  URLs (`https://katasee.github.io/CleanLog/privacy/`), a support page beside it, everything in this
  public repo, and only `site/` is published (the specs in `docs/` stay out of Pages). Costs a
  workflow file and one manual switch in the repository settings.
- B. A `PRIVACY.md` linked through `github.com/…/blob/main/PRIVACY.md` — no setup, but it renders
  inside GitHub's code browser and gives no support page.
- C. Pages from a separate small repository — a URL without `/CleanLog/`, but a second repo to keep.

## Design

1. **Privacy manifest** `CleanLog/Resources/PrivacyInfo.xcprivacy` (in the app target through the
   synchronized folder): `NSPrivacyTracking` false, no tracking domains, no collected data types,
   one accessed API type — `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1` (the
   app reads and writes its own settings: the reminder switch and time).
2. **Export compliance**: `ITSAppUsesNonExemptEncryption` = `NO` in `Config/CleanLog-Info.plist`.
   The app uses only the system's encryption (iCloud, HTTPS).
3. **Site** in `site/`, plain static HTML with one shared stylesheet, light and dark
   through `prefers-color-scheme`, readable on a phone, colours from the app's tokens:
   - `site/index.html` — redirects or links to the two pages;
   - `site/privacy/index.html` — the policy, Ukrainian first, then English on the same page;
   - `site/support/index.html` — what the app does in a few lines, the contact
     `kotalov.developer@gmail.com` (the user's choice, published on purpose), both languages.
   Policy content: CleanLog collects no data and has no server, account, analytics, ads or
   tracking. Apartments, days, times and earnings are stored on the phone and, when iCloud is on,
   in the user's private iCloud database, which only the user can read; Apple's iCloud terms apply.
   Reminders are local notifications scheduled on the phone. Sending the report opens WhatsApp
   with the report text, which the user sends themselves; nothing is sent otherwise. Deleting the
   app deletes the local data; iCloud data is removed in the iPhone's iCloud settings. Children:
   not directed at children. Changes to the policy are published on this page with a date.
   Contact: the email above.
4. **Publishing**: `.github/workflows/pages.yml` — on push to `main` touching `site/**` (and on
   manual dispatch), `actions/upload-pages-artifact` with `path: site` and `actions/deploy-pages`.
   One-time manual step (the user): repository Settings → Pages → Source: GitHub Actions.
5. **Settings link**: a row «Політика приватності» / "Privacy policy" in its own section above the
   version footer, a `Link` to the policy URL, a `Label` with the `hand.raised` glyph like the iCloud row, in the accent colour, `Card` row
   background. The URL is built once in `AppDependencies`-level configuration and handed to the
   view model like `notificationSettingsURL`; the view model exposes it, the view only routes. New
   catalog key `settings.privacy.link` with both languages.

## Left to the builder

- Exact copy wording of the pages within the content above; the stylesheet.
- Where the policy URL constant lives (beside `AppVersion` in `Features/Settings/` or in `App/`),
  as long as it is written once.
- Whether `site/index.html` is a redirect or a two-link page.
