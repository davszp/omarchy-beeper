# beeper-omarchy

Makes [Beeper](https://www.beeper.com) behave like an Omarchy app: it opens in about 10 ms, and its colours and font
follow `omarchy theme set` and `omarchy font set` live. Beeper itself is not modified. Unofficial.

## How it works

- **Opening.** Closing Beeper only hides its window. `beeper-omarchy open` asks Beeper's tray icon over D-Bus to show it,
  instead of starting a second copy of the app to pass that message on.
- **Skin.** `themed/beeper.css.tpl` maps Beeper's colour variables to the theme. Omarchy renders it on each switch.
- **Font size.** Messages are set at the font size of Omarchy's default terminal (Alacritty, foot, Ghostty or Kitty). Beeper's
  own zoom (Ctrl +, Ctrl -, Ctrl 0) goes on top of that.
- **Live.** A systemd path unit runs `beeper-omarchy sync` the moment the theme changes, and the `font-set` hook when the
  font does. It saves the CSS as Beeper's `custom.css` and
  puts it into the running app over Chromium's debugging pipe. That is not a network port. Any program running as you
  could use it, as it could already read Beeper's files.

Nothing stays running apart from Beeper. Live theming is a choice at install, and off unless you say yes. Without it,
Beeper is started without the pipe and picks up the theme when it starts.

- **Bar.** `plugin/` is a bar widget. A dot shows while messages are unread, read from the tooltip of Beeper's tray icon.
  Left click opens Beeper, right click opens its settings: theme colors, font, font size and the dot can each be
  switched off. They are kept in the widget's entry in `~/.config/omarchy/shell.json`.

`pkill -x beepertexts` crashes Beeper; `beeper-omarchy quit` stops only the main process, which exits cleanly.

## Security

- **Themes are not trusted.** CSS can send what is on screen to a server, and a downloaded theme can ship its own
  `beeper.css`. Only this project's template with plain colors filled in is accepted; anything else is refused.
- **The debugging pipe**, only there with live theming, gives full control of Beeper to any program running as you that is not sandboxed. No other user
  and nothing on the network can reach it. Such a program can already read Beeper's files, but the pipe makes a running
  Beeper easier to control, for instance to send messages.
- **`--no-sandbox`** comes from the `beeper-bin` package's own launcher entry and is kept as it is.
- Links are passed on to Beeper, flags are not. Nothing here runs as root, opens a port or downloads anything.

## Use

    ./install                 # asks about live theming; run it again to change your mind
    ./install --live-theming  # or --no-live-theming, without asking
    ./install --uninstall
    beeper-omarchy status

## Test

    mkdir -p /tmp/b/css
    test/render ~/.local/state/omarchy/current/theme /tmp/b/css/name.css
    test/plugin /tmp/b        # the bar widget, against a stand-in tray icon
    test/panel /tmp/b         # its settings panel, in a headless sway
    test/run /tmp/b           # throwaway Beeper on a virtual screen, themes named in test/run
    test/live-off /tmp/b      # the same without live theming

Needs `jq`, `busctl`, `hyprctl`, `uwsm-app`; the tests also need `xvfb-run`, `xdotool`, `sway`, `grim`, ImageMagick and `python-dbus`.
