# omarchy-beeper

Makes [Beeper](https://www.beeper.com) behave like an Omarchy app: it opens in about 10 ms, and its colours and font
follow `omarchy theme set` and `omarchy font set` live. New messages show as Omarchy notifications, and you can answer
them right there. Beeper itself is not modified. Unofficial.

<img src="preview.gif" width="960" alt="Beeper following Omarchy's theme, font and terminal font size, then a message answered from its notification">

*Assembled from captures of Beeper's window in six themes, and of the notifications on a staged desktop. People, chats and
messages are fictional.*

## Quick reply

<img src="quick-reply.png" width="1014" alt="A message as a notification, and the same one with the reply field open">

Super and the comma key opens the reply field, Enter sends. It is off until you switch on **Message notifications** and
allow it in Beeper; see [What quick reply can do](#what-quick-reply-can-do).

## Install

    omarchy plugin add https://github.com/davszp/omarchy-beeper --enable

Then click the notification, or the Beeper icon in the bar. It says what the setup adds, asks whether you want live theming, and changes
nothing until you press **Set up**. Needs Beeper itself (the package `beeper-bin`), and `jq`, `python`, `busctl`,
`hyprctl` and `uwsm-app`, which Omarchy has.

Everything is a switch: right-click the icon to turn off the theme colors, font, font size, live theming, unread dot or
message notifications, each on its own. With all theming off, Beeper looks the way it does without this plugin.

**A message you missed:** Super + Shift + Alt + comma brings back Omarchy's last notifications, Super + Ctrl + comma gives
them the keyboard. Pick one with Up and Down, and Enter opens its reply field. Switch off **Keep in notification history**
if you do not want messages kept there.

To do both with one press, for the notifications of every app, add this to `~/.config/hypr/bindings.lua`:

    o.rebind("SUPER + SHIFT + ALT + comma", "Choose from old notifications", "omarchy-shell notifications showHistory && omarchy-shell notifications keyboard")

## Uninstall

Right-click the icon and choose **Uninstall**, or run `omarchy plugin remove io.github.davszp.omarchy-beeper`. Both put every
file back as it was, and leave Beeper, your chats and accounts alone. Beeper restarts once.

`omarchy plugin remove` only deletes the plugin's own folder. A small systemd path unit notices that and does the rest;
it goes too. `omarchy plugin disable` only takes the icon off the bar: Beeper stays themed.

What the setup adds, all under your home folder:

| | |
|---|---|
| `~/.config/hypr/hyprland.lua` | one line, for the start at login and opening without an animation (`~/.config/hypr/beeper.lua`) |
| `~/.config/systemd/user/omarchy-beeper*` | applies the theme when it changes; cleans up after a removal |
| `~/.config/omarchy/themed`, `hooks/font-set.d` | the style template and the font hook |
| `~/.local/share/applications/beeper.desktop` | opens Beeper the fast way from the launcher |
| `~/.local/bin/omarchy-beeper` | the command behind all this |
| `~/.config/BeeperTexts` | `custom.css`, and `launch_app_minimized` in `config.json` |
| `~/.local/state/omarchy-beeper` | your originals, for the uninstall |

## How it works

- **Opening.** Closing Beeper only hides its window. `omarchy-beeper open` asks Beeper's tray icon over D-Bus to show it,
  instead of starting a second copy of the app to pass that message on.
- **Skin.** `themed/beeper.css.tpl` maps Beeper's colour variables to the theme. Omarchy renders it on each switch.
- **Font size.** Messages are set at the font size of Omarchy's default terminal (Alacritty, foot, Ghostty or Kitty). Beeper's
  own zoom (Ctrl +, Ctrl -, Ctrl 0) goes on top of that.
- **Font.** Omarchy's font is asked for by the exact names of its files, because a running app does not notice when
  Omarchy changes its font rule. Variable fonts have no such names: some of them show only after Beeper restarts.
- **Live.** A systemd path unit runs `omarchy-beeper sync` the moment the theme changes, and the `font-set` hook when the
  font does. It saves the CSS as Beeper's `custom.css` and
  puts it into the running app through Chromium's remote control, if you allowed that (see Security).

Live theming is a choice at setup, and off unless you say yes. It keeps one small helper running with Beeper. Without it,
Beeper is started without the remote control and picks up the theme when it starts.

- **Bar.** `BarWidget.qml` is a bar widget. A dot shows while messages are unread, read from the tooltip of Beeper's tray icon.
  Left click opens Beeper, right click opens its settings: theme colors, font, font size, live theming and the dot can
  each be switched off.
- **Message notifications and quick reply**, off until switched on. New messages show as Omarchy cards, and Super and the
  comma key opens a reply field in the card. `Service.qml` draws it; `bin/omarchy-beeper-reply` is the connection to Beeper.
  Muted, archived, low priority and snoozed chats stay quiet, and so does everything while you are in Beeper's window.
  In the field, Ctrl + O goes on in Beeper with what you typed, Tab and Shift + Tab go
  round the unread chats and Esc keeps a draft.
  The card shows the newest messages and how many there are; the field shows all since your last reply, up to 12 rows.
  Web addresses in it can be clicked. When you move the mouse away from the field, the keyboard goes back to your windows; move back
  onto it to go on.
  Opening the field marks what it shows as seen, as opening the chat in Beeper does.
  Switch off notifications in Beeper's own settings, or you get everything twice.
- **Send key and settings.** A reply sends with Beeper's own key, read from `SEND_MESSAGE` in
  Beeper's `config.json`, or with one you record there. The settings are kept in the widget's entry in `~/.config/omarchy/shell.json`.

`pkill -x beepertexts` crashes Beeper; `omarchy-beeper quit` stops only the main process, which exits cleanly.

## Security

- **Themes are not trusted.** CSS can send what is on screen to a server, and a downloaded theme can ship its own
  `beeper.css`. Only this project's template with plain colors filled in is accepted; anything else is refused.
- **Live theming turns on a remote control for Beeper,** locked to one helper. The next section explains it.
- **`--no-sandbox`** comes from the `beeper-bin` package's own launcher entry and is kept as it is.
- **Message notifications need access to Beeper.** See "What quick reply can do" below.
- Links are passed on to Beeper, flags are not. Nothing here runs as root, opens a port or downloads anything.

### What quick reply can do

Beeper offers other programs on your computer an interface, and asks you before it gives one access. That access reads
all your chats and sends messages. Beeper has no smaller one that would do.

- Nothing is connected until you allow it in Beeper's own window. Switching message notifications off, or uninstalling,
  gives the access back. If Beeper is closed at that moment, the key is only deleted here; Beeper's settings list it.
- The key is in `~/.local/state/omarchy-beeper/access-key`, which only your account can read. It only goes to a Beeper
  that runs under your account, on this computer.
- The helper asks for new messages and the chats they are in. It only sends what you type in the reply field,
  and marks messages as seen when you open that field. It
  writes no messages to a log.
- Omarchy keeps closed notifications, message text included, in `~/.local/state/omarchy/notifications` for up to 24 hours.
  Switch off **Keep in notification history** and new messages are not kept. Those already there, also after an uninstall,
  go when their 24 hours are over.
- Message text is shown as plain words: tags and links someone hides in it do nothing. Only a web address (`http`, `https`)
  that is written out can be clicked, so you see where it goes.
- What remains: a harmful program under your account could read the key, as it could read Beeper's own files, and could see
  the cards, as it can see every notification.

### What live theming means for you

**What it is.** Beeper only reads its colors when it starts, and has no way for another program to say "change them now".
It is built on Chromium, the engine of Chrome, which has a remote control for developers. With live theming, Beeper is
started with that remote control on (`--remote-debugging-pipe`), and new CSS is sent through it.

**Why it needs care.** The remote control is not limited to colors. Whoever holds it can do whatever you can do in Beeper:
read the chats, send messages as you, change settings. It has no password, and Beeper does not show that it is in use. So
what matters is who can reach it.

**How it is secured.** Only one small program can reach it, `bin/omarchy-beeper-live`. It starts Beeper, holds the
connection, and ends when Beeper does.

| | |
|---|---|
| Private sockets | The connection is a pair of unnamed sockets, not a network port or a file. Linux lets your programs open each other's *pipes* through `/proc`, but refuses that for sockets. |
| One holder | Only the helper has the controlling end. Beeper gets no copy, so programs it starts cannot inherit one. |
| Protected memory | The helper marks itself as not debuggable, so your other programs cannot read its memory or take the connection out of it. |
| No orders | The helper takes no commands. Others can only tell it "read the style file again". It sends that file as the text of a style element, never as code. |
| Checked styles | A theme cannot put its own CSS in that file, see above. |

**What it cannot stop.** A harmful program running under your account can still read Beeper's files (its local database is
not encrypted), change its style file or these scripts, or restart Beeper with a remote control of its own. It could do the
same without this project, to Beeper or any other app. Do not run software you do not trust under your account.

**What it relies on.** The Linux setting `kernel.yama.ptrace_scope` has to be 1 or higher, as it is on Arch and Omarchy. At
0, your programs may debug each other, and one could take over Beeper itself. `./install` warns about it. Check it with
`sysctl kernel.yama.ptrace_scope`; to set it, put `kernel.yama.ptrace_scope = 1` in `/etc/sysctl.d/10-ptrace.conf`.

**The price.** One small Python process runs as long as Beeper does. If it is killed, Beeper quits as well.

**Without it.** The remote control is never turned on and the helper does not run. Beeper still opens fast, and the bar icon
and unread dot work the same. A new theme, font or font size shows the next time Beeper starts.

**Check or change it.** `omarchy-beeper status` says whether it is on. Change it in the settings
(right-click the icon): Beeper restarts once, because a running Beeper keeps the remote control until it quits.

## From a terminal

In the plugin's folder, `~/.config/omarchy/plugins/io.github.davszp.omarchy-beeper`:

    ./install                 # the setup, asking about live theming in the terminal
    ./install --live-theming  # or --no-live-theming, without asking
    ./install --uninstall
    omarchy-beeper status

To work on it, link a clone there instead: `ln -s "$PWD" ~/.config/omarchy/plugins/io.github.davszp.omarchy-beeper`.

## Test

    mkdir -p /tmp/b/css
    bin/render-theme ~/.local/state/omarchy/current/theme /tmp/b/css/name.css
    test/plugin /tmp/b        # the bar widget, against a stand-in tray icon
    test/uninstall            # install and uninstall in throwaway homes, compared byte for byte
    test/panel /tmp/b         # its settings panel, in a headless sway
    test/run /tmp/b           # throwaway Beeper on a virtual screen, themes named in test/run
    test/live-off /tmp/b      # the same without live theming

The tests also need `xvfb-run`, `xdotool`, `sway`, `grim`, ImageMagick and `python-dbus`.

## License

MIT, see `LICENSE`. Not affiliated with Beeper or Omarchy.
