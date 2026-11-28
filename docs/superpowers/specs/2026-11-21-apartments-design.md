# Apartments (template) — design

Feature 3 of the roadmap. Product spec: `docs/superpowers/specs/2026-11-13-cleanlog-design.md`
(Apartments section). Visual reference: the `Apartments` artboard on the design canvas.

## Intent

The Apartments tab is the template the cleaner plans every day from: the apartments she cleans, each
with its price, an optional access code and whether it goes to the report separately. She fills it once
on the first launch and touches it rarely after that (a new apartment, a price change, one she no longer
cleans). It has to be obvious to a first-time user with large text, and nothing done here may change a
past month.

## Decisions taken in the brainstorm (2026-11-21)

1. **No archive — an apartment is deleted.** Archiving was the original guard against losing history,
   but every `DayEntry` already copies the apartment's name, price and report flag when it is planned,
   and the report and statistics read only those copies. Deleting an apartment therefore leaves every
   past day and report as it was. `isArchived`, `apartments(includingArchived:)` and `archive(_:)` go
   away; the repository gets `delete(_:)`.
2. **No manual order — apartments are always sorted by name, ascending**, by one rule (below). The
   same order is used by the Apartments list, the brackets of the report and, later, the Day plan grid.
   `reorder(_:)`, `Apartment.sortOrder`, `Apartment.nextSortOrder(after:)` and `DayEntry.sortOrder` go
   away.
3. **The form is a compact sheet from the bottom** (half height, can be dragged to full height so it
   still fits the largest text sizes), the same sheet for a new apartment (`+`) and for editing (tap a
   row, fields prefilled).
4. **Delete is a swipe on the row only**, always confirmed. There is no delete button in the form.
5. **Empty state**: an icon, «Поки ти не маєш жодної квартири» and a «Додати квартиру» button that opens the same
   sheet. The `+` in the toolbar works too.
6. **No Settings button yet.** It appears with Feature 9; a button that leads nowhere is dead UI.

## Revision after the first screen review (2026-11-21)

The user saw the built screen (CL-12) and changed three things; these replace decisions 3 and 5 and
the Screen and Sheet sections where they disagree.

