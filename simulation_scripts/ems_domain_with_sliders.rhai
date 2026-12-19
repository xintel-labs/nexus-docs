// EMS Domain with Sliders, Feed the UI slider inputs into the EMS domain metrics, Layer 1 and 3 EMS Controller, device, Default no, Active Sliders yes
// NEXUS Software Version 0.1.0, SIM API Version 2, Test passed 19.12.2026
// -----------------------------------------------------------------------------
//
// A full demo script for an EMS domain with sliders:
//   * seeds the structured attributes so card summaries are populated;
//   * seeds the battery state of charge on the first tick;
//   * ramps the dispatched ActivePower toward the setpoint (respecting an EV
//     charger's minimum operating power and V2G export mode);
//   * steps the battery state of charge with the dispatched power.
//
// More technical explanation
// Seed structured attributes with a minimal valid value, so
// a virtual node's struct attributes — e.g. the EMS Domain's `Forecast` and
// `PowerAdjustmentCapability` — are populated for the card summaries even
// without a real producer. `set_struct` takes canonical JSON; the Matter
// adapter encodes it to TLV on read.
//
// Seed-once: skip any attribute the store already holds, so an
// operator write (the HTTP producer `PUT …/structured/…`) is never clobbered
// by the next tick. The sim is a *default* producer that yields to the
// operator.

