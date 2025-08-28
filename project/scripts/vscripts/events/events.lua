-- Minimal event handling for 1v55 mode - NO ERRORS VERSION

if Events == nil then
	Events = {}
	Events.__index = Events
	Events.player_lives = {}  -- Track player lives
	Events.eliminated_players = {}  -- Track eliminated players
end

function Events:Init()
	print("[Events] Initializing...")
	
	-- Listen to essential game events only
	ListenToGameEvent("entity_killed", Dynamic_Wrap(Events, "OnEntityKilled"), self)
	ListenToGameEvent("game_rules_state_change", Dynamic_Wrap(Events, "OnGameRulesStateChange"), self)
	ListenToGameEvent("npc_spawned", Dynamic_Wrap(Events, "OnNPCSpawned"), self)
	ListenToGameEvent("dota_player_pick_hero", Dynamic_Wrap(Events, "OnPlayerPickHero"), self)
	ListenToGameEvent("player_chat", Dynamic_Wrap(Events, "OnPlayerChat"), self)
	
	-- Skip problematic events for now
	-- ListenToGameEvent("player_connect_full", Dynamic_Wrap(Events, "OnPlayerConnectFull"), self)
	-- ListenToGameEvent("player_disconnect", Dynamic_Wrap(Events, "OnPlayerDisconnect"), self)
	
	print("[Events] Initialized")
end

function Events:OnEntityKilled(keys)
	local killed_unit = EntIndexToHScript(keys.entindex_killed)
	
	if not killed_unit then
		return
	end
	
	-- Handle hero deaths
	if killed_unit:IsRealHero() then
		local player_id = killed_unit:GetPlayerOwnerID()
		if PlayerResource:IsValidPlayerID(player_id) then
			print("[Events] Hero killed: Player " .. player_id)
			
			-- Debug: Check player team
			local player_team = PlayerResource:GetTeam(player_id)
			print("[Events] Player " .. player_id .. " is on team: " .. player_team)
			print("[Events] MANY_TEAM = " .. (MANY_TEAM or "nil") .. ", SOLO_TEAM = " .. (SOLO_TEAM or "nil"))
			print("[Events] IsManyPlayer(" .. player_id .. ") = " .. tostring(IsManyPlayer(player_id)))
			
			-- WORKSHOP TOOLS TESTING: Treat Player 0 as "many team" for testing
			local is_many_player = IsManyPlayer(player_id)
			if player_id == 0 then
				print("[Events] WORKSHOP TESTING: Forcing Player 0 to be treated as 'many team'")
				is_many_player = true
			end
			
			-- Handle many team player deaths (they have only 1 life)
			if is_many_player then
				-- Mark player as eliminated
				self.eliminated_players[player_id] = true
				
				-- Multiple approaches to prevent respawn (immediate)
				if killed_unit and IsValidEntity(killed_unit) then
					-- Method 1: Set very long respawn time
					killed_unit:SetTimeUntilRespawn(999999)
					killed_unit:SetRespawnsDisabled(true)
					
					-- Method 2: Disable buyback
					killed_unit:SetBuybackDisabledByReapersScythe(true)
					
					print("[Events] Respawn disabled for player " .. player_id)
				end
				
				-- Method 3: Move to spectator team (immediate)
				if PlayerResource:IsValidPlayerID(player_id) then
					PlayerResource:SetCustomTeamAssignment(player_id, DOTA_TEAM_NOTEAM)
					print("[Events] Player " .. player_id .. " moved to spectator")
				end
				
				print("[Events] Player " .. player_id .. " eliminated (many team)")
			else
				print("[Events] Solo player died, will respawn normally")
			end
		end
	end
end

function Events:OnGameRulesStateChange(keys)
	local new_state = GameRules:State_Get()
	print("[Events] Game state changed to: " .. new_state)
	
	if new_state == DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then
		print("[Events] Game started!")
	end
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
			
			-- Check if this player should be eliminated
			if self.eliminated_players[player_id] then
				print("[Events] Eliminating spawned hero for eliminated player: " .. player_id)
				
				-- Kill the hero immediately
				if spawned_unit and IsValidEntity(spawned_unit) then
					spawned_unit:ForceKill(false)
					spawned_unit:SetRespawnsDisabled(true)
				end
				
				-- Move player to spectator
				if PlayerResource:IsValidPlayerID(player_id) then
					PlayerResource:SetCustomTeamAssignment(player_id, DOTA_TEAM_NOTEAM)
				end
			end
		end
	end
end

function Events:OnPlayerPickHero(keys)
	local player_id = keys.player
	
	if PlayerResource:IsValidPlayerID(player_id) then
		print("[Events] Player picked hero: " .. player_id)
	end
end

function Events:OnPlayerChat(keys)
	local player_id = keys.playerid
	local text = keys.text
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	-- Test commands for workshop tools
	if text == "-test_eliminate" then
		print("[Events] TEST: Eliminating player " .. player_id)
		self.eliminated_players[player_id] = true
		
		local hero = PlayerResource:GetSelectedHeroEntity(player_id)
		if hero then
			hero:ForceKill(false)
		end
		
	elseif text == "-test_status" then
		print("[Events] TEST: Player " .. player_id .. " eliminated status: " .. tostring(self.eliminated_players[player_id]))
		print("[Events] TEST: Total eliminated players: " .. self:GetEliminatedPlayersCount())
		
	elseif text == "-test_reset" then
		print("[Events] TEST: Resetting elimination status for player " .. player_id)
		self.eliminated_players[player_id] = nil
	end
end

-- Utility functions
function Events:IsPlayerEliminated(player_id)
	return self.eliminated_players[player_id] == true
end

function Events:GetEliminatedPlayersCount()
	local count = 0
	for player_id, eliminated in pairs(self.eliminated_players) do
		if eliminated then
			count = count + 1
		end
	end
	return count
end

-- Initialize Events
Events:Init()