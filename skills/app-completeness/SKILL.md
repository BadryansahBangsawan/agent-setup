---
name: app-completeness
description: Makes every screen behave like a finished product, not a demo, and puts every page, menu item and action where users of that kind of product expect it. Holds a checklist of the behaviours users expect but nobody writes down (sidebar toggle and drawer, loading/empty/error states, working controls, form errors and double-submit guard, confirm or undo for deletes, search and pagination for growing lists, phone layout, keyboard), checkable visual rules (alignment, one pattern per state, type roles, colour jobs, dark theme), navigation decided from 3 to 5 peer products, an audit method for existing apps (every screen, size and role), and a required browser click-through at desktop and phone size. Use it whenever you build, change or audit a page, screen, dashboard, form, table, sidebar, navigation or login flow, or decide where a feature lives ("bikin dashboard", "tambah halaman", "taruh di mana", "audit UI", "deep scan semua role"), even when only the feature is named. Pair it with impeccable for the look.
---

# App completeness

Agents build exactly what the request names and stop when it looks done. Users expect many behaviours nobody writes down: a sidebar that can be hidden, a table that says "no results", a form that keeps its input after an error. They also expect to find things where the other products of the same kind put them. This skill closes three gaps, and audits apps that already have them:

1. **Things in the wrong place.** Step 0 decides where pages, menu items and actions go.
2. **Missing expected behaviour.** Step 1 turns the screen into a checklist before you build.
3. **"Done" without using it.** Step 3 makes you use the screen like a user before you report.

**Auditing an existing app** ("audit", "deep scan semua role", "UX/UI-nya berantakan"): follow `references/audit.md`. It covers every screen at every size, theme and role, gives each finding one format, proves the findings, and sorts them into fix now, report only, the user's decision, queued bugs and the redesign. Then fix through the steps below.

`references/evidence.md` explains why, with sources. Read it only when you change this skill.

## Step 0. Where things go

When you build a new app, dashboard or admin panel, add a page, change a sidebar or navigation, review where an existing app puts things, or decide where a feature lives: read `references/placement.md` and follow it before you build. It names the product's main job, reads the navigation of 3 to 5 peer products, and decides the menu, the first screen and the home of the deliverable. A change inside one existing screen that adds no page or menu item skips this step.

## Step 1. Before you build: write the checklist

1. Name every building block the screen contains: app shell and sidebar, top or mobile nav, table or list, form, dialog, toast, search, login or session, settings, file upload, dates or money, dark mode, keyboard shortcuts, error pages, page title and meta, offline or slow network, multiple languages.
2. Open `references/catalog.md` and read only the sections for those blocks.
3. Copy the items that apply into your task list as checkable lines, using the tiers below.

