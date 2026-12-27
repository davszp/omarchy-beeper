# Security in detail

The short version is in the [README](../README.md#security).

- [Quick reply](#quick-reply)
- [Live theming](#live-theming)
- [Themes, links and the sandbox](#themes-links-and-the-sandbox)

## Quick reply

Beeper exposes a local API (the Beeper Desktop API) to programs on your computer, and asks for your approval before granting
access. That access allows reading all your chats and sending messages. Beeper does not offer a narrower scope that supports
quick reply.

- **Approval.** Nothing connects until you approve it in Beeper's own window.
- **Revoking.** Turning off message notifications or uninstalling revokes access. If Beeper is closed at that moment, the
  access token is only deleted locally, and you can still revoke it in Beeper's settings.
- **Storage.** The access token is in `~/.local/state/omarchy-beeper/access-key`, readable only by your user.
- **Where it goes.** Only to Beeper on this computer. Before each connection is used, the helper checks that its other end
  belongs to your user and is held by Beeper's own program, `/opt/beeper/beepertexts`. Another user or program that waits on
  Beeper's port is told nothing.
- **What the helper does.** It reads new messages and the details of their chats. It only sends what you type in the reply
  field, marks messages as read when you open that field, and never logs message content.
- **Links in messages.** Messages are shown as plain text: HTML tags and hidden links in them do nothing. Only written-out
  `http://` and `https://` URLs are clickable, so you see where a link goes.
- **Notification history.** Omarchy keeps closed notifications, message text included, in
  `~/.local/state/omarchy/notifications` for up to 24 hours. Turn off **Keep in notification history** and new messages are
  not kept. Those already there expire after their 24 hours, also after an uninstall.

**Residual risk.** A malicious program under your account could read the access token, just as it could read Beeper's own files.
It could also read message notifications, just as it can read every desktop notification.

## Live theming

**What it is.** Beeper only loads `custom.css` at startup, and has no way for another program to reload it while running.
Because Beeper is built on Chromium, live theming starts it with Chromium remote debugging enabled
(`--remote-debugging-pipe`) and injects updated CSS over the DevTools protocol.

**Why it needs care.** Remote debugging is not limited to styling. Whoever controls it can do anything you can do in Beeper:
read chats, send messages as you, or change settings. It has no password, and Beeper does not show that it is active. What
matters is who can reach it.

**How it is secured.** Only one small program can reach it, `bin/omarchy-beeper-live`. It starts Beeper, holds the
connection, and exits when Beeper does.

| | |
|---|---|
| Private sockets | The connection is a pair of unnamed sockets, not a network port or a file. Linux lets your programs open each other's *pipes* through `/proc`, but refuses that for sockets. |
| One holder | Only the helper has the controlling end. Beeper gets no copy, so programs it starts cannot inherit one. |
| Protected memory | The helper marks itself as not debuggable, so your other programs cannot read its memory or take the connection out of it. |
| No commands | The helper accepts no commands. Other processes can only signal it (`SIGUSR1`) to reload `custom.css`, which it injects as the text of a `<style>` element, never as code. |
| Checked styles | A theme cannot put its own CSS in that file, see [below](#themes-links-and-the-sandbox). |

**Residual risk.** A malicious program running under your account can still read Beeper's files (its local database is not
encrypted), modify `custom.css` or these scripts, or restart Beeper with remote debugging of its own. It could do the same
without this project, to Beeper or any other app. Do not run software you do not trust under your account.

**Required system setting.** `kernel.yama.ptrace_scope` must be 1 or higher, as it is on Arch and Omarchy. At 0, your programs
may debug each other, and another process could attach to and control Beeper itself. Setup warns if it is 0 or missing.

Check it:

```bash
sysctl kernel.yama.ptrace_scope
```

Set it to 1, now and after every restart:

```bash
echo 'kernel.yama.ptrace_scope = 1' | sudo tee /etc/sysctl.d/10-ptrace.conf
sudo sysctl -p /etc/sysctl.d/10-ptrace.conf
```

**Overhead.** One small Python process runs as long as Beeper does. If it is killed, Beeper quits as well.

**Without live theming.** Remote debugging is never enabled and the helper does not run. Beeper still opens fast, and the bar
icon and unread dot work the same. Theme, font and font size changes apply the next time Beeper starts.

**Check or change it.** `omarchy-beeper status` shows whether it is active. Change it in the settings (right-click the icon):
Beeper restarts once, because a running Beeper keeps remote debugging active until it quits.

## Themes, links and the sandbox

- **Themes are not trusted.** CSS can send what is on screen to a server, and a downloaded theme can ship its own
  `beeper.css`. Only this project's template with plain colors filled in is accepted; anything else is refused.
- **`--no-sandbox`** comes from the `beeper-bin` package's own launcher entry and is kept as it is.
- **Links** are passed on to Beeper, command line flags are not.
- Nothing here runs as root, opens a network port or downloads anything.
