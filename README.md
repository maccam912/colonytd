# Lanternwake

[**Download the latest signed Android APK**](https://github.com/maccam912/colonytd/releases/latest) · [All numbered builds](https://github.com/maccam912/colonytd/releases) · [Build status](https://github.com/maccam912/colonytd/actions/workflows/android.yml)

![The keeper looks out over the archipelago at dusk](docs/title.png)

Twenty-four lighthouses have gone dark. Your mother is keeping watch at the last one. Follow her chart, build a community on each island and find out why the spirits follow the lights.

Lanternwake is an offline, landscape Godot strategy game for ARM Android phones and tablets. Every keeper you send to sea or post in a tower is one fewer pair of hands in the village. Untimed mornings give you time to make those choices. Nights play out in real time with pause and double speed.

## Play

On the [release page](https://github.com/maccam912/colonytd/releases/latest), download the file named `Lanternwake-<build>.apk`. Open the APK on your Android device. Use later builds from the same repository to update in place and keep local saves. The game has no ads, accounts or in-app purchases.

- **Set sail** for Wickhaven. Place two Lookouts beside bends in the sandy trail. Tap a marked plot to see the firing circle and which keeper will take the post. Your founding crew already works a fishery and a woodcutting camp.
- **Build a colony.** Set a Quarry next to rocks and make room for newcomers with a Cottage. Tap a building to inspect it. You can assign the best available keeper automatically or use Crew to swap two people. They remember their training.
- **Watch the stores.** The shelf above the island shows expected net changes at dawn, including meals. Tap a supply or the captain’s message for the colony log. Send spare hands on voyages from the Harbour under Towers. A Star loft makes ink for discoveries and advanced towers.
- **Defend the light.** Check Next tide to learn what is coming. At night the little ship sails toward the sun as you clear the wave. Tap a spirit to direct fire, or tap a tower to change its priority. Still tide stops the wave, Quickfire accelerates your towers and Flare strikes a spot you choose. Each recharges independently.
- **Return home.** Open the gear menu to save and visit the island chart or rewind the current morning. Every island has a separate save. An interrupted night resumes paused. Sound, music, hints and motion are adjustable.

![The settlement at Wickhaven before the eighth night](docs/colony.png)

## The campaign

![The navigator’s chart of Briar Sound](docs/chart.png)

Six chapters span 24 settlements and 405 nights. Each region opens with one landing. Clear the next two islands in either order to unlock the fourth. Spend medals on eight guild upgrades for new voyages. You can refund them freely. Win an island to continue in endless mode with that settlement intact.

Each island awards up to three medals for survival, finishing at or above 75% light and meeting a local colony goal. Replays preserve previous medals. Calm, Keeper and Tempest difficulty are available on every island. Tempest victories and endless records are tracked separately.

![The Bellwyrm arrives at Rain's End in a squall](docs/night.png)

The campaign targets about ten hours on Keeper at normal speed. A deterministic playthrough with all 72 medals took about 365 simulated minutes of combat. Averaging another 35 seconds of planning per morning brings the total to ten hours. Reading, retries, strategic choices and double speed will change this. Human completion time has not been measured.

## Run from source

Install Git LFS, Godot 4.7.x and Python 3. The Android workflow uses Godot 4.7.2. All finished assets ship in the repository.

```sh
git lfs install
git clone https://github.com/maccam912/colonytd.git
cd colonytd
git lfs pull
git lfs fsck
python3 tools/check.py
godot --path .
```

On desktop, click in place of a tap. Space starts a night or pauses combat. Escape backs out of menus. Set `GODOT_BIN` if your Godot executable has a different name or path.

See the [design and testing notes](docs/design.md), [audio sources](docs/audio.md), [original interface art, Wharf typeface and title art prompt](docs/art.md) and [Android release process](docs/releases.md). The project includes the [Godot license](assets/Godot.txt) and the font licenses for [Young Serif](assets/fonts/YoungSerif-OFL.txt) and [Atkinson Hyperlegible](assets/fonts/atkinsonhyperlegible-OFL.txt).
