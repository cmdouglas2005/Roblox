# Food Fight (working title)

A first-person shooter set in a mall food court where every weapon is food.
Each match is either Free-for-All (everyone fights everyone, first to 15
kills) or Team Deathmatch (Team Ketchup against Team Mustard, first team to
40), picked at random. Slide, crouch and lie down around food-themed maps,
throw grenades and traps with three abilities (Q, E, X), earn medals for great
plays, and pick perks like double jump and dash.

## What's in the game

**The lobby:** a giant 80s retro food court, with a checkered floor, neon
signs, palm trees, a big fountain under a skylight, a sunset mural, an arcade
and a diner corner. Everyone waits here between matches, in third person so you
can see your character. A menu pops up to vote for the next map: it offers
3 random maps (never the one you just played, unless there aren't enough),
each on a card with a picture of the map. One vote each; click another map
to move your vote. Keep it open to play the next
match. Close it with the X or **V** to stay in the lobby instead (to shop,
change your loadout or practice): the match starts without you, and you can
join it any time with **PLAY** (or **P**). The PLAY NEXT MATCH button (or
**V**) brings the vote menu back. If nobody has the vote menu open when the
countdown ends, the lobby waits until someone does.

Walk up to any restaurant counter (or the pretzel cart) and press **E** to
open the Store, or to the lockers by the doors to open your Loadout (**B** and
**L** still work from anywhere in the lobby). The restaurants are 80s takes
on the weapon brands (sushi, noodles, pizza, burgers, tacos, boba, fried
chicken, ice cream, and the pretzel cart). The HIGH SCORES
board by the doors lists the highest levels in the server. The JUMP PRACTICE
boxes by the entrance get taller one by one, for practicing your movement.
The colors warm up a little while you're in the lobby and go back to normal
in a match.

**The maps** (picked by vote, or at random if nobody votes):

- **Food Court**: big and open. Food stalls around the walls, lots of tables, a tree in the middle.
- **Pizza Kitchen**: tight lanes between steel counters, pizza ovens, and a walk-in fridge.
- **Rooftop Diner**: open sky at sunset, a raised deck with ramps, umbrella tables and a water tower.
- **Mall**: the biggest map, two floors. A long main hall with an open atrium,
  two escalators and bridges runs from the entrance hall (fountain, stairs) to a
  two-story food court with balconies. 14 stores you can walk into (clothes
  racks, bookshelves, arcade machines, fish tanks, sofas...), each with a back
  door into the service hallways behind them, so you can sneak around. Bots fill
  this map up to 10 fighters. Change the store names and insides in the
  `STORES` list at the top of `src/server/Maps/Mall.luau`.
- **Bar & Diner** (built by Ropilot): a huge two-floor diner under a glass
  roof, sized for about 25 players. A Greasy Spoon diner with booths, a long
  counter and a kitchen; an island soda bar with a bottle tower, a milkshake
  counter and a live music stage in the middle; a pool hall with arcade games
  and a crate storage room. Balconies run all the way around upstairs, with two
  bridges across and four staircases. Bots fill it up to 16 fighters. Its
  furniture is copied from **ServerStorage > BarDinerProps** (and soda machines
  and planters from **ServerStorage > FoodCourtProps**), which live only in the
  place file.

Soda cups on some tables and counters give you health back.

**Movement:** you run faster than normal Roblox, and you can:

| Key | Move |
| --- | --- |
| Tap C or Ctrl | Crouch: you take a knee when you stop (one foot forward, the other knee on the floor) and walk low when you move. Smaller and harder to hit, but slower. Tap again to stand up |
| Tap C or Ctrl while running | **Slide**: feet first along the floor with a burst of speed that slows down (the body uses Ropilot's slide pose: right leg out in front, left leg tucked, left arm out for balance). Keep holding to stay crouched at the end |
| Hold C or Ctrl | Lie down (prone): flat on your stomach, up on your elbows with your weapon out in front. Walk to army-crawl slowly (your elbows and knees take turns). Tap C or Ctrl, or press Space, to get up |
| Space | Jump (also gets you up, or jumps you out of a slide and keeps the speed) |
| Shift | Dash where you're moving, works in the air (**Hot Sauce** perk only) |
| Space in the air | Double jump (**Jumping Beans** perk only) |

Everyone sees you crouch, lie down and slide (with dust flying up when you
slide), and shots hit where your body really is. Your camera glides down and
up instead of jumping. On phones the Crouch button works the same way (hold
it to lie down), and a Dash button shows up if you have the Hot Sauce perk.

**Other keys:**

| Key | What it does |
| --- | --- |
| Click | Fire |
| Hold right-click | Aim down sights: the weapon comes up to the middle of the screen and the view zooms in. How far depends on the weapon (assault rifle the most, shotgun the least; the sniper uses its scope). Shots spread less and kick less, but you walk slower |
| 1-3, mouse scroll wheel, or click a picture | Switch weapons (Primary, Secondary, Melee) |
| R | Reload |
| F | Quick melee: swing your melee weapon without switching to it, then you're straight back on your gun |
| Q, E, X | Use one of your three abilities: throw a grenade or drop a trap. Each one recharges on its own |
| H | Sugar packet: pour it into your mouth to heal (see below) |
| G | Emotes: pick an emote that everyone can see (see below) |
| Hold Tab | Scoreboard: everyone's level, kills, deaths, assists and ping |
| B | Store (in the lobby) |
| L | Loadout: pick your weapons, your abilities and your perks (in the lobby) |
| 1-5 (Loadout open, in the lobby) | Switch loadout presets |
| V | Hide or show the vote menu (lobby). Hidden means you stay in the lobby |
| P | Play: jump into the match from the lobby |
| E (in the lobby) | Open the Store or your Loadout when you stand at a restaurant counter or the lockers |

A short list of the keys shows for a few seconds when you join, then fades.
Every key is listed in **SETTINGS > CONTROLS**. K doesn't do anything.

There's no mouse pointer while you play (just the crosshair). It comes back
when a menu is open.

**Crosshairs:** each kind of weapon has its own: a cross for assault rifles,
a T for SMGs and machine pistols, a big cross for LMGs, a circle for
shotguns, side lines for pistols, a ring for snipers (before the scope comes
up), a ^ with drop marks for rocket launchers, and slashes for melee. The
lines spread apart to show how far shots can spread.

**Settings:** click **SETTINGS** in the lobby. It has three tabs, and
everything you pick is saved:

- **CROSSHAIR**: pick one style for every weapon, and its color.
- **COMFORT**: **Screen shake** Full, Low or Off (explosions, getting hit,
  firing kick and the view widening when you dash or slide), and **Flashes**
  Full or Reduced (muzzle flashes, explosions and the red edges when you get
  hit).
- **CONTROLS**: every key in the game.

**Health:** everyone has 200 health. After 5 seconds without getting hit,
health slowly comes back by itself. Most guns do less damage far away, so
each weapon has a range it's best at.

**Sugar packet (H):** press H to pour a sugar packet into your mouth. Pouring
takes about a second and you can't shoot while you do it (shooting, switching
weapons, dashing or sliding cancels it). Then you heal 80 health quickly
(over 1.2 seconds), and the ability has an 18 second cooldown, shown in the
box at the bottom of the screen.

**Body animations and emotes:** other players see your character hold its
weapon properly: two-handed guns (rifles, shotguns, snipers, LMGs and rocket
launchers) at the shoulder, one-handed guns out in front. They also see it
kick back when a one-handed gun fires, raise a two-handed gun to the eye
after an aimed shot, reload, and throw (thrown weapons and abilities).
Everyone runs with the game's own sprint, bots too. Press **G** (or the
EMOTES button on the left) to pick an emote: Eat Donut, Chef's Kiss or
Victory Dance (it keeps going until you stop). Moving, jumping, shooting or
switching weapons stops it. Matches are first person, so you only see your
own emotes in the lobby. Ropilot made these animations.

