# VerProfile

A lightweight ProfileStore + ReplicaService wrapper for Roblox. Handles player data with schemas, replication, and offline earnings out of the box.

## What it does

- Defines your player data as a schema (currencies, inventories, flags, slots)
- Loads/stores profiles with ProfileStore (server-authoritative)
- Replicates changes to clients with ReplicaService
- Gives you clean APIs: `Cash:Add(100)`, `Inventory:Has("Sword")`, `Settings:Get("MusicVolume")`
- Handles offline earnings via `LastSeen` timestamp

## Install

1. Install **ProfileStore** and **ReplicaService** in your game (via Wally, Rojo, or manually)
2. Put the `VerProfile` folder in `ReplicatedStorage/Modules/` (or wherever your modules live)
3. Require it in a Denabled system or any ModuleScript with `Init/Start` lifecycle:

```luau
-- ServerScriptService/Server/DataSystem.luau
--!strict

local VerProfile = require(ReplicatedStorage.Modules.VerProfile)

local DataSystem = {}
DataSystem.Priority = 1

function DataSystem:Init()
	VerProfile:Init()
end

function DataSystem:Start()
	VerProfile:Start()
end

return DataSystem
```

## Schema

Define your data in `VerProfile.Schema`. Each key is a **DataType**:

```luau
VerProfile.Schema = {
	Cash = Currency.new("Cash"),
	Gems = Currency.new("Gems"),
	OwnedSwords = UniqueInventory.new("OwnedSwords"),
	EquippedSword = EquippedSlot.new("EquippedSword"),
	KillCount = Currency.new("KillCount"),
	Settings = RecordInventory.new("Settings"),
	HasVIP = Flag.new("HasVIP", false),
}
```

Built-in DataTypes (in `DataTypes/`):

| Type | Use for | Methods |
|------|---------|---------|
| `Currency.new(key)` | Numbers that only go up/down (coins, kills, xp) | `Get()`, `Add(n)`, `Subtract(n)`, `Set(n)` |
| `StackInventory.new(key)` | Items with counts (potions, materials, patterns) | `GetCount(id)`, `Add(id, n?)`, `Remove(id, n?)`, `Has(id)`, `GetOwned()` |
| `UniqueInventory.new(key)` | Items you either have or don't (owned cosmetics, unlocks) | `Add(id)`, `Remove(id)`, `Has(id)`, `GetOwned()` |
| `RecordInventory.new(key)` | Key-value pairs (settings, per-slot data, pending rewards) | `Get(key)`, `Set(key, value)`, `GetAll()` |
| `EquippedSlot.new(key, default?)` | Single equipped item per slot (weapon, pet, trail) | `Get()`, `Set(id)`, `Clear()` |
| `Flag.new(key, default?)` | Simple true/false toggles (tutorial done, VIP owned) | `Get()`, `Set(bool)`, `Toggle()` |

### Defaults for unique inventories

```luau
VerProfile.UniqueDefaults = {
	OwnedTrails = { "Default" },
	OwnedSwords = { "WoodenSword" },
}
```

These get added on first join if missing.

## Server API

```luau
local VerProfile = require(ReplicatedStorage.Modules.VerProfile)

-- Get a player's full data table (DataTypes with methods attached)
local data = VerProfile:GetPlayerData(player)
if data then
	data.Cash:Add(100)
	data.OwnedSwords:Add("DiamondSword")
	data.EquippedSword:Set("DiamondSword")
end
```

## Client API

```luau
local VerProfile = require(ReplicatedStorage.Modules.VerProfile)

local data = VerProfile:GetLocalData()
if data then
	-- Read values
	local cash = data:Get("Cash")
	
	-- React to changes
	data:OnChange("Cash", function(new, old)
		print("Cash changed:", old, "->", new)
		updateHUD(new)
	end)
end
```

Returns a minimal interface:
- `Get(key)` → current value
- `OnChange(key, callback)` → fires on every replica update

## Offline Earnings

Add `LastSeen = Currency.new("LastSeen")` to your schema. On player leave, it saves `os.time()`. On join, calculate time away and award:

```luau
local data = VerProfile:GetPlayerData(player)
local lastSeen = data.LastSeen:Get()
local now = os.time()
local hoursAway = (now - lastSeen) / 3600
local earned = math.floor(hoursAway * HOURLY_RATE)
if earned > 0 then
	data.Cash:Add(earned)
	data.LastSeen:Set(now)
end
```

## Dependencies

- [ProfileStore](https://github.com/loleris/ProfileStore) — profile session management
- [ReplicaService](https://github.com/MadStudioRoblox/ReplicaService) — client replication

Install both before using VerProfile. They live in `ReplicatedStorage.Packages`.

## Folder Structure

```
VerProfile/
├── VerProfile.luau      -- Main module
├── DataTypes/
│   ├── DataType.luau    -- Base class
│   ├── Currency.luau
│   ├── StackInventory.luau
│   ├── UniqueInventory.luau
│   ├── RecordInventory.luau
│   ├── EquippedSlot.luau
│   └── Flag.luau
└── README.md
```

## License

MIT License — do whatever you want, just keep the notice.
