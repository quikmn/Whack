-- Whack: core (helpers, theme, settings, slash command).
local ADDON, ns = ...
ns.name = ADDON

local UI = LibStub("EverlookUI-1")
ns.UI = UI
local U = UI.Util
ns.Util = U

function ns:Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cffff9933Whack|r: " .. tostring(msg))
end

-- The shared EverlookUI look with Whack's orange accent (the movers use it too).
ns.ACCENT = { 1.000, 0.600, 0.200 }
ns.Theme = UI.MakeTheme(ns.ACCENT)

------------------------------------------------------------------------
-- Settings
------------------------------------------------------------------------
ns.FONTS = {
	{ value = "friz",     text = "Friz Quadrata (game default)", path = "Fonts\\FRIZQT__.TTF" },
	{ value = "arialn",   text = "Arial Narrow (clean)",         path = "Fonts\\ARIALN.TTF" },
	{ value = "skurri",   text = "Skurri (chunky)",              path = "Fonts\\SKURRI.TTF" },
	{ value = "morpheus", text = "Morpheus (fantasy)",           path = "Fonts\\MORPHEUS.TTF" },
	{ value = "ro",       text = "Ragnarok (round, chunky)",     path = "Interface\\AddOns\\Whack\\Media\\Fonts\\LilitaOne-Regular.ttf" },
}

