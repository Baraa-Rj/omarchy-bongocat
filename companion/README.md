# BongoCat companion scripts

These give the cat hearts, speech bubbles, a mood, break reminders and a pomodoro, and let it react to git, long commands, Claude Code and your Omarchy theme. The bar widget uses them for petting, hiding, mood and pomodoro.

## Install

Installing the plugin does not install these. From this folder:

```bash
install -Dm755 -t ~/.local/bin bin/*
mkdir -p ~/.config/bongocat
cp -n config/* ~/.config/bongocat/
```

`cp -n` keeps any file you already have. The scripts need `~/.local/bin` on your `PATH`, plus `jq` and `qs` (Quickshell).

The hearts and bubbles are placed for a cat in the lower-right corner with `cat_height=70`, `cat_align=right` and `overlay_position=bottom` in `~/.config/bongocat/bongocat.conf`. For another size or place, change `~/.config/bongocat/position.sh`.

## Scripts

| Script | What it does |
|---|---|
| `bongocat-companion` | Starts the overlay: petting, hearts, music notes, mood and reminders to rest and drink |
| `bongocat-ctl` | Controls the cat and overlay: `toggle`, `pet`, `mood`, `focus`, `zzz`, `notes`, `remind` |
| `bongocat-say` | Shows a speech bubble: `bongocat-say "Hello!"` |
| `bongocat-pomodoro` | Starts or stops 25 minutes of focus and a 5-minute break |
| `bongocat-cheer` | Cheers while you type and says a quote every hour |
| `bongocat-quote` | Says a line from `~/.config/bongocat/quotes.txt` |
| `bongocat-reminders` | Says your Omarchy reminders when they go off |
| `bongocat-theme-sync` | Recolors the cat to match the theme. It edits the colors in `bongocat.conf` |
| `bongocat-git-react` | Reacts to git commands |
| `bongocat-cmd-done` | Announces terminal commands that took 30 seconds or more |
| `bongocat-claude-react` | Reacts when Claude Code finishes, fails or needs you |

## Set up

Use only the parts you want.

**Start at login**, in `~/.config/hypr/autostart.lua`:

```lua
o.launch_on_start("bongocat --watch-config")
o.launch_on_start("bongocat-companion")
o.launch_on_start("bongocat-cheer")
o.launch_on_start("bongocat-reminders")
```

**Keys**, in `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + B", "Show/hide BongoCat", "bongocat-ctl toggle")
o.bind("SUPER + ALT + P", "Pet BongoCat", "bongocat-ctl pet")
o.bind("SUPER + ALT + Q", "BongoCat quote", "bongocat-quote")
o.bind("SUPER + ALT + O", "BongoCat pomodoro (start/stop)", "bongocat-pomodoro")
```

**Follow the theme**, in an executable `~/.config/omarchy/hooks/theme-set.d/bongocat.sh`:

```bash
#!/bin/bash
"$HOME/.local/bin/bongocat-theme-sync"
pgrep -f "^qs -p $HOME/.config/bongocat/companion.qml" >/dev/null && "$HOME/.local/bin/bongocat-companion"
exit 0
```

**Git and long commands**, in `~/.bashrc`:

```bash
git() {
  command git "$@"
  local status=$?
  [[ $- == *i* ]] && (bongocat-git-react "$status" "$@" >/dev/null 2>&1 &)
  return $status
}

_BONGOCAT_T0=
PS0+='${_BONGOCAT_T0:$((_BONGOCAT_T0=EPOCHSECONDS,0)):0}'
_bongocat_cmd_done() {
  local status=$?
  [[ -n ${STARSHIP_CMD_STATUS+x} ]] && status=$STARSHIP_CMD_STATUS
  [[ -n $_BONGOCAT_T0 ]] || return 0
  local took=$((EPOCHSECONDS - _BONGOCAT_T0))
  _BONGOCAT_T0=
  ((took >= 30)) || return 0
  local cmd
  cmd=$(history 1 | sed -E 's/^ *[0-9]+\*? +//')
  (bongocat-cmd-done "$status" "$took" "$cmd" >/dev/null 2>&1 &)
}
PROMPT_COMMAND="${PROMPT_COMMAND:+$PROMPT_COMMAND; }_bongocat_cmd_done"
```

The bubble shows the command you ran, so think about that when you share your screen.

**Claude Code**: in `~/.claude/settings.json`, add command hooks that run `bongocat-claude-react` with `start` on `UserPromptSubmit`, `stop` on `Stop`, `failed` on `StopFailure` and `notify` on `Notification`.
