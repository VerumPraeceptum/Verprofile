--!strict

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local IS_SERVER = RunService:IsServer()

local DataTypes = script.Parent:FindFirstChild("DataTypes")
local Currency = require(DataTypes.Currency)
local StackInventory = require(DataTypes.StackInventory)
local UniqueInventory = require(DataTypes.UniqueInventory)
local RecordInventory = require(DataTypes.RecordInventory)
local EquippedSlot = require(DataTypes.EquippedSlot)
local Flag = require(DataTypes.Flag)

local VerProfile = {}
VerProfile.Priority = 1

VerProfile.Schema = {
	Cash = Currency.new("Cash"),
	PendingCash = Currency.new("PendingCash"),
	RebirthTokens = Currency.new("RebirthTokens"),
	SeasonPassExp = Currency.new("SeasonPassExp"),

	Rebirths = Currency.new("Rebirths"),
	CashMultiplier = Currency.new("CashMultiplier"),
	ATMSpeedMultiplier = Currency.new("ATMSpeedMultiplier"),
	MaxATMSlots = Currency.new("MaxATMSlots"),

	ATMInstances = RecordInventory.new("ATMInstances"),
	OwnedATMs = UniqueInventory.new("OwnedATMs"),
	PlacedATMs = EquippedSlot.new("PlacedATMs", {}),
	CarriedATM = EquippedSlot.new("CarriedATM"),
	SlotPendingCash = RecordInventory.new("SlotPendingCash"),

	DiscoveredATMs = UniqueInventory.new("DiscoveredATMs"),

	OwnedPatterns = StackInventory.new("OwnedPatterns"),
	OwnedPets = StackInventory.new("OwnedPets"),
	EquippedPets = EquippedSlot.new("EquippedPets", {}),

	OwnedTrails = UniqueInventory.new("OwnedTrails"),
	EquippedTrail = UniqueInventory.new("EquippedTrail"),

	AutoCollectorOwned = Flag.new("AutoCollectorOwned", false),
	IndexBonusMultiplier = Currency.new("IndexBonusMultiplier"), -- additive fraction granted once, on 100% ATM discovery
	IndexRewardClaimed = Flag.new("IndexRewardClaimed", false),

	LastSeen = Currency.new("LastSeen"), -- os.time() at last logout/tick, used for offline earnings

	SeasonPassClaimed = UniqueInventory.new("SeasonPassClaimed"),
	OwnsElitePass = Flag.new("OwnsElitePass", false),
	SeasonId = Currency.new("SeasonId"),
	LastDailyClaim = Currency.new("LastDailyClaim"),
	DailyStreak = Currency.new("DailyStreak"),

	Settings = RecordInventory.new("Settings"), -- key -> arbitrary value (bool/number/string)

	TutorialDone = Flag.new("TutorialDone", false),
	FreeBeamClaimed = Flag.new("FreeBeamClaimed", false),
} :: { [string]: any }

VerProfile.UniqueDefaults = {
	DiscoveredATMs = { "Regular" },
	OwnedTrails = { "Default" },
} :: { [string]: { string } }

type Session = { profile: any, replica: any, data: { [string]: any } }

local _sessions: { [Player]: Session } = {}
local _localReplica: any = nil
local _store: any = nil
local _token: any = nil
local _profileLib: any = nil
local _replicaLib: any = nil

local function buildDefaults(): { [string]: any }
	local t: { [string]: any } = {}
	for k, dt in pairs(VerProfile.Schema) do
		local d = dt:_getDefault()
		if d ~= nil then
			t[k] = d
		end
	end
	return t
end

local function cloneSchema(): { [string]: any }
	local t: { [string]: any } = {}
	for k, dt in pairs(VerProfile.Schema) do
		t[k] = dt:_clone()
	end
	return t
end

local function makeWrite(data: any, replica: any): (path: { string }, value: any) -> ()
	return function(path: { string }, value: any)
		local node: any = data
		for i = 1, #path - 1 do
			node = node[path[i]]
			if node == nil then return end
		end
		node[path[#path]] = value
		replica:Set(path, value)
	end
end

local function onPlayerAdded(player: Player)
	local key = "Player_" .. player.UserId
	local profile = _store:StartSessionAsync(key, {
		Cancel = function()
			return player.Parent == nil
		end,
	})
	if not profile then
		player:Kick("Failed to load data.")
		return
	end
	if not player.Parent then
		profile:EndSession()
		return
	end
	profile:Reconcile()
	local data = cloneSchema()
	for k, dt in pairs(data) do
		dt:_load(profile.Data[k])
	end
	local replica = _replicaLib.New({
		Token = _token,
		Data = profile.Data,
	})
	if _replicaLib.ReadyPlayers[player] then
		replica:Subscribe(player)
	else
		local conn: any
		conn = _replicaLib.NewReadyPlayer:Connect(function(readyPlayer: Player)
			if readyPlayer ~= player then return end
			conn:Disconnect()
			if player.Parent then
				replica:Subscribe(player)
			end
		end)
	end
	local write = makeWrite(profile.Data, replica)
	for _, dt in pairs(data) do
		dt:_inject(write)
	end
	for key, items in pairs(VerProfile.UniqueDefaults) do
		local dt = data[key]
		if dt then
			for _, item in ipairs(items) do
				if not dt:Has(item) then
					dt:Add(item)
				end
			end
		end
	end
	_sessions[player] = { profile = profile, replica = replica, data = data }
end

local function onPlayerRemoving(player: Player)
	local session = _sessions[player]
	if not session then return end
	_sessions[player] = nil
	session.replica:Destroy()
	session.profile:EndSession()
end

function VerProfile:Init(_player: Player?, _playerGui: any?)
	local pkg: any = game:GetService("ReplicatedStorage"):FindFirstChild("Packages")
	if IS_SERVER then
		_profileLib = require(pkg.ProfileStore)
		_replicaLib = require(pkg.ReplicaServer)
		_store = _profileLib.New("PlayerData", buildDefaults())
		_token = _replicaLib.Token("PlayerData")
	else
		_replicaLib = require(pkg.ReplicaClient)
	end
end

function VerProfile:PostInit(_player: Player?, _playerGui: any?) end

function VerProfile:Start(_player: Player?, _playerGui: any?)
	if IS_SERVER then
		Players.PlayerAdded:Connect(onPlayerAdded)
		Players.PlayerRemoving:Connect(onPlayerRemoving)
		for _, p in ipairs(Players:GetPlayers()) do
			task.spawn(onPlayerAdded, p)
		end
	else
		_replicaLib.OnNew("PlayerData", function(replica: any)
			_localReplica = replica
		end)
		_replicaLib.RequestData()
	end
end

function VerProfile:GetPlayerData(player: Player): ({ [string]: any })?
	local session = _sessions[player]
	return if session then session.data else nil
end

type ClientData = {
	Get: (key: string) -> any,
	OnChange: (key: string, fn: (any, any) -> ()) -> (),
}

function VerProfile:GetLocalData(): ClientData?
	if _localReplica == nil then return nil end
	local replica = _localReplica
	return {
		Get = function(key: string): any
			return replica.Data[key]
		end,
		OnChange = function(key: string, fn: (any, any) -> ())
			replica:OnSet({ key }, fn)
		end,
	}
end

return VerProfile
