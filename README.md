# Croft

Six neighbours take out a lease on a patch of farmland. You decide where to build, who does the work and which way the boars will come when the granary is full.

**[Download the latest Android APK](https://github.com/maccam912/colonytd/releases/latest)** · [First morning](docs/morning.png) · [Village roll](docs/elders.png) · [A theft in progress](docs/cargo.png)

![Autumn rain falling on a third-year village with fields, workshops and a palisade](docs/year3.png)

Croft is a single-player, offline colony game for Android. It runs in landscape. Choose a layout in Clover Vale, the Fens or High Tor, then choose how often and how hard the village will be pressed. You can keep three villages on the same device.

## A first spring

1. **Put food on the table.** Open **Build → Food**. A fishery needs two by two plots beside water. An orchard needs three by three plots on land. Tap a spot and confirm the order. Gatherers will clear trees and rocks before builders start.
2. **Organise the work.** Open **People**. Tap a number to cycle between normal, high, off and low priority for a trade. The line below it shows experience. Tap a name to see a person's friend, health, needs and skills or follow them through the village.
3. **Prepare for winter.** Use a windmill to grind grain and a bakehouse to make meals. Grow flax in a second field and put a weaver to work on winter cloth. Keep timber for heat. In **Stores** you can set production targets and see how food, population, morale and wood have changed.
4. **Leave a gap.** Tap **Defend** and watch the gold route as you place a palisade. Tap two endpoints to order a whole stretch. Wickets give your villagers shortcuts. Leave one public way to the food and put briars, snares and towers along it. A volunteer on watch gives up time at their usual job to improve a tower's reach and speed during a raid.

Drag to pan. Pinch to zoom. The home key centres the view. You can plan at a standstill, run at normal speed or accelerate to 3× or 8×. Village books pause the clock. The menu has a field guide, sound and motion controls, a raid warning setting and an option to rewind to dawn.

## The trip home

![A pack of wolves carrying food through the opening in a winter palisade](docs/incursion.png)

An intruder picks a stocked hall or granary. Boars and wolves want food. Thieves prefer coins and cloth. Bandits look for tools first. Move goods between stores or close a granary to deliveries to change what is worth visiting.

The pathfinder minimises the number of barriers crossed before comparing walking distance. **Any open route beats breaking a wall.** Water is impassable. Tower range, traps and slow ground do not deter a visitor from taking an otherwise short path. Ordinary buildings allow passage. Only finished palisades and wickets can force a breach.

A thief who reaches the store takes actual inventory and retraces the squares walked in, more slowly under the weight of the goods. If a builder finishes a barrier across that trail, the thief finds a way back to the same entry point. Scaring off a carrier recovers the load. Anything that crosses the boundary is lost. Check **Parish → Raids** for the reckoning.

## The five-year lease

Each day lasts three minutes at 1×. Ten days make a season. The earliest freehold takes 200 days, or ten hours of simulation at normal speed. Time spent planning, fast-forwarding and recovering from setbacks changes the length of a playthrough.

Build a market and fill town orders for the abbey, drovers and wharf. Each year opens a public project. After five winters the last deed calls for 30 residents, 50 orders, all five projects and the final payment. A missed deadline leaves the lease open. Once the villagers own the land, rent ends and play continues.

Croft installs as `dev.maccam912.croft` and starts fresh. The earlier [Lanternwake build 3001](https://github.com/maccam912/colonytd/releases/tag/build-3001) and its saves are separate.

## Run and verify

Install Git LFS and Godot 4.7. CI pins Godot 4.7.2. From a checkout, run the following.

```sh
git lfs install
git lfs pull
python3 tools/check.py
godot --headless --script tools/season.gd
godot
```

The checks import the project, start the main scene and exercise jobs, the economy, route planning, theft, save recovery and touch input. The five-year simulation uses seed 137 on Ordinary and places orders through the same game rules. Run it with `-- --snapshots`, then run `godot --script tools/gallery.gd` on a graphical desktop to capture the UI and campaign in `build/prints`.

The [Android workflow](.github/workflows/android.yml) tests and signs an ARM APK for each commit pushed to main. Build numbers use 1,000 times the workflow run number plus the position in the push. The [publisher](.github/scripts/publish.py) checks the digest, attaches the APK and SHA256SUMS.txt to a full release and keeps the highest published number marked Latest. The [verification workflow](.github/workflows/check.yml) also plays through the lease on pull requests or manual dispatch.

[Art, sound, generators and licenses](docs/art.md)
