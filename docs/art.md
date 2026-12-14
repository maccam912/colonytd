# Painting Lanternwake

The chart sits on a plank desk. Its island thumbnails use the same paintings as the playable terrain. During the day the keeper’s cabinet shows building sketches, costs and the next tide. At sunset the cabinet opens onto a night sky, the voyage from moon to sun and three controls for the watch. Selecting Quiet in settings holds the decorative motion still.

The hand-lettered title is a single sprite with a hanging lamp inside the L. Wharf is the small pixel typeface used for the counters, tabs and keys. Its source stores each row of ink as a byte. The lettering is drawn at two screen units per pixel for a nominal 24-unit label. Young Serif sets headings and Atkinson Hyperlegible sets reading text.

The finished assets are in Git LFS. To redraw the interface from the project root, run these scripts with [uv](https://docs.astral.sh/uv/). Godot imports the resulting textures and font on its next editor launch.

```sh
uv run tools/wordmark.py
uv run tools/wharf.py
uv run tools/portraits.py
uv run tools/cartography.py
uv run tools/joinery.py
```

The portrait set includes the captain at rest, blinking, worried and smiling, along with the navigator. The chart illustrations include the ship, compass rose, whale, waves and wyrm. The joinery script paints the wood, cloth, paper, brass hardware, sealing wax and two miniature lighthouse views. Godot keeps the carved edges and corner pins intact as the screens change size.

## Title illustration

The title illustration in assets/art/dusk.png was created with the built-in ImageGen tool. Prompt used

Use case: illustration-story
Asset type: landscape title screen artwork, extra wide 2:1
Primary request: beautiful intricate hand-crafted pixel art key art for a cozy yet adventurous lighthouse keeper game. A tiny keeper in a vivid saffron hood, back turned, holding a warm lantern stands on windswept grassy cliff on right foreground looking over an archipelago at twilight. On right third a tall charming ivory lighthouse with red stripes, lit gold beacon, multiple little scandinavian cottages with glowing windows, fir trees, little fishing jetty and a winding path, layered blue cliffs plunging into turquoise waves. Luminous translucent tiny mint jellyfish spirits drifting in on the waves. Warm peach crescent, immense deep blue and coral sunset cloudbanks behind. Full bleed, quiet dark navy open ocean and dark sky with BIG negative space across left 45 percent reserved for UI overlay. All subject interest on right. Strongly pixelated, intentional square pixel clusters like a deluxe 16 bit adventure game, gorgeous evocative lighting, painterly detailed, no gradients, no text, no logo, no UI, no letters, no borders.
