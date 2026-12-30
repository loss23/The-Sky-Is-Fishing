extends RefCounted
## Mesh and particle helpers, plus the game's tables: fish, upgrades and days.

const BOSS_FISH: int = 99
## Things in a bag that aren't in the fish table
const CRAB: int = 100
const PRIZE: int = 101
const LEFTOVERS: int = 102
const FUSEFISH: int = 9
## The deep sea is the last map. Fish from this number on only live there.
const DEEP_MAP: int = 3
const FIRST_DEEP: int = 25
const JELLY: int = 30

## name, value, difficulty, colour, stripe colour, length, weight near shore, weight far out, shape, typical kg, only on day (0 = any),
## only on map (-1 = any), only in area (0 = any, otherwise the isle kind below)
## shapes: 0 fish, 1 boot, 2 puffer, 3 eel, 4 ray, 5 jelly, 6 seahorse, 7 squid, 8 nautilus
## Deep-sea fish with no weight can't be caught on a line. DIVE below says where to find them.
const FISH: Array = [
	["Soggy Boot", 1, 0.2, Color(0.36, 0.26, 0.2), Color(0.3, 0.2, 0.15), 0.8, 9.0, 4.0, 1, 0.9, 0, -1, 0],
	["Pond Minnow", 5, 0.3, Color(0.6, 0.78, 0.86), Color(0.4, 0.58, 0.7), 0.55, 38.0, 8.0, 0, 0.1, 0, -1, 0],
	["Sunny Gill", 8, 0.42, Color(1.0, 0.72, 0.2), Color(0.95, 0.45, 0.2), 0.7, 30.0, 14.0, 0, 0.4, 0, -1, 0],
	["Pinstripe Perch", 11, 0.5, Color(0.5, 0.75, 0.45), Color(0.12, 0.3, 0.22), 0.85, 20.0, 18.0, 0, 0.8, 0, -1, 0],
	["Grumpy Bass", 15, 0.62, Color(0.36, 0.55, 0.32), Color(0.2, 0.34, 0.22), 1.1, 12.0, 20.0, 0, 2.4, 0, -1, 0],
	["Butter Ray", 19, 0.7, Color(0.98, 0.86, 0.5), Color(0.85, 0.6, 0.3), 1.2, 6.0, 16.0, 4, 3.5, 0, -1, 0],
	["Ember Carp", 24, 0.8, Color(1.0, 0.4, 0.2), Color(1.0, 0.85, 0.75), 1.25, 4.0, 16.0, 0, 4.2, 0, -1, 0],
	["Noodle Eel", 28, 0.9, Color(0.35, 0.4, 0.62), Color(0.9, 0.75, 0.4), 1.5, 2.0, 11.0, 3, 2.2, 0, -1, 0],
	["Moon Koi", 40, 1.0, Color(0.92, 0.9, 1.0), Color(0.55, 0.45, 0.95), 1.35, 1.0, 9.0, 0, 5.5, 0, -1, 0],
	["Fusefish", 60, 0.6, Color(0.95, 0.3, 0.28), Color(0.25, 0.1, 0.12), 1.0, 2.0, 7.0, 2, 1.5, 0, -1, 0],
	["Fog Ghost", 34, 0.75, Color(0.82, 0.95, 0.95), Color(0.6, 0.8, 0.85), 1.2, 9.0, 16.0, 0, 1.1, 2, -1, 0],
	["Volt Eel", 38, 0.95, Color(0.95, 0.95, 0.35), Color(0.2, 0.35, 0.75), 1.6, 8.0, 16.0, 3, 3.0, 3, -1, 0],
	["Blood Snapper", 46, 1.0, Color(0.75, 0.1, 0.16), Color(0.2, 0.03, 0.08), 1.4, 8.0, 16.0, 0, 6.0, 4, -1, 0],
	["Glass Sturgeon", 62, 1.12, Color(0.6, 0.95, 0.95), Color(0.3, 0.65, 0.8), 1.8, 0.0, 5.0, 0, 14.0, 0, -1, 0],
	["The Mayor", 90, 1.22, Color(0.95, 0.78, 0.28), Color(0.55, 0.32, 0.12), 2.0, 0.0, 3.0, 0, 21.0, 0, -1, 0],
	["Lantern Trout", 26, 0.75, Color(0.95, 0.6, 0.25), Color(1.0, 0.9, 0.5), 1.15, 4.0, 14.0, 0, 2.8, 0, 0, 0],
	["Frost Pike", 27, 0.8, Color(0.6, 0.82, 0.98), Color(0.95, 0.98, 1.0), 1.35, 4.0, 14.0, 0, 4.0, 0, 1, 0],
	["Disco Ray", 27, 0.78, Color(0.95, 0.4, 0.8), Color(0.3, 0.9, 0.95), 1.2, 4.0, 14.0, 4, 3.2, 0, 2, 0],
	["Wreck Grouper", 38, 0.9, Color(0.5, 0.4, 0.3), Color(0.8, 0.66, 0.4), 1.6, 26.0, 26.0, 0, 9.0, 0, -1, 1],
	["Berry Bream", 22, 0.6, Color(0.75, 0.25, 0.5), Color(0.98, 0.7, 0.8), 1.0, 26.0, 20.0, 0, 1.4, 0, -1, 2],
	["Trench Lurker", 58, 1.05, Color(0.16, 0.14, 0.3), Color(0.3, 0.95, 0.85), 1.7, 16.0, 22.0, 3, 11.0, 0, -1, 3],
	["Old Coin-Eye", 120, 1.2, Color(0.3, 0.45, 0.5), Color(1.0, 0.82, 0.3), 2.2, 1.0, 5.0, 0, 34.0, 0, -1, 3],
	["Spring Salmon", 30, 0.72, Color(1.0, 0.55, 0.5), Color(0.95, 0.85, 0.8), 1.25, 24.0, 22.0, 0, 4.5, 0, -1, 4],
	["Idol Fish", 44, 0.88, Color(0.3, 0.72, 0.6), Color(1.0, 0.82, 0.35), 1.2, 22.0, 22.0, 0, 5.0, 0, -1, 5],
	["Pirate Perch", 36, 0.8, Color(0.45, 0.35, 0.6), Color(0.9, 0.3, 0.3), 1.15, 24.0, 22.0, 0, 3.6, 0, -1, 6],
	["Flying Herring", 20, 0.6, Color(0.45, 0.72, 0.95), Color(0.9, 0.95, 1.0), 0.9, 30.0, 22.0, 0, 0.6, 0, 3, 0],
	["Sunset Mahi", 34, 0.82, Color(1.0, 0.62, 0.25), Color(0.2, 0.75, 0.65), 1.5, 14.0, 26.0, 0, 9.0, 0, 3, 0],
	["Thunder Tuna", 48, 0.95, Color(0.24, 0.32, 0.55), Color(0.95, 0.85, 0.35), 1.7, 6.0, 26.0, 0, 24.0, 0, 3, 0],
	["Sailcloth Marlin", 75, 1.12, Color(0.2, 0.3, 0.72), Color(0.75, 0.85, 1.0), 2.2, 3.0, 26.0, 0, 60.0, 0, 3, 0],
	["Clown Captain", 18, 0.4, Color(1.0, 0.5, 0.18), Color(1.0, 0.98, 0.94), 0.7, 0.0, 0.0, 0, 0.3, 0, 3, 0],
	["Parasol Jelly", 26, 0.5, Color(1.0, 0.6, 0.85), Color(1.0, 0.85, 0.95), 1.1, 0.0, 0.0, 5, 0.8, 0, 3, 0],
	["Cathedral Angelfish", 36, 0.65, Color(0.3, 0.4, 0.95), Color(1.0, 0.85, 0.3), 1.0, 0.0, 0.0, 0, 1.6, 0, 3, 0],
	["Teacup Seahorse", 44, 0.55, Color(1.0, 0.8, 0.35), Color(0.9, 0.45, 0.4), 0.8, 0.0, 0.0, 6, 0.2, 0, 3, 0],
	["Lantern Squid", 54, 0.85, Color(0.85, 0.25, 0.35), Color(0.4, 1.0, 0.85), 1.3, 0.0, 0.0, 7, 5.0, 0, 3, 0],
	["Gulper", 66, 1.0, Color(0.14, 0.12, 0.22), Color(0.95, 0.35, 0.5), 1.8, 0.0, 0.0, 3, 8.0, 0, 3, 0],
	["Clockwork Nautilus", 80, 0.9, Color(0.95, 0.75, 0.5), Color(0.6, 0.25, 0.2), 1.1, 0.0, 0.0, 8, 3.0, 0, 3, 0],
	["Ghost Coelacanth", 115, 1.1, Color(0.4, 0.55, 0.75), Color(0.85, 0.95, 1.0), 1.9, 0.0, 0.0, 0, 45.0, 0, 3, 0],
	["The Old Admiral", 170, 1.2, Color(0.75, 0.2, 0.22), Color(1.0, 0.82, 0.35), 2.3, 0.0, 0.0, 0, 70.0, 0, 3, 0],
]

## Fish for the harpoon: [fish, shallowest, deepest, how common, hits needed]
const DIVE: Array = [
	[29, 3.0, 13.0, 30.0, 1],
	[30, 4.0, 26.0, 20.0, 1],
	[31, 8.0, 24.0, 22.0, 1],
	[32, 9.0, 27.0, 14.0, 1],
	[33, 18.0, 40.0, 18.0, 2],
	[34, 26.0, 58.0, 14.0, 2],
	[35, 24.0, 48.0, 10.0, 2],
	[36, 33.0, 62.0, 8.0, 3],
	[37, 46.0, 62.0, 9.0, 3],
]

## Metres each diving suit can take, and seconds of air for each tank
const SUIT_DEPTH: Array = [14, 28, 44, 72]
const TANK_AIR: Array = [30.0, 55.0, 80.0, 105.0]

## The people of the deep sea: [name, isle (0 = home), direction, distance from its middle, what they say when there's nothing to do]
const FOLK: Array = [
	["Nell", 0, 0.0, 0.0, "Go and see something new. I'll have the lamp on."],
	["Barnacle Jo", 1, 2.5, 5.2, "She was a good ship. She makes a better reef."],
	["Moss", 2, 1.0, 3.2, "Slow down. The tide does."],
	["Dr. Fathom", 4, 2.6, 4.2, "Eight arms and I still can't find my pencil."],
]

