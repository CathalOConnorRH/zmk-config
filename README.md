# zmk-config — Kyria rev3 + nice!nano v2 + SSD1306 OLEDs

ZMK firmware configuration for a split Kyria rev3 with nice!nano v2
controllers, SSD1306 OLED displays, and per-key + underglow RGB LEDs.

## Hardware notes

- **Board**: nice!nano v2 — built as `nice_nano//zmk` (current ZMK `main`
  consolidates all nice!nano versions into one board; the default hardware
  revision `2.0.0` covers the v2).
- **Displays**: standard 4-pin SSD1306 OLEDs plugged into the Kyria OLED
  headers (GND/VCC/SCL/SDA). Supported natively by the `kyria_rev3` shield —
  no extra shields or overlays needed. Enabled via `CONFIG_ZMK_DISPLAY=y` in
  `config/kyria_rev3.conf`; ZMK's built-in status screen shows the layer name
  and battery level.
  (Previously tried nice!view e-paper displays over SPI — never initialized;
  see Troubleshooting.)
- **RGB LEDs**: per-key (25) + underglow (6) = chain-length 31, set in
  `config/kyria_rev3.keymap`; enabled via `CONFIG_ZMK_RGB_UNDERGLOW=y` in
  `config/kyria_rev3.conf`. LED data is on D1 (P0.06). Toggle/effects live on
  the function layer (LOWER+RAISE together) right-hand home row: RGB on/off,
  effect cycle, brightness up/down.

## Building locally (macOS, via container)

Zephyr's toolchain doesn't run natively on macOS, so builds use the official
ZMK container image (Docker/Podman required).

```sh
./build-local.sh          # build both halves
./build-local.sh left     # build only the left half
./build-local.sh right    # build only the right half
```

The first run is slow (one-time `west update` downloads ~1GB of Zephyr
modules). The ZMK checkout and Zephyr workspace live in `../zmk` and are
reused, so later builds are incremental and much faster.

Output firmware:

- `../zmk/build/left.uf2` — left (central) half
- `../zmk/build/right.uf2` — right (peripheral) half

## Flashing

1. Double-tap RESET on the nice!nano; a `NICENANO` USB drive appears.
2. Copy the matching `.uf2` file onto it.
3. The drive unmounts and the keyboard reboots with the new firmware.

## Building with GitHub Actions

Pushing to GitHub triggers `.github/workflows/build-user-config`, which builds
the same board/shield combos:

```
board:  nice_nano//zmk
shield: kyria_rev3_left nice_view_adapter nice_view
        kyria_rev3_right nice_view_adapter nice_view
```

Firmware is downloadable from the workflow run's artifacts.

## Troubleshooting

- **Display blank/dots**: confirm `CONFIG_ZMK_DISPLAY=y`, the OLED is fully
  seated with correct orientation (GND/VCC/SCL/SDA matching the header
  silkscreen), and the address is 0x3C (most common for 4-pin 128x64 modules).
- **nice!view history**: e-paper displays were previously wired
  (SCK→SCL/D3, MOSI→SDA/D2, CS bodge→D0) and never initialized despite
  verified firmware, pins (incl. swapped SCK/MOSI and inverted CS test
  builds) and continuity — hardware issue in the display units. If revisiting
  nice!view, re-add `nice_view_adapter nice_view` to the shield lists, and
  note the CS bodge must NOT be on D9 (encoders on older kyria revisions use
  D9; rev3 encoders use D20/D21) or D1 (LED data).
- **Keyboard dead / not typing after adding config**: check for GPIO pin
  conflicts. Kyria rev3 pin usage: D1 = WS2812 LED data, D2/D3 = OLED
  SDA/SCL, D4–D8/D10/D14–D19 = matrix, D20/D21 = encoders.
- **Config overlay not applied**: ZMK applies only ONE user overlay per build
  (first candidate match in `app/boards/post_boards_shields.cmake`). Keep all
  overlay changes in a single `config/kyria_rev3.overlay`.
- **Only the first LED lights (random color)**: WS2812 data corruption —
  usually a marginal logic level (3.3V data vs 5V-powered LEDs) or a break in
  the chain after the first LED.
