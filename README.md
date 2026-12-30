# The Sky Is Fishing

A 3D fishing run for one player or a co-op crew of 2 to 4. Needs Godot 4.3 or newer.

## Play on Windows
Download `The-Sky-Is-Fishing.exe` from the repo's **Releases** page and run it. A new one is built on every push, by `.github/workflows/windows.yml`. Windows may warn that it doesn't know the publisher: choose **More info**, then **Run anyway**.

The program's icon is `extras/icon/icon.ico`. Replace that file to change it.

## Start
1. In Godot's Project Manager choose **Import**, pick `project.godot`, then press **F5**.
2. **Play solo**, or **Host co-op** and press **Enter** when everyone is in.
3. Friends type the host's IP address and press **Join co-op**. Everyone needs the same copy of the project.

Same house: use the address on the host's screen and allow Godot through the firewall.
Over the internet: forward **UDP 7777** to the host, or put everyone on a VPN such as Tailscale.
Testing alone: Debug > Customize Run Instances, 2 instances, join 127.0.0.1.
Sound, music, voices, mouse speed, fullscreen, screen shake and graphics quality are under Settings. 

**If it runs slowly:** try these under Settings, in this order.

1. **Graphics:** medium keeps the look and drops the light fog. Low is the fastest.
2. **Sharpness:** below 100% the 3D picture is drawn smaller and scaled up, which helps weak graphics chips the most. Text stays sharp.
3. **Frame rate: shown** puts the number in the corner, so you can see what helped.

## The run
| Day | Weather | What changes |
|---|---|---|
| 1 | Golden Evening | Calm start |
| 2 | Ghost Fog | Fog Ghosts |
| 3 | Thunderhead | Fast bites, Volt Eels, lightning circles |
| 4 | Red Moon | Blood Snappers, richer sky prizes, falling hooks |
| 5 | The Big One | Hook the beast itself and drag it down |

- Throw enough fish into the red cooler before time runs out. See **The cooler** below. Fish still in your bag are lost at the end of the day.
- Miss a quota and a lantern goes out. Three lost lanterns end the run.
- Coins and everything they buy are shared by the crew.
- Bubbling water has rarer fish and faster bites.
- Fusefish are valuable, but get them in the cooler or sell them within 30 seconds.
- Sky prizes grow while you hold on. Yellow line: let go. Red line: you're hooked.

## First person
Press **V** at any time to switch between the usual view and first person, or use **View** under Settings, which also works with a controller. The game remembers your choice on this computer. Each player picks their own view, and everyone else still sees all of you.

You see your own arms, rod, tools, harpoon and the fish in your hand. The camera steps outside while you've passed out, while you dance or wave, and during cutscenes. If the footsteps bother you, turn off **Screen shake**.

## Your look
Press **Your look** beside your name on the start screen, or in the pause menu during a run. Drag the model to turn it around.

- **Clothes:** six outfits, with 12 main colours, 10 trims and eight boot colours. The first main colour, marked **?**, is the crew colour: a different one for each player.
- **Face:** eight skin tones, 10 hairstyles in 10 colours, five beards, six kinds of eyes, and extras such as glasses, freckles, an eyepatch or a pipe.
- **Hat and build:** six ways to start your head off, and five builds. Builds don't change how you move.
- **Surprise me** picks everything at random. **Start over** goes back to the plain raincoat.

Your look is saved on your computer and goes with you into every run. In co-op everyone sees it, and your coat's colour marks you on the map. A hat from the Hats & Pets store goes on over your own, and tall hair tucks in under any hat.

## The cooler
Walking up to the cooler doesn't empty your bag any more. You choose each fish and throw it.

1. Press **R** near the cooler to take out your most valuable fish. You can also pick one in the backpack and press **Take it out to throw**.
2. Turn the **mouse wheel** or press **Z** to change which fish you're holding.
3. Stand outside the gold ring and face the cooler. Hold **click** to wind up, and let go when the ring turns green.
4. The next fish is in your hand straight away. **R** or right click puts it back.

