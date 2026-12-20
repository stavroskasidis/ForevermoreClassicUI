--[[
	Forevermore Classic UI - Combo Points (WoW Forever only)

	Forever keeps vanilla's combo points, which belong to the target, so they
	are drawn on the target frame. Retail's combo points stay with the
	character and are shown on the player frame, which is why retail has no
	such option. Since build 70291 (2026-10-08) the camelot overlay's
	ComboFrame (Blizzard_UnitFrame\Camelot\ComboFrame.*) is a 1x1 frame
	centred on the target's portrait that draws retail's rogue gems
	(RogueComboPointTemplate, scaled 0.6) in an arc over the portrait's top,
	re-laid out on every Update. Classic runs the five points down the right
	side of the portrait, with the vanilla ComboPoint art.

	The module draws vanilla's points itself, as children of ComboFrame, so
	Blizzard's show/hide and fade-in still apply to them, and moves Blizzard's
	gems into a hidden frame (Blizzard only anchors them, never re-parents
	them, and keeps updating them there, so Disable just moves them back).
	The points are lit from a hook on ComboFrame:Update. ComboFrame and its
	points are plain frames (not protected), so this also works in combat.
]]

local _, ns = ...
if not ns.IS_FOREVER then return end
local Point = ns.Point

local module = ns:RegisterModule({
	key = "combopoints",
	name = "Combo Points",
	tooltip = "Restores the classic combo points on the target frame: the vanilla points run down the right side of the target's portrait instead of over its top.",
	live = true,
})

local COMBO_POINT = "Interface\\ComboFrame\\ComboPoint"
local MAX_POINTS = 5

-- TOPRIGHT offsets of the five vanilla points (ComboPoint2-6 of the 9.2
-- ComboFrame.xml) from the frame's top right corner.
local CLASSIC_POINTS = { { 0, 0 }, { 7, -8 }, { 12, -19 }, { 14, -30 }, { 12, -41 } }

-- Vanilla put that corner 2px left of and 3px above the 64px portrait's
-- (TargetFrame TOPRIGHT -44,-9 against -42,-12), which is the portrait's
-- centre + (30, 35); ComboFrame's centre is Blizzard's portrait centre + (2, 2).
local FRAME_X, FRAME_Y = 28, 33

-- Vanilla's fade timings (9.2 ComboFrame.lua).
local HIGHLIGHT_FADE_IN, SHINE_FADE_IN, SHINE_FADE_OUT = 0.4, 0.3, 0.4

local enabled = false
local hooked = false
local holder           -- our points' parent, a child of ComboFrame
local points = {}
local hiddenParent     -- where Blizzard's gems wait while the option is on
local lastCount = 0

local function AlphaAnim(group, region, from, to, duration, order)
	local anim = group:CreateAnimation("Alpha")
	anim:SetTarget(region)
	anim:SetFromAlpha(from)
	anim:SetToAlpha(to)
	anim:SetDuration(duration)
	anim:SetOrder(order)
	return anim
end

-- Vanilla's ComboPointTemplate: a 12x16 socket, the 8x16 gem (Highlight) 2px
-- in, and a shine that flashes once the gem has faded in.
local function CreatePoint(index)
	local point = CreateFrame("Frame", nil, holder)
	point:SetSize(12, 12)
	local offset = CLASSIC_POINTS[index]
	Point(point, "TOPRIGHT", holder, "CENTER", FRAME_X + offset[1], FRAME_Y + offset[2])

	local socket = point:CreateTexture(nil, "BACKGROUND")
	socket:SetTexture(COMBO_POINT)
	socket:SetTexCoord(0, 0.375, 0, 1)
	socket:SetSize(12, 16)
	socket:SetPoint("TOPLEFT")

	local highlight = point:CreateTexture(nil, "ARTWORK")
	highlight:SetTexture(COMBO_POINT)
	highlight:SetTexCoord(0.375, 0.5625, 0, 1)
	highlight:SetSize(8, 16)
	highlight:SetPoint("TOPLEFT", 2, 0)
	highlight:SetAlpha(0)
	point.highlight = highlight

	local shine = point:CreateTexture(nil, "OVERLAY")
	shine:SetTexture(COMBO_POINT)
	shine:SetTexCoord(0.5625, 1, 0, 1)
	shine:SetBlendMode("ADD")
	shine:SetSize(14, 16)
	shine:SetPoint("TOPLEFT", 0, 4)
	shine:SetAlpha(0)
	point.shine = shine

	local fill = point:CreateAnimationGroup()
	fill:SetToFinalAlpha(true)
	AlphaAnim(fill, highlight, 0, 1, HIGHLIGHT_FADE_IN, 1)
	AlphaAnim(fill, shine, 0, 1, SHINE_FADE_IN, 2)
	AlphaAnim(fill, shine, 1, 0, SHINE_FADE_OUT, 3)
	point.fill = fill

	return point
end

local function SetLit(point, lit, animate)
	if lit and animate then
		if not point.fill:IsPlaying() and point.highlight:GetAlpha() < 1 then
			point.fill:Restart()
		end
		return
	end
	point.fill:Stop()
	point.highlight:SetAlpha(lit and 1 or 0)
	point.shine:SetAlpha(0)
end

local function UpdatePoints(suppressTransitions)
	if not enabled or not holder then return end
	local maxPoints = math.min(ComboFrame.maxComboPoints or MAX_POINTS, MAX_POINTS)
	local count = GetComboPoints("player", "target") or 0
	if issecretvalue and issecretvalue(count) then return end
	count = math.min(count, maxPoints)
	for i, point in ipairs(points) do
		point:SetShown(i <= maxPoints)
		-- Like vanilla, only points gained since the last update fade in.
		SetLit(point, i <= count, not suppressTransitions and i > lastCount)
	end
	lastCount = count
end

local function EnsureFrames()
	if holder then return end
	holder = CreateFrame("Frame", nil, ComboFrame)
	holder:SetSize(1, 1)
	holder:SetPoint("CENTER")
	for i = 1, MAX_POINTS do
		points[i] = CreatePoint(i)
	end
	hiddenParent = CreateFrame("Frame")
	hiddenParent:Hide()
end

function module:Enable()
	if not ComboFrame or not ComboFrame.ComboPoints or type(ComboFrame.Update) ~= "function" then return end
	EnsureFrames()
	enabled = true
	holder:Show()
	for _, comboPoint in ipairs(ComboFrame.ComboPoints) do
		comboPoint:SetParent(hiddenParent)
	end
	lastCount = 0
	UpdatePoints(true)
	if not hooked then
		hooked = ns.Hook(ComboFrame, "Update", function(_, suppressTransitions)
			UpdatePoints(suppressTransitions)
		end)
	end
end

function module:Disable()
	enabled = false
	if not holder then return end
	holder:Hide()
	local level = ComboFrame:GetFrameLevel() + 1
	for _, comboPoint in ipairs(ComboFrame.ComboPoints) do
		comboPoint:SetParent(ComboFrame)
		comboPoint:SetFrameLevel(level)
	end
end