set_status("RUN");
for entry in structs {
    if entry.present {
        continue;
    }
    if entry.data_type == "EnergyMeasurementStruct" {
        set_struct(entry.name, "{\"energy\": 0}");
    } else if entry.data_type == "CumulativeEnergyResetStruct" {
        set_struct(entry.name, "{}");
    } else if entry.data_type == "MeasurementAccuracyStruct" {
        set_struct(entry.name, "{\"measurementType\": 0, \"measured\": true, \"minMeasuredValue\": 0, \"maxMeasuredValue\": 0, \"accuracyRanges\": []}");
    } else if entry.data_type == "ForecastStruct" {
        set_struct(entry.name, "{\"forecastId\": 1, \"activeSlotNumber\": null, \"startTime\": 0, \"endTime\": 0, \"isPausable\": false, \"slots\": [], \"forecastUpdateReason\": 0}");
    } else if entry.data_type == "PowerAdjustCapabilityStruct" {
        set_struct(entry.name, "{\"powerAdjustCapability\": [], \"cause\": 0}");
    } else if entry.data_type == "PowerRangeAdjustStruct" {
        set_struct(entry.name, "{\"minPower\": null, \"maxPower\": null, \"cause\": 0, \"endTime\": 0}");
    } else if entry.data_type == "list" {
        set_struct(entry.name, "[]");
    } else {
        // Any other struct type (e.g. a tariff's `TariffInformationStruct`):
        // seed an empty object so the attribute has a value — the inspector
        // shows its schema — instead of rendering `—`.
        set_struct(entry.name, "{}");
    }
}
// Seed the simulated SOC on the first tick so batteries do not start empty
// (0 %), which is confusing in the demo. Only when unset/zero.
if tick == 1 {
    for entry in metrics {
        if entry.cluster == 47 && entry.attribute == 12 && entry.value <= 0.0 {
            set(entry.name, 60.0);
        }
    }
}
if has_power_setpoint && dispatch_active {
    // Drive ONE ActivePower port: the Battery Storage (0x0018 = 24) endpoint when
    // present, otherwise the only ActivePower on the node. Never the PV (0x0017)
    // or grid (0x0514) ports — driving all of them is what made every "Active
    // power" on a multi-port inverter move.
    let target = "";
    let count = 0;
    for entry in metrics {
        if entry.cluster == 144 && entry.attribute == 8 {
            count += 1;
            if entry.dtype == 24 {
                target = entry.name;
            }
        }
    }

    // EV chargers (loadpoints) are not inverters: they have a **minimum operating
    // power** `P_min_op` and, when their hardware floor is negative, a **V2G**
    // (export) mode. Resolve the power the charger can actually deliver for this
    // setpoint before ramping toward it:
    //   * Charging (`target > 0`): below `P_min_op` the charger cannot run, so it
    //     is off (0 W).
    //   * V2G (`target < 0`): only when the hardware floor is negative, and only
    //     above `P_min_op` — a 10 kW minimum starts feed-in only past 10 kW.
    //   * `target == 0`: off (0 W).
    // `uen` is present whenever `has_power_setpoint` is true, so this block is
    // safe to read it. Non-loadpoints keep the plain ramp (a battery legitimately
    // discharges on a negative setpoint).
    let is_loadpoint = uen.role == "loadpoint";
    let min_op = if is_loadpoint { uen.min_operating_power } else { 0.0 };
    let hw_min = if is_loadpoint { uen.hardware_min } else { 0.0 };
    let v2g = hw_min < 0.0;
    let eff = power_setpoint;
    if is_loadpoint {
        if power_setpoint > 0.0 {
            if min_op > 0.0 && power_setpoint < min_op {
                eff = 0.0;
            }
        } else if power_setpoint < 0.0 {
            if !v2g || (min_op > 0.0 && abs(power_setpoint) <= min_op) {
                eff = 0.0;
            }
        }
    }

    for entry in metrics {
        if entry.cluster == 144 && entry.attribute == 8 {
            if (target != "" && entry.name == target) || (target == "" && count == 1) {
                if is_loadpoint && eff == 0.0 {
                    // EV chargers switch off rather than ramp asymptotically to
                    // zero: drive the port straight to 0 (well within the two-tick
                    // budget the operator expects) instead of the 1/5-per-tick
                    // ramp, which only ever approached zero.
                    set(entry.name, 0.0);
                } else {
                    let delta = eff - entry.value;
                    set(entry.name, entry.value + delta / 5.0);
                }
            }
        }
    }
}
// Animate the battery SOC from the **dispatched** setpoint, not the measured
// ActivePower. The measured port lags the 5 s domain tick by the SIM2 ramp, so a
// flat ±1 %/s step kept moving after the law had already shut off and overshot
// past SPR (e.g. 57 → 41 %). Two refinements make it settle onto SPR:
//   * drive from `power_setpoint` (the authoritative command) and hold when it
//     is idle (`|p| < idle_w`), so SOC stops as soon as the law tapers to 0; and
//   * scale the step to |setpoint| when the slot is a float. An **integer** SOC
//     slot (BatPercentRemaining is usually Int64) truncates a fractional step
//     (0.13 % → 0) and would freeze, so those move a whole 1 %/tick while the
//     battery is actively dispatched.
// Sign is the load frame: `+` charge raises SOC, `−` discharge lowers it. Clamped
// 0..100; the operator can still seed SOC via the toolbar slider (the sim steps
// from it). This is a demo approximation of SOC, not a physical energy model.
if has_power_setpoint && dispatch_active {
    let demo_ref_w = 3000.0; // full-power dispatch ≈ 1 %/tick (site demo knob)
    let idle_w = 120.0; // below this the law is at rest → hold SOC
    let p = power_setpoint;
    let p_abs = abs(p);
    if p_abs >= idle_w {
        // Fractional step for float slots; integer slots force 1.0 below.
        let frac = if p_abs >= demo_ref_w { 1.0 } else { p_abs / demo_ref_w };
        for entry in metrics {
            if entry.cluster == 47 && entry.attribute == 12 {
                let delta = if entry.data_type.starts_with("float") {
                    frac
                } else {
                    1.0
                };
                let soc = entry.value;
                let next = if p > 0.0 { soc + delta } else { soc - delta };
                // Clamp to the physical 0..100 % band without min()/max() (not
                // guaranteed in the Rhai stdlib) so a full/empty pack stays put.
                let clamped = if next < 0.0 {
                    0.0
                } else if next > 100.0 {
                    100.0
                } else {
                    next
                };
                set(entry.name, clamped);
            }
        }
    } else if uen.role == "battery" {
        // Idle battery: the EMS is not dispatching it (e.g. a BESS in a
        // non-congested, source-less load domain such as PDU-EVSE, where the
        // battery dispatch law idles at 0 W). Without this the pack freezes at
        // whatever SOC it last reached — typically the `min_reserve_soc` floor
        // (20 %), which looks like a dead battery in the demo. Instead run a
        // **slow sine walk around 50 %**, like the Victron in the HEMS domain, so
        // the pack visibly cycles. The EMS keeps reading this SOC; because the
        // domain is source-less and not congested it stays idle at 0 W, so the
        // walk does not fight the dispatch. An **actively dispatched** battery
        // (`|setpoint| >= idle_w`) takes the branch above and follows the EMS.
        let soc_target = 50.0 + 10.0 * sin(tick * 0.02);
        for entry in metrics {
            if entry.cluster == 47 && entry.attribute == 12 {
                // Ramp toward the target (≈10 %/tick) rather than snapping, so an
                // operator slider nudge is picked up and then slowly pulled back
                // to the setpoint range (the shell clears the operator latch for
                // the SOC so this ramp is allowed to win).
                let soc = entry.value;
                set(entry.name, soc + (soc_target - soc) * 0.1);
            }
        }
    }
}
