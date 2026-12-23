--[[
	Forevermore Classic UI - Quest Log, the Cataclysm look

	The two-pane quest log of 3.x to 4.x (4.3.4's QuestLogFrame.xml): the
	quest list on the dark book cover at the left, the selected quest on the
	parchment at the right, both as tall as the window. Unlike the 1.x quest
	log art, which the client only ships as a dark redraw, this window's art
	(UI-QuestLogDualPane-*) is still the original, so it is drawn as it was,
	at the original's coordinates: the book in the ring, the quest count and
	the Show Map button in the band under the title, Abandon / Share / Track
	in their wells under the list, Close at the bottom right, and the empty
	log's cobwebbed page.

	What it does beyond the vanilla window is what 4.x's did: daily quests
	are tagged, a quest's tooltip names the party members on it, Track is a
	button and there is no "All" tab. 4.x's Show Map opened the map on the
	quest; here it opens the map as the world map key does (see CoverShowMapButton in QuestLog.lua).

	The list, the details and opening the window are QuestLog.lua's.
]]

local _, ns = ...
local T = ns.T
local SetTexture = ns.SetTexture
local kit = ns.QuestLog

T.QUESTLOG_DUAL_LEFT  = "Interface\\QuestFrame\\UI-QuestLogDualPane-Left"
T.QUESTLOG_DUAL_RIGHT = "Interface\\QuestFrame\\UI-QuestLogDualPane-RIGHT"
T.QUESTLOG_EMPTY      = "Interface\\QuestFrame\\UI-QuestLog-Empty-" -- + TopLeft / TopRight / BotLeft / BotRight
T.QUESTLOG_MAP_BUTTON = "Interface\\QuestFrame\\UI-QuestMap_Button"

-- The art's visible window runs from 12,13 to 679,436 (measured on the
-- files); the rest of the 682x447 frame is transparent.
local LEFT, TOP, RIGHT, BOTTOM = 12, 13, 3, 11

local look = {
	width = 682, height = 447,
	marginX = LEFT, marginY = TOP, panelHeight = 447 - TOP - BOTTOM,
	rowHeight = 16, titleWidth = 270, highlightWidth = 299,
	detailWidth = 298,
	snapRows = false,
	hideScrollBar = false, -- the troughs are part of the art
	dailyTag = true, partyTooltip = true,
}
kit.looks.cataclysm = look

function look.IsAvailable()
	return ns.HasTexture(T.QUESTLOG_DUAL_LEFT) and ns.HasTexture(T.QUESTLOG_DUAL_RIGHT)
end

-- An area of the art, from its left / top to its right / bottom edge.
local function Area(frame, left, top, right, bottom)
	local area = CreateFrame("Frame", nil, frame)
	area:SetPoint("TOPLEFT", frame, "TOPLEFT", left, -top)
	area:SetSize(right - left, bottom - top)
	return area
end

-- A knob scroll bar in its trough, `x` the trough's centre: the arrows sit
-- in the cells at its ends (17px, 73 and 392 down).
local function PlaceInTrough(scrollBar, frame, x)
	ns.SkinScrollBar(scrollBar)
	scrollBar:ClearAllPoints()
	scrollBar:SetPoint("TOP", frame, "TOPLEFT", x, -74)
	scrollBar:SetPoint("BOTTOM", frame, "TOPLEFT", x, -409)
end

local function CreateArt(frame, art)
	local book = frame:CreateTexture(nil, "BACKGROUND")
	book:SetTexture(T.QUESTLOG_ICON)
	book:SetSize(64, 64)
	book:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -4)
	local left = frame:CreateTexture(nil, "BORDER")
	SetTexture(left, T.QUESTLOG_DUAL_LEFT, 0, 1, 0, 0.86914)
	left:SetSize(512, 445)
	left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	local right = frame:CreateTexture(nil, "BORDER")
	SetTexture(right, T.QUESTLOG_DUAL_RIGHT, 0, 0.6640625, 0, 0.86914)
	right:SetSize(170, 445)
	right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)

	art.title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	art.title:SetSize(300, 14)
	art.title:SetPoint("TOP", frame, "TOP", 0, -15)
	art.title:SetText(QUEST_LOG or "Quest Log")

	-- Not UIPanelCloseButton's script, see the vanilla window.
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
	ns.SkinCloseButton(close)
	close:ClearAllPoints()
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 2, -8)
	close:SetScript("OnClick", kit.CloseWindow)
end

-- The cobwebbed page over the list of an empty log.
local function CreateEmptyPage(frame, art)
	-- 338px of the art are the page; the rest is blank.
	local empty = Area(frame, 19, 73, 321, 411)
	local function Piece(name, width, height, x, y, right, bottom)
		local texture = empty:CreateTexture(nil, "BACKGROUND")
		SetTexture(texture, T.QUESTLOG_EMPTY .. name, 0, right, 0, bottom)
		texture:SetSize(width, height)
		texture:SetPoint("TOPLEFT", empty, "TOPLEFT", x, -y)
	end
	Piece("TopLeft", 256, 256, 0, 0, 1, 1)
	Piece("TopRight", 46, 256, 256, 0, 0.71875, 1)
	Piece("BotLeft", 256, 82, 0, 256, 1, 82 / 128)
	Piece("BotRight", 46, 82, 256, 256, 0.71875, 82 / 128)
	local text = empty:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	text:SetWidth(200)
	text:SetPoint("CENTER", empty, "CENTER", -6, 16)
	text:SetText(QUESTLOG_NO_QUESTS_TEXT or "No Active Quests")
	art.empty = empty
