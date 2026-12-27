# omarchy-beeper

Makes [Beeper](https://www.beeper.com) feel like part of Omarchy. Unofficial: not made by Beeper, and Beeper itself is not
modified.

- **Opens instantly**, in about 10 ms.
- **Follows your theme, font and font size**, live if you like.
- **Shows new messages as Omarchy notifications**, and lets you answer them right there.
- **Marks unread messages** with a dot in the bar.

<img src="preview.gif" width="960" alt="Beeper following Omarchy's theme, font and terminal font size, then a message answered from its notification">

*Assembled from captures of Beeper's window in six themes, and of the notifications on a staged desktop. People, chats and
messages are fictional.*

## Install

1. If you do not have Beeper yet: `omarchy pkg aur add beeper-bin`, then open it once and sign in.
2. Add the plugin:

       omarchy plugin add https://github.com/davszp/omarchy-beeper --enable

3. Click the notification that appears, or the Beeper icon in the bar. Choose whether you want live theming, and press
   **Set up**. Nothing changes before that. Beeper restarts once.
4. For quick reply, right-click the icon, switch on **Message notifications**, and allow it when Beeper asks. Then switch
   off notifications in Beeper's own settings, or you get everything twice.

Tested with Omarchy 4.6.3 and Beeper 4.3.462. Everything else it needs comes with Omarchy.

## Quick reply

<img src="quick-reply.png" width="1014" alt="A message as a notification, and the same one with the reply field open">

| Keys | |
|---|---|
| Super + , | open the reply field of the newest notification |
| Enter | send (or the send key you set in Beeper, or one of your own) |
| Tab, Shift + Tab | next and previous unread chat |
| Ctrl + O | go on in Beeper, with what you typed |
| Esc | close, and keep what you typed as a draft |
| Super + Shift + Alt + , | bring back old notifications |
| Super + Ctrl + , | choose one of the notifications on screen with the arrow keys, and Enter |

Move the mouse away from the field and the keyboard goes back to your windows. Move back onto it to go on typing.

To bring back old notifications and choose one with a single shortcut, add this to `~/.config/hypr/bindings.lua`. It
applies to the notifications of every app:

    o.rebind("SUPER + SHIFT + ALT + comma", "Choose from old notifications", "omarchy-shell notifications showHistory && omarchy-shell notifications keyboard")

**Good to know**

- It sends text only. For pictures, files and voice messages, Ctrl + O takes you to the chat in Beeper.
- Opening the field marks those messages as seen, as opening the chat in Beeper does.
- Muted, archived, low priority and snoozed chats stay quiet, and so does everything while you are in Beeper's window.
- The field shows all messages since your last reply, up to 12 rows. Web addresses in them can be clicked.
- Messages only arrive while Beeper runs. The setup starts it hidden when you log in.

## Settings

Right-click the icon. Each of these can be switched on its own:

| | |
|---|---|
| Theme colors, Font, Font size | with all three off, Beeper looks the way it does without this plugin |
| Live theming | off: a new theme or font shows when Beeper next starts |
| Unread dot | |
| Message notifications | the notifications and quick reply |
| Keep in notification history | off: closed messages cannot be brought back |
| Quick reply sends like Beeper | off: record a send key of your own |

## Update

    omarchy plugin update io.github.davszp.omarchy-beeper

Your settings stay. If the setup has changed, the icon asks for it again.

## Uninstall

Right-click the icon and choose **Uninstall**, or run `omarchy plugin remove io.github.davszp.omarchy-beeper`. Both put every
file back as it was, and leave Beeper, your chats and accounts alone. Beeper restarts once.

`omarchy plugin disable` only takes the icon off the bar: Beeper stays themed.

## Security

In short:

- **Quick reply** needs access to Beeper, which can read all your chats and send messages. It is off until you allow it in
  Beeper's own window. One small helper has that access, and only sends what you type.
- **Live theming** turns on a remote control in Beeper. It is off until you choose it, and locked to one small helper that
  only hands over colors and fonts.
- **Themes are not trusted.** CSS can send what is on screen to a server, and a downloaded theme can ship its own
  `beeper.css`. Only this project's template with plain colors filled in is accepted; anything else is refused.
- **`--no-sandbox`** comes from the `beeper-bin` package's own launcher entry and is kept as it is.
- Nothing here runs as root, opens a port or downloads anything. Links are passed on to Beeper, flags are not.

### Quick reply in detail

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

### Live theming in detail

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
| Checked styles | A theme cannot put its own CSS in that file, see [Security](#security). |

**What it cannot stop.** A harmful program running under your account can still read Beeper's files (its local database is
not encrypted), change its style file or these scripts, or restart Beeper with a remote control of its own. It could do the
same without this project, to Beeper or any other app. Do not run software you do not trust under your account.

**What it relies on.** The Linux setting `kernel.yama.ptrace_scope` has to be 1 or higher, as it is on Arch and Omarchy. At
0, your programs may debug each other, and one could take over Beeper itself. The setup warns about it. Check it with
`sysctl kernel.yama.ptrace_scope`; to set it, put `kernel.yama.ptrace_scope = 1` in `/etc/sysctl.d/10-ptrace.conf`.

**The price.** One small Python process runs as long as Beeper does. If it is killed, Beeper quits as well.

**Without it.** The remote control is never turned on and the helper does not run. Beeper still opens fast, and the bar icon
and unread dot work the same. A new theme, font or font size shows the next time Beeper starts.

**Check or change it.** `omarchy-beeper status` says whether it is on. Change it in the settings
(right-click the icon): Beeper restarts once, because a running Beeper keeps the remote control until it quits.

## How it works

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

- **Opening.** Closing Beeper only hides its window. `omarchy-beeper open` asks Beeper's tray icon over D-Bus to show it,
  instead of starting a second copy of the app to pass that message on.
- **Theme.** `themed/beeper.css.tpl` maps Beeper's color variables to the theme. Omarchy renders it on each switch.
- **Font size.** Messages are set at the font size of Omarchy's default terminal (Alacritty, foot, Ghostty or Kitty). Beeper's
  own zoom (Ctrl +, Ctrl -, Ctrl 0) goes on top of that.
- **Font.** Omarchy's font is asked for by the exact names of its files, because a running app does not notice when
  Omarchy changes its font rule. Variable fonts have no such names: some of them show only after Beeper restarts.
- **Live.** A systemd path unit runs `omarchy-beeper sync` the moment the theme changes, and the `font-set` hook when the
  font does. It saves the CSS as Beeper's `custom.css` and, with live theming, puts it into the running app.
- **Bar.** `BarWidget.qml` reads the unread count from the tooltip of Beeper's tray icon.
- **Quick reply.** `Service.qml` draws the field; `bin/omarchy-beeper-reply` is the connection to Beeper. The send key is
  `SEND_MESSAGE` in Beeper's `config.json`, unless you record one.
- **Settings** are kept in the widget's entry in `~/.config/omarchy/shell.json`.
- **Removal.** `omarchy plugin remove` only deletes the plugin's own folder. A small systemd path unit notices that and puts
  the rest back; it goes too.

`pkill -x beepertexts` crashes Beeper; `omarchy-beeper quit` stops only the main process, which exits cleanly.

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
    test/reply /tmp/b         # notifications and quick reply, against a stand-in for Beeper
    PART=history test/reply /tmp/b
    test/panel /tmp/b         # the settings panel
    test/plugin /tmp/b        # the unread dot
    test/welcome              # the notification that asks for the setup
    test/uninstall            # install and uninstall in throwaway homes, compared byte for byte
    test/update               # an update of an installed plugin
    test/run /tmp/b           # a throwaway Beeper on a virtual screen, themes named in test/run
    test/live-off /tmp/b      # the same without live theming
    test/font /tmp/b          # a font switch while Beeper runs

They run on virtual screens, apart from your desktop, and need `xvfb-run`, `xdotool`, `sway`, `grim`, ImageMagick and
`python-dbus`.

## License

MIT, see `LICENSE`. Not affiliated with Beeper or Omarchy.