- A miss on land flops about until somebody picks it up with **E**. A miss in the water swims off.
- Tied-on fish stay in your bag. Everything you don't throw is yours to sell, cook or keep.
- A fish still in the air when time runs out counts.
- On a controller: LB takes a fish out, right trigger throws, clicking the right stick changes fish and B puts it back.

## Saving
The game saves by itself at every market between days, and again whenever you buy something there. **Continue** on the start screen picks up the most recent run. If you quit in the middle of a day, that day starts over from its market.

There is one solo save and one co-op save, and a new run replaces the old one at its first market. In co-op the host keeps the save. Friends who rejoin with the same name get their rod, hat, pet and bag back. Losing your last lantern deletes the save.

## Backpack
Press **I** or **Tab** (left stick click on a controller) to open it. The day carries on while you look.

- **Fish:** every catch has its own slot. You can sell, cook, let go or hand over any one of them. There are 16 slots, and the Outfitter's Bigger Basket adds 8 at a time, twice.
- **Tie it on:** keep up to three fish. They don't get sold or banked, and gulls, sharks and lightning can't take them. They still spoil at the end of a day on the lake, and passing out loses everything.
- **Full bag:** a better fish pushes out your cheapest loose one. Otherwise the new one goes back.
- **Gear:** swap rods, lures, hats and pets anywhere, without going back to the store.
- **Supplies:** carry up to five each of Hot Chowder (**5**), Grilled Fish (**6**) and First Aid Kits (**7**). The keys work without opening the backpack. The Outfitter sells chowder and first aid. Grill fish yourself by any fire.
- In co-op, stand near a friend to give them a fish.

## Tools
The **Tool Shed** stands between the campfire and the west dock. The crew shares what it buys, and everyone carries one tool at a time. Press **Q** to use it, and **Z** or the mouse wheel to swap. You can also swap in the backpack under Gear.

| Tool | Price | Q | Does |
|---|---|---|---|
| Spyglass | 25 | Hold | Zooms in, sees farther through fog, and names what you're looking at |
| Hand Lantern | 40 | On and off | Lights your way, thins the fog and keeps out a third of the cold |
| Shovel | 45 | Press | Digs up coins, worms, driftwood or a crab. Other islands hide better things. Each hole needs fresh ground |
| Fish Finder | 60 | Hold | Shows the four likeliest bites where you're looking |
| Storm Umbrella | 70 | Hold | Blocks one lightning strike, sky hook or falling feather, then needs 12 seconds. Also stops gulls and lets you glide |
| Flare Gun | 75 | Press | Scares off the shark, gulls and the Night Heron, and shows friends where you are. 40 seconds to reload |
| Casting Net | 85 | Press | Catches two to four small fish at once. 45 seconds to dry |
| Grappling Hook | 120 | Press | Pulls you to land, a dock or a boat up to 26 metres away, even out of the water |

Worms from the shovel make your next three casts bite twice as fast. Tools don't work in the secret levels, or while the sky has hold of you.

## Crab pots
Buy pots at the Outfitter, up to four each. Press **G** near water to drop one, and **E** beside it to take the crabs. They fill slowly, up to five crabs, and faster in deep water. The round map shows them in orange, and they come back to you at the end of the day.

## Surprises
Once or twice a day something happens: a feeding frenzy, a golden hour, a star shower, raining fish or a weigh-in with a prize.

## Octagon intro
Plays when the game starts, for about 14 seconds. Any key skips it, and Settings turns it off.

## Cutscenes
The story is told in short scenes: one at the start of every day for all three weeks, plus each boss's fall, the secret level and losing. It starts with a letter from Nell Marrow, the lighthouse keeper who vanished thirty years ago, and ends after day 15. The clock waits while scenes play. In free play only the bosses you call have scenes.

Press **J** twice for the story so far. After week 1, somebody new lives by the lighthouse.

Press **Space**, click, or press any controller button to skip. In co-op a scene ends early once everyone has skipped it. A second try at the same day goes straight in. You can turn them off under Settings; in co-op the scene still plays until the rest of the crew skips.

## Extra controls
| Key | Does |
|---|---|
| Q | Uses the tool in your other hand |
| Z or mouse wheel | Swaps to the next tool |
| V | Switches between third and first person |
| T | Points something out to your crew |
| 1 to 4 | Wave, dance, cheer, sit |
| B | Throws a boss lure, in free play |
| P | Saves a photo without the display, in your Pictures folder |

