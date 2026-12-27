<p align="center">
  <img src="Branding/app-icon-source.png" alt="NeoShuttle App Icon" width="148">
</p>

<h1 align="center">NeoShuttle</h1>

<p align="center"><strong>Open your servers and everyday commands from the menu bar in one click.</strong></p>

<p align="center">
  A native rewrite of <a href="https://github.com/fitztrev/shuttle">Shuttle</a> that keeps using <code>~/.shuttle.json</code>,<br>
  works with Ghostty, Seedmux, Warp, kitty, WezTerm and more, and adds a settings window.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-1E1E1E?style=flat-square&logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.0">
  <img src="https://img.shields.io/github/v/release/shaun17/NeoShuttle?style=flat-square&color=007AFF" alt="Latest release">
  <img src="https://img.shields.io/badge/license-MIT-34C759?style=flat-square" alt="MIT License">
</p>

<p align="center">
  <a href="README.md">简体中文</a> · <strong>English</strong> · <a href="README.ja.md">日本語</a> · <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <a href="https://github.com/shaun17/NeoShuttle/releases/latest">Download</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#configuration-reference">Configuration</a> ·
  <a href="#building-from-source">Building from source</a>
</p>

## What is NeoShuttle?

NeoShuttle is a macOS menu bar app. Put your usual SSH logins, scripts and commands in its configuration, and they appear in a menu, organized into groups. Click one and it runs in the terminal you chose, in a new window, a new tab or a split pane.

