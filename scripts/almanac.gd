extends RefCounted
## The keeper's almanac. All costs and production use [timber, stone, food, ink].

const REGIONS = ["Briar Sound", "The Copper Keys", "Rainward", "Whitewater", "Violet Reach", "The Outer Bell"]
const JOURNAL = [
	"The mailboat has no mast. Someone cut it down to feed the last stove in Briar Sound. In the cabin, under a cup, a list of twenty-four lights gone dark. Your mother's handwriting.",
	"Beyond the sound, the water turns the colour of a penny. We find the first of Mother's sounding bells here, still humming. The things we call spirits are answering it.",
	"The rain has soaked through three layers of oilcloth. Still legible on the back of the chart is a correction. Every tower points a fraction inland. Every beam is meant to meet another.",
	"We try the new alignment. A band of pale light slips under the ice. For the first time, a shape in the water turns away from us and swims towards the open sea.",
	"Mother left her coat in the inn. Inside it we find a page of music, twenty-four notes long. The lights are a way home for the things in the deep. We have been playing half a song.",
	"We hear her on the wire at last. The outer bell is cracked. She has held it together with fishing line through a winter and a summer. Four lights left. We can take her watch."
]
const ENDING = "The lamps strike together. For a minute the sea is full of stars going home. A long shape bows beneath the last pier and the broken bell falls silent. At sunrise Mother comes ashore with a pail of herring. She stays for breakfast."
# Name, nights, island rule, optional commission, quota, signature creature, log
const ISLES = [
	[
		"Wickhaven",
		8,
		"shelter",
		"people",
		7,
		"wisp",
		"Our first home. Follow the sandy track from the surf to the unlit lamp."
	],
	[
		"Acorn Bay",
		11,
		"pine",
		"food",
		36,
		"eel",
		"The boatwrights want full nets for the crossing. A swift current brings needle eels."
	],
	[
		"Plover Rock",
		12,
		"basalt",
		"tower",
		3,
		"crab",
		"The old quarry is open again. Put the stone to work above the tide line."
	],
	[
		"The Two Piers",
		14,
		"twin",
		"lamp",
		3,
		"shell",
		"A second tide rolls in from the south. Cover both piers where their tracks meet."
	],
	[
		"Guilder",
		14,
		"trade",
		"trade",
		5,
		"split",
		"A crew of tinkers offers to turn surplus into supplies. Look for their striped awning."
	],
	[
		"Maple Hook",
		15,
		"harvest",
		"people",
		12,
		"jelly",
		"An old cider press still turns on the hill. The pink lights mend their companions."
	],
	[
		"Kiln Island",
		15,
		"kiln",
		"stone",
		52,
		"crab",
		"Black iron sand clings to everything here. A bright lens can cut through it."
	],
	[
		"Stag Narrows",
		16,
		"rush",
		"ink",
		24,
		"skate",
		"The fast water carries a low cloud of skates. Save the ferry's charts."
	],
	[
		"Oyster Steps",
		16,
		"shoal",
		"food",
		80,
		"split",
		"The oyster beds are crowded. When a bloom breaks, two smaller lights take its place."
	],
	[
		"Whistle Key",
		16,
		"wind",
		"tower",
		6,
		"eel",
		"A whistle in the grass announces each squall. Even a weak gale bends the light."
	],
	[
		"Tern Island",
		17,
		"books",
		"learn",
		5,
		"jelly",
		"The schoolhouse washed ashore intact. Its library is ours to finish."
	],
	[
		"Rain's End",
		18,
		"squall",
		"lamp",
		3,
		"brute",
		"Three paths through one drowned town. They all pass under the old watch."
	],
	[
		"Saltglass",
		17,
		"ice",
		"people",
		14,
		"shell",
		"The village sleeps under salt frost. Our mirrors sing in this cold."
	],
	[
		"The Rookery",
		18,
		"lean",
		"food",
		50,
		"skate",
		"Hungry rooks take their share of every meal. The kitchen needs extra hands."
	],
	[
		"Frost Ferry",
		18,
		"winter",
		"trade",
		7,
		"brute",
		"Ice has closed the harbour. Plant hardy roots to carry us through the freeze."
	],
	[
		"Knuckle Reef",
		19,
		"armour",
		"tower",
		8,
		"crab",
		"The crabs carry plates of ice on their backs. Aim for the gaps, or burn through."
	],
	[
		"Lavender",
		18,
		"bloom",
		"ink",
		42,
		"jelly",
		"A rare algae lights the inlets. Its strange perfume quickens the pulse of the shoal."
	],
	[
		"Late September",
		19,
		"dusk",
		"learn",
		6,
		"split",
		"Here sunset lasts until dawn. The brass instruments collect the last of the light."
	],
	[
		"Orchid Strand",
		19,
		"wild",
		"people",
		17,
		"eel",
		"Overgrown orchards shelter the old families. A boat arrives with every turning tide."
	],
	[
		"The Deep Inn",
		20,
		"siren",
		"lamp",
		3,
		"brute",
		"The taproom rings like a tuning fork. The whole island keeps time."
	],
	[
		"North of Maps",
		20,
		"fog",
		"tower",
		9,
		"skate",
		"The beams vanish at arm's length. Choose your bends carefully."
	],
	[
		"Hush",
		20,
		"quiet",
		"stone",
		85,
		"shell",
		"No echo returns from the cliffs. The lamp must work twice as hard to call the tide."
	],
	[
		"Mother's Watch",
		21,
		"eclipse",
		"food",
		100,
		"split",
		"One last supply ship for the watch. The darkest water hides the fiercest brood."
	],
	[
		"Bell's End",
		24,
		"last",
		"learn",
		7,
		"brute",
		"Twenty-three lights behind us. Hold all three approaches until the final note rings out."
	]
]
const RULES = {
	"shelter": "Calm water. Extra stores and softer tides.",
	"pine": "Woodcutters bring in 3 extra timber.",
	"basalt": "Each quarry yields 3 extra stone.",
	"twin": "Two arrivals per dawn if beds are free.",
	"trade": "Market trades cost half the usual stock.",
	"harvest": "Gardens grow 4 extra food.",
	"kiln": "Crabs and shells take 25% less physical damage.",
	"rush": "All spirits travel 12% faster.",
	"shoal": "Fisheries yield 5 extra food.",
	"wind": "Gales every second night. Range falls 15%.",
	"books": "Observatories produce double ink.",
	"squall": "Every third night brings a second rush.",
	"ice": "Frost spires deal double damage.",
	"lean": "Rooks eat 4 extra food each dawn.",
	"winter": "Fisheries produce half their normal haul.",
	"armour": "All spirits resist 25% of physical damage.",
	"bloom": "All spirits slowly regenerate health.",
	"dusk": "Sun mirrors deal 40% more damage.",
	"wild": "Double immigration. Gardens yield 3 extra food.",
	"siren": "Inns give double support to nearby towers.",
	"fog": "Permanent mist reduces all ranges by 15%.",
	"quiet": "Keeper abilities recharge 40% slower.",
	"eclipse": "Every fourth tide brings a leviathan.",
	"last": "Every fourth tide brings a leviathan. Final duet."
}
const GOALS = {
	"people": "Residents",
	"food": "Food in store",
	"tower": "Tier III towers",
	"lamp": "Lamp tier",
	"trade": "Market trades",
	"stone": "Stone in store",
	"ink": "Ink in store",
	"learn": "Discoveries"
}
const BUILD = {
	"bow": ["Lookout", [12, 3, 0, 0], "Fast single shots. Best on a long bend."],
	"frost": ["Rime", [12, 9, 0, 0], "Chills a cluster for 2 s. Slowed spirits take longer to pass."],
	"burst": ["Furnace", [16, 12, 0, 0], "Slow volleys hit a whole pack. Weak against armour."],
	"spark": ["Arc", [20, 14, 0, 3], "Lightning jumps between nearby spirits. Ignores armour."],
	"sun": ["Mirror", [18, 16, 0, 4], "Focused light pierces armour. Excels against leviathans."],
	"house": ["Cottage", [10, 3, 0, 0], "Room for 3 more. New keepers come at dawn if fed."],
	"wood": ["Woodcut", [8, 2, 0, 0], "Makes timber. Bonus beside a pine grove."],
	"stone": ["Quarry", [11, 2, 0, 0], "Digs stone. Bonus beside a crag."],
	"fish": ["Fishery", [9, 3, 0, 0], "Large catch. Build on a coastal plot."],
	"garden": ["Garden", [7, 1, 0, 0], "Grows food inland or by the sea. Bonus beside a cottage."],
	"school": ["Star loft", [16, 8, 0, 0], "Makes ink for discoveries and advanced towers."],
	"inn": ["Tavern", [17, 9, 6, 0], "Boosts harvests and damage within 2 plots. Inns do not stack."],
	"market": ["Market", [9, 5, 0, 0], "Swap goods during daylight. Higher tiers give better rates."],
	"lamp": ["Lighthouse", [0, 0, 0, 0], "A stronger lamp adds 6 light, beds for 2 and a faster pulse."]
}
const TOWERS = ["bow", "frost", "burst", "spark", "sun"]
const JOBS = ["wood", "stone", "fish", "garden", "school", "inn"]
const TOWN = ["wood", "stone", "fish", "garden", "house", "school", "inn", "market"]
# Range, power, delay
const SHOT = {
	"bow": [2.45, 8, 0.65],
	"frost": [2.05, 6, 1.42],
	"burst": [2.3, 19, 1.95],
	"spark": [2.25, 13, 1.26],
	"sun": [3.05, 34, 1.55]
}
# Vitality, speed, light lost, name, field note
const FOES = {
	"wisp": [1.0, 0.9, 1, "Drift", "Light, unarmoured. Travels in flocks."],
	"crab": [1.75, 0.70, 2, "Ironclaw", "Shrugs off 40% of lookout and furnace hits."],
	"eel": [0.80, 1.48, 1, "Needle", "A sprinter. Slow a group with Rime."],
	"shell": [2.7, 0.56, 3, "Vault", "Heavy shell halves physical hits. Use light or arcs."],
	"jelly": [1.25, 0.84, 2, "Bell", "Mends nearby spirits every 3 seconds."],
	"split": [1.3, 0.8, 2, "Bloom", "Splits into two small drifts when defeated."],
	"skate": [1.33, 1.3, 2, "Glider", "Only half affected by Rime's chill."],
	"brute": [3.65, 0.68, 4, "Redback", "Strong. Enrages below half health."],
	"queen": [12.0, 0.56, 10, "Matriarch", "Calls little drifts to her side. Resists chill."],
	"wyrm": [14.0, 0.62, 12, "Bellwyrm", "Hard to slow. Surges forward every six seconds."]
}
const TECH = [
	["Double glazing", 6, "+15% damage from every tower."],
	["High ground", 7, "All towers gain half a plot of range."],
	["Icehouse", 5, "Every dawn brings 5 extra food."],
	["Carpentry", 6, "+3 timber and +3 stone every dawn."],
	["Resonance", 9, "Keeper abilities cool down 25% faster."],
	["Chain reaction", 10, "Arc jumps twice more. Furnace radius +35%."],
	["Polished glass", 12, "Mirrors and lookouts deal 25% more damage."],
	["Lampwick", 9, "Recover 2 light every dawn."]
]
const PERKS = [
	["Shipwright", "Start with +6 timber per rank."],
	["Mason", "Start with +4 stone per rank."],
	["Galley", "Start with +8 food per rank."],
	["Lighthouse guild", "+2 maximum light per rank."],
	["Head start", "+1 founding keeper and bed per rank."],
	["Night watch", "+4% tower damage per rank."],
	["Stargazers", "Start with +2 ink per rank."],
	["Spring tide", "Abilities recharge 6% faster per rank."]
]
# Each pair of changes is permanent for this settlement.
const EVENTS = [
	[
		"The wreck",
		"A small cutter runs aground with the dawn. We can float her again if we give up the cargo.",
		"Welcome two sailors and their bunks",
		"Salvage 22 timber and 12 stone"
	],
	[
		"A warm hearth",
		"The cooks want a house of their own. The scholars have their eye on the same roof.",
		"Public kitchen • +4 food each dawn",
		"Chart room • +2 ink each dawn"
	],
	[
		"Blue glass",
		"A whale brings up a perfect lens on its back. It will only fit one frame.",
		"Fit the lamp • +10 light and capacity",
		"Fit the towers • +12% damage"
	],
	[
		"Salt works",
		"The rock pools dry up in a day. We could put the old pans to use.",
		"Salt fish • 35 food and 8 ink",
		"Bake bricks • +4 stone each dawn"
	],
	[
		"A stranger's gift",
		"The last ferry leaves a case of finely tuned brass. There is enough for one guild.",
		"Long sights • +0.35 range",
		"Belltower • 18% faster ability cooldowns"
	],
	[
		"Tide school",
		"The children have learnt to follow footsteps in the shallows. What should they study next?",
		"Harvest signs • +3 wood and food each dawn",
		"Spirit marks • +10% damage"
	],
	[
		"Flying lanterns",
		"We can call for one more delivery before the fog closes in.",
		"Paper and ink • +18 ink",
		"Tools • 28 timber and 20 stone"
	],
	[
		"High water",
		"A spare watch has signed on for the last stretch. They stand waiting for orders.",
		"Keep the flame • +3 light each dawn",
		"Feed the fires • +15% damage"
	]
]
const NAMES = [
	"Ida",
	"Bo",
	"Mei",
	"Sol",
	"Ole",
	"Nell",
	"Wren",
	"Ru",
	"Hal",
	"Opal",
	"Milo",
	"Pip",
	"Etta",
	"Ren",
	"Lotte",
	"Ari",
	"Tess",
	"Joon",
	"Finn",
	"Bryn",
	"Teo",
	"Ivy",
	"Mika",
	"Noor",
	"Kip",
	"Asha",
	"Ray",
	"Elva",
	"Suri",
	"Anja",
	"Sky",
	"Kit",
	"Kay",
	"Paz",
	"Dawn",
	"Luz"
]

# Charter, nights away, crew, food packed, cargo, description. A new route
# appears on each chapter's chart. The last three bring back specialists.
const VOYAGES = [
	["Net the shallows", 1, 1, 0, [0, 0, 10, 0], "A safe fallback when the cupboards run low."],
	["Salvage yard", 2, 2, 6, [25, 17, 0, 0], "Strip the timbers from a stranded hull."],
	["The paper mill", 2, 1, 9, [0, 0, 0, 10], "Carry fresh ink home in sealed jars."],
	["Rescue ferry", 3, 2, 12, [0, 0, 0, 0], "Bring two new residents and their beds."],
	["Glass divers", 2, 2, 14, [0, 0, 0, 0], "Recover crystals to restore 12 light."],
	["Lantern school", 2, 3, 15, [0, 0, 0, 0], "Returning crew master all three trades."],
	["Choir of bells", 3, 3, 21, [0, 0, 0, 0], "Gain +10% tower power for this island."]
]
