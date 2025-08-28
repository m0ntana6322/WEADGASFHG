-- Filter system for 1v55 mode

if Filters == nil then
	Filters = {}
	Filters.__index = Filters
end

function Filters:Init()
	print("[Filters] Initializing...")
	
	-- Set up filters
	GameRules:GetGameModeEntity():SetModifyGoldFilter(Dynamic_Wrap(Filters, "FilterModifyGold"), self)
	GameRules:GetGameModeEntity():SetModifyExperienceFilter(Dynamic_Wrap(Filters, "FilterModifyExperience"), self)
	GameRules:GetGameModeEntity():SetDamageFilter(Dynamic_Wrap(Filters, "FilterDamage"), self)
	GameRules:GetGameModeEntity():SetExecuteOrderFilter(Dynamic_Wrap(Filters, "FilterExecuteOrder"), self)
	GameRules:GetGameModeEntity():SetItemAddedToInventoryFilter(Dynamic_Wrap(Filters, "FilterItemAddedToInventory"), self)
	
	-- Add respawn filter
	GameRules:GetGameModeEntity():SetHeroRespawnFilter(Dynamic_Wrap(Filters, "FilterHeroRespawn"), self)
	
	-- Listen to respawn events
	ListenToGameEvent("entity_killed", Dynamic_Wrap(Filters, "OnEntityKilled"), self)
	
	print("[Filters] Initialized")
end

function Filters:FilterModifyGold(filterTable)
	local player_id = filterTable.player_id_const
	local gold = filterTable.gold
	local reliable = filterTable.reliable == 1
	local reason = filterTable.reason_const
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return true
	end
	
	-- Apply balance system gold modifications
	if BalanceSystem then
		return BalanceSystem:FilterGold(filterTable)
	end
	
	return true
end

function Filters:FilterModifyExperience(filterTable)
	local player_id = filterTable.player_id_const
	local experience = filterTable.experience
	local reason = filterTable.reason_const
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return true
	end
	
	-- Apply balance system experience modifications
	if BalanceSystem then
		return BalanceSystem:FilterExperience(filterTable)
	end
	
	return true
end

function Filters:FilterDamage(filterTable)
	local victim_index = filterTable.entindex_victim_const
	local attacker_index = filterTable.entindex_attacker_const
	local damage = filterTable.damage
	local damage_type = filterTable.damagetype_const
	
	local victim = EntIndexToHScript(victim_index)
	local attacker = EntIndexToHScript(attacker_index)
	
	if not victim or not attacker then
		return true
	end
	
	-- Could add damage modifications here
	-- For example, reduce damage between many team players
	if victim:IsRealHero() and attacker:IsRealHero() then
		local victim_player_id = victim:GetPlayerOwnerID()
		local attacker_player_id = attacker:GetPlayerOwnerID()
		
		-- Prevent friendly fire within many team
		if IsManyPlayer(victim_player_id) and IsManyPlayer(attacker_player_id) then
			filterTable.damage = 0
			return true
		end
	end
	
	return true
end

function Filters:FilterExecuteOrder(filterTable)
	local player_id = filterTable.issuer_player_id_const
	local unit_index = filterTable.entindex_target_const
	local order_type = filterTable.order_type
	local ability_index = filterTable.entindex_ability_const
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return true
	end
	
	-- Could add order restrictions here
	-- For now, allow all orders to avoid PlayerManager dependency
	
	return true
end

function Filters:FilterItemAddedToInventory(filterTable)
	local item_parent_index = filterTable.item_parent_entindex_const
	local item_index = filterTable.item_entindex_const
	local suggested_slot = filterTable.suggested_slot
	
	local item_parent = EntIndexToHScript(item_parent_index)
	local item = EntIndexToHScript(item_index)
	
	if not item_parent or not item then
		return true
	end
	
	-- Could add item restrictions here
	-- For example, limit certain items for balance
	
	return true
end

function Filters:OnEntityKilled(keys)
	-- This is now handled in Events:OnEntityKilled to avoid duplication
	-- and PlayerManager dependency issues
end

-- Additional filter functions can be added here
function Filters:FilterHeal(filterTable)
	-- Healing filter if needed
	return true
end

function Filters:FilterModifier(filterTable)
	-- Modifier filter if needed
	return true
end

function Filters:FilterHeroRespawn(filterTable)
	local player_id = filterTable.PlayerID
	
	if not PlayerResource:IsValidPlayerID(player_id) then
		return true
	end
	
	-- Check if player is eliminated
	if _G.Events and _G.Events.eliminated_players and _G.Events.eliminated_players[player_id] then
		print("[Filters] Blocking respawn for eliminated player: " .. player_id)
		return false  -- Block respawn
	end
	
	return true  -- Allow respawn
end