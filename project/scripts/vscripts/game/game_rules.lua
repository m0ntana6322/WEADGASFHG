-- Custom game rules for 1v55 mode

if CustomGameRules == nil then
	CustomGameRules = {}
	CustomGameRules.__index = CustomGameRules
end

function CustomGameRules:Init()
	print("[CustomGameRules] Initializing...")
	
	-- Initialize game state
	self.game_started = false
	self.game_ended = false
	self.winner_team = nil
	self.game_start_time = 0
	
	-- Victory conditions
	self.victory_conditions = {
		ancient_destroyed = true,
		all_enemies_eliminated = true,
		time_limit = false,  -- Could add time limit if needed
		custom_objective = false
	}
	
	-- Game statistics
	self.stats = {
		solo_kills = 0,
		many_kills = 0,
		solo_deaths = 0,
		many_deaths = 0,
		players_eliminated = 0,
		spectators_joined = 0
	}
	
	print("[CustomGameRules] Initialized")
end

function CustomGameRules:OnGameStart()
	self.game_started = true
	self.game_start_time = GameRules:GetGameTime()
	
	print("[CustomGameRules] Game started at time: " .. self.game_start_time)
	
	-- Start periodic checks
	self:StartPeriodicChecks()
	
	-- Send initial game info
	self:SendGameInfo()
end

function CustomGameRules:StartPeriodicChecks()
	CreateTimer({
		endTime = 5,  -- Check every 5 seconds
		callback = function()
			if self.game_started and not self.game_ended then
				self:CheckVictoryConditions()
				return 5  -- Repeat every 5 seconds
			end
		end
	})
end

function CustomGameRules:CheckVictoryConditions()
	-- Check if ancient is destroyed
	if self.victory_conditions.ancient_destroyed then
		if self:CheckAncientDestroyed() then
			return  -- Game will end via ancient destruction event
		end
	end
	
	-- Check if all enemies are eliminated
	if self.victory_conditions.all_enemies_eliminated then
		if self:CheckAllEnemiesEliminated() then
			return  -- Game will end via elimination
		end
	end
	
	-- Check other victory conditions
	-- Could add time limit, custom objectives, etc.
end

function CustomGameRules:CheckAncientDestroyed()
	-- This is handled by the entity killed event
	-- Just return false here as the event will trigger game end
	return false
end

function CustomGameRules:CheckAllEnemiesEliminated()
	if not PlayerManager then
		return false
	end
	
	-- Check if solo player is eliminated (disconnected permanently)
	local solo_player_id = PlayerManager:GetSoloPlayer()
	if solo_player_id then
		if not PlayerResource:IsValidPlayerID(solo_player_id) or
		   PlayerResource:GetConnectionState(solo_player_id) == DOTA_CONNECTION_STATE_ABANDONED then
			-- Solo player abandoned, many team wins
			self:EndGame(MANY_TEAM, "Solo player abandoned the game!")
			return true
		end
	else
		-- No solo player assigned, something went wrong
		self:EndGame(MANY_TEAM, "No solo player found!")
		return true
	end
	
	-- Check if all many team players are eliminated
	local active_many_players = PlayerManager:GetActivePlayers()
	local spectator_queue = PlayerManager:GetSpectatorQueue()
	
	if #active_many_players == 0 and #spectator_queue == 0 then
		-- All many team players eliminated, solo wins
		self:EndGame(SOLO_TEAM, "All challengers have been eliminated!")
		return true
	end
	
	return false
end

function CustomGameRules:OnEntityKilled(killed_unit, killer_unit)
	if not killed_unit then
		return
	end
	
	-- Update statistics
	if killed_unit:IsRealHero() then
		self:UpdateKillStats(killed_unit, killer_unit)
	end
	
	-- Check for ancient destruction
	if killed_unit:IsBuilding() and string.find(killed_unit:GetUnitName(), "ancient") then
		local ancient_team = killed_unit:GetTeamNumber()
		local winner_team = (ancient_team == SOLO_TEAM) and MANY_TEAM or SOLO_TEAM
		
		local message = ""
		if winner_team == SOLO_TEAM then
			message = "Solo player destroyed the Ancient! Solo Victory!"
		else
			message = "Many team destroyed the Ancient! Many Team Victory!"
		end
		
		self:EndGame(winner_team, message)
	end
end