local AREA = {
	enabled = true,
	x = 0, y = 0, width = 180, height = 260,
	style = "scroll",       -- scroll | arc | cascade | burst | ro (Ragnarok: pop up, fall, bounce)
	anchor = "area",        -- area (where you put it) | target (over your target's nameplate)
	direction = "up",       -- up | down
	align = "center",       -- left | center | right
	font = "friz",
	fontSize = 18,
	critScale = 1.5,
	outline = "OUTLINE",    -- "" | OUTLINE | THICKOUTLINE
	shadow = true,          -- soft drop shadow behind the text (on top of the outline)
	showIcon = true,
	iconSide = "left",      -- left | right
	duration = 1.8,
	numberFormat = "short", -- short (12.3k) | full (12,345)
	colorSchool = false,    -- off: outgoing spells yellow as in the game; incoming hits keep school colours
	showMisses = true,
	showHeals = true,       -- incoming only
	critBang = true,        -- outgoing crits get a "!"
	color = { 1, 1, 1 },    -- plain hits (outgoing white, incoming red); spell schools have their own colours
	healColor = { 0.35, 1, 0.45 }, -- incoming only
}

local function Area(over)
	local t = U.CopyTable(AREA)
	for k, v in pairs(over) do t[k] = v end
	return t
end

ns.DEFAULTS = {
	version = 3,
	locked = true,
	hideBlizzardDamage = true, -- the game's own damage numbers over your target, while Whack's outgoing area is on
	ragnarok = false,       -- Ragnarok style: no icons, popping numbers over the target, crit starburst (Options.lua sets it up)
	hitSounds = false,      -- a smack on your hits, a crunch on crits (Sound.lua), 20 variants each
	outgoingMode = "smart", -- smart | all
	maxActive = 40,         -- most texts on screen per area
	areas = {
		outgoing = Area({ x = 260, y = 40 }),
		incoming = Area({ x = -260, y = 40, direction = "down", fontSize = 16, critScale = 1.35, color = { 1, 0.25, 0.25 }, colorSchool = true }),
		-- loot, skill-ups and the rest (Notify.lua): off until you turn it on; calmer and slower than the hits. Under
		-- the weapon proc splash (y 250), between the two hit areas, so the boxes never overlap when unlocked
		notify = Area({ enabled = false, x = 0, y = 130, width = 320, height = 150, fontSize = 15, duration = 3,
			critScale = 1.3 }),
	},
	-- weapon procs (Procs.lua): a short "boom" in the middle-top of the screen when Fiery Weapon & co. go off
	procs = {
		enabled = true, -- the big splash
		sound = true, glow = true,
		scroll = true,  -- the proc's own hit in the outgoing text: bigger, named, school colour
		blink = true,   -- and it blinks as it scrolls
		size = 30, x = 0, y = 250,
	},
	-- what the notifications area shows (once it is on): loot and skill-ups, the rest when you tick them
	notify = {
		loot = true, quality = 0, money = false, currency = false,
		skill = true, rep = false, xp = false, honor = false, level = false,
		quest = false, bagsFull = false,
	},
}
ns.AREA_DEFAULTS = AREA

function ns:ResetArea(key)
	ns.db.areas[key] = U.CopyTable(ns.DEFAULTS.areas[key])
	ns.Display:Layout(key)
end

------------------------------------------------------------------------
-- Boot
------------------------------------------------------------------------
local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:SetScript("OnEvent", function(self, event, name)
	if name ~= ADDON then return end
	self:UnregisterEvent("ADDON_LOADED")
	WhackDB = WhackDB or {}
	ns.db = U.FillDefaults(WhackDB, ns.DEFAULTS)
	-- the notifications box's first spot (y 210) sat under the weapon proc splash: never moved, it moves down
	local n, pr = ns.db.areas.notify, ns.db.procs
	if n.x == 0 and n.y == 210 and pr.x == 0 and pr.y == 250 then n.y = ns.DEFAULTS.areas.notify.y end
	ns.db.locked = true -- always start locked
	-- 0.6.4: your spell damage is yellow as in the game, no longer green/orange by school (turn it back on in settings)
	if (ns.db.version or 1) < 2 then
		ns.db.areas.outgoing.colorSchool = false
		if ns.db.roSaved and ns.db.roSaved.outgoing then ns.db.roSaved.outgoing.colorSchool = false end
		ns.db.version = 2
	end
	-- Ragnarok style's first sizes (0.6.0) were too small: never changed, they grow
	if ns.db.ragnarok then
		local o, i = ns.db.areas.outgoing, ns.db.areas.incoming
		if o.fontSize == 26 then o.fontSize = 34 end
		if i.fontSize == 22 then i.fontSize = 28 end
		-- 0.6.5: crits bigger (1.5 -> 2), never changed by you
		if o.critScale == 1.5 then o.critScale = 2.0 end
	end
	-- 0.7.0: Ragnarok style has its own round, chunky font; still on the game's default font, it switches
	if ns.db.ragnarok and (ns.db.version or 1) < 3 then
		for _, a in pairs({ ns.db.areas.outgoing, ns.db.areas.incoming }) do
			if a.font == "friz" then a.font = "ro" end
		end
	end
	ns.db.version = math.max(ns.db.version or 1, 3)
	ns.Display:Init()
	ns.Combat:Init()
	ns.Procs:Init()
	ns.Notify:Init()
	self:RegisterEvent("PLAYER_LOGIN")
	self:RegisterEvent("PLAYER_LOGOUT")
	self:RegisterEvent("PLAYER_REGEN_ENABLED")
	self:SetScript("OnEvent", function(_, ev)
		if ev == "PLAYER_LOGOUT" then ns.ApplyBlizzardDamage(true)
		elseif ev == "PLAYER_LOGIN" or ns.fctPending then ns.ApplyBlizzardDamage() end
	end)
end)

------------------------------------------------------------------------
-- Blizzard's floating damage numbers (the CVar floatingCombatTextCombatDamage): with Whack's outgoing area on they
-- would show every hit twice, so Whack switches them off. What you had comes back when the setting or the outgoing
-- area is turned off, and at every logout (so with Whack disabled the game's numbers are there); the next login
-- switches them off again.
------------------------------------------------------------------------
local FCT = "floatingCombatTextCombatDamage"
-- newer clients renamed them with "_v2"; set whichever this client has. Heals too in Ragnarok style.
local DAMAGE = { FCT, FCT .. "_v2" }
local HEALING = { "floatingCombatTextCombatHealing", "floatingCombatTextCombatHealing_v2" }
-- and whatever else this client calls them: every setting named floatingCombatTextCombatDamage* / *Healing*
-- (not the ones that only tune how they look, like ...DirectionalScale)
local function addFound()
	if not (C_Console and C_Console.GetAllCommands) then return end
	local ok, all = pcall(C_Console.GetAllCommands)
	if not ok or type(all) ~= "table" then return end
	local have = {}
	for _, k in ipairs(DAMAGE) do have[k:lower()] = true end
	for _, k in ipairs(HEALING) do have[k:lower()] = true end
	for _, c in ipairs(all) do
		local n = type(c) == "table" and c.command
		if type(n) == "string" and not have[n:lower()] then
			local l = n:lower()
			local ok2 = not l:find("scale") and not l:find("direction") and not l:find("mode")
			if ok2 and (l == "floatingcombattextcombatdamage_v3" or l:match("^floatingcombattextcombatdamage_v%d+$")) then
				DAMAGE[#DAMAGE + 1] = n; have[l] = true
			elseif ok2 and l:match("^floatingcombattextcombathealing_v%d+$") then
				HEALING[#HEALING + 1] = n; have[l] = true
			end
		end
	end
end
ns.FCT_NAMES = function() return DAMAGE, HEALING end
local function getCVar(k)
	local f = (C_CVar and C_CVar.GetCVar) or GetCVar
	if not f then return nil end
	local ok, v = pcall(f, k)
	if ok and type(v) == "string" then return v end
	return nil
end
local function setCVar(k, v)
	local f = (C_CVar and C_CVar.SetCVar) or SetCVar
	if f then pcall(f, k, v) end
end
ns.FCT_CVAR = FCT
ns.GetCVarValue = getCVar

-- leaving: logging out (put the player's values back, remember to hide again next login).
function ns.ApplyBlizzardDamage(leaving)
	local db = ns.db
	if not db then return end
	if type(db.savedFCT) == "string" then db.savedFCT = { [FCT] = db.savedFCT } end -- older Whack kept one value
	local saved = db.savedFCT
	if leaving then
		for k, v in pairs(saved or {}) do setCVar(k, v) end
		return
	end
	if InCombatLockdown and InCombatLockdown() then ns.fctPending = true return end
	ns.fctPending = nil
	if not ns.fctFound then ns.fctFound = true; pcall(addFound) end
	local hide = {}
	if db.hideBlizzardDamage and db.areas.outgoing.enabled then
		for _, k in ipairs(DAMAGE) do hide[k] = true end
		if db.ragnarok then for _, k in ipairs(HEALING) do hide[k] = true end end
	end
	for _, list in ipairs({ DAMAGE, HEALING }) do
		for _, k in ipairs(list) do
			local now = getCVar(k)
			if now ~= nil then
				if hide[k] then
					db.savedFCT = db.savedFCT or {}
					if db.savedFCT[k] == nil then db.savedFCT[k] = now end
					if now ~= "0" then setCVar(k, "0") end
				elseif db.savedFCT and db.savedFCT[k] ~= nil then
					setCVar(k, db.savedFCT[k])
					db.savedFCT[k] = nil
				end
			end
		end
	end
	if db.savedFCT and next(db.savedFCT) == nil then db.savedFCT = nil end
end

-- Feedback link (opens in Whack's own small window; see EverlookUI.LinkWindow).
ns.FEEDBACK_URL = "https://everlookdb.com/whack.html#feedback"

function ns.ShowFeedback()
	return ns.app:ShowFeedback()
end

SLASH_WHACK1 = "/whack" -- ns.app:RegisterSlash would need the app, which Options.lua makes after this file
SlashCmdList.WHACK = function(msg) ns.app:HandleSlash(msg) end