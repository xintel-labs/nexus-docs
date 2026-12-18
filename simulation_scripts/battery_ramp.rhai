// Battery ramp — the "EMS sliders" pattern.
//
// Keeps the device RUN, seeds the state of charge on the first tick, ramps
// ActivePower toward the dispatched setpoint, and steps the state of charge
// with the power sign.

node.set_status("RUN");

if tick == 1 && uen.soc <= 0.0 {
    uen.set_soc(60.0);
}

if uen.has_power_setpoint && uen.dispatch_active {
    uen.drive_toward(uen.power_setpoint);   // ~1/5 of the error per tick → ~5 s
}

if uen.active_power > 0.0 {
    uen.soc_step(1.0);
} else if uen.active_power < 0.0 {
    uen.soc_step(-1.0);
}