**Weapons and the store:** your hotbar at the bottom of the screen shows a
picture of each of your three weapons, a Primary, a Secondary and a Melee
(the one in your hands is raised and outlined in its rarity color). You spawn
with the Primary in your hands.

**Abilities (Q, E, X):** grenades and traps are free abilities, and you
carry three, one on each of **Q**, **E** and **X**. Pick them in your
**Loadout** (press **L**, click LOADOUT, or walk up to the lockers in the
lobby): click ABILITY (Q), ABILITY (E) or ABILITY (X), then an ability. Each
ability can only be on one key, so picking one that's already on another key
swaps them. Everyone starts with Banana Peel on Q, Meatball on E and Slushie
on X. Each one recharges on its own after you use it: the three boxes next to
the sugar packet show a picture of each with its key, and drain while they
recharge (Meatball 12 s, Banana Peel 14 s, Slushie 15 s, Bubble Gum 16 s,
Watermelon 20 s). Bots carry three random ones. If you saved one ability
before, it's on E now.

Earn coins from kills (10), assists (3, see below), finishing a match (15)
and winning (50), then press **B** to buy new food weapons and upgrade their
rarity (Common, Uncommon, Rare, Epic, Legendary, Mythic). Each upgrade adds
damage and ammo. Every weapon is made by a food court "faction" that gives it
a small bonus. Equip what you own in the Loadout (**L**), which shows a 3D
picture of each weapon. The store and loadout only work in the lobby, so
nobody changes weapons mid-fight.

