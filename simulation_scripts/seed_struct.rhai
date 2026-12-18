// Seed a struct once.
//
// The `structs` array carries a `present` flag. Guard on `!present` so the
// simulation seeds a struct only while it is absent and never clobbers an
// operator write.

for entry in structs {
    if entry.present { continue; }
    if entry.data_type == "ForecastStruct" {
        set_struct(entry.name, "{\"forecastId\": 1, \"slots\": []}");
    }
}
