# Installation, Audio Setup & Bench Test Guide

Follow these steps to install the updated `RF2-dashboards` scripts and verify all telemetry and audio functions before flying.

---

## Step 1: Remove Old Compiled `.luac` Cache Files

Before copying the new files, connect your EdgeTX radio via USB (or insert the SD card into your computer) and **delete all `.luac` files** inside:

* `/WIDGETS/RF2-dashboards/`
* `/SCRIPTS/RF2-dashboards/`
* `/SCRIPTS/RF2-dashboards/lib/`
* `/SCRIPTS/RF2-dashboards/parts/`
* `/SCRIPTS/RF2-dashboards/tasks/`
* `/SCRIPTS/RF2-dashboards/dashboards/`

> **Why this matters:** EdgeTX caches compiled bytecode in `.luac` files. Deleting them forces the transmitter to compile your updated `.lua` scripts cleanly on the next boot.

---

## Step 2: Copy the 12 `.lua` Files

Place each file into its matching folder:

| File | Destination Path |
| :--- | :--- |
| `main.lua` | `/WIDGETS/RF2-dashboards/main.lua` |
| `rf2_dashboard.lua` | `/SCRIPTS/RF2-dashboards/rf2_dashboard.lua` |
| `lib_log.lua` | `/SCRIPTS/RF2-dashboards/lib/lib_log.lua` |
| `lib_utils.lua` | `/SCRIPTS/RF2-dashboards/lib/lib_utils.lua` |
| `audio_config.lua` | `/SCRIPTS/RF2-dashboards/parts/audio_config.lua` |
| `task_capa_audio.lua` | `/SCRIPTS/RF2-dashboards/tasks/task_capa_audio.lua` |
| `dashboard_simple.lua` | `/SCRIPTS/RF2-dashboards/dashboards/dashboard_simple.lua` |
| `dashboard_fancy.lua` | `/SCRIPTS/RF2-dashboards/dashboards/dashboard_fancy.lua` |
| `dashboard_modern.lua` | `/SCRIPTS/RF2-dashboards/dashboards/dashboard_modern.lua` |
| `dashboard_nitro.lua` | `/SCRIPTS/RF2-dashboards/dashboards/dashboard_nitro.lua` |
| `dashboard_post_1.lua` | `/SCRIPTS/RF2-dashboards/dashboards/dashboard_post_1.lua` |
| `dashboard_post_2.lua` | `/SCRIPTS/RF2-dashboards/dashboards/dashboard_post_2.lua` |

---

## Step 3: Verify Sound Files (`audio_config.lua`)

Open `/SCRIPTS/RF2-dashboards/parts/audio_config.lua` to review or customise your sound paths:

* **`custom_dir`:** Default custom pack folder (e.g. `/SOUNDS/en/rf2/`).
* **`system_dir`:** Fallback EdgeTX system sound folder (`/SOUNDS/en/SYSTEM/`).
* **Key Prompts:** `armed`, `disarmed`, `arm_error`, `no_battery`, `low_battery`, `critical_battery`, `telem_lost`, `telem_recovered`, `gov_active`, and `bailout_active`.
* If a custom `.wav` file is missing on the SD card, `audio_config.lua` automatically falls back to standard system prompts or tone alerts so the script never crashes.

---

## Step 4: Required Rotorflight 2 / EdgeTX Sensors

Ensure **Discover new sensors** has been run in the Model **Telemetry** page with your helicopter powered on so these sensors exist:

* **Voltage:** `Vbat` (or `VFAS`), `Vcel` (optional; calculated automatically if absent), `Vbec`
* **Current & Capacity:** `Curr`, `Capa`
* **Rotor & Governor:** `Hspd` (or `RPM`), `Gov`
* **Status & Link:** `Arm`, `RQly` (or `RSSI`)
* **Temperatures:** `EscT`, `BecT`

---

## Step 5: Pre-Flight Bench Test Checklist

1. **Cold Boot Check:** Power on the transmitter and open your telemetry screen. Confirm the widget loads with no syntax or script errors.
2. **Pre-Flight Audio Check:** Power on the receiver with a storage-charged pack (around `3.80V/cell`) and verify `low_battery` triggers if below your configured threshold, or `no_battery` triggers when powered by USB/BEC only (`0V` main pack).
3. **Live Telemetry & Governor Check:** Confirm active EdgeTX Flight Mode (`FM0`/`FM1`/`FM2`), Governor state (`Gov: IDLE` / `ACTIVE`), cell count (`3S`–`14S`), and `°C`/`V`/`W` units render cleanly on your chosen live dashboard.
4. **Post-Flight Freeze & Summary Check:** Arm briefly (with main blades removed or motor unplugged), disarm, and unplug the flight pack. Confirm:
   * Capacity (`mAh`), final voltage, and BEC voltage **freeze** at their end-of-flight values instead of resetting to zero.
   * The widget switches automatically to **Post-Flight Summary 1**.
   * Tapping the screen (or pressing **Enter**) toggles smoothly between **Summary 1** and **Summary 2** without playing any repeat capacity callouts.
5. **Log Check:** Check `/LOGS/rf2_dashboard.log` on the SD card to verify no `[ERROR]` entries were recorded during startup or flight transitions.
