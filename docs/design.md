# The keeper's watch

## A single labour pool

Each site has one post. A worker in it learns one of three trades each night. Watch applies to all five towers, Craft to timber, stone and ink, and Provision to farms, fisheries and taverns. Each night of experience adds two percent to production or damage, up to six nights. The tavern's training strengthens its local aura by one percentage point per night. Swapping two people changes the forecast immediately.

At dawn the lamp supplies five timber, three stone and one food. A Woodcut next to pines and a Quarry next to stone each earn three extra units. A Cottage gives the same benefit to neighbouring Gardens. Taverns cover a radius of two plots and the strongest aura wins. A staffed tower fires 40 percent faster. Even a vacant tower still fights. The market has a settlement-wide daily allowance that increases with market tier.

Each keeper eats one food. A deficit reduces morale and stops arrivals. Food security restores morale and tower speed. With spare beds and at least 60 morale, keepers arrive after the meal. The colony can grow to 36. Seven voyage options open over the campaign. Only free keepers can sail. The cost is paid before departure, they keep eating while away and the forecast includes incoming cargo on the final night.

## A changing front

Each island has authored routes, a local rule, a signature spirit and a medal objective. The six regions introduce converging paths, trade and armour, storms, lean winters, regeneration and the final three-way approaches. The last encounter brings both leviathans. Daybreak events offer lasting choices between economic or defensive advantages. Tier III towers can specialize in power or reach. Lookouts and Furnaces face armour, while Mirrors and Arcs bypass it. Rime buys time for the other towers.

The combat model advances at 30 fixed steps per second. The tide forecast and actual wave use the same seed and generator. Pause freezes simulation and allows targeting. Automatic saves include the current formation, timers, focus target and an independent dawn snapshot. Saves are checksummed with a backup generation. Defeat offers a replay from the start of the same day. There is no paid continuation or real-time wait.

## Tests and tools

- `python3 tools/check.py` imports assets, starts the game, then runs each script in `tests/`. Tests use isolated profiles. The layout test checks 4:3 and 20:9 viewports, including the touch areas around all 104 plots. The touch test operates the actual controls through a complete first-island win, a defeat, saved combat and a separate fixture for the finale screen.
- `godot --headless --script tools/playtest.gd -- --commissions` runs all 24 islands with legal actions using a budget of two guild medals per earlier victory. It aims for all optional objectives and uses two of three abilities. Each result lists the lowest remaining light, final stores or goal progress, and simulated time. Add `--detail` to see purchases. Try `--no-skills`, `--difficulty=2` or a space-separated list of island numbers.
- `godot --headless --script tools/sound_check.gd` exercises the offline mix.
- To capture real frames, run `godot --headless --script tools/playtest.gd -- --frames 1 12 24` and then `godot --audio-driver Dummy --script tools/gallery.gd`. Images are saved under `build/gallery`.
- The map painter in `tools/isles.py` emits terrain and matching paths in `scripts/chart.gd`. The other sprite tools are `buildings.py`, `creatures.py` and `icons.py`. Regeneration needs Pillow and NumPy. The shipped art includes 42 building sprites, 12 eight-frame character sheets and 24 terrain paintings.