**Controller:** left stick moves, right stick looks, right trigger casts and reels, left trigger runs, A jumps, X uses, Y throws a line, B cancels, LB cooks, RB drops a pot, clicking the right stick uses your tool, Start pauses, Back opens the journal. D-pad: up is Enter, left points something out, right waves, down dances.

## Trophies, hats and pets
- 33 trophies, four of them secret. They belong to your computer and stay between runs.
- The Hats & Pets store by the campfire sells five hats and three pets. Everyone can wear any hat the crew owns.
- **Duckling:** longer to hook a bite. **Hermit Crab:** finds coins. **Otter:** sometimes brings a second fish.

## Week 2: the Undertow
Win on day 5 and day 6 starts week 2. You get a lantern back, quotas go up, and something wakes under the lake.

- From day 6 the Undertow surfaces for part of each day. Stay clear of its tentacles, or get within 46 metres, aim and click to hook it.
- Each time you beat it back you earn 60 coins, and it starts day 10 one hit weaker, up to four.
- On day 10 it comes for good. It surfaces in a new spot every 32 seconds, squirts ink when hurt, and at half health opens a whirlpool that drags boats in.

## Week 3: the Night Heron
Day 11 starts week 3. The heron is as tall as the lighthouse, and it hunts by sight.

- A white circle means it has picked you. Get out of it. When the beak lands, it sticks for about nine seconds.
- While it's stuck, get within 42 metres, aim at its head and click to hook it. Each hit shakes it loose.
- It drops by for part of each day from day 11. Driving it off pays 60 coins and takes one hit off the day 15 fight, up to four.
- At half health it strikes faster, and giant feathers start falling.

## Free play
Beat the Night Heron on day 15 and the story is over, but the game isn't. Day 16 starts free play, which goes on for as long as you like.

- No quotas, no lanterns to lose and no bosses. You still need food and warmth. Passing out only costs your bag.
- One day rolls straight into the next, with nobody moved back home. The weather keeps changing, and the stores stay open.
- The red cooler pays coins. The Fish Market still pays its own rate, and double for the wanted fish.
- **Boss lures** are sold at Lures & Bait once free play starts. Press **B** (D-pad up) during the day to throw one. The crew can hold one at a time.

| Boss lure | Price | Calls | Prize |
|---|---|---|---|
| Thunder Fly | 150 | The Big One | 300 |
| Drowned Bell | 200 | The Undertow | 400 |
| Silver Minnow | 250 | The Night Heron | 500 |

Win or lose, you go back to the same day afterwards. Free play saves at every new day, after every boss you call, and when you leave to the menu.

## Deep Sea Adventure
An open ocean with no end, ready to play from the start. You don't need to finish the lake first. On the start screen, click **Playing: The Lake** to switch it to **The Deep Sea**, then play solo or host as usual. It has its own saves, so your lake run is safe.

It plays like free play: no quotas, no lanterns, and days that roll into each other. You start with 120 coins and Nell's trawler.

### The endless ocean
The first stretch, out to about 200 metres, is on the chart: six islands, a trench, the people with quests, and the Dive Shop. Past that the sea makes itself as you sail, and it doesn't stop.

- Every run gets a new ocean of its own and keeps it. In co-op everyone sees the same one.
- **Islands** come in five landscapes: meadow, palm, snow, autumn and glowing mushrooms. They run from rocks you can cross in a few steps to places 100 m across, and the large ones have a village with a fire going. Each has something on it: a wreck to salvage, a brazier and berries, a hot spring, a shrine, buried treasure, a stone arch or a live volcano.
- **Under the water** there are plains, long trenches, coral fields and kelp, with shipwrecks, drowned towns, whale bones, crystals, giant stone heads and air vents.
- **Charting:** set foot on a new island to put it on the map. It pays 20 to 90 coins, more the farther out you are.
- Beaches and wrecks restock every day. Fish and the shark follow the crew.
- The round map shows how far you are from home and how many islands you've charted. Grey dots are uncharted.
- Leave a boat behind, far from everyone, and it drifts back to the dock. If you pass out, you wake up at home.

