# Ttyrex changelog

## v1.8 (unreleased)

This record covers the Ttyrex changes on `release/v1.8` relative to Ghostty
`upstream/main` at `a5ed303d0`. It includes features carried over from v1.7.
Each commit ID refers to the change on this branch.

### Terminal and scrollback

#### Features

- **Writable scrollback** is enabled by default on the primary screen.
  Applications can move the cursor above the active screen and update earlier
  output while you read another part of the buffer. Movement and erasure
  address individual screen rows, including soft wraps. Saved positions follow
  the text through reflow and return home if the saved row is evicted. Search
  results refresh when history changes. (`6a1eac62d`)

#### Fixes

- Resizing while Bash is still drawing a prompt preserves the
  prefix already on screen. (`0f2008dec`)
- When the cursor is above the end of a wrapped prompt, resizing clears the
  old suffix below the cursor so it cannot appear under the new prompt.
  (`b3aed063d`)
- Rapidly narrowing and widening a window no longer leaves prompt fragments
  or extra blank rows in scrollback. Blank lines printed by the command are
  preserved. (`2c7e3bb0f`)
- Resizing during a Terrabuild progress update no longer joins repeated task
  fragments into a single long line. Wrapped tasks keep their position even
  when a resize interrupts a label. (`6aab90d21`)

### macOS interface and defaults

#### Features

- **Compact tabs** use native window groups and show each foreground command,
  its icon and its working directory. Reorder, rename, detach or close tabs
  from the strip. The title bar includes Command Palette and New Tab buttons,
  animates selection and preserves window resizing at the edges. Set
  `macos-titlebar-style = compact-tabs` to select this style. (`b07e35444`)
- **Tab placement** supports `top`, `bottom`, `left` and `right` through
  `macos-tab-bar-position`. The default is `top`. (`b328acd08`)
- **Pixel scrolling** lets precise trackpad gestures and scrollbar drags stop
  partway through a row. New output scrolls smoothly when following the bottom.
  Pointer hit testing follows the rendered text. (`b2630f4f6`)
- **Native Settings** lets you edit configuration, customize themes, change
  the interface and check for updates. Apply changes or revert pending edits
  from the Settings window. (`89517316a`)

#### Defaults

- New windows use compact tabs by default. (`b07e35444`)
- Both appearances use the bundled Whitby Bay theme. The default font is
  Menlo at 13 pt, horizontal padding is 10 pt, vertical padding is 8 pt and
  `window-save-state` defaults to `always`. (`1f6bb823a`)

### Branding and configuration

#### Features

- **Ttyrex identity** includes a dinosaur icon, a separate macOS bundle ID
  and the `ttyrex` executable. Launchers, shell completions and packages use
  the Ttyrex name. The About dialog and README credit Ghostty. (`71dd30336`)
- **Signed updates** use a separately configured Ttyrex feed. The macOS
  updater verifies downloads before extraction and links release notes and
  comparisons to `MagnusOpera/ttyrex` on GitHub. (`c5614d257`)

#### Compatibility and defaults

- Ttyrex reads the existing Ghostty configuration at
  `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty`
  on macOS. The legacy `config` file and XDG paths still work. (`6b5591efa`)
- Shell integration preserves the configured cursor style at prompts by
  default. Enable `shell-integration-features = cursor` to switch to a bar
  cursor at the prompt. (`4f9c94cd3`)

#### Fixes

- Saving and reloading a theme whose name contains a comma now preserves
  the full name for both light and dark appearances. (`0c18ffc5b`)

### Removed

- Removed Quick Terminal on macOS and GTK, including its configuration,
  menu entry, keybinding action, CLI command and Shortcuts action. (`1a7c2038c`)

### Build

#### Features

- **Apple Silicon builds** produce `zig-out/Ttyrex.app` with a native
  XCFramework. Run `make` or `make build` for ReleaseFast, or
  `make FLAVOR=debug` for a debug build. Set `VERSION` to override the
  version inferred from a release tag on the current commit. (`696bdd09b`)
