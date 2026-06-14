# 📱 TDT Media Premium OS Tablet (qb-tablet)

A premium, fully self-contained FiveM script for the QBCore framework that merges a custom physical tablet prop with a highly realistic, interactive web-based operating system overlay (NUI). Featuring an advanced app ecosystem, live audio synchronization, legal and illegal commerce platforms, and deep framework integrations.

---

## 🌟 Key Features

*   **Prop & Animation Integration:** Spawns and attaches a custom physical tablet model (`m25_2_prop_m52_aitablet_02a`) directly to the player's right hand.
*   **Dynamic Animations:** Auto-detects whether the player is standing or inside a vehicle:
    *   *Standing/Walking:* Plays an active typing/tapping animation (`idle_a`).
    *   *Inside a Vehicle:* Smoothly switches to a vehicle-compatible lap/dashboard holding animation to prevent clipping.
*   **Synced 3D Spatial Audio:** Direct Spotify streaming integration that dynamically scales volume based on the distance between players (up to 30 meters).
*   **Dual Commerce Engines:** Fully integrated item ordering platforms (Silk Street & Direct Order) with custom NPC delivery couriers and drone drop air-drops.
*   **Immersive Uber Career:** Includes both Rider mode (dispatches an AI-driven vehicle to transport you) and Driver mode (a full career state machine where players earn money based on customer satisfaction, collision rate, and city speed limits).
*   **Classic Retro Emulators:** Fully functional NES and Sega Genesis emulators. Load `.nes`, `.gen`, or `.bin` ROMs directly from your PC and play retro classics in-game.
*   **Developer Control Panel:** Live adjusters for physical prop offsets and a sandbox console to trigger GTA V style cheat codes (god mode, weapon buffs, weather controllers, vehicle spawners).

---

## 🚀 Installation & Setup

### 1. Resource Placement
Move or copy the `qb-tablet` folder into your FiveM server's `resources` directory (typically inside the `[qb]` category):
```text
resources/[qb]/qb-tablet/
```

Ensure the resource is started in your `server.cfg`:
```cfg
ensure qb-tablet
```

### 2. QBCore Items Registration
Add the usable tablet item to your QBCore shared items file. 

#### For newer QBCore (`qb-core/shared/items.lua`):
```lua
['tatitup_tablet'] = {
    ['name'] = 'tatitup_tablet',
    ['label'] = 'TDT Media Tablet',
    ['weight'] = 500,
    ['type'] = 'item',
    ['image'] = 'tatitup_tablet.png',
    ['unique'] = true,
    ['useable'] = true,
    ['shouldClose'] = true,
    ['description'] = 'A premium tablet for browsing, music, dispatches, and more.'
},
```