### What you'll run into
All of this happens past 230 metres from home.

- **Pirates:** a pirate ship comes over the horizon every few minutes. Press **E** at one of the two deck cannons, then aim and click. The red ring shows where to aim so she sails into it. Sinking her pays 170 coins or more. You can also outrun her: get 165 m clear and she gives up.
- **Leaks:** a hit opens a hole below deck. Tap **E** on it three times to patch it, and the pumps clear the water. Water slows the ship, and if the hold fills up the pirates come aboard and take up to 150 coins. Gales open leaks too.
- **Trawl net:** press **E** at the drum on the stern to lower it, sail at a steady pace in deep water, then haul it in. A full net is ten fish. It tears if you cross the shallows.
- **Cargo:** the notice board in every village has a load for another village. The farther it is, the more it pays. One load at a time.
- **Bottles:** sail or swim over a floating bottle. Some hold a treasure map. Follow the red dot to the X and tap **E** to dig.
- **Whales:** when one comes up, press **P** while it's in view. Dr. Fathom pays 60 coins for the picture, and 220 for the white one.

### Shipwrights
Every island village has a shipwright. The round map marks them as "Uncharted village, with a shipwright" until you've been there. Press **E** at the stall. Everything you buy shows on the ship.

| Upgrade | Levels | What it does |
|---|---|---|
| Iron Plating | 3 | 20% of hits and gales bounce off, per level |
| Heavy Cannons | 2 | One more damage per shot, per level |
| Powder Racks | 2 | Cannons reload 25% faster, per level |
| Brass Ram | 1 | Hit a pirate bow first at speed for three damage |
| Bilge Pump | 2 | Clears the hold even while she's leaking. At level 2 a single leak can't fill it |
| More Sail | 3 | 12% faster, per level |
| Wide Net | 2 | 5 more fish in the trawl net, per level |
| Ice Chest | 1 | Trawled fish that don't fit your bag sell at full price |
| Crow's Nest | 2 | See 40% farther on the round map, per level |
| Searchlight | 1 | Lights the sea ahead |
| Feather Beds | 2 | Bunks and benches heal faster |

The last level of anything with more than one is only fitted at yards over 1,000 m from home. Prices go up with each level.

### The radio
The Tool Shed sells a Pocket Radio for 65 coins, on every map. Carry it and press **Q** to turn the dial. It keeps playing after you swap to another tool. Friends within about 30 m hear it too, and everyone hears the same moment of the same song.

| Station | What's on |
|---|---|
| Lagoon 88.1 | Slow, warm beats |
| Rustbucket Rock 94.5 | Surf rock |
| The Salty Accordion 97.3 | Reels and waltzes |
| Neon Tide 101.9 | Synths |
| Deep Blue Jazz 104.2 | A trio, two of whom are the same octopus |
| Squawk Talk 107.7 | All talk |
| Your music | MP3 and OGG files of your own |

For your own music, open Settings, press "Open your radio folder" and put files in it. Only you hear that station.

The songs were written for this game and are made by `extras/music/make.py`, so nobody else owns them.

### Boat damage
This works on every map. Boats lose health when you run into something, and the faster you hit it the worse it is. Sharks, tentacles, lightning, cannonballs and a fusefish going off aboard hurt them too. A bar above your own health shows what's left.

- Below half health a boat slows down. Below 40% it smokes.
- A small boat that runs out of health sinks. You end up in the water, and the boat is back at the dock at half health.
- A ship never sinks, but it limps at under half speed. A hard crash can also spring a leak.
- Lying still near home mends a boat for free. Shipwrights sell repairs, and a new day starts with everything mended.

### Lava
The craters on volcano islands kill you as soon as you touch the lava. You wake up at camp without your bag.

### Diving
Get in the water and press **C** (or Ctrl, or LB). You swim wherever you look. **Space** goes up, **C** goes down, **Shift** goes faster, and **click** fires the harpoon.

