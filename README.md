# Food Fight (working title)

A first-person shooter set in a mall food court where every weapon is food.
Fast free-for-all: everyone fights everyone. Dash, slide, crouch, lie down
and double jump around food-themed maps. Get the most kills before the timer
runs out, or be the first to 15.

## What's in the game

**The lobby:** everyone waits here between matches. A menu pops up to vote
for the next map and mode. The boxes along the sides are for practicing your
movement.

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

Soda cups on some tables and counters give you health back.

**Movement:** you run faster than normal Roblox, and you can:

| Key | Move |
| --- | --- |
| Shift | Dash in the direction you're moving (works in the air) |
| Hold C or Ctrl | Crouch (smaller and harder to hit, but slower). Press it while running to **slide** first, then you stay crouched while you hold it |
| Z | Lie down (prone): very low to the ground, crawl slowly. Press Z again or Space to get up |
| Space in the air | Double jump (Space also gets you up, or jumps you out of a slide) |

Everyone sees you crouch, lie down and slide, and shots hit where your body
really is. On phones there are Crouch (a toggle), Lie down and Dash buttons.

**Other keys:**

| Key | What it does |
| --- | --- |
| Click | Fire |
| Hold right-click | Aim down sights: the weapon comes up to the middle of the screen and the view zooms in. How far depends on the weapon (assault rifle the most, shotgun the least; the sniper uses its scope). Shots spread less and kick less, but you walk slower |
| 1-3, mouse scroll wheel, or click a picture | Switch weapons (Primary, Secondary, Melee) |
| R | Reload |
| G | Throw your grenade (or drop your trap) |
| H | Sugar packet: pour it into your mouth to heal (see below) |
| B | Store (only in the lobby) |
| V | Hide or show the vote menu (lobby) |

**Health:** everyone has 200 health. After 5 seconds without getting hit,
health slowly comes back by itself. Most guns do less damage far away, so
each weapon has a range it's best at.

**Sugar packet (H):** press H to pour a sugar packet into your mouth. Pouring
takes about a second and you can't shoot while you do it (shooting, switching
weapons, dashing or sliding cancels it). Then you heal 80 health over 3
seconds, and the ability has an 18 second cooldown, shown in the box at the
bottom of the screen.

**Weapons and the store:** your hotbar at the bottom of the screen shows a
picture of each of your three weapons, a Primary, a Secondary and a Melee
(the one in your hands is raised and outlined in its rarity color). You spawn
with the Primary in your hands. You also
carry a Throwable (2 grenades or traps per life, 1 Watermelon) that you throw
with **G**; the box next to the sugar packet shows how many you have left.
Earn coins from kills (10), finishing a match (15)
and winning (50), then press **B** to buy new food weapons, equip them, and
upgrade their rarity (Common, Uncommon, Rare, Epic, Legendary, Mythic). Each
upgrade adds damage and ammo. Every weapon is made by a food court
"faction" that gives it a small bonus. The store only opens in the lobby
between matches, so nobody changes weapons mid-fight.

First batch of weapons:

| Slot | Weapons |
| --- | --- |
| Primary | Cheeseburger (assault rifle), Ketchup Bottle and Boba Tea (SMGs), Bucket of Chicken (LMG), Footlong Hot Dog (sniper), Popcorn Bucket (shotgun), Oversized Burrito (rocket launcher) |
| Secondary | Mustard Bottle (pistol), Hot Sauce Bottle (burning pistol), Juice Box (burst pistol) |
| Melee | Baguette (bat), Pizza Cutter (knife) |
| Throwable | Meatball (grenade), Slushie (freeze grenade), Watermelon (heavy grenade), Banana Peel (slip trap), Bubble Gum (sticky trap) |

Status effects: **Burn** (damage over time), **Slow** (frozen), **Root**
(stuck in gum), **Slip** (fall over). Anyone with an effect glows in its color.
Your own traps never catch you (even after you respawn), and teammates'
traps and shots don't hurt you in team modes. Your own grenades still do half
damage to you if you stand too close.

**How it looks and feels:** bright, colorful lighting with glowing tracers,
cartoon outlines around every fighter, and your own arms (in dark chef
sleeves) holding the food in first person. Weapons sway when you turn, bob when you
run, kick when you fire, tip down when you reload, and tilt when you slide.
Hits show a hit marker and a damage number (gold for headshots, red for the
kill), the kill feed shows a little picture of the food that did it, getting hit flashes the screen edges red with an arrow pointing at
whoever shot you, explosions shake the screen, and dashing or sliding
widens the view for a moment.

**Bots:** if there aren't 6 fighters, bots join the match. They look like
normal Roblox players: each one wears a random outfit from the Roblox catalog
(shirt, pants, hair, sometimes a hat or glasses, and a skin tone) and walks,
runs and jumps with the normal Roblox animations. Each one gets a random
loadout and a random skill level (aim, reaction time, movement). Change what
they wear in `src/server/BotOutfits.luau`.

**Matches:** between matches you wait in the lobby, where a menu pops up to
vote for the map and game mode. Matches are 2.5 minutes of free-for-all, and
the first to 15 kills wins early. The scoreboard on the right shows the top 5
(and you, if you're further down), bots included.

**Saving:** coins and weapons save between visits once the game is published
and **Game Settings > Security > Enable Studio Access to API Services** is on.
Without that, everything still works but resets when you stop.

## Changing the game

All the numbers are in plain files you can edit:

- `src/shared/GameConfig.luau`: match length, kills to win, health (`MaxHealth`), how fast health comes back (`RegenDelay`, `RegenPerSecond`), a single `DamageMultiplier` that makes every weapon stronger or weaker, coin rewards, bot count and skill, movement speeds (including crouch and lying down), the sugar packet (`Sugar`), and the field of view.
- `src/shared/WeaponConfig.luau`: every weapon (damage, fire rate, ammo, damage falloff, effects, colors, price), plus rarities and factions. Copy a block to add a new weapon and it appears in the store.
- `src/shared/WeaponLooks.luau`: what each food weapon looks like (built from simple shapes) and where it sits on your screen in first person (`Hold`).
- `src/client/Viewmodel.luau`: how big weapons look in your hands (`VIEW_SIZE`). To try sizes while play-testing, type this in Studio's command bar (View > Command Bar): `game.Players:GetPlayers()[1]:SetAttribute("ViewSize", 1.2)` (20% bigger; 0.8 = smaller), or move it with `game.Players:GetPlayers()[1]:SetAttribute("ViewOffset", Vector3.new(0, 0.1, 0))` (right, up, back).
- `src/shared/WeaponConfig.luau`: `AimByClass` sets how far each kind of weapon zooms when you aim down sights.
- `src/server/BotOutfits.luau`: the catalog clothes, hair and hats bots wear.
- `src/shared/Stances.luau`: how low you go when crouching, sliding and lying down.
- `src/server/Maps/`: one file per map. `Maps/init.luau` is the list of maps in the vote.
- `src/server/Graphics.luau`: lighting, haze, glow and colors. It removes the
  extra Atmosphere, Bloom, SunRays and DepthOfField that a new Studio place
  comes with, because two of each washes the picture out.
- `src/client/`: what each player's computer does: first-person arms (`Viewmodel`), camera feel (`CameraFx`), effects (`ClientVfx`), the screen (`Hud`), movement and weapons.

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
