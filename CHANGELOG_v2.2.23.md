# Changelog

## [2.2.23] - 2026-12-06

### Added
- **Per-Flight-Mode RPM Drop Audio Alert (`tasks/task_rpm_audio.lua`)**:
  - Learns a rolling settled average headspeed per EdgeTX flight mode (`getFlightMode()`) and plays `rpmlow.wav` when live RPM drops by **500 RPM or more** below the active mode's average.
  - Automatically clears stale baselines and waits **3.5 seconds** when switching flight modes so stepping down to a lower-speed flight mode never triggers false warnings.
  - Suppresses all RPM drop alerts when in **Hold / Autorotation** flight modes or when throttle is `<= 0%`.
- **Rotorflight 4.7+ Packed Telemetry Support (`RF2/rf2tlm_sensors.lua`)**:
  - Added `STAT` and `SCFG` packed telemetry sensor definitions for Rotorflight 4.7+ compatibility while preserving Rotorflight 2.0–4.6 support.

### Fixed
- **Capacity Bar Jumping to 100% on RX Disconnect (`rf2_dashboard.lua`)**:
  - Guarded `updateCapa()` so `capaUsed` and `capaPercent` freeze when `wgt.is_connected == false` or `isPostFlight() == true`, preventing a `0 mAh` telemetry dropout on battery unplug from resetting the capacity bar to `100%`.
- **Reliable End-of-Flight & Re-Arm Transitions (`tasks/task_flight_stage.lua`)**:
  - Any physical disarm (`is_arm` falling edge) now unconditionally transitions to `POST_FLIGHT` (End of Flight), fixing models without RPM telemetry or short flights.
  - Flipping the arm switch back on (`is_arm` rising edge) from `POST_FLIGHT` immediately resets min/max telemetry and snaps straight back to the live telemetry dashboard (`ON_AIR`).
- **Zero-RPM Disarm Audio Reminder (`tasks/task_flight_stage.lua`)**:
  - Plays `disarm.wav` every **5 seconds** only after a valid flight (`RPM >= 100`) has occurred and rotor RPM has dropped to `0` for 2 seconds while still armed.
  - Removed the duplicate `background()` call inside `refresh()` in `rf2_dashboard.lua` so voice alerts never double-trigger.
- **Hot-Swap Battery Audio Reset (`tasks/task_capa_audio.lua`)**:
  - Automatically resets capacity audio callouts when a fresh battery pack is plugged in without rebooting the transmitter.
- **LVGL Negative Rectangle Width & `Es2T` Decoder Crash**:
  - Clamped inner capacity bar width with `math.max(0, ...)` in `parts/blackbox_horz.lua` so `0%` battery never draws a negative width.
  - Fixed `Es2T` (`decU8`) sensor decoder crash in `RF2/rf2tlm_sensors.lua`.
