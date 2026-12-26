# BongoCat for the Omarchy bar

Shows what your [BongoCat](https://github.com/saatvik333/wayland-bongocat) is up to: awake, asleep, hidden or not running.

![Omarchy bar widget](https://img.shields.io/badge/Omarchy-bar%20widget-1f6feb)
![Languages: English and Arabic](https://img.shields.io/badge/languages-English%20%7C%20Arabic-6f42c1)
[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)](LICENSE)

- **Left click** opens a card with its state, mood and pomodoro
- **Right click** pets it
- **Middle click** shows or hides it

## Install

```bash
omarchy plugin add https://github.com/Baraa-Rj/omarchy-bongocat.git --enable
```

It needs a version of [Omarchy](https://omarchy.org) with plugin support (4 or newer). To remove it: `omarchy plugin remove baraa.bongocat`.

## Requirements

- `bongocat` with the `--subscribe` option, on your `PATH`

That is enough for the state. Petting, hiding, mood and pomodoro also need the scripts in [`companion/`](companion/README.md), which you install separately.

English and Arabic are included; the widget follows Omarchy's language.

## More for the Omarchy bar

- [System Stats](https://github.com/Baraa-Rj/omarchy-sysstats): CPU, memory, temperature and the busiest processes
- [Claude Usage](https://github.com/Baraa-Rj/omarchy-claudeusage): what you used Claude Code for, and the tokens it took
- [Job Tracker](https://github.com/Baraa-Rj/omarchy-jobtracker): count your job applications with one click

## License

[MIT](LICENSE)
