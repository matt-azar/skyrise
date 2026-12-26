# Backlog

Work to do later. Remove an item once it is done.

## Find the memory leak

On December 25, 2026, the game ran dellpc out of memory and Linux killed it. It was using about 21 GB: 7 GB of RAM and 14.5 GB of swap. It had been running for up to 1 hour 40 minutes, and its log shows at least 14 floor loads.

A leak each time a floor is loaded or unloaded is the likely cause, but this is not proven.

- [ ] Ride between a few floors repeatedly in a separate copy of the game, with its own save. Log memory, object, node, resource and texture counts after each unload.
- [ ] Do the same while standing still on one floor, to rule out a leak that has nothing to do with loading.
- [ ] Find what holds the memory, and fix it.
- [ ] Repeat the ride and check that memory levels off.

Places to look:

- `load_floor` and `unload_floor` in `game/core/floor_manager.gd`.
- Static dictionaries and arrays in `game/`, which last until the game closes.
- The log repeats `Parameter "scenario" is null` from `_render_reflection_probe_step`. Reflection probes may be removed while Godot still draws them. No link to the memory use has been shown.
