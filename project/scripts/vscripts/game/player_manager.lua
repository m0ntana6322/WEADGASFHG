-- Player management system for 1v55 mode

if PlayerManager == nil then
	_G.PlayerManager = {}
	PlayerManager = _G.PlayerManager
	PlayerManager.__index = PlayerManager
end

function PlayerManager:Init()
	print("[PlayerManager] Initializing...")
	
	-- Initialize player tracking
	self.solo_player_id = nil
	self.active_players = {}
	self.spectator_queue = {}
	self.player_lives = {}
	self.player_states = {}
	
	-- Events are handled by Events module and forwarded to PlayerManager
	-- No direct event listening needed here
	ListenToGameEvent("dota_player_pick_hero", Dynamic_Wrap(PlayerManager, "OnPlayerPickHero"), self)
	
	print("[PlayerManager] Initialized")
end

function PlayerManager:OnPlayerConnect(keys)
	local player_id = keys.userid
	local player_name = keys.name
	
	DebugPrint("Player connecting: " .. player_name .. " (ID: " .. player_id .. ")")
	
	-- Initialize player state
	self.player_states[player_id] = PLAYER_STATE_WAITING
	
	-- Assign player to appropriate team/role
	self:AssignPlayerRole(player_id)
end

function PlayerManager:OnPlayerConnectFull(keys)
	local player_id = keys.PlayerID
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	DebugPrint("Player fully connected: " .. GetPlayerNameSafe(player_id))
	
	-- Send welcome message
	CreateTimer(1, function()
		self:SendWelcomeMessage(player_id)
	end)
end

function PlayerManager:OnPlayerDisconnect(keys)
	local player_id = keys.PlayerID
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	DebugPrint("Player disconnected: " .. GetPlayerNameSafe(player_id))
	
	-- Handle disconnection based on player role
	if player_id == self.solo_player_id then
		self:HandleSoloPlayerDisconnect(player_id)
	elseif TableContains(self.active_players, player_id) then
		self:HandleActivePlayerDisconnect(player_id)
	end
	
	-- Clean up player data
	self.player_states[player_id] = nil
	self.player_lives[player_id] = nil
end

function PlayerManager:OnPlayerPickHero(keys)
	local player_id = keys.player
	local hero_name = keys.hero
	
	DebugPrint("Player " .. player_id .. " picked hero: " .. hero_name)
	
	-- Apply initial modifiers based on role
	CreateTimer(0.1, function()
		self:ApplyPlayerModifiers(player_id)
	end)
end

