// Sine walk around each reading's nominal value.
//
// This is the pattern behind the built-in "Default simulation". It drives every
// PLC-owned reading (direction == "plc_to_matter") with a slow sine wave.

let t = tick;
for entry in metrics {
    if entry.direction != "plc_to_matter" { continue; }
    let span = abs(entry.max - entry.min);
    let amplitude = if span / 4.0 < 10.0 { 10.0 } else { span / 4.0 };
    set(entry.name, entry.nominal + amplitude * sin(t * 0.35 + entry.attribute * 0.1));
}
