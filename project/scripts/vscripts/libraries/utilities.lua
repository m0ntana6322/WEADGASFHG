-- Utility functions for 1v55 custom game

if Utilities == nil then
	Utilities = {}
end

-- Print debug messages
function DebugPrint(msg)
	if DEBUG_MODE or PRINT_DEBUG then
		print("[1v55 DEBUG] " .. tostring(msg))
	end
end

-- Print with timestamp
function TimestampedPrint(msg)
	print("[" .. GameRules:GetGameTime() .. "] " .. tostring(msg))
end

-- Get player by ID safely
function GetPlayerSafe(player_id)
	if player_id and PlayerResource:IsValidPlayerID(player_id) then
		return PlayerResource:GetPlayer(player_id)
	end
	return nil
end

-- Get hero by player ID safely
function GetHeroSafe(player_id)
	local player = GetPlayerSafe(player_id)
	if player then
		return player:GetAssignedHero()
	end
	return nil
end

-- Check if player is on solo team
function IsSoloPlayer(player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return false
	end
	return PlayerResource:GetTeam(player_id) == SOLO_TEAM
end

-- Check if player is on many team
function IsManyPlayer(player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return false
	end
	return PlayerResource:GetTeam(player_id) == MANY_TEAM
end

-- Get all players on a team
function GetPlayersOnTeam(team)
	local players = {}
	for player_id = 0, DOTA_MAX_TEAM_PLAYERS - 1 do
		if PlayerResource:IsValidPlayerID(player_id) and PlayerResource:GetTeam(player_id) == team then
			table.insert(players, player_id)
		end
	end
	return players
end

-- Get all active players (not spectators)
function GetActivePlayers()
	local players = {}
	for player_id = 0, DOTA_MAX_TEAM_PLAYERS - 1 do
		if PlayerResource:IsValidPlayerID(player_id) then
			local team = PlayerResource:GetTeam(player_id)
			if team == SOLO_TEAM or team == MANY_TEAM then
				table.insert(players, player_id)
			end
		end
	end
	return players
end

-- Get all spectators
function GetSpectators()
	local spectators = {}
	for player_id = 0, DOTA_MAX_TEAM_PLAYERS - 1 do
		if PlayerResource:IsValidPlayerID(player_id) then
			local team = PlayerResource:GetTeam(player_id)
			if team == DOTA_TEAM_NOTEAM or team == DOTA_TEAM_SPECTATOR then
				table.insert(spectators, player_id)
			end
		end
	end
	return spectators
end

-- Send message to all players
function SendMessageToAll(message, duration)
	duration = duration or 5
	
	-- Try using Notifications first
	if Notifications and Notifications.TopToAll then
		Notifications:TopToAll({
			text = message,
			duration = duration,
			style = {color = "white"}
		})
	else
		-- Fallback to chat message
		Say(nil, message, false)
		
		-- Also try GameRules message
		if GameRules and GameRules.SendCustomMessage then
			GameRules:SendCustomMessage(message, 0, 0)
		end
	end
end

-- Send message to team
function SendMessageToTeam(team, message, duration)
	duration = duration or 5
	local players = GetPlayersOnTeam(team)
	for _, player_id in pairs(players) do
		if Notifications and Notifications.Top then
			Notifications:Top(player_id, {
				text = message,
				duration = duration,
				style = {color = "white"}
			})
		else
			-- Fallback to chat
			local player = PlayerResource:GetPlayer(player_id)
			if player then
				Say(player, message, true)
			end
		end
	end
end

-- Send message to player
function SendMessageToPlayer(player_id, message, duration)
	duration = duration or 5
	if PlayerResource:IsValidPlayerID(player_id) then
		if Notifications and Notifications.Top then
			Notifications:Top(player_id, {
				text = message,
				duration = duration,
				style = {color = "white"}
			})
		else
			-- Fallback to chat
			local player = PlayerResource:GetPlayer(player_id)
			if player then
				Say(player, message, true)
			end
		end
	end
end

-- Check if game has started
function IsGameStarted()
	return GameRules:State_Get() >= DOTA_GAMERULES_STATE_GAME_IN_PROGRESS
end

-- Safe function to get player name
function GetPlayerNameSafe(player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return "Invalid Player"
	end
	
	local name = "Player " .. player_id
	if PlayerResource.GetPlayerName then
		local player_name = PlayerResource:GetPlayerName(player_id)
		if player_name and player_name ~= "" then
			name = player_name
		end
	end
	
	return name
end

-- Check if game has ended
function IsGameEnded()
	return GameRules:State_Get() >= DOTA_GAMERULES_STATE_POST_GAME
end

-- Get random element from table
function GetRandomTableElement(t)
	if #t == 0 then return nil end
	return t[RandomInt(1, #t)]
end

-- Remove element from table by value
function RemoveFromTable(t, value)
	for i, v in ipairs(t) do
		if v == value then
			table.remove(t, i)
			return true
		end
	end
	return false
end

-- Check if table contains value
function TableContains(t, value)
	for _, v in pairs(t) do
		if v == value then
			return true
		end
	end
	return false
end

-- Deep copy table
function DeepCopy(orig)
	local orig_type = type(orig)
	local copy
	if orig_type == 'table' then
		copy = {}
		for orig_key, orig_value in next, orig, nil do
			copy[DeepCopy(orig_key)] = DeepCopy(orig_value)
		end
		setmetatable(copy, DeepCopy(getmetatable(orig)))
	else
		copy = orig
	end
	return copy
end