**Loadout presets:** you have 5 saved loadouts, along the top of the Loadout
(**L**). Each one remembers its weapons, its three abilities and its two
perks. Click one (or press **1-5** while the Loadout is open) to switch to it:
the one you're using is lit up, and whatever you equip goes into it. Point at
a preset to see what's in it. The pencil (✏️) renames the one you're using
(up to 16 letters, checked by Roblox's chat filter; leave it empty to put the
number back). Everyone starts with 5 copies of the loadout they had, called
Loadout 1 to Loadout 5. Presets save with your coins and weapons. Like the
rest of the Loadout, presets only switch in the lobby: between matches, or
press **BACK TO LOBBY** when you get eaten, switch, then **PLAY**.

Weapons are sorted into pages, and every page has a free starter:

| Slot | Pages |
| --- | --- |
| Primary | Assault Rifles, SMGs, Shotguns, Snipers |
| Secondary | Pistols (and pocket shotguns), LMGs, Rocket Launchers |
| Melee | Everything you swing |
| Abilities (free, 3 of them on Q, E, X) | Grenades, Traps |

Weapons in this batch:

| Page | Weapons |
| --- | --- |
| Assault Rifles | Cheeseburger (starter), Pepperoni Pizza, Taco (3-round burst), Orange Chicken (slows) |
| SMGs | Ketchup Bottle (starter), Boba Tea, French Fry Carton, Chicken Nugget Box |
| Shotguns | Popcorn Bucket (starter), Hard-Shell Taco (burns), Fortune Cookie, Waffle Cone (slows), Double-Barrel Corn Dog |
| Snipers | Footlong Hot Dog (starter), Churro (marksman), Shish Kebab (heavy) |
| Pistols | Mustard Bottle (starter), Hot Sauce Bottle, Juice Box, Soy Sauce Dispenser, Wasabi Tube, Coffee Cup (hand cannon), Candy Dispenser and Whipped Cream Can (automatic), Mini Corn Dog and Salt Shaker (pocket shotguns) |
| LMGs | Bucket of Chicken (starter), Whole Pizza, Loaded Nachos (burns), Takeout Box |
| Rocket Launchers | Oversized Burrito (starter), Giant Soda Cup (big push), Sub Sandwich, Giant Smoothie (slows), Stuffed Calzone (burns) |
| Melee | Baguette (starter), Pizza Cutter |
| Ability (free) | Meatball (grenade), Slushie (freeze grenade), Watermelon (heavy grenade), Banana Peel (slip trap), Bubble Gum (sticky trap) |

Snipers shoot wide from the hip. Hold right-click and wait for the scope to
come all the way up for a dead-on shot. The starter Footlong Hot Dog takes 3
body shots, or a headshot plus one more hit.

