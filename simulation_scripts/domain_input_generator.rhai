// Domain input generator.
//
// Feeds an energy domain's physical inputs. `domain.set` yields to an operator
// write, so a slider you move is left alone.

let t = tick;
domain.set("source_power", 2500.0 + 800.0 * sin(t * 0.1));
domain.set("domain_load", 1000.0);
domain.set("battery_charge_power", 500.0);
domain.set("battery_discharge_power", 0.0);
