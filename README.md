# vesktop-duck 🦆

Automatically lowers your other audio (music, games, browser) while someone is
talking in [Vesktop](https://github.com/Vencord/Vesktop), then brings it back up
when they stop. Like the "attenuation" setting in the official Discord client,
but for Vesktop on Linux. It works with any voice app.

- Ducks other apps to a set percentage of **their own** volume (default 60%),
  with smooth fades
- Only ducks on real speech: the voice must pass a dB threshold for 200 ms
  before ducking starts, so faint mic noise or a barely-open mic doesn't trigger
  it, and hysteresis keeps pauses between words from pumping the music
- Tray icon with a live voice-level meter, sliders, and per-app exclusions
- Remembers your real volumes. If you change an app's volume while it's ducked,
  that becomes its new level, and a crash can't leave apps stuck quiet

## Requirements

- Linux with **PipeWire** and **pipewire-pulse** (the default on current Arch,
  Fedora, Ubuntu 22.10+, Debian 12+). Plain PulseAudio isn't supported.
- systemd (user services), Python 3
- For the tray icon: **PySide6**, and a desktop whose tray supports
  StatusNotifierItem (KDE Plasma and most others; GNOME needs the
  AppIndicator extension)
- Optional: **Noto Color Emoji** for the duck icon (otherwise a speaker icon is used)

## Install

```sh
git clone https://github.com/Err2101/duck.git
cd duck
./install.sh
```

The installer checks requirements, copies everything into your home directory
(no root), starts the service, and adds the tray icon to autostart.
Options: `--no-tray` (service only) and `--no-autostart`.

Uninstall with `./uninstall.sh` (add `--purge` to also delete your settings).

## Using it

| Tray icon | What it does |
|---|---|
| Left-click | Settings window: duck level and sensitivity sliders, live voice meter, voice app and exclusion lists |
| Right-click | Quick menu: on/off, duck level, sensitivity, "Listen to", "Don't duck" |
| Middle-click | Turn ducking on/off |

The icon shows the state: plain duck = listening, blue ⬇ badge = ducking now,
faded = turned off, red ! = the service isn't running.

### Tuning sensitivity

Open Settings during a call and watch the **Voice level** meter: it turns
orange above the threshold. Set the sensitivity slider just below where
normal talking lands. You can also watch the log, which prints one line per
burst of voice:

```sh
journalctl --user -u vesktop-duck -f
# voice  2.1s peak  -12.1 dB avg  -20.3 dB -> DUCKED
# voice  1.3s peak  -32.1 dB avg  -41.8 dB -> ignored
```

### Other voice apps

Vesktop is matched by default. To use something else (e.g. the official
Discord client), pick it under **Listen to** in the tray while it's playing
audio. Apps are matched by name or executable, case-insensitively.

## Configuration

Everything the tray changes is stored in `~/.config/vesktop-duck/config.json`
and picked up by the service within half a second, so you can also edit it by hand:

```json
{
  "enabled": true,
  "duck_level": 60,
  "threshold_db": -30.0,
  "exclude": ["Teams for Linux"],
  "voice_apps": ["vesktop"]
}
```

| Key | Meaning |
|---|---|
| `duck_level` | Other apps go to this % of their own volume while someone talks |
| `threshold_db` | Voice level (dBFS) needed to start ducking. Higher = less sensitive |
| `exclude` | App names (as shown in the tray / pavucontrol) that are never ducked |
| `voice_apps` | App names or executables to listen to |

Timing constants (attack, release, fade speeds, hysteresis) are at the top of
the `vesktop-duck` script.

## How it works

`vesktop-duck` is a small Python service with no dependencies beyond the
standard library and the PipeWire CLI tools. For each of the voice app's
playback streams it runs `pw-record --raw --target=<stream>` to tap the audio
at 8 kHz mono and measures the level in 100 ms windows. When the voice is
active it fades every other playback stream with `pactl set-sink-input-volume`
and restores each one's own volume afterwards. The volumes it changed are saved
to `~/.local/state/vesktop-duck.json` while ducked, so they're restored on the
next start if the service is ever killed mid-duck.

The tray (`vesktop-duck-tray`, PySide6) only edits the config file and reads a
status file in `$XDG_RUNTIME_DIR`, so ducking keeps working if the tray is closed.

On KDE Plasma (and other DBusMenu trays), the right-click menu is drawn by the
desktop, which can't show sliders. That's why the sliders live in the
left-click Settings window.

## License

MIT