**Every food is used like the real thing.** You squeeze the Ketchup Bottle
and it squirts a stream of ketchup. Boba Tea shoots tapioca pearls out of its
straw. You hold the French Fry Carton or the Chicken Nugget Box in your left
hand and throw with your right: fries fly like throwing knives and stick in
walls (and people), nuggets are thrown like rocks and bounce. The Shish Kebab
is thrown like a spear. Thrown food takes a moment to get there and drops a
little, so lead moving targets. Every other weapon now shoots its own food
too (pickles, pepperonis, popcorn, chips, salt, sauces) instead of a tracer,
and is held like the real thing: sauce bottles and the wasabi tube squish in
your fist, buckets of popcorn and chicken get jerked forward, the Whole Pizza
spins on your finger (faster while you fire), the coffee splashes out of the
lid. How each one is used is in `src/shared/WeaponUse.luau`, and how it looks
in `src/shared/WeaponLooks.luau`.

LMGs and rocket launchers are held in both hands even though they're
Secondaries. If you had one equipped as a Primary before, your Primary went
back to the starter.

**Perks:** two free passive perks, picked in the Loadout (**L**). They work
all the time (bots get two random ones):

| Perk | What it does |
| --- | --- |
| 🧀 Extra Cheese | +25 max health |
| ☕ Espresso Shot | Reload 25% faster |
| 🍟 Fast Food | Run 8% faster |
| 🍽️ Second Helping | Abilities (Q, E, X) recharge 30% faster |
| 🍭 Sugar Rush | Sugar packet (H) recharges 35% faster |
| 🥡 Leftovers | 40 health back for every kill |
| ♨️ Hot Plate | Health starts coming back after 2.5 seconds instead of 5 |
| 🔨 Tenderizer | Melee (and F) does 30% more damage |
| 🍕 Thick Crust | 25% less damage from explosions |
| 🛍️ Doggy Bag | 30% bigger magazines |
| 🥫 Jumping Beans | Double jump |
| 🌶️ Hot Sauce | Dash (Shift) |

Everyone starts with Fast Food and Espresso Shot. Change perks in
`src/shared/Perks.luau`.

**Levels and perk rarities:** you earn XP in matches and level up (your
level and XP bar are at the bottom left):

| You... | XP |
| --- | --- |
| Get a kill | 100 |
| Get an assist | 40 |
| Play a match to the end | 100 |
| Win it (or your team wins) | 200 more |

The first level takes 400 XP, each one after takes 100 more (up to 3000).
Every level up rolls a random perk at a random rarity: Common 40%,
Uncommon 30%, Rare 17%, Epic 9%, Legendary 3.5%, Mythic 0.5%. If it's rarer
than the one you have, that perk upgrades for good; if not, you get 50 coins.
Every perk stays free and unlocked at Common. Rarer perks are stronger: each
step adds 15% to the bonus, so Mythic is 1.75 times Common (Mythic Extra
Cheese is +44 health). Upgrades work from your next spawn. The Loadout (**L**)
shows each perk's rarity. Bots get random rarities. Change the XP in
`src/shared/Levels.luau` and the chances and strength in
`src/shared/Perks.luau` (`RarityChances`, `RarityPower`).

**Assists:** do more than 25% of someone's health in damage in the 15
seconds before someone else finishes them and you get an assist and 25% of
the kill coins. Change it with `AssistDamage`, `AssistShare` and
`AssistWindow` in `src/shared/GameConfig.luau`.

Status effects: **Burn** (damage over time), **Slow** (frozen), **Root**
(stuck in gum), **Slip** (fall over). Anyone with an effect glows in its color.
Your own traps never catch you (even after you respawn), and your own
grenades and rockets never hurt you (they still push you). In Team Deathmatch
your teammates' shots, grenades and traps don't hurt you either.

**How it looks and feels:** bright, cool daylight under a clear blue sky,
and a clean arena style: every map (and the lobby) is smoothed as it's built,
with light grey grid floors, navy walls and yellow cover (turn it off with
`CLEAN_STYLE` in `src/server/Graphics.luau`). Weapons are glossy, and rarer
ones twinkle with star sparkles. There's flying food and sauce,
cartoon outlines around every fighter, and your own arms (in dark chef
sleeves) holding the food in first person. Weapons sway when you turn, bob when you
run, lag a little when you start moving and lean into strafes, float when you
jump, swing up with a twist when you switch, breathe when you stand still,
kick when you fire, tip down when you reload, and tilt when you slide. The
camera leans slightly into strafes, and speed changes (aiming, crouching)
ease in instead of snapping.
Hits show a hit marker and a damage number (gold for headshots, red for the
kill), the kill feed (top right) shows a little picture of the food that did it, getting hit flashes the screen edges red with an arrow pointing at
whoever shot you, explosions shake the screen, and dashing or sliding
widens the view for a moment (turn the shake and flashes down in
**SETTINGS > COMFORT**).

