-- Whack: the two text areas, their movers and the four animation styles.
--
-- Amounts from the game are "secret" in combat: we can hand them to
-- SetFormattedText / AbbreviateNumbers but never do math or comparisons on
-- them, and we never ask a secret-carrying string for its width. All layout
-- below uses only our own numbers (font size, area size, time).
local _, ns = ...
local U, T = ns.Util, ns.Theme
local D = {}
ns.Display = D

local MAX_ACTIVE = 40 -- default; the "Most texts on screen" option (ns.db.maxActive) overrides it
local areas = {}
local driver = CreateFrame("Frame")
driver:Hide()

local function cfg(key) return ns.db.areas[key] end

local function FontPath(id)
	for _, f in ipairs(ns.FONTS) do
		if f.value == id then return f.path end
	end
	return U.Font()
end

------------------------------------------------------------------------
-- Areas and movers
------------------------------------------------------------------------
local LABELS = { outgoing = "Outgoing (your hits)", incoming = "Incoming (hits on you)", notify = "Notifications (loot, skill-ups)" }

local function SavePosition(a)
	local cx, cy = a:GetCenter()
	local ux, uy = UIParent:GetCenter()
	if not (cx and ux) then return end
	local c = cfg(a.key)
	c.x = math.floor(cx - ux + 0.5)
	c.y = math.floor(cy - uy + 0.5)
	D:Layout(a.key)
	if ns.Options.Refresh then ns.Options:Refresh() end
end

function D:GetArea(key)
	local a = areas[key]
	if a then return a end
	a = CreateFrame("Frame", "WhackArea_" .. key, UIParent)
	a.key = key
	a.active = {}
	a.pool = {}
	a.spawned = 0
	a:SetFrameStrata("HIGH")
	a:SetMovable(true)
	a:SetClampedToScreen(true)

	local m = CreateFrame("Frame", nil, a)
	m:SetAllPoints()
	m:SetFrameLevel(a:GetFrameLevel() + 20)
	local bg = U.Solid(m, "BACKGROUND", T.accent[1], T.accent[2], T.accent[3], 0.18)
	bg:SetAllPoints()
	U.Border(m, 1, T.accent[1], T.accent[2], T.accent[3], 0.9)
	m.label = m:CreateFontString(nil, "OVERLAY")
	U.SetFont(m.label, 12, "OUTLINE")
	m.label:SetPoint("TOP", 0, -6)
	m.label:SetText(LABELS[key] or key)
	m.hint = m:CreateFontString(nil, "OVERLAY")
	U.SetFont(m.hint, 10, "OUTLINE")
	m.hint:SetPoint("BOTTOM", 0, 6)
	m.hint:SetTextColor(0.8, 0.8, 0.8, 1)
	m.hint:SetText("drag to move")
	m.arrow = m:CreateFontString(nil, "OVERLAY")
	U.SetFont(m.arrow, 20, "OUTLINE")
	m.arrow:SetPoint("CENTER")
	m:EnableMouse(true)
	m:RegisterForDrag("LeftButton")
	m:SetScript("OnDragStart", function() a:StartMoving() end)
	m:SetScript("OnDragStop", function()
		a:StopMovingOrSizing()
		SavePosition(a)
	end)
	m:Hide()
	a.mover = m

	areas[key] = a
	return a
end

local ARROWS = { up = "^", down = "v" }

function D:Layout(key)
	local a, c = self:GetArea(key), cfg(key)
	a:ClearAllPoints()
	a:SetPoint("CENTER", UIParent, "CENTER", c.x, c.y)
	a:SetSize(c.width, c.height)
	a.mover:SetShown(not ns.db.locked)
	a.mover.arrow:SetText(c.style == "burst" and "*" or ARROWS[c.direction] or "")
	a.mover.label:SetText((LABELS[key] or key) .. (c.enabled and "" or " - OFF"))
	a:SetShown(c.enabled or not ns.db.locked)
	if not c.enabled then self:Clear(key) end
end

function D:LayoutAll()
	for key in pairs(ns.db.areas) do self:Layout(key) end
end

