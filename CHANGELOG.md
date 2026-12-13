# Ttyrex changelog

Ttyrex originally forked from Ghostty at `6d9577708`. The entries below track
Ttyrex changes on `release/v1.7` since the Ghostty base `a5ed303d0`.

## Unreleased

### Terminal and scrollback

- Applications can move the cursor into retained primary-screen scrollback and
  edit earlier output. The viewport can scroll independently. Saved cursor
  positions are tracked through reflow and history eviction, and scrollback
  changes refresh search results. (`dd4dfeea3`)
- Cursor movement and erasing use screen rows, including soft-wrapped rows,
  in both the active screen and writable scrollback. Replacing erased text
  overwrites existing rows rather than inserting or removing continuations.
  This fixes .NET live build output erasing earlier warnings and leaving a
  trailing blank area. (`4b7bc80f8`)
- Output retains logical lines for reflow, selection, and search. Applications
  are responsible for recalculating their redraws after a resize. (`4b7bc80f8`)
- Shell prompts and input marked by shell integration use screen rows. Resizing
  clears stale wrapped prompt text so the shell can redraw cleanly. (`576d49cc9`)
- Writable scrollback is enabled by default. (`dd4dfeea3`)
- Fixed window resizing erasing the start of a Bash prompt while the shell
  was still drawing it or leaving fragments after a redraw at very narrow
  widths. (`e9ea63e4c`)
- Fixed rapid window resizing leaving extra blank rows above the Bash prompt
  after a command completes. (`6709fbb78`)

### macOS interface and defaults

- Added the `compact-tabs` title bar style, backed by native window tab
  groups. Tabs show a foreground command icon and name with the working
  directory. The title bar includes a divider, a Command Palette button, and a
  New Tab button. Tabs can be reordered, renamed, detached, or closed, with a
  close button appearing on hover. (`f624740fa`)
- The selected tab’s highlight slides to the next selection, including when
  closing the selected tab. Inactive tabs highlight on hover. Unfocused windows
  dim the tabs and terminal content. Clicking the title bar restores focus to
  the selected tab’s terminal. (`f624740fa`)
- The macOS defaults are the bundled Whitby Bay theme for both system
  appearances, Menlo at 13 pt, compact tabs, window state restoration set to
  `always`, and terminal padding of 10 pt horizontally and 8 pt vertically.
  (`f624740fa`)
- Scrollbar drags and precise trackpad gestures move the viewport by pixels and
  can stop partway through a row. New output animates upward when following the
  bottom. Pointer hit testing follows the rendered text. (`00408f905`)
- Dragging the compact title bar where macOS shows a resize cursor resizes the
  window. The rest of the title bar remains draggable. (`ddda142c5`)
- Added a native macOS Settings window for editing configuration, themes,
  and appearance. Compact tabs can now appear at the top, bottom, left, or
  right of the window with `macos-tab-bar-position`. (`3096b090e`)

### Branding and configuration

- Shell integration no longer overrides the cursor style by default, so shell
  prompts preserve `cursor-style`, which defaults to `block`. Set
  `shell-integration-features = cursor` to opt in to a bar cursor at the prompt.
  (`7ed244b5c`)
- Rebranded the app as Ttyrex with a dinosaur terminal icon and a `ttyrex`
  executable. The About dialog and README credit Ghostty. Launchers, shell
  completions, build artifacts, and package metadata use the Ttyrex name
  where applicable. (`8359a6ff9`)
- Ttyrex reads Ghostty’s existing macOS configuration at
  `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty`, with
  support for the legacy `config` file and the existing XDG configuration
  paths. (`8359a6ff9`)
- The macOS updater uses a separately configured feed for Ttyrex releases.
  (`8359a6ff9`)
- The macOS updater requires a signed feed and verifies updates before
  extraction. Release notes and commit comparisons link to
  `MagnusOpera/ttyrex` on GitHub. (`656567101`)

### Removed

- Removed Quick Terminal from macOS and GTK, including its menu entry,
  configuration options, keybinding action, CLI command, and macOS Shortcuts
  action. (`3fe8dd4cb`)

### Build

- Added an Apple Silicon build that produces `zig-out/Ttyrex.app` with a
  native XCFramework. (`c2ecd60cf`)
- `make` and `make build` now build in ReleaseFast mode by default on Apple
  Silicon Macs. Use `make FLAVOR=debug` for a debug build. (`a789ec54f`)
- Fixed a macOS build failure after Ghostty renamed the titlebar accessory
  property used by compact tabs. (`bc474b1a3`)
