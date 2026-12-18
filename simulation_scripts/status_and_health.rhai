// Status and health by name.
//
// Sets the status by code and raises an alarm by name for part of each minute.

node.set_status("CURTAIL");
node.set_alarm("OverTemperature", tick % 60 < 10);
if node.alarms.contains("OverTemperature") {
    log("hot");
}