#### Inventory Image
Move the provided image [tatitup_tablet.png](file:///c:/Users/TATITUP/Desktop/txData/QBCore_FE6546.base/resources/[qb]/qb-tablet/tatitup_tablet.png) from the resource directory into your inventory's HTML images folder (e.g., `qb-inventory/html/images/`).

### 3. Database Requirements (Owned Vehicles)
The **Direct Order** app allows purchasing vehicles. The script inserts purchased vehicles directly into the database so they persist. Make sure your `player_vehicles` table is configured (default QBCore database structure):
```sql
CREATE TABLE IF NOT EXISTS `player_vehicles` (
  `id` int(11) NOT NULL AUTO_H_INCREMENT,
  `license` varchar(50) DEFAULT NULL,
  `citizenid` varchar(50) DEFAULT NULL,
  `vehicle` varchar(50) DEFAULT NULL,
  `hash` varchar(50) DEFAULT NULL,
  `mods` longtext DEFAULT NULL,
  `plate` varchar(15) NOT NULL,
  `state` int(11) DEFAULT 1,
  PRIMARY KEY (`id`)
);
```

### 4. Dependencies
Make sure you have the following resources installed and started:
*   [qb-core](file:///c:/Users/TATITUP/Desktop/txData/QBCore_FE6546.base/resources/[qb]/qb-core) - Core QBCore Framework.
*   [qb-target](file:///c:/Users/TATITUP/Desktop/txData/QBCore_FE6546.base/resources/[qb]/qb-target) - Required for third-eye interaction when paying the AI Uber driver.
*   [qb-banking](file:///c:/Users/TATITUP/Desktop/txData/QBCore_FE6546.base/resources/[qb]/qb-banking) - Coordinates bank transactions and records payouts in the bank transaction history ledger.
*   [oxmysql](file:///c:/Users/TATITUP/Desktop/txData/QBCore_FE6546.base/resources/[qb]/oxmysql) or `mysql-async` - Handles SQL queries for purchased vehicles.
*   **Uber vehicle model:** The Uber rider app references a vehicle spawn model named `uber` (configured as a white Mercedes Benz AMG). Ensure your server has a vehicle with the spawn code `uber`, or edit [client.lua:L1100](file:///c:/Users/TATITUP/Desktop/txData/QBCore_FE6546.base/resources/[qb]/qb-tablet/client.lua#L1100) to use a base-game sedan (e.g., `sultan`).

---

## 🎮 How to Use

*   **Usable Item:** Use the `tatitup_tablet` item in your inventory to pull out and toggle the device.
*   **Chat Command:** Type `/tablet` in the game chat to toggle the screen and prop.
*   **Key Mapping:** By default, the tablet is registered with GTA V's keybind engine. 
    *   Default Key: **Page Up** (`PRIOR`)
    *   Players can change this key binding in their game settings: `Pause Menu > Settings > Key Bindings > FiveM > Toggle Tablet Prop/Animation`.
*   **Closing the Tablet:**
    *   Press the **Escape** key.
    *   Click the red **(X)** exit button in the top-right corner of the tablet browser header.
    *   Tap or swipe the white **Home Bar** at the very bottom of the screen.

---

## 📱 In-Depth Application Walkthrough

The tablet operates on a simulated **TDT MEDIA OS** browser portal running a custom web application layout at [html/home/index.html](file:///c:/Users/TATITUP/Desktop/txData/QBCore_FE6546.base/resources/[qb]/qb-tablet/html/home/index.html).

### 🌐 Web Browser
A fully interactive web browser. It features standard back, forward, and refresh controls.
*   **Lore Sites:** Integrates a wide list of mock browsing domains from GTA V lore (e.g., `eyefind.info`, `dynasty8realestate.com`, `fleeca.com`, `docktease.com`).

### 🎥 YouTube
Stream videos, music, and clips directly inside the tablet. A built-in web container handles layout optimizations so players can watch content while roleplaying.

### 🎵 Spotify (3D Spatial Audio Sync)
A collaborative media player that syncs audio feeds across the server.
*   Input a stream link or URL in the Spotify application to begin broadcasting.
*   **3D Spatialized Audio:** Synchronizes audio server-side to all players within a **30-meter radius**. The volume adjusts dynamically using distance coordinates—meaning passengers in your car or players standing nearby will hear the music fade in/out realistically as they move closer or further away.

### 🚗 Uber (Rider & Driver Careers)
*   **Rider Mode:**
    *   Choose a destination (e.g., Pillbox Hospital, Diamond Casino, Legion Square, Airport) and order a ride.
    *   A white Mercedes-Benz Uber (spawn code `uber`) with a randomly selected AI driver will spawn and navigate to your location.
    *   Use **Third Eye (Targeting)** on the driver to pay the **$50 cash fare**, board the passenger seat, and enjoy the ride to your destination.
*   **Driver Mode:**
    *   Toggle your status **Online** to start working. *(Optional: Lock this to specific jobs like `uber_driver` or `taxi` by setting `Config.RestrictToUberJob = true` in [client.lua:L1220](file:///c:/Users/TATITUP/Desktop/txData/QBCore_FE6546.base/resources/[qb]/qb-tablet/client.lua#L1220)).*
    *   While driving, you will receive dispatch notifications for passengers. Accept a job, navigate to the waypoint, and **honk your horn** to have the NPC passenger enter your vehicle.
    *   **Customer Satisfaction Index:** Passengers start at a 5-star rating. Driving recklessly (crashing the car, speeding above 75 mph in cities) will cause the rider to complain and dock your rating. Your final payout is multiplied by your customer satisfaction percentage.
    *   Payouts are deposited directly into your bank, with automated transaction logging.

### 🟢 Silk Street (Darknet Market)
The illicit digital underground application.
*   **Contraband Shop:** Order illegal equipment, weapons, or substances. The app automatically maps inventory aliases (e.g., swapping `joint` for `weed_joint`, `meth` for `meth_baggy`, `armor` for `heavyarmor` to match your server's shared database).
*   **Dynamic Deliveries:** Confirmed orders trigger a live drop sequence:
    *   *Drone Air-Drop:* A high-tech surveillance drone descends from 40 meters, drops a wooden crate or sack attached to a physics-simulated parachute, and flies away. Walk up and click the package to retrieve your order.
    *   *NPC Courier:* An UPS UPS-style Speedo van drives to your location, an NPC courier steps out holding a package, walks up to hand it to you, and drives away.
*   **Mercenaries:** Hire up to 3 armored Merryweather Guards ($30,000 each) equipped with combat submachine guns. They auto-join your player group, follow you, and defend you from threats.
*   **Duty & Contracts:** Toggle drug dealing status, check active black-market security dispatches, and sign up for darknet contracts.

### 🟡 Direct Order (Legal E-Commerce)
A legit online shopping site for vehicles, clothing, and security.
*   **Vehicle Ordering:** Purchase passenger vehicles and motors. The script generates a random plate number, subtracts the money from your bank account, and saves it permanently to your owned vehicles database.
*   **Clothing Usable Items:** Purchase designer clothes. It handles integration with `j_clothe` to spawn clothing boxes with custom texture metadata.
*   **Elite Guards:** Hire up to 3 tactical black-ops bodyguards ($15,000 each) armed with carbine rifles to follow you and secure your perimeter.
*   **ATM Hack & Blackout:** Remotely trigger city blackouts or deploy software hacks to compromise local ATMs.

### 🎮 Retro Emulators (NES & Sega Genesis)
Includes full emulators in the app drawer: **NES** and **Sega**.
*   Click "Insert Cartridge" or "Load ROM" to open a local file browser.
*   Select any retro ROM file (`.nes` for Nintendo, `.gen`/`.bin` for Sega) from your computer.
*   The console compiles the file and renders the game live inside the tablet NUI window using WASM compilation.

### 🖼️ Wallpapers
Personalize your tablet. The application provides multiple presets, HSL gradients, and glassmorphic designs to change the OS background interface.

### ⚙️ Developer Settings & Cheats Console
A portal for server administration or sandbox testing.
*   **Live Prop Offsets:** Slide and adjust the X, Y, Z coordinates and rotation of the physical tablet prop in the player's hand. Tap **Print Config** to generate the lua table block directly in your F8 client console for copying.
*   **Cellular Cheats Console:** Input legacy codes to trigger server-wide or client-wide cheat modes:
    
    | Cheat Code | Function / Effect |
    | :--- | :--- |
    | `PAINKILLER` | Temp Invincibility (5 Minutes) |
    | `TURTLE` | Restores Health & Armor to Max |
    | `CATCHME` | Toggles Fast Sprint Speed Buff (1.49x multiplier) |
    | `SKYDIVE` | Spawns a parachute gadget in your inventory |
    | `LIQUOR` | Activates Drunk Mode (movement clipset, screen warp & camera shake) |
    | `POWERUP` | Recharges stamina bar instantly |
    | `SLOWMO` | Cycles game speeds (Slow Motion level 1-3) |
    | `DEADEYE` | Enters bullet-time slow motion when aiming weapons |
    | `MAKEITRAIN` | Cycles through all weather types (Sunny, Smog, Thunder, Xmas, Overcast) |
    | `SNOWDAY` | Triggers slippery roads (reduces tire traction on all vehicles) |
    | `EMPDROP` | Detonates an EMP explosion above the player and swaps the prop model to an Easter Egg phone |
    | `FUGITIVE` | Increases police wanted level by 1 star |
    | `LAWYERUP` | Clears wanted level stars |
    | *Vehicles:* | **Spawns Cheat Vehicles:** `BANDIT` (BMX), `COMET` (Comet Sports), `VINEWOOD` (Stretch Limo), `BUZZOFF` (Buzzard Attack Helicopter), `DEATHCAR` (Duke o' Death), `ROCKET` (PCJ-600), `OFFROAD` (Sanchez), `RAPIDGT` (Rapid GT Roadster), `TRASHED` (Trashmaster), `BUBBLES` (Submersible Sub), `EXTINCT` (Dodo Seaplane), `BARNSTORM` (Mallard Stunt Plane) |

---

## 🛠️ Developer Integration (API)

The tablet exposes several client-side exports and server triggers for integration with dispatch systems, MDTs, jobs, or physical items.

### Exports (Client-Side)
#### Toggle Tablet State
Opens or closes the tablet screen and spawns/despawns the prop.
```lua
-- true to open, false to close, nil to toggle
exports['qb-tablet']:ToggleTablet(true)
```

#### Check Active State
Checks if the player currently has the tablet open.
```lua
local isTabletOpen = exports['qb-tablet']:IsTabletActive()
if isTabletOpen then
    print("Player is currently looking at their tablet")
end
```

### Sync Events
#### Sync Spotify Audio
Broadcaster sends state to server, which routes coordinates to nearby players:
```lua
-- Server side
TriggerServerEvent('tablet:server:syncSpotify', isPlaying, url, title)

-- Client side sync receiver
RegisterNetEvent('tablet:client:syncSpotify', function(sourcePlayer, isPlaying, url, title)
    -- Handles NUI volume adjustments and 3D spatial updates
end)
```
