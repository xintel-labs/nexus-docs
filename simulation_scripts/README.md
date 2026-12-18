# Simulation demo scripts

A collection of ready-to-use Rhai simulation scripts for NEXUS. Copy any script
into **Settings → Simulations** (the **Rhai script** field) and select it on a
device in **simulation** mode.

These files live outside `docs/` on purpose: `docs.page` only renders `.mdx`
pages under `docs/`, so this folder is the source of truth for the scripts and
is linked from the [Simulations](https://docs.page/xintel-labs/nexus-docs/simulations)
page.

| Script | What it does |
| --- | --- |
| `sine_walk.rhai` | Sine walk around each reading's nominal value (the default simulation). |
| `battery_ramp.rhai` | Ramps a UEN's ActivePower toward its setpoint and steps the state of charge. |
| `domain_input_generator.rhai` | Feeds an energy domain's physical inputs. |
| `ems_domain_with_sliders.rhai` | Full EMS-domain demo: struct seeding, ActivePower ramp, EV charger limits, state of charge. |
| `status_and_health.rhai` | Sets the status and raises an alarm by name. |
| `seed_struct.rhai` | Seeds a struct attribute once (guarded on `present`). |

See the [Simulations guide](https://docs.page/xintel-labs/nexus-docs/simulations)
for the full script API.
