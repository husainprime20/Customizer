# Native recovery-shell UI refresh

This document records the native QML recovery frontend. The production workspace
is the HTML/CSS/JavaScript UI hosted in Qt WebEngine inside the same Qt Quick
application; both frontends retain the existing C++ engines and Auth0 gate. This
is not a system-browser or localhost-server migration. The product name remains
**BSI Customizer**.

## Applied

- Slate surfaces, restrained borders, a sea-glass default accent, and coordinated warm-stone light-mode colors.
- A quieter title bar with current-page breadcrumbs, grouped sidebar navigation, and the existing window controls.
- A scrollable overview with a hero, toolkit shortcuts, real installation/resource/workspace counts, installation selection, and editable target paths.
- Shared flat cards, buttons, navigation items, toggles, and notifications across the existing editors.
- Restyled sign-in surfaces while retaining backend authorization guards, saved-session resume, and callback validation.
- A collapsed-by-default activity log that automatically expands on errors.
- Keyboard focus/activation for shared action buttons and sidebar entries.

The existing twelve page indices and backend connections remain intact. No sample installations, fabricated verification results, or prototype simulation actions were copied into production. Resource scanning remains explicitly initiated by the Scan Resources button. Backup/recovery, busy-state modal protection, the authorization gate, updater, and cache-purge confirmation remain in place.

## Preferences

The default accent for new settings profiles is sea-glass teal (`#4FA393`). Former built-in defaults are migrated to the new palette; user-selected custom accents are preserved. The accent remains editable in **Appearance**. Light mode uses warm stone surfaces rather than stark white.

## Verification

The QML metadata check now lints **all production QML files**, including all screens and shared components:

```sh
python tests/workspace_qml_lint_test.py
```

It requires the PySide6 6.8 toolchain and passes with Qt 6.8.3. Existing C++ self-tests were extended to check the twelve-page stack, sidebar, and dashboard-to-Resources navigation. The native UI test still checks live dark/light theme binding updates.

A Windows build and full native self-test run are still required before distributing an EXE. Local GUI execution in the sandbox is blocked by the missing system `libGL.so.1`; metadata lint is not runtime or rendering verification. The browser prototype remains a separate visual reference and does not display the running desktop application.