## Quests: [who asks, title, the ask, the thanks, kind, target, how many, coins, upgrade given, quests needed first, short goal]
## kinds: far (metres from home), chart (new islands), depth (metres), kinds (different deep-sea fish), any (fish), catch (one fish), find (a relic), sink (pirates), deliver (cargo), whale (photos)
const QUESTS: Array = [
	[0, "Getting Your Feet Wet", "Swim off the dock and press C to dive. Go down eight metres, and come back in one piece.", "See? Same water, longer drop. Spend this at the Dive Shop.", "depth", 0, 8, 60, "", [], "Dive to 8 m"],
	[0, "New Water, New Fish", "Nobody has written these fish down in thirty years. Bring me four kinds I've never seen.", "I'll need a bigger book.", "kinds", 0, 4, 90, "tank", [0], "Catch 4 kinds of deep-sea fish"],
	[0, "What It Was Guarding", "Something very big keeps circling the trench. Go to the very bottom and find out why.", "Little ones. Of course.", "depth", 0, 60, 600, "", [5, 8, 11], "Reach the bottom of the Trench"],
	[1, "The Captain's Compass", "My ship is in two halves. I live in this one. My compass is in the other.", "Still points at the bar. Good compass.", "find", 0, 1, 90, "", [], "Find the compass in the sunken ship"],
	[1, "The Bell of the Long Regret", "On quiet nights I can hear her bell, down past the bow. I'd sleep better if you brought it up.", "Oh, that's worse. Now it's louder. Thank you, though.", "find", 1, 1, 130, "", [3], "Bring up the ship's bell"],
	[1, "Settling an Argument", "I once told a man there are marlin out here with sails you could sleep under. Prove me right. Use a rod.", "Ha! I'm writing to him. He'll be furious.", "catch", 28, 1, 180, "", [4], "Land a Sailcloth Marlin"],
	[3, "Soft Science", "I study jellies. They sting, I say ow, and we learn very little. Three samples, please. Don't touch them.", "Marvellous. Ow. Marvellous.", "catch", 30, 3, 90, "", [], "Harpoon 3 Parasol Jellies"],
	[3, "Reading Light", "Lantern Squid blink in sentences. Bring me two, so they have somebody to talk to.", "They're arguing. It's wonderful! Take these flippers. I have too many feet for them.", "catch", 33, 2, 130, "fins", [6], "Harpoon 2 Lantern Squid"],
	[3, "It Shouldn't Exist", "The Ghost Coelacanth has been extinct for sixty million years. I saw one on Tuesday.", "I've checked twice. It's rude, but it's real.", "catch", 36, 1, 260, "", [7], "Harpoon a Ghost Coelacanth"],
	[2, "Supper for Six", "There are six of us in this shell. Long story. Six fish, please. Any sort.", "One each. You counted right. Most don't.", "any", 0, 6, 70, "", [], "Catch 6 fish"],
	[2, "Tiny Horses", "There are little horses down in the kelp. I'd like two, for company.", "I've named them both Kevin.", "catch", 32, 2, 110, "", [9], "Harpoon 2 Teacup Seahorses"],
	[2, "The Lost Idol", "There's a drowned town, all steps and arches. They left a little stone fish behind. It should be somewhere dry.", "Somebody carved this by lamplight. They were waiting for a boat too.", "find", 2, 1, 240, "", [10], "Find the stone fish in the drowned town"],
	[0, "Off the Edge", "The chart stops here. The sea doesn't. Sail five hundred metres out and see what's there.", "More of it? Good. I was worried it ran out.", "far", 0, 500, 100, "", [], "Get 500 m from home"],
	[1, "New Names on the Map", "Nobody's drawn those far islands. Set foot on five of them and I'll do the lettering.", "That's not how you spell 'knuckle', but it's too late now.", "chart", 0, 5, 160, "", [12], "Land on 5 uncharted islands"],
	[3, "How Far Does It Go?", "I have a theory that the sea has no edge. Go two thousand metres out and check for one.", "No edge! Wonderful. Nobody will ever read this paper.", "far", 0, 2000, 320, "", [12], "Get 2,000 m from home"],
	[1, "Bad Company", "There are pirates out past the chart. Pigs, mostly. Get behind a cannon and sink one for me.", "One less. The sea smells better already.", "sink", 0, 1, 220, "", [12], "Sink a pirate ship"],
	[0, "Special Delivery", "The far villages only get their post when somebody sails it there. Would you take three loads?", "They wrote back! It just says 'more socks'.", "deliver", 0, 3, 180, "", [12], "Deliver 3 loads of cargo"],
	[3, "Say Cheese", "Something enormous sings under my station at night. When it comes up to breathe, take its picture.", "Look at that face! It's mostly face.", "whale", 0, 1, 140, "", [12], "Photograph a whale (P)"],
]

const RELICS: Array = ["The Captain's Compass", "The Ship's Bell", "The Stone Fish"]

## key: [name, what it does, first price, highest level]
const UPGRADES: Dictionary = {
	"line": ["Braided Line", "Line strains 12% slower", 50, 3],
	"reel": ["Brass Reel", "Reel in 15% faster", 50, 3],
	"knife": ["Pocket Knife", "Cut free of the sky faster", 40, 2],
	"boots": ["Quick Boots", "Move 10% faster", 35, 2],
	"coat": ["Oilskin Coat", "Lose warmth 25% slower", 40, 2],
	"lunch": ["Lunch Box", "Get hungry 20% slower", 40, 2],
	"motor": ["Outboard Motor", "Boats go 20% faster", 45, 2],
	"pit": ["Stone Fire Pit", "The fire burns 25% slower", 35, 2],
	"basket": ["Bigger Basket", "Carry 8 more fish", 45, 2],
	"tank": ["Air Tank", "25 more seconds underwater", 60, 3],
	"suit": ["Diving Suit", "Dive much deeper without getting crushed", 80, 3],
	"fins": ["Flippers", "Swim 15% faster underwater", 50, 2],
	"spear": ["Harpoon Gun", "Reaches 4 metres farther", 60, 2],
	# For ships, from the shipwrights on the far islands.
	"plate": ["Iron Plating", "20% of hits and gales bounce off", 130, 3],
	"guns": ["Heavy Cannons", "Each shot does one more damage to pirates", 170, 2],
	"loader": ["Powder Racks", "Cannons reload 25% faster", 110, 2],
	"ram": ["Brass Ram", "Hit pirates bow first at speed for three damage", 240, 1],
	"pump": ["Bilge Pump", "Clears the hold even while she's leaking", 100, 2],
	"sails": ["More Sail", "Your ship goes 12% faster", 120, 3],
	"trawl": ["Wide Net", "The trawl net holds 5 more fish", 110, 2],
	"ice": ["Ice Chest", "Trawled fish that don't fit your bag sell at full price", 180, 1],
	"nest": ["Crow's Nest", "See 40% farther on the round map", 90, 2],
	"lamp": ["Searchlight", "Lights up the sea ahead of the ship", 90, 1],
	"beds": ["Feather Beds", "Bunks and benches heal faster", 70, 2],
}

## key: [text, amount needed, pay, first day, grows with crew size]
const JOBS: Dictionary = {
	"count": ["Catch %d fish", 10, 25, 1, true],
	"kinds": ["Catch %d different kinds", 5, 30, 1, false],
	"bubbles": ["Catch %d from bubbling water", 3, 30, 1, true],
	"haul": ["Put %d worth of fish away", 50, 30, 1, true],
	"greedy": ["Ride a sky prize up to %d", 65, 35, 1, false],
	"huge": ["Land %d huge fish", 2, 35, 2, true],
	"prime": ["Catch %d worth 25 or more", 3, 40, 2, true],
	"gulls": ["Dodge %d thief gulls", 2, 30, 2, false],
	"visit": ["Visit %d far-off places", 3, 35, 1, false],
	"dig": ["Dig up %d treasures", 3, 30, 1, true],
	"sell": ["Sell a bag worth %d", 60, 25, 1, false],
	"salvage": ["Open %d crates at the wreck", 3, 25, 1, true],
	"abyss": ["Catch %d fish in the deep", 3, 40, 2, true],
	"cook": ["Cook %d meals", 2, 20, 1, true],
	"fuel": ["Feed the fire %d times", 3, 20, 1, true],
	"strikes": ["Dodge %d strikes from above", 4, 40, 3, true],
}

## name, quota, time between strikes, lanterns, line strain, how harsh survival is
const LEVELS: Array = [
	["Easy", 0.75, 1.4, 3, 0.88, 0.65],
	["Normal", 1.0, 1.0, 3, 1.0, 1.0],
	["Nightmare", 1.3, 0.7, 1, 1.12, 1.3],
]

## isles: [name, kind, direction in radians, distance]. Kinds: 1 wreck, 2 grove, 3 deep water,
## 4 hot spring, 5 shrine, 6 treasure beach.
## tint pulls every day's sky and water toward this map's own colours.
const MAPS: Array = [
	{
		"name": "Lantern Isle", "about": "Pine woods and calm water",
		"isles": [["The Broken Gull", 1, 0.75, 74.0], ["Bramble Rock", 2, 2.5, 80.0], ["The Deep", 3, 4.3, 92.0], ["Kettle Springs", 4, 1.65, 62.0], ["Owl Stones", 5, 3.4, 60.0], ["Cutlass Cay", 6, 5.4, 66.0]],
		"sand": Color(0.92, 0.79, 0.56), "grass": Color(0.3, 0.47, 0.2), "root": Color(0.16, 0.36, 0.16), "tip": Color(0.62, 0.82, 0.32),
		"leaves": [Color(0.2, 0.42, 0.27), Color(0.27, 0.5, 0.27), Color(0.4, 0.55, 0.22), Color(0.85, 0.5, 0.22)],
		"rock": Color(0.42, 0.41, 0.44), "tint": Color(1, 1, 1), "water": Color(0.02, 0.17, 0.25), "mix": 0.0, "chill": 0.0, "hunger": 1.0,
	},
	{
		"name": "Frostbite Bay", "about": "Snow, icebergs and bitter cold",
		"isles": [["The Frozen Whaler", 1, 5.5, 82.0], ["Snowberry Holm", 2, 0.8, 70.0], ["The Blue Hole", 3, 2.4, 94.0], ["Steaming Pools", 4, 1.65, 58.0], ["Rune Circle", 5, 3.5, 66.0], ["Lost Sledge Shore", 6, 4.45, 62.0]],
		"sand": Color(0.8, 0.86, 0.94), "grass": Color(0.9, 0.94, 0.99), "root": Color(0.55, 0.66, 0.72), "tip": Color(0.93, 0.97, 1.0),
		"leaves": [Color(0.35, 0.5, 0.48), Color(0.86, 0.92, 0.97), Color(0.6, 0.72, 0.72), Color(0.92, 0.95, 1.0)],
		"rock": Color(0.72, 0.86, 0.95), "tint": Color(0.55, 0.78, 0.95), "water": Color(0.03, 0.2, 0.32), "mix": 0.4, "chill": 0.3, "hunger": 1.0,
	},
	{
		"name": "Coral Lagoon", "about": "Warm shallows, palms and hungry work",
		"isles": [["The Sunken Parrot", 1, 2.3, 76.0], ["Mango Key", 2, 4.0, 72.0], ["The Drop-Off", 3, 0.8, 90.0], ["Bubble Baths", 4, 5.0, 60.0], ["Tiki Heads", 5, 3.15, 60.0], ["Skull Beach", 6, 5.95, 66.0]],
		"sand": Color(0.98, 0.92, 0.78), "grass": Color(0.42, 0.62, 0.24), "root": Color(0.2, 0.45, 0.16), "tip": Color(0.75, 0.92, 0.35),
		"leaves": [Color(0.25, 0.6, 0.28), Color(0.35, 0.68, 0.3), Color(0.5, 0.72, 0.25), Color(0.95, 0.45, 0.5)],
		"rock": Color(0.92, 0.5, 0.48), "tint": Color(0.35, 0.8, 0.88), "water": Color(0.02, 0.36, 0.42), "mix": 0.35, "chill": -0.2, "hunger": 1.25,
	},
	{
		"name": "The Deep Sea", "about": "Islands, quests and a very long way down",
		"isles": [["The Long Regret", 1, 0.75, 78.0], ["Mossback", 2, 2.3, 92.0], ["The Trench", 3, 4.1, 140.0], ["Fathom's Station", 4, 5.6, 96.0], ["The Singing Stones", 5, 3.15, 110.0], ["Castaway Key", 6, 1.5, 120.0], ["Far Palm", 2, 0.05, 150.0]],
		"sand": Color(0.96, 0.86, 0.68), "grass": Color(0.34, 0.56, 0.32), "root": Color(0.16, 0.4, 0.26), "tip": Color(0.62, 0.88, 0.5),
		"leaves": [Color(0.2, 0.5, 0.38), Color(0.28, 0.6, 0.4), Color(0.45, 0.62, 0.3), Color(0.95, 0.6, 0.35)],
		"rock": Color(0.38, 0.4, 0.5), "tint": Color(0.4, 0.72, 0.95), "water": Color(0.01, 0.16, 0.34), "mix": 0.3, "chill": -0.12, "hunger": 0.9,
	},
]