**Medals:** great plays pop up medals at the bottom of the screen, each with
a sound, and give extra XP on top of the kill:

| Medal | For | Extra XP |
| --- | --- | --- |
| 🍳 Well Done | Any kill | 0 |
| 🍗 Extra Crispy | A headshot kill | 25 |
| 🍔 Double Serving | 2 kills, each within 4 seconds of the last | 50 |
| 🥞 Triple Stack | 3 kills like that | 75 |
| 🍱 Full Combo | 4 or more kills like that | 100 |
| 🍽️ Five-Course Meal | A 5 kill streak without dying | 100 |
| 🍕 All You Can Eat | A 10 kill streak | 150 |
| 👑 Endless Buffet | A 15 kill streak (and every 5 after) | 200 |
| 🔔 Order Up | The first kill of the match | 50 |
| 📦 Special Delivery | A kill from far away (90 studs or more) | 50 |
| 🧊 Served Cold | Eating whoever ate you last | 50 |
| ⭐ Head Chef | Eating whoever is in first place (once they have 3 kills) | 50 |
| 🛑 Kitchen Closed | Ending someone's 5+ kill streak | 75 |
| 🥖 Tenderized | A melee kill | 25 |
| 🌙 Closing Time | The kill that wins the match | 100 |

Change the medals, their XP and the rules (like how far away Special Delivery is) in
`src/shared/Medals.luau`.

**Killstreak meter:** on the left side of the screen. It counts your kills
since you last got eaten, and the bar fills toward the next streak medal (5,
10, 15), getting hotter as it goes.

**Bots:** if there aren't 6 fighters, bots join the match. They look like
normal Roblox players: each one wears a random outfit from the Roblox catalog
(shirt, pants, hair, sometimes a hat or glasses, and a skin tone), walks,
runs and jumps with the normal Roblox animations, and has a Roblox-style name
(like ShadowWolf123 or pixel_fox42). Each one gets a random loadout and is
easy (about half of them), medium (about a third) or hard (the rest), which
sets how well they aim, how fast they react and how often they pull the
trigger. Change the mix in `BotSkill` in `src/shared/GameConfig.luau` and what
they wear in `src/server/BotOutfits.luau`.

**Matches:** between matches you wait in the lobby and vote for the map.
Each match is 2.5 minutes, and its mode is picked at random:

- **Free-for-All:** everyone for themselves. The first to 15 kills wins early.
- **Team Deathmatch:** Team Ketchup (red) against Team Mustard (yellow), with
  bots on both teams. The first team to 40 kills wins early. Teammates have a
  team-colored outline you can see through walls.

