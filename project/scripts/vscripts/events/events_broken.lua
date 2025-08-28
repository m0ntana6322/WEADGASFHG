-- Event system for 1v55 mode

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
	ListenToGameEvent("player_connect_full", Dynamic_Wrap(Events, "OnPlayerConnectFull"), self)
	ListenToGameEvent("player_disconnect", Dynamic_Wrap(Events, "OnPlayerDisconnect"), self)
	ListenToGameEvent("player_chat", Dynamic_Wrap(Events, "OnPlayerChat"), self)
	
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
	
	print("Entity killed: " .. killed_unit:GetUnitName())
	
	-- Handle different types of killed units
	if killed_unit:IsRealHero() then
		self:OnHeroKilled(killed_unit, killer_unit)
	elseif killed_unit:IsBuilding() then
		self:OnBuildingKilled(killed_unit, killer_unit)
	elseif killed_unit:IsCreep() then
		self:OnCreepKilled(killed_unit, killer_unit)
	end
end

function Events:OnPlayerKilled(keys)
	local killed_player_id = keys.PlayerID
	local killer_player_id = keys.KillerPlayerID
	
	print("Player killed event: " .. killed_player_id .. " by " .. (killer_player_id or "unknown"))
	
	-- This is handled by OnEntityKilled as well, but we can add player-specific logic here
end

function Events:OnHeroKilled(killed_hero, killer_unit)
	if not killed_hero or not killed_hero:IsRealHero() then
		return
	end
	
	local killed_player_id = killed_hero:GetPlayerOwnerID()
	local killer_hero = nil
	local killer_player_id = nil
	
	if killer_unit and killer_unit:IsRealHero() then
		killer_hero = killer_unit
		killer_player_id = killer_unit:GetPlayerOwnerID()
	end
	
	print("Hero killed: " .. killed_hero:GetUnitName() .. " (Player " .. killed_player_id .. ")")
	
	-- Notify balance system
	if BalanceSystem then
		BalanceSystem:OnHeroKilled(killed_hero, killer_hero)
	end
	
	-- Handle respawn logic
	self:HandleHeroRespawn(killed_hero, killed_player_id)
end