## Warmth lost each second on dry land, for each of the five kinds of day
const CHILL: Array = [0.25, 0.55, 0.9, 0.5, 0.65]

## name, about, price, extra cast metres, line strain, reel speed, fish worth, colour
const RODS: Array = [
	["Bamboo Rod", "Your first rod", 0, 0.0, 1.0, 1.0, 1.0, Color(0.72, 0.58, 0.32)],
	["Long Caster", "Casts 8 metres farther", 70, 8.0, 1.0, 1.0, 1.0, Color(0.2, 0.62, 0.75)],
	["Iron Rod", "Line strains 25% slower", 100, 0.0, 0.75, 1.0, 1.0, Color(0.42, 0.46, 0.55)],
	["Quicksilver", "Reels 30% faster", 130, 3.0, 1.0, 1.3, 1.0, Color(0.8, 0.88, 1.0)],
	["Golden Rod", "Fish are worth 25% more", 200, 3.0, 0.9, 1.0, 1.25, Color(1.0, 0.78, 0.25)],
]

## name, about, price, wait, extra rarity, chance of a huge fish, hides you from the shark, colour
const LURES: Array = [
	["Plain Worm", "It's a worm", 0, 1.0, 0.0, 0.2, false, Color(0.85, 0.5, 0.5)],
	["Silver Spinner", "Fish bite 35% faster", 40, 0.65, 0.0, 0.2, false, Color(0.8, 0.86, 0.95)],
	["Glow Grub", "Rarer fish bite", 70, 1.0, 0.28, 0.2, false, Color(0.45, 1.0, 0.75)],
	["Giant Frog", "Huge fish twice as often", 90, 1.0, 0.05, 0.42, false, Color(0.45, 0.75, 0.3)],
	["Shark Bell", "The shark leaves your line alone", 80, 1.0, 0.0, 0.2, true, Color(1.0, 0.6, 0.3)],
	["Royal Fly", "Faster bites, rarer fish", 150, 0.75, 0.25, 0.25, false, Color(0.75, 0.4, 0.95)],
]

## name, about, price, speed, steering, seats, size, seat height, how high it can climb
const BOATS: Array = [
	["Old Dinghy", "Honest and slow", 0, 8.5, 1.2, 4, 1.0, 0.2, -0.45],
	["Swan Boat", "The shark is scared of swans", 80, 8.0, 1.3, 2, 1.0, 0.25, -0.45],
	["Red Rocket", "Very fast, seats two", 130, 16.0, 1.4, 2, 1.0, 0.2, -0.45],
	["The Stout Trawler", "A real ship. Walk the deck, steer from the wheelhouse, and go below to warm up and cook", 170, 10.0, 0.6, 5, 1.3, 0.35, -1.1],
	["Hovercraft", "Glides right up onto beaches", 220, 12.5, 1.6, 3, 1.0, 0.45, 0.35],
	["The Gilded Hog", "The same ship in solid gold. Very fast, completely unnecessary", 500000, 18.0, 0.85, 5, 1.3, 0.35, -1.1],
]

## name, icon, where it stands around the island, awning colour, goods as [kind, id]
const STORES: Array = [
	["FISH MARKET", "food", 1.07, Color(0.25, 0.62, 0.75), [["sell", ""]]],
	["LURES & BAIT", "up_lure", 1.98, Color(0.3, 0.72, 0.55), [["lure", 1], ["lure", 2], ["lure", 3], ["lure", 4], ["lure", 5], ["call", 1], ["call", 2], ["call", 3]]],
	["OUTFITTER", "up_coat", 2.74, Color(0.92, 0.7, 0.28), [["up", "coat"], ["up", "boots"], ["up", "knife"], ["up", "lunch"], ["up", "pit"], ["up", "basket"], ["meal", ""], ["kit", ""], ["logs", ""], ["pot", ""]]],
	["ROD SHOP", "up_rod", 5.12, Color(0.85, 0.36, 0.32), [["rod", 1], ["rod", 2], ["rod", 3], ["rod", 4], ["up", "line"], ["up", "reel"]]],
	["BOATYARD", "store_boat", 5.88, Color(0.42, 0.45, 0.8), [["boat", 1], ["boat", 2], ["boat", 3], ["boat", 4], ["boat", 5], ["up", "motor"]]],
	["HATS & PETS", "hat_1", 3.6, Color(0.68, 0.42, 0.72), [["hat", 1], ["hat", 2], ["hat", 3], ["hat", 4], ["hat", 5], ["pet", 1], ["pet", 2], ["pet", 3]]],
	["TOOL SHED", "tool_2", 4.35, Color(0.86, 0.52, 0.26), [["tool", 1], ["tool", 2], ["tool", 3], ["tool", 4], ["tool", 5], ["tool", 6], ["tool", 7], ["tool", 8], ["tool", 9]]],
]
## Only in the deep sea, out on its own pier past the campfire. The last number is how far out.
const DIVE_SHOP: Array = ["DIVE SHOP", "up_tank", 3.93, Color(0.2, 0.5, 0.72), [["up", "tank"], ["up", "suit"], ["up", "fins"], ["up", "spear"]], 17.5]
## In every village out on the deep sea. It has no place of its own, so it isn't one of the STORES.
const YARD: int = 8
const SHIPYARD: Array = ["SHIPWRIGHT", "up_plate", 0.0, Color(0.3, 0.55, 0.66), [["up", "plate"], ["up", "guns"], ["up", "loader"], ["up", "ram"], ["up", "pump"], ["up", "sails"], ["up", "trawl"], ["up", "ice"], ["up", "nest"], ["up", "lamp"], ["up", "beds"], ["mend", ""]]]
const YARD_FAR: float = 1000.0  # the last level of anything is only fitted this far from home
## name, about, price, what Q does. The first is empty hands.
const TOOLS: Array = [
	["Empty hands", "", 0, ""],
	["Spyglass", "See far across the water, and what's out there", 25, "Hold Q to look"],
	["Shovel", "Dig up coins, worms, wood and worse", 45, "Q digs"],
	["Hand Lantern", "Light, warmth, and a way through fog", 40, "Q lights it"],
	["Storm Umbrella", "Stops lightning, hooks and gulls. Good for gliding", 70, "Hold Q to open it"],
	["Casting Net", "Catches a few small fish at once", 85, "Q throws it"],
	["Fish Finder", "Shows what's likely to bite where you look", 60, "Hold Q to scan"],
	["Flare Gun", "Scares off sharks, gulls and herons", 75, "Q fires"],
	["Grappling Hook", "Pulls you to land, docks and boats", 120, "Q fires"],
	["Pocket Radio", "Six stations, or your own music. Friends nearby hear it too", 65, "Q turns the dial"],
]
## name, about, price, main colour. The first is the hat that comes with the raincoat.
const HATS: Array = [
	["Your own hat", "The one you came in", 0, Color(1, 1, 1)],
	["Straw Hat", "Smells of summer", 40, Color(0.93, 0.78, 0.42)],
	["Captain's Cap", "Everyone salutes, mostly", 75, Color(0.97, 0.97, 1.0)],
	["Top Hat", "The Mayor approves", 120, Color(0.1, 0.1, 0.14)],
	["Viking Helm", "For serious fishing", 180, Color(0.62, 0.65, 0.72)],
	["Crown", "Heavy, and worth it", 100000, Color(1.0, 0.8, 0.25)],
	["The Dreamer", "It isn't for sale. It whispers prices anyway", 0, Color(0.36, 0.765, 0.74)],
]

## name, about, price, main colour
const PETS: Array = [
	["No pet", "", 0, Color(1, 1, 1)],
	["Duckling", "Quacks early, so you get longer to hook a bite", 90, Color(1.0, 0.86, 0.3)],
	["Hermit Crab", "Finds a few coins now and then", 120, Color(0.95, 0.42, 0.3)],
	["Otter", "Sometimes brings you a second fish", 200, Color(0.52, 0.36, 0.24)],
]

## key: [name, how to earn it, whether it stays hidden until then]
const TROPHIES: Dictionary = {
	"first": ["First Nibble", "Catch a fish", false],
	"kinds": ["Regular Angler", "Catch 10 kinds of fish", false],
	"every": ["The Whole Lake", "Catch every kind of fish", false],
	"huge": ["Two-Hand Photo", "Land a fish half again its usual size", false],
	"mayor": ["Your Honour", "Catch The Mayor", false],
	"coin": ["Eye to Eye", "Catch Old Coin-Eye", false],
	"eaten": ["Bait", "Get eaten by the sky", false],
	"daring": ["Free Lunch", "Let go of a sky prize worth 80 or more", false],
	"hero": ["Lifeline", "Rescue a friend in co-op", false],
	"haul": ["Good Arm", "Put 150 worth of fish away in one day", false],
	"places": ["Cartographer", "Visit all six places on one map", false],
	"fleet": ["Admiral", "Own four boats from the Boatyard", false],
	"dressed": ["Looking Sharp", "Wear a bought hat and bring a pet", false],
	"pots": ["Potluck", "Empty a crab pot with five crabs in it", false],
	"contest": ["Best in Show", "Win a weigh-in", false],
	"sky": ["Sky Catcher", "Beat the boss of week 1", false],
	"deep": ["Deep Trouble", "Beat the boss of week 2", false],
	"heron": ["Moonstruck", "Beat the boss of week 3", false],
	"called": ["One More Round", "Beat a boss you called with a lure", false],
	"abyss": ["Pressure Test", "Dive below 40 metres", false],
	"wonders": ["Marine Biologist", "Catch every kind of deep-sea fish", false],
	"beacon": ["Beacon Keeper", "Finish every quest in the deep sea", false],
	"mapper": ["Mapmaker", "Chart 15 islands in the endless sea", false],
	"raider": ["Broadside", "Sink a pirate ship", false],
	"post": ["Rain or Shine", "Deliver five loads of cargo in one run", false],
	"treasure": ["X Marks the Spot", "Dig up treasure from a map in a bottle", false],
	"tuned": ["Stay Tuned", "Listen to every radio station", false],
	"fitted": ["Shipshape", "Fit every upgrade a shipwright sells", false],
	"white": ["Call Me", "Photograph the white whale", true],
	"horizon": ["Past the Horizon", "Get 3,000 metres from home", false],
	"handy": ["Handy", "Own all eight tools", false],
	"woken": ["Unspeakable", "Put something back to sleep", true],
	"nightmare": ["Wide Awake", "Beat any boss on Nightmare", false],
	"pig": ["Bringing Home the Bacon", "Break Captain Oinkbeard", true],
	"hog": ["Money to Burn", "Buy The Gilded Hog", true],
}

## Surprises in the middle of a day. key: [name, what to do, seconds]
const EVENTS: Dictionary = {
	"frenzy": ["Feeding Frenzy", "Everything is biting. Get a line in the water!", 45.0],
	"golden": ["Golden Hour", "Fish caught now are worth double", 45.0],
	"stars": ["Star Shower", "Fallen stars are worth coins. Run and grab them!", 45.0],
	"fishrain": ["It's Raining Fish", "Free fish! Pick them up before they flop away", 40.0],
	"contest": ["Weigh-In", "Land a fish of %.1f kg or more to win 60 coins", 90.0],
}

