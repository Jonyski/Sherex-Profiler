--
-- Sherex is a very simple and unprofessional profiler
-- used only for Love2D developers to have a rough understanding
-- of the performance of each code section
--
-- * The first portion of this file is a dependency called log.lua
-- * The second section is the actual profiler
--

--         _\|/_
--         (o o)
-- +----oOO-{_}-OOo-----------+
-- |                          |
-- |    LOG.LUA DEPENDENCY    |
-- |                          |
-- +--------------------------+

--
-- Copyright (c) 2016 rxi
--
-- This library is free software; you can redistribute it and/or modify it
-- under the terms of the MIT license. See LICENSE for details.
--
-- Credits to Mazezen for some of the upgrades to the lib

local log = { _version = "0.1.1" }

log.usecolor = true
log.outfile = nil
log.level = "trace"

local modes = {
	{ name = "trace", color = "\27[34m" }, -- Blue
	{ name = "debug", color = "\27[36m" }, -- Cyan
	{ name = "info",  color = "\27[32m" }, -- Green
	{ name = "warn",  color = "\27[33m" }, -- Yellow
	{ name = "error", color = "\27[31m" }, -- Red
	{ name = "fatal", color = "\27[35m" }, -- Magenta
}

local levels = {}
for i, v in ipairs(modes) do
	levels[v.name] = i
end

local round = function(x, increment)
	increment = increment or 1
	x = x / increment
	return math.floor(x > 0 and math.floor(x + 0.5) or math.ceil(x - 0.5)) * increment
end