**Always, on every screen:**
- Loading, empty and error states (an error state includes a Retry), each from one shared component laid out as `references/visual-rules.md` §2 says. Add a no-permission state wherever roles or login exist.
- Alignment, type sizes, colours and contrast follow `references/visual-rules.md` (the project's own design system wins where it is stricter).
- Every control does something real. No dead buttons, no `href="#"`, no TODO stubs, no lorem ipsum, no `localhost` links.
- Works at phone width (390 px) and desktop (1440 px): nothing cut off, nothing overlapping, wide tables scroll sideways.
- Real `<button>` and `<a>` elements, labels on inputs, visible keyboard focus, and Escape closes any overlay.
- A page title that names the page.

**Whenever the block exists, follow its catalogue section.** Common misses:
- Sidebar: a toggle plus `Cmd/Ctrl+B`, a drawer opened by a menu button on phones, the open/closed choice remembered, shown by default on desktop.
- Form: errors next to the field, input kept after an error, submit disabled while sending, a warning before leaving with unsaved changes.
- Delete or other destructive action: a confirmation that names the action ("Hapus pelanggan"), or an undo.
- Table or list: a first-use empty state that differs from the "no results for this filter" state.
- Login: show-password toggle, forgot password, logout, and a clear redirect when the session expires.

**Only when the data calls for it:** search, filters, sort, pagination and bulk actions for lists that can grow past one screen (about 20 rows). A list of records users keep adding (customers, orders, transactions) can grow; a fixed list (settings, roles, a few categories) cannot, so skip them there. Add a `Cmd/Ctrl+K` command menu only to apps with many pages.

Rules for the checklist:
- Completing a block you build is part of the task, not extra scope. Inventing new features is extra scope: no export button, chart or settings page nobody asked for, and no control without real behaviour behind it.
- In an existing project, reuse its components and patterns (its sidebar, its toast, its table). Never add a second one.
- If an item would change what gets built in a big way (login, a new page, a backend change), build everything else, say in one line what that item needs, and build it only when the user says yes.
- Native Android or iOS: use the same checklist with the platform's own patterns (navigation drawer or rail, snackbar with undo, back gesture, TalkBack or VoiceOver labels, 48 dp touch targets).

## Step 2. While you build

- Test with realistic data: long names, zero amounts, missing fields, a hundred rows.
- Anything the UI hides, the server still refuses: permission checks, validation, record ownership. This is `production-patterns` territory.
- Format dates and money with `Intl` for the user's locale (Rupiah: `Intl.NumberFormat("id-ID", { style: "currency", currency: "IDR" })`).

## Step 3. Before you say done: use it like a user

**Web.** Start the app (dev server or preview build) and drive it with `playwright-cli` (load that skill). Run `playwright-cli` from a temporary folder (`cd "$(mktemp -d)"`), never from the repo: it writes its snapshots to `.playwright-cli/` in the current folder. When done, close the browser (`playwright-cli close-all`), stop the dev server you started, and delete that folder. If it says Chrome is not found, run it with `--browser=chromium` (install that once with `playwright-cli install-browser chromium`). Run the pass on every page you changed (a change to a shared component, such as the sidebar, counts for one page that uses it). How much to run:

- The change adds or alters behaviour (a control, a form, data loading, navigation, a state): the whole pass below.
- The change is only text, colour or spacing: items 1 and 5 on the pages it touches.

The pass:

1. Open the page at 1440×900, then `resize 390 844`. Check nothing is cut off or overlapping, and that the sidebar becomes a drawer that opens and closes.
2. Click every new control and confirm its result with `snapshot`. Submit each form three ways: valid input, invalid input (errors show and the input is kept), and a double click (exactly one request in `requests`).
3. Force each state. Use `route "<api pattern>" --body='[]'` for empty, `--status=500` for an error, then `network-state-set offline`. Each state shows its own message. Remove the mocks with `unroute` afterwards.
4. Keyboard: Tab through the page, press Enter on controls, and check Escape closes dialogs and the drawer. Focus must stay visible.
5. Check `console` for errors and open an unknown URL to see the 404 page.
6. If the app has dark mode, check it with `set-color-scheme dark`, against `references/visual-rules.md` §5.

This pass checks what the screen does. How it looks is `impeccable`'s check (`impeccable shot <url> --out <temp folder>`); do both against the same running app.

Save screenshots in a temporary folder, never in the repo, and delete them when done. If your model cannot read images, check with `snapshot`, `find` and `eval` instead of screenshots.

Fix what fails, then run the pass again.

**Native apps.** Run the app on an emulator or device and check the same things (`adb exec-out screencap`, `uiautomator dump`).

**When you cannot run the app** (no backend, missing secrets, a device you do not have), say so plainly in the report. Reading the code, a passing build or a passing typecheck does not prove the UI works.

## Step 4. Report

Put this under "How you verified it" in the rulebook's report shape:

```
Completeness
- Blocks: sidebar, table, form (items checked: 14, skipped: bulk actions, list stays under 10 rows)
- Browser pass: desktop and phone OK; fixed: Save stayed enabled during submit
```

If the browser pass was not run, write `Browser pass: not run (<reason>)`. When step 0 ran, add its `Conventions` block and peer table (`references/placement.md` step 5).
