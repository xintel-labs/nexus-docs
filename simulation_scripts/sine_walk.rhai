// Default simulation, Sine walk around each metric nominal value, global, Default yes, Active Sliders no
// NEXUS Software Version 0.1.0, SIM API Version 2, Test passed 19.12.2026
// -----------------------------------------------------------------------------

// Default simulation: sine walk around each metric's nominal value.
//
// OnOff (cluster 0x0006) is excluded: it is command-controlled (step 3,
// ADR-012) — the command reaction below owns it, so a plug stays at the last
// commanded value instead of flapping with the walk. A template that wants a
// freely simulated OnOff should author its own script.
let t = tick;
for entry in metrics {
    // OnOff (0x0006) is command-controlled; Solar (0x0017) is a physical input
    // we cannot animate ("we can't animate the sun"). Both keep their last value.
    if entry.cluster == 6 || entry.cluster == 23 {
        continue;
    }
    // Only PLC-owned readings (sensors) are sine-walked. Writable settings
    // (`bidirectional`) and Matter-owned inputs (`matter_to_plc`) keep their
    // last value: animating a setpoint is meaningless and would fight the
    // controller. `direction` comes from the adapter's `bindings[]`.
    if entry.direction != "plc_to_matter" {
        continue;
    }
    if entry.toggle {
        set(entry.name, if (t / 5) % 2 == 0 { 0.0 } else { 1.0 });
    } else {
        let span = abs(entry.max - entry.min);
        let is_float = entry.data_type.starts_with("float");
        let is_bool = entry.data_type == "bool";
        // Integer types truncate, so a sub-unit swing never changes the value.
        // Use a visible floor (10) when the declared range is too small; the
        // template's `sim` metadata is often a placeholder 0..1.
        let amplitude = if is_bool {
            1.0
        } else if is_float {
            let a = span / 4.0;
            if a < 1.0 { 1.0 } else { a }
        } else {
            let a = span / 4.0;
            if a < 10.0 { 10.0 } else { a }
        };
        let phase = t * 0.35 + entry.attribute * 0.1;
        set(entry.name, entry.nominal + amplitude * sin(phase));
    }
}

// Seed structured attributes with a minimal valid value so a controller can
// read them before a real producer exists. `set_struct` takes canonical JSON;
// the Matter adapter encodes it to TLV on read (ADR-007).
//
// Seed-once (ADR-037 §4): skip any attribute the store already holds, so an
// operator write (the HTTP producer `PUT …/structured/…`) is never clobbered
// by the next tick. The sim is a *default* producer that yields to the
// operator.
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

// React to fired commands (ADR-012, step 3). The FSM's sequence steps bump
// the command's trigger slot; the task delivers every newly fired command in
// `commands` (maps with `endpoint`, `cluster`, `command`). The OnOff cluster
// is simulated directly: On (0x01) sets the OnOff attribute to 1, Off (0x00)
// to 0 — so a sequence's feedback `metric:<ep>/6/0 == 1` observes the command
// taking effect.
for cmd in commands {
    if cmd.cluster == 6 {
        if cmd.command == 1 {
            set(cmd.endpoint.to_string() + "/6/0", 1.0);
        }
        if cmd.command == 0 {
            set(cmd.endpoint.to_string() + "/6/0", 0.0);
        }
    }
}

// Exercise the alarm bitmask: the Offline alarm (bit 0) for 10 ticks every
// 60. Warnings are not exercised — the Offline *warning* was a confusing
// doubling of the Offline alarm plus the OFFLINE status and is retired from
// the catalog (health_warning.csv bit 0 is reserved now).
set_alarm(0, t % 60 < 10);
set_status("RUN");