- **Air:** 30 seconds to start with. It refills at the surface, and in the bubbles over a vent.
- **Depth:** your suit has a limit. Go past it and the pressure hurts.
- **Harpoon:** tougher fish take two or three hits. Aim at the shark to scare it off.
- **Sea floor:** press **E** on oysters and sunken chests for coins.
- Jellies sting, the shark follows you down, and cold water costs you warmth.

The **Dive Shop** is on the pier past the campfire.

| Gear | Does | First price | Levels |
|---|---|---|---|
| Air Tank | 25 more seconds | 60 | 3 |
| Diving Suit | 14 m, then 28, 44 and 72 | 80 | 3 |
| Flippers | Swim 15% faster | 50 | 2 |
| Harpoon Gun | Reaches 4 m farther | 60 | 2 |

### Quests
Four people have work for you: Nell at the lighthouse, Barnacle Jo on The Long Regret, Moss on Mossback and Dr. Fathom at her station. Press **E** to talk, and again to claim your reward. The whole crew shares quests. The round map shows who has something for you, and where a lost item lies.

There are 18 quests, and six of them send you past the edge of the chart. What It Was Guarding opens when Jo, Moss and Dr. Fathom have nothing left to ask.

### Fish
13 new kinds: four for the rod and nine for the harpoon, each at its own depth. They have their own page in the journal (**J**).

## What to do with a fish
- **Red cooler:** throw it in, and it counts toward the day's quota.
- **Fish Market:** pays coins. The rate changes daily, and the wanted fish pays double.
- **Campfire:** press **R** to eat one.

When the day ends, whatever is still in your bag can be sold during the market, but it spoils when the next day starts.

## Stores
Seven stores with shopkeepers stand around the home island. Walk up to a shopkeeper and press **E** to open their shop. Everything they sell stands on a 3D shelf: point at something to spin it, click it to see it up close, then buy or use it. The Fish Market shows your own fish, so you can sell them one at a time or all together. **E**, **I** or **Esc** leaves the counter. They're open all day, and between days there's an untimed market. Press **Enter** when you're done.

| Store | Sells |
|---|---|
| Fish Market | Buys your fish |
| Lures & Bait | Boss lures in free play, and five lures. Everyone in the crew can use the ones you own, one at a time each |
| Rod Shop | Four rods, plus line and reel upgrades |
| Boatyard | Five boats and a motor upgrade |
| Hats & Pets | Five hats and three pets |
| Tool Shed | Eight hand tools |
| Outfitter | Coat, boots, knife, lunch box, fire pit, bigger basket, hot chowder, first aid, firewood and crab pots |

## Boats
Press **E** beside a boat to board. The first person aboard drives with **WASD**. Everyone aboard can fish, but the driver can't steer while fishing. **E** hops out, and Space ducks a gull.

| Boat | Price | Good for |
|---|---|---|
| Old Dinghy | free | Four seats |
| Swan Boat | 80 | The shark leaves your line alone |
| Red Rocket | 130 | Speed |
| The Stout Trawler | 170 | A 20 m ship you can walk around in, with room for the whole crew |
| Hovercraft | 220 | Driving right onto beaches |
| The Gilded Hog | 500,000 | The same ship in gold. Showing off |

### The ship
The trawler is big enough to live on. It waits off the end of the east dock, and in the deep sea you start with one.

- **E** beside the hull puts you on deck. You walk about freely, even while a friend is steering.
- **Steer:** go into the wheelhouse and press **E** at the wheel. **E** again lets go of it.
- **Fish** from anywhere on deck. **E** at the side climbs off, or jump the rail.
- **Below deck:** the stairs behind the mast go down into the hull, where the view switches to first person.
- **Cook and warm up:** press **R** at the stove below or at the fire on the foredeck. Neither goes out.
- **Sleep:** press **E** at a bunk. You heal while you lie there. In free play and the deep sea, once the whole crew is asleep it's the next day.
- **Socialize:** sit at the mess table, on the deck benches or in the wheelhouse. **R** raises a mug, which warms and heals everyone sitting down. There's a gramophone below.
- **Radio:** in the wheelhouse, Nell tells you what weather is coming next.

### Weather and waves
The weather changes about once a minute: calm, breeze, long swells, rain, fog, snow, squalls and gales. The line above the round map tells you what it's doing and how high the waves are.

