-- Modifier for solo player bonuses in 1v55 mode

modifier_solo_player_bonus = class({})

function modifier_solo_player_bonus:IsHidden()
	return false
end

function modifier_solo_player_bonus:IsDebuff()
	return false
end

function modifier_solo_player_bonus:IsPurgable()
	return false
end

function modifier_solo_player_bonus:RemoveOnDeath()
	return false
end

function modifier_solo_player_bonus:GetTexture()
	return "item_aegis"  -- Use aegis icon to represent unlimited lives
end

function modifier_solo_player_bonus:GetEffectName()
	return "particles/items2_fx/aegis_respawn.vpcf"
end

function modifier_solo_player_bonus:GetEffectAttachType()
	return PATTACH_OVERHEAD_FOLLOW
end

-- Tooltip
function modifier_solo_player_bonus:OnTooltip()
	return SOLO_GOLD_MULTIPLIER
end

function modifier_solo_player_bonus:OnTooltip2()
	return SOLO_EXP_MULTIPLIER
end

-- Declare modifier functions
function modifier_solo_player_bonus:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_TOOLTIP,
		MODIFIER_PROPERTY_TOOLTIP2,
		MODIFIER_EVENT_ON_DEATH,
		MODIFIER_EVENT_ON_RESPAWN,
		MODIFIER_PROPERTY_RESPAWNTIME,
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
		MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
		MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
	}
	return funcs
end

-- Reduce respawn time for solo player
function modifier_solo_player_bonus:GetModifierConstantRespawnTime()
	-- Solo player respawns faster
	return -10  -- 10 seconds less respawn time
end

-- Give some stat bonuses to help solo player
function modifier_solo_player_bonus:GetModifierBonusStats_Strength()
	-- Scale with game time to help solo player stay relevant
	local game_time = GameRules:GetGameTime()
	local bonus = math.floor(game_time / 60) * 2  -- +2 str per minute
	return bonus
end

function modifier_solo_player_bonus:GetModifierBonusStats_Agility()
	local game_time = GameRules:GetGameTime()
	local bonus = math.floor(game_time / 60) * 2  -- +2 agi per minute
	return bonus
end

function modifier_solo_player_bonus:GetModifierBonusStats_Intellect()
	local game_time = GameRules:GetGameTime()
	local bonus = math.floor(game_time / 60) * 2  -- +2 int per minute
	return bonus
end

-- Handle death event
function modifier_solo_player_bonus:OnDeath(params)
	if params.unit == self:GetParent() then
		-- Solo player died, but they have unlimited lives
		local hero = self:GetParent()
		local player_id = hero:GetPlayerOwnerID()
		
		DebugPrint("Solo player died, will respawn with unlimited lives")
		
		-- Could add special death effects here
		-- For example, explosion or special sound
		
		-- Notify all players
		local player_name = PlayerResource:GetPlayerName(player_id)
		SendMessageToAll(player_name .. " (Solo) was killed but will respawn!", 5)
	end
end

-- Handle respawn event
function modifier_solo_player_bonus:OnRespawn(params)
	if params.unit == self:GetParent() then
		-- Solo player respawned
		local hero = self:GetParent()
		local player_id = hero:GetPlayerOwnerID()
		
		DebugPrint("Solo player respawned")
		
		-- Could add special respawn effects here
		-- For example, particles or buffs
		
		-- Give temporary invulnerability
		hero:AddNewModifier(hero, nil, "modifier_invulnerable", {duration = 3})
		
		-- Notify all players
		local player_name = PlayerResource:GetPlayerName(player_id)
		SendMessageToAll(player_name .. " (Solo) has respawned!", 5)
	end
end

-- Custom tooltip text
function modifier_solo_player_bonus:GetTooltip()
	return "Solo Player: " .. SOLO_GOLD_MULTIPLIER .. "x Gold Income"
end

function modifier_solo_player_bonus:GetTooltip2()
	return "Solo Player: " .. SOLO_EXP_MULTIPLIER .. "x Experience Gain"
end