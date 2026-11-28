# Day polish before the App Store — design

Three fixes the user found on the phone (2026-11-28), done before the App Store preparation (Feature 11).
Branch `feature/CL-57-day-polish`, one plan, logic first where there is any.

## Why

The app goes to App Store review next. Three things look broken on a real phone: the add-apartment popup
jumps and fades in unevenly, the calendar button in the day header is cut off when pressed, and a past or
future day's date wraps onto two lines.

## 1. The apartment form becomes a system sheet

**Problem.** The form is a full-screen cover with a clear background that animates itself in: the thin
material fades from 0 (it looks half-transparent, then "settles"), the card scales from 0.94, and the name field
takes focus at the same moment, so the keyboard rises and the centred card jumps up. Opened from the day plan,
the cover also slides up, because only the Apartments screen turns the slide off.

**Approaches.** (A, chosen by the user) a standard system sheet — the system animates it, it is glass on iOS 26,
the keyboard does not move it, and the custom animation code goes. (B) keep the centred popup, show the
backdrop without a fade, pin the card near the top and turn off the slide everywhere — keeps the look, keeps
the fragile animation code. Replaces the popup decision in the Apartments spec (approach A there).

**Design.**
- Both entry points (the Apartments screen and the day plan's add-apartment row) present `ApartmentFormView`
  with `.sheet(item:)`; the day plan's sheet-on-sheet is fine.
- The sheet keeps the form's content as it is: the fields and the Cancel / Save buttons under them. Adding
  still focuses the name field; editing does not.
- Goes away: the full-screen cover, `presentationBackground(.clear)`, the material backdrop, `isShown` with its
  fade and scale, the close-then-dismiss animation, and the three no-slide transactions.
- Built (CL-57): the default large sheet on the screen background. A `.medium` sheet grew to large when the
  keyboard rose on the iPhone 16 — a second motion — and the system sheet's white hid the white form card.

## 2. The calendar button is not clipped

**Problem.** The day header sits inside a `List` row with zero horizontal insets. The interactive glass on
iOS 26 grows while pressed, and the list cell clips it at the row's edge.

**Design.** The pressed glass button must be fully visible. Built (CL-57): the header is the first section's
header, which does not clip; widening the row with negative insets did not help. Builder's call how — room inside the row, or the
header outside the clipping cell — checked on the iOS 26 simulator by pressing the button. The header keeps
scrolling with the day, and its edges stay aligned with the cards below.

## 3. The day header on one line

**Problem.** The title row holds the date and two buttons («Сьогодні» and the calendar), so on a past or
future day «27 листопада» wraps, and the subtitle «П'ятниця · минулий день» wraps as well.

**Design** (approved by the user):

```
‹ П'ятниця ›              [Сьогодні]
27 листопада                    (📅)
```

- Row 1: the step arrows around the subtitle; on a day that is not today, the «Сьогодні» button at the
  trailing end. Row 2: the title and the calendar button.
- A past or future day's subtitle is the weekday alone. The «· минулий день» / «· майбутній день» suffix goes:
  the «Сьогодні» button already says this is not today. The `today.header.past` and `today.header.future`
  strings are deleted.
- Today is unchanged: «‹ Субота, 28 листопада ›», title «Сьогодні», the calendar button.
- The title keeps `.largeTitle` bold; no shrinking. At accessibility text sizes it may still wrap — that is
  fine.
- `DayHeader` and its tests change with it (the subtitle per kind); the Today spec is updated.

## Follow-up (CL-58, 2026-11-28)

On the phone the glass «Сьогодні» pill in row 1 sat almost on top of the calendar button: two glass shapes of
different size stacked in the trailing column, the pill taller than its row. The user chose (A) «Сьогодні» as an
accent text link on the subtitle line, no glass, 44 pt target — over (B) both actions in a system toolbar (one
glass capsule, but a nav bar pushing the screen down ~44 pt). The calendar stays the header's only glass button.

## Follow-up (CL-59, 2026-11-29)

The full-height form sheet left a large empty band between the card and the keyboard, and had no title. The user
chose (A) a sheet fitted to the form, with a title and the actions in the toolbar like the other sheets — over (B)
the same fitted sheet keeping Cancel / Save under the fields.

- The sheet's height is the form's: `.presentationDetents([.height(h)])`, `h` measured with
  `onScrollGeometryChange` (content height plus the top inset, which holds the navigation bar), starting from an
  estimate so the sheet does not resize on open. The keyboard lifts the sheet in one motion; it does not grow it.
- Toolbar: ✕ (cancellation) and ✓ (confirmation, disabled until the form is valid), the labels «Скасувати» /
  «Зберегти». Title: «Нова квартира», or «Квартира 106» when editing (new keys `apartments.form.title.new`,
  `apartments.form.title.edit`).
- The sheet sits on the screen background, so the card shows on iOS 18's white sheet too. The name field takes
  focus from `.task` — from `onAppear` it did not on iOS 18.

## Non-goals

- No other change to the form (fields, validation, copy).
- No redesign of the header beyond moving the button and dropping the suffix.

## Done when

Seen on the iOS 26 simulator: the form opens from both places without jumping, the pressed calendar button is
whole, and «27 листопада» sits on one line with «П'ятниця» and «Сьогодні» above it, in Ukrainian and English.
Build, tests, lint and a Release build green.
