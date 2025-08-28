-- Simple timer library for Dota 2 custom games

if Timers == nil then
	Timers = {}
	Timers.__index = Timers
end

function Timers:new(o)
	o = o or {}
	setmetatable(o, Timers)
	return o
end

function Timers:start()
	Timers.timers = {}
	
	local spawnKV = {
		targetname = "timer_entity",
		classname = "info_target",
		origin = "0 0 0"
	}
	
	Timers.entity = SpawnEntityFromKeyValues("info_target", spawnKV)
	Timers.entity:SetThink("Think", Timers, "timers", 0.01)
end

function Timers:Think()
	if GameRules:State_Get() >= DOTA_GAMERULES_STATE_POST_GAME then
		return
	end
	
	-- Track time
	local now = GameRules:GetGameTime()
	
	-- Process timers
	for k,v in pairs(Timers.timers) do
		local bUseGameTime = true
		if v.useGameTime and v.useGameTime == false then
			bUseGameTime = false
		end
		
		local time = now
		if not bUseGameTime then
			time = Time()
		end
		
		-- Check if the timer has finished
		if time >= v.endTime then
			-- Remove from timers list
			Timers.timers[k] = nil
			
			-- Run the callback
			local status, nextCall = pcall(v.callback, v)
			
			-- Make sure it worked
			if status then
				-- Check if it needs to loop
				if nextCall then
					-- Change its end time
					v.endTime = time + nextCall
					Timers.timers[k] = v
				end
			else
				-- Nope, handle the error
				Timers:HandleEventError('Timer', k, nextCall)
			end
		end
	end
	
	return 0.01
end

function Timers:HandleEventError(name, event, err)
	print(err)
	
	-- Ensure we have data
	name = tostring(name or 'unknown')
	event = tostring(event or 'unknown')
	err = tostring(err or 'unknown')
	
	-- Tell everyone there was an error
	Say(nil, name .. ' threw an error on event '..event, false)
	Say(nil, err, false)
	
	-- Prevent loop arounds
	if not self.errorHandled then
		-- Store that we handled an error
		self.errorHandled = true
	end
end

function Timers:CreateTimer(name, args)
	if not Timers.timers then
		Timers:start()
	end
	
	if type(name) == "function" then
		args = {callback = name}
		name = DoUniqueString("timer")
	elseif type(name) == "table" then
		args = name
		name = DoUniqueString("timer")
	elseif type(name) == "number" then
		args = {callback = args, endTime = name}
		name = DoUniqueString("timer")
	end
	
	if not args.endTime then
		args.endTime = args.delay or 0
	end
	
	local now = GameRules:GetGameTime()
	if args.useGameTime == false then
		now = Time()
	end
	
	args.endTime = now + args.endTime
	
	Timers.timers[name] = args
	
	return name
end

function Timers:RemoveTimer(name)
	Timers.timers[name] = nil
end

function Timers:RemoveTimers(killAll)
	local timersToKill = {}
	for k,v in pairs(Timers.timers) do
		if killAll or v.persist == nil then
			table.insert(timersToKill, k)
		end
	end
	
	for _,v in pairs(timersToKill) do
		Timers.timers[v] = nil
	end
end

-- Create a timer easily
function CreateTimer(name, args)
	return Timers:CreateTimer(name, args)
end

-- Remove a timer easily  
function RemoveTimer(name)
	return Timers:RemoveTimer(name)
end

-- Remove all timers
function RemoveTimers(killAll)
	return Timers:RemoveTimers(killAll)
end