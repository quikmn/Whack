-- Whack: hit sounds (Ragnarok style). A smack on every hit of yours that lands, a crunchy crack on a critical hit.
-- 20 variants of each, never the same one twice in a row, so it never sounds like one sample on repeat.
--
-- The sounds in Media\Sounds are Whack's own, made from scratch (tools\make_media.py). Your own sounds win when they
-- are there: put hit01.ogg ... hit20.ogg and crit01.ogg ... crit20.ogg (any of them; .ogg or .mp3) in
-- Interface\AddOns\Whack_Sounds and Whack plays those instead. That folder is yours: Whack never ships or changes it.
local _, ns = ...
local S = {}
ns.Sound = S

local COUNT = 20
local OWN = "Interface\\AddOns\\Whack\\Media\\Sounds\\%s%02d.ogg"
local YOURS = { "Interface\\AddOns\\Whack_Sounds\\%s%02d.ogg", "Interface\\AddOns\\Whack_Sounds\\%s%02d.mp3" }
local GAP = 0.06          -- at most one sound this often (a flurry of hits stays a rhythm, not a wall)

local last, lastAt = {}, 0
local yoursMissing = {}   -- [path pattern .. kind .. n] = true once the game said it can't play it

local function pick(kind)
	local n = math.random(1, COUNT)
	if n == last[kind] then n = n % COUNT + 1 end
	last[kind] = n
	return n
end

local function play(path)
	if not PlaySoundFile then return false end
	local ok, willPlay = pcall(PlaySoundFile, path, "SFX")
	return ok and willPlay and true or false
end

-- Plays one variant of "hit" or "crit": yours first, else Whack's own.
function S:Play(kind)
	local n = pick(kind)
	for _, pat in ipairs(YOURS) do
		local key = pat .. kind .. n
		if not yoursMissing[key] then
			if play(pat:format(kind, n)) then return true end
			yoursMissing[key] = true
		end
	end
	return play(OWN:format(kind, n))
end

-- A hit of yours landed (Combat.lua). src: your swing or cast it matched.
function S:Hit(crit, src)
	if not (ns.db and ns.db.hitSounds) then return end
	local now = GetTime()
	if now - lastAt < GAP then return end
	if not crit and not (src and (src.melee or src.wand or src.proc)) then return end -- plain spell hits stay quiet
	lastAt = now
	self:Play(crit and "crit" or "hit")
end

function S:Test()
	self:Play("hit")
	C_Timer.After(0.35, function() self:Play("hit") end)
	C_Timer.After(0.7, function() self:Play("crit") end)
end