- Boats and swimmers go up and down with the waves. They're biggest in the open sea and flat near land.
- Big seas slow small boats down, and rough water brings up rarer fish.
- Rain, snow and storms cost warmth. Being inside the ship doesn't.
- Lakes get the milder kinds, and the waves there are less than half as high.

## Maps
Pick one on the start screen: **Lantern Isle**, **Frostbite Bay** (colder) or **Coral Lagoon** (hungrier). In co-op the host's choice counts. Each has six places to sail to:

- **Wreck:** crates of coins and driftwood
- **Grove:** berries and a brazier that never goes out
- **Deep water:** the rarest fish
- **Hot spring:** warms and heals you
- **Shrine:** give it a fish for a blessing, twice a day
- **Treasure beach:** dig where X marks the spot

Each place has fish found nowhere else. The round map turns with your camera and names what you're facing.

## Staying alive
- **Food** drops all day. Press **R** at the campfire to eat one fish from your bag. Bigger fish fill you more, but you can't bank what you eat.
- **Warmth** drops with the weather, fastest in the storm and in the water. Stand by the campfire to recover.
- **Health** falls when you're starving or frozen, or when the shark, lightning, a Fusefish or the sky hurts you. It comes back while you're fed and warm.
- **The campfire** burns down, faster in rain. Pick up driftwood on the beach with **E** (carry up to three) and press **E** at the fire.
- **Passing out:** a friend has 25 seconds to reach you and tap **E** five times. Otherwise, or alone, you lose your bag and a lantern.
- Hungry anglers can't run. Cold hands strain the line.

## Challenges
- **Bounties:** two each day, shown top right, paying extra coins.
- **Thief gulls** (from day 2): carry three or more fish and one may dive at your bag. Jump as the ring closes.
- **The shark** (from day 2): eats fish off your line if you reel too slowly, and bites swimmers.
- **Furious finale:** at half health the beast sends lightning and hooks together.
- **Difficulty:** Easy, Normal or Nightmare on the start screen. Nightmare has one lantern and threats from day 1. In co-op the host's choice counts.

## Artwork
All 2D art is in `art/` as PNG files: title picture, logo, icon, startup picture, one picture per fish (`fish_0` is the first row of the `FISH` table, and so on), shop pictures (`up_...`, `rod_...`, `lure_...`, `boat_...`), status icons and map pictures. To replace one, save your own picture under the same name.

## Pacing
Days last five minutes. To speed things up or slow them down, change `DAY_TIME`, `BOSS_TIME` and `CALM` at the top of `scripts/game.gd`. Fights run at 0.8 speed, set at the top of `_fight` in `scripts/player.gd`.

## SPOILER: the secret level
- Three scraps of map are hidden in a run. The first hole you dig on the treasure beach each day has one, and wreck crates sometimes do.
- With all three, press **E** at the open chest on the treasure beach. The day's clock stops while you're gone.
- Captain Oinkbeard guards the vault. Aim at the coin slot on his back, click and reel. Jump his shockwaves and dodge the giant coins.
- Each crack pays 2,500 coins. Breaking him pays 1,000,000.
- If he wins, he takes one scrap back. He can be broken once per run.
- To test it quickly, enter the name **Oink** on the start screen. The run begins with all three scraps, and you still have to sail to the chest.

## SPOILER: the other secret
- Deep Sea Adventure only. Three black stones stand on the sea floor and aren't on the map. They hum when you swim close. **E** touches one, and each one tells you roughly where the next is. An offering at the shrine gives the first hint.
- With all three lit, something appears on the map. It's 38 m down, so bring Pressure Suit level 2, then knock with **E**.
- Cthulhu: harpoon either eye while they're yellow. "LOOK AWAY!" means turn the camera away from him before his eyes go red. Swim out of the purple spheres before the claws close. From half health he also breathes in: swim away and hold Shift.
- The day's clock stops while you're in there. If the whole crew falls asleep or time runs out, you wake up at the dock and can knock again.
- The first win pays 5,000 coins, a hat and a trophy. Later wins pay 500.
- To try it quickly, set your name to `fhtagn` before starting: then pick The Deep Sea: the stones are already lit and you have 5,000 coins for gear.

