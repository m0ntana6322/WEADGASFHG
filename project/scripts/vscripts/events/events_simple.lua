-- Simple event handling for 1v55 mode
-- This is a simplified version to avoid errors

if Events == nil then
	Events = {}
	Events.__index = Events
end

function Events:Init()
	print("[Events] Initializing...")
	
	-- Listen to game events
	ListenToGameEvent("entity_killed", Dynamic_Wrap(Events, "OnEntityKilled"), self)
	ListenToGameEvent("dota_player_killed", Dynamic_Wrap(Events, "OnPlayerKilled"), self)
	ListenToGameEvent("game_rules_state_change", Dynamic_Wrap(Events, "OnGameRulesStateChange"), self)
	ListenToGameEvent("npc_spawned", Dynamic_Wrap(Events, "OnNPCSpawned"), self)
	ListenToGameEvent("dota_item_picked_up", Dynamic_Wrap(Events, "OnItemPickedUp"), self)
	ListenToGameEvent("dota_player_pick_hero", Dynamic_Wrap(Events, "OnPlayerPickHero"), self)
	-- Skip problematic player connect/disconnect events for now
	
	print("[Events] Initialized")
end

function Events:OnEntityKilled(keys)
	local killed_unit = EntIndexToHScript(keys.entindex_killed)
	local killer_unit = nil
	
	if keys.entindex_attacker then
		killer_unit = EntIndexToHScript(keys.entindex_attacker)
	end
	
	if not killed_unit then
		return
	end
	
	-- Handle hero deaths
	if killed_unit:IsRealHero() then
		local player_id = killed_unit:GetPlayerOwnerID()
		if PlayerResource:IsValidPlayerID(player_id) then
			print("[Events] Hero killed: " .. GetPlayerNameSafe(player_id))
			
			-- Forward to player manager
			if _G.PlayerManager and _G.PlayerManager.OnHeroDeath then
				_G.PlayerManager:OnHeroDeath(player_id, killer_unit)
			end
		end
	end
end

function Events:OnPlayerKilled(keys)
	local player_id = keys.PlayerID
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	print("[Events] Player killed: " .. GetPlayerNameSafe(player_id))
	
	-- Forward to player manager
	if _G.PlayerManager and _G.PlayerManager.OnPlayerKilled then
		_G.PlayerManager:OnPlayerKilled(keys)
	end
end

function Events:OnGameRulesStateChange(keys)
	local new_state = GameRules:State_Get()
	print("[Events] Game state changed to: " .. new_state)
	
	if new_state == DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then
		print("[Events] Game started!")
		
		-- Initialize game systems
		if _G.PlayerManager and _G.PlayerManager.OnGameStart then
			_G.PlayerManager:OnGameStart()
		end
		
		if _G.BalanceSystem and _G.BalanceSystem.OnGameStart then
			_G.BalanceSystem:OnGameStart()
		end
		
		if _G.CustomGameRules and _G.CustomGameRules.OnGameStart then
			_G.CustomGameRules:OnGameStart()
		end
	end
end

function Events:OnNPCSpawned(keys)
	local npc = EntIndexToHScript(keys.entindex)
	
	if not npc or not IsValidEntity(npc) then
		return
	end
	
	-- Handle hero spawns
	if npc:IsRealHero() then
		local player_id = npc:GetPlayerOwnerID()
		if PlayerResource:IsValidPlayerID(player_id) then
			print("[Events] Hero spawned: " .. GetPlayerNameSafe(player_id))
			
			-- Forward to player manager
			if _G.PlayerManager and _G.PlayerManager.OnHeroSpawn then
				_G.PlayerManager:OnHeroSpawn(player_id, npc)
			end
		end
	end
end

function Events:OnItemPickedUp(keys)
	-- Handle item pickups if needed
end

function Events:OnPlayerPickHero(keys)
	local player_id = keys.player
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	print("[Events] Player picked hero: " .. GetPlayerNameSafe(player_id))
	
	-- Forward to player manager
	if _G.PlayerManager and _G.PlayerManager.OnPlayerPickHero then
		_G.PlayerManager:OnPlayerPickHero(keys)
	end
end

-- Initialize Events
Events:Init()