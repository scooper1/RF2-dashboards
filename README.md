# Project Context: Offer Shmuely's `RF2-dashboards` (EdgeTX 3.0 / `lvgl`)

Modified **Offer Shmuely's `RF2-dashboards`** (`https://github.com`, v2.2.22) for personal use on **EdgeTX 3.0** (`useLvgl = true`).

## Critical Preservation Rules
1. **Original `lvgl` UI Preserved:** 100% of Offer Shmuely's declarative `lvgl` layouts, coordinates, fonts, `lib_blackbox_horz`, `lib_post_arc`, `lib_post_bar`, `statusbar`, and `statusarea` structures are preserved untouched.
2. **`main.lua` Untouched:** `/WIDGETS/RF2-dashboards/main.lua` is completely unmodified.
3. **`RSSI` Detection Untouched:** Offer Shmuely's original `getRSSI() ~= 0` connection detection in `telemetry_engine.lua` is preserved untouched.
4. **Original Unit Casing Preserved:** Telemetry unit letter casing (`v`, `°c`, `C`, `mw`, `mah`, `rpm`) matches Offer Shmuely's original files across every dashboard.
5. **Bytecode Cache Rule:** Always delete all `.luac` files inside `/SCRIPTS/RF2-dashboards/` (and subfolders) and `/SCRIPTS/TOOLS/` before rebooting to test.

---

## Complete SD Card File Map & Summary of Changes

### 1. `/WIDGETS/RF2-dashboards/main.lua` *(No Changes)*
- Left completely untouched.

### 2. `/SCRIPTS/RF2-dashboards/telemetry_engine.lua`
- **Dynamic `link_rqly.sourceId`:** Evaluates `(protocol == "sport") and "VFR" or "RQly"` dynamically via a function so protocol detection in `M.init()` takes effect.
- **Rotorflight 2.1 vs. 2.2+ `ARMD` Bitfield Tables:** Detects MSP API version (`rf2fc.msp.cache.mspApiVersion`, `<= 12.07` vs `>= 12.08`), checking bit `26` on RF 2.2+ vs bit `25` on RF 2.1 in `armingToolsIsArmRequested()`, and mapping version-specific flag labels (`FLAGS_RF21` vs `FLAGS_RF22`, including `Crash Detected` at bit `6` and `Override active` at bit `25`) in `armingToolsArmDisabledFlags()`.
- **Original `is_connected` Preserved:** Kept `getRSSI() ~= 0` untouched.

### 3. `/SCRIPTS/RF2-dashboards/rf2_dashboard.lua`
- **15-Second Switch B Post-Flight Summary Selector (`checkArmSwitchSummary`):** Monitors `wgt.options.armSwitch` (falling back to `"sb"` / Switch B `> 0` due to EdgeTX's 10-option widget limit). Holding the arm switch ON for **15+ seconds (`1500` ticks)** and flipping it OFF switches immediately to `dashboard_post_file_name` (`guiStylePost = 2` -> `dashboard_post_1.lua`) and sets `wgt.tlmEngine.is_post_flight = true`, even on bench tests where the FC does not arm.
- **Full RX-Disconnect Telemetry Freeze:** Freezes `updateCell`, `updateCurr`, `updateCapa`, `updateBecVoltage`, and `updateTemperature` whenever `wgt.is_connected == false` so unplugging the flight battery never zeroes out end-of-flight stats.
- **Nitro `vbecColor` Support:** Calculates `wgt.values.vbecColor` in `updateBecVoltage()` (`RED` below `3.55v`/cell, green otherwise) so Nitro helis (`Vbat = 0v`) show accurate RX battery status.
- **Governor State (`Gov`) & Flight Mode (`FM`):** Enabled `updateGovernor(wgt)` (`0=OFF` through `8=BAILOUT`) and added `updateFlightMode(wgt)` (`getFlightMode()`).
- **Peak Watts (`watts` / `watts_max`):** Tracks `vbat * curr` peak power, resetting at the start of each new flight/arm session.
- **Audio Warning Hooks:** Added `checkPreFlightAudio` (`arm_error`, `no_battery`, `low_battery`) and `checkLowRpmAudio` (`low_rpm` when airborne `ON_AIR` RPM drops below `75%` of `rpm_max`).
- **Safe `build_ui` Loader:** Reports exact filename and Lua error message if a dashboard file fails to compile.

### 4. `/SCRIPTS/RF2-dashboards/parts/audio_config.lua` & `/SCRIPTS/TOOLS/RF2-audio-config.lua`
- **`parts/audio_config.lua`:** Maps `capacity`, `arm_error`, `no_battery`, `low_battery`, `low_rpm`, `takeoff`, and `landing` to `.wav` files and searches `/SCRIPTS/RF2-dashboards/sounds/`, `/SOUNDS/en/`, and `/SOUNDS/en/SYSTEM/` automatically.
- **`/SCRIPTS/TOOLS/RF2-audio-config.lua`:** Interactive `lvgl` tool (**SYS → Tools → RF2 Audio Config**) using native `lvgl.choice` dropdowns to browse all `.wav` files across the sound folders, preview them with **Test**, toggle each event **ON/OFF**, and save directly to `parts/audio_config.lua`.

### 5. `/SCRIPTS/RF2-dashboards/tasks/task_capa_audio.lua` & `task_flight_stage.lua`
- **`task_capa_audio.lua`:** Routes playback through `parts/audio_config.lua`, suppresses capacity announcements during `arm_fail == true`, mutes repeat warnings in `POST_FLIGHT`, and automatically resets `last_capa_perc_parted = 100` when a fresh battery (`>= 90%`) is plugged in while disarmed without an RX disconnect.
- **`task_flight_stage.lua`:** Keeps Offer Shmuely's original `ARM` + `Hspd` flight stage state machine intact while routing `takeoff` and `landing` playback through `parts/audio_config.lua`.

### 6. `/SCRIPTS/RF2-dashboards/dashboards/*.lua`
- **`dashboard_fancy.lua`:** Displays `Gov: %s  %s` (Governor + Flight Mode) beneath `flight_stage_str` (fitting both `480×272` and `800×480` without clipping) and adds Peak Watts `(%dw)` to the Current status item.
- **`dashboard_modern.lua`:** Fixed `EscT` / `EscT_max` `"--°c"` format crash, added `Gov` + `FM` header box, and added Peak Watts `(%dw)` to Current.
- **`dashboard_nitro.lua`:** Switched RX Battery bar colour to `wgt.values.vbecColor` and added `Gov: %s  %s` beneath `flight_stage_str`.
- **`dashboard_post_1.lua`:** Fixed `EscT_max` format crash and added Peak Watts (`Pk: %dw`) and Min Cell Voltage (`Min: %.02fv`).
- **`dashboard_post_2.lua`:** Fixed `EscT_max` format crash, added Peak Watts `(%dw)` to Current `(1, 2)`, and enabled slot `(2, 4)` for Min Cell Voltage.
- **`dashboard_app_mode.lua`:** Updated `buildSensorList(wgt)` to resolve function `sourceId` entries (`entry.sourceId()`) before calling `table.sort(sensorIds)` so Full-Screen Sensor Diagnostics opens cleanly.