## Where to change things
- Deep sea: `DIVE`, `QUESTS`, `FOLK`, `SUIT_DEPTH` and `TANK_AIR` in `scripts/kit.gd`. Rules are in `scripts/voyage.gd`, and the sea floor and everything on it is in `scripts/reef.gd`
- Endless ocean: island kinds, landscapes, names and how close together things are sit at the top of `scripts/ocean.gd`. `bed` and `rise` in the same file shape the floor and the islands
- Ship: rooms, walls, seats and bunks are lists at the top of `scripts/ship.gd`
- Weather: what follows what is in `scripts/weather.gd`. How it looks and how high the waves go is `WEATHERS` in `scripts/world.gd`
- Ship upgrades: `UPGRADES` and `SHIPYARD` in `scripts/kit.gd`. What they look like is `fittings` in `scripts/ship.gd`
- Radio stations, DJs and shows: `STATIONS` in `scripts/radio.gd`. New talking needs `extras/voices/make.py` to be run again
- Boat damage and repairs: `scripts/wear.gd`
- Pirates, leaks, the net, cargo, bottles and whales: `scripts/wilds.gd`. The numbers are at the top
- Voices: `CAST` in `extras/voices/make.py` picks each character's voice. After changing a spoken line, run that script again to record it. Playback is `scripts/voice.gd`
- Hats, pets, trophies and surprises: `HATS`, `PETS`, `TROPHIES` and `EVENTS` in `scripts/kit.gd`
- Maps, their colours and where the islands sit: `MAPS` in `scripts/kit.gd`
- Boat handling: `drive` in `scripts/game.gd`
- Survival: `CHILL` in `scripts/kit.gd`, `HUNGER` and friends at the top of `scripts/game.gd`
- Bounties and difficulty: `JOBS` and `LEVELS` in `scripts/kit.gd`
- First person: `_look_out()` in `scripts/player.gd`
- Cooler: throwing range, the gold ring and what counts as a hit are in `scripts/cooler.gd`
- Looks: every choice and colour is in `FIELDS` in `scripts/looks.gd`, with the models below it. The screen is `scripts/mirror.gd`
- Tools: names and prices are in `TOOLS` in `scripts/kit.gd`. Reload times, reach and what they do are in `scripts/tools.gd`
- Shops: the screen is `scripts/shop.gd`, and the 3D model of every item is in `scripts/goods.gd`
- Fish, upgrades, quotas, rods, lures, boats and stores: tables at the top of `scripts/kit.gd`
- Day length, lanterns, crew size: top of `scripts/game.gd`
- The story: `STORY` in `scripts/kit.gd` for the journal, and `scripts/cast.gd` for Nell and the props
- Boss lures and free-play weather: `CALLS` and `FREE_DAYS` in `scripts/kit.gd`. Boss toughness: `_boss_size` in `scripts/game.gd`
- Animations: `_animate` and `CLIPS` in `scripts/player.gd` for anglers, `_tend`, `_sway` and `_scuttle` in `scripts/world.gd` for shopkeepers, the cooler and crabs
- Octagon intro: timing is in `CUTS` at the top of `scripts/intro.gd`. The logo is `art/octagon.png`, with `art/octagon_asleep.png` for before the eyes open
- The other secret: rules and rewards are at the top of `scripts/dream.gd`, his model is `scripts/sleeper.gd`, and the stones are in `_build_secrets()` in `scripts/reef.gd`
- Backpack: rules in `scripts/pack.gd`, the screen in `scripts/backpack.gd`
- Cutscenes: start a caption with `Nell: ` and she says it. Otherwise it's the narrator. Camera moves, captions and timing are all in `_write` in `scripts/cutscene.gd`
- Reeling difficulty: `_fight` in `scripts/player.gd`
- Colours and weather for each day: `LOOKS` in `scripts/world.gd`
- Water, sky, grass, leaves and clouds: `shaders/`

The host decides catches, prizes and money. Each player's own game runs their movement and reeling, which is fine among friends but not cheat-proof.

## Credits
The voices were made with [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M), an open text-to-speech model under the Apache License 2.0.
