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

That is enough for the state. Petting, hiding, mood and pomodoro also need the scripts in [`companion/`](companion/README.md), which you install separately.

English and Arabic are included; the widget follows Omarchy's language.

## License

[MIT](LICENSE)
