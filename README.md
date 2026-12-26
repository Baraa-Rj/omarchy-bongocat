# BongoCat for the Omarchy bar

Shows what your [BongoCat](https://github.com/saatvik333/wayland-bongocat) is up to: awake, asleep, hidden or not running.

- **Left click** opens a card with its state, mood and pomodoro
- **Right click** pets it
- **Middle click** shows or hides it

## Install

```bash
omarchy plugin add https://github.com/Baraa-Rj/omarchy-bongocat.git --enable
```

## Requirements

- `bongocat` with the `--subscribe` option, on your `PATH`

The rest is optional and comes from helper scripts that are not in this repo. Without them the state still shows, but petting, hiding, mood and pomodoro do nothing:

- `~/.local/bin/bongocat-ctl`, called with `pet` or `toggle`
- `~/.local/state/bongocat/mood.json`, holding `{"mood": 0-100}`
- `$XDG_RUNTIME_DIR/bongocat-pomodoro/state`, holding `focus` or `break` and the end time in epoch seconds, such as `focus 1798320000`

English and Arabic are included; the widget follows Omarchy's language.

## License

[MIT](LICENSE)