const STORE_RADIUS: float = 10.0
const MEAL_PRICE: int = 15
const LOGS_PRICE: int = 12
const POT_PRICE: int = 30
const KIT_PRICE: int = 25

## name, hint, quota for one player
const DAYS: Array = [
	["Golden Evening", "Calm water. Learn the lake and fill the cooler.", 85],
	["Ghost Fog", "Fog Ghosts are biting. Look for bubbling water.", 120],
	["Thunderhead", "Fast bites and Volt Eels. Get out of the glowing circles!", 160],
	["Red Moon", "Blood Snappers, richer bait and hooks falling from above.", 175],
	["The Big One", "It came down to look. Aim at it and cast.", 0],
]


## The same five kinds of day once the Undertow is awake. Quotas come from DAYS.
const WEEK_TWO: Array = [
	["Black Tide", "Something woke up under the lake. Hook it when it surfaces."],
	["Drowned Fog", "Every time you beat the Undertow back, it's weaker on day 10."],
	["Long Thunder", "Lightning above, tentacles below."],
	["Red Tide", "Falling hooks and a hungry lake."],
	["The Undertow", "It's coming up to stay. Get within 45 metres and hook it."],
]


## Week three belongs to the Night Heron.
const WEEK_THREE: Array = [
	["Two Moons", "One of them is an eye. Keep moving, and hook the beak when it sticks."],
	["Long Legs in the Fog", "Every time you drive the heron off, it's weaker on day 15."],
	["White Thunder", "Lightning above, and a beak in between."],
	["Feeding Night", "Falling hooks, and something wading closer."],
	["The Night Heron", "It strikes, it sticks, you hook it."],
]


## Free play goes round these four for as long as you like. Quotas never come back.
const FREE_DAYS: Array = [
	["Golden Evening", "No quota. The lake is yours."],
	["Ghost Fog", "Fog Ghosts are biting. Take the boat somewhere quiet."],
	["Thunderhead", "Fast bites and Volt Eels. Watch for the glowing circles."],
	["Red Moon", "Blood Snappers, richer bait and hooks falling from above."],
]


## Boss lures, for free play only: [name, about, price]. In the order of the bosses.
const CALLS: Array = [
	["Thunder Fly", "One use. B calls down the Big One", 150],
	["Drowned Bell", "One use. B wakes the Undertow", 200],
	["Silver Minnow", "One use. B brings back the Night Heron", 250],
]


## The story so far, one row for each day and one after each of the last two weeks: [title, what happened].
const STORY: Array = [
	["The Letter", "Nell Marrow, the last keeper, vanished 30 years ago. Last week she wrote asking for someone with a rod."],
	["The First Bottle", "A line came down through the fog with a note on it. The sky took Nell the night her lamp went dark."],
	["Catch and Release", "Nell says it isn't hungry. In 30 years she has never seen it keep a thing."],
	["The Bottom of the Lake", "Its line goes past the bottom, and something down there pulls back. Half of Nell's warning is missing."],
	["The Big One", "It came down on the fifth night, straight for the island."],
	["What It Was For", "Nell came back. The Big One was bringing her home, and guarding you all from the Undertow."],
	["Afraid of the Light", "The Undertow drowned a village once. Light keeps it off, which is what the lanterns are for."],
	["A Light to Land By", "The Big One held Nell out of reach for 30 years, waiting for somebody to light the lamp."],
	["It Takes Two", "It's too hurt to lift the Undertow alone. But you can fish."],
	["The Undertow", "Nell lit the lighthouse again, and the Undertow came up to put it out."],
	["No Hook", "The Undertow sank. A line came down with no hook on it, just to say hello."],
	["Two Moons", "Something saw the light. One of the two moons over the lake blinked."],
	["What Eats Fish", "The Night Heron finds a full lake, empties it and moves on."],
	["The Biggest Fish", "The Big One is hiding. A bird that size isn't here for minnows."],
	["Standing Still", "It strikes so hard that its beak gets stuck. Nell has a plan. You're the bait."],
	["The Night Heron", "It came for the Big One, and you were in the way."],
	["Nobody's Counting", "The heron left for an easier lake. No more quotas. Just fishing."],
]


## What Nell says beside the lighthouse: five days of week 2, five of week 3, then free play.
const NELL_SAYS: Array[String] = [
	"Thirty years, and nobody painted the door.",
	"Stay where the light can see you.",
	"Storm's good. It hates the lightning too.",
	"One more day. Eat something.",
	"I'll keep the light on. Go!",
	"Only trust the moon that isn't looking at you.",
	"If you hear one big footstep, run.",
	"The Big One's hiding. I would too.",
	"Remember: stand still, then don't.",
	"Watch the beak!",
	"Nice evening for it.",
	"Fog's in. No hurry, though.",
	"I'd fish under the roof today, if we had one.",
	"Red moon. Just the one, thankfully.",
]
const NELL_DEEP: Array[String] = ["Calm out. Good day for a long swim.", "Fog on top, clear underneath.", "Storm up top. It's always calm at the bottom.", "Red moon. If a stone hums at you down there, leave it be."]


## Every store in order, with the Dive Shop after the ones on the island.
static func store_row(index: int) -> Array:
	if index == YARD:
		return SHIPYARD
	return STORES[index] if index < STORES.size() else DIVE_SHOP


static func item_name(kind: int) -> String:
	if kind < FISH.size():
		return FISH[kind][0]
	return {CRAB: "Blue Crab", PRIZE: "Sky Prize"}.get(kind, "Mixed Catch")


static func item_art(kind: int) -> String:
	if kind < FISH.size():
		return "fish_%d" % kind
	return {CRAB: "crab", PRIZE: "prize"}.get(kind, "up_basket")


static func material(color: Color, glow: float = 0.0, rough: float = 0.75) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.5
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(color.r, color.g, color.b)
		m.emission_energy_multiplier = glow
	return m


static func add(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, glow: float = 0.0) -> MeshInstance3D:
	return add_mat(parent, mesh, material(color, glow), pos)


static func add_mat(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = pos
	return mi


## A pile of triangles waiting to become one surface.
class Batch:
	var mat: Material
	var spots: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var tints: PackedColorArray = PackedColorArray()
	var uvs: PackedVector2Array = PackedVector2Array()
	var pieces: Array = []  # [index, where its corners start, whether it's inside out]
	var painted: bool = false  # colours live in the corners, so every plain paint shares one material


static var _paints: Dictionary = {}


## Welds everything under a node into one model with one surface for each kind of material. Far quicker to draw.
static func bake(root: Node3D) -> ArrayMesh:
	var groups: Dictionary = {}
	_gather(root, Transform3D.IDENTITY, groups)
	return _pour(groups)


static func _gather(node: Node3D, at: Transform3D, groups: Dictionary) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var here: Transform3D = at * child.transform
		if child is MeshInstance3D and child.mesh != null:
			_weld_all(child, here, groups)
		_gather(child, here, groups)


static func _weld_all(part: MeshInstance3D, at: Transform3D, groups: Dictionary) -> void:
	for i in part.mesh.get_surface_count():
		_weld(part.mesh, i, part.material_override if part.material_override != null else part.mesh.surface_get_material(i), at, groups)


## The numbers behind a model. Asking the graphics card for them would make it stop and wait.
static func _arrays(mesh: Mesh, surface: int) -> Array:
	if mesh is PrimitiveMesh:
		return mesh.get_mesh_arrays()
	if mesh.has_meta("arrays"):
		return mesh.get_meta("arrays")[surface]
	return mesh.surface_get_arrays(surface)


## Finishes a hand-made model and keeps its numbers for welding later.
static func finish(st: SurfaceTool) -> ArrayMesh:
	var arrays: Array = st.commit_to_arrays()
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.set_meta("arrays", [arrays])
	return mesh


## Ordinary opaque paint, with nothing special about it but its colour.
static func _is_paint(mat: Material) -> bool:
	if not mat is StandardMaterial3D or mat.next_pass != null:
		return false
	if mat.albedo_texture != null or mat.normal_enabled or mat.emission_enabled or mat.metallic > 0.0 or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	if mat.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL or mat.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or mat.no_depth_test or mat.grow:
		return false
	return not mat.vertex_color_use_as_albedo or (mat.vertex_color_is_srgb and mat.albedo_color.is_equal_approx(Color.WHITE))


static func _weld(mesh: Mesh, surface: int, mat: Material, at: Transform3D, groups: Dictionary) -> void:
	var arrays: Array = _arrays(mesh, surface)
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if spots.is_empty():
		return
	var key: Variant = mat
	var painted: bool = _is_paint(mat)
	if painted:
		key = "paint %.2f %.2f %d %s" % [mat.roughness, mat.metallic_specular, mat.cull_mode, mat.rim_enabled]
	elif mat is StandardMaterial3D and mat.normal_texture == null and mat.albedo_texture == null:
		# Two paints that look the same are the same paint.
		key = "%s %.2f %.2f %s %.2f %d %s %d" % [mat.albedo_color.to_html(), mat.roughness, mat.metallic_specular, mat.emission.to_html() if mat.emission_enabled else "", mat.emission_energy_multiplier if mat.emission_enabled else 0.0, mat.cull_mode, mat.vertex_color_use_as_albedo, mat.transparency]
	var batch: Batch
	if groups.has(key):
		batch = groups[key]
	else:
		batch = Batch.new()
		batch.painted = painted
		batch.mat = mat
		if painted:
			if not _paints.has(key):
				var paint: StandardMaterial3D = mat.duplicate()
				paint.albedo_color = Color.WHITE
				paint.vertex_color_use_as_albedo = true
				paint.vertex_color_is_srgb = true
				_paints[key] = paint
			batch.mat = _paints[key]
		groups[key] = batch
	var start: int = batch.spots.size()
	batch.spots.append_array(at * spots)
	var normals: PackedVector3Array = PackedVector3Array()
	if arrays[Mesh.ARRAY_NORMAL] != null:
		normals = arrays[Mesh.ARRAY_NORMAL]
	if normals.size() != spots.size():
		normals.resize(spots.size())
		normals.fill(Vector3.UP)
	batch.normals.append_array(Transform3D(at.basis.inverse().transposed(), Vector3.ZERO) * normals)
	var tints: PackedColorArray = PackedColorArray()
	if arrays[Mesh.ARRAY_COLOR] != null and (not painted or mat.vertex_color_use_as_albedo):
		tints = arrays[Mesh.ARRAY_COLOR]
	if tints.size() != spots.size():
		tints.resize(spots.size())
		tints.fill(mat.albedo_color if painted else Color.WHITE)
	batch.tints.append_array(tints)
	if not painted:
		var uvs: PackedVector2Array = PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			uvs = arrays[Mesh.ARRAY_TEX_UV]
		uvs.resize(spots.size())
		batch.uvs.append_array(uvs)
	var index: PackedInt32Array = PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		index = arrays[Mesh.ARRAY_INDEX]
	if index.is_empty():
		index = PackedInt32Array(range(spots.size()))
	batch.pieces.append([index, start, at.basis.determinant() < 0.0])


static func _pour(groups: Dictionary) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var kept: Array = []
	for key: Variant in groups:
		var batch: Batch = groups[key]
		var many: int = 0
		for piece: Array in batch.pieces:
			many += piece[0].size()
		var index: PackedInt32Array = PackedInt32Array()
		index.resize(many)
		var k: int = 0
		for piece: Array in batch.pieces:
			var from: PackedInt32Array = piece[0]
			var start: int = piece[1]
			if piece[2]:
				# Mirrored pieces have to be wound the other way to keep their outsides outside.
				from = from.duplicate()
				from.reverse()
			for corner: int in from:
				index[k] = corner + start
				k += 1
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = batch.spots
		arrays[Mesh.ARRAY_NORMAL] = batch.normals
		arrays[Mesh.ARRAY_COLOR] = batch.tints
		arrays[Mesh.ARRAY_INDEX] = index
		if not batch.painted:
			arrays[Mesh.ARRAY_TEX_UV] = batch.uvs
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, batch.mat)
		kept.append(arrays)
	mesh.set_meta("arrays", kept)
	return mesh


