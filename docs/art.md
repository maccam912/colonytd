# Making Croft

## The cover

The full illustration lives in [art/cover.png](../art/cover.png). I used the built-in ImageGen tool with the following prompt. Godot paints the type, grain ornaments, controls and drifting flecks over the illustration at runtime.

```text
Use case: illustration-story
Asset: A striking hand-painted landscape key art cover illustration for an original rural settlement management game, wide cinematic 2:1, goes behind a menu. No text, no lettering or borders.
Scene: Patchwork fields in the rolling English countryside at late-summer harvest under a kingfisher blue sky with big warm cream clouds. In the right foreground a charismatic stocky dark wild boar in three-quarter profile runs off to the right with an entire ripe red apple in its mouth, surprised and mischievous, scattering wheat, white cream tusks and wiry bristles. Behind it an open farm gate leads along a palisade into a little prosperous medieval farm village, warm white plaster cottages with timber beams and red roofs and golden thatch, a fantastic tall wooden windmill with sails on the hill in the right third, a distant little villager chasing, trees and golden fields. Dynamic perspective. The boar is the hero. Big enough and fully visible with breathing room.
Art direction: beautiful classic hand-printed British countryside railway poster, strong graphic silhouettes, elegant carved gouache linocut shapes and contrasting bands of light, subtle screenprint paper grain, exquisite stylised detail, ripe harvest gold, scarlet, forest green, peacock blue. Bold rather than photographic. Left 38 percent is a dark quiet foreground area of deep pine-green tree silhouette and shaded hillside reserved for large title and menu that will be added later. Main action grouped on right. No design elements or writing. Full bleed.
```

## The village

[The sprite generator](../art_tools/croft.py) draws the terrain tiles, buildings, townspeople, animals, intruders, icons and animation frames. [The print shop](../art_tools/printshop.py) draws the paper and enamel textures, barley ornaments and launcher icon. [The landscape renderer](../game/landscape.gd) composes the village in Godot, including weather, changes of season, daylight, walking, fields and milling.

Young Serif sets the headings. Atkinson Hyperlegible sets the work lists, tool descriptions and accounts. See the [Young Serif license](../assets/fonts/YoungSerif-OFL.txt), [Atkinson Hyperlegible license](../assets/fonts/atkinsonhyperlegible-OFL.txt) and [Godot notices](../assets/Godot.txt).

## The sound

[The Barley Mow](../art_tools/air.py) is an original instrumental waltz rendered into a looping score. [Sound generation](../art_tools/rural.py) contains the ElevenLabs prompts for the three countryside loops and twelve effects. All audio ships in Ogg Vorbis format. The game runs offline.

The following optional commands regenerate art, the score and missing sound files. The last command needs an `ELEVENLABS_API_KEY` environment variable and uses ElevenLabs credits for missing cues. The game and CI use the checked-in assets directly.

```sh
uv run art_tools/croft.py
uv run art_tools/printshop.py
uv run art_tools/air.py
uv run art_tools/rural.py
```
