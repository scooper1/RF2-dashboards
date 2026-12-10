# RF2-dashboards v2.2.23 — Setup & Feature Notes

## Overview
`RF2-dashboards` is an LVGL telemetry widget and full-screen diagnostic/configuration suite for **EdgeTX (2.11.3+)** and **Rotorflight (2.0 – 4.7+)**.

---

## Key Features in v2.2.23

### 1. Custom `.wav` Audio Configuration (App Mode)
* Open the widget in **Full-Screen / App Mode** and tap **Audio Config** to customize every status and alarm sound using EdgeTX's native `.wav` file picker.
* **Default Standard EdgeTX Sound Pack Files** (`/SOUNDS/<lang>/`):
  * **Disarm Reminder**: `disarm.wav`
  * **Low RPM Drop (`-500 RPM`)**: `rpmlow.wav`
  * **Governor Active**: `govon.wav`
  * **Governor Off / Autorotation**: `govoff.wav`
  * **Arming Blocked / Lost Headspeed Warning**: `warnng.wav`
  * **No Flight Battery (`< 1.0V/cell`)**: `clobat.wav`
  * **Not Full Battery on Arm (`<= 90%`)**: `lowbat.wav`
  * **Capacity Step-Down (`10%` intervals)**: `capacity.wav`
* **Disable Individual Alerts**: Tap **Clear** next to any sound to blank its filename (`""`) and mute that specific alert while keeping other prompts active.
* **Silent Disarm Mode**: All voice alerts are automatically muted when the helicopter is disarmed or when **Enable Audio Announcements** is turned off in widget settings.

### 2. Flight Stage & Disarm Behaviour
* **Instant End-of-Flight on Disarm**: Flipping the physical disarm switch always transitions to the **Post-Flight Summary** screen—even on models without RPM telemetry.
* **Instant Return to Live Telemetry**: Re-arming immediately exits the Post-Flight Summary screen, resets min/max flight stats, and returns to the live flight dashboard.
* **Zero-RPM Disarm Reminder**: After a valid flight (`RPM >= 100`), if you forget to disarm after landing (`RPM == 0` for 2 seconds), `disarm.wav` plays every 5 seconds until you flip the disarm switch.
* **RX Disconnect Freeze**: Unplugging the flight battery freezes final capacity (`%` / `mAh`), pack voltage, and BEC voltage so the summary screen never jumps to `100%` capacity or `0.00V`.

### 3. Per-Flight-Mode RPM & Governor Monitoring
* **Adaptive Mode Baseline**: Learns the settled rolling average headspeed per EdgeTX flight mode (`getFlightMode()`) and alerts on a `500+ RPM` drop.
* **Smooth Down-Spool Settling**: Switching from a high-speed bank (e.g., Idle Up 2) to a lower-speed bank (Idle Up 1 / Normal) pauses alerts for `3.5s` while the governor decelerates cleanly.
* **Hold / Autorotation Protection**: Automatically suppresses RPM drop warnings in any flight mode named `Hold` / `Auto` or whenever throttle output is `<= 0%`.

### 4. Rotorflight 2.0 – 4.7+ Compatibility
* Automatically reads dedicated sensors (`ARM`, `Gov`, `PID#`, `RTE#`, `BAT#`) or unpacks Rotorflight 4.7+ (`MSP API 12.10+`) packed `STAT` (`0x1206`) and `SCFG` (`0x1215`) telemetry sensors.
* Supports Rotorflight 4.7+ arming disable flags (`NO_NOTCH_FILTER` at bit 26, `ARM_SWITCH` at bit 27).

---

## Installation & Bytecode Cache Cleanup
1. Copy all updated `.lua` and `.md` files to `/SCRIPTS/RF2-dashboards/` on your transmitter SD card.
2. **Delete all `.luac` compiled cache files** inside `/SCRIPTS/RF2-dashboards/` and its subdirectories (`dashboards/`, `tasks/`, `parts/`, `RF2/`).
3. Reboot your transmitter so EdgeTX compiles the updated scripts cleanly.