-- The way out of moving the areas, on screen while they are unlocked (the settings window may be closed): a small
-- control at the top of the screen with Done; Escape ends it too. Drag it out of the way like any window of ours.
local panel
local function MakePanel()
	if panel then return panel end
	local UI = ns.UI
	panel = CreateFrame("Frame", "WhackMovePanel", UIParent)
	panel.eluiTheme = T
	panel:SetSize(230, 56)
	panel:SetPoint("TOP", UIParent, "TOP", 0, -40)
	panel:SetFrameStrata("FULLSCREEN_DIALOG")
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:SetMovable(true)
	panel:RegisterForDrag("LeftButton")
	panel:SetScript("OnDragStart", panel.StartMoving)
	panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
	U.Solid(panel, "BACKGROUND", T.bg[1], T.bg[2], T.bg[3], 0.96):SetAllPoints()
	local top = U.Solid(panel, "ARTWORK", T.accent[1], T.accent[2], T.accent[3], 1)
	top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT")
	U.Border(panel, 1, T.border[1], T.border[2], T.border[3], 1)
	panel.title = UI.Text(panel, T.fontSmall, T.text)
	panel.title:SetPoint("TOPLEFT", 10, -10)
	panel.title:SetText("Whack: drag the boxes")
	panel.hint = UI.Text(panel, T.fontSmall - 1, T.muted)
	panel.hint:SetPoint("BOTTOMLEFT", 10, 10)
	panel.hint:SetText("Done or Escape locks them")
	-- the one gold button
	panel.done = UI.Button(panel, "Done", function() D:SetLocked(true) end, 60, "accent")
	panel.done:SetHeight(24)
	panel.done:SetPoint("RIGHT", -8, 0)
	panel:Hide()
	-- Escape hides the control, and that locks the areas
	panel:SetScript("OnHide", function() if ns.db and not ns.db.locked then D:SetLocked(true) end end)
	UI.CloseOnEscape(panel)
	D.panel = panel
	return panel
end

function D:SetLocked(locked)
	locked = locked and true or false
	local was = ns.db.locked
	ns.db.locked = locked
	-- an area still held by the mouse is let go: it goes back where it was before that drag
	if locked then
		for _, a in pairs(areas) do a:StopMovingOrSizing() end
	end
	self:LayoutAll()
	if ns.Procs then ns.Procs:Layout() end
	if locked then
		if panel and panel:IsShown() then panel:Hide() end
	else
		MakePanel():Show()
		if was then ns:Print("Areas unlocked: drag them, then press Done (or Escape, or /whack lock).") end
	end
	if ns.Options.Refresh then ns.Options:Refresh() end
end

function D:Init()
	self:LayoutAll()
end

