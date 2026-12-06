# Catalogue: standard behaviours per building block

Read only the sections for the blocks the screen contains (SKILL.md step 1). Each line is what users expect from that block, with the design-system or standards source behind it. Sources checked on 2026-12-06.

Contents: [App shell & sidebar](#app-shell--sidebar), [Top nav & mobile nav](#top-nav--mobile-nav), [Tables & lists](#tables--lists), [Forms](#forms), [Dialogs & modals](#dialogs--modals), [Toasts & feedback](#toasts--feedback), [Search](#search), [Auth flows](#auth-flows), [Settings](#settings), [File upload](#file-upload), [Dates, numbers & currency](#dates-numbers--currency), [Dark mode](#dark-mode), [Keyboard shortcuts](#keyboard-shortcuts), [404 & 500 pages](#404--500-pages), [Favicon, title & meta](#favicon-title--meta), [Offline & slow network](#offline--slow-network), [i18n basics](#i18n-basics)

## App shell & sidebar

- Provide a visible sidebar collapse/expand toggle (`SidebarTrigger`) and keyboard shortcut (`Cmd/Ctrl+B`) so users can hide or show the sidebar to reclaim space. [1](https://ui.shadcn.com/docs/components/base/sidebar), [2](https://developer.apple.com/design/human-interface-guidelines/sidebars)
- On narrow/mobile viewports, collapse the persistent sidebar into a slide-over drawer/sheet opened by a menu button and closed via Escape, backdrop tap, or route selection. [1](https://ui.shadcn.com/docs/components/base/sidebar), [2](https://m3.material.io/components/navigation-drawer/guidelines)
- Persist the user's sidebar collapsed/expanded preference across page reloads (e.g., cookie or storage) so the shell does not snap back on every navigation. [1](https://ui.shadcn.com/docs/components/base/sidebar)
- Show the sidebar by default on desktop; let people hide it, but do not start hidden, so it stays discoverable. A narrow fixed sidebar (`collapsible="none"`) may skip the toggle. [1](https://developer.apple.com/design/human-interface-guidelines/sidebars)
- Include a "Skip to main content" link as the first focusable element on the page so keyboard and screen-reader users can bypass repeated shell chrome. [1](https://www.w3.org/WAI/WCAG22/Understanding/bypass-blocks)
- Structure the shell with semantic landmark regions (`<header>`, `<nav>`, `<main>`, `<footer>`), one `<main>` per view, and distinct `aria-label` when multiple `<nav>` regions exist. [1](https://www.w3.org/WAI/ARIA/apg/practices/landmark-regions/)

## Top nav & mobile nav

- Indicate the active destination visually and programmatically with `aria-current="page"` on the current nav link. [1](https://www.w3.org/WAI/ARIA/apg/patterns/disclosure/examples/disclosure-navigation/), [2](https://www.carbondesignsystem.com/building-blocks/core/components/ui-shell-header/guidelines)
- Expose a clear mobile menu toggle (`aria-expanded`, `aria-controls`) and size touch targets to at least 44×44 pt / 48×48 dp so links are tappable without mis-taps. [1](https://developer.apple.com/design/human-interface-guidelines/layout), [2](https://m3.material.io/components/navigation-drawer/guidelines)
- Show breadcrumbs for deep hierarchical views (>2 levels) inside `<nav aria-label="Breadcrumb">` with `aria-current="page"` on the final item. [1](https://www.w3.org/WAI/ARIA/apg/patterns/breadcrumb/)
- Keep the browser Back button working as a reliable undo/history stack (proper History API routes, preserved scroll/filter state, no redirect traps). [1](https://www.nngroup.com/articles/ten-usability-heuristics/), [2](https://developer.mozilla.org/en-US/docs/Web/API/History_API)
- Place a discoverable account/profile menu in the header or sidebar footer giving direct access to account settings and Sign out. [1](https://www.carbondesignsystem.com/building-blocks/core/components/ui-shell-header/guidelines)

## Tables & lists

- Make sortable columns expose `aria-sort="ascending [1](descending|none"` on `<th scope="col">` with a clear sort button and visual direction indicator.|https://www.w3.org/WAI/ARIA/apg/patterns/table/examples/sortable-table/)
- Display active filter chips/badges with individual remove controls and a one-click "Clear all filters" reset whenever filters are applied. [1](https://www.carbondesignsystem.com/building-blocks/core/components/data-table/guidelines)
- Provide pagination (or hybrid "Load more") showing the visible range and total count (e.g., "1–25 of 140"), disabled bounds on Prev/Next, and URL-synced page/sort/filter state. [1](https://www.carbondesignsystem.com/building-blocks/core/components/pagination/guidelines), [2](https://baymard.com/blog/ecommerce-pagination-design)
- Distinguish a first-time empty state (explain what belongs here + primary "Create" CTA) from a filtered zero-results state ("No matching items" + "Clear filters" CTA). [1](https://atlassian.design/components/empty-state/usage), [2](https://www.nngroup.com/articles/empty-state-interface-design/)
- Render skeleton rows during initial table load and a non-destructive loading indicator during pagination, sorting, or filter refetches. [1](https://www.nngroup.com/articles/skeleton-screens/), [2](https://www.carbondesignsystem.com/building-blocks/core/components/data-table/guidelines)
- Place row-level actions in a dedicated actions column or accessible overflow menu (`...`) supporting keyboard navigation (`Enter`/`Space`/Arrow keys) and descriptive labels. [1](https://www.carbondesignsystem.com/building-blocks/core/components/data-table/guidelines), [2](https://www.w3.org/WAI/ARIA/apg/patterns/menu-button/)
- Support bulk selection via row checkboxes, a header Select All checkbox with `indeterminate` mixed state, and a contextual batch-action bar showing selected count and Cancel. [1](https://www.carbondesignsystem.com/building-blocks/core/components/data-table/guidelines)
- Handle narrow viewports by placing wide tables inside a horizontally scrollable container (or responsive card view) instead of clipping action columns or overflowing the page. [1](https://www.carbondesignsystem.com/building-blocks/core/components/data-table/guidelines)
- Right-align numeric/currency columns and apply `font-variant-numeric: tabular-nums` so numbers align vertically for scanning. [1](https://www.carbondesignsystem.com/building-blocks/core/components/data-table/guidelines), [2](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Properties/font-variant-numeric)

## Forms

- Always render a visible, persistent `<label for="...">` outside every input; never use placeholder text as a substitute for a label. [1](https://design-system.service.gov.uk/components/text-input/), [2](https://baymard.com/research-articles/mobile-forms-avoid-inline-labels)
- Trigger inline validation on blur (or after first submit) rather than on the first keystroke, and clear field errors immediately once the user corrects the value. [1](https://baymard.com/research-articles/inline-form-validation)
- Place specific, constructive error text adjacent to the invalid field, link it via `aria-invalid="true"` and `aria-describedby`, and never rely on color alone. [1](https://www.w3.org/WAI/WCAG22/Understanding/error-identification), [2](https://www.nngroup.com/articles/errors-forms-design-guidelines/)
- Preserve all user-entered values on client or server validation failure—never clear the form when an error occurs. [1](https://www.nngroup.com/articles/errors-forms-design-guidelines/)
- On failed submit, render an error summary at the top of the form with anchor links to each invalid input and programmatically move focus to the summary or first error. [1](https://design-system.service.gov.uk/components/error-summary/)
- Prevent duplicate submissions while a request is in flight by disabling (or locking) the submit button and displaying a clear busy/loading label (e.g., "Saving…"). [1](https://design-system.service.gov.uk/components/button/), [2](https://www.carbondesignsystem.com/building-blocks/core/patterns/forms)
- Warn users before discarding unsaved form changes via an in-app route guard and a `beforeunload` prompt whenever the form has dirty edits. [1](https://developer.mozilla.org/en-US/docs/Web/API/Window/beforeunload_event)
- Clearly distinguish required vs. optional fields (prefer marking optional fields when most are required) and show format hints before the user starts typing. [1](https://www.nngroup.com/articles/required-fields/)
- Use appropriate HTML `type`, `inputmode`, and `autocomplete` attributes (`email`, `tel`, `numeric`, `given-name`, `street-address`) to enable mobile keyboards and autofill. [1](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Attributes/autocomplete), [2](https://www.w3.org/WAI/WCAG22/Understanding/identify-input-purpose)
- Support native `Enter` submission inside `<form>` and provide an explicit Cancel or Back exit path so users never hit dead ends. [1](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/form), [2](https://www.nngroup.com/articles/ten-usability-heuristics/)

## Dialogs & modals

- Close modal dialogs on `Escape` and include an explicit visible Close ("×") or Cancel button. [1](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/)
- Trap keyboard focus (`Tab` / `Shift+Tab`) inside the open modal and make background content inert so focus cannot leak behind the overlay. [1](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/), [2](https://www.radix-ui.com/primitives/docs/components/dialog)
- Return keyboard focus to the element that triggered the modal (or a logical fallback if removed) as soon as the dialog closes. [1](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/)
- Confirm destructive or irreversible actions with an Alert Dialog (`role="alertdialog"`) using specific action verbs ("Delete project" / "Cancel") rather than vague "OK/Yes", defaulting focus to the safe action. [1](https://www.w3.org/WAI/ARIA/apg/patterns/alertdialog/), [2](https://www.nngroup.com/articles/confirmation-dialog/)
- Lock background page scroll while a modal is open, and avoid silently closing form modals on accidental backdrop clicks when unsaved edits exist. [1](https://www.radix-ui.com/primitives/docs/components/dialog), [2](https://atlassian.design/components/modal-dialog/usage)
- Apply `role="dialog"`, `aria-modal="true"`, `aria-labelledby` (pointing to the dialog title), and `aria-describedby` for screen-reader context. [1](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/), [2](https://ui.shadcn.com/docs/components/base/dialog)

## Toasts & feedback

- Announce non-blocking feedback via `role="status"` / `aria-live="polite"` without stealing keyboard focus from the user's current task. [1](https://www.w3.org/WAI/WCAG22/Understanding/status-messages), [2](https://www.radix-ui.com/primitives/docs/components/toast)
- Never rely on auto-dismissing toasts for critical errors, form validation, or messages requiring action—use persistent inline alerts or banners instead. [1](https://www.nngroup.com/articles/indicators-validations-notifications/), [2](https://www.carbondesignsystem.com/building-blocks/core/components/notification/guidelines)
- Keep auto-dismissing toasts visible long enough to read (typically ≥5s), pause dismissal on hover or focus, and include a manual close button. [1](https://www.radix-ui.com/primitives/docs/components/toast), [2](https://m3.material.io/components/snackbar/guidelines)
- Offer an "Undo" action inside confirmation toasts/snackbars for reversible destructive actions (e.g., archiving or removing an item) instead of interrupting with a modal. [1](https://m3.material.io/components/snackbar/guidelines)
- Give immediate visual feedback (<100ms) on interactive triggers and explicit confirmation or failure feedback after every save, update, or delete action. [1](https://www.nngroup.com/articles/response-times-3-important-limits/)

## Search

- Provide a one-click clear ("×") button inside the search field once text is entered so users can reset the query without selecting and deleting text manually. [1](https://www.carbondesignsystem.com/building-blocks/core/components/search/guidelines), [2](https://m3.material.io/components/search/guidelines)
- Submit search on `Enter`, keep the entered query visible in the search box, and sync it to the URL (`?q=...`) so results survive reload and can be shared. [1](https://www.nngroup.com/articles/search-visible-and-simple/)
- Support quick keyboard invocation (`Cmd/Ctrl+K` for command menus or `/` to focus search) with arrow-key selection and `Escape` dismissal. [1](https://ui.shadcn.com/docs/components/base/command)
- Debounce typeahead/live-search queries (~200–300ms), cancel stale in-flight requests (`AbortController`), and expose combobox semantics (`role="combobox"`, `aria-expanded`, `aria-activedescendant`). [1](https://www.w3.org/WAI/ARIA/apg/patterns/combobox/)
- Show a constructive zero-results state that echoes the searched term, suggests checking spelling or relaxing filters, and provides a clear/reset action. [1](https://baymard.com/blog/zero-search-results), [2](https://www.nngroup.com/articles/empty-state-interface-design/)

## Auth flows

- Include a clearly labeled show/hide password toggle button on login and registration password fields so users can verify what they typed. [1](https://design-system.service.gov.uk/components/password-input/), [2](https://www.nngroup.com/articles/stop-password-masking/)
- Allow pasting into password and OTP fields and set `autocomplete="current-password"`, `new-password`, or `one-time-code` so password managers work seamlessly. [1](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), [2](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Attributes/autocomplete)
- Show password requirements upfront before typing, keep minimums sensible (≥8 characters, no arbitrary max-length cutoffs), and avoid overly restrictive character rules. [1](https://design-system.service.gov.uk/patterns/passwords/), [2](https://baymard.com/blog/password-requirements)
- Provide a Forgot Password flow that returns identical generic messages whether or not an email is registered (preventing account enumeration) and issues short-lived single-use reset tokens. [1](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html)
- Provide an obvious Logout / Sign out button on every authenticated screen that invalidates the server session, clears client caches/state, and redirects cleanly. [1](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html)
- Handle session expiry gracefully: warn before inactivity timeout when possible, redirect to login with a safe `returnTo` path, and explain why the user was signed out instead of silently failing with 401. [1](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html), [2](https://www.w3.org/WAI/WCAG22/Understanding/timing-adjustable)

## Settings

- Track dirty state on settings forms with an unsaved-changes Save/Discard bar (or disabled Save until modified) and explicit confirmation once saved. [1](https://shopify.dev/docs/api/app-home/latest/apis/user-interface-and-interactions/save-bar-api)
- Reserve toggle switches for settings that take effect immediately (with instant feedback and rollback on error); use checkboxes plus a Save button when changes are batched. [1](https://www.nngroup.com/articles/toggle-switch-guidelines/)
- Isolate high-impact irreversible actions (delete account/workspace, revoke all keys) in a separated danger section requiring explicit confirmation (e.g., typing the resource name). [1](https://www.nngroup.com/articles/confirmation-dialog/)
- Group multi-category settings into clear tabs or sub-navigation with deep-linkable URLs (e.g., `/settings/security`) and full keyboard tab navigation. [1](https://www.w3.org/WAI/ARIA/apg/patterns/tabs/)

## File upload

- Pair drag-and-drop upload zones with a standard clickable, keyboard-focusable file picker (`<input type="file">`) fallback. [1](https://www.carbondesignsystem.com/building-blocks/core/components/file-uploader/guidelines), [2](https://shopify.dev/docs/api/app-home/latest/web-components/forms/drop-zone)
- State accepted file formats, maximum file size, and maximum file count right next to the uploader before the user selects files. [1](https://www.carbondesignsystem.com/building-blocks/core/components/file-uploader/guidelines)
- Display per-file upload progress (determinate progress bar/percentage) and provide a Cancel control for in-flight uploads. [1](https://www.carbondesignsystem.com/building-blocks/core/components/file-uploader/guidelines), [2](https://m3.material.io/components/progress-indicators/guidelines)
- List each selected/uploaded file with its filename, file size, thumbnail preview (for images), and a clear Remove or Replace button. [1](https://www.carbondesignsystem.com/building-blocks/core/components/file-uploader/guidelines)
- Validate file type and size immediately on selection (in addition to server-side checks) and display specific per-file error messages naming the rejected file and limit. [1](https://design-system.service.gov.uk/components/file-upload/)

## Dates, numbers & currency

- Format dates and times using `Intl.DateTimeFormat` for the user's locale and local timezone instead of hardcoding ambiguous numeric formats like `04/05/2026`. [1](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Intl/DateTimeFormat), [2](https://www.w3.org/International/questions/qa-date-format)
- When showing relative timestamps ("2 hours ago"), wrap them in `<time datetime="ISO-8601">` and expose the exact local date/time + timezone on hover/focus. [1](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/time)
- Format counts, percentages, and monetary amounts via `Intl.NumberFormat` with explicit ISO currency codes (`style: "currency"`) and locale-appropriate decimal/grouping separators. [1](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Intl/NumberFormat)
- Disambiguate currencies in multi-currency interfaces (`US$`, `CA$`, `IDR`/`Rp`) and handle zero, negative, and very large values without layout overflow. [1](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Intl/NumberFormat)

## Dark mode

- Default to the OS theme via `prefers-color-scheme`, offer a manual override (Light / Dark / System), and persist the choice across sessions. [1](https://developer.apple.com/design/human-interface-guidelines/dark-mode), [2](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@media/prefers-color-scheme)
- Prevent flash of wrong theme (FOUC) on initial load by applying the saved/system theme attribute before first paint. [1](https://web.dev/articles/prefers-color-scheme)
- Maintain WCAG AA contrast (≥4.5:1 normal text, ≥3:1 large text and UI components) across both themes using semantic color roles rather than naive color inversion. [1](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum), [2](https://m3.material.io/styles/color/roles)
- Set CSS `color-scheme: light dark` so native inputs, scrollbars, and date pickers match the active theme, and distinguish dark surfaces via subtle lighter surface tones/borders rather than dark drop shadows. [1](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Properties/color-scheme), [2](https://m3.material.io/styles/color/choosing-a-scheme)

## Keyboard shortcuts

- Never trigger single-character shortcuts (e.g., `/`, `n`, `g`) while focus is inside `<input>`, `<textarea>`, or `contenteditable`, and allow turning off or remapping character-only shortcuts. [1](https://www.w3.org/WAI/WCAG22/Understanding/character-key-shortcuts)
- Avoid hijacking standard OS/browser shortcuts (`Cmd/Ctrl+T`, `R`, `L`, `W`) and expose app shortcuts in tooltips plus a discoverable cheat-sheet dialog (`?`). [1](https://developer.apple.com/design/human-interface-guidelines/keyboards)
- Use native interactive HTML controls (`<button>`, `<a>`, `<input>`) instead of clickable `<div>` elements, and preserve a clear `:focus-visible` ring on every focusable control. [1](https://www.w3.org/WAI/WCAG22/Understanding/focus-visible)
- Implement standard arrow-key navigation (`roving tabindex` or `aria-activedescendant`) inside composite widgets such as menus, tabs, toolbars, and listboxes. [1](https://www.w3.org/WAI/ARIA/apg/practices/keyboard-interface/)

## 404 & 500 pages

- Serve a branded 404 page with a true HTTP `404` status, plain explanation, link back to the homepage, and search/navigation recovery—never a blank SPA screen. [1](https://design-system.service.gov.uk/patterns/page-not-found-pages/), [2](https://www.nngroup.com/articles/improving-dreaded-404-error-message/)
- Catch unhandled runtime and server errors with a friendly 500 / error-boundary fallback offering a Retry button and support path, hiding raw stack traces from end users. [1](https://design-system.service.gov.uk/patterns/problem-with-the-service-pages/)
- Render a distinct 403 / no-permission state explaining why access is denied and offering a clear next step (request access, switch account, or go back). [1](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/403)

## Favicon, title & meta

- Set a unique, descriptive `<title>` per page (e.g., `"Invoice #1042 – AppName"`) and update `document.title` on client-side route transitions. [1](https://www.w3.org/WAI/WCAG22/Understanding/page-titled)
- Provide a favicon (`favicon.ico` + SVG/PNG), `apple-touch-icon`, Web App Manifest (`manifest.json`), and light/dark `<meta name="theme-color">` tags. [1](https://web.dev/articles/add-manifest)
- Include unique `<meta name="description">`, `<link rel="canonical">`, and Open Graph social preview tags (`og:title`, `og:description`, `og:image`) for shared links. [1](https://web.dev/learn/html/metadata), [2](https://developers.google.com/search/docs/appearance/snippet)
- Declare `<meta name="viewport" content="width=device-width, initial-scale=1">` without `user-scalable=no` or `maximum-scale=1` so users can pinch-zoom up to 200%+. [1](https://www.w3.org/WAI/WCAG22/Understanding/resize-text)

## Offline & slow network

- Show a loading indicator when waits exceed ~1 second, and show determinate progress, time estimate, or cancel controls when operations exceed ~10 seconds. [1](https://www.nngroup.com/articles/response-times-3-important-limits/)
- Detect connectivity loss (`online`/`offline` events and failed fetches) and display a clear non-blocking offline indicator plus a custom offline fallback page where supported. [1](https://developer.mozilla.org/en-US/docs/Web/API/Navigator/onLine), [2](https://web.dev/articles/offline-fallback-page)
- Handle network errors and timeouts cleanly with an explicit "Retry" button and preserved user input rather than hanging on an infinite spinner. [1](https://www.carbondesignsystem.com/building-blocks/core/patterns/loading)
- Clearly indicate offline/queued state for mutating actions (or disable unavailable actions with explanation) and roll back failed optimistic UI updates with an error notice. [1](https://web.dev/articles/offline-ux-design-guidelines)

## i18n basics

- Set `<html lang="...">` on every document (and `lang` on inline foreign-language phrases) so screen readers, spellcheck, and typography use the right language rules. [1](https://www.w3.org/International/questions/qa-html-language-declarations)
- Support right-to-left scripts with `<html dir="rtl">`, `dir="auto"` on user-supplied text, and CSS logical properties (`margin-inline-start`, `text-align: start`) instead of physical `left`/`right`. [1](https://www.w3.org/International/questions/qa-html-dir), [2](https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Logical_properties_and_values)
- Build flexible containers and buttons that accommodate 30–200%+ translated text expansion without clipping, overlap, or broken wrapping. [1](https://www.w3.org/International/articles/article-text-size)
- Never build sentences by concatenating translated fragments or hardcoding English singular/plural logic; use `Intl.PluralRules` / ICU message formatting for pluralization and variable ordering. [1](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Intl/PluralRules)
- Label language switchers using each language's own native name (e.g., "Bahasa Indonesia", "Español", "日本語") rather than country flags. [1](https://www.w3.org/International/questions/qa-navigation-select)