function PlayerManager:AssignPlayerRole(player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	-- Check if solo player slot is available
	if self.solo_player_id == nil then
		self:AssignSoloPlayer(player_id)
	elseif #self.active_players < MANY_PLAYER_COUNT then
		self:AssignActivePlayer(player_id)
	else
		self:AssignSpectator(player_id)
	end
end

function PlayerManager:AssignSoloPlayer(player_id)
	self.solo_player_id = player_id
	self.player_states[player_id] = PLAYER_STATE_ACTIVE
	self.player_lives[player_id] = -1  -- Unlimited lives
	
	-- Move to solo team
	PlayerResource:SetCustomTeamAssignment(player_id, SOLO_TEAM)
	
	DebugPrint("Assigned solo player: " .. GetPlayerNameSafe(player_id))
	
	-- Notify all players
	SendMessageToAll(GetPlayerNameSafe(player_id) .. " is the SOLO PLAYER!", 8)
end

function PlayerManager:AssignActivePlayer(player_id)
	table.insert(self.active_players, player_id)
	self.player_states[player_id] = PLAYER_STATE_ACTIVE
	self.player_lives[player_id] = 1  -- One life
	
	-- Move to many team
	PlayerResource:SetCustomTeamAssignment(player_id, MANY_TEAM)
	
	DebugPrint("Assigned active player: " .. GetPlayerNameSafe(player_id))
end

function PlayerManager:AssignSpectator(player_id)
	table.insert(self.spectator_queue, player_id)
	self.player_states[player_id] = PLAYER_STATE_SPECTATING
	self.player_lives[player_id] = 1  -- Will have one life when they join
	
	-- Move to spectator team
	PlayerResource:SetCustomTeamAssignment(player_id, DOTA_TEAM_NOTEAM)
	
	DebugPrint("Assigned spectator: " .. GetPlayerNameSafe(player_id))
	
	-- Notify player of their queue position
	local position = #self.spectator_queue
	SendMessageToPlayer(player_id, "You are in spectator queue. Position: " .. position, 10)
end

function PlayerManager:OnHeroInGame(hero)
	local player_id = hero:GetPlayerOwnerID()
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	-- Apply role-specific modifiers
	self:ApplyPlayerModifiers(player_id)
end

function PlayerManager:ApplyPlayerModifiers(player_id)
	local hero = GetHeroSafe(player_id)
	if not hero then
		return
	end
	
	if player_id == self.solo_player_id then
		-- Apply solo player modifiers
		hero:AddNewModifier(hero, nil, "modifier_solo_player_bonus", {})
		DebugPrint("Applied solo player modifiers to " .. hero:GetUnitName())
	elseif TableContains(self.active_players, player_id) then
		-- Apply many team modifiers if any
		DebugPrint("Applied many team modifiers to " .. hero:GetUnitName())
	end
end

function PlayerManager:OnPlayerDeath(player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	if player_id == self.solo_player_id then
		-- Solo player death - they respawn normally
		DebugPrint("Solo player died, will respawn")
		return
	end
	
	if TableContains(self.active_players, player_id) then
		-- Many team player death - reduce lives
		local lives = self.player_lives[player_id] or 1
		lives = lives - 1
		self.player_lives[player_id] = lives
		
		DebugPrint("Player " .. GetPlayerNameSafe(player_id) .. " died, lives remaining: " .. lives)
		
		if lives <= 0 then
			-- Player is out of lives - will be eliminated by Events system
			DebugPrint("Player " .. GetPlayerNameSafe(player_id) .. " is out of lives")
		end
	end
end

function PlayerManager:EliminatePlayer(player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	local player_name = GetPlayerNameSafe(player_id)
	DebugPrint("Eliminating player: " .. player_name)
	
	-- Get the hero before elimination
	local hero = PlayerResource:GetSelectedHeroEntity(player_id)
	
	-- Remove from active players
	RemoveFromTable(self.active_players, player_id)
	self.player_states[player_id] = PLAYER_STATE_DEAD
	
	-- Disable the hero completely
	if hero and IsValidEntity(hero) then
		hero:SetTimeUntilRespawn(999999)
		hero:SetRespawnsDisabled(true)
		hero:AddNoDraw()  -- Hide the hero
		hero:SetControllableByPlayer(player_id, false)  -- Remove control
	end
	
	-- Move to spectator team
	PlayerResource:SetCustomTeamAssignment(player_id, DOTA_TEAM_NOTEAM)
	
	-- Notify all players
	SendMessageToAll(player_name .. " has been eliminated! (Lives: 0)", 5)
	
	-- Print status before replacement
	self:PrintPlayerStatus()
	
	-- Try to replace with spectator after a delay
	CreateTimer(1, function()
		self:ReplaceWithSpectator()
		-- Print status after replacement
		CreateTimer(1, function()
			self:PrintPlayerStatus()
		end)
	end)
	
	-- Check win condition
	CreateTimer(2, function()
		if CustomGameRules then
			CustomGameRules:CheckWinCondition()
		end
	end)
end

function PlayerManager:ReplaceWithSpectator()
	if #self.spectator_queue == 0 then
		DebugPrint("No spectators available for replacement")
		SendMessageToAll("No spectators available for replacement!", 3)
		return
	end
	
	if #self.active_players >= MANY_PLAYER_COUNT then
		DebugPrint("Many team is full, no replacement needed")
		return
	end
	
	-- Get next spectator
	local new_player_id = table.remove(self.spectator_queue, 1)
	
	if not PlayerResource:IsValidPlayerID(new_player_id) then
		DebugPrint("Invalid spectator player ID, trying next...")
		-- Try next spectator
		self:ReplaceWithSpectator()
		return
	end
	
	local player_name = GetPlayerNameSafe(new_player_id)
	DebugPrint("Attempting to replace eliminated player with: " .. player_name)
	
	-- Add to active players
	table.insert(self.active_players, new_player_id)
	self.player_states[new_player_id] = PLAYER_STATE_ACTIVE
	self.player_lives[new_player_id] = 1
	
	-- Move to many team
	PlayerResource:SetCustomTeamAssignment(new_player_id, MANY_TEAM)
	
	-- Notify all players
	SendMessageToAll(player_name .. " has joined the battle! (Lives: 1)", 5)
	
	-- Handle hero spawning/respawning
	CreateTimer(1, function()
		local hero = PlayerResource:GetSelectedHeroEntity(new_player_id)
		
		if not hero or not IsValidEntity(hero) then
			-- Player needs to pick a hero first
			DebugPrint("Player " .. player_name .. " needs to pick a hero")
			SendMessageToPlayer(new_player_id, "Pick a hero to join the battle!", 5)
		else
			-- Hero exists, make sure it's alive and controllable
			hero:SetRespawnsDisabled(false)
			hero:RemoveNoDraw()
			hero:SetControllableByPlayer(new_player_id, true)
			
			if not hero:IsAlive() then
				hero:RespawnHero(false, false)
			end
			
			-- Apply modifiers
			self:ApplyPlayerModifiers(new_player_id)
			
			DebugPrint("Player " .. player_name .. " successfully joined the battle")
		end
	end)
end

function PlayerManager:HandleSoloPlayerDisconnect(player_id)
	DebugPrint("Solo player disconnected!")
	
	-- Pause the game
	GameRules:SetGamePaused(true)
	
	-- Notify all players
	SendMessageToAll("Solo player disconnected! Game paused.", 10)
	
	-- Set a timer to end the game if solo player doesn't reconnect
	CreateTimer(300, function()  -- 5 minutes
		if not PlayerResource:IsValidPlayerID(player_id) or 
		   PlayerResource:GetConnectionState(player_id) ~= DOTA_CONNECTION_STATE_CONNECTED then
			-- End game - many team wins
			GameRules:SetGameWinner(MANY_TEAM)
			SendMessageToAll("Solo player abandoned. Many team wins!", 10)
		end
	end)
end

function PlayerManager:HandleActivePlayerDisconnect(player_id)
	DebugPrint("Active player disconnected: " .. GetPlayerNameSafe(player_id))
	
	-- Remove from active players
	RemoveFromTable(self.active_players, player_id)
	
	-- Try to replace with spectator
	self:ReplaceWithSpectator()
end

function PlayerManager:SendWelcomeMessage(player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return
	end
	
	local message = ""
	
	if player_id == self.solo_player_id then
		message = "You are the SOLO PLAYER! You have unlimited lives and 4x gold/exp!"
	elseif TableContains(self.active_players, player_id) then
		message = "You are on the MANY TEAM! You have 1 life. Work together to defeat the solo player!"
	else
		local position = 0
		for i, spec_id in ipairs(self.spectator_queue) do
			if spec_id == player_id then
				position = i
				break
			end
		end
		message = "You are spectating. Queue position: " .. position .. ". You'll join when a slot opens!"
	end
	
	SendMessageToPlayer(player_id, message, 10)
end

function PlayerManager:GetPlayerLives(player_id)
	return self.player_lives[player_id] or 0
end

function PlayerManager:GetPlayerState(player_id)
	return self.player_states[player_id] or PLAYER_STATE_WAITING
end

function PlayerManager:GetSoloPlayer()
	return self.solo_player_id
end

function PlayerManager:GetActivePlayers()
	return self.active_players
end

function PlayerManager:GetSpectatorQueue()
	return self.spectator_queue
end

function PlayerManager:PrintPlayerStatus()
	DebugPrint("=== PLAYER STATUS ===")
	DebugPrint("Solo Player: " .. (self.solo_player_id and GetPlayerNameSafe(self.solo_player_id) or "None"))
	DebugPrint("Active Players (" .. #self.active_players .. "/" .. MANY_PLAYER_COUNT .. "):")
	for _, player_id in ipairs(self.active_players) do
		local name = GetPlayerNameSafe(player_id)
		local lives = self:GetPlayerLives(player_id)
		DebugPrint("  - " .. name .. " (Lives: " .. lives .. ")")
	end
	DebugPrint("Spectator Queue (" .. #self.spectator_queue .. "):")
	for _, player_id in ipairs(self.spectator_queue) do
		local name = GetPlayerNameSafe(player_id)
		DebugPrint("  - " .. name)
	end
	DebugPrint("==================")
end