1. **One big «Додати квартиру» button, always.** A full-width accent button (capsule, `+` icon, the
   style of the canvas's «Додати квартири» on Today), pinned at the bottom of the Apartments screen
   above the tab bar, in the empty state and over the list alike. The list scrolls under it and its
   last row stays reachable. The toolbar `+` goes: one action, one button. The empty state keeps its
   icon and «Поки ти не маєш жодної квартири» but loses its own button.
2. *Superseded 2026-11-28 (CL-57): the form is a standard system sheet — the popup's own fade, scale and
   the keyboard made it jump on a phone.* **The form is a centered popup over a blurred screen**, not a bottom sheet. It covers the whole
   app, the tab bar included, so nothing behind it can be tapped. The card fades and scales in and
   out; the keyboard pushes it up; at the largest text sizes it scrolls. A tap on the blurred
   backdrop does nothing (a stray touch must not discard what was typed); there is no swipe to
   dismiss — «Скасувати» is the way out.
3. **No title.** Neither «Нова квартира» nor the apartment's name: the name field already says which
   apartment it is. «Скасувати» and «Зберегти» move to the bottom of the card, side by side (stacked
   at accessibility text sizes), «Зберегти» the accent button, disabled until the form is valid.

Approaches considered for the popup: (A, chosen) a full-screen cover with a clear presentation
background, the system slide turned off, the card's own fade and scale — covers the tab bar and
keeps the existing `sheet` route and form view model; (B) an app-level popup presenter in the root
view — also covers everything, but the shell would have to know about a feature's popup, or a
general popup mechanism be built for one user; (C) an overlay inside the Apartments screen — the
simplest, but the tab bar stays sharp and tappable, which is what the user wants gone.

Builder's calls (correctable): the backdrop is the system thin material; the card sits on `Card`
with the card corner radius; adding focuses the name field, editing does not; the form view model's
`title` and the `apartments.form.title.new` string are deleted; `apartments.action.add` becomes the
big button's «Додати квартиру» and `apartments.empty.action` is deleted.

Second revision (2026-11-22): in the empty state the «Додати квартиру» button sits right under
«Поки ти не маєш жодної квартири», as the empty state's own action, instead of at the bottom of the screen. Over
the list it stays pinned at the bottom above the tab bar. It is still the one button, same style.
The footnote under the list about new prices goes, and the name field is labelled «Номер квартири»
with a «Напр. 106» placeholder.

Not in this change: the gradient background from the canvas — a separate branch right after this
one, for every screen.

## The name order

`ApartmentNameOrder` (in `Models/`), a pure comparison over two names:

1. Names made only of the digits 0–9 come first, compared as numbers: `54, 64, 96, 100, 105`.
2. Every other name comes after them, compared with numeric, case-insensitive string comparison that
   does not depend on the device locale: `6piw, 133kol`.

Checked against the real October report: every line comes out as the boss's text
(`2.10-(54,64,96,105,115,138,6piw)=7+155`). Two names that compare equal (`054` and `54`) fall back to
plain string order so the result is stable. Names are unique case-insensitively, so this is the only
tie.

## Screen

```
┌──────────────────────────────┐
│                          [+] │  toolbar, system glass on iOS 26
│ Квартири                     │  large navigation title
│ 7 квартир                    │  count, a catalog plural
│ ┌──────────────────────────┐ │
│ │ 100              28 zł › │ │  name · price · chevron
│ │ 106 [окремо у звіті] 56 zł › │  badge on AccentSoft
│ └──────────────────────────┘ │  rows on Card
└──────────────────────────────┘
```

- Rows show name, price (`MoneyFormat`) and the «окремо у звіті» badge. The access code is not shown
  here; it matters on the Today rows.
- Tap a row → the edit sheet. Swipe left → «Видалити» → a confirmation: title «Видалити 106?»,
  message «Минулі прибирання лишаться у звітах.», a destructive «Видалити» and «Скасувати».
- A row reads as one accessibility element ("106, 56 zł, окремо у звіті").

### The sheet

```
Скасувати        Нова квартира        Зберегти
Номер квартири  [106            ]
Ціна            [56             ] zł
Код доступу     [4821           ]   (optional)
Окремо у звіті  [ on ]
```

- Title «Нова квартира» or the apartment's name when editing.
- Price is typed in złoty with an optional fraction: `28`, `28,50` and `28.50` are accepted; more than
  two fraction digits, letters or a minus are not. A decimal keyboard. When editing, the field shows the
  stored price without `zł`, with the locale's separator and no fraction when it is whole (`28`, `28,50`).
- A price of 0 is allowed (the domain allows it), an empty price field is not.
- «Зберегти» is disabled while the name is blank or the price does not parse.
- «Скасувати» or swiping the sheet down discards the changes without asking.
- A name taken by another apartment shows «Квартира з таким номером вже є» under the name field after
  «Зберегти»; the sheet stays open. Any other failed save shows a generic error message.
- Saving closes the sheet; the list updates through the repository stream.

## Architecture

- **Domain** (`Models/Apartment/`): `Apartment` loses `isArchived` and `sortOrder`; `ApartmentDraft`
  checks uniqueness against every apartment; `ApartmentNameOrder` as above. `DayEntry` loses
  `sortOrder`; `ReportBuilder` sorts a day's cleaned entries by `ApartmentNameOrder`.
- **Persistence**: `ApartmentRecord` loses `sortOrder` and `isArchived`, `DayEntryRecord` loses
  `sortOrder` (its `position` stays: it keeps a day's entries in planning order). The schema has not
  reached TestFlight, so `SchemaV1` changes in place (the convention allows it until then); an existing
  simulator store may need the app deleted once.
- **Repository**: `apartments() -> AsyncStream<[Apartment]>` yields in name order; `add`, `update`,
  `delete(_ id:)` (throws `.notFound` for an unknown id). Both the fake and the SwiftData repository sort
  with `ApartmentNameOrder`, not a fetch sort descriptor.
- **Money input** (`Formatting/MoneyInput`): `parse(_ text:, locale:) -> Money?` and
  `string(_ money:, locale:) -> String` for the price field. Accepts both `,` and `.` as the separator
  whatever the locale.
- **View models** (`Features/Apartments/`), test-first against `FakeApartmentRepository`:
  - `ApartmentsViewModel`: `observe()`, `rows: [ApartmentRow]` (id, name, price text, badge flag),
    `count`, `isEmpty`, the sheet route (`ApartmentSheet?`: `.new`, `.edit(Apartment)`), the pending
    deletion and `confirmDeletion() async`, an error message for a failed delete.
  - `ApartmentFormViewModel`: name, price text, access code, report flag; `canSave`; `title`;
    `nameError`; `save() async -> Bool` (true closes the sheet). Built with the repository and the
    apartment being edited, if any.
- **Views**: `ApartmentsView` (a `List` for swipe actions, rows on `Card`, the hidden list background
  over `Background`), `ApartmentFormView` (a `Form` in a
  `NavigationStack`, `presentationDetents([.medium, .large])`), our own stack (icon on an `AccentSoft` circle, title, the button 32 pt below) for the empty
  state. Strings under `apartments.*` in both languages.

## Branches

The logic comes first, in two branches, then the UI (the plan sets the exact split and sizes):

1. Delete instead of archive, name order, report order — domain, persistence, repositories, tests,
   and the product spec and `architecture.md` updated.
2. `MoneyInput` and the two view models, test-first.
3. The screen, the sheet, the empty state and the strings.

## Consequences for later features

- **Today, «Як учора»** copies the previous day's entries. An apartment deleted since then must not be
  copied back: Feature 4 filters the copy by the current template. Recorded in `docs/plan.md`.
- **Day plan** shows the template in the name order.

## Non-goals

Restoring a deleted apartment; manual ordering; showing or searching archived history from this tab;
a Settings entry point (Feature 9).

## Left to the builder

- The exact accessibility label wording and the plural strings in English.
- Whether the name-taken check also runs live while typing (the minimum is on save).
- How the October report fixture builds its template now that there is no `sortOrder`.
- Where the count line sits (a list section header is the iOS 18-compatible choice;
  `navigationSubtitle` is iOS 26 only), and whether the delete confirmation is an alert or a
  confirmation dialog.