function CustomGameRules:UpdateKillStats(killed_hero, killer_unit)
	local killed_player_id = killed_hero:GetPlayerOwnerID()
	
	if IsSoloPlayer(killed_player_id) then
		self.stats.solo_deaths = self.stats.solo_deaths + 1
		
		if killer_unit and killer_unit:IsRealHero() then
			local killer_player_id = killer_unit:GetPlayerOwnerID()
			if IsManyPlayer(killer_player_id) then
				self.stats.many_kills = self.stats.many_kills + 1
			end
		end
	elseif IsManyPlayer(killed_player_id) then
		self.stats.many_deaths = self.stats.many_deaths + 1
		
		if killer_unit and killer_unit:IsRealHero() then
			local killer_player_id = killer_unit:GetPlayerOwnerID()
			if IsSoloPlayer(killer_player_id) then
				self.stats.solo_kills = self.stats.solo_kills + 1
			end
		end
	end
end

function CustomGameRules:EndGame(winner_team, message)
	if self.game_ended then
		return  -- Already ended
	end
	
	self.game_ended = true
	self.winner_team = winner_team
	
	print("[CustomGameRules] Game ended. Winner: Team " .. winner_team)
	
	-- Send end game message
	if message then
		SendMessageToAll(message, 10)
	end
	
	-- Show final statistics
	CreateTimer(2, function()
		self:ShowFinalStats()
	end)
	
	-- End the game after showing stats
	CreateTimer(5, function()
		GameRules:SetGameWinner(winner_team)
	end)
end

function CustomGameRules:ShowFinalStats()
	local game_duration = GameRules:GetGameTime() - self.game_start_time
	local minutes = math.floor(game_duration / 60)
	local seconds = math.floor(game_duration % 60)
	
	SendMessageToAll("=== FINAL STATISTICS ===", 8)
	SendMessageToAll("Game Duration: " .. minutes .. ":" .. string.format("%02d", seconds), 6)
	SendMessageToAll("Solo Player Kills: " .. self.stats.solo_kills, 6)
	SendMessageToAll("Solo Player Deaths: " .. self.stats.solo_deaths, 6)
	SendMessageToAll("Many Team Kills: " .. self.stats.many_kills, 6)
	SendMessageToAll("Many Team Deaths: " .. self.stats.many_deaths, 6)
	SendMessageToAll("Players Eliminated: " .. self.stats.players_eliminated, 6)
	SendMessageToAll("Spectators Joined: " .. self.stats.spectators_joined, 6)
	
	-- Calculate K/D ratios
	local solo_kd = self.stats.solo_deaths > 0 and (self.stats.solo_kills / self.stats.solo_deaths) or self.stats.solo_kills
	local many_kd = self.stats.many_deaths > 0 and (self.stats.many_kills / self.stats.many_deaths) or self.stats.many_kills
	
	SendMessageToAll("Solo K/D Ratio: " .. string.format("%.2f", solo_kd), 6)
	SendMessageToAll("Many Team K/D Ratio: " .. string.format("%.2f", many_kd), 6)
end

function CustomGameRules:SendGameInfo()
	SendMessageToAll("=== 1v55 BATTLE ROYALE ===", 8)
	SendMessageToAll("Solo Player: Unlimited lives, 4x gold/exp", 6)
	SendMessageToAll("Many Team: 1 life each, 1000 gold for killing solo", 6)
	SendMessageToAll("Victory: Destroy Ancient or eliminate all enemies!", 6)
	
	if PlayerManager and PlayerManager.solo_player_id then
		local solo_name = PlayerResource:GetPlayerName(PlayerManager.solo_player_id)
		SendMessageToAll("Solo Player: " .. solo_name, 8)
	end
	
	local active_count = PlayerManager and #PlayerManager:GetActivePlayers() or 0
	local spectator_count = PlayerManager and #PlayerManager:GetSpectatorQueue() or 0
	
	SendMessageToAll("Active Many Players: " .. active_count, 6)
	SendMessageToAll("Spectators in Queue: " .. spectator_count, 6)
end

function CustomGameRules:OnPlayerEliminated(player_id)
	self.stats.players_eliminated = self.stats.players_eliminated + 1
	
	local player_name = PlayerResource:GetPlayerName(player_id)
	SendMessageToAll(player_name .. " has been eliminated! (" .. self.stats.players_eliminated .. " total)", 5)
end

function CustomGameRules:OnSpectatorJoined(player_id)
	self.stats.spectators_joined = self.stats.spectators_joined + 1
	
	local player_name = PlayerResource:GetPlayerName(player_id)
	SendMessageToAll(player_name .. " joined the battle from spectators!", 5)
end

function CustomGameRules:GetGameStats()
	return self.stats
end

function CustomGameRules:IsGameStarted()
	return self.game_started
end

function CustomGameRules:IsGameEnded()
	return self.game_ended
end

function CustomGameRules:GetWinnerTeam()
	return self.winner_team
end