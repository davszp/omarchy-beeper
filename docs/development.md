# How it works

## What setup installs

Everything is under your home directory:

| Path | Purpose |
|---|---|
| `~/.config/hypr/hyprland.lua` | one line that loads `~/.config/hypr/beeper.lua`: start at login, open without an animation |
| `~/.config/systemd/user/omarchy-beeper*` | applies the theme when it changes; cleans up after a removal |
| `~/.config/omarchy/themed`, `hooks/font-set.d` | the style template and the font hook |
| `~/.local/share/applications/beeper.desktop` | opens Beeper the fast way from the launcher |
| `~/.local/bin/omarchy-beeper` | the command behind all this |
| `~/.config/BeeperTexts` | `custom.css`, and `launch_app_minimized` in `config.json` |
| `~/.local/state/omarchy-beeper` | backups of your original files, install state and the quick reply access token |

## The parts

- **Opening.** Closing Beeper only hides its window. `omarchy-beeper open` asks Beeper's tray icon over D-Bus to show it,
  instead of starting a second copy of the app to pass that message on.
- **Theme.** `themed/beeper.css.tpl` maps Beeper's color variables to the theme. Omarchy renders it on each switch.
- **Font size.** Messages use the font size of Omarchy's default terminal (Alacritty, foot, Ghostty or Kitty). Beeper's
  own zoom (Ctrl +, Ctrl -, Ctrl 0) is applied on top of that.
- **Font.** The CSS refers to Omarchy's font by its PostScript names, because a running app does not notice when Omarchy
  changes the fontconfig rule. Variable fonts have no such name per weight, so some only apply after Beeper restarts.
- **Live theming.** A systemd path unit runs `omarchy-beeper sync` when the theme changes, and the `font-set` hook does when
  the font changes. It saves the CSS as Beeper's `custom.css` and, with live theming, injects it into the running app.
- **Bar.** `BarWidget.qml` reads the unread count from the tooltip of Beeper's tray icon.
- **Quick reply.** `Service.qml` draws the reply field; `bin/omarchy-beeper-reply` connects to Beeper. The send key is
  `SEND_MESSAGE` in Beeper's `config.json`, unless you set a custom one. The field shows all messages since your last reply,
  up to 12 lines.
- **Settings** are stored in the widget's entry in `~/.config/omarchy/shell.json`.
- **Removal.** `omarchy plugin remove` only deletes the plugin's own folder. A small systemd path unit notices that, restores
  the rest and removes itself.

`pkill -x beepertexts` crashes Beeper; `omarchy-beeper quit` stops only the main process, which exits cleanly.

## Terminal commands

```bash
omarchy-beeper status     # what is running, and whether live theming is active
omarchy-beeper restart
```

Setup can also run from the plugin's folder, `~/.config/omarchy/plugins/io.github.davszp.omarchy-beeper`:

```bash
./install                 # run setup, prompting for live theming in the terminal
./install --live-theming  # or --no-live-theming, without prompting
./install --uninstall
```

## Development

Link a clone in place of the installed plugin:

```bash
ln -s "$PWD" ~/.config/omarchy/plugins/io.github.davszp.omarchy-beeper
```

Run the tests:

```bash
mkdir -p /tmp/b/css
bin/render-theme ~/.local/state/omarchy/current/theme /tmp/b/css/name.css
test/reply /tmp/b         # notifications and quick reply, against a stand-in for Beeper
PART=history test/reply /tmp/b
test/peer                 # who the access token goes to, and how it is saved
test/panel /tmp/b         # the settings panel
test/plugin /tmp/b        # the unread dot
test/welcome              # the notification that prompts you to finish setup
test/uninstall            # install and uninstall in throwaway homes, compared byte for byte
test/update               # an update of an installed plugin
test/run /tmp/b           # a throwaway Beeper on a virtual screen, themes named in test/run
test/live-off /tmp/b      # the same without live theming
test/font /tmp/b          # a font switch while Beeper runs
```

They run on virtual screens, apart from your desktop, and need `xvfb-run`, `xdotool`, `sway`, `grim`, ImageMagick and
`python-dbus`.
