# Food Fight (working title)

A first-person shooter set in a mall food court where every weapon is food.
Fast free-for-all: everyone fights everyone. Dash, slide and double jump
around food-themed maps. Get the most kills before the timer runs out, or be
the first to 15.

## What's in the game

**The lobby:** everyone waits here between matches. Stand on a glowing pad to
vote for the next map. The boxes along the sides are for practicing your
movement.

**The maps** (picked by vote, or at random if nobody votes):

- **Food Court**: big and open. Food stalls around the walls, lots of tables, a tree in the middle.
- **Pizza Kitchen**: tight lanes between steel counters, pizza ovens, and a walk-in fridge.
- **Rooftop Diner**: open sky at sunset, a raised deck with ramps, umbrella tables and a water tower.

Soda cups on some tables give you health back.

**Movement:** you run faster than normal Roblox, and you can:

| Key | Move |
| --- | --- |
| Shift | Dash in the direction you're moving (works in the air) |
| C or Ctrl | Slide while running (jump to cancel it) |
| Space in the air | Double jump |

**The weapons** (you get all four when a match starts):

| Key | Weapon | What it does |
| --- | --- | --- |
| 1 | Ketchup Blaster | Hold the mouse to spray fast, weak shots |
| 2 | Corn Cob Sniper | Slow, big damage, accurate. Right-click to zoom |
| 3 | Melon Lobber | Throws a watermelon that drops and splatters an area |
| 4 | Baguette Bat | Close-range bonk that knocks people back |

Headshots do 1.5x damage with the Ketchup Blaster and Corn Cob Sniper.

**Matches:** 20 seconds in the lobby to vote, then a 2.5 minute free-for-all.
First to 15 kills wins early. The scoreboard is the player list in the top
right (press Tab), which shows Kills and Deaths. You respawn 2 seconds after
being knocked out, at the spawn point farthest from other players, with
2 seconds of spawn shield.

## Changing the game

All the numbers are in plain files you can edit:

- `src/shared/GameConfig.luau`: match length, kills to win, health, respawn time, and movement speeds (dash, slide, double jump).
- `src/shared/WeaponConfig.luau`: damage, fire rate, range, splash size, colors for each weapon. Copy a block to add a new weapon.
- `src/server/Maps/`: one file per map. `Maps/init.luau` is the list of maps in the vote. To add a map, copy a map file, change it, and add it to that list.
- `src/server/Lobby.luau`: the lobby.
- `src/server/WeaponFactory.luau`: what each weapon looks like.

While `rojo serve` is running (see below), saving a file updates Studio right away.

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
3. Click the **Plugins** tab, click **Rojo**, then click **Connect**. The scripts appear in
   ServerScriptService, ReplicatedStorage and StarterPlayerScripts.
4. Press **Play** (or F5). You start in the lobby. After the vote, the map builds itself and you spawn holding food.
5. To test with more than one player: open the **Test** tab, set **Clients and Servers**
   to 2 players, and click **Start**. Two game windows open so you can fight yourself.
6. Press **Stop** when you're done. Use **File > Save to Roblox** to keep the place.

### If something goes wrong

- **`rokit` or `rojo` is "not recognized"**: close PowerShell and open a new one. If it still fails, run the Rokit install line again.
- **Rojo won't connect in Studio**: make sure the PowerShell window with `rojo serve` is still open and shows no errors.
- **Nothing happens when you press Play**: open **View > Output** in Studio and look for red error text.