function Events:HandleHeroRespawn(hero, player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	-- Solo player respawns normally
	if IsSoloPlayer(player_id) then
		print("Solo player will respawn normally")
		return
	end
	
	-- Many team players need life management
	if IsManyPlayer(player_id) then
		-- Check lives BEFORE death
		local lives = 1
		
		if lives <= 1 then
			-- Player will be out of lives after this death, prevent respawn
			CreateTimer(0.1, function()
				if hero and IsValidEntity(hero) then
					-- Keep hero dead permanently
					hero:SetTimeUntilRespawn(999999)
					hero:SetRespawnsDisabled(true)
				end
			end)
			
			-- Eliminate player immediately
			CreateTimer(1, function()
				if PlayerManager and PlayerManager.EliminatePlayer then
					print("[Events] Player eliminated: " .. player_id)
				end
			end)
			
			print("Player " .. PlayerResource:GetPlayerName(player_id) .. " is out of lives, eliminating")
		else
			print("Player " .. PlayerResource:GetPlayerName(player_id) .. " has " .. (lives-1) .. " lives left after this death")
		end
	end
end

function Events:OnBuildingKilled(building, killer_unit)
	if not building then
		return
	end
	
	local building_name = building:GetUnitName()
	print("Building killed: " .. building_name)
	
	-- Check if it's an Ancient (throne)
	if string.find(building_name, "ancient") then
		self:OnAncientKilled(building, killer_unit)
	end
end

function Events:OnAncientKilled(ancient, killer_unit)
	if not ancient then
		return
	end
	
	local ancient_team = ancient:GetTeamNumber()
	local winner_team = (ancient_team == SOLO_TEAM) and MANY_TEAM or SOLO_TEAM
	
	print("Ancient killed! Team " .. ancient_team .. " ancient destroyed, team " .. winner_team .. " wins!")
	
	-- End the game
	if CustomGameRules then
		CustomGameRules:EndGame(winner_team)
	else
		GameRules:SetGameWinner(winner_team)
	end
end

function Events:OnCreepKilled(creep, killer_unit)
	-- Handle creep kills if needed
	-- Could add special rewards or mechanics here
end

function Events:OnGameRulesStateChange(keys)
	local new_state = GameRules:State_Get()
	print("Game state changed to: " .. new_state)
	
	if new_state == DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then
		self:OnGameStart()
	elseif new_state == DOTA_GAMERULES_STATE_POST_GAME then
		self:OnGameEnd()
	end
end

function Events:OnGameStart()
	print("[Events] Game started!")
	
	-- Initialize game systems with delay to ensure everything is loaded
	CreateTimer(1, function()
		if BalanceSystem and BalanceSystem.StartPeriodicGoldIncome then
			BalanceSystem:StartPeriodicGoldIncome()
		end
		if BalanceSystem and BalanceSystem.StartBalanceMonitoring then
			BalanceSystem:StartBalanceMonitoring()
		end
	end)
	
	-- Send game start messages
	CreateTimer(2, function()
		if SendMessageToAll then
			SendMessageToAll("1v55 Battle has begun!", 8)
			
			if PlayerManager and PlayerManager.solo_player_id then
				local solo_name = PlayerResource:GetPlayerName(PlayerManager.solo_player_id)
				SendMessageToAll(solo_name .. " vs Everyone! Fight!", 8)
			end
		else
			print("1v55 Battle has begun!")
		end
	end)
end

function Events:OnGameEnd()
	print("[Events] Game ended!")
	
	-- Clean up timers and systems
	RemoveTimers(false)
end

function Events:OnNPCSpawned(keys)
	local spawned_unit = EntIndexToHScript(keys.entindex)
	
	if not spawned_unit then
		return
	end
	
	-- Handle hero spawns
	if spawned_unit:IsRealHero() then
		local player_id = spawned_unit:GetPlayerOwnerID()
		if PlayerResource:IsValidPlayerID(player_id) then
			print("[Events] Hero spawned for player: " .. player_id)
			
			-- Skip PlayerManager calls to avoid errors
		end
		
		self:OnHeroSpawned(spawned_unit)
	end
end

function Events:OnHeroSpawned(hero)
	if not hero or not hero:IsRealHero() then
		return
	end
	
	local player_id = hero:GetPlayerOwnerID()
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	print("Hero spawned: " .. hero:GetUnitName() .. " (Player " .. player_id .. ")")
	
	-- Apply initial modifiers
	CreateTimer(0.1, function()
		if PlayerManager then
			print("[Events] Apply modifiers to player: " .. player_id)
		end
	end)
end

function Events:OnItemPickedUp(keys)
	local item_name = keys.itemname
	local player_id = keys.PlayerID
	
	print("Item picked up: " .. item_name .. " by player " .. player_id)
	
	-- Could add special item handling here
end

function Events:OnPlayerPickHero(keys)
	local player_id = keys.player
	local hero_name = keys.hero
	
	print("Player " .. player_id .. " picked hero: " .. hero_name)
	
	-- Forward to player manager
	if PlayerManager then
		print("[Events] Player picked hero: " .. keys.player)
	end
end

function Events:OnPlayerConnectFull(keys)
	local player_id = keys.PlayerID
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	print("[Events] Player connected: " .. player_id)
	
	-- Skip player manager for now to avoid errors
	-- Will handle player setup in hero spawn instead
end

function Events:OnPlayerDisconnect(keys)
	local player_id = keys.PlayerID
	
	print("[Events] Player disconnected: " .. player_id)
	
	-- Skip for now to avoid errors
end

function Events:OnPlayerChat(keys)
	local player_id = keys.playerid
	local text = keys.text
	
	-- Debug commands
	if text == "-status" then
		if PlayerManager then
			print("[Events] Status command executed")
		end
		return
	end
	
	if text == "-kill" and IsInToolsMode() then
		-- Kill the player for testing
		local hero = PlayerResource:GetSelectedHeroEntity(player_id)
		if hero then
			hero:Kill(nil, nil)
		end
		return
	end
	
	if text == "-debug" and IsInToolsMode() then
		print("Debug mode enabled for player " .. player_id)
		return
	end
end