end

-- The quest count in its input box, as wide as its text.
local function CreateCount(frame, art)
	local box = CreateFrame("Frame", nil, frame)
	box:SetSize(120, 20)
	box:SetPoint("TOPLEFT", frame, "TOPLEFT", 80, -41)
	local left = box:CreateTexture(nil, "BACKGROUND")
	SetTexture(left, T.INPUT_BORDER, 0, 0.0625, 0, 0.625)
	left:SetSize(8, 20)
	left:SetPoint("LEFT", box, "LEFT", 0, 0)
	local right = box:CreateTexture(nil, "BACKGROUND")
	SetTexture(right, T.INPUT_BORDER, 0.9375, 1, 0, 0.625)
	right:SetSize(8, 20)
	right:SetPoint("RIGHT", box, "RIGHT", 0, 0)
	local middle = box:CreateTexture(nil, "BACKGROUND")
	SetTexture(middle, T.INPUT_BORDER, 0.0625, 0.9375, 0, 0.625)
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
	art.count = box:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	art.count:SetPoint("CENTER", box, "CENTER", 0, 0)
	art.countBox = box
end

local function CreateShowMapButton(frame, art)
	if C_GameRules and Enum.GameRule and Enum.GameRule.WorldMapDisabled
		and C_GameRules.IsGameRuleActive(Enum.GameRule.WorldMapDisabled) then
		return
	end
	local button = CreateFrame("Button", nil, frame)
	button:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -25, -38)
	local texture = button:CreateTexture(nil, "ARTWORK")
	SetTexture(texture, T.QUESTLOG_MAP_BUTTON, 0.125, 0.875, 0, 0.5)
	texture:SetSize(48, 32)
	texture:SetPoint("RIGHT", button, "RIGHT", 0, 0)
	local text = button:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	text:SetPoint("RIGHT", texture, "LEFT", 0, 0)
	text:SetText(SHOW_MAP or "Show Map")
	button:SetSize(text:GetStringWidth() + 48, 32)
	-- Shown by hand: the mouse is over the secure cover, not this button.
	local highlight = button:CreateTexture(nil, "OVERLAY")
	highlight:SetTexture(T.BUTTON_HIGHLIGHT)
	highlight:SetBlendMode("ADD")
	highlight:SetSize(36, 25)
	highlight:SetPoint("RIGHT", button, "RIGHT", -7, 0)
	highlight:Hide()
	local function Release()
		texture:SetTexCoord(0.125, 0.875, 0, 0.5)
	end
	button:SetScript("OnEnter", function() highlight:Show() end)
	button:SetScript("OnLeave", function() highlight:Hide() Release() end)
	button:SetScript("OnMouseDown", function() texture:SetTexCoord(0.125, 0.875, 0.5, 1) end)
	button:SetScript("OnMouseUp", Release)
	button:SetScript("OnHide", function() highlight:Hide() Release() end)
	art.showMap = button
end

local function CreateButtons(frame, art)
	art.abandon = kit.PanelButton(ABANDON_QUEST_ABBREV or "Abandon")
	art.abandon:SetSize(110, 21)
	art.abandon:SetPoint("LEFT", frame, "BOTTOMLEFT", 18, 25)
	art.abandon:SetScript("OnClick", kit.AbandonSelected)
	art.track = kit.PanelButton(TRACK_QUEST_ABBREV or "Track")
	art.track:SetSize(100, 21)
	art.track:SetPoint("RIGHT", frame, "BOTTOMLEFT", 322, 25)
	art.track:SetScript("OnClick", kit.TrackSelected)
	art.share = kit.PanelButton(SHARE_QUEST_ABBREV or "Share")
	art.share:SetHeight(21)
	art.share:SetPoint("LEFT", art.abandon, "RIGHT", 0, 0)
	art.share:SetPoint("RIGHT", art.track, "LEFT", 0, 0)
	art.share:SetScript("OnClick", kit.ShareSelected)
	local close = kit.PanelButton(CLOSE or "Close")
	close:SetWidth(80)
	close:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -7, 13)
	close:SetScript("OnClick", kit.CloseWindow)
end

function look.Build(frame, art)
	frame:SetHitRectInsets(LEFT, RIGHT, TOP, BOTTOM)
	frame:SetClampRectInsets(LEFT, -RIGHT, -TOP, BOTTOM)
	CreateArt(frame, art)

	-- 299px rows from 19,75, 335px of them.
	local list = Area(frame, 19, 75, 344, 410)
	kit.CreateList(list, 0, 0, -26, 0)
	PlaceInTrough(list.ScrollBar, frame, 333.5)
	CreateEmptyPage(frame, art)

	-- The parchment; 4.x's 298x333 details end 32px from the frame's right.
	local page = Area(frame, 349, 75, 651, 410)
	local detail = kit.CreateDetail(page, 3, -2, -1, 0)
	if detail.ScrollBar then
		PlaceInTrough(detail.ScrollBar, frame, 664)
	end

	CreateCount(frame, art)
	CreateShowMapButton(frame, art)
	CreateButtons(frame, art)
end
