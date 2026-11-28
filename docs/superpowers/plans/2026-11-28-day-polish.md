# Day polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix the three phone findings before the App Store: the apartment form as a system sheet, the unclipped
calendar button, and a one-line day header.

**Architecture:** One logic change (the past/future subtitle in `DayHeader`, test-first), then two view changes
with no logic: `DayHeaderView`'s rows, and the form's presentation in `ApartmentsView` and `DayPlanView`.

**Tech Stack:** SwiftUI, Swift Testing, iOS 18.0+ (Liquid Glass on 26).

**Spec:** `docs/superpowers/specs/2026-11-28-day-polish-design.md`

**Branch:** `feature/CL-57-day-polish` from `main` — one branch, estimated ~250 lines (the natural end of a fix
set; under 300 is allowed).

## Global Constraints

- Every rule in `CLAUDE.md` and `.claude/conventions/`: no comments, no string literals in views, `Layout` enums
  for numbers, `#Preview`s with fakes inside `#if DEBUG`.
- Ukrainian copy is data: «Сьогодні», «П'ятниця». No new strings in this plan; two are deleted.
- The pre-PR check for a UI branch includes a Release build.

## Review Focus

- Two fast taps on Save in the sheet: the second must not add a duplicate (`ApartmentFormViewModel.save()`
  guards with `isSaving`; the old `allowsHitTesting(isShown)` guard goes, so check on the simulator).
- The keyboard on an SE-size screen (iPhone SE 3rd gen simulator) must not cover Save in the sheet.
- The form opened from the day plan is a sheet over a sheet: closing it must leave the day plan open, and a
  saved apartment must appear in the day plan's grid.
- The header at the largest accessibility text size: rows may wrap, but nothing may overlap or be cut off.
- The pressed calendar and «Сьогодні» buttons on iOS 26: the whole glass shape visible while pressed.

---

### Task 1: The past and future subtitle is the weekday alone

**Files:**
- Modify: `CleanLog/Features/Today/DayHeader.swift`
- Modify: `CleanLog/Resources/Localizable.xcstrings` (delete `today.header.past`, `today.header.future`)
- Test: `CleanLogTests/Features/Today/DayViewModelTests.swift` (`titlesTodayAndOtherDays`,
  `titlesInTheGivenLanguage`)

**Interfaces:**
- Produces: `DayHeader` unchanged in shape (`title`, `subtitle`, `isToday`); for `.past` and `.future` the
  `subtitle` is `DayFormat.weekday(day, calendar:, locale:)`.

- [ ] **Step 1: Change the expectations.** In `titlesTodayAndOtherDays` the past subtitle becomes `"Четвер"` and
  the future one `"Субота"`; in `titlesInTheGivenLanguage` it becomes `"Thursday"`. Today stays
  `"Пʼятниця, 13 листопада"`.
- [ ] **Step 2: Run and see them fail.**
  `xcodebuild -scheme CleanLog -destination 'platform=iOS Simulator,name=iPhone 16' test -only-testing:CleanLogTests/DayViewModelTests`
  → the two tests fail on the subtitle.
- [ ] **Step 3: Implement.** `.past` and `.future` share one branch (`case .past, .future:`) with
  `title: dayAndMonth, subtitle: weekday, isToday: false`. Delete the two catalog keys.
- [ ] **Step 4: Run the suite again** → green.
- [ ] **Step 5: Commit** — `Show the weekday alone above a past or future date`.

### Task 2: The header's two rows and the unclipped calendar button