## Welds the plain parts sitting directly on a node, and leaves anything with parts of its own alone.
static func settle(node: Node3D) -> void:
	var loose: Node3D = Node3D.new()
	for child in node.get_children():
		if child is MeshInstance3D and child.get_child_count() == 0 and child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			node.remove_child(child)
			loose.add_child(child)
	if loose.get_child_count() > 0:
		add_mat(node, bake(loose), null, Vector3.ZERO)
	loose.free()


## Writes down everything a script still has hold of, because it may want to move it.
static func hold_all(book: Dictionary, who: Object) -> void:
	for row: Dictionary in who.get_property_list():
		if int(row.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(row.type) in [TYPE_NIL, TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
			hold(book, who.get(row.name))


static func hold(book: Dictionary, what: Variant) -> void:
	match typeof(what):
		TYPE_OBJECT:
			if not is_instance_valid(what) or book.has(what):
				return
			book[what] = true
			for key: StringName in what.get_meta_list():
				hold(book, what.get_meta(key))
			if what.get_script() != null and not what is Node and not what is Script:
				hold_all(book, what)
		TYPE_ARRAY:
			if what.is_typed() and what.get_typed_builtin() != TYPE_OBJECT and what.get_typed_builtin() != TYPE_DICTIONARY and what.get_typed_builtin() != TYPE_ARRAY:
				return
			for each: Variant in what:
				hold(book, each)
		TYPE_DICTIONARY:
			for key: Variant in what:
				hold(book, what[key])


## Welds everything standing still, one model for each patch of ground. What's in the book is left as it is.
## strict is for things that move: each joint then only welds the parts fixed straight to it.
static func tidy(root: Node3D, book: Dictionary, strict: bool = false, patch: float = 14.0) -> void:
	var bins: Dictionary = {}
	_sort_parts(root, root, Transform3D.IDENTITY, book, bins, strict, patch)
	for key: String in bins:
		var row: Array = bins[key]
		var parts: Array = row[2]
		if parts.size() < 2:
			continue
		# Measured from the first piece, so it stays sharp a long way out.
		var mid: Vector3 = parts[0][1].origin
		var groups: Dictionary = {}
		for part: Array in parts:
			var at: Transform3D = part[1]
			at.origin -= mid
			_weld_all(part[0], at, groups)
		var whole: MeshInstance3D = add_mat(row[0], _pour(groups), null, mid)
		whole.mesh.remove_meta("arrays")
		if row[1] != 0:
			no_shadow(whole)
		if row[1] == 1 and row[0] == root and not strict:
			whole.visibility_range_end = 95.0
		for part: Array in parts:
			if part[0].get_child_count() > 0:
				part[0].mesh = null
			else:
				part[0].free()


static func _sort_parts(node: Node3D, anchor: Node3D, at: Transform3D, book: Dictionary, bins: Dictionary, strict: bool, patch: float) -> void:
	for child in node.get_children():
		if not child is Node3D or not child.visible or child is CollisionObject3D:
			continue
		# Anything with a name, a script or a note on it belongs to somebody.
		var loose: bool = child.get_script() == null and not book.has(child) and child.get_meta_list().is_empty() and str(child.name).begins_with("@") and not child.top_level
		var here: Transform3D = at * child.transform
		if loose and child is MeshInstance3D and _can_weld(child, book):
			var size: float = (here.basis.get_scale() * child.mesh.get_aabb().size).length()
			if size < 24.0:
				var sort: int = 0
				if child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					sort = 2
				elif size < 0.34:
					sort = 1
				var key: String = "%d %d" % [anchor.get_instance_id(), sort]
				if not strict:
					key += " %d %d" % [floori(here.origin.x / patch), floori(here.origin.z / patch)]
				if not bins.has(key):
					bins[key] = [anchor, sort, []]
				bins[key][2].append([child, here])
			_sort_parts(child, anchor, here, book, bins, strict, patch)
		elif loose and not strict and child.get_class() == "Node3D":
			_sort_parts(child, anchor, here, book, bins, false, patch)
		else:
			_sort_parts(child, child, Transform3D.IDENTITY, book, bins, true, patch)


static func _can_weld(part: MeshInstance3D, book: Dictionary) -> bool:
	if part.get_class() != "MeshInstance3D" or part.mesh == null or part.mesh.has_meta("shared") or book.has(part.mesh):
		return false
	if part.layers != 1 or part.material_overlay != null or part.transparency > 0.0 or part.visibility_range_end > 0.0 or part.skin != null:
		return false
	for i in part.mesh.get_surface_count():
		var mat: Material = part.material_override if part.material_override != null else part.mesh.surface_get_material(i)
		if not mat is StandardMaterial3D or book.has(mat) or mat.normal_enabled or mat.albedo_texture != null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return false
	return part.mesh.get_surface_count() > 0


static func no_shadow(mi: GeometryInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func ball(r: float) -> SphereMesh:
	var s: SphereMesh = SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	# Small things get fewer sides. Nobody can count them.
	var sides: int = 8 if r < 0.05 else (12 if r < 0.1 else (16 if r < 0.2 else (22 if r < 0.34 else 28)))
	s.radial_segments = sides
	s.rings = sides / 2
	return s


static func tube(top: float, bottom: float, h: float) -> CylinderMesh:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	var wide: float = maxf(top, bottom)
	c.radial_segments = 6 if wide < 0.025 else (8 if wide < 0.07 else (12 if wide < 0.15 else (16 if wide < 0.35 else (20 if wide < 2.0 else 36))))
	c.rings = 0
	return c


static func box(size: Vector3) -> BoxMesh:
	var b: BoxMesh = BoxMesh.new()
	b.size = size
	return b


static func ring(inner: float, outer: float) -> TorusMesh:
	var t: TorusMesh = TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	var thick: float = outer - inner
	t.rings = clampi(int(14.0 + outer * 18.0), 14, 64)
	t.ring_segments = 6 if thick < 0.05 else (8 if thick < 0.15 else (12 if thick < 0.5 else 18))
	return t


## Spin a profile of Vector2(radius, height), bottom to top, around the Y axis.
## jag pinches every other column inward, for tree tiers.
static func lathe(profile: Array, columns: int = 24, jag: float = 0.0) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector2 in profile:
		for j in columns:
			var a: float = TAU * j / columns
			var r: float = point.x * (1.0 - jag * float(j % 2))
			st.add_vertex(Vector3(sin(a) * r, point.y, cos(a) * r))
	for i in profile.size() - 1:
		for j in columns:
			var a0: int = i * columns + j
			var b0: int = i * columns + (j + 1) % columns
			var c0: int = a0 + columns
			var d0: int = b0 + columns
			for index: int in [a0, c0, d0, a0, d0, b0]:
				st.add_index(index)
	st.generate_normals()
	return finish(st)


## A round tube that follows a line of points, thinning from one end to the other. notch adds rings, like a palm.
static func hose(spine: Array, thick: float, thin: float, columns: int = 10, notch: float = 0.0) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: int = spine.size() - 1
	var side: Vector3 = Vector3.ZERO
	for i in spine.size():
		var way: Vector3 = (spine[mini(i + 1, last)] - spine[maxi(i - 1, 0)]).normalized()
		# Carry the last ring's direction along, so the tube never twists.
		side = side - way * side.dot(way)
		if side.length() < 0.1:
			side = way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		var front: Vector3 = side.cross(way)
		var r: float = lerpf(thick, thin, float(i) / maxf(last, 1.0)) * (1.0 + notch * float(i % 2))
		for j in columns:
			var a: float = TAU * j / columns
			st.add_vertex(spine[i] + (side * sin(a) + front * cos(a)) * r)
	st.add_vertex(spine[last])
	for i in last:
		for j in columns:
			var a0: int = i * columns + j
			var b0: int = i * columns + (j + 1) % columns
			for index: int in [a0, a0 + columns, b0 + columns, a0, b0 + columns, b0]:
				st.add_index(index)
	for j in columns:
		for index: int in [last * columns + j, spine.size() * columns, last * columns + (j + 1) % columns]:
			st.add_index(index)
	st.generate_normals()
	return finish(st)


## One slice of a boat, k going from 0 at the bow (-Z) to 1 at the stern: [z, half its width, lowest point, top edge].
static func _slice(k: float, beam: float, length: float, deep: float, rim: float) -> Array:
	var wide: float = beam * pow(maxf(sin(minf(k * 1.4, 1.0) * PI * 0.5), 0.0), 0.72) * (1.0 - 0.2 * smoothstep(0.65, 1.0, k))
	var low: float = -deep * (1.0 - 0.8 * pow(1.0 - k, 4.0)) * (1.0 - 0.2 * smoothstep(0.75, 1.0, k))
	return [(k - 0.5) * length, maxf(wide, 0.02), low, rim + (rim + deep) * (0.34 * pow(1.0 - k, 2.4) + 0.12 * smoothstep(0.6, 1.0, k))]


## A proper hull: pointed bow, round belly, flat stern, and planks. from and to keep only part of it, for wrecks.
static func hull(beam: float, length: float, deep: float, rim: float, color: Color, from: float = 0.0, to: float = 1.0) -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts: int = 22
	var across: int = 16
	for i in parts + 1:
		var k: float = lerpf(from, to, float(i) / parts)
		for j in across + 1:
			var bit: float = k
			# Broken ends are splintered.
			if (i == 0 and from > 0.0) or (i == parts and to < 1.0):
				bit += (0.05 if j % 2 == 0 else -0.03) * (1.0 + 0.5 * sin(j * 2.3))
			var row: Array = _slice(bit, beam, length, deep, rim)
			var a: float = (float(j) / across * 2.0 - 1.0) * PI * 0.5
			st.set_color(color.darkened(0.16 * float(j % 2)).lightened(0.05 * float((i / 4 + j) % 3)))
			st.add_vertex(Vector3(signf(a) * pow(absf(sin(a)), 0.72) * float(row[1]), lerpf(row[2], row[3], 1.0 - cos(a)), row[0]))
	for i in parts:
		for j in across:
			var n: int = i * (across + 1) + j
			for index: int in [n, n + 1, n + across + 1, n + 1, n + across + 2, n + across + 1]:
				st.add_index(index)
	if to >= 1.0:
		# The flat board across the back.
		var back: Array = _slice(1.0, beam, length, deep, rim)
		var first: int = (parts + 1) * (across + 1)
		st.set_color(color.darkened(0.08))
		st.add_vertex(Vector3(0, float(back[3]), back[0]))
		for j in across + 1:
			var a: float = (float(j) / across * 2.0 - 1.0) * PI * 0.5
			st.add_vertex(Vector3(signf(a) * pow(absf(sin(a)), 0.72) * float(back[1]), lerpf(back[2], back[3], 1.0 - cos(a)), back[0]))
		for j in across:
			for index: int in [first, first + 1 + j, first + 2 + j]:
				st.add_index(index)
	st.generate_normals()
	var mat: StandardMaterial3D = material(Color.WHITE, 0.0, 0.7)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = finish(st)
	made.material_override = mat
	return made


## The rail along the top edge of a hull with the same numbers.
static func rail(beam: float, length: float, deep: float, rim: float, thick: float, from: float = 0.0, to: float = 1.0) -> ArrayMesh:
	var spine: Array = []
	for i in 13:
		var row: Array = _slice(lerpf(to, from, i / 12.0), beam, length, deep, rim)
		spine.append(Vector3(-float(row[1]), row[3], row[0]))
	for i in 13:
		var row: Array = _slice(lerpf(from, to, i / 12.0), beam, length, deep, rim)
		if i > 0 or from > 0.0:
			spine.append(Vector3(row[1], row[3], row[0]))
	return hose(spine, thick, thick, 8)


## Planks that fit inside a hull with the same numbers, at one height. holes leaves out every so many.
static func deck(beam: float, length: float, deep: float, rim: float, y: float, color: Color, from: float = 0.0, to: float = 1.0, holes: int = 0) -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts: int = 20
	var corners: int = 0
	for i in parts:
		if holes > 0 and i % holes == holes - 1:
			continue
		st.set_color(color.darkened(0.14 * float(i % 2)))
		var ends: Array = []
		for k: float in [lerpf(from, to, (i + 0.04) / parts), lerpf(from, to, (i + 0.96) / parts)]:
			var row: Array = _slice(k, beam, length, deep, rim)
			var up: float = clampf((y - float(row[2])) / maxf(float(row[3]) - float(row[2]), 0.01), 0.0, 1.0)
			var half: float = float(row[1]) * pow(sin(acos(1.0 - up)), 0.72) * 0.99
			ends.append(Vector3(-half, y, row[0]))
			ends.append(Vector3(half, y, row[0]))
		for corner: Vector3 in ends:
			st.set_normal(Vector3.UP)
			st.add_vertex(corner)
		for index: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(corners + index)
		corners += 4
	var mat: StandardMaterial3D = material(Color.WHITE, 0.0, 0.9)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = finish(st)
	made.material_override = mat
	return made


## Rough, flat-sided rock from foot to top, a little different for every number.
static func crag(size: float, foot: float, top: float, number: int, color: Color) -> MeshInstance3D:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = number
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns: int = 13
	var rings: int = clampi(int((top - foot) / maxf(size, 0.5) * 1.3), 4, 14)
	var spots: Array[Vector3] = []
	var lean: Vector3 = Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)) * size
	for i in rings + 1:
		var up: float = float(i) / rings
		var y: float = lerpf(foot, top, up)
		# Wide at the bottom, narrow in the middle, and blunt on top.
		var r: float = size * (0.62 + 1.5 * pow(1.0 - up, 2.2)) * (1.0 - 0.75 * pow(up, 7.0)) * rng.randf_range(0.86, 1.16)
		for j in columns:
			var a: float = TAU * (j + rng.randf_range(-0.22, 0.22)) / columns
			spots.append(Vector3(sin(a) * r, y + rng.randf_range(-0.2, 0.2) * (top - foot) / rings, cos(a) * r) * Vector3(rng.randf_range(0.9, 1.1), 1.0, rng.randf_range(0.9, 1.1)) + lean * up)
	var peak: Vector3 = Vector3(lean.x, top + size * 0.16, lean.z)
	st.set_smooth_group(-1)
	for i in rings:
		for j in columns:
			var a0: Vector3 = spots[i * columns + j]
			var b0: Vector3 = spots[i * columns + (j + 1) % columns]
			var c0: Vector3 = spots[(i + 1) * columns + j]
			var d0: Vector3 = spots[(i + 1) * columns + (j + 1) % columns]
			for corner: Vector3 in [a0, c0, d0, a0, d0, b0]:
				st.set_color(color.lightened(0.1 * float(i % 3 == 1)).darkened(0.08 * float((i * 5 + j * 3) % 4)))
				st.add_vertex(corner)
	for j in columns:
		for corner: Vector3 in [spots[rings * columns + j], peak, spots[rings * columns + (j + 1) % columns]]:
			st.set_color(color.lightened(0.14))
			st.add_vertex(corner)
	st.generate_normals()
	var mat: StandardMaterial3D = material(Color.WHITE, 0.0, 0.95)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = finish(st)
	made.material_override = mat
	return made


## A palm leaf that arches out along -Z with a crease down the middle and a feathered edge.
static func frond(length: float, wide: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts: int = 11
	for i in parts + 1:
		var k: float = float(i) / parts
		var mid: Vector3 = Vector3(0, sin(k * 2.5) * 0.62 - k * k * 1.15, -k * length)
		var half: float = wide * sin(clampf(k * 1.08 + 0.05, 0.0, 1.0) * PI) * (0.72 if i % 2 == 0 else 1.0)
		st.add_vertex(mid + Vector3(-half, -half * 0.45, 0.12))
		st.add_vertex(mid)
		st.add_vertex(mid + Vector3(half, -half * 0.45, 0.12))
	for i in parts:
		for j in 2:
			var a: int = i * 3 + j
			for index: int in [a, a + 3, a + 4, a, a + 4, a + 1]:
				st.add_index(index)
	st.generate_normals()
	return finish(st)


## A flat, two-sided fin through the given points.
static func fin(parent: Node3D, points: Array, color: Color) -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, points.size() - 1):
		st.add_vertex(points[0])
		st.add_vertex(points[i])
		st.add_vertex(points[i + 1])
	st.generate_normals()
	var mat: StandardMaterial3D = material(color)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return add_mat(parent, finish(st), mat, Vector3.ZERO)


## A tapered body along Z (nose at -Z) with a pale belly and stripes.
static func fish_body(radii: Array, length: float, width: float, color: Color, stripe: Color, bands: float, snake: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns: int = 20
	for i in radii.size():
		var k: float = float(i) / float(radii.size() - 1)
		var r: float = radii[i]
		for j in columns:
			var a: float = TAU * j / columns
			var tint: Color = color
			if sin(k * bands * TAU) > 0.35:
				tint = stripe
			tint = tint.lerp(Color(1.0, 0.97, 0.9), smoothstep(0.1, 0.9, -cos(a)) * 0.85)
			st.set_color(tint)
			st.add_vertex(Vector3(sin(a) * r * width + sin(k * TAU) * snake, cos(a) * r, (k - 0.5) * length))
	for i in radii.size() - 1:
		for j in columns:
			var a0: int = i * columns + j
			var b0: int = i * columns + (j + 1) % columns
			var c0: int = a0 + columns
			var d0: int = b0 + columns
			for index: int in [a0, d0, c0, a0, b0, d0]:
				st.add_index(index)
	st.generate_normals()
	return finish(st)


static func make_fish(index: int) -> Node3D:
	var row: Array = FISH[index]
	var color: Color = row[3]
	var stripe: Color = row[4]
	var s: float = row[5]
	var shape: int = row[8]
	var n: Node3D = Node3D.new()
	n.scale = Vector3.ONE * s
	if shape == 1:
		add(n, lathe([Vector2(0.13, -0.25), Vector2(0.14, 0.1), Vector2(0.17, 0.35), Vector2(0.15, 0.35)]), color, Vector3(0, 0.1, 0.05))
		var toe: MeshInstance3D = add(n, ball(0.16), color, Vector3(0, -0.14, -0.14))
		toe.scale = Vector3(0.9, 0.75, 1.6)
		add(n, box(Vector3(0.28, 0.05, 0.55)), stripe, Vector3(0, -0.26, -0.1))
		return n
	if shape >= 5:
		_make_oddity(n, shape, color, stripe)
		return n
	var skin: StandardMaterial3D = material(Color.WHITE, 0.0, 0.3)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.metallic_specular = 0.8
	if index in [8, 10, 11, 13, 15, 17, 20, 21, 34, 36]:
		skin.emission_enabled = true
		skin.emission = color
		skin.emission_energy_multiplier = 0.35
	var radii: Array = [0.01, 0.13, 0.2, 0.25, 0.27, 0.26, 0.23, 0.18, 0.12, 0.07, 0.05]
	var length: float = 1.0
	var width: float = 0.55
	var bands: float = 4.0
	var snake: float = 0.0
	match shape:
		2:
			radii = [0.02, 0.2, 0.32, 0.38, 0.38, 0.32, 0.2, 0.08, 0.05]
			width = 1.0
			length = 0.85
		3:
			radii = [0.01, 0.08, 0.1, 0.1, 0.1, 0.1, 0.1, 0.09, 0.09, 0.08, 0.07, 0.05, 0.02]
			width = 0.9
			length = 1.4
			bands = 8.0
			snake = 0.14
		4:
			radii = [0.02, 0.08, 0.11, 0.12, 0.11, 0.08, 0.04, 0.02, 0.015, 0.01]
			width = 3.6
	add_mat(n, fish_body(radii, length, width, color, stripe, bands, snake), skin, Vector3.ZERO)
	var trim: Color = stripe.lerp(color, 0.35)
	var back: float = length * 0.5
	if shape != 4:
		fin(n, [Vector3(0, 0, back - 0.06), Vector3(0, 0.24, back + 0.24), Vector3(0, 0.02, back + 0.14), Vector3(0, -0.24, back + 0.24)], trim)
	if shape == 0:
		fin(n, [Vector3(0, 0.22, -0.18), Vector3(0, 0.42, 0.02), Vector3(0, 0.36, 0.2), Vector3(0, 0.15, 0.25)], trim)
	var eye_x: float = 0.115
	var eye_z: float = -0.33
	match shape:
		2:
			eye_x = 0.27
			eye_z = -0.22
			for i in 26:
				var a: float = i * 2.4
				var h: float = 1.0 - (i + 0.5) / 13.0
				var dir: Vector3 = Vector3(sqrt(1.0 - h * h) * cos(a), h, sqrt(1.0 - h * h) * sin(a))
				var spike: MeshInstance3D = add(n, ball(0.03), stripe, dir * 0.37)
				spike.scale = Vector3(1, 1, 1) + dir.abs() * 1.6
			add(n, tube(0.012, 0.015, 0.25), Color(0.9, 0.85, 0.7), Vector3(0, 0.48, 0))
			add(n, ball(0.05), Color(1.0, 0.7, 0.2), Vector3(0, 0.62, 0), 4.0)
		3:
			eye_x = 0.07
			eye_z = -0.6
		4:
			eye_x = 0.09
			eye_z = -0.36
	for side: float in [-1.0, 1.0]:
		add(n, ball(0.055), Color(1, 1, 1), Vector3(eye_x * side, 0.07, eye_z))
		add(n, ball(0.034), Color(0.03, 0.03, 0.05), Vector3((eye_x + 0.032) * side, 0.075, eye_z - 0.012))
		if shape == 0:
			fin(n, [Vector3(0.12 * side, -0.05, -0.12), Vector3(0.3 * side, -0.16, 0.06), Vector3(0.14 * side, -0.1, 0.08)], trim)
	if index == 28:
		# A sail and a sword.
		fin(n, [Vector3(0, 0.2, -0.3), Vector3(0, 0.75, -0.12), Vector3(0, 0.7, 0.2), Vector3(0, 0.12, 0.38)], trim)
		add(n, tube(0.0, 0.03, 0.5), color.darkened(0.2), Vector3(0, 0.02, -0.7)).rotation.x = -PI * 0.5
	if index == 31:
		for up: float in [-1.0, 1.0]:
			fin(n, [Vector3(0, 0.2 * up, -0.1), Vector3(0, 0.75 * up, 0.45), Vector3(0, 0.15 * up, 0.25)], stripe)
	if index == 37:
		# An admiral dresses for dinner.
		add(n, box(Vector3(0.5, 0.05, 0.22)), Color(0.1, 0.13, 0.28), Vector3(0, 0.27, -0.2))
		add(n, tube(0.02, 0.2, 0.2), Color(0.1, 0.13, 0.28), Vector3(0, 0.36, -0.2))
		add(n, ball(0.05), Color(1.0, 0.82, 0.35), Vector3(0, 0.33, -0.32), 0.8)
	if index == 14:
		add(n, tube(0.12, 0.12, 0.2), Color(0.08, 0.08, 0.12), Vector3(0, 0.36, -0.22))
		add(n, tube(0.2, 0.2, 0.025), Color(0.08, 0.08, 0.12), Vector3(0, 0.26, -0.22))
		add(n, tube(0.123, 0.123, 0.05), Color(0.8, 0.15, 0.2), Vector3(0, 0.3, -0.22))
	return n


## Things in the sea that aren't shaped like fish. All of them face -Z.
static func _make_oddity(n: Node3D, shape: int, color: Color, stripe: Color) -> void:
	var dark: Color = Color(0.03, 0.03, 0.05)
	match shape:
		5:
			var bell: MeshInstance3D = add(n, lathe([Vector2(0.42, -0.06), Vector2(0.45, 0.02), Vector2(0.36, 0.22), Vector2(0.18, 0.34), Vector2(0.01, 0.37)], 20), Color(color.r, color.g, color.b, 0.7), Vector3.ZERO, 0.6)
			no_shadow(bell)
			add(n, ring(0.38, 0.45), stripe, Vector3(0, -0.05, 0), 0.8)
			for i in 7:
				var a: float = TAU * i / 7.0
				var long: float = 0.7 + 0.25 * float(i % 3)
				no_shadow(add(n, tube(0.022, 0.006, long), Color(stripe.r, stripe.g, stripe.b, 0.75), Vector3(sin(a) * 0.28, -0.08 - long * 0.5, cos(a) * 0.28), 0.6))
			add(n, lathe([Vector2(0.02, -0.75), Vector2(0.12, -0.4), Vector2(0.07, 0.0)], 10, 0.3), Color(color.r, color.g, color.b, 0.8), Vector3.ZERO, 0.5)
		6:
			for i in 12:
				var k: float = i / 11.0
				var curl: float = maxf(k - 0.55, 0.0) * 9.0
				add(n, ball(lerpf(0.17, 0.035, k)), color if i % 2 == 0 else stripe, Vector3(0, 0.28 - k * 0.85 + maxf(k - 0.8, 0.0) * 0.9, 0.05 + sin(curl) * 0.13 - sin(k * PI) * 0.1))
			add(n, ball(0.14), color, Vector3(0, 0.48, -0.04))
			add(n, tube(0.03, 0.05, 0.26), color.darkened(0.1), Vector3(0, 0.44, -0.24)).rotation.x = PI * 0.5
			for i in 4:
				add(n, tube(0.0, 0.03, 0.12), stripe, Vector3(0, 0.62 - i * 0.02, -0.08 + i * 0.07))
			fin(n, [Vector3(0, 0.25, 0.12), Vector3(0, 0.3, 0.34), Vector3(0, 0.05, 0.3), Vector3(0, 0.0, 0.1)], stripe)
			for side: float in [-1.0, 1.0]:
				add(n, ball(0.035), dark, Vector3(0.115 * side, 0.52, -0.1))
		7:
			var mantle: MeshInstance3D = add(n, lathe([Vector2(0.16, -0.35), Vector2(0.21, -0.1), Vector2(0.17, 0.25), Vector2(0.01, 0.55)], 18), color, Vector3(0, 0, 0.25))
			mantle.rotation.x = PI * 0.5
			for side: float in [-1.0, 1.0]:
				fin(n, [Vector3(0.05 * side, 0, 0.4), Vector3(0.36 * side, 0, 0.6), Vector3(0.02 * side, 0, 0.8)], color.lightened(0.15))
				add(n, ball(0.085), Color.WHITE, Vector3(0.15 * side, 0.03, -0.16))
				add(n, ball(0.05), dark, Vector3(0.2 * side, 0.035, -0.18))
			for i in 8:
				var a: float = TAU * i / 8.0
				var arm: MeshInstance3D = add(n, tube(0.01, 0.035, 0.55), color.lightened(0.1), Vector3(sin(a) * 0.12, cos(a) * 0.1, -0.5))
				arm.rotation = Vector3(-PI * 0.5 + cos(a) * 0.18, 0, 0)
				if i % 2 == 0:
					no_shadow(add(n, ball(0.05), stripe, Vector3(sin(a) * 0.16, cos(a) * 0.15, -0.8), 4.0))
		_:
			for i in 16:
				var a: float = i * 0.52
				var far: float = 0.06 + i * 0.019
				var lump: MeshInstance3D = add(n, ball(0.07 + i * 0.0125), color if i % 2 == 0 else stripe, Vector3(0, sin(a + 1.0) * far + 0.05, cos(a + 1.0) * far))
				lump.scale.x = 0.8
			for i in 7:
				add(n, tube(0.01, 0.03, 0.3), color.lightened(0.3), Vector3((i - 3) * 0.045, -0.16 - absf(i - 3.0) * 0.01, -0.42)).rotation.x = -PI * 0.5 + 0.1 * (i % 3)
			for side: float in [-1.0, 1.0]:
				add(n, ball(0.05), Color.WHITE, Vector3(0.14 * side, -0.02, -0.24))
				add(n, ball(0.03), dark, Vector3(0.175 * side, -0.02, -0.255))


static func soft_dot() -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## Soft glowing or misty dots. reach is half the size of the box they start in.
static func particles(amount: int, life: float, color: Color, size: float, reach: Vector3, speed: Vector2, gravity: Vector3, glow: float) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = reach
	pm.direction = Vector3.UP
	pm.spread = 40.0
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = gravity
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color(1, 1, 1, 1))
	fade.add_point(0.6, Color(1, 1, 1, 0.8))
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = soft_dot()
	mat.albedo_color = color
	if glow > 0.0:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(color.r * glow, color.g * glow, color.b * glow, color.a)
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	return p


## A picture from the art folder, or null if it isn't there.
static func art(key: String) -> Texture2D:
	var path: String = "res://art/%s.png" % key
	return load(path) if ResourceLoader.exists(path) else null


## 1234567 -> "1,234,567"
static func commas(amount: int) -> String:
	var digits: String = str(absi(amount))
	var out: String = ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return "-" + out if amount < 0 else out


## A hat, with its origin where the hat band sits on the head.
static func make_hat(id: int, coat: Color) -> Node3D:
	var hat: Node3D = Node3D.new()
	var tone: Color = HATS[id][3]
	match id:
		1:
			add(hat, lathe([Vector2(0.27, 0.05), Vector2(0.6, -0.02), Vector2(0.61, 0.01), Vector2(0.27, 0.09)], 28), tone, Vector3.ZERO)
			add(hat, lathe([Vector2(0.3, 0), Vector2(0.27, 0.2), Vector2(0.02, 0.24)]), tone.lightened(0.1), Vector3(0, 0.03, 0))
			add(hat, ring(0.26, 0.32), Color(0.85, 0.3, 0.28), Vector3(0, 0.08, 0))
		2:
			add(hat, lathe([Vector2(0.3, 0), Vector2(0.31, 0.1), Vector2(0.4, 0.2), Vector2(0.02, 0.26)]), tone, Vector3(0, 0.02, 0))
			add(hat, ring(0.27, 0.33), Color(0.1, 0.14, 0.28), Vector3(0, 0.07, 0))
			var peak: MeshInstance3D = add(hat, ball(0.27), Color(0.08, 0.1, 0.18), Vector3(0, 0.03, -0.2))
			peak.scale = Vector3(1.0, 0.14, 0.95)
			add(hat, ball(0.055), Color(1.0, 0.8, 0.3), Vector3(0, 0.14, -0.33), 0.6)
		3:
			add(hat, lathe([Vector2(0.27, 0.0), Vector2(0.45, 0.03), Vector2(0.45, 0.06), Vector2(0.27, 0.05)], 28), tone, Vector3.ZERO)
			add(hat, lathe([Vector2(0.27, 0), Vector2(0.25, 0.25), Vector2(0.3, 0.52), Vector2(0.02, 0.53)]), tone, Vector3(0, 0.03, 0))
			add(hat, tube(0.268, 0.278, 0.1), Color(0.8, 0.16, 0.2), Vector3(0, 0.11, 0))
		4:
			add(hat, lathe([Vector2(0.33, 0), Vector2(0.31, 0.14), Vector2(0.2, 0.27), Vector2(0.02, 0.33)]), tone, Vector3.ZERO)
			add(hat, ring(0.28, 0.35), Color(0.85, 0.65, 0.3), Vector3(0, 0.03, 0))
			for side: float in [-1.0, 1.0]:
				for k in 5:
					var f: float = k / 4.0
					add(hat, ball(0.085 - f * 0.055), Color(0.96, 0.92, 0.8), Vector3((0.32 + sin(f * 1.5) * 0.17) * side, 0.08 + f * f * 0.36, 0))
		5:
			add(hat, tube(0.31, 0.29, 0.14), tone, Vector3(0, 0.07, 0), 0.35)
			for i in 6:
				var a: float = TAU * i / 6.0
				add(hat, tube(0.0, 0.08, 0.2), tone, Vector3(sin(a) * 0.28, 0.22, cos(a) * 0.28), 0.35)
				add(hat, ball(0.035), Color(0.95, 0.2, 0.35) if i % 2 == 0 else Color(0.3, 0.85, 1.0), Vector3(sin(a) * 0.31, 0.08, cos(a) * 0.31), 1.2)
		6:
			# He's sitting on your head. He seems comfortable.
			var navy: Color = Color(0.062, 0.157, 0.227)
			add(hat, ball(0.36), tone, Vector3(0, 0.16, 0)).scale = Vector3(1.0, 0.86, 1.0)
			for side: float in [-1.0, 1.0]:
				add(hat, ball(0.085), Color(1.0, 0.89, 0.36), Vector3(0.14 * side, 0.12, -0.3), 1.2).scale = Vector3(1.2, 0.75, 0.6)
				add(hat, ball(0.04), navy, Vector3(0.14 * side, 0.12, -0.345)).scale = Vector3(0.4, 1.3, 0.6)
				add(hat, box(Vector3(0.24, 0.05, 0.06)), navy, Vector3(0.15 * side, 0.2, -0.31)).rotation.z = 0.5 * side
				fin(hat, [Vector3(0.3 * side, 0.28, 0.02), Vector3(0.36 * side, 0.5, 0.04), Vector3(0.6 * side, 0.26, 0.08), Vector3(0.5 * side, 0.1, 0.06), Vector3(0.32 * side, 0.06, 0.02)], Color(0.105, 0.5, 0.535))
			for i in 8:
				var a: float = TAU * (i + 0.5) / 8.0
				for k in 4:
					add(hat, ball(0.075 - k * 0.013), tone, Vector3(sin(a) * (0.3 + k * 0.06), 0.02 - k * 0.055 + 0.07 * float(k == 3), cos(a) * (0.3 + k * 0.06)))
		_:
			# Sou'wester in the colour of the raincoat, with a long back brim.
			var brim: MeshInstance3D = add(hat, lathe([Vector2(0.28, 0.06), Vector2(0.5, -0.03), Vector2(0.51, 0.0), Vector2(0.28, 0.1)]), coat.lightened(0.08), Vector3(0, 0, 0.04))
			brim.rotation.x = 0.14
			brim.scale = Vector3(0.95, 1, 1.12)
			add(hat, lathe([Vector2(0.31, 0), Vector2(0.3, 0.12), Vector2(0.2, 0.25), Vector2(0.02, 0.3)]), coat, Vector3(0, 0.02, 0))
			add(hat, ring(0.27, 0.33), coat.darkened(0.4), Vector3(0, 0.05, 0))
	return hat


## A small animal facing -Z, standing on its origin.
static func make_pet(id: int) -> Node3D:
	var pet: Node3D = Node3D.new()
	var tone: Color = PETS[id][3]
	var ink: Color = Color(0.05, 0.04, 0.07)
	match id:
		1:
			add(pet, ball(0.17), tone, Vector3(0, 0.2, 0.03)).scale = Vector3(1, 0.9, 1.25)
			add(pet, ball(0.12), tone, Vector3(0, 0.4, -0.12))
			var bill: MeshInstance3D = add(pet, ball(0.055), Color(1.0, 0.55, 0.15), Vector3(0, 0.38, -0.25))
			bill.scale = Vector3(1.1, 0.45, 1.3)
			add(pet, ball(0.05), tone, Vector3(0, 0.27, 0.26))
			for side: float in [-1.0, 1.0]:
				add(pet, ball(0.02), ink, Vector3(0.06 * side, 0.43, -0.21))
				add(pet, ball(0.1), tone.darkened(0.08), Vector3(0.15 * side, 0.21, 0.05)).scale = Vector3(0.4, 0.75, 1.2)
				add(pet, ball(0.04), Color(1.0, 0.55, 0.15), Vector3(0.07 * side, 0.02, -0.02)).scale = Vector3(1, 0.4, 1.5)
		2:
			add(pet, ball(0.15), tone, Vector3(0, 0.12, -0.08)).scale = Vector3(1.3, 0.7, 1.0)
			for k in 4:
				add(pet, ball(0.17 - k * 0.035), Color(0.95, 0.85, 0.7).darkened(0.1 * float(k % 2)), Vector3(k * 0.05, 0.24 + k * 0.09, 0.08 + k * 0.02))
			for side: float in [-1.0, 1.0]:
				add(pet, tube(0.012, 0.012, 0.12), tone, Vector3(0.06 * side, 0.25, -0.18))
				add(pet, ball(0.028), ink, Vector3(0.06 * side, 0.32, -0.18))
				add(pet, ball(0.075), tone.lightened(0.1), Vector3(0.22 * side, 0.13, -0.24)).scale = Vector3(0.8, 0.8, 1.3)
				for k in 3:
					var leg: MeshInstance3D = add(pet, tube(0.014, 0.02, 0.2), tone.darkened(0.1), Vector3(0.2 * side, 0.07, -0.08 + k * 0.09))
					leg.rotation.z = 0.9 * side
		3:
			add(pet, ball(0.17), tone, Vector3(0, 0.18, 0.05)).scale = Vector3(0.95, 0.85, 1.7)
			add(pet, ball(0.13), tone, Vector3(0, 0.33, -0.25))
			add(pet, ball(0.075), tone.lightened(0.45), Vector3(0, 0.3, -0.35)).scale = Vector3(1.15, 0.8, 0.9)
			add(pet, ball(0.024), ink, Vector3(0, 0.33, -0.42))
			for k in 5:
				add(pet, ball(0.075 - k * 0.012), tone.darkened(0.08), Vector3(0, 0.14 - k * 0.01, 0.34 + k * 0.08))
			for side: float in [-1.0, 1.0]:
				add(pet, ball(0.018), ink, Vector3(0.06 * side, 0.38, -0.36))
				add(pet, ball(0.03), tone.darkened(0.15), Vector3(0.1 * side, 0.43, -0.22))
				add(pet, ball(0.05), tone.darkened(0.15), Vector3(0.12 * side, 0.04, -0.12)).scale = Vector3(1, 0.6, 1.4)
				add(pet, ball(0.05), tone.darkened(0.15), Vector3(0.12 * side, 0.04, 0.2)).scale = Vector3(1, 0.6, 1.4)
	return pet


## Something for the left hand. It points down the arm, so everything is built along -Y.
static func make_tool(id: int) -> Node3D:
	var t: Node3D = Node3D.new()
	var wood: Color = Color(0.55, 0.36, 0.22)
	var brass: Color = Color(0.92, 0.7, 0.32)
	var steel: Color = Color(0.72, 0.76, 0.84)
	match id:
		1:
			for i in 3:
				add(t, tube(0.05 + i * 0.012, 0.06 + i * 0.012, 0.2), brass if i % 2 == 0 else wood, Vector3(0, -0.05 - i * 0.18, 0))
			add(t, tube(0.07, 0.07, 0.02), Color(0.6, 0.9, 1.0), Vector3(0, -0.52, 0), 0.5)
		2:
			add(t, tube(0.028, 0.028, 0.95), wood, Vector3(0, -0.2, 0))
			add(t, box(Vector3(0.2, 0.04, 0.05)), wood.darkened(0.2), Vector3(0, 0.28, 0))
			add(t, lathe([Vector2(0.01, -0.98), Vector2(0.12, -0.86), Vector2(0.14, -0.62), Vector2(0.03, -0.56)], 16), steel, Vector3.ZERO).scale = Vector3(1.0, 1.0, 0.3)
		3:
			add(t, ring(0.09, 0.11), brass, Vector3(0, -0.06, 0)).rotation.x = PI * 0.5
			add(t, tube(0.03, 0.13, 0.08), Color(0.8, 0.27, 0.22), Vector3(0, -0.19, 0))
			no_shadow(add(t, tube(0.09, 0.11, 0.2), Color(1.0, 0.82, 0.45), Vector3(0, -0.33, 0), 4.0))
			add(t, tube(0.13, 0.13, 0.05), Color(0.8, 0.27, 0.22), Vector3(0, -0.46, 0))
			var glow: OmniLight3D = OmniLight3D.new()
			glow.light_color = Color(1.0, 0.78, 0.45)
			glow.light_energy = 3.2
			glow.omni_range = 17.0
			t.add_child(glow)
			glow.position.y = -0.33
		9:
			# A little red set with a leather strap, one big speaker and a dial that glows.
			for x: float in [-0.13, 0.13]:
				add(t, box(Vector3(0.022, 0.13, 0.03)), wood.darkened(0.25), Vector3(x, -0.05, 0))
			add(t, box(Vector3(0.28, 0.025, 0.035)), wood.darkened(0.25), Vector3(0, 0.02, 0))
			add(t, box(Vector3(0.36, 0.25, 0.12)), Color(0.82, 0.24, 0.2), Vector3(0, -0.23, 0))
			add(t, box(Vector3(0.38, 0.03, 0.135)), Color(0.96, 0.92, 0.82), Vector3(0, -0.345, 0))
			for z: float in [-1.0, 1.0]:
				add(t, tube(0.092, 0.092, 0.02), Color(0.96, 0.92, 0.82), Vector3(-0.075, -0.225, 0.06 * z)).rotation.x = PI * 0.5
				add(t, tube(0.076, 0.076, 0.02), Color(0.16, 0.15, 0.18), Vector3(-0.075, -0.225, 0.066 * z)).rotation.x = PI * 0.5
				for i in 3:
					add(t, box(Vector3(0.12, 0.008, 0.01)), brass, Vector3(-0.075, -0.255 + i * 0.03, 0.078 * z))
				add(t, box(Vector3(0.12, 0.05, 0.01)), Color(1.0, 0.85, 0.5), Vector3(0.095, -0.165, 0.061 * z), 2.0)
				add(t, box(Vector3(0.008, 0.05, 0.012)), Color(0.85, 0.15, 0.12), Vector3(0.075, -0.165, 0.063 * z))
				for x: float in [0.065, 0.125]:
					add(t, tube(0.024, 0.024, 0.025), brass, Vector3(x, -0.265, 0.068 * z)).rotation.x = PI * 0.5
			var mast: MeshInstance3D = add(t, tube(0.005, 0.008, 0.42), steel, Vector3(0.21, 0.07, 0))
			mast.rotation.z = -0.3
			add(t, ball(0.014), steel, Vector3(0.272, 0.27, 0))
		4:
			add(t, tube(0.022, 0.022, 1.25), wood, Vector3(0, -0.45, 0))
			add(t, ball(0.05), brass, Vector3(0, 0.18, 0))
			# Eight panels in two colours, highest in the middle.
			for i in 8:
				var a: float = TAU * i / 8.0
				var b: float = TAU * (i + 1) / 8.0
				fin(t, [Vector3(0, -1.12, 0), Vector3(sin(a) * 0.6, -1.0, cos(a) * 0.6), Vector3(sin(a) * 1.0, -0.72, cos(a) * 1.0), Vector3(sin((a + b) * 0.5) * 0.9, -0.77, cos((a + b) * 0.5) * 0.9), Vector3(sin(b) * 1.0, -0.72, cos(b) * 1.0), Vector3(sin(b) * 0.6, -1.0, cos(b) * 0.6)], Color(0.93, 0.36, 0.3) if i % 2 == 0 else Color(1.0, 0.95, 0.84))
			add(t, tube(0.0, 0.03, 0.12), brass, Vector3(0, -1.16, 0)).rotation.x = PI
		5:
			for i in 4:
				add(t, ring(0.07 + i * 0.035, 0.09 + i * 0.035), Color(0.93, 0.86, 0.68), Vector3(0, -0.06 - i * 0.09, 0))
			for i in 6:
				add(t, ball(0.035), Color(0.4, 0.45, 0.55), Vector3(sin(TAU * i / 6.0) * 0.19, -0.42, cos(TAU * i / 6.0) * 0.19))
		6:
			add(t, box(Vector3(0.24, 0.34, 0.09)), Color(0.95, 0.68, 0.22), Vector3(0, -0.2, 0))
			add(t, box(Vector3(0.18, 0.2, 0.02)), Color(0.35, 1.0, 0.75), Vector3(0, -0.16, 0.05), 1.6)
			add(t, tube(0.01, 0.01, 0.24), Color(0.2, 0.22, 0.28), Vector3(0.09, -0.46, 0))
		7:
			add(t, tube(0.06, 0.05, 0.34), Color(1.0, 0.42, 0.2), Vector3(0, -0.24, 0))
			add(t, tube(0.072, 0.072, 0.05), Color(0.2, 0.2, 0.26), Vector3(0, -0.41, 0))
			add(t, box(Vector3(0.05, 0.1, 0.2)), Color(0.2, 0.2, 0.26), Vector3(0, -0.06, 0.1))
		8:
			add(t, tube(0.05, 0.05, 0.36), steel.darkened(0.45), Vector3(0, -0.2, 0))
			add(t, tube(0.1, 0.1, 0.09), Color(0.85, 0.74, 0.52), Vector3(0, -0.08, 0.1)).rotation.z = PI * 0.5
			for i in 3:
				var claw: Node3D = Node3D.new()
				t.add_child(claw)
				claw.position.y = -0.44
				claw.rotation.y = TAU * i / 3.0
				add(claw, tube(0.02, 0.012, 0.2), steel, Vector3(0, -0.04, 0.07)).rotation.x = -0.9
	return t


## Any catch, the right size to hold in one hand. Things without a model use their picture.
static func hand_model(kind: int) -> Node3D:
	var holder: Node3D = Node3D.new()
	if kind < FISH.size():
		var fish: Node3D = make_fish(kind)
		fish.scale *= 0.8
		holder.add_child(fish)
		return holder
	var pic: Sprite3D = Sprite3D.new()
	pic.texture = art(item_art(kind))
	pic.pixel_size = 0.0045
	pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	holder.add_child(pic)
	return holder