It is a native rewrite of [fitztrev/shuttle](https://github.com/fitztrev/shuttle), which hasn't been updated in years, is Intel-only, and supports only Terminal and iTerm. NeoShuttle reads the original configuration file as it is, so you can switch without changing anything.

<p align="center">
  <img src="Branding/screenshot-settings.en.png" alt="NeoShuttle settings window" width="720">
</p>

## Features

- **Compatible with Shuttle's configuration**: reads `~/.shuttle.json` directly. Groups, `[aaa]` sort prefixes, `[---]` separators, `~/.shuttle.path` and `~/.shuttle-alt.json` all behave as they do in the original.
- **Eight built-in terminals**: Terminal, iTerm, Ghostty, Seedmux, Warp, kitty, WezTerm and Alacritty. Others can be added with a launch template or simulated keystrokes.
- **Per-item opening behavior**: each item can have its own terminal, and open in a new window, a new tab, the current window or a split pane.
- **Drag to reorder**: drag items, groups and SSH hosts in the settings window to change the menu order or move them to another group, or keep the menu sorted by name.
- **Values filled in at run time**: write `{input:service}` in a command and NeoShuttle asks for it when you choose the item, so one item can cover many services.
- **Settings window**: manage items and groups in a tree, edit them in a form, and use **Test Run** to try changes before saving. Fields the window doesn't recognize are kept when you save.
- **SSH hosts**: add the hosts in `~/.ssh/config` to the menu, view their connection details, and hide the ones you don't need.
- **Native on Apple Silicon**: a universal binary, with no need for Rosetta.
- **In-app updates**: checks for a new version once a day, or whenever you choose **Check for Updates…** from the menu. Automatic checks can be turned off in settings.
- **Lives in the menu bar**: a permanent Dock icon is optional.

## Installation

1. Download the latest `NeoShuttle-<version>.dmg` from [Releases](https://github.com/shaun17/NeoShuttle/releases/latest).
2. Open the DMG and drag NeoShuttle to Applications.
3. Launch NeoShuttle. A rocket icon appears in the menu bar.

Released DMGs are signed with a Developer ID and notarized by Apple. macOS 14 or later is required.

The interface is available in English, Simplified Chinese, Traditional Chinese, Japanese, and French, follows your macOS language preferences, and falls back to English when none of your preferred languages is supported. To choose a language just for NeoShuttle, go to System Settings › General › Language & Region › Applications, then relaunch the app.

## Quick start

1. Click the rocket icon in the menu bar. If `~/.shuttle.json` doesn't exist, NeoShuttle creates a sample. An existing file is never touched.
2. Choose **Settings…** (⌘,). Under **Menu Items**, click **+** at the bottom left to add an item, then enter a name and a command such as `ssh user@example.com`.
3. Under **General**, choose the default terminal and where to open commands, then click **Save**.
4. Go back to the menu and click the item. The command runs in your terminal.

macOS asks for permission the first time NeoShuttle controls a terminal. See [Permissions](#permissions).

## Settings window

Settings has three pages. Changes to the configuration are written to the file only when you click **Save** (⌘S); **Discard Changes** reverts them. The options under **System** take effect immediately.

| Page | What it does |
|---|---|
| Menu Items | A tree in the same order as the menu. Drag to reorder items or move them to another group. The menu is sorted by name with groups first until you first drag something, which switches it to manual order; the sort button at the bottom left switches back. Edit the name, command, terminal, location, theme, window title, group, sort key and separator. Right-click to run, duplicate, move or delete. Hosts from `~/.ssh/config` are shown read-only. |
| General | Default terminal, location and theme; configuration file and editor; the SSH host switch, list and ignore rules; launch at login, Dock icon and automatic updates. |
| Custom Terminals | Create and test custom terminals. Renaming one also updates the items that use it. |

Your file is protected when saving:

- Before the first save after opening the window, the original file is backed up to `~/.shuttle.json.bak`.
- If the file was changed elsewhere, NeoShuttle asks before overwriting it.
- If the file can't be parsed, editing is disabled so that the original isn't overwritten.
- Saving reformats the file. JSON5 `//` comments are not kept.

## Configuration reference

The configuration file is `~/.shuttle.json` by default. It is read again every time you open the menu, so edits don't need a relaunch. If something is wrong with it, a ⚠️ message appears at the top of the menu.

```json
{
  "terminal": "Ghostty",
  "open_in": "tab",
  "default_theme": "",
  "editor": "default",
  "show_ssh_config_hosts": true,
  "hosts": [
    {
      "Work": [
        { "name": "db-primary", "cmd": "ssh db-primary" },
        { "name": "staging", "cmd": "ssh staging", "inTerminal": "split" }
      ]
    },
    { "name": "api-prod", "cmd": "ssh deploy@api.example.com", "terminal": "iTerm", "inTerminal": "new" },
    { "name": "Docs", "cmd": "https://github.com/shaun17/NeoShuttle" }
  ]
}
```

| Key | Value | Description |
|---|---|---|
| `terminal` | Terminal name | The default terminal: a built-in one (case and the `.app` suffix don't matter) or a name from `custom_terminals`. |
| `open_in` | `tab` / `new` | Where commands open by default. |
| `menu_order` | `name` / `manual` | Menu order. `name` (the default) sorts by name with groups first; `manual` follows the order in `hosts`, with any `~/.ssh/config` hosts you haven’t dragged last. |
| `default_theme` | Profile name | Default appearance. Applies only to Terminal profiles and iTerm profiles. |
| `editor` | `default` / app name / command | What **Edit…** opens the configuration file with. `default` uses the system default app, an app name such as `Zed` or `Cursor` uses that app, and `vi` or `nano` opens in the terminal. |
| `show_ssh_config_hosts` | `true` / `false` | Whether to add the hosts in `~/.ssh/config`. |
| `ssh_config_ignore_hosts` | Array of strings | Hosts to hide (exact match). |
| `ssh_config_ignore_keywords` | Array of strings | Hides hosts whose names contain any of these words. |
| `custom_terminals` | Object | See [Custom terminals](#custom-terminals). |
| `hosts` | Array | The menu contents. `{ "Group name": [...] }` is a group, and groups can be nested. |

Item fields:

| Key | Description |
|---|---|
| `name` | The name shown in the menu. An `[abc]` prefix controls sorting by name and isn't displayed; `[---]` adds a separator after the item. |
| `cmd` | The command to run. A link such as `https://…` is opened directly. It can contain [values to fill in](#values-to-fill-in). |
| `terminal` | The terminal for this item, overriding the default. |
| `inTerminal` | `new` / `tab` / `current` / `split`, for this item only. |
| `theme` / `title` | Appearance and window title. |

An item's `terminal` and `inTerminal` take priority over the defaults. When some items have their own location, the **General** page says so and can switch them all back to the default.

### Values to fill in

Write `{input:label}` in `cmd`, and choosing the item first opens a panel that asks for the value and previews the command that will run. `{input:label=default}` fills in a default:

```json
{ "name": "Logs", "cmd": "tail -n {input:lines=200} -f /var/log/{input:service}.log" }
```

- A label used more than once is asked for once, and its value goes everywhere it appears. Every value is required.
- Values are passed literally: they are quoted when they contain spaces or special characters, and placeholders inside quotes work too. Put wildcards and pipes in the command itself.
- When `cmd` is a link, values are URL-encoded.

### SSH hosts

With `show_ssh_config_hosts` on, every `Host` in `~/.ssh/config`, including files brought in with `Include`, becomes an item that runs `ssh <Host>`. Wildcard rules such as `Host *` and names starting with `.` are skipped. A `/` in a name creates a submenu. To change only the name shown in the menu, add this line below `Host`:

```
Host db1
    HostName 10.0.0.12
    # shuttle.name Work/Database
```

SSH hosts can be dragged in the settings window too. `~/.ssh/config` isn’t modified; the place is kept in `hosts` as a reference:

```json
{ "name": "db1", "cmd": "ssh db1", "ssh_host": "db1" }
```

`ssh_host` is the `Host` name. The displayed name and the connection still come from `~/.ssh/config`, and the reference isn’t shown once the host is hidden or removed there.

## Supported terminals

| Terminal | Method | New window | New tab | Current window | Split pane |
|---|---|---|---|---|---|
| Terminal | AppleScript | ✓ | ✓ ¹ | ✓ | Same as new tab |
| iTerm | AppleScript | ✓ | ✓ | ✓ | ✓ |
| Ghostty 1.3+ | AppleScript | ✓ | ✓ | ✓ | ✓ |
| Seedmux | Local control interface | New tab | ✓ ¹ | ✓ | ✓ |
| Warp | Launch Configuration | ✓ | New window | New window | New window |
| kitty | `kitty @` remote control ² | ✓ | ✓ | ✓ | ✓ |
| WezTerm | `wezterm cli` | ✓ | ✓ | ✓ | ✓ |
| Alacritty | `alacritty msg` | ✓ | New window | New window | New window |

¹ Works by simulating ⌘T, which needs the Accessibility permission. Without it, Terminal falls back to a new window and Seedmux to a split pane.<br>
² Requires `allow_remote_control` and `listen_on` in `kitty.conf`. Otherwise every command opens a new window.

kitty, WezTerm and Alacritty run the command in a login shell and stay in the shell afterwards, just as if you had typed it in the terminal.

### Custom terminals

Define a terminal that isn't built in under `custom_terminals`, then refer to it in `terminal` like any other:

```json
"custom_terminals": {
  "Rio":   { "launch": "open -na Rio --args -e /bin/zsh -lic {cmd}" },
  "Hyper": { "app": "Hyper", "keystroke": true, "delay": 1.0 }
}
```

- **`launch`**: a launch command, run in a login shell. `{cmd}` and `{title}` are replaced with arguments that are already quoted, so don't quote them again in the template.
- **`keystroke`**: for terminals with no interface at all. NeoShuttle brings `app` to the front, presses ⌘N or ⌘T, waits `delay` seconds, then types the command and presses Return. This needs the Accessibility permission. If focus moves elsewhere during the wait, the command isn't sent.

A custom terminal with the same name as a built-in one takes priority.

## Permissions

| Permission | When it's needed | Where to allow it |
|---|---|---|
| Automation | Running commands in Terminal, iTerm and Ghostty | System Settings › Privacy & Security › Automation |
| Accessibility | New tabs in Terminal and Seedmux, and custom terminals that use simulated keystrokes | System Settings › Privacy & Security › Accessibility |

NeoShuttle contacts GitHub only to check for and download updates; automatic checks can be turned off under **General**. Seedmux is controlled through an interface on your own Mac. The app collects no data.

## Building from source

You need Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). The Xcode project is generated from `project.yml` and isn't kept in the repository.

```sh
git clone https://github.com/shaun17/NeoShuttle.git
cd NeoShuttle
xcodegen generate
open NeoShuttle.xcodeproj
```

### Signing

Builds are ad-hoc signed by default, so you can build and run without a developer account. An ad-hoc signature changes with every build, though, so macOS keeps asking for the Automation and Accessibility permissions again. Using your own certificate avoids this:

```sh
cp Config/Signing.local.xcconfig.example Config/Signing.local.xcconfig
# Fill in your Team ID and bundle ID prefix. This file is never committed.
```

### Tests

```sh
xcodebuild -project NeoShuttle.xcodeproj -scheme NeoShuttle test
```

After generating the project, run `Scripts/test_localization_fallback.sh` to verify language selection and fallback without launching the app.

`NeoShuttleCore` holds all the pure logic (reading and writing the configuration, ssh_config, escaping and templates, prompt detection) and is covered by unit tests. `NeoShuttle` is the menu bar app, the settings window and the terminal launchers.

### Building a DMG

```sh
Scripts/build_dmg.sh
```

This creates `NeoShuttle-<version>-development.dmg` and its `.sha256` in `dist/`, for installing on your own Macs. To distribute the app to others, you need a Developer ID certificate and a `notarytool` keychain profile:

```sh
RELEASE_MODE=developer-id NOTARY_KEYCHAIN_PROFILE=<profile> Scripts/build_dmg.sh
```

The script signs the app, submits it to Apple for notarization and staples the ticket. It stops if any step fails.

### In-app updates

In-app updates use [Sparkle](https://sparkle-project.org). A release build also creates a signed update feed, `dist/appcast.xml`. Upload it to the GitHub release together with the DMG every time, or installed copies won't be able to check for updates. Each release must also increase `CURRENT_PROJECT_VERSION` in `project.yml`, which Sparkle uses to tell which version is newer.

The private signing key is in the publisher's login keychain, and the matching public key is `SUPublicEDKey` in `project.yml`. Debug builds don't check for updates.

### Icons

The app icon and menu bar icon are generated from the source images in `Branding/`:

```sh
python3 Scripts/make-app-icon.py         # needs Pillow and numpy
python3 Scripts/make-menu-bar-icon.py    # needs Pillow
```

## Current limitations

- Ghostty, Seedmux and some other terminals can't switch appearance by name, so `theme` works only with Terminal and iTerm. Settings hides the theme when another terminal is used.
- Seedmux has no public external interface. NeoShuttle uses the local control interface it provides for agent collaboration, so this part may need changes after a Seedmux update.
- Warp can run commands only through a Launch Configuration, so it always opens a new window.
- Saving from the settings window reformats the configuration file and doesn't keep JSON5 comments.

## Acknowledgements

The idea and the configuration format come from Trevor Fitzgerald's [Shuttle](https://github.com/fitztrev/shuttle). The English and French localizations were contributed by [@leto1210](https://github.com/leto1210).

## License

[MIT](LICENSE)
