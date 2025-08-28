-- Main game mode file for 1v55 custom game

_G.GameMode = GameMode or {}

-- Include core files
require("core/declarations")
-- require("libraries/timers")  -- Disabled due to SpawnEntityFromKeyValues issue
require("libraries/utilities")
require("events/events")
require("filters/filters")
require("game/player_manager")
require("game/balance_system")
require("game/game_rules")

print("[1v55] All modules loaded successfully")

-- Verify critical functions are available
if not GetPlayerNameSafe then
	print("[ERROR] GetPlayerNameSafe function not found!")
end

-- CreateTimer disabled due to compatibility issues
-- if not CreateTimer then
--	print("[ERROR] CreateTimer function not found!")
-- end

if not DebugPrint then
	print("[ERROR] DebugPrint function not found!")
end

function Activate()
	GameMode:Init()
end

function Precache(context)
	print("[1v55] Precache started")
	-- Add any precaching here if needed
	print("[1v55] Precache finished")
end

function GameMode:Init()
	print("[1v55] GameMode Init started")
	
	-- Initialize random seed
	local seed = string.gsub(string.gsub(GetSystemTime(), ':', ''), '0','')
	math.randomseed(tonumber(seed))
	
	-- Get game mode entity
	local game_mode_entity = GameRules:GetGameModeEntity()
	game_mode_entity.GameMode = self
	
	-- Initialize systems
	self:SetupGameRules()
	self:SetupTeams()
	
	-- Initialize custom systems
	Events:Init()
	Filters:Init()
	PlayerManager:Init()
	BalanceSystem:Init()
	CustomGameRules:Init()
	
	print("[1v55] GameMode Init finished")
end

function GameMode:SetupGameRules()
	local game_mode_entity = GameRules:GetGameModeEntity()
	
	-- Basic game settings (All Pick style)
	GameRules:SetUseUniversalShopMode(true)
	GameRules:SetGoldPerTick(100)  -- Standard gold per minute
	GameRules:SetShowcaseTime(0.0)
	GameRules:SetPreGameTime(PREGAME_TIME)
	GameRules:LockCustomGameSetupTeamAssignment(false)
	GameRules:SetCustomGameSetupAutoLaunchDelay(5)
	GameRules:SetIgnoreLobbyTeamsInCustomGame(false)
	
	-- Game mode specific settings (All Pick style)
	game_mode_entity:SetLoseGoldOnDeath(true)
	game_mode_entity:SetPauseEnabled(IsInToolsMode())
	game_mode_entity:SetUseDefaultDOTARuneSpawnLogic(true)  -- Enable runes
	game_mode_entity:SetTowerBackdoorProtectionEnabled(true)
	game_mode_entity:SetRespawnTimeScale(RESPAWN_TIME_SCALE)
	game_mode_entity:SetFreeCourierModeEnabled(true)  -- Enable couriers
	game_mode_entity:SetBuybackEnabled(true)  -- Enable buyback
	game_mode_entity:SetTopBarTeamValuesOverride(true)
	game_mode_entity:SetTopBarTeamValuesVisible(true)
	
	-- Enable standard Dota mechanics
	game_mode_entity:SetAnnouncerDisabled(false)
	game_mode_entity:SetKillingSpreeAnnouncerDisabled(false)
	game_mode_entity:SetDaynightCycleDisabled(false)
	
	-- Development settings
	if IsInToolsMode() then
		game_mode_entity:SetDraftingBanningTimeOverride(0)
		GameRules:SetCustomGameSetupAutoLaunchDelay(3)
	end
	
	-- Set time of day
	GameRules:SetTimeOfDay(0.25)
end

function GameMode:SetupTeams()
	-- Set team colors
	for team, color in pairs(TEAM_COLORS) do
		SetTeamCustomHealthbarColor(team, color[1], color[2], color[3])
	end
	
	-- Set team player limits
	GameRules:SetCustomGameTeamMaxPlayers(SOLO_TEAM, SOLO_PLAYER_COUNT)
	GameRules:SetCustomGameTeamMaxPlayers(MANY_TEAM, MANY_PLAYER_COUNT)
	
	-- Set spectator slots
	if MAX_SPECTATORS > 0 then
		GameRules:SetCustomGameTeamMaxPlayers(DOTA_TEAM_NOTEAM, MAX_SPECTATORS)
	end
end

function GameMode:OnPlayerConnect(keys)
	print("[1v55] Player connected: " .. keys.name)
	PlayerManager:OnPlayerConnect(keys)
end

function GameMode:OnPlayerDisconnect(keys)
	print("[1v55] Player disconnected: " .. keys.name)
	PlayerManager:OnPlayerDisconnect(keys)
end

function GameMode:OnHeroInGame(hero)
	print("[1v55] Hero in game: " .. hero:GetUnitName())
	PlayerManager:OnHeroInGame(hero)
end

function GameMode:OnEntityKilled(keys)
	local killed_unit = EntIndexToHScript(keys.entindex_killed)
	local killer_unit = nil
	
	if keys.entindex_attacker then
		killer_unit = EntIndexToHScript(keys.entindex_attacker)
	end
	
	CustomGameRules:OnEntityKilled(killed_unit, killer_unit)
end