local function log_tostring(...)
	local n = select("#", ...)
	if n == 0 then
		return ""
	end

	local first = select(1, ...)
	local t = {}

	if type(first) == "string" and n > 1 and first:find("%%") then
		-- format string
		local args = { select(2, ...) }
		local ok, result = pcall(string.format, first, table.unpack(args))
		if ok then
			t[1] = result
		else
			-- failed to format, fallback to normal tostring
			t[1] = first
			for i = 2, n do
				local v = select(i, ...)
				t[#t + 1] = tostring(v)
			end
		end
	else
		-- normal tostring
		for i = 1, n do
			local x = select(i, ...)
			if type(x) == "number" then
				x = round(x, 0.01)
			end
			t[#t + 1] = tostring(x)
		end
	end

	return table.concat(t, " ")
end

for i, x in ipairs(modes) do
	local nameupper = x.name:upper()
	log[x.name] = function(...)
		-- if log level is lower than current level, skip
		if i < levels[log.level] then
			return
		end

		local msg = log_tostring(...)

		local info = debug.getinfo(2, "Sl")
		local lineinfo = info.short_src .. ":" .. info.currentline

		-- console output
		print(
			string.format(
				"%s[%-5s]%s %s - %s",
				log.usecolor and x.color or "",
				nameupper,
				log.usecolor and "\27[0m" or "",
				lineinfo,
				msg
			)
		)

		-- file output
		if log.outfile then
			local fp = io.open(log.outfile, "a")
			if fp then
				local str =
					string.format("%-6s [%-5s] %s - %s\n", os.date("%Y-%m-%d %H:%M:%S"), nameupper, lineinfo, msg)
				fp:write(str)
				fp:close()
			end
		end
	end
end

log.clearfile = function()
	local f = io.open(log.outfile, "w")
	if f then
		f:close()
	end
end

-- Clean___ functions do not care about the log level, they just make the text colorful
for i, x in ipairs(modes) do
	log["clean" .. x.name] = function(...)
		local msg = log_tostring(...)
		-- console output
		io.write(string.format("%s%s%s", log.usecolor and x.color or "", msg, log.usecolor and "\27[0m" or ""))
	end
end

--         _\|/_
--         (o o)
-- +----oOO-{_}-OOo-------------+
-- |                            |
-- |    SHEREX: THE PROFILER    |
-- |                            |
-- +----------------------------+

local sherex = {}

local thresholds = { goodtime = 1.0, oktime = 2.5, badtime = 5.0, terribletime = 10.0 }
local workingData = nil
local nameStack = {}
sherex.data = {}

sherex.setThresholds = function(goodtime, oktime, badtime, terribletime)
	thresholds.goodtime = goodtime
	thresholds.oktime = oktime
	thresholds.badtime = badtime
	thresholds.terribletime = terribletime
end

local newSherexData = function()
	return {
		markCount = 0,
		maxDur = 0,
		durSum = 0,
		lastStartTime = 0,
		submarks = {},
		isSubmark = false,
	}
end

local createMark = function(name)
	if not sherex.data[name] then
		sherex.data[name] = newSherexData()
	end
	workingData = sherex.data[name]
end

sherex.startMark = function(name)
	createMark(name)
	table.insert(nameStack, name)
	workingData.lastStartTime = love.timer.getTime() * 1000000
end

sherex.startSubMark = function(submarkName)
	createMark(submarkName)
	workingData.isSubmark = true
	local parentName = nameStack[#nameStack]
	sherex.data[parentName].submarks[submarkName] = true
	table.insert(nameStack, submarkName)
	workingData.lastStartTime = love.timer.getTime() * 1000000
end

sherex.endMark = function(name)
	workingData = sherex.data[name]
	local markDur = love.timer.getTime() * 1000000 - workingData.lastStartTime
	if markDur > workingData.maxDur then
		workingData.maxDur = markDur
	end
	workingData.durSum = workingData.durSum + markDur
	workingData.markCount = workingData.markCount + 1
	table.remove(nameStack)
end

sherex.endSubMark = function(name)
	sherex.endMark(name)
end

local getScopedTime = function(data)
	local scopedTime = data.durSum / data.markCount
	for subname, _ in pairs(data.submarks) do
		local subTime = sherex.data[subname].durSum / sherex.data[subname].markCount
		scopedTime = scopedTime - subTime
	end
	return scopedTime
end

local printTreeLines = function(depth)
	if depth == 0 then
		io.write("│")
	else
		for i = 1, depth do
			io.write("│ ")
			if i > 1 then
				io.write(" ")
			end
		end
		io.write("├─")
	end
	io.write(" ")
end

local printLogLine = function(depth, markName, bottlenecks)
	printTreeLines(depth)
	local data = sherex.data[markName]
	local avgTime = (data.durSum / data.markCount) / 1000 -- average time in ms
	local maxTime = data.maxDur / 1000                 -- maximum time in ms
	local scopedTime = getScopedTime(data) / 1000      -- average time outside submarks in ms
	local timesStr = string.format("%.3fms | max: %.3fms | scoped: %.3fms\n", avgTime, maxTime, scopedTime)

	io.write(markName .. ": ")
	if scopedTime < thresholds.goodtime then
		log.cleantrace(timesStr)
	elseif scopedTime < thresholds.oktime then
		log.cleaninfo(timesStr)
	elseif scopedTime < thresholds.badtime then
		log.cleanwarn(timesStr)
		table.insert(bottlenecks.bad, markName)
	elseif scopedTime < thresholds.terribletime then
		log.cleanerror(timesStr)
		table.insert(bottlenecks.realbad, markName)
	else
		log.cleanfatal(timesStr)
		table.insert(bottlenecks.horrible, markName)
	end
end

local function dumpDataTree(depth, name, data, bottlenecks)
	printLogLine(depth, name, bottlenecks)
	for subname, _ in pairs(data.submarks) do
		dumpDataTree(depth + 1, subname, sherex.data[subname], bottlenecks)
	end
end

sherex.dumpProfiling = function(file)
	print("\nSHEREX PROFILING RESULTS")
	local bottlenecks = { bad = {}, realbad = {}, horrible = {} }
	for name, data in pairs(sherex.data) do
		if not data.isSubmark then
			dumpDataTree(0, name, data, bottlenecks)
		end
	end

	print("\nSHEREX SUMMARY")
	local bottlenecksCount = 0
	for _, name in ipairs(bottlenecks.bad) do
		bottlenecksCount = bottlenecksCount + 1
		log.warn(name:upper() .. " is a bit slow :/")
	end
	for _, name in ipairs(bottlenecks.realbad) do
		bottlenecksCount = bottlenecksCount + 1
		log.error(name:upper() .. " is slow :(")
	end
	for _, name in ipairs(bottlenecks.horrible) do
		bottlenecksCount = bottlenecksCount + 1
		log.fatal(name:upper() .. " is VERY slow D:")
	end
	if bottlenecksCount == 0 then
		log.cleantrace("Everything alright :D\n")
	end

	if file then
		local out = io.output()
		io.output(file)
		for name, data in pairs(sherex.data) do
			if not data.isSubmark then
				dumpDataTree(0, name, data, bottlenecks)
			end
		end
		io.close()
		io.output(out)
	end
end

return sherex
