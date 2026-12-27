# omarchy-beeper

Makes [Beeper](https://www.beeper.com) feel like part of Omarchy.

- **Window opens instantly**, in about 10 ms (instead of 300 ms for stock Beeper on Wayland)
- **Follows your theme, font and font size**, live if you like.
- **Shows new messages as Omarchy notifications**, with optional quick reply.
- **Native icon in the Omarchy bar**, with a dot for unread messages.

<img src="preview.gif" width="960" alt="Beeper following Omarchy's theme, font and terminal font size, then a message answered from its notification">

*Unofficial: not made by Beeper, and Beeper itself is not modified. The people and messages shown are fictional.*

## Install

**1. Add the plugin**

```bash
omarchy plugin add https://github.com/davszp/omarchy-beeper --enable
```

**2. Set it up:** click the Beeper icon in the bar, choose whether you want live theming, and press **Set up**. Beeper
restarts once.

That's it. Your files stay as they are until you press **Set up**.

<details>
<summary><b>You don't have Beeper yet?</b></summary>

Install it first, then open it once and sign in:

```bash
omarchy pkg aur add beeper-bin
```

</details>

Tested with Omarchy 4.6.3 and Beeper 4.3.462. Beeper is the only dependency; the rest (Python, jq) comes with Omarchy.

## Quick reply

<img src="quick-reply.png" width="1014" alt="A message as a notification, and the same one with the reply field open">

**Turn it on:**

1. Right-click the Beeper icon and turn on **Message notifications**.
2. Approve the request in Beeper's window.
3. Turn off notifications in Beeper's own settings to avoid duplicates.

**Shortcuts:**

| Keys | Action |
|---|---|
| Super + , | reply to the newest notification |
| Enter | send (or the send key you set) |
| Tab, Shift + Tab | next, previous unread chat |
| Ctrl + O | open the chat in Beeper with your draft |
| Esc | close and keep your draft |
| Super + Shift + Alt + , | open notification history |
| Super + Ctrl + , | select a notification with the arrow keys and Enter |

**Good to know:**

- Quick reply is text only. For pictures, files and voice messages, press Ctrl + O.
- Opening the reply field marks those messages as read.
- Muted, archived, low priority and snoozed chats do not notify you. Nothing does while Beeper's window is focused.
- Messages only arrive while Beeper is running. Setup makes it start hidden at login.
- Moving the mouse away from the field returns keyboard focus to your windows. Move back over it to resume typing.

<details>
<summary>Open the history and select a notification with one shortcut</summary>

Add this to `~/.config/hypr/bindings.lua`. It applies to the notifications of every app:

```lua
o.rebind("SUPER + SHIFT + ALT + comma", "Choose from notification history", "omarchy-shell notifications showHistory && omarchy-shell notifications keyboard")
```

</details>

## Settings

Right-click the Beeper icon.

| Setting | What it does |
|---|---|
| Theme colors, Font, Font size | match Omarchy; with all three off, Beeper has its own look |
| Live theming | on: changes apply immediately; off: when Beeper restarts |
| Unread dot | marks unread messages in the bar |
| Message notifications | notifications and quick reply |
| Keep in notification history | off: closed messages cannot be reopened |
| Use Beeper's send key | off: set a custom send key |

## Security

Live theming and message notifications are **off by default**, because both allow access to your chats:

| Feature | What it needs | How it is limited |
|---|---|---|
| Message notifications | An access token for Beeper's local API, which can read all chats and send messages | You approve it in Beeper. One local helper uses it and only sends what you type. |
| Live theming | Chromium remote debugging, which gives full control of Beeper | A private connection to one local helper, which only injects CSS. |

- Nothing runs as root, opens a network port or downloads anything.
- Downloaded themes cannot inject their own CSS into Beeper.
- A malicious program running under your account could still read the access token and Beeper's own files.

[Security in detail](docs/security.md) covers the remaining risks and how each part is protected.

## Update

```bash
omarchy plugin update io.github.davszp.omarchy-beeper
```

Your settings are kept. If an update requires running setup again, the bar icon prompts you.

## Uninstall

Right-click the icon and choose **Uninstall**, or run:

```bash
omarchy plugin remove io.github.davszp.omarchy-beeper
```

Both restore your original files and leave Beeper, your chats and your accounts alone. Beeper restarts once.

`omarchy plugin disable` only removes the bar icon: Beeper stays themed.

## More

- [Security in detail](docs/security.md)
- [How it works, terminal commands and tests](docs/development.md)

MIT license, see [LICENSE](LICENSE). Not affiliated with Beeper or Omarchy.