**Files:**
- Modify: `CleanLog/Features/Today/DayHeaderView.swift`
- Possibly modify: `CleanLog/Features/Today/DayView.swift` (the header row's insets)

**Interfaces:**
- Consumes: `DayHeader` from Task 1. `DayHeaderView`'s init is unchanged.

- [ ] **Step 1: Restructure `DayHeaderView.body`** into a `VStack(alignment: .leading, spacing: Layout.titleSpacing)`:
  - row 1 — `HStack`: previous `StepButton`, the subtitle, next `StepButton`, `Spacer(minLength: 0)`, and
    `ShowTodayButton` when `!header.isToday`;
  - row 2 — `HStack(alignment: .firstTextBaseline)` or `.center`, whichever looks right: the title,
    `Spacer(minLength: 0)`, the calendar `GlassIconButton`.
  `Layout.actionSpacing` goes if nothing uses it any more.
- [ ] **Step 2: Reproduce the clipping.** Build and run on the iPhone 16 simulator (iOS 26), press and hold the
  calendar button (`xcrun simctl` cannot hold a press — use the Simulator app, or ask the user to check if no
  automation is at hand) and confirm the glass is cut at the row's trailing edge.
- [ ] **Step 3: Fix the clipping**, trying in this order and keeping the first that shows the whole pressed glass:
  1. make the cell wider than the header: the header row's `listRowInsets` get leading/trailing
     `-Layout.headerGlassRoom` (8 pt) and the header `.padding(.horizontal, Layout.headerGlassRoom)`, so the text
     stays where it is and the pressed glass has 8 pt inside the cell;
  2. move `DayHeaderView` out of the `List` into the `Section`'s `header:` (a supplementary view), with
     `.textCase(nil)` and the same insets;
  3. as a last resort, `.safeAreaInset(edge: .top)` on the `List` — this pins the header, which the spec does
     not want; stop and ask the user before taking it.
  The header's text must stay aligned with the cards' edges.
- [ ] **Step 4: Check on the simulator**, Ukrainian and English, today / yesterday / tomorrow, and the largest
  accessibility text size: «27 листопада» on one line, «‹ П'ятниця ›» with «Сьогодні» above it, the pressed
  calendar button whole. Screenshot each with `xcrun simctl io booted screenshot`.
- [ ] **Step 5: Build** (`xcodebuild … build`) and commit — `Put the day header on two rows and keep the pressed
  calendar button whole`.

### Task 3: The apartment form as a system sheet

**Files:**
- Modify: `CleanLog/Features/ApartmentForm/ApartmentFormView.swift`
- Modify: `CleanLog/Features/Apartments/ApartmentsView.swift` (lines ~61, ~76–80, ~119–123)
- Modify: `CleanLog/Features/DayPlan/DayPlanView.swift:94`

**Interfaces:**
- Consumes: `ApartmentsViewModel.sheet: ApartmentSheet?`, `ApartmentsViewModel.makeFormViewModel(for:)`,
  `DayPlanViewModel.newApartmentForm: ApartmentFormViewModel?` (already `Identifiable`) — all unchanged.

- [ ] **Step 1: Present with `.sheet(item:)`** instead of `.fullScreenCover(item:)` in both places.
  `ApartmentsView.add()` and `ApartmentList.edit(_:)` call the view model directly, without
  `withTransaction(\.disablesAnimations, true)`.
- [ ] **Step 2: Strip the popup from `ApartmentFormView`:** delete the material `Rectangle`, the `ZStack`,
  `isShown` with its opacity / scale / `allowsHitTesting`, `Layout.hiddenScale`,
  `.presentationBackground(.clear)`, and the animated `close()`. `close()` becomes `dismiss()`; `appear()` only
  sets `isNameFocused = viewModel.isAdding`. Keep the `ScrollView` with the card, `maxCardWidth`, the margin,
  `accessibilityAction(.escape, close)` and the alert. Drop `defaultScrollAnchor(.center, …)` — the card sits at
  the top of the sheet.
- [ ] **Step 3: Pick the detent.** Start with `.presentationDetents([.medium])` and the screen's
  `.screenBackground` or the system sheet background (whichever matches `DayPlanView`'s sheet). Run on the
  iPhone 16 and the iPhone SE (3rd generation) simulators with the keyboard up on adding: if Save is covered on
  either, use `[.large]`. Record the choice in `docs/plan.md`.
- [ ] **Step 4: Check on the simulator:** add from Apartments (empty and list), edit a row, add from the day
  plan's add row — no jump, no fade-in, the keyboard up on adding only; close and save both dismiss; a double tap
  on Save adds one apartment; the day plan stays open after the form closes.
- [ ] **Step 5: Build, run the `ApartmentsViewModelTests`, `ApartmentFormViewModelTests` and
  `DayPlanViewModelTests` suites** (no change expected) and commit — `Present the apartment form as a system sheet`.

### Task 4: Docs, review and the PR

**Files:**
- Modify: `docs/superpowers/specs/2026-11-22-today-design.md` (lines ~82–83, ~104),
  `docs/superpowers/specs/2026-11-13-cleanlog-design.md` (line ~95),
  `docs/superpowers/specs/2026-11-21-apartments-design.md` (the popup approach paragraph: superseded by a system
  sheet, 2026-11-28), `docs/plan.md` (a "Day polish" section with the CL-57 row; NEXT becomes Feature 11 on
  `feature/CL-58-launch-spec`, which also deletes the iCloud plan and design files and this plan; next free
  number CL-59).

- [ ] **Step 1: Update the specs and `docs/plan.md`** as listed.
- [ ] **Step 2: Review the diff** with `swiftui-pro` and the SOLID / clean-code pass; fix in new commits.
- [ ] **Step 3: Build (Debug and Release), the full test run and lint** — all green.
- [ ] **Step 4: Push, open the PR** (`CL-57: Polish the day header and open the apartment form as a sheet`),
  merge with `gh pr merge <n> --squash`, `git switch main && git pull --ff-only`, create
  `feature/CL-58-launch-spec`, commit the NEXT marker there, stop.

## Plan review (`swiftui-pro`, 2026-11-28)

- `DayPlanView` keeps `.sheet(item: $viewModel.newApartmentForm, content: ApartmentFormView.init)` (the item is the
  view's only parameter); `ApartmentsView` keeps a closure, since it builds the view model from the item.
- Task 3: focusing the name field from `onAppear` inside a sheet often does not take, because the sheet is still
  presenting. If the keyboard does not come up on adding, move the focus to `.task` (it runs after presentation
  starts) or use `.defaultFocus($isNameFocused, viewModel.isAdding)`; check on the simulator which one works on
  iOS 18 and 26.
- No other findings: `sheet(item:)` over `isPresented`, no animation without a value, button actions stay methods.