------------------------------------------------------------------------
-- Text objects
------------------------------------------------------------------------
local function Release(a, i)
	local t = table.remove(a.active, i)
	t.mergeKey, t.entry, t.pulse, t.blink, t.anchor, t.rise = nil, nil, nil, nil, nil, nil
	if t.burst then t.burst:Hide() end
	if t.streaks then for _, s in ipairs(t.streaks) do s:Hide() end end
	if t.glow then t.glow:Hide() end
	t:Hide()
	t:ClearAllPoints()
	a.pool[#a.pool + 1] = t
end

function D:Clear(key)
	local a = areas[key]
	if not a then return end
	for i = #a.active, 1, -1 do Release(a, i) end
end

local function Acquire(a)
	local t = table.remove(a.pool)
	if not t then
		t = CreateFrame("Frame", nil, a)
		t:SetSize(1, 1)
		t.text = t:CreateFontString(nil, "OVERLAY")
		t.text:SetWordWrap(false)
		t.icon = t:CreateTexture(nil, "OVERLAY")
		t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		-- Ragnarok style: the red star behind a critical hit (our own texture, Media\ro-star.png)
		t.burst = t:CreateTexture(nil, "ARTWORK")
		t.burst:SetTexture("Interface\\AddOns\\Whack\\Media\\ro-star.png")
		t.burst:SetPoint("CENTER", t.text, "CENTER")
		t.burst:Hide()
	end
	t:Show()
	return t
end

-- Ragnarok crit: the light streaks that fly out from behind the number (made the first time a crit needs them)
local STREAKS = 10
-- Ragnarok timing: how long a hit stays big on the target, how fast it shrinks into the stack above, how small it
-- gets there, how long the streaks fly and how long it takes to shrink away at the end
local RO_BIG, RO_SHRINK, RO_SMALL, RO_STREAK, RO_END = 0.4, 0.12, 0.5, 0.28, 0.15
local function Streaks(t)
	if t.streaks then return t.streaks end
	t.streaks = {}
	for i = 1, STREAKS do
		local s = t:CreateTexture(nil, "ARTWORK", nil, 1)
		s:SetTexture("Interface\\AddOns\\Whack\\Media\\ro-streak.png")
		s:SetBlendMode("ADD")
		s:Hide()
		t.streaks[i] = s
	end
	return t.streaks
end

local function FormatAmount(amount, how)
	local fn = how == "full" and BreakUpLargeNumbers or AbbreviateNumbers
	if fn then
		local ok, s = pcall(fn, amount)
		if ok and s ~= nil then return s end
	end
	return amount
end

-- Lay the text and icon out inside the text frame. Nothing here reads the
-- string's width, so it is safe with secret text.
local function Arrange(t, c, size, hasIcon)
	local text, icon = t.text, t.icon
	text:ClearAllPoints()
	icon:ClearAllPoints()
	local justify = c.align == "left" and "LEFT" or c.align == "right" and "RIGHT" or "CENTER"
	text:SetJustifyH(justify)
	local gap = 4
	local shift = 0
	if hasIcon then
		if justify == "LEFT" and c.iconSide == "left" then shift = size + gap end
		if justify == "RIGHT" and c.iconSide == "right" then shift = -(size + gap) end
	end
	text:SetPoint(justify, t, "CENTER", shift, 0)
	if hasIcon then
		icon:SetSize(size, size)
		if c.iconSide == "right" then
			icon:SetPoint("LEFT", text, "RIGHT", gap, 0)
		else
			icon:SetPoint("RIGHT", text, "LEFT", -gap, 0)
		end
		icon:Show()
	else
		icon:Hide()
	end
end

-- spec: { amount = <maybe secret>, fmt = "%s", text = "plain", color = {r,g,b},
--         icon = texture, crit = bool }
function D:Spawn(key, spec)
	local c = cfg(key)
	if not c or not c.enabled then return end
	local a = self:GetArea(key)
	if #a.active >= (ns.db.maxActive or MAX_ACTIVE) then Release(a, 1) end

	local t = Acquire(a)
	local size = math.floor(c.fontSize * (spec.crit and c.critScale or 1) * (spec.scale or 1) + 0.5)
	if not t.text:SetFont(FontPath(c.font), size, c.outline or "") then
		t.text:SetFont(U.Font(), size, c.outline or "")
	end
	if c.shadow == false then
		t.text:SetShadowOffset(0, 0)
		t.text:SetShadowColor(0, 0, 0, 0)
	else
		t.text:SetShadowOffset(1, -1)
		t.text:SetShadowColor(0, 0, 0, 0.8)
	end
	local col = spec.color or { 1, 1, 1 }
	t.text:SetTextColor(col[1], col[2], col[3], 1)
	if spec.amount ~= nil then
		t.text:SetFormattedText(spec.fmt or "%s", FormatAmount(spec.amount, c.numberFormat))
	elseif spec.raw ~= nil then
		t.text:SetText(spec.raw) -- a secret message, shown as it is
	else
		t.text:SetText(spec.text or "")
	end
	local hasIcon = c.showIcon and spec.icon ~= nil
	if hasIcon then t.icon:SetTexture(spec.icon) end
	Arrange(t, c, size, hasIcon)
	-- a weapon proc's hit blinks a few times, with a soft glow in its colour behind it (anchored to the text, so its
	-- width is never read)
	t.blink = spec.blink and true or nil
	if t.blink then
		if not t.glow then
			t.glow = t:CreateTexture(nil, "ARTWORK")
			t.glow:SetTexture("Interface\\Cooldown\\star4")
			t.glow:SetBlendMode("ADD")
		end
		t.glow:ClearAllPoints()
		t.glow:SetPoint("TOPLEFT", t.text, "TOPLEFT", -size, size * 0.6)
		t.glow:SetPoint("BOTTOMRIGHT", t.text, "BOTTOMRIGHT", size, -size * 0.6)
		t.glow:SetVertexColor(col[1], col[2], col[3], 1)
		t.glow:Show()
	end

	-- Ragnarok style: a crit is yellow on a red star, with streaks of light flying out; the text pops from your
	-- target's nameplate when the area is set to it
	local ro = c.style == "ro"
	local roCrit = ro and spec.crit and true or false
	t.burst:SetShown(roCrit)
	if roCrit then
		if key == "outgoing" then t.text:SetTextColor(1, 0.9, 0.1, 1) end
		t.size = size
		t.burst:SetSize(size * 2.6, size * 2.6)
		t.burst:SetAlpha(1)
		if t.burst.SetRotation then t.burst:SetRotation(math.random() * math.pi * 2) end
		local base = math.random() * 360
		for i, s in ipairs(Streaks(t)) do
			s.angle = math.rad(base + (i - 1) * 360 / STREAKS + (math.random() - 0.5) * 24)
			s.reach = 0.85 + math.random() * 0.4
			if s.SetRotation then s:SetRotation(s.angle) end
			s:Show()
		end
	end
	if c.anchor == "target" and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
		local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, "target")
		if ok and plate and plate.IsShown and plate:IsShown() then t.anchor = plate end
	end
	-- over a nameplate the text must draw above it (nameplate addons raise their plates)
	t:SetFrameStrata(t.anchor and "TOOLTIP" or "HIGH")
	t.rise = spec.rise and true or nil

	a.spawned = a.spawned + 1
	t.born = GetTime()
	t.dur = c.duration
	t.crit = spec.crit
	t.mergeKey = spec.mergeKey
	t.lineH = math.floor(c.fontSize * 1.3 + 0.5)
	t.bump = 0
	t.slot = 0
	t.slotY = nil
	t.side = (a.spawned % 2 == 0) and 1 or -1
	t.jx = (math.random() - 0.5) * c.width * 0.6
	t.jy = (math.random() - 0.5) * c.height * 0.5
	t.smallAt, t.smallFrom, t.rslot, t.ry = nil, nil, 0, nil
	if c.style == "ro" and not t.rise then
		-- a new hit pushes the ones before it up into the small stack
		local now = GetTime()
		for _, o in ipairs(a.active) do
			if not o.rise then
				o.rslot = (o.rslot or 0) + 1
				if not o.smallAt then o.smallAt = now end
			end
		end
	end
	a.active[#a.active + 1] = t

	self:MakeRoom(a, c)
	self:Place(a, c, t, t.born)
	driver:Show()
	return t
end

-- The newest text on screen in this area with this merge key (notifications: "Linen Cloth x2" becomes x5).
function D:FindMerge(key, mergeKey)
	local a = areas[key]
	if not a or mergeKey == nil then return end
	for i = #a.active, 1, -1 do
		if a.active[i].mergeKey == mergeKey then return a.active[i] end
	end
end

-- New text for a line already on screen, with a small pulse so the change is noticed.
function D:Retext(t, text)
	t.text:SetText(text)
	t.pulse = GetTime()
	driver:Show()
end

------------------------------------------------------------------------
-- Animation styles
------------------------------------------------------------------------
local function Travel(c, t) return math.max(0, c.height - t.lineH) end

-- How far along its path a scroll/arc text is, in pixels from the start edge.
local function Distance(c, t, now)
	local p = math.min(1, (now - t.born) / t.dur)
	return Travel(c, t) * p + t.bump
end

-- New text must not sit on top of the previous one: push older texts ahead.
function D:MakeRoom(a, c)
	local n = #a.active
	if c.style == "cascade" then
		for i = 1, n - 1 do a.active[i].slot = a.active[i].slot + 1 end
		return
	end
	if c.style ~= "scroll" and c.style ~= "arc" then return end
	local now = GetTime()
	local prev = Distance(c, a.active[n], now)
	for i = n - 1, 1, -1 do
		local t = a.active[i]
		local d = Distance(c, t, now)
		local need = prev + a.active[i + 1].lineH
		if d < need then
			t.bump = t.bump + (need - d)
			d = need
		end
		prev = d
	end
end

local function Fade(p, from)
	if p <= from then return 1 end
	return math.max(0, (1 - p) / (1 - from))
end

-- Returns false when the text is finished.
function D:Place(a, c, t, now)
	local age = now - t.born
	local p = age / t.dur
	if p >= 1 then return false end
	local half = c.height / 2
	local sign = c.direction == "down" and -1 or 1
	local baseX = c.align == "left" and -c.width / 2 or c.align == "right" and c.width / 2 or 0
	local x, y, alpha, scale = baseX, 0, 1, 1

	if c.style == "scroll" or c.style == "arc" then
		local d = Distance(c, t, now)
		if d > Travel(c, t) + t.lineH then return false end
		y = sign * (-half + t.lineH / 2 + d)
		if c.style == "arc" then
			local q = math.min(1, d / math.max(1, Travel(c, t)))
			x = x + t.side * c.width * 0.35 * math.sin(q * math.pi)
		end
		alpha = Fade(p, 0.7)
	elseif c.style == "cascade" then
		local target = t.slot * t.lineH
		if target > c.height - t.lineH then return false end
		t.slotY = t.slotY and (t.slotY + (target - t.slotY) * math.min(1, (now - (t.last or now)) * 14)) or target
		y = sign * (-half + t.lineH / 2 + t.slotY)
		alpha = Fade(p, 0.75)
	elseif c.style == "ro" then
		-- Ragnarok, as in the game: every hit lands big on the target (a crit on its red star, with streaks of light
		-- flying out) and holds there a moment. When the next hit lands, or after RO_BIG, it shrinks to half size
		-- and moves up into the small stack above, newest at the bottom; at the end it shrinks away. A heal rises
		-- straight up.
		x = 0
		local fs = c.fontSize
		local base = fs * 0.5
		if t.rise then
			y = 10 + age * 55
			alpha = Fade(p, 0.55)
		else
			if not t.smallAt and age >= RO_BIG then
				t.smallAt, t.rslot = now, math.max(1, t.rslot or 0)
			end
			if not t.smallAt then
				y = base + age * 18
				scale = 1 + 0.25 * (1 - math.min(1, age / 0.06)) -- lands a touch bigger
			else
				local k = math.min(1, (now - t.smallAt) / RO_SHRINK)
				local e = 1 - (1 - k) * (1 - k)
				local from = t.smallFrom or (base + (t.smallAt - t.born) * 18)
				t.smallFrom = from
				local to = base + fs * (t.crit and 1.05 or 0.85) + (t.rslot - 1) * fs * 0.62
				if k < 1 then
					y = from + (to - from) * e
				else -- in the stack: glides up a row when a newer hit pushes it
					y = (t.ry or to) + (to - (t.ry or to)) * math.min(1, (now - (t.last or now)) * 16)
				end
				t.ry = y
				scale = 1 - (1 - RO_SMALL) * e
			end
			if t.crit then
				local s = t.size or 30
				local open = math.min(1, age / 0.07)
				local b = s * 2.6 * (0.55 + 0.45 * open)
				t.burst:SetSize(b, b)
				-- the star is there while the number is big
				t.burst:SetAlpha(t.smallAt and math.max(0, 1 - (now - t.smallAt) / (RO_SHRINK * 0.7)) or 1)
				if t.streaks then
					local q = math.min(1, age / RO_STREAK)
					local out = 1 - (1 - q) * (1 - q) -- fast, then easing off
					local len = s * 2.8
					for _, st in ipairs(t.streaks) do
						local r = s * (1.0 + 3.2 * out) * st.reach
						st:ClearAllPoints()
						st:SetSize(len, len)
						st:SetPoint("CENTER", t.text, "CENTER", math.floor(r * math.cos(st.angle) + 0.5),
							math.floor(r * math.sin(st.angle) + 0.5))
						st:SetAlpha(q >= 1 and 0 or (age < 0.04 and age / 0.04 or 1 - q * q))
					end
				end
			end
			-- the end: shrinks away, only the last moment fades
			local left = t.dur - age
			if left < RO_END then scale = scale * math.max(0.05, left / RO_END) end
			alpha = left < 0.05 and math.max(0, left / 0.05) or 1
		end
	else -- burst
		x = (c.align == "center" and 0 or baseX) + t.jx
		y = t.jy + age * 12
		local pop = 1 - math.min(1, age / 0.12)
		scale = 1 + 0.6 * pop
		alpha = Fade(p, 0.6)
	end
	t.last = now

	if t.crit and c.style ~= "burst" and c.style ~= "ro" then
		scale = scale * (1 + 0.45 * (1 - math.min(1, age / 0.15)))
	end
	if t.pulse then
		local q = (now - t.pulse) / 0.18
		if q >= 1 then t.pulse = nil else scale = scale * (1 + 0.18 * (1 - q)) end
	end
	if t.blink then
		-- three quick flashes in the first half second, then steady
		if age < 0.5 then
			local wave = 0.5 + 0.5 * math.cos(age * math.pi * 12)
			alpha = alpha * (0.45 + 0.55 * wave)
			if t.glow then t.glow:SetAlpha(0.25 + 0.6 * wave) end
		elseif t.glow then
			t.glow:SetAlpha(math.max(0, 0.25 * (1 - (age - 0.5) / 0.4)))
		end
	end
	t:SetScale(scale)
	-- whole pixels, so the letters don't shimmer as they move
	x, y = math.floor(x + 0.5), math.floor(y + 0.5)
	t:ClearAllPoints()
	if t.anchor and t.anchor:IsShown() then
		t:SetPoint("BOTTOM", t.anchor, "TOP", x / scale, (y + 12) / scale)
	else
		t:SetPoint("CENTER", a, "CENTER", x / scale, y / scale)
	end
	t:SetAlpha(alpha)
	return true
end

driver:SetScript("OnUpdate", function()
	local now = GetTime()
	local any = false
	for key, a in pairs(areas) do
		local c = cfg(key)
		for i = #a.active, 1, -1 do
			if not D:Place(a, c, a.active[i], now) then Release(a, i) end
		end
		if #a.active > 0 then any = true end
	end
	if not any then driver:Hide() end
end)

function D:ActiveCount(key)
	local a = areas[key]
	return a and #a.active or 0
end