A banner at the start says which mode it is (and your team). During a match
the top of the screen shows the score in two panels with the timer between
them: the two teams in Team Deathmatch, or your kills against the leader's in
Free-for-All. A few handy keys are listed down the right edge. The top 10
fighters show under the score with their face and kills (bots
included; in Team Deathmatch each face has its team's color). If you're
further down, your own spot shows at the end. On phones the bar is smaller
and shows the top 3: tap the arrow at its end to see all 10.

**Scoreboard (hold Tab):** everyone in the match with their face, level,
kills, deaths, assists and ping (bots included). In Team Deathmatch each team
gets its own column with its score at the top. In the lobby between matches
it lists everyone by level.

**When you get eaten:** you see who got you, what with and how much health
they had left, and the camera follows them over their shoulder until you're
back in 3 seconds. If they get eaten too, it moves on to someone else. Or press
**BACK TO LOBBY** to go shopping or change your loadout, then press **PLAY**
(or **P**) to jump back into the match.

**Watching from the lobby:** while a match is on, press **WATCH** (next to
PLAY) in the lobby to follow the fighters over their shoulder. It starts
with whoever is in first place. ◀ and ▶ (or the Left and Right arrow keys)
switch who you watch, and **STOP** or **PLAY** ends it.

**Saving:** coins, weapons, levels and loadout presets save between visits once the game is published
and **File > Experience Settings > Security > Enable Studio Access to API Services** is on.
Without that, everything still works but resets when you stop.

## Changing the game

All the numbers are in plain files you can edit:

- `src/shared/GameConfig.luau`: match length, kills to win, health (`MaxHealth`), how fast health comes back (`RegenDelay`, `RegenPerSecond`), a single `DamageMultiplier` that makes every weapon stronger or weaker, coin rewards, bot count and skill, movement speeds (including crouch and lying down), the sugar packet (`Sugar`), the field of view, and loadout presets (`LoadoutPresets`: how many, how long a name can be, and `SwitchWhenEaten`: `true` also lets you pick your next preset on the "You got eaten" screen; it's `false`, so presets switch in the lobby only).
- `src/shared/WeaponConfig.luau`: every weapon (damage, fire rate, ammo, damage falloff, effects, colors, price), plus rarities and factions. Copy a block to add a new weapon and it appears in the store.
- `src/shared/WeaponLooks.luau`: what each food weapon looks like (built from simple shapes) and where it sits on your screen in first person (`Hold`).
- `src/client/Viewmodel.luau`: how big weapons look in your hands (`VIEW_SIZE`). To try sizes while play-testing, type this in Studio's command bar (View > Command Bar): `game.Players:GetPlayers()[1]:SetAttribute("ViewSize", 1.2)` (20% bigger; 0.8 = smaller), or move it with `game.Players:GetPlayers()[1]:SetAttribute("ViewOffset", Vector3.new(0, 0.1, 0))` (right, up, back).
- `src/shared/WeaponConfig.luau`: `AimByClass` sets how far each kind of weapon zooms when you aim down sights.
- `src/server/BotOutfits.luau`: the catalog clothes, hair and hats bots wear.
- `src/shared/Stances.luau`: how low you go when crouching, sliding and lying down, the poses, and where the camera sits.
- `src/shared/Perks.luau`: the perks, what they do, and their rarities.
- `src/shared/Levels.luau`: XP for kills, assists and matches, and how much XP each level takes.
- `src/shared/Medals.luau`: the medals, their extra XP and the rules for each one.
- `src/shared/AnimationIds.luau`: the game's own animations (running, weapon holds, shooting, reloading, throwing and emotes). An Animation with the same name in ReplicatedStorage > Animations is used instead, so a new version made in Studio only needs that Animation changed.
- `src/shared/EmoteList.luau`: the emotes in the emote menu (G). Add an animation to `AnimationIds`, then a row here.
- `src/server/WeaponAnimations.luau`: which weapon animation plays when (holds, shots, aimed shots, reloads, throws); `src/server/Emotes.luau` plays emotes; `src/server/CharacterAnimations.luau` swaps the sprint into players' running.
- `src/shared/Crosshairs.luau`: the crosshair styles, which weapon uses which, the colors in Settings, and the other saved settings (screen shake, flashes).
- `src/server/Maps/`: one file per map. `Maps/init.luau` is the list of maps in the vote. Each map's `Image` is its picture on the vote card (a screenshot uploaded to Roblox); a map without one shows a dark card.
- `src/server/Graphics.luau`: lighting, haze, glow and colors, and the clean
  arena style (`CLEAN_STYLE`). It removes the
  extra Atmosphere, Bloom, SunRays and DepthOfField that a new Studio place
  comes with, because two of each washes the picture out.
- `src/client/`: what each player's computer does: first-person arms (`Viewmodel`), camera feel (`CameraFx`), effects (`ClientVfx`), the screen (`Hud`), the crosshair (`Crosshair`), the top 10 bar (`TopTen`), the Tab scoreboard (`Scoreboard`), watching other fighters (`Spectate`, `SpectateCam`), the menus (`Store`, `Loadout`, `Settings`, `VoteMenu`, `DeathScreen`, `EmoteMenu`), loadout presets (`PresetData`), movement and weapons.

While `rojo serve` is running (see below), saving a file updates Studio right away.

### Your own models (made in Studio, by Ropilot, or from the Creator Store)

Rojo only manages the code folders, so models go in a folder Rojo never
touches: **ReplicatedStorage > FoodFightModels**. Save the place (Ctrl+S)
after changing it, because these models live in your place file, not in the
code.

- **FoodFightModels > Weapons**: a Model named exactly like a weapon (for
  example `Cheeseburger`) replaces that weapon's shape-built look everywhere:
  in first person, in everyone's hands, when thrown and as a trap. Add
  Attachments named `Grip` (where the right hand holds it, front facing
  forward), `Muzzle` (where shots come out) and `Support` (left hand). A
  `Scale` attribute resizes it. Scripts inside are removed. It also shows up
  as the weapon's picture in the hotbar. The 3D Cheeseburger Ropilot made is
  already in there.
- **FoodFightModels > Maps > (map name)**: extra models copied into that map
  every time it's built (for example `Food Court`, `Pizza Kitchen`,
  `Rooftop Diner`, `Mall`, or `Lobby`). Place them around (0, 0, 0), where the maps
  are built.
- **ReplicatedStorage > Animations**: an Animation here with the same name
  as one in `src/shared/AnimationIds.luau` (for example `Sprint`) replaces
  that animation. The animations' editable sources (KeyframeSequences) are in
  **ServerStorage > RopilotAnimations**.

**Scripts always go through the code folders (GitHub), never only Studio.**
Rojo owns ReplicatedStorage > Shared, ServerScriptService > Server and
StarterPlayerScripts > Client: anything added or changed inside them in
Studio (by you or Ropilot) is overwritten or deleted the next time Rojo
syncs. Ropilot is great for models, maps and animations; ask Claude to put
any script changes into the code.

## Setting up (first time only, Windows)

You only need to do these steps once.

### 1. Get the code onto your computer

1. Install **GitHub Desktop** from https://desktop.github.com and sign in with your GitHub account.
2. Click **File > Clone repository**, pick **cmdouglas2005/Roblox**, and click **Clone**.
   It goes into `Documents\GitHub\Roblox` unless you choose another folder.

### 2. Install Rokit (it installs Rojo for you)

1. Press the **Windows key**, type **PowerShell**, and open it.
2. Paste this line and press **Enter**:

   ```powershell
   Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
   ```

3. **Close PowerShell and open it again** so it notices the new program.

### 3. Install Rojo

In PowerShell, go to the project folder and install the tools listed in `rokit.toml`:

```powershell
cd "$HOME\Documents\GitHub\Roblox"
rokit install
```

If it asks whether you trust `rojo-rbx/rojo`, type `y` and press Enter.
Check it worked with `rojo --version`. It should say `Rojo 7.7.1`.

### 4. Install the Rojo plugin in Roblox Studio

**Close Roblox Studio first**, then in the same PowerShell window run:

```powershell
rojo plugin install
```

(Or, in Studio, open the **Toolbox**, search the Creator Store for **Rojo**,
and install the one by **Rojo**.)

## Play-testing (every time)

1. Open PowerShell and start Rojo in the project folder. **Leave this window open** while you work:

   ```powershell
   cd "$HOME\Documents\GitHub\Roblox"
   rojo serve
   ```

   It should say it's listening on port 34872.

2. Open **Roblox Studio** and make a new **Baseplate** place (or open the one you saved before).
   For the best lighting, click **Lighting** in the Explorer and set **Technology** to **Future**
   (you only need to do this once per place, then save it).
3. Click the **Plugins** tab, click **Rojo**, then click **Connect**. The scripts appear in
   ServerScriptService, ReplicatedStorage and StarterPlayerScripts.
4. Press **Play** (or F5). You start in the lobby with the vote menu open. After the vote, the map builds itself and you spawn holding food. Bots join if you're alone.
5. To test with more than one player: open the **Test** tab, set **Clients and Servers**
   to 2 players, and click **Start**. Two game windows open so you can fight yourself.
6. Press **Stop** when you're done. Use **File > Save to Roblox** to keep the place.

### If something goes wrong

- **`rokit` or `rojo` is "not recognized"**: close PowerShell and open a new one. If it still fails, run the Rokit install line again.
- **Rojo won't connect in Studio**: make sure the PowerShell window with `rojo serve` is still open and shows no errors.
- **Nothing happens when you press Play**: open **View > Output** in Studio and look for red error text.
