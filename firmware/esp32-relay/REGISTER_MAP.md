# Deye SUN-6K-SG05LP1-EU-AM2-P Register Map

The firmware definitions live in [`include/RegisterMap.h`](include/RegisterMap.h). This document records where each register comes from and how much it can be trusted.

Deye does not publish a complete, model-specific register map for the SG05LP1. Public community tables are written for the related single-phase LP1 family (Sunsynk/Deye 5–8 kW) and do not always agree. Treat every register that is not marked **verified** as a hypothesis.

All registers are read with Modbus function `0x03` (Read Holding Registers), slave `1`, one register per request.

## Verified Registers

Checked against the physical inverter display (see README, "Verified Hardware Test").

| Register | Meaning | Type / scale | Firmware use |
|---|---|---|---|
| `150` | Grid voltage | U16, × 0.1 V | `grid_voltage_v` |
| `184` | Battery SOC | U16, % | `battery_soc_pct` |
| `190` | Battery power | S16, W; `+` discharge, `−` charge | `battery_power_w` |
| `194` | Grid relay status | Bit 0: `1` = ON, `0` = OFF | `grid_relay_on` (relay state, not grid presence) |

Battery power sign and SOC scaling were checked under charging conditions. `battery_power_w` is published with the `+` discharge / `−` charge convention, but the discharge sign still requires hardware verification with the battery discharging.

## Candidate Registers (Unverified)

Read only in diagnostic mode and printed to the serial console. They are **not** published.

| Register | Public interpretation | Notes |
|---|---|---|
| `167` | Grid L1/LD power | Some tables name this an internal CT channel instead. |
| `169` | Grid power (L1 + L2) | Scale ×1 vs ×10 is reported differently across sub-families. |
| `172` | Grid CT power (external CT) | Different quantity from `169`; depends on CT installation. |
| `175` | Inverter AC output power | Not the same as load power. |
| `178` | Load power (L1 + L2) | At least one community table maps this to grid power instead. |
| `179` | Unknown | Not in the community tables. Vendor documentation lists it as a load current, see Protocol Notes. |
| `186` | PV1 power | Consistent across LP1-family tables. |
| `187` | PV2 power | Consistent across LP1-family tables. |

Primary source: kellerza/sunsynk single-phase definitions,
<https://github.com/kellerza/sunsynk/blob/main/src/sunsynk/definitions/single_phase.py>.

## Protocol Notes

Some entries come from vendor protocol documentation for the single-phase family, which does not name the SG05LP1. None of them is verified on this inverter unless the register is listed under **Verified Registers**.

- Port: Modbus RTU, 9600 baud; the firmware uses 8-N-1. One `0x03` request can read up to 125 registers, so `150`–`190` fit in a single request.
- Register `000` is the device type; a single-phase low-voltage hybrid should return `0x0300`.
- Register `054` sets the power unit: `10` means that registers `167`–`172`, `176`–`178` and `190` are in 10 W units. The firmware assumes 1 W; read `054` once to confirm.

Documented meanings of the candidate registers:

| Register | Documented meaning |
|---|---|
| `167` | Grid power L1, signed |
| `169` | Total grid power, signed; positive = import, negative = export |
| `172` | Total power at the external CT, signed |
| `175` | Total inverter output power |
| `178` | Total load power, signed |
| `179` | Load current L1, 0.01 A (not a power register) |
| `186`–`189` | PV1–PV4 input power, W |

Defined but not read by the firmware:

| Register | Meaning |
|---|---|
| `059` | Run state: `0` standby, `1` self-check, `2` normal, `3` warning, `4` fault |
| `101`–`102` | Warning bit words |
| `103`–`106` | Fault bit words |
| `182` | Battery temperature, 0.1 °C with an offset of 1000 (`1200` = 20.0 °C) |
| `183` | Battery voltage, 0.01 V |

### Writing to the Inverter

The firmware is read-only: it implements only function `0x03`. Writing needs function `0x10`. **Never write** register `055` (factory function test) or the factory and calibration blocks `297`–`310` and `376`–`389`.

Treat registers `020`–`058` and `200`–`299` as write-restricted too: they are settings that change grid protection, battery limits and operating mode (for example `043` power off, `044` factory reset, `051` grid standard, `240` factory PWM test). Do not write any of them without a reviewed plan.

Remote control registers, for later work (untested; absent from the main register table, so treat them with extra caution):

| Register | Purpose |
|---|---|
| `131` | Remote mode: `1` enter, `0` exit. No effect off-grid |
| `135` | Control target: `1` battery (DC side), `0` inverter AC input/output |
| `136` | Control type; only `3` (by SOC) is reported to work |
| `137` | `0` total power; per-phase control is reported not to work |
| `141` | Target SOC (battery control) |
| `142` | Power setpoint (AC control): negative = buy from grid, positive = feed to grid. Unit not stated; probably 0.1 % of rated power |

In remote mode the battery maximum charge and discharge currents (`210`, `211`) still limit battery power, but grid import may exceed the configured import limit (`036`). `141` has no effect in AC control, and `142` has none in battery control.

## Production Gates

The backend parser (`backend/protocol/TelemetryParser.cpp`) requires `battery_power_w` and `battery_soc_pct`. `pv_power_w`, `grid_power_w`, and `load_power_w` may be absent or `null`; the backend stores them as `NULL` and returns `null` through REST and WebSocket.

While a gate below is `false`, the firmware omits that field from the payload. It never fills a missing field with zero or an estimate. Battery SOC and battery power are published regardless of these gates.

**Current state: all three gates are `true` temporarily, and the registers are still UNCONFIRMED.** They were enabled by decision for the local beta, not after comparison with the inverter display. The published PV, grid, and load values may have the wrong scale, sign, or meaning. Candidate `172` (external grid CT) is the alternative to `169` for grid power.

| Field | Gate in `RegisterMap.h` | Register(s) used | Status |
|---|---|---|---|
| `pv_power_w` | `PV_POWER_VERIFIED` | `PV1_POWER` (186) + `PV2_POWER` (187) | Unconfirmed |
| `grid_power_w` | `GRID_POWER_VERIFIED` | `GRID_POWER` (169) | Unconfirmed |
| `load_power_w` | `LOAD_POWER_VERIFIED` | `LOAD_POWER` (178) | Unconfirmed |

All three are read as S16 watts with scale ×1. If verification shows a different register, scale, or sign, update `RegisterMap.h` (and `pollRegisters()` in `src/main.cpp` if the scale differs) before enabling the gate.

The backend does not yet define the sign convention for `grid_power_w` (see `docs/ui/telemetry-and-freshness.md`). The firmware publishes the register value as read.

## Verification Procedure

1. Keep `DIAGNOSTIC_MODE_ENABLED = true` in `include/Config.h` and open the serial monitor.
2. For each candidate, compare the printed raw/signed value with the inverter display (or the Deye app) under several conditions:
   - PV producing vs. night;
   - battery charging vs. discharging;
   - grid importing vs. exporting (if export is enabled);
   - low vs. high household load.
3. Record the confirmed register, scale, and sign in this document.
4. Set the corresponding gate in `RegisterMap.h` to `true`, rebuild, and confirm the field appears in the published payload on the broker.
