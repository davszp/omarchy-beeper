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
  puts it into the running app through Chromium's remote control, if you allowed that (see Security).

Nothing stays running apart from Beeper. Live theming is a choice at install, and off unless you say yes. Without it,
Beeper is started without the remote control and picks up the theme when it starts.

- **Bar.** `plugin/` is a bar widget. A dot shows while messages are unread, read from the tooltip of Beeper's tray icon.
  Left click opens Beeper, right click opens its settings: theme colors, font, font size and the dot can each be
  switched off. They are kept in the widget's entry in `~/.config/omarchy/shell.json`.

`pkill -x beepertexts` crashes Beeper; `beeper-omarchy quit` stops only the main process, which exits cleanly.

## Security

- **Themes are not trusted.** CSS can send what is on screen to a server, and a downloaded theme can ship its own
  `beeper.css`. Only this project's template with plain colors filled in is accepted; anything else is refused.
- **Live theming turns on a remote control for Beeper.** Read the next section before you say yes to it.
- **`--no-sandbox`** comes from the `beeper-bin` package's own launcher entry and is kept as it is.
- Links are passed on to Beeper, flags are not. Nothing here runs as root, opens a port or downloads anything.

### What live theming means for you

**What it is.** Beeper only reads its colors when it starts, and has no way for another program to say "change them now".
It is built on Chromium, the engine of Chrome, which has a remote control for developers. With live theming, Beeper is
started with that remote control on (`--remote-debugging-pipe`). When your theme, font or font size changes,
`beeper-omarchy sync` uses it to put the new CSS into Beeper's windows, and disconnects.

**What it allows.** It is not limited to colors. This project only sends CSS, but any program that uses the remote control
can do whatever you can do in Beeper: read the chats, send messages as you, change settings. It asks for no password,
Beeper does not show that it is in use, and it is on for as long as Beeper runs.

**Who can use it.**

| | |
|---|---|
| Programs running under your account | **Yes**: apps, scripts, packages you installed, coding agents |
| Sandboxed apps that cannot see your other programs, such as most Flatpaks | No |
| Websites you visit | No |
| Other computers, on your network or the internet | No, it is not a network port |
| Other users of the same machine | No, except root |

**How much risk it adds.** A harmful program under your account is already a serious problem: it can read Beeper's files,
and Beeper's local database is not encrypted. The remote control gives it an easy way to also act as you in the running
app. If you often run software you do not fully trust under your account, choose No.

**Without it.** The remote control is never turned on. Beeper still opens fast, and the bar icon and unread dot work the
same. A new theme, font or font size shows the next time Beeper starts.

**Check or change it.** `beeper-omarchy status` says whether it is on. Run `./install` again to change your answer, then
quit Beeper and open it again: a running Beeper keeps the remote control until it quits.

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
