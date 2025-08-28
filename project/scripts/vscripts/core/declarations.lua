-- Core declarations for 1v55 custom game mode

-- Game mode constants
SOLO_TEAM = DOTA_TEAM_GOODGUYS  -- Solo player team
MANY_TEAM = DOTA_TEAM_BADGUYS   -- Team of many players

-- Player limits
MAX_ACTIVE_PLAYERS = 24
MAX_SPECTATORS = 40
SOLO_PLAYER_COUNT = 1
MANY_PLAYER_COUNT = 23

-- Balance multipliers
SOLO_GOLD_MULTIPLIER = 4
SOLO_EXP_MULTIPLIER = 4
KILL_SOLO_REWARD = 1000

-- Game settings
PREGAME_TIME = 90
RESPAWN_TIME_SCALE = 1.0

-- Player states
PLAYER_STATE_ACTIVE = 1
PLAYER_STATE_DEAD = 2
PLAYER_STATE_SPECTATING = 3
PLAYER_STATE_WAITING = 4

-- Team colors
TEAM_COLORS = {
	[SOLO_TEAM] = { 61, 210, 150 },  -- Green for solo
	[MANY_TEAM] = { 243, 201, 9 },   -- Yellow for many
}

-- Player colors for the many team
PLAYER_COLORS = {
	[MANY_TEAM] = {
		{70, 70, 255},    -- Blue
		{0, 255, 255},    -- Cyan
		{255, 0, 255},    -- Magenta
		{255, 255, 0},    -- Yellow
		{255, 165, 0},    -- Orange
		{0, 255, 0},      -- Green
		{255, 0, 0},      -- Red
		{75, 0, 130},     -- Indigo
		{109, 49, 19},    -- Brown
		{255, 20, 147},   -- Deep Pink
		{128, 128, 0},    -- Olive
		{255, 255, 255},  -- White
		{255, 135, 195},  -- Pink
		{160, 180, 70},   -- Lime
		{100, 220, 250},  -- Light Blue
		{0, 128, 0},      -- Dark Green
		{165, 105, 0},    -- Dark Orange
		{153, 50, 204},   -- Purple
		{0, 128, 128},    -- Teal
		{0, 0, 165},      -- Navy
		{128, 0, 0},      -- Maroon
		{180, 255, 180},  -- Light Green
		{255, 127, 80},   -- Coral
	}
}

-- Global game state
_G.GameState = {
	solo_player_id = nil,
	active_players = {},
	spectator_queue = {},
	player_lives = {},
	game_started = false,
	winner_team = nil
}

-- Debug settings
DEBUG_MODE = false
PRINT_DEBUG = false