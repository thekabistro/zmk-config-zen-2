# Corne-ish Zen v2 config

ZMK firmware for my Corne-ish Zen v2 (round 3, white power switches). The layout mirrors my hand-built Corne (`~/corne-layout`), which mirrors my Glove80. The layer diagrams are in [`config/corneish_zen.keymap`](config/corneish_zen.keymap).

- **Lower:** hold the right outer thumb key, or double-tap it to lock Lower on (double-tap again to unlock).
- **Raise:** hold Space.
- **Adjust** (Bluetooth, media, reset): Lower + Raise. Hold Lower and Space together, or lock Lower and then hold Space.

Firmware is built by GitHub Actions on ZMK v0.3. The left half talks to the computer and holds the keymap, and it has ZMK Studio turned on.

## Build

1. Commit and push. Every push starts a build.
2. On GitHub, open **Actions**, then the latest **Build ZMK firmware** run. It takes a few minutes.
3. Download **firmware** from the bottom of the run page and unzip it. It contains:
   - `corneish_zen_v2_left…uf2`: the left half
   - `corneish_zen_v2_right…uf2`: the right half
   - two `settings_reset…uf2` files, only needed if something goes wrong (see below)

**Or build on the Mac,** with Docker running: `./build.sh` writes `firmware/zen_left.uf2` and `firmware/zen_right.uf2`, and `./build.sh reset` builds the settings_reset files. It uses the same container as GitHub, so the output is identical. The first run downloads ZMK; later runs take about a minute.

## Flash

For each half:

1. Turn it on and plug it into the Mac with USB.
2. Put it in bootloader mode: double-click its reset button, or use **Adjust + Boot** (left half: the Esc key; right half: the `'` key). A drive appears in Finder.
3. Drag that half's `.uf2` onto the drive. The drive disappears when it's done; that's normal, even if macOS complains it wasn't ejected.

**When to flash which half:** a keymap change only needs the left half. A ZMK version change (`config/west.yml`) needs both.

## Change the layout

**Quick changes, with no build: ZMK Studio.**

1. Plug the left half in with USB.
2. Open [zmk.studio](https://zmk.studio) in Chrome, or use the desktop app. Firefox can't talk to USB devices.
3. Connect, then unlock the keyboard with **Adjust + Studio** (the G key).

Changes save on the keyboard straight away. If Studio can't connect while Bluetooth is also on, switch the output to USB with **Adjust + USB** (the C key).

Once you've changed anything in Studio, edits to the keymap file are ignored. Use **Restore Stock Settings** in Studio to go back to the file.

**Permanent changes: edit the file.** Edit `config/corneish_zen.keymap`, push, then flash the left half. Each layer must have exactly 42 entries in its `bindings`.

## If something goes wrong

- **The right half doesn't type:** the halves have lost their pairing. Flash each half with its `settings_reset` file, then flash the normal firmware on both again. Turn both halves on at the same time so they pair.
- **The Mac won't reconnect over Bluetooth:** remove "Corne-ish Zen" in System Settings → Bluetooth and pair it again. **Adjust + BT1–BT5** (Q–T) switch between saved devices, and **Adjust + BT Clr** (B) forgets the current one.
- **The build fails:** open the failed run on GitHub; the error is in the **Build** step's log. It's usually a typo in the keymap or the wrong number of keys in a layer.
