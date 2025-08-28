-- Balance system for 1v55 mode

if BalanceSystem == nil then
	BalanceSystem = {}
	BalanceSystem.__index = BalanceSystem
end

function BalanceSystem:Init()
	print("[BalanceSystem] Initializing...")
	
	-- Initialize balance tracking
	self.solo_gold_multiplier = SOLO_GOLD_MULTIPLIER
	self.solo_exp_multiplier = SOLO_EXP_MULTIPLIER
	self.kill_solo_reward = KILL_SOLO_REWARD
	
	print("[BalanceSystem] Initialized")
end

-- Gold filter for solo player bonus
function BalanceSystem:FilterGold(filterTable)
	local player_id = filterTable.player_id_const
	local gold = filterTable.gold
	local reason = filterTable.reason_const
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return true
	end
	
	-- Apply solo player gold multiplier
	if IsSoloPlayer(player_id) then
		filterTable.gold = gold * self.solo_gold_multiplier
		DebugPrint("Solo player gold: " .. gold .. " -> " .. filterTable.gold)
	end
	
	return true
end

-- Experience filter for solo player bonus
function BalanceSystem:FilterExperience(filterTable)
	local player_id = filterTable.player_id_const
	local experience = filterTable.experience
	local reason = filterTable.reason_const
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return true
	end
	
	-- Apply solo player experience multiplier
	if IsSoloPlayer(player_id) then
		filterTable.experience = experience * self.solo_exp_multiplier
		DebugPrint("Solo player exp: " .. experience .. " -> " .. filterTable.experience)
	end
	
	return true
end

-- Handle kill rewards
function BalanceSystem:OnHeroKilled(killed_hero, killer_hero)
	if not killed_hero or not killer_hero then
		return
	end
	
	local killed_player_id = killed_hero:GetPlayerOwnerID()
	local killer_player_id = killer_hero:GetPlayerOwnerID()
	
	if not PlayerResource:IsValidPlayerID(killed_player_id) or 
	   not PlayerResource:IsValidPlayerID(killer_player_id) then
		return
	end
	
	-- Check if solo player was killed
	if IsSoloPlayer(killed_player_id) and IsManyPlayer(killer_player_id) then
		self:RewardSoloKill(killer_player_id)
	end
	
	-- Check if many team player was killed by solo
	if IsManyPlayer(killed_player_id) and IsSoloPlayer(killer_player_id) then
		self:HandleManyPlayerKilled(killed_player_id, killer_player_id)
	end
end

function BalanceSystem:RewardSoloKill(killer_player_id)
	local killer_hero = GetHeroSafe(killer_player_id)
	if not killer_hero then
		return
	end
	
	-- Give gold reward to killer
	killer_hero:ModifyGold(self.kill_solo_reward, true, DOTA_ModifyGold_CreepKill)
	
	-- Give gold reward to all many team players
	local many_players = GetPlayersOnTeam(MANY_TEAM)
	for _, player_id in pairs(many_players) do
		if player_id ~= killer_player_id then
			local hero = GetHeroSafe(player_id)
			if hero then
				hero:ModifyGold(self.kill_solo_reward, true, DOTA_ModifyGold_CreepKill)
			end
		end
	end
	
	local killer_name = PlayerResource:GetPlayerName(killer_player_id)
	SendMessageToAll(killer_name .. " killed the solo player! +" .. self.kill_solo_reward .. " gold for all!", 8)
	
	DebugPrint("Solo player killed by " .. killer_name .. ", rewarded " .. self.kill_solo_reward .. " gold")
end

function BalanceSystem:HandleManyPlayerKilled(killed_player_id, killer_player_id)
	-- Notify player manager about the death
	if PlayerManager then
		PlayerManager:OnPlayerDeath(killed_player_id)
	end
	
	local killed_name = PlayerResource:GetPlayerName(killed_player_id)
	local killer_name = PlayerResource:GetPlayerName(killer_player_id)
	
	DebugPrint("Many team player " .. killed_name .. " killed by solo player " .. killer_name)
end

-- Apply periodic gold income bonus to solo player
function BalanceSystem:StartPeriodicGoldIncome()
	CreateTimer({
		endTime = 1,
		callback = function()
			if IsGameStarted() and not IsGameEnded() then
				self:ApplyPeriodicGoldIncome()
				return 1  -- Repeat every second
			end
		end
	})
end

function BalanceSystem:ApplyPeriodicGoldIncome()
	if not PlayerManager or not PlayerManager.solo_player_id then
		return
	end
	
	local solo_player_id = PlayerManager.solo_player_id
	local solo_hero = GetHeroSafe(solo_player_id)
	
	if not solo_hero then
		return
	end
	
	-- Base GPM is handled by the game, we just need to apply our multiplier
	-- This is handled by the gold filter, so we don't need to do anything here
end

-- Create modifier for solo player bonuses
function BalanceSystem:CreateSoloPlayerModifier()
	-- This will be handled by the modifier system
	return "modifier_solo_player_bonus"
end

-- Get current balance stats for a player
function BalanceSystem:GetPlayerBalanceStats(player_id)
	if not PlayerResource:IsValidPlayerID(player_id) then
		return nil
	end
	
	local stats = {
		gold_multiplier = 1,
		exp_multiplier = 1,
		lives = PlayerManager and PlayerManager:GetPlayerLives(player_id) or 1
	}
	
	if IsSoloPlayer(player_id) then
		stats.gold_multiplier = self.solo_gold_multiplier
		stats.exp_multiplier = self.solo_exp_multiplier
		stats.lives = -1  -- Unlimited
	end
	
	return stats
end

-- Adjust balance based on game state
function BalanceSystem:AdjustBalance()
	-- Could implement dynamic balance adjustments here
	-- For example, if solo player is dominating too much, reduce multipliers
	-- Or if many team is struggling, increase their bonuses
	
	if not PlayerManager then
		return
	end
	
	local active_many_count = #PlayerManager:GetActivePlayers()
	local spectator_count = #PlayerManager:GetSpectatorQueue()
	
	-- Example: If many team has very few players, give them a small bonus
	if active_many_count < 10 then
		-- Could implement underdog bonus here
		DebugPrint("Many team has few players (" .. active_many_count .. "), could apply underdog bonus")
	end
	
	-- Example: If solo player is getting overwhelmed, could reduce their bonuses slightly
	local solo_player_id = PlayerManager:GetSoloPlayer()
	if solo_player_id then
		local solo_hero = GetHeroSafe(solo_player_id)
		if solo_hero then
			local deaths = PlayerResource:GetDeaths(solo_player_id)
			local kills = PlayerResource:GetKills(solo_player_id)
			
			if deaths > kills * 2 then
				-- Solo player is struggling, could reduce enemy bonuses
				DebugPrint("Solo player struggling (K:" .. kills .. " D:" .. deaths .. "), could adjust balance")
			end
		end
	end
end

-- Start balance monitoring
function BalanceSystem:StartBalanceMonitoring()
	CreateTimer({
		endTime = 30,  -- Check every 30 seconds
		callback = function()
			if IsGameStarted() and not IsGameEnded() then
				self:AdjustBalance()
				return 30  -- Repeat every 30 seconds
			end
		end
	})
end