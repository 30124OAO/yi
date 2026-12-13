local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager
pcall(function()
	VirtualInputManager = game:GetService("VirtualInputManager")
end)

local LP = Players.LocalPlayer
local camera = workspace.CurrentCamera
local scriptRunning = false
local statusText
local progressText = nil
local frag = { mode = false, cache = {}, tip = false, lastScan = 0, count = 0, seen = {}, sent = 0, relic = 0, relicSeen = {}, sending = false, rare = { VoidChest = true, DiamondChest = true, GoldChest = true } }

local CFG_PATH = "DrillAutoConfig.txt"
local cfg = { core = true, frag = false, tip = false, loaded = false, speed = 1.5 }

local function cfgLoad()
	pcall(function()
		if type(isfile) ~= "function" or not isfile(CFG_PATH) then return end
		local raw = readfile(CFG_PATH)
		if type(raw) ~= "string" then return end
		cfg.loaded = true
		for k, v in string.gmatch(raw, "([%w_]+)=([01])") do
			if k == "core" then cfg.core = v == "1" end
			if k == "frag" then cfg.frag = v == "1" end
		end
		local s1 = string.match(raw, "speed=([%d%.]+)")
		if s1 then
			local n1 = tonumber(s1)
			if n1 then
				cfg.speed = math.clamp(n1, 1, 3)
			end
		end
	end)
end

local function cfgSave()
	pcall(function()
		if type(writefile) ~= "function" then return end
		writefile(CFG_PATH, string.format("core=%d\nfrag=%d\nspeed=%.2f\n", cfg.core and 1 or 0, cfg.frag and 1 or 0, cfg.speed or 1.5))
	end)
end

cfgLoad()
frag.mode = cfg.frag
frag.tip = false
local farCF = nil
local archiveCF = nil
local lobbyGuardRef = nil
local lobbyLockUntil = 0
local defaultGravity = workspace.Gravity
if defaultGravity <= 1 then defaultGravity = 196.2 end

-- ===== 重要通知弹窗 =====
do
	local NOTICE_PATH = "DrillNotice.txt"
	local function noticeSeen()
		local ok, v = pcall(function()
			if type(isfile) ~= "function" or not isfile(NOTICE_PATH) then
				return false
			end
			local raw = readfile(NOTICE_PATH)
			return type(raw) == "string" and string.find(raw, "notice=1", 1, true) ~= nil
		end)
		return (ok and v) == true
	end
	if noticeSeen() then
		print("[通知] 已跳过：DrillNotice.txt 里是 notice=1（之前勾选过不再提示）")
	else
		print("[通知] 现在弹出重要通知")
	end
	if not noticeSeen() then
		task.spawn(function()
			local sg = Instance.new("ScreenGui")
			sg.Name = "DrillNoticeGui"
			sg.ResetOnSpawn = false
			sg.IgnoreGuiInset = true
			sg.DisplayOrder = 9999
			sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			local parent = nil
			pcall(function()
				if type(gethui) == "function" then
					parent = gethui()
				end
			end)
			if not parent then
				pcall(function()
					parent = game:GetService("CoreGui")
				end)
			end
			if not parent then
				parent = LP:FindFirstChild("PlayerGui") or LP:WaitForChild("PlayerGui", 10)
			end
			if not parent then
				return
			end
			sg.Parent = parent

			local frame = Instance.new("Frame")
			frame.Name = "Panel"
			frame.AnchorPoint = Vector2.new(0.5, 0.5)
			frame.Position = UDim2.new(0.5, 0, 0.5, 0)
			frame.Size = UDim2.fromOffset(400, 246)
			frame.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
			frame.BorderSizePixel = 0
			frame.ZIndex = 10
			frame.Parent = sg
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 12)
			corner.Parent = frame
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.fromRGB(255, 255, 255)
			stroke.Transparency = 0.72
			stroke.Thickness = 1
			stroke.Parent = frame

			local title = Instance.new("TextLabel")
			title.Name = "Title"
			title.Position = UDim2.new(0, 16, 0, 14)
			title.Size = UDim2.new(1, -32, 0, 30)
			title.BackgroundTransparency = 1
			title.Font = Enum.Font.GothamBold
			title.Text = "重要通知"
			title.TextColor3 = Color3.fromRGB(255, 255, 255)
			title.TextSize = 20
			title.TextXAlignment = Enum.TextXAlignment.Center
			title.ZIndex = 11
			title.Parent = frame

			local body = Instance.new("TextLabel")
			body.Name = "Body"
			body.Position = UDim2.new(0, 18, 0, 54)
			body.Size = UDim2.new(1, -36, 0, 62)
			body.BackgroundTransparency = 1
			body.Font = Enum.Font.Gotham
			body.Text = "此脚本已更新通用脚本，可前往脚本作者哔哩哔哩主页最新视频一键三连即可领取"
			body.TextColor3 = Color3.fromRGB(226, 228, 234)
			body.TextSize = 15
			body.TextWrapped = true
			body.TextYAlignment = Enum.TextYAlignment.Top
			body.ZIndex = 11
			body.Parent = frame

			local okBtn = Instance.new("TextButton")
			okBtn.Name = "OkBtn"
			okBtn.Position = UDim2.new(0, 18, 0, 126)
			okBtn.Size = UDim2.new(1, -36, 0, 38)
			okBtn.BackgroundColor3 = Color3.fromRGB(48, 122, 245)
			okBtn.BorderSizePixel = 0
			okBtn.Font = Enum.Font.GothamBold
			okBtn.Text = "好的，明白了"
			okBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			okBtn.TextSize = 16
			okBtn.ZIndex = 11
			okBtn.Parent = frame
			local okCorner = Instance.new("UICorner")
			okCorner.CornerRadius = UDim.new(0, 8)
			okCorner.Parent = okBtn

			local row = Instance.new("TextButton")
			row.Name = "NoTipRow"
			row.Position = UDim2.new(0, 18, 0, 176)
			row.Size = UDim2.new(1, -36, 0, 30)
			row.BackgroundTransparency = 1
			row.Text = ""
			row.ZIndex = 11
			row.Parent = frame

			local box = Instance.new("TextButton")
			box.Name = "NoTipBox"
			box.AnchorPoint = Vector2.new(0, 0.5)
			box.Position = UDim2.new(0, 0, 0.5, 0)
			box.Size = UDim2.fromOffset(22, 22)
			box.BackgroundColor3 = Color3.fromRGB(52, 55, 64)
			box.BorderSizePixel = 0
			box.Text = ""
			box.Font = Enum.Font.GothamBold
			box.TextColor3 = Color3.fromRGB(255, 255, 255)
			box.TextSize = 15
			box.ZIndex = 12
			box.Parent = row
			local boxCorner = Instance.new("UICorner")
			boxCorner.CornerRadius = UDim.new(0, 5)
			boxCorner.Parent = box
			local boxStroke = Instance.new("UIStroke")
			boxStroke.Color = Color3.fromRGB(255, 255, 255)
			boxStroke.Transparency = 0.7
			boxStroke.Thickness = 1
			boxStroke.Parent = box

			local lbl = Instance.new("TextButton")
			lbl.Name = "NoTipLabel"
			lbl.AutoButtonColor = false
			lbl.BorderSizePixel = 0
			lbl.Position = UDim2.new(0, 30, 0, 0)
			lbl.Size = UDim2.new(1, -30, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.Gotham
			lbl.Text = "不再提示"
			lbl.TextColor3 = Color3.fromRGB(200, 203, 210)
			lbl.TextSize = 15
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.ZIndex = 12
			lbl.Parent = row

			local checked = false
			local function paint()
				if checked then
					box.BackgroundColor3 = Color3.fromRGB(46, 200, 112)
					box.Text = "✓"
				else
					box.BackgroundColor3 = Color3.fromRGB(52, 55, 64)
					box.Text = ""
				end
			end
			local lastToggle = -99
			local function toggle()
				if os.clock() - lastToggle < 0.15 then
					return
				end
				lastToggle = os.clock()
				checked = not checked
				paint()
				pcall(function()
					if type(writefile) == "function" then
						writefile(NOTICE_PATH, checked and "notice=1\n" or "notice=0\n")
					end
				end)
			end
			row.Activated:Connect(toggle)
			box.Activated:Connect(toggle)
			lbl.Activated:Connect(toggle)

			okBtn.Activated:Connect(function()
				pcall(function()
					sg:Destroy()
				end)
			end)
		end)
	end
end
-- ===== 重要通知弹窗结束 =====

local function setAllPromptDurationZero()
	for _, prompt in ipairs(workspace:GetDescendants()) do
		if prompt:IsA("ProximityPrompt") then
			prompt.HoldDuration = 0
		end
	end
end

local function hideLoading()
	pcall(function()
		local targets = {}
		local okCg, cg = pcall(function() return game:GetService("CoreGui") end)
		if okCg and cg then table.insert(targets, cg) end
		local okHui, hui = pcall(function() return gethui and gethui() end)
		if okHui and hui then table.insert(targets, hui) end
		table.insert(targets, LP:FindFirstChild("PlayerGui"))
		for _, root in ipairs(targets) do
			if root then
				for _, obj in ipairs(root:GetDescendants()) do
					if obj:IsA("ScreenGui") then
						local n = string.lower(obj.Name)
						if string.find(n, "loading", 1, true) or string.find(n, "pause", 1, true) then
							obj.Enabled = false
						end
					end
				end
			end
		end
	end)
end

local lastPromptScan = 0

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - lastPromptScan < 0.5 then return end
	lastPromptScan = now
	pcall(hideLoading)
	if not scriptRunning then return end
	pcall(setAllPromptDurationZero)
end)

setAllPromptDurationZero()

local dead = false
local runLoop = nil
local moveActive = false
local heightConn = nil

local SERVER_1 = "钻探至地球核心"
local SERVER_2 = "地球"
local currentServerName = ""

frag.srvNameClean = function(raw)
	local c = raw
	c = c:gsub("[\240-\244][\128-\191][\128-\191][\128-\191]", "")
	c = c:gsub("\239\184[\128-\191]", "")
	c = c:gsub("\226\128\139", "")
	c = c:gsub("\194\160", " ")
	c = c:gsub("\227\128\128", " ")
	c = string.match(c, "^%s*(.-)%s*$") or c
	return c
end

local function srvMode()
	local raw = currentServerName
	if not raw or raw == "" then return 1 end
	local clean = frag.srvNameClean(raw)
	-- 宽松包含：中文名和英文名都认
	-- 核心 / core → 方案一；地球 / earth → 方案二；都不含 → 方案一
	local low = string.lower(clean)
	if string.find(clean, "核心", 1, true) or string.find(low, "core", 1, true) then return 1 end
	if string.find(clean, "地球", 1, true) or string.find(low, "earth", 1, true) then return 2 end
	return 1
end

-- ===== 服务器名检测 =====
-- 说明：Roblox 客户端没有「服务器名」这个接口，所以按优先级去抓真实名称：
--  1) 游戏自己放进 ReplicatedStorage 的服名/房名（StringValue/属性，值里带「核心」或「地球」）
--  2) 玩家界面上当前真正能看到的文字（含「核心」或「地球」，隐藏/透明的都排除）
--  3) 前两个都抓不到，才退回地图名，保证一定有个值可用
frag.srvNameDetect = function()
	local KEYS = { "服务器", "伺服器", "服名", "区服", "房间", "房名", "房间名", "server", "servername", "server_name", "room", "roomname", "room_name", "map", "mapname", "地图", "场景" }
	local found, src = nil, nil
	local function keyed(n)
		local low = string.lower(tostring(n))
		for _, k in ipairs(KEYS) do
			if string.find(low, string.lower(k), 1, true) then
				return true
			end
		end
		return false
	end
	local function hit(v)
		local c = frag.srvNameClean(tostring(v or ""))
		if #c >= 2 and #c <= 60 and (string.find(c, "核心", 1, true) or string.find(c, "地球", 1, true)) then
			return c
		end
		return nil
	end
	pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		local n = 0
		for _, d in ipairs(rs:GetDescendants()) do
			if found then break end
			n = n + 1
			if n > 20000 then break end
			if d:IsA("StringValue") and keyed(d.Name) then
				local c = hit(d.Value)
				if c then
					found, src = c, "StringValue " .. tostring(d:GetFullName())
				end
			end
		end
	end)
	if not found then
		pcall(function()
			local pg = LP:FindFirstChildOfClass("PlayerGui")
			if not pg then return end
			for _, d in ipairs(pg:GetDescendants()) do
				if found then break end
				if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
					local vis = d.Visible
					local par = d.Parent
					while par and par ~= pg do
						if par:IsA("GuiObject") and not par.Visible then vis = false end
						if par:IsA("ScreenGui") and not par.Enabled then vis = false end
						par = par.Parent
					end
					if vis and (d.TextTransparency or 0) < 0.5 then
						local c = hit(d.Text)
						if c then
							found, src = c, "界面文字 " .. tostring(d:GetFullName())
						end
					end
				end
			end
		end)
	end
	if not found then
		pcall(function()
			local info = MarketplaceService:GetProductInfo(game.PlaceId)
			if info and info.Name and tostring(info.Name) ~= "" then
				found, src = tostring(info.Name), "地图名兜底"
			end
		end)
	end
	return found, src
end

-- 服务器名轮询：先按真实服名判，抓不到才用地图名兜底；取到方案二（地球）才切方案二，否则按方案一跑
task.spawn(function()
	local gotName = false
	while not dead do
		local nm, src = nil, nil
		pcall(function()
			nm, src = frag.srvNameDetect()
		end)
		if nm and tostring(nm) ~= "" then
			local nmS = tostring(nm)
			if nmS ~= currentServerName then
				currentServerName = nmS
				print("[模式] 服务器名: " .. nmS .. "（来源: " .. tostring(src) .. "）→ " .. ((srvMode() == 2) and "方案二（地球）" or "方案一（核心/其他）"))
			end
			gotName = true
		end
		if gotName then
			task.wait(30)
		else
			task.wait(2)
		end
	end
end)

local TARGET_X = 35537.891
local TARGET_PLACE_ID = 101906032112547
local FIX_START_Y = 102.41
local STEP_DIST = 7.891
local MOVE_CHUNK = 80
local MOVE_CHUNK_WAIT = 0.01
local MOVE_SPEED = 441.0584
local GATE_STEPS = { 378.91, 520.1314, 666.66 }
local GATE_STEP_GAP = 0.38

local LOCK_Z = -770.78
local ROTATE_DELAY = 0.178
local Z_LIMIT = -74
local CALL_GAP = 0.0178
local CHECK_RANGE = 5
local startPos = nil
local currentPoint = nil
local lockedPos = nil
local nextTouchSearch = 0

local pointList = {
	{
		pos = Vector3.new(52.46, 2.67, -63.39),
		callback = function()
			local args = {
				[1] = workspace.Lobby.Drills.Model:GetChildren()[2].QueueSpot,
				[2] = 1,
				[3] = "Earth",
				[4] = true,
				[5] = false
			}
			ReplicatedStorage.Packages._Index["sleitnick_knit@1.4.6"].knit.Services.TeleportManagerService.RF.CreatedZone:InvokeServer(unpack(args))
		end
	},
	{
		pos = Vector3.new(17.46, 2.67, -63.39),
		callback = function()
			local args = {
				[1] = workspace.Lobby.Drills.Model.Model.QueueSpot,
				[2] = 1,
				[3] = "Earth",
				[4] = true,
				[5] = false
			}
			ReplicatedStorage.Packages._Index["sleitnick_knit@1.4.6"].knit.Services.TeleportManagerService.RF.CreatedZone:InvokeServer(unpack(args))
		end
	},
	{
		pos = Vector3.new(-15.54, 2.67, -63.39),
		callback = function()
			local args = {
				[1] = workspace.Lobby.Drills.Model:GetChildren()[4].QueueSpot,
				[2] = 1,
				[3] = "Earth",
				[4] = true,
				[5] = false
			}
			ReplicatedStorage.Packages._Index["sleitnick_knit@1.4.6"].knit.Services.TeleportManagerService.RF.CreatedZone:InvokeServer(unpack(args))
		end
	},
	{
		pos = Vector3.new(-48.54, 2.67, -63.39),
		callback = function()
			local args = {
				[1] = workspace.Lobby.Drills.Model:GetChildren()[3].QueueSpot,
				[2] = 1,
				[3] = "Earth",
				[4] = true,
				[5] = false
			}
			ReplicatedStorage.Packages._Index["sleitnick_knit@1.4.6"].knit.Services.TeleportManagerService.RF.CreatedZone:InvokeServer(unpack(args))
		end
	}
}

local function hasPlayerNear(pos)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP then
			local ch = plr.Character
			if ch then
				local part = ch:FindFirstChild("HumanoidRootPart")
				if part then
					local dx = part.Position.X - pos.X
					local dz = part.Position.Z - pos.Z
					if math.sqrt(dx * dx + dz * dz) <= CHECK_RANGE then
						return true
					end
				end
			end
		end
	end
	return false
end

local touchCache = {}
local touchCacheTime = 0

local function entryHasMe(entry)
	local char = LP.Character
	if not char then return false end
	if char:IsDescendantOf(entry.model) then return true end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local rp = root.Position
	for _, q in ipairs(entry.parts) do
		local qp = q.Position
		local dx = qp.X - rp.X
		local dy = qp.Y - rp.Y
		local dz = qp.Z - rp.Z
		if dx * dx + dy * dy + dz * dz <= 64 then
			return true
		end
	end
	return false
end

local function entryHasOther(entry)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP then
			local ch = plr.Character
			if ch then
				if ch:IsDescendantOf(entry.model) then return true end
				local root = ch:FindFirstChild("HumanoidRootPart")
				if root then
					local rp = root.Position
					for _, q in ipairs(entry.parts) do
						local qp = q.Position
						local dx = qp.X - rp.X
						local dy = qp.Y - rp.Y
						local dz = qp.Z - rp.Z
						if dx * dx + dy * dy + dz * dz <= 64 then
							return true
						end
					end
				end
			end
		end
	end
	return false
end

local function buildTouchCache()
	local list = {}
	local char = LP.Character
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model") and obj ~= char then
			local parts = {}
			local touch = nil
			for _, q in ipairs(obj:GetDescendants()) do
				local cls = q.ClassName
				if cls == "TouchInterest" or cls == "TouchTransmitter" then
					local holder = q.Parent
					if holder and holder:IsA("BasePart") then
						touch = touch or holder
					end
				elseif q:IsA("BasePart") then
					parts[#parts + 1] = q
				end
			end
			if touch then
				parts[#parts + 1] = touch
				list[#list + 1] = { model = obj, touch = touch, parts = parts }
			end
		end
	end
	touchCache = list
	touchCacheTime = os.clock()
end

local function touchCacheList()
	if #touchCache == 0 or os.clock() - touchCacheTime > 1.5 then
		buildTouchCache()
	end
	return touchCache
end

local function currentInAnyTouchModel()
	touchCacheList()
	for _, e in ipairs(touchCache) do
		if e.model.Parent and entryHasMe(e) then
			return true
		end
	end
	return false
end

local function findTouchModel(origin, nth)
	touchCacheList()
	local cands = {}
	for _, e in ipairs(touchCache) do
		if e.model.Parent and not entryHasOther(e) then
			local pos = e.touch.Position
			local dx = pos.X - origin.X
			local dz = pos.Z - origin.Z
			cands[#cands + 1] = { e = e, d = dx * dx + dz * dz }
		end
	end
	if #cands == 0 then
		return nil, nil
	end
	table.sort(cands, function(a, b)
		return a.d < b.d
	end)
	local want = nth or 1
	if want > #cands then want = #cands end
	if want < 1 then want = 1 end
	local pick = cands[want]
	return pick.e.model, pick.e.touch
end

local function currentTouchModel()
	touchCacheList()
	for _, e in ipairs(touchCache) do
		if e.model.Parent and entryHasMe(e) then
			return e.model, e.touch
		end
	end
	return nil, nil
end

local function findTouchModelExcept(origin, skip)
	touchCacheList()
	local cands = {}
	for _, e in ipairs(touchCache) do
		if e.model.Parent and e.model ~= skip and not entryHasOther(e) then
			local pos = e.touch.Position
			local dx = pos.X - origin.X
			local dz = pos.Z - origin.Z
			cands[#cands + 1] = { e = e, d = dx * dx + dz * dz }
		end
	end
	if #cands == 0 then
		return nil, nil
	end
	table.sort(cands, function(a, b)
		return a.d < b.d
	end)
	return cands[1].e.model, cands[1].e.touch
end

local function getNearestFreePoint(origin)
	local best = nil
	local bestDist = nil
	for _, cand in ipairs(pointList) do
		if not hasPlayerNear(cand.pos) then
			local dx = cand.pos.X - origin.X
			local dz = cand.pos.Z - origin.Z
			local dist = dx * dx + dz * dz
			if not bestDist or dist < bestDist then
				bestDist = dist
				best = cand
			end
		end
	end
	return best
end

local function runRemoteOnce()
	for i = 1, #pointList do
		if dead then return end
		pcall(pointList[i].callback)
		task.wait(CALL_GAP)
	end
end

local zoneCallActive = false

local function startZoneCallLoop()
	if zoneCallActive then return end
	zoneCallActive = true
	task.spawn(function()
		while not dead and scriptRunning do
			if lockedPos then
				for i = 1, #pointList do
					if dead or not scriptRunning then break end
					pcall(pointList[i].callback)
					task.wait(CALL_GAP)
				end
			end
			task.wait(0.38)
		end
		zoneCallActive = false
	end)
end

local callsActive = false

local function doCalls()
	while scriptRunning and lockedPos and not dead do
		for i = 1, #pointList do
			if not (scriptRunning and lockedPos) then
				return
			end
			pcall(pointList[i].callback)
			task.wait(CALL_GAP)
		end
	end
end

local lastCheck = 0
local CHECK_INTERVAL = 0.15
local currentChest = nil
local teleporting = false
local scanConn = nil
local lastUsedChestId = nil
local saveOriginCFrame = nil
local CHEST_WAIT_AFTER_TELEPORT = 0.456
local CHEST_STAY = 0
local CHEST_RESULT_MAX = 0.78
local CHEST_RESULT_GAP = 0.078
local DIG_STAY = 0.38
local DIG_WAIT = 0
local DIG_RANGE = math.huge
local CHEST_TRY_GAP = 0.01
local DIG_TRY_GAP = 0.01

local function hasLockIcon(model)
	if not model then return false end
	local ok, res = pcall(function()
		if model:GetAttribute("Locked") == true or model:GetAttribute("IsLocked") == true or model:GetAttribute("Lock") == true then
			return true
		end
		local lockGui = model:FindFirstChild("LockGui", true)
		if lockGui and lockGui:FindFirstChild("Icon") then
			return true
		end
		local pr = model:FindFirstChildWhichIsA("ProximityPrompt", true)
		if pr then
			local t = string.lower(tostring(pr.ObjectText) .. " " .. tostring(pr.ActionText))
			if string.find(t, "lock", 1, true) and not string.find(t, "unlock", 1, true) then
				return true
			end
		end
		return false
	end)
	return ok and res == true
end

frag.hasIcon = function(model)
	if not model then return false end
	local ok, found = pcall(function()
		if model:FindFirstChild("Icon", true) ~= nil then
			return true
		end
		local par = model.Parent
		local guard = 0
		while par and par ~= workspace and par:IsA("Model") and guard < 1 do
			if par:FindFirstChild("Icon", true) ~= nil then
				return true
			end
			par = par.Parent
			guard = guard + 1
		end
		return false
	end)
	return ok and found == true
end

local failCooldown = {}
local gateSaved = {}
local chestBusy = false
local skippedChests = {}
local lastTeleportAt = 0
local gateCooldownUntil = 0
local function isPathName(name)
	local nm = string.lower(tostring(name))
	nm = string.gsub(nm, "[%s_%-%./%(%):：]", "")
	if string.find(nm, "spidertunnel", 1, true) ~= nil then return true end
	if string.find(nm, "tiercrystal", 1, true) ~= nil then return true end
	if string.match(nm, "tier%d+dungeon") ~= nil then return true end
	return false
end

local function isTierObj(obj)
	if isPathName(obj.Name) then return true end
	local p = obj.Parent
	if p ~= nil and isPathName(p.Name) then return true end
	if obj:IsA("ProximityPrompt") then
		if isPathName(obj.ObjectText) or isPathName(obj.ActionText) then return true end
	end
	return false
end

local function tierLoadedNear(pos, cur)
	local ok, found = pcall(function()
		for _, obj in ipairs(workspace:GetDescendants()) do
			if (obj:IsA("BasePart") or obj:IsA("ProximityPrompt")) and isTierObj(obj) and obj ~= cur and obj.Parent ~= cur and not gateSaved[obj] then
				if obj:IsA("BasePart") then
					if obj.Size.Magnitude > 0 then
						return true
					end
				else
					return true
				end
			end
		end
		return false
	end)
	return ok and found == true
end

-- 地下城候选表：增量登记 + 每秒兜底全扫，主循环每 0.01 秒只查这张小表
frag.gate = { list = setmetatable({}, { __mode = "k" }), fullAt = 0, retry = {}, done = {} }
frag.normGate = function(src)
	return string.gsub(string.lower(tostring(src or "")), "[%s_%-%./%(%):：]", "")
end
frag.isSpiderGate = function(src)
	return string.find(frag.normGate(src), "spidertunnel", 1, true) ~= nil
end
frag.noteGate = function(obj)
	if not obj then return end
	if obj:IsA("ProximityPrompt") then
		if isPathName(obj.ObjectText) or isPathName(obj.ActionText) or isPathName(obj.Name) then
			local holder = obj.Parent
			if holder and (holder:IsA("BasePart") or holder:IsA("Model")) then
				local sp = frag.isSpiderGate(obj.ObjectText) or frag.isSpiderGate(obj.ActionText) or frag.isSpiderGate(obj.Name) or frag.isSpiderGate(holder.Name)
				if frag.gate.list[holder] ~= "spider" then
					frag.gate.list[holder] = sp and "spider" or true
				end
			end
		end
	elseif obj:IsA("BasePart") or obj:IsA("Model") then
		if isPathName(obj.Name) then
			if frag.gate.list[obj] ~= "spider" then
				frag.gate.list[obj] = frag.isSpiderGate(obj.Name) and "spider" or true
			end
		end
	end
end
if not frag.gateHooked then
	frag.gateHooked = true
	pcall(function()
		workspace.DescendantAdded:Connect(function(d)
			pcall(frag.noteGate, d)
		end)
	end)
	task.spawn(function()
		while true do
			pcall(function()
				for _, obj in ipairs(workspace:GetDescendants()) do
					frag.noteGate(obj)
				end
			end)
			task.wait(1)
		end
	end)
end

local chestNames = { CommonChest = true, VoidChest = true, DiamondChest = true, GoldChest = true }

local function isChestTarget(obj)
	return chestNames[obj.Name] == true and (obj:IsA("Model") or obj:IsA("BasePart"))
end

local function chestModelOf(obj)
	if obj:IsA("Model") then
		return obj
	end
	return obj:FindFirstAncestorOfClass("Model") or obj
end

local function getChestPrompt(model)
	local fallback = nil
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			if d.Enabled then
				return d
			end
			fallback = fallback or d
		end
	end
	return fallback
end

local treasureDone = {}
local treasureChestDone = {}

local function isTreasureRoom(obj)
	return obj.Name:find("TreasureRoomProps", 1, true) ~= nil and (obj:IsA("Model") or obj:IsA("BasePart"))
end

local function recordFrag(obj, pos)
	if not frag.mode then return end
	if not frag.rare[obj.Name] then return end
	if frag.seen[obj] then return end
	frag.seen[obj] = true
	frag.count = frag.count + 1
	if #frag.cache >= 278 then return end
	for _, q in ipairs(frag.cache) do
		if (q - pos).Magnitude < 0.1 then return end
	end
	table.insert(frag.cache, pos)
end

local function fragCollect(force)
	if dead then return end
	if not frag.mode then return end
	local now = os.clock()
	frag.lastScan = now
	pcall(function()
		for _, obj in ipairs(workspace:GetDescendants()) do
			if frag.rare[obj.Name] and (obj:IsA("Model") or obj:IsA("BasePart")) then
				local m = chestModelOf(obj)
				if m and not hasLockIcon(m) and not frag.hasIcon(m) then
					local prOn = false
					for _, d in ipairs(m:GetDescendants()) do
						if d:IsA("ProximityPrompt") and d.Enabled then
							prOn = true
							break
						end
					end
					if prOn and not frag.seen[obj] then
						do
							local ok, pos = pcall(function()
								if obj:IsA("BasePart") then return obj.Position end
								if obj:IsA("Model") and obj.PrimaryPart then return obj.PrimaryPart.Position end
								local bp = obj:FindFirstChildWhichIsA("BasePart", true)
								if bp then return bp.Position end
								return obj:GetPivot().Position
							end)
							if ok and pos then
								frag.seen[obj] = true
								frag.count = frag.count + 1
								print(string.format("[标记] %s  %.1f/%.1f/%.1f  累计=%d", obj.Name, pos.X, pos.Y, pos.Z, frag.count))
								if #frag.cache < 278 then
									local dup = false
									for _, q in ipairs(frag.cache) do
										if (q - pos).Magnitude < 0.1 then
											dup = true
											break
										end
									end
									if not dup then
										table.insert(frag.cache, pos)
									end
								end
							end
						end
					end
				end
			end
		end
	end)
end

local chestCacheTime = 0
local chestCacheRoom = nil
local chestCacheChest = nil
local chestCacheAny = nil

local function scanChests()
	local now = os.clock()
	if now - chestCacheTime < 0.178 then
		return chestCacheRoom, chestCacheChest, chestCacheAny
	end
	chestCacheTime = now
	local roomHit = nil
	local roomChest = nil
	local anyChest = nil
	local anyDist = nil
	local refPos = hrp and hrp.Position or Vector3.zero
	for _, obj in ipairs(workspace:GetDescendants()) do
		local cd = failCooldown[obj]
		if isChestTarget(obj) and obj ~= lastUsedChestId and not skippedChests[obj] and not (cd and now < cd) then
			local m = chestModelOf(obj)
			if m and not hasLockIcon(m) and not frag.hasIcon(m) then
				local prompt = getChestPrompt(m)
				if prompt and prompt.Enabled then
					local opos = obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
					recordFrag(obj, opos)
					local od = (opos - refPos).Magnitude
					if not anyDist or od < anyDist then
						anyDist = od
						anyChest = obj
					end
					if not roomChest then
						local anc = obj.Parent
						while anc and anc ~= workspace do
							if isTreasureRoom(anc) and not treasureDone[anc] then
								roomHit = anc
								roomChest = obj
								break
							end
							anc = anc.Parent
						end
					end
				end
			end
		end
	end
	chestCacheRoom = roomHit
	chestCacheChest = roomChest
	chestCacheAny = anyChest
	return roomHit, roomChest, anyChest
end

local function countChestsNear(pos, radius)
	local n = 0
	pcall(function()
		for _, obj in ipairs(workspace:GetDescendants()) do
			if isChestTarget(obj) and obj ~= lastUsedChestId and not skippedChests[obj] then
				local m = chestModelOf(obj)
				if m and not hasLockIcon(m) and not frag.hasIcon(m) then
					local prompt = getChestPrompt(m)
					if prompt and prompt.Enabled then
						local opos = obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
						if (opos - pos).Magnitude <= radius then
							n = n + 1
						end
					end
				end
			end
		end
	end)
	return n
end

local function findTreasureChest()
	for _, room in ipairs(workspace:GetDescendants()) do
		if isTreasureRoom(room) and not treasureDone[room] then
			local found = nil
			for _, d in ipairs(room:GetDescendants()) do
				if isChestTarget(d) and not treasureChestDone[d] then
					local m = chestModelOf(d)
					local prompt = getChestPrompt(m)
					if prompt then
						found = d
						break
					end
				end
			end
			if found then
				return room, found
			end
		end
	end
	return nil, nil
end


local function isChestOpened(chestNode)
	if not chestNode or chestNode.Parent == nil then return true end
	local model = chestModelOf(chestNode)
	local prompt = getChestPrompt(model)
	if prompt and prompt.Enabled then return false end
	if hasLockIcon(model) then return false end
	return true
end

local function interactChest(chestNode)
	local char = LP.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local model = chestModelOf(chestNode)
	local prompt = getChestPrompt(model)
	if not prompt then return end
	local holder = prompt.Parent
	if holder and holder:IsA("BasePart") then
		if (hrp.Position - holder.Position).Magnitude > prompt.MaxActivationDistance + 2 then
			return
		end
	end
	pcall(function()
		fireproximityprompt(prompt)
	end)
end

local function findAnyInteractChest()
	for _, obj in ipairs(workspace:GetDescendants()) do
		if isChestTarget(obj) then
			local parentModel = chestModelOf(obj)
			if parentModel and not hasLockIcon(parentModel) and not frag.hasIcon(parentModel) then
				local prompt = getChestPrompt(parentModel)
				if prompt and prompt.Enabled then
					return obj
				end
			end
		end
	end
	return nil
end

local function findAnyChestGlobal(rareOnly)
	local now = os.clock()
	for _, obj in ipairs(workspace:GetDescendants()) do
		local hit = false
		if rareOnly then
			if frag.rare[obj.Name] and (obj:IsA("Model") or obj:IsA("BasePart")) then
				hit = true
			end
		elseif isChestTarget(obj) then
			hit = true
		end
		if hit and obj ~= lastUsedChestId and not skippedChests[obj] then
			local cd = failCooldown[obj]
			if not (cd and now < cd) then
				local m = chestModelOf(obj)
				if m and not hasLockIcon(m) and not frag.hasIcon(m) then
					local p = getChestPrompt(m)
					if p and p.Enabled then
						if rareOnly then
							local ok, pos = pcall(function()
								if obj:IsA("BasePart") then return obj.Position end
								if obj:IsA("Model") and obj.PrimaryPart then return obj.PrimaryPart.Position end
								local bp = obj:FindFirstChildWhichIsA("BasePart", true)
								if bp then return bp.Position end
								return obj:GetPivot().Position
							end)
							if ok and pos then
								recordFrag(obj, pos)
							end
						end
						return obj
					end
				end
			end
		end
	end
	return nil
end

local function findNearChest(origin, range)
	local best = nil
	local bestDist = nil
	for _, obj in ipairs(workspace:GetDescendants()) do
		if isChestTarget(obj) then
			local parentModel = chestModelOf(obj)
			if parentModel and not hasLockIcon(parentModel) and not frag.hasIcon(parentModel) then
				local prompt = getChestPrompt(parentModel)
				if prompt and prompt.Enabled then
					local pos = obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
					local d = (pos - origin).Magnitude
					if d <= range and (not bestDist or d < bestDist) then
						bestDist = d
						best = obj
					end
				end
			end
		end
	end
	return best
end

local function normName(nm)
	return (string.gsub(string.lower(nm), "[%s_%-%./%(%)]", ""))
end

local function teleportToChest(chestNode)
	if teleporting then return end
	local char = LP.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	if chestNode == lastUsedChestId then return end
	local cd = failCooldown[chestNode]
	if cd and os.clock() < cd then return end

	local model = chestModelOf(chestNode)
	if model and (hasLockIcon(model) or frag.hasIcon(model)) then
		skippedChests[chestNode] = true
		return
	end
	local prompt = getChestPrompt(model)
	local anchor = prompt and prompt.Parent
	if not (anchor and anchor:IsA("BasePart")) then
		anchor = chestNode:IsA("BasePart") and chestNode or nil
	end

	saveOriginCFrame = hrp.CFrame
	chestBusy = true
	moveActive = false
	teleporting = true
	currentChest = chestNode

	lastTeleportAt = os.clock()
	local basePos = anchor and anchor.Position or chestNode:GetPivot().Position
	local downOff = 6.6666
	if prompt then
		local md0 = prompt.MaxActivationDistance or 10
		if md0 + 2 < downOff then
			downOff = math.max(0.78, md0 - 0.78)
		end
	end
	recordFrag(chestNode, basePos)

	pcall(function()
		hrp.CFrame = CFrame.new(Vector3.new(basePos.X, math.max(basePos.Y - downOff, -7.891), basePos.Z))
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end)

	task.wait(CHEST_WAIT_AFTER_TELEPORT)
	local livePrompt = getChestPrompt(chestModelOf(chestNode))
	if livePrompt and not livePrompt.Enabled then
		skippedChests[chestNode] = true
		lastUsedChestId = chestNode
		teleporting = false
		currentChest = nil
		chestBusy = false
		if saveOriginCFrame then
			pcall(function()
				hrp.CFrame = saveOriginCFrame
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
		end
		return
	end
	if livePrompt then
		prompt = livePrompt
		local p2 = livePrompt.Parent
		if p2 and p2:IsA("BasePart") then
			basePos = p2.Position
		end
	end
	local t0 = os.clock()
	while os.clock() - t0 < CHEST_RESULT_MAX do
		if isChestOpened(chestNode) then break end
		if os.clock() < lobbyLockUntil then break end
		local rv = nil
		pcall(function()
			for _, o in ipairs(workspace:GetDescendants()) do
				if rv == nil and o.Name == "RelicVisual" then
					local okR, rp = pcall(function()
						return o:IsA("BasePart") and o.Position or o:GetPivot().Position
					end)
					if okR and rp and (rp - basePos).Magnitude < 278 then
						rv = o
					end
				end
			end
		end)
		if rv then
			if os.clock() >= lobbyLockUntil then
				statusText.Text = "检测到碎片，正在传送"
			end
			for kk = 1, 8 do
				local okR2, rp2 = pcall(function()
					return rv:IsA("BasePart") and rv.Position or rv:GetPivot().Position
				end)
				if okR2 and rp2 then
					pcall(function()
						hrp.CFrame = CFrame.new(Vector3.new(rp2.X + 0.78, rp2.Y + 1.78, rp2.Z))
						hrp.AssemblyLinearVelocity = Vector3.zero
						hrp.AssemblyAngularVelocity = Vector3.zero
					end)
				end
				task.wait(0.078)
				if rv.Parent == nil then break end
			end
			pcall(function()
				hrp.CFrame = CFrame.new(Vector3.new(basePos.X, math.max(basePos.Y - downOff, -7.891), basePos.Z))
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
		end
		local live = getChestPrompt(chestModelOf(chestNode))
		if not live or not live.Enabled then break end
		pcall(function()
			fireproximityprompt(live)
		end)
		if isChestOpened(chestNode) then break end
		task.wait(CHEST_RESULT_GAP)
	end

	local opened = isChestOpened(chestNode)
	if not opened then
		if os.clock() >= lobbyLockUntil then
			statusText.Text = "宝箱互动失败，正在重试..."
		end
		local tries = 0
		while not opened and tries < 78 do
			tries = tries + 1
			if os.clock() < lobbyLockUntil then break end
			local live = getChestPrompt(chestModelOf(chestNode))
			if not live then break end
			pcall(function()
				fireproximityprompt(live)
			end)
			task.wait(0.38)
			opened = isChestOpened(chestNode)
		end
	end
	if opened then
		lastUsedChestId = chestNode
		skippedChests[chestNode] = true
	else
		failCooldown[chestNode] = os.clock() + 7
	end

	if saveOriginCFrame then
		pcall(function()
			local sp = saveOriginCFrame.Position
			hrp.CFrame = CFrame.new(Vector3.new(sp.X, FIX_START_Y, sp.Z))
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end)
	end

	teleporting = false
	currentChest = nil
	chestBusy = false

	if opened and not frag.sending then
		local nxt = findAnyChestGlobal()
		if nxt then
			task.spawn(function()
				teleportToChest(nxt)
			end)
		end
	end
end

local digSaved = {}

local function belongsToChest(p)
	local cur = p.Parent
	while cur and cur ~= workspace do
		if cur.Name == "CommonChest" or cur:FindFirstChild("CommonChest") then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function findDigPrompt(origin, dir)
	local best = nil
	local bestD = math.huge
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("ProximityPrompt") and obj.Enabled and not digSaved[obj] then
			if obj.ObjectText == "Dig Spot" and obj.ActionText == "Dig" then
				local parent = obj.Parent
				local ok, pos = pcall(function()
					return parent:IsA("BasePart") and parent.Position or parent:GetPivot().Position
				end)
				if ok and pos then
					local rel = pos - origin
					local d = Vector3.new(rel.X, 0, rel.Z).Magnitude
					if d <= DIG_RANGE and rel:Dot(dir) > -1 and d < bestD then
						bestD = d
						best = obj
					end
				end
			end
		end
	end
	return best
end

local function teleportToDig(prompt)
	local char = LP.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local anchor = prompt.Parent
	if not anchor then return end
	local okPos, basePos = pcall(function()
		return anchor:IsA("BasePart") and anchor.Position or anchor:GetPivot().Position
	end)
	if not okPos or not basePos then return end

	saveOriginCFrame = hrp.CFrame
	chestBusy = true
	moveActive = false
	teleporting = true
	statusText.Text = "已找到埋藏点并挖掘"

	local fixedPos = Vector3.new(basePos.X, FIX_START_Y, basePos.Z)
	pcall(function()
		hrp.CFrame = CFrame.new(fixedPos)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end)

	if DIG_WAIT > 0 then
		task.wait(DIG_WAIT)
	end
	local t0 = os.clock()
	while os.clock() - t0 < DIG_STAY do
		if os.clock() < lobbyLockUntil then break end
		if not prompt.Parent or not prompt.Enabled then
			break
		end
		pcall(function()
			fireproximityprompt(prompt)
		end)
		task.wait(DIG_TRY_GAP)
	end

	digSaved[prompt] = true
	if saveOriginCFrame then
		pcall(function()
			local sp = saveOriginCFrame.Position
			hrp.CFrame = CFrame.new(Vector3.new(sp.X, FIX_START_Y, sp.Z))
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	teleporting = false
	chestBusy = false
	statusText.Text = "寻找地下城和未锁定宝箱中..."
end

local function new(cls, props)
	local o = Instance.new(cls)
	for k, v in next, props do o[k] = v end
	return o
end

local function round(o, r)
	local uc = Instance.new("UICorner")
	uc.CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0)
	uc.Parent = o
	return o
end

local function stroke(o, thick, trans)
	local s = Instance.new("UIStroke")
	s.Thickness = thick
	s.Transparency = trans
	s.Color = Color3.new(1, 1, 1)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return o
end

-- ===== 作者弹窗（脚本作者 UID / 头像）=====
local author = (function()
	local hui = nil
	pcall(function()
		hui = gethui and gethui()
	end)
local CoreGui = nil
	pcall(function()
		CoreGui = game:GetService("CoreGui")
	end)
	local container = hui or CoreGui or LP:WaitForChild("PlayerGui")

	local FB = Enum.Font.GothamBold
	local FM = Enum.Font.GothamMedium
	local aC = {
		panel = Color3.fromRGB(18, 20, 26),
		text = Color3.fromRGB(245, 247, 252),
		sub = Color3.fromRGB(176, 184, 200),
		white = Color3.new(1, 1, 1),
	}

	local function aStroke(o, color, thickness, alpha)
		new("UIStroke", {
			Color = color or aC.white,
			Thickness = thickness or 1,
			Transparency = alpha or 0.8,
			Parent = o,
		})
		return o
	end

	local function label(props)
		props.BackgroundTransparency = 1
		return new("TextLabel", props)
	end

	local AVATAR_URL = "https://cdn.jsdelivr.net/gh/30124OAO/yi@main/IMG_20261129_030032.jpg"
	local AVATAR_URL_ALT = "https://raw.githubusercontent.com/30124OAO/yi/main/IMG_20261129_030032.jpg"
	local AVATAR_PATH = "AuthorPopupAvatar_v2.jpg"

	local function fetchUrl(url)
		local body = nil
		pcall(function()
			if type(game.HttpGet) == "function" then
				local ok, res = pcall(game.HttpGet, game, url)
				if ok and type(res) == "string" then
					body = res
				else
					local ok2, res2 = pcall(function()
						return game:HttpGet(url, true)
					end)
					if ok2 and type(res2) == "string" then
						body = res2
					end
				end
			end
		end)
		if not body and type(request) == "function" then
			pcall(function()
				local r = request({ Url = url, Method = "GET" })
				if r and type(r.Body) == "string" then
					body = r.Body
				end
			end)
		end
		if not body and type(http_request) == "function" then
			pcall(function()
				local r = http_request({ Url = url, Method = "GET" })
				if r and type(r.Body) == "string" then
					body = r.Body
				end
			end)
		end
		return body
	end

	local function isImageData(body)
		return type(body) == "string" and #body > 100 and string.sub(body, 1, 1) ~= "<"
	end

	local function downloadAvatar()
		pcall(function()
			if type(isfile) == "function" and isfile(AVATAR_PATH) then
				return
			end
			local body = fetchUrl(AVATAR_URL)
			if not isImageData(body) then
				body = fetchUrl(AVATAR_URL_ALT)
			end
			if isImageData(body) and type(writefile) == "function" then
				writefile(AVATAR_PATH, body)
			end
		end)
	end

	local function getAvatarAsset()
		local asset = nil
		pcall(function()
			local fn = (type(getcustomasset) == "function" and getcustomasset) or (type(getsynasset) == "function" and getsynasset)
			if fn and type(isfile) == "function" and isfile(AVATAR_PATH) then
				asset = fn(AVATAR_PATH)
			end
		end)
		return asset
	end

	local gui = new("ScreenGui", {
		Name = "AuthorPopGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 1500,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = container,
	})
	pcall(function()
		if syn and syn.protect_gui then
			syn.protect_gui(gui)
		end
	end)

	local dropTip

	local function showDropTip(txt, dur)
		pcall(function()
			if type(dropTip) == "table" and dropTip.Parent then
				dropTip:Destroy()
			end
		end)
		local tip = nil
		pcall(function()
			tip = new("TextLabel", {
				Name = "DropTip",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 60),
				Size = UDim2.new(0, 300, 0, 34),
				BackgroundColor3 = Color3.fromRGB(20, 22, 28),
				BackgroundTransparency = 0.12,
				BorderSizePixel = 0,
				Text = tostring(txt),
				TextColor3 = aC.white,
				TextSize = 12,
				Font = FM,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 900,
				Parent = gui,
			})
			round(tip, 6)
			dropTip = tip
			task.delay(dur or 4, function()
				pcall(function()
					if tip.Parent then
						tip:Destroy()
					end
				end)
			end)
		end)
	end

	local authorShown = false
	local authorPopup = nil
	local authorCache = nil

	local function collectFade(root)
		local items = {}
		for _, d in ipairs(root:GetDescendants()) do
			local props = {}
			pcall(function()
				if d:IsA("GuiObject") then
					props.BackgroundTransparency = d.BackgroundTransparency
				end
				if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
					props.TextTransparency = d.TextTransparency
				end
				if d:IsA("ImageLabel") or d:IsA("ImageButton") then
					props.ImageTransparency = d.ImageTransparency
				end
			end)
			pcall(function()
				if d:IsA("UIStroke") then
					props.Transparency = d.Transparency
				end
			end)
			if next(props) then
				items[#items + 1] = { obj = d, base = props }
			end
		end
		return items
	end

	local function applyFade(items, alpha)
		for _, it in ipairs(items) do
			for prop, base in pairs(it.base) do
				pcall(function()
					it.obj[prop] = base + (1 - base) * alpha
				end)
			end
		end
	end

	local function buildAuthorPopup()
		local root = new("Frame", {
			Name = "AuthorPop",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = false,
			Visible = true,
			ZIndex = 400,
			Parent = gui,
		})
		local dim = new("Frame", {
			Name = "Dim",
			Size = UDim2.new(1, 160, 1, 160),
			Position = UDim2.new(0, -80, 0, -80),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ClipsDescendants = false,
			ZIndex = 400,
			Parent = root,
		})
		local box = new("Frame", {
			Name = "Box",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(330, 330),
			BackgroundColor3 = aC.panel,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			ZIndex = 401,
			Parent = root,
		})
		round(box, 14)
		aStroke(box, aC.white, 1, 0.7)
		local card = new("TextButton", {
			Name = "CopyCard",
			Position = UDim2.new(0, 14, 0, 16),
			Size = UDim2.new(1, -28, 0, 62),
			BackgroundColor3 = Color3.fromRGB(42, 48, 62),
			Text = "脚本作者哔哩哔哩UID:647396778",
	TextTransparency = 0.52,
			TextColor3 = aC.white,
			TextSize = 15,
			Font = FB,
			TextWrapped = true,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 402,
			Parent = box,
		})
		round(card, 10)
		aStroke(card, aC.white, 1, 0.82)
		label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 84),
			Size = UDim2.new(1, -28, 0, 16),
			Text = "点击复制",
			TextColor3 = aC.sub,
			TextSize = 12,
			Font = FM,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 402,
			Parent = box,
		})
		local avatarImg = new("ImageLabel", {
			Name = "Avatar",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 108),
			Size = UDim2.fromOffset(100, 122),
			BackgroundTransparency = 1,
			Image = "",
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 402,
			Parent = box,
		})
		round(avatarImg, 12)
		aStroke(avatarImg, aC.white, 1, 0.82)
		task.spawn(function()
			pcall(function()
				avatarImg.Image = AVATAR_URL
			end)
			local loaded = false
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync({ AVATAR_URL }, function(_, status)
					if status == Enum.AssetFetchStatus.Success then
						loaded = true
					end
				end)
			end)
			if loaded then
				return
			end
			local asset = getAvatarAsset()
			if not asset then
				downloadAvatar()
				asset = getAvatarAsset()
			end
			if asset and avatarImg.Parent then
				avatarImg.Image = asset
			end
		end)
		local countLbl = label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 244),
			Size = UDim2.new(1, -28, 0, 16),
			Text = "2.78秒后自动退出",
			TextColor3 = aC.sub,
			TextSize = 12,
			Font = FM,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 402,
			Parent = box,
		})
		local closeX = new("TextButton", {
			Name = "AuthorClose",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 4),
			Size = UDim2.fromOffset(34, 34),
			BackgroundTransparency = 1,
			Text = "×",
	TextTransparency = 0.52,
			TextColor3 = aC.text,
			TextSize = 22,
			Font = FB,
			AutoButtonColor = false,
			ZIndex = 403,
			Parent = box,
		})
		local function closeAuthor()
			pcall(function()
				root:Destroy()
			end)
			authorPopup = nil
			authorCache = nil
		end
		closeX.Activated:Connect(closeAuthor)
		local function copyUid()
			local done = false
			pcall(function()
				if type(setclipboard) == "function" then
					setclipboard("UID:647396778")
					done = true
				elseif syn and type(syn.setclipboard) == "function" then
					syn.setclipboard("UID:647396778")
					done = true
				end
			end)
			if done then
				showDropTip("已复制：UID:647396778", 2)
			else
				showDropTip("复制失败，请手动记录 UID:647396778", 3)
			end
		end
		card.Activated:Connect(copyUid)
		local cache = { root = root, count = countLbl, fade = collectFade(root) }
		applyFade(cache.fade, 1)
		return cache
	end

	local function prewarmAuthorPopup()
		if authorCache or authorShown then
			return
		end
		task.spawn(downloadAvatar)
		pcall(function()
			authorCache = buildAuthorPopup()
		end)
	end

	local function showAuthorPopup()
		if authorShown or authorPopup then
			return
		end
		if not authorCache then
			prewarmAuthorPopup()
		end
		local cache = authorCache
		if not cache then
			return
		end
		authorPopup = cache.root
		authorShown = true
		pcall(function()
			cache.root.Visible = true
		end)
		task.spawn(function()
			for i = 1, 38 do
				task.wait(0.01)
				if authorPopup ~= cache.root then
					return
				end
				pcall(applyFade, cache.fade, 1 - i / 38)
			end
		end)
		task.spawn(function()
			if authorPopup ~= cache.root then
				return
			end
			local n = 278
			while n > 0 do
				task.wait(0.01)
				if authorPopup ~= cache.root then
					return
				end
				n = n - 1
				pcall(function()
					cache.count.Text = string.format("%.2f秒后自动退出", n / 100)
				end)
			end
			for i = 1, 38 do
				task.wait(0.01)
				if authorPopup ~= cache.root then
					return
				end
				pcall(applyFade, cache.fade, i / 38)
			end
			if authorPopup == cache.root then
				pcall(function()
					cache.root:Destroy()
				end)
				authorPopup = nil
				authorCache = nil
			end
		end)
	end

	return {
		download = downloadAvatar,
		show = showAuthorPopup,
	}
end)()

-- ===== 资源自检 / 自动下载（只下图片资源，不含源码）=====
local RES_ZIP = "https://raw.githubusercontent.com/30124OAO/yi/main/%E5%BD%B1%E5%BE%AA%E7%8E%AF%E6%92%AD%E6%94%BE.zip"
local RES_MARKS = {
	"影循环播放/帧图/1/f_001.jpg",
	"影循环播放/帧图/f_001.jpg",
	"影循环播放/f_001.jpg",
}

local function resReady()
	for _, p in ipairs(RES_MARKS) do
		local ok, has = pcall(isfile, p)
		if ok and has then
			return true
		end
	end
	return false
end

local bootHolder = nil
local bootLabel = nil

pcall(function()
	local bh = gethui and gethui()
	local bc = game:GetService("CoreGui")
	local bg = Instance.new("ScreenGui")
	bg.Name = "ResBoot"
	bg.ResetOnSpawn = false
	bg.IgnoreGuiInset = true
	bg.DisplayOrder = 2000
	bg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	for _, target in ipairs({ bh, bc, LP:FindFirstChild("PlayerGui") or LP:WaitForChild("PlayerGui") }) do
		if target and bg.Parent == nil then
			pcall(function()
				bg.Parent = target
			end)
		end
	end
	if bg.Parent == nil then
		return
	end
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromOffset(320, 92)
	box.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	box.BackgroundTransparency = 0.12
	box.BorderSizePixel = 0
	box.Parent = bg
	local uc = Instance.new("UICorner")
	uc.CornerRadius = UDim.new(0, 14)
	uc.Parent = box
	local st = Instance.new("UIStroke")
	st.Color = Color3.new(1, 1, 1)
	st.Thickness = 1
	st.Transparency = 0.6
	st.Parent = box
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = "正在检查资源…"
	lbl.TextTransparency = 0.52
	lbl.TextColor3 = Color3.fromRGB(245, 247, 252)
	lbl.TextSize = 20
	lbl.Font = Enum.Font.GothamBold
	lbl.Parent = box
	bootHolder = bg
	bootLabel = lbl
end)

local function bootSet(text)
	if bootLabel then
		bootLabel.Text = text
	end
end

local function httpGet(url, headers)
	local fetch = (syn and syn.request) or http_request or request
	if not fetch then
		return nil
	end
	local ok, res = pcall(fetch, { Url = url, Method = "GET", Headers = headers })
	if not ok or type(res) ~= "table" then
		return nil
	end
	return {
		code = res.StatusCode or res.status or 200,
		body = res.Body or res.body,
		headers = res.Headers or res.headers,
	}
end

local function headerOf(h, key)
	if type(h) ~= "table" then
		return nil
	end
	local want = string.lower(key)
	for k, v in next, h do
		if type(k) == "string" and string.lower(k) == want then
			return v
		end
	end
	return nil
end

local function ensureFolder(dir)
	local cur = ""
	for seg in string.gmatch(dir, "[^/]+") do
		cur = (cur == "") and seg or (cur .. "/" .. seg)
		pcall(makefolder, cur)
	end
end

local function extractStored(data, onEntry)
	local pos, n = 1, #data
	local sig = "PK\x03\x04"
	local entries = 0
	while pos + 29 <= n and string.sub(data, pos, pos + 3) == sig do
		local b = { string.byte(data, pos, pos + 29) }
		local method = b[9] + b[10] * 256
		local comp = b[19] + b[20] * 256 + b[21] * 65536 + b[22] * 16777216
		local nameLen = b[27] + b[28] * 256
		local extraLen = b[29] + b[30] * 256
		local name = string.sub(data, pos + 30, pos + 30 + nameLen - 1)
		local dstart = pos + 30 + nameLen + extraLen
		if method ~= 0 then
			return nil, "unsupported"
		end
		if string.sub(name, -1) ~= "/" then
			entries = entries + 1
			onEntry(name, string.sub(data, dstart, dstart + comp - 1), (dstart + comp) / n)
		end
		pos = dstart + comp
	end
	return entries
end

local function bootResources()
	if author then
		pcall(function()
			task.spawn(author.download)
		end)
	end
	if resReady() then
		bootSet("资源已下载，正在启动脚本")
		task.wait(1.2)
		return true
	end
	if type(writefile) ~= "function" or type(makefolder) ~= "function" then
		bootSet("缺少文件写入权限，请手动下载资源")
		task.wait(2)
		return false
	end

	local CHUNK = 1048576
	local first = httpGet(RES_ZIP, { Range = "bytes=0-" .. tostring(CHUNK - 1) })
	if not first or type(first.body) ~= "string" or #first.body == 0 then
		bootSet("资源下载失败，请手动下载资源包")
		task.wait(2.5)
		return false
	end

	local total = nil
	local cr = headerOf(first.headers, "content-range")
	if type(cr) == "string" then
		total = tonumber(string.match(cr, "/(%d+)"))
	end

	local acc = first.body
	local got = #acc
	if total and total > got then
		bootSet("正在下载脚本资源 " .. string.format("%.2f", got / total * 85) .. "%")
		task.wait()
		while got < total do
			local s = got
			local e = math.min(total - 1, got + CHUNK - 1)
			local r = httpGet(RES_ZIP, { Range = "bytes=" .. tostring(s) .. "-" .. tostring(e) })
			if not r or type(r.body) ~= "string" or #r.body == 0 then
				break
			end
			if #r.body ~= (e - s + 1) then
				break
			end
			acc = acc .. r.body
			got = #acc
			bootSet("正在下载脚本资源 " .. string.format("%.2f", math.min(got / total, 1) * 85) .. "%")
			task.wait()
		end
	else
		total = total or got
		bootSet("正在下载脚本资源 85.00%")
		task.wait()
	end

	if got ~= total or total < 1000 then
		bootSet("资源下载失败，请手动下载资源包")
		task.wait(2.5)
		return false
	end

	local n, err = extractStored(acc, function(name, payload, frac)
		local dir = string.match(name, "^(.*)/[^/]*$")
		if dir then
			ensureFolder(dir)
		end
		pcall(writefile, name, payload)
		bootSet("正在下载脚本资源 " .. string.format("%.2f", 85 + frac * 15) .. "%")
	end)
	acc = nil

	if not n or not resReady() then
		bootSet("资源解包失败，请手动下载资源包")
		task.wait(2.5)
		return false
	end

	bootSet("资源已下载，正在启动脚本")
	task.wait(1.2)
	return true
end

pcall(bootResources)
pcall(function()
	author.show()
end)
if bootHolder then
	pcall(function()
		bootHolder:Destroy()
	end)
end

local ui = (function()
local hui = nil
pcall(function()
	hui = gethui and gethui()
end)

local CoreGui = nil
pcall(function()
	CoreGui = game:GetService("CoreGui")
end)

local gui = new("ScreenGui", {
	Name = "DrillAndChestAuto",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local parentOk = false
for _, target in ipairs({ hui, CoreGui, LP:FindFirstChild("PlayerGui") or LP:WaitForChild("PlayerGui") }) do
	if target and not parentOk then
		parentOk = pcall(function()
			gui.Parent = target
		end)
	end
end

if gui.Parent == nil then
	return nil
end

pcall(function()
	if syn and syn.protect_gui then
		syn.protect_gui(gui)
	end
end)

-- 帧图分批：每批不超过 4.91MB
local GROUPS = { { 1, 111 }, { 112, 222 }, { 223, 332 }, { 333, 361 } }
local groupMode = false

local CORN = 40
local CORN_S = 12
local BASE_W = 280
local BASE_H = 176
local RATIO = BASE_H / BASE_W
-- 初始显示宽度（基准 280 的 82%，即缩小 18%），布局仍以 BASE_W 为设计基准
local INIT_W = 230
local MIN_W = 164
local MAX_W = 520
local GRIP_ROT = 20

local FB = Enum.Font.GothamBold
local FM = Enum.Font.GothamMedium

local C = {
	bg = Color3.fromRGB(20, 22, 28),
	text = Color3.fromRGB(245, 247, 252),
	sub = Color3.fromRGB(176, 184, 200),
	good = Color3.fromRGB(52, 211, 153),
	bad = Color3.fromRGB(240, 86, 92),
	white = Color3.new(1, 1, 1),
}

local frame = new("Frame", {
	Position = UDim2.new(0, 12, 0, 12),
	Size = UDim2.new(0, INIT_W, 0, math.floor(INIT_W * RATIO)),
	BackgroundColor3 = C.bg,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	ClipsDescendants = false,
	ZIndex = 10,
	Parent = gui,
})
round(frame, CORN)
stroke(frame, 1, 0.7)

-- ===== 影循环播放显示区（嵌进面板，无按钮无文字）=====
local view = new("Frame", {
	Name = "FrameView",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 11,
	Parent = frame,
})
round(view, CORN)

local topBar = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 4),
	Size = UDim2.new(0.18, 0, 0, 6),
	BackgroundColor3 = C.white,
	BackgroundTransparency = 0.38,
	ZIndex = 14,
	Parent = frame,
})
round(topBar, 3)

local dragBar = new("TextButton", {
	Position = UDim2.new(0, 0, 0, 0),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	TextTransparency = 1,
	ZIndex = 12,
	Parent = frame,
})

local sticker = new("ImageLabel", {
	Name = "Sticker",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(84, 47),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = "",
	ImageTransparency = 0.38,
	ScaleType = Enum.ScaleType.Fit,
	Visible = false,
	ZIndex = 15,
	Parent = frame,
})

local closeBtn = new("TextButton", {
	Position = UDim2.new(1, -28, 0, 4),
	Size = UDim2.new(0, 24, 0, 24),
	BackgroundColor3 = C.bad,
	BackgroundTransparency = 1,
	Text = "×",
	TextTransparency = 0.52,
	TextColor3 = C.white,
	TextSize = 16,
	Font = FB,
	AutoButtonColor = false,
	ZIndex = 13,
	Parent = frame,
})
round(closeBtn, CORN_S)

local resizeHandle = new("TextButton", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 11, 1, 11),
	Size = UDim2.fromOffset(46, 46),
	BackgroundTransparency = 1,
	Text = "",
	TextTransparency = 1,
	AutoButtonColor = false,
	ZIndex = 16,
	Parent = frame,
})
round(resizeHandle, 14)

local gripText = new("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "丿",
	TextColor3 = C.white,
	TextTransparency = 0.52,
	TextSize = 22,
	Font = FB,
	Rotation = GRIP_ROT,
	ZIndex = 17,
	Parent = resizeHandle,
})

statusText = new("TextLabel", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -108),
	Size = UDim2.new(0, 260, 0, 16),
	BackgroundTransparency = 1,
	Text = "已关闭",
	TextColor3 = C.sub,
	TextTransparency = 0,
	TextSize = 12,
	Font = FM,
	ZIndex = 11,
	Parent = frame,
})

-- ===== 速度滑块 =====
local speedTrack = new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -18),
	Size = UDim2.new(0.58, 0, 0, 12),
	BackgroundColor3 = Color3.fromRGB(34, 37, 46),
	BackgroundTransparency = 0.58,
	BorderSizePixel = 0,
	Active = true,
	Selectable = true,
	ZIndex = 11,
	Parent = frame,
})
round(speedTrack, 6)
stroke(speedTrack, 1, 0.35)
local speedFill = new("Frame", {
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(200, 150, 255),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 12,
	Parent = speedTrack,
})
round(speedFill, 6)
local speedKnob = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 0, 0.5, 0),
	Size = UDim2.fromOffset(16, 16),
	BackgroundColor3 = Color3.fromRGB(245, 247, 252),
	BorderSizePixel = 0,
	ZIndex = 13,
	Parent = speedTrack,
})
round(speedKnob, 8)
stroke(speedKnob, 1, 0.7)
local speedText = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -20, 1, -24),
	Size = UDim2.new(0, 60, 0, 12),
	BackgroundTransparency = 1,
	Text = "速度 x1.50",
	TextColor3 = C.sub,
	TextSize = 11,
	Font = FM,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 11,
	Parent = frame,
})
frag.speedTrack = speedTrack
frag.speedText = speedText
frag.speedMul = cfg.speed or 1.5
local speedDragging = false
local speedInput = nil
local function applySpeed(v)
	v = math.clamp(v, 1, 3)
	v = math.floor(v * 100 + 0.5) / 100
	frag.speedMul = v
	cfg.speed = v
	local frac = (v - 1) / 2
	speedFill.Size = UDim2.new(frac, 0, 1, 0)
	local kk = frag.uiScale or 1
	speedKnob.Position = UDim2.new(frac, (8 - frac * 16) * kk, 0.5, 0)
	speedKnob.Size = UDim2.fromOffset(math.max(8, math.floor(16 * kk)), math.max(8, math.floor(16 * kk)))
	speedText.Text = string.format("速度 x%.2f", v)
end
frag.setSpeed = applySpeed
local function setSpeedFromPx(px)
	local ax = speedTrack.AbsolutePosition.X
	local w = speedTrack.AbsoluteSize.X
	if w <= 2 then
		return
	end
	applySpeed(1 + math.clamp((px - ax) / w, 0, 1) * 2)
end
applySpeed(cfg.speed or 1.5)
speedTrack.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
		speedDragging = true
		speedInput = inp
		setSpeedFromPx(inp.Position.X)
		inp.Changed:Connect(function(prop)
			if speedDragging and prop == "Position" then
				setSpeedFromPx(inp.Position.X)
			end
		end)
	end
end)
UserInputService.InputChanged:Connect(function(inp)
	if not speedDragging then
		return
	end
	if inp.UserInputType == Enum.UserInputType.MouseMovement then
		if not speedInput or speedInput.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
	elseif inp.UserInputType == Enum.UserInputType.Touch then
		if inp ~= speedInput then
			return
		end
	else
		return
	end
	setSpeedFromPx(inp.Position.X)
end)
UserInputService.InputEnded:Connect(function(inp)
	if not speedDragging then
		return
	end
	if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
		speedDragging = false
		speedInput = nil
		cfg.speed = frag.speedMul or 1.5
		cfgSave()
	end
end)

progressText = new("TextLabel", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 11, 1, -88),
	Size = UDim2.new(0, 260, 0, 16),
	BackgroundTransparency = 1,
	Text = "已前往0.0%路程",
	TextColor3 = C.sub,
	TextTransparency = 0,
	TextSize = 12,
	Font = FM,
	ZIndex = 11,
	Parent = frame,
})

local mainBtn = new("TextButton", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -64),
	Size = UDim2.new(0, 260, 0, 24),
	BackgroundColor3 = cfg.core and C.bad or C.good,
	BackgroundTransparency = 0.7891,
	Text = cfg.core and "刷核心:开" or "刷核心:关",
	TextColor3 = C.white,
	TextTransparency = 0.0666,
	TextSize = 14,
	Font = FB,
	AutoButtonColor = false,
	ZIndex = 11,
	Parent = frame,
})
round(mainBtn, CORN_S)
stroke(mainBtn, 1, 0.82)

local fragmentBtn = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -18),
	Size = UDim2.new(0, 148, 0, 24),
	BackgroundColor3 = cfg.frag and C.bad or C.good,
	BackgroundTransparency = 0.7891,
	Text = cfg.frag and "检查残余宝箱模式 开" or "检查残余宝箱模式 关",
	TextColor3 = C.white,
	TextTransparency = 0.0666,
	TextSize = 12,
	TextScaled = true,
	Font = FB,
	AutoButtonColor = false,
	ZIndex = 11,
	Parent = frame,
})
round(fragmentBtn, CORN_S)
stroke(fragmentBtn, 1, 0.82)

local fragMark = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -33, 1, -88),
	Size = UDim2.new(0, 84, 0, 16),
	BackgroundTransparency = 1,
	Text = "已标记0个宝箱",
	TextColor3 = C.sub,
	TextTransparency = 0,
	TextSize = 11,
	TextScaled = true,
	Font = FM,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 11,
	Parent = frame,
})

local fragLeft = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -33, 1, -88),
	Size = UDim2.new(0, 84, 0, 16),
	BackgroundTransparency = 1,
	Text = "剩余0个被标记宝箱",
	TextColor3 = C.sub,
	TextTransparency = 0,
	TextSize = 11,
	TextScaled = true,
	Font = FM,
	TextXAlignment = Enum.TextXAlignment.Right,
	Visible = false,
	ZIndex = 11,
	Parent = frame,
})

-- ===== 榜单云同步（GitHub 仓库当共享数据库） =====
frag.cloud = (function()
	local HS = game:GetService("HttpService")
	local CFG = {
		owner = "30124OAO",
		repo = "ceshi2",
		path = "rank.json",
		branch = "main",
		token = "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",
		sha = nil,
	}
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

	local function b64enc(s)
		if type(base64_encode) == "function" then
			local ok, r = pcall(base64_encode, s)
			if ok and type(r) == "string" and #r > 0 then
				return r
			end
		end
		local out, i, n = {}, 1, #s
		while i <= n do
			local a1 = string.byte(s, i)
			local a2 = string.byte(s, i + 1)
			local a3 = string.byte(s, i + 2)
			local c1 = math.floor(a1 / 4)
			local c2 = (a1 % 4) * 16 + (a2 and math.floor(a2 / 16) or 0)
			local c3
			if a2 then
				c3 = (a2 % 16) * 4 + (a3 and math.floor(a3 / 64) or 0)
			else
				c3 = 64
			end
			local c4 = a3 and (a3 % 64) or 64
			local function ch(v)
				if v == 64 then
					return "="
				end
				return string.sub(B64, v + 1, v + 1)
			end
			out[#out + 1] = ch(c1) .. ch(c2) .. ch(c3) .. ch(c4)
			i = i + 3
		end
		return table.concat(out)
	end

	local function b64dec(s)
		if type(base64_decode) == "function" then
			local ok, r = pcall(base64_decode, s)
			if ok and type(r) == "string" and #r > 0 then
				return r
			end
		end
		local map = {}
		for i = 1, 64 do
			map[string.sub(B64, i, i)] = i - 1
		end
		local out, buf, bits = {}, 0, 0
		for i = 1, #s do
			local c = string.sub(s, i, i)
			if c == "=" then
				break
			end
			local v = map[c]
			if v then
				buf = buf * 64 + v
				bits = bits + 6
				if bits >= 8 then
					bits = bits - 8
					local div = 2 ^ bits
					out[#out + 1] = string.char(math.floor(buf / div) % 256)
					buf = buf % div
				end
			end
		end
		return table.concat(out)
	end

	local function req(o)
		o.Headers = o.Headers or {}
		o.Headers["User-Agent"] = "drill-rank-sync"
		o.Headers["Accept"] = "application/vnd.github+json"
		if #CFG.token > 0 then
			o.Headers["Authorization"] = "Bearer " .. CFG.token
		end
		local fn
		pcall(function()
			fn = (syn and syn.request) or (http and http.request) or http_request or request
		end)
		if type(fn) ~= "function" then
			return nil
		end
		local ok, res = pcall(fn, o)
		if not ok or type(res) ~= "table" then
			return nil
		end
		return res, res.StatusCode or res.Status
	end

	local function apiUrl()
		return string.format("https://api.github.com/repos/%s/%s/contents/%s", CFG.owner, CFG.repo, CFG.path)
	end

	local function pullRaw()
		local url = string.format("https://raw.githubusercontent.com/%s/%s/%s/%s?t=%s", CFG.owner, CFG.repo, CFG.branch, CFG.path, tostring(os.time()))
		local res, code = req({ Url = url, Method = "GET" })
		if not res or code ~= 200 or type(res.Body) ~= "string" or #res.Body < 2 then
			return nil
		end
		local ok, body = pcall(HS.JSONDecode, HS, res.Body)
		if not ok or type(body) ~= "table" or type(body.users) ~= "table" then
			return nil
		end
		return body.users
	end

	local function pull()
		local res, code = req({
			Url = apiUrl() .. "?ref=" .. CFG.branch .. "&t=" .. tostring(os.time()),
			Method = "GET",
		})
		if not res or code ~= 200 or type(res.Body) ~= "string" then
			-- token 失效或被限流时改走 raw 直链（raw 不需要鉴权），榜单照样读得到
			return pullRaw()
		end
		local ok, data = pcall(HS.JSONDecode, HS, res.Body)
		if not ok or type(data) ~= "table" then
			return nil
		end
		CFG.sha = data.sha
		if type(data.content) ~= "string" then
			return {}
		end
		local dec = b64dec((string.gsub(data.content, "%s", "")))
		local ok2, body = pcall(HS.JSONDecode, HS, dec)
		if not ok2 or type(body) ~= "table" then
			return {}
		end
		if type(body.users) ~= "table" then
			return {}
		end
		return body.users
	end

	local function push(mine)
		for _ = 1, 3 do
			local users = pull()
			if users then
				for name, r in pairs(mine) do
					local old = users[name]
					if type(old) ~= "table" then
						users[name] = r
					else
						for _, k in ipairs({ "cores", "mythic", "legendary", "epic", "rare" }) do
							if (r[k] or 0) > (old[k] or 0) then
								old[k] = r[k]
							end
						end
						old.display = r.display or old.display
						old.user = r.user or old.user
					end
				end
				local payload = {
					message = "rank sync " .. os.date("%Y-%m-%d %H:%M"),
					content = b64enc(HS:JSONEncode({ users = users })),
					branch = CFG.branch,
				}
				if CFG.sha then
					payload.sha = CFG.sha
				end
				local res, code = req({
					Url = apiUrl(),
					Method = "PUT",
					Body = HS:JSONEncode(payload),
					Headers = { ["Content-Type"] = "application/json" },
				})
				if code == 200 or code == 201 then
					return users
				end
			end
			task.wait(1)
		end
		return nil
	end

	return {
		conf = CFG,
		pull = pull,
		push = push,
		enabled = function()
			return type(CFG.token) == "string" and #CFG.token > 10
		end,
	}
end)()

-- ===== 拾取统计 + 玩家历史排行榜 =====
frag.rank = (function()
	local records = {}
	local pool = setmetatable({}, { __mode = "k" })
	local render, opened, win, list, setOpen
	local myWrap, myRow, myText, fitScroll

	pcall(function()
		if type(delfile) == "function" and type(isfile) == "function" and isfile("DrillRankData.txt") then
			delfile("DrillRankData.txt")
		end
	end)
	local PAL = { cores = "c896ff", mythic = "ff5555", legendary = "ffd700", epic = "a35cff", rare = "4a9dff" }
	local pendingAt = 0
	local lastPushAt = 0
	local function recOf(pl)
		local n = tostring(pl.Name)
		local r = records[n]
		if not r then
			r = {
				user = n,
				display = tostring(pl.DisplayName or n),
				cores = 0,
				mythic = 0,
				legendary = 0,
				epic = 0,
				rare = 0,
			}
			records[n] = r
		end
		return r
	end

	local function sumOf(r)
		return r.cores + r.mythic + r.legendary + r.epic + r.rare
	end

	local function feed(lbl)
		local ok, txt = pcall(function()
			return lbl.Text
		end)
		if not ok or type(txt) ~= "string" or #txt == 0 then
			return
		end
		if not string.find(txt, "+", 1, true) then
			return
		end
		local base = pool[lbl]
		if base ~= nil and base ~= false and base == txt then
			return
		end
		if lbl:GetAttribute("PickSeen") == txt then
			return
		end
		lbl:SetAttribute("PickSeen", txt)
		local num = tonumber(string.match((string.gsub(txt, "[,，%s]", "")), "%+(%d+)"))
		if not num or num <= 0 then
			return
		end
		local low = string.lower(txt)
		local key
		if string.find(low, "cores", 1, true) then
			key = "cores"
		elseif string.find(low, "mythic", 1, true) then
			key = "mythic"
		elseif string.find(low, "legendary", 1, true) then
			key = "legendary"
		elseif string.find(low, "epic", 1, true) then
			key = "epic"
		elseif string.find(low, "rare", 1, true) then
			key = "rare"
		end
		if not key then
			return
		end
		local r = recOf(LP)
		r[key] = r[key] + num
		if key == "cores" then
			frag.coreGain = (frag.coreGain or 0) + num
		elseif key == "mythic" or key == "legendary" or key == "epic" or key == "rare" then
			frag.relic = frag.relic + num
			if key == "mythic" then
				frag.relicM = (frag.relicM or 0) + num
			elseif key == "legendary" then
				frag.relicL = (frag.relicL or 0) + num
			elseif key == "epic" then
				frag.relicE = (frag.relicE or 0) + num
			else
				frag.relicR = (frag.relicR or 0) + num
			end
		end
		pendingAt = os.clock()
		if opened and render then
			pcall(render)
		end
	end

	local function watch(o, fresh)
		if o:IsA("TextLabel") or o:IsA("TextButton") then
			if pool[o] == nil then
				if fresh then
					pool[o] = false
				else
					pool[o] = o.Text or ""
				end
			end
		end
	end

	local function hook(c)
		pcall(function()
			for _, d in ipairs(c:GetDescendants()) do
				watch(d, false)
			end
			c.DescendantAdded:Connect(function(d)
				watch(d, true)
			end)
		end)
	end

	local function build()
		if win then
			return
		end
		local sg = new("ScreenGui", {
			Name = "DrillRankGui",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 2000,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = gui,
		})
		local vp = Vector2.new(720, 1600)
		pcall(function()
			if workspace.CurrentCamera then
				vp = workspace.CurrentCamera.ViewportSize
			end
		end)
		local cardW = math.min(540, math.floor(vp.X * 0.92))
		local cardH = math.min(640, math.floor(vp.Y * 0.88))
		local card = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(cardW, cardH),
			BackgroundColor3 = C.bg,
			BackgroundTransparency = 0.06,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 30,
			Parent = sg,
		})
		round(card, 14)
		stroke(card, 1, 0.55)
		new("TextLabel", {
			Position = UDim2.fromOffset(14, 6),
			Size = UDim2.new(1, -60, 0, 32),
			BackgroundTransparency = 1,
			RichText = true,
			TextWrapped = true,
			Text = "玩家历史排行榜 <font size=\"11\" color=\"#b0b8c8\">（注意:此显示仅为使用脚本所增加的数量）</font>",
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextSize = 16,
			Font = FB,
			ZIndex = 31,
			Parent = card,
		})
		local close = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 8),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = C.bad,
			BackgroundTransparency = 0.55,
			Text = "×",
			TextColor3 = C.white,
			TextTransparency = 0.2,
			TextSize = 18,
			Font = FB,
			AutoButtonColor = false,
			ZIndex = 32,
			Parent = card,
		})
		round(close, 8)
		stroke(close, 1, 0.6)
		myWrap = new("Frame", {
			Position = UDim2.fromOffset(10, 44),
			Size = UDim2.new(1, -20, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ClipsDescendants = false,
			ZIndex = 31,
			Parent = card,
		})
		myRow = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(46, 42, 26),
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
			ZIndex = 31,
			Parent = myWrap,
		})
		round(myRow, 8)
		stroke(myRow, 1, 0.3)
		new("UIPadding", {
			PaddingTop = UDim.new(0, 2),
			PaddingBottom = UDim.new(0, 2),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
			Parent = myRow,
		})
		myText = new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			RichText = true,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextSize = 13,
			Font = FB,
			TextColor3 = C.text,
			Text = "（暂无记录）",
			ZIndex = 32,
			Parent = myRow,
		})
		local scroll = new("ScrollingFrame", {
			Position = UDim2.fromOffset(10, 120),
			Size = UDim2.new(1, -20, 1, -130),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 7,
			ScrollBarImageColor3 = C.sub,
			ScrollBarImageTransparency = 0.15,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ZIndex = 31,
			Parent = card,
		})
		new("UIListLayout", {
			Padding = UDim.new(0, 5),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = scroll,
		})
		win, list = card, scroll
		fitScroll = function()
			local h = 30
			pcall(function()
				h = myWrap.AbsoluteSize.Y
			end)
			local top = 44 + h + 8
			scroll.Position = UDim2.fromOffset(10, top)
			scroll.Size = UDim2.new(1, -20, 1, -(top + 10))
		end
		pcall(function()
			myWrap:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				if fitScroll then
					fitScroll()
				end
			end)
		end)
		frag.closeRank = function()
			card.Visible = false
			opened = false
			if frag.rankBtn then
				frag.rankBtn.Text = "显示玩家历史排行榜"
				frag.rankBtn.BackgroundColor3 = Color3.fromRGB(52, 92, 148)
			end
		end
		close.Activated:Connect(function()
			frag.closeRank()
		end)
	end

	render = function()
		if not list then
			return
		end
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		local here = {}
		pcall(function()
			for _, pl in ipairs(Players:GetPlayers()) do
				here[pl.Name] = true
			end
		end)
		local arr = {}
		for _, r in pairs(records) do
			table.insert(arr, { r = r, n = sumOf(r) })
		end
		table.sort(arr, function(a, b)
			if a.n == b.n then
				return tostring(a.r.user) < tostring(b.r.user)
			end
			return a.n > b.n
		end)
		local function line(r, i, noIdx)
			local tag = ""
			if r.user and r.user ~= LP.Name and here[r.user] then
				tag = "<font color=\"#8fd4ff\">（在本服）</font>"
			end
			local head = string.format("%d. ", i)
			if noIdx then
				head = ""
			end
			return head .. string.format(
				"%s（%s）%s:<font color=\"#%s\">核心:%d</font>、<font color=\"#%s\">神话碎片:%d</font>、<font color=\"#%s\">传奇碎片:%d</font>、<font color=\"#%s\">史诗碎片:%d</font>、<font color=\"#%s\">稀有碎片:%d</font>",
				r.display,
				r.user,
				tag,
				PAL.cores,
				r.cores,
				PAL.mythic,
				r.mythic,
				PAL.legendary,
				r.legendary,
				PAL.epic,
				r.epic,
				PAL.rare,
				r.rare
			)
		end
		local mine, myIdx = nil, 0
		for i, e in ipairs(arr) do
			if e.r.user == LP.Name then
				mine, myIdx = e.r, i
				break
			end
		end
		if myText then
			if mine then
				myText.Text = line(mine, myIdx, true)
			else
				myText.Text = "（暂无记录）跑图拾取核心或碎片后，这里会显示你自己。"
			end
		end
		if #arr == 0 then
			new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = C.sub,
				TextSize = 12,
				Font = FM,
				Text = "公共排行榜还没有其他人。跑图拾取核心或碎片后会自动同步到这里。",
				LayoutOrder = 1,
				ZIndex = 31,
				Parent = list,
			})
		end
		for i, e in ipairs(arr) do
			local r = e.r
			local row = new("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Color3.fromRGB(30, 33, 42),
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				LayoutOrder = i,
				ZIndex = 31,
				Parent = list,
			})
			round(row, 8)
			if r.user == LP.Name then
				row.BackgroundColor3 = Color3.fromRGB(46, 42, 26)
				stroke(row, 1, 0.4)
			end
			new("UIPadding", {
				PaddingTop = UDim.new(0, 6),
				PaddingBottom = UDim.new(0, 6),
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
				Parent = row,
			})
			new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				RichText = true,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextSize = 13,
				Font = FM,
				TextColor3 = C.text,
				Text = line(r, i),
				Parent = row,
			})
		end
		if fitScroll then
			fitScroll()
		end
	end

	local function applyCloud(all)
		if type(all) ~= "table" then
			return
		end
		local me = records[LP.Name]
		for k in pairs(records) do
			records[k] = nil
		end
		for k, v in pairs(all) do
			if type(v) == "table" then
				records[k] = v
			end
		end
		if me then
			local cur = records[LP.Name]
			if type(cur) ~= "table" then
				records[LP.Name] = me
			else
				for _, k in ipairs({ "cores", "mythic", "legendary", "epic", "rare" }) do
					if (me[k] or 0) > (cur[k] or 0) then
						cur[k] = me[k]
					end
				end
				cur.display = me.display or cur.display
				cur.user = me.user or cur.user
			end
		end
		if render then
			render()
		end
	end

	local refreshTask = nil
	local function keepScrollRender()
		local keep = nil
		pcall(function()
			if list then
				keep = list.CanvasPosition
			end
		end)
		if render then
			pcall(render)
		end
		pcall(function()
			if list and keep then
				list.CanvasPosition = keep
			end
		end)
	end

	setOpen = function(on)
		build()
		if frag.relayout then
			pcall(frag.relayout, frag.uiScale or 1)
		end
		opened = on and true or false
		if win then
			win.Visible = opened
		end
		if frag.rankBtn then
			frag.rankBtn.Text = opened and "隐藏玩家历史排行榜" or "显示玩家历史排行榜"
			frag.rankBtn.BackgroundColor3 = opened and Color3.fromRGB(120, 62, 48) or Color3.fromRGB(52, 92, 148)
		end
		if opened and render then
			keepScrollRender()
		end
		if refreshTask then
			pcall(function()
				task.cancel(refreshTask)
			end)
			refreshTask = nil
		end
		if opened then
			refreshTask = task.spawn(function()
				while opened and not dead do
					task.wait(0.78)
					if not opened or dead then break end
					keepScrollRender()
				end
				refreshTask = nil
			end)
		end
		if opened and frag.cloud and frag.cloud.enabled() then
			task.spawn(function()
				local all = frag.cloud.pull()
				if all and opened then
					applyCloud(all)
				end
			end)
		end
	end

	-- 底部按钮行：排行榜按钮 + 检查残余宝箱按钮
	local bottom = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 9, 1, -40),
		Size = UDim2.new(1, -18, 0, 24),
		BackgroundTransparency = 1,
		ClipsDescendants = false,
		ZIndex = 11,
		Parent = frame,
	})
	frag.bottomFrame = bottom
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = bottom,
	})
	local rankBtn = new("TextButton", {
		Size = UDim2.new(0.42, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(52, 92, 148),
		BackgroundTransparency = 0.35,
		Text = "显示玩家历史排行榜",
		TextColor3 = C.white,
		TextTransparency = 0.0666,
		TextScaled = true,
		Font = FB,
		AutoButtonColor = false,
		LayoutOrder = 1,
		ZIndex = 12,
		Parent = bottom,
	})
	round(rankBtn, CORN_S)
	stroke(rankBtn, 1, 0.82)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		Parent = rankBtn,
	})
	frag.rankBtn = rankBtn
	rankBtn.Activated:Connect(function()
		setOpen(not opened)
	end)

	fragmentBtn.Parent = bottom
	fragmentBtn.AnchorPoint = Vector2.new(0, 0)
	fragmentBtn.Position = UDim2.new(0, 0, 0, 0)
	fragmentBtn.Size = UDim2.new(0.55, 0, 1, 0)
	fragmentBtn.LayoutOrder = 2
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		Parent = fragmentBtn,
	})

	-- 标记文字挪到底部第二行右侧，给按钮腾位
	fragMark.Position = UDim2.new(1, -33, 1, -68)
	fragMark.Size = UDim2.new(0, 104, 0, 16)
	fragLeft.Position = UDim2.new(1, -33, 1, -68)
	fragLeft.Size = UDim2.new(0, 104, 0, 16)
	progressText.Size = UDim2.new(0, 150, 0, 16)

	-- 每 0.178 秒扫描界面文字
	task.spawn(function()
		while not dead do
			task.wait(0.178)
			for o in pairs(pool) do
				if o.Parent == nil then
					pool[o] = nil
				else
					pcall(feed, o)
				end
			end
		end
	end)

	-- 监听界面与场景里新出现的提示文字
	task.spawn(function()
		hook(LP.PlayerGui)
		pcall(function()
			workspace.DescendantAdded:Connect(function(d)
				if d:IsA("TextLabel") then
					watch(d, true)
				elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
					for _, k in ipairs(d:GetDescendants()) do
						watch(k, true)
					end
					d.DescendantAdded:Connect(function(k)
						if k:IsA("TextLabel") then
							watch(k, true)
						end
					end)
				end
			end)
		end)
	end)

	recOf(LP)

	task.spawn(function()
		while not dead do
			task.wait(0.25)
			if pendingAt > 0 and frag.cloud and frag.cloud.enabled() then
				local now = os.clock()
				if now - pendingAt >= 0.6 and now - lastPushAt >= 1.5 then
					pendingAt = 0
					lastPushAt = now
					local me = records[LP.Name]
					if me and sumOf(me) > 0 then
						local all = frag.cloud.push({ [LP.Name] = me })
						if all then
							applyCloud(all)
						end
					end
				end
			end
		end
	end)

	return {
		open = setOpen,
		render = render,
		records = records,
		applyCloud = applyCloud,
	}
end)()

task.spawn(function()
	while not dead do
		task.wait(0.2)
		local mt = string.format("已标记%d个宝箱", frag.count)
		if fragMark.Text ~= mt then
			fragMark.Text = mt
		end
		local leftN = #frag.cache - frag.sent
		if leftN < 0 then leftN = 0 end
		local lt = string.format("剩余%d个被标记宝箱", leftN)
		if fragLeft.Text ~= lt then
			fragLeft.Text = lt
		end
		local s2 = srvMode() == 2
		local mv = s2 and not frag.sending
		local lv = s2 and frag.sending
		if fragMark.Visible ~= mv then
			fragMark.Visible = mv
		end
		if fragLeft.Visible ~= lv then
			fragLeft.Visible = lv
		end
	end
end)

local function showEndStat(coreCnt, mCnt, lCnt, eCnt, rCnt)
	pcall(function()
		if frag.endStatGui then
			pcall(function()
				frag.endStatGui:Destroy()
			end)
			frag.endStatGui = nil
		end
		local sg = new("ScreenGui", {
			Name = "EndStatGui",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 2500,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = gui.Parent,
		})
		local card = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(316, 110),
			BackgroundColor3 = C.bg,
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = sg,
		})
		round(card, 12)
		stroke(card, 1, 0.55)
		new("TextLabel", {
			Size = UDim2.new(1, -20, 1, -16),
			Position = UDim2.fromOffset(10, 8),
			BackgroundTransparency = 1,
			RichText = true,
			Text = string.format("本次已获取 <font color=\"#c896ff\">%d</font> 个核心\n<font color=\"#ff5555\">神话 %d</font> · <font color=\"#ffd700\">传奇 %d</font> · <font color=\"#a35cff\">史诗 %d</font> · <font color=\"#4a9dff\">稀有 %d</font>", coreCnt, mCnt, lCnt, eCnt, rCnt),
			TextColor3 = C.text,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextSize = 14,
			Font = FM,
			ZIndex = 3,
			Parent = card,
		})
		frag.endStatGui = sg
	end)
end

local function showFragTip()
	local sg = nil
	pcall(function()
		sg = new("ScreenGui", {
			Name = "FragTipGui",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 1600,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = gui.Parent,
		})
	end)
	if not sg then return end
	local card = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(278, 186),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = sg,
	})
	stroke(card, 1, 0.45)
	new("TextLabel", {
		Size = UDim2.new(1, -20, 1, -60),
		Position = UDim2.fromOffset(10, 10),
		BackgroundTransparency = 1,
		Text = "功能说明:开启检查残余宝箱模式后，会自动保存稀有宝箱点位，到达终点后不会立即返回大厅，而是会前往每个点位检测是否有残余被遗漏掉的宝箱",
	TextTransparency = 0.52,
		TextColor3 = C.text,
		TextWrapped = true,
		TextSize = 14,
		Font = FM,
		ZIndex = 3,
		Parent = card,
	})
	local okBtn = new("TextButton", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10),
		Size = UDim2.new(0, 258, 0, 36),
		BackgroundColor3 = C.good,
		BackgroundTransparency = 0.35,
		Text = "好的，我明白了",
	TextTransparency = 0.52,
		TextColor3 = C.white,
		TextSize = 14,
		Font = FB,
		AutoButtonColor = false,
		ZIndex = 3,
		Parent = card,
	})
	round(okBtn, CORN_S)
	stroke(okBtn, 1, 0.7)
	okBtn.Activated:Connect(function()
		pcall(function()
			sg:Destroy()
		end)
	end)
end

local lastStatusText = ""
local endTextLock = false
local function setStatus(t)
	if endTextLock then return end
	if os.clock() < lobbyLockUntil then return end
	if statusText.Text ~= t then
		statusText.Text = t
	end
	lastStatusText = t
end

-- 同比例缩放：只改宽度，高度按 RATIO 跟随，子元素同比缩放
local function applyScale(w)
	w = math.floor(w)
	local k = w / BASE_W
	frag.uiScale = k
	frame.Size = UDim2.fromOffset(w, math.floor(w * RATIO))
	if frag.relayout then
		frag.relayout(k)
	end
end

-- 面板拖动状态
local dragState = nil
local dragChangeConn = nil
-- 缩放拖动状态
local resizeState = nil
local resizeInput = nil
local resizeChangeConn = nil
-- 松手后屏蔽 Activated 预设跳档
local suppressClickAt = -1

local function updateResize(px)
	if not resizeState or not px then
		return
	end
	local dx = px - resizeState.startX
	if math.abs(dx) > 2 then
		resizeState.moved = true
	end
	if resizeState.moved then
		applyScale(math.clamp(resizeState.startW + dx, MIN_W, MAX_W))
	end
end

local function stopResize()
	if resizeChangeConn then
		pcall(function()
			resizeChangeConn:Disconnect()
		end)
		resizeChangeConn = nil
	end
	if resizeState and resizeState.moved then
		suppressClickAt = os.clock()
	end
	resizeState = nil
	resizeInput = nil
	gripText.TextTransparency = 0.52
	UserInputService.MouseIconEnabled = true
end

-- 面板拖动：手指按在顶部把手
local function updateDrag(px, py)
	if not dragState or not px or not py then
		return
	end
	local dx = px - dragState.start.X
	local dy = py - dragState.start.Y
	if math.abs(dx) > 2 or math.abs(dy) > 2 then
		dragState.moved = true
	end
	if dragState.moved then
		frame.Position = UDim2.fromOffset(dragState.fx + dx, dragState.fy + dy)
	end
end

local function stopDrag()
	if dragChangeConn then
		pcall(function()
			dragChangeConn:Disconnect()
		end)
		dragChangeConn = nil
	end
	dragState = nil
	topBar.BackgroundTransparency = 0.38
	UserInputService.MouseIconEnabled = true
end

dragBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragState = {
			start = input.Position,
			fx = frame.Position.X.Offset,
			fy = frame.Position.Y.Offset,
			moved = false,
		}
		if dragChangeConn then
			pcall(function()
				dragChangeConn:Disconnect()
			end)
		end
		-- 拖动中顶部横条完全不透明
		topBar.BackgroundTransparency = 0
		-- 只用同一个 InputObject 的 Position 作为位移来源，起点与后续采样同源，不会首帧跳位
		dragChangeConn = input.Changed:Connect(function()
			if dragState then
				updateDrag(input.Position.X, input.Position.Y)
			end
		end)
	end
end)

-- 缩放拖动：直接监听丿按钮自身的 InputBegan（不判断 gpe，否则会被 GUI 吞掉）
resizeHandle.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		resizeState = {
			startX = input.Position.X,
			startW = frame.Size.X.Offset,
			moved = false,
		}
		resizeInput = input
		gripText.TextTransparency = 0
		UserInputService.MouseIconEnabled = false
		if resizeChangeConn then
			pcall(function()
				resizeChangeConn:Disconnect()
			end)
		end
		-- Touch 的 InputObject 位置变化走 Changed 事件，这个在手机上最可靠
		resizeChangeConn = input.Changed:Connect(function()
			if resizeState then
				updateResize(input.Position.X)
			end
		end)
		updateResize(input.Position.X)
	end
end)

-- 兜底：每帧读真实指针/手指位置，保证缩放拖动过程实时变化
RunService.RenderStepped:Connect(function()
	if not resizeState then
		return
	end
local ok, p = pcall(function()
		return UserInputService:GetMouseLocation()
	end)
	if ok and p then
		updateResize(p.X)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		if dragState then
			stopDrag()
		end
		if resizeState then
			stopResize()
		end
	end
end)

-- 只有单击丿（没拖动）才跳预设档位，拖动过就屏蔽
local SIZES = { 200, 260, 340, 440, 520 }

resizeHandle.Activated:Connect(function()
	if os.clock() - suppressClickAt < 0.3 then
		return
	end
	local curW = frame.Size.X.Offset
	for i = 1, #SIZES do
		if curW < SIZES[i] - 8 then
			applyScale(SIZES[i])
			return
		end
	end
	applyScale(SIZES[1])
end)

-- ===== 帧播放本体（边播边载）=====
-- 目录结构：影循环播放/帧图/1/f_001…、帧图/2/…（每批 ≤4.91MB）、影循环播放/贴纸/贴纸透明.png
local FOLDER = "影循环播放"
local CW, CH = 512, 288
local FPS = 52.1314
local N = 0

local function listDir(p)
	if type(listfiles) ~= "function" then
		return nil
	end
	local ok, res = pcall(listfiles, p)
	if ok and type(res) == "table" then
		return res
	end
	return nil
end

-- 帧图放在「帧图/编号」子文件夹里（每批 ≤4.91MB）；兼容旧的平铺结构
local function frameDirOf(dir)
	local ok, has = pcall(function()
		return isfile(dir .. "/帧图/1/f_001.jpg")
	end)
	if ok and has then
		groupMode = true
		return dir .. "/帧图"
	end
	local ok2, has2 = pcall(function()
		return isfile(dir .. "/帧图/f_001.jpg")
	end)
	if ok2 and has2 then
		groupMode = false
		return dir .. "/帧图"
	end
	local ok3, has3 = pcall(function()
		return isfile(dir .. "/f_001.jpg")
	end)
	if ok3 and has3 then
		groupMode = false
		return dir
	end
	return nil
end

local function framePathAt(base, i)
	if not base then
		return nil
	end
	if groupMode then
		for g = 1, #GROUPS do
			local a, b = GROUPS[g][1], GROUPS[g][2]
			if i >= a and i <= b then
				return string.format("%s/%d/f_%03d.jpg", base, g, i)
			end
		end
		return nil
	end
	return string.format("%s/f_%03d.jpg", base, i)
end

local function countFrames(dir)
	local fd = frameDirOf(dir)
	if not fd then
		return 0
	end
	local miss, n = 0, 0
	for i = 1, 4000 do
		local ok2, h = pcall(function()
			return isfile(framePathAt(fd, i))
		end)
		if not ok2 or not h then
			miss = miss + 1
			if miss >= 4 then
				break
			end
		else
			n = i
			miss = 0
		end
	end
	return n
end

local function resolveFolder()
	local roots = listDir("") or listDir(".")
	if roots then
		for _, e in ipairs(roots) do
			local name = tostring(e)
			if name:find(FOLDER, 1, true) and countFrames(name) > 0 then
				return name
			end
		end
		for _, e in ipairs(roots) do
			local name = tostring(e)
			if countFrames(name) > 0 then
				return name
			end
		end
	end
	if countFrames(FOLDER) > 0 then
		return FOLDER
	end
	return nil
end

local folder = resolveFolder()

local STICKER_URL = "https://raw.githubusercontent.com/30124OAO/yi/main/sticker.png"
local STICKER_LOCAL = "贴纸透明.png"
local STICKER_CACHE = "sticker_remote.png"
N = folder and countFrames(folder) or 0

local frameDir = folder and frameDirOf(folder) or nil

local function framePath(i)
	return framePathAt(frameDir, i)
end

local function makeLayer()
	local l = new("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = "",
		ScaleType = Enum.ScaleType.Stretch,
		Visible = false,
		ZIndex = 2,
		Parent = view,
	})
	round(l, CORN)
	return l
end

local assetCache = {}

local function assetOf(i)
	local a = assetCache[i]
	if a then
		return a
	end
	local ok, res = pcall(function()
		return getcustomasset(framePath(i))
	end)
	if not ok or type(res) ~= "string" or #res == 0 then
		return nil
	end
	assetCache[i] = res
	return res
end

local function assignLayer(layer, i)
	local a = assetOf(i)
	if not a then
		return false
	end
	layer.Image = a
	return true
end

local function assetFrom(path)
	local aok, a = pcall(getcustomasset, path)
	if aok and type(a) == "string" and #a > 0 then
		return a
	end
	return nil
end

local function localSticker()
	if not folder then
		return nil
	end
	return assetFrom(folder .. "/贴纸/" .. STICKER_LOCAL)
end

local function remoteSticker()
	local fetch = (syn and syn.request) or http_request or request
	if not fetch or STICKER_URL == "" then
		return nil
	end
	local ok, res = pcall(fetch, { Url = STICKER_URL, Method = "GET" })
	if not ok or type(res) ~= "table" then
		return nil
	end
	local body = res.Body or res.body
	local code = res.StatusCode or res.status
	if type(body) ~= "string" or #body < 2000 or (code and code ~= 200) then
		return nil
	end
	if body:sub(1, 4) ~= "\x89PNG" then
		return nil
	end
	if not pcall(writefile, STICKER_CACHE, body) then
		return nil
	end
	return assetFrom(STICKER_CACHE)
end

local a0 = localSticker()
if a0 then
	sticker.Image = a0
	sticker.Visible = true
end

task.spawn(function()
	local r = remoteSticker()
	if r then
		sticker.Image = r
		sticker.Visible = true
	end
end)

local idx = 1
local curLayer = nil

task.spawn(function()
	if N <= 0 then
		statusText.Text = "没找到脚本资源"
		return
	end
	local first = makeLayer()
	if assignLayer(first, 1) then
		first.Visible = true
		first.ZIndex = 5
		local t = 0
		while not first.IsLoaded and t < 0.6 do
			task.wait(0.01)
			t = t + 0.01
		end
		first.ZIndex = 6
		curLayer = first
		idx = 1
	end

	local queue = {}
	local PREFETCH = 3

	local function enqueue()
		local last = idx
		if #queue > 0 then
			last = queue[#queue].index
		end
		local ni = last % N + 1
		local layer = makeLayer()
		if assignLayer(layer, ni) then
			layer.Visible = true
			layer.ZIndex = 5
			queue[#queue + 1] = { layer = layer, index = ni, start = os.clock() }
		else
			pcall(function()
				layer:Destroy()
			end)
		end
	end

	enqueue()
	enqueue()

	local nextAt = os.clock()
	while true do
		if dead then
			break
		end
		local step = 1 / math.max(FPS, 1)
		while #queue < PREFETCH do
			enqueue()
		end

		local head = queue[1]
		if head and (head.layer.IsLoaded or os.clock() - head.start > 0.6) then
			head.layer.ZIndex = 6
			if curLayer then
				curLayer.ZIndex = 5
				local old = curLayer
				task.delay(0.06, function()
					pcall(function()
						old:Destroy()
					end)
				end)
			end
			curLayer = head.layer
			idx = head.index
			table.remove(queue, 1)
		else
			task.wait(0.005)
		end

		nextAt = nextAt + step
		local wait = nextAt - os.clock()
		if wait > 0 then
			task.wait(wait)
		elseif wait < -0.4 then
			nextAt = os.clock()
		end
	end
end)

frag.relayout = function(k)
	pcall(function()
		local function q(v)
			return math.floor(v * k)
		end
		local function ts(v, mn)
			return math.max(mn or 8, math.floor(v * k))
		end
		closeBtn.Position = UDim2.new(1, -28, 0, 4)
		closeBtn.Size = UDim2.new(0, 24, 0, 24)
		closeBtn.TextSize = 16
		resizeHandle.Position = UDim2.new(1, 11, 1, 11)
		resizeHandle.Size = UDim2.fromOffset(46, 46)
		gripText.TextSize = 22
		sticker.Size = UDim2.fromOffset(q(84), q(47))
		topBar.Position = UDim2.new(0.5, 0, 0, q(4))
		topBar.Size = UDim2.new(0.18, 0, 0, math.max(3, q(6)))
		dragBar.Size = UDim2.new(1, 0, 0, q(24))
		statusText.Position = UDim2.new(0, q(10), 1, -q(108))
		statusText.Size = UDim2.new(0, q(260), 0, q(16))
		statusText.TextSize = ts(12)
		progressText.Position = UDim2.new(0, q(11), 1, -q(88))
		progressText.Size = UDim2.new(0, q(150), 0, q(16))
		progressText.TextSize = ts(12)
		mainBtn.Position = UDim2.new(0, q(10), 1, -q(64))
		mainBtn.Size = UDim2.new(0, q(260), 0, q(24))
		mainBtn.TextSize = ts(14, 9)
		fragMark.Position = UDim2.new(1, -q(33), 1, -q(88))
		fragMark.Size = UDim2.new(0, q(104), 0, q(16))
		fragMark.TextSize = ts(11, 8)
		fragLeft.Position = UDim2.new(1, -q(33), 1, -q(88))
		fragLeft.Size = UDim2.new(0, q(104), 0, q(16))
		fragLeft.TextSize = ts(11, 8)
		speedTrack.Position = UDim2.new(0, q(24), 1, -q(18))
		speedTrack.Size = UDim2.new(0.58, 0, 0, math.max(6, q(12)))
		speedText.Position = UDim2.new(1, -q(20), 1, -q(24))
		speedText.Size = UDim2.new(0, q(60), 0, math.max(8, q(12)))
		speedText.TextSize = ts(11, 8)
		if frag.setSpeed then
			frag.setSpeed(frag.speedMul or 1.5)
		end
		if frag.bottomFrame then
			frag.bottomFrame.Position = UDim2.new(0, q(9), 1, -q(40))
			frag.bottomFrame.Size = UDim2.new(1, -q(18), 0, q(24))
		end
	end)
end

-- ===== 空闲自动淡出 =====
local function setupIdleFade()
	local IDLE_SEC = 3.8
	local DIM_BG = 0.91
	local DIM_TX = 0.78
	local solid = {
		[sticker] = true,
	}
	frag.lastUiAct = os.clock()
	frag.uiFaded = false
	frag.fadeOrig = setmetatable({}, { __mode = "k" })
	local TS = game:GetService("TweenService")
	local tiDim = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tiBack = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function tweenTo(o, props, on)
		pcall(function()
			TS:Create(o, (on and tiDim) or tiBack, props):Play()
		end)
	end
	local lightingK = game:GetService("Lighting")
	local hudBlur = Instance.new("BlurEffect")
	hudBlur.Name = "DrillTopBlur"
	hudBlur.Size = 0
	hudBlur.Parent = lightingK
	gui.Destroying:Connect(function()
		pcall(function()
			hudBlur:Destroy()
		end)
	end)
	local hud = Instance.new("Frame")
	hud.Name = "DrillTopStatus"
	hud.AnchorPoint = Vector2.new(0.5, 0)
	hud.Position = UDim2.new(0.5, 0, 0, 14)
	hud.Size = UDim2.new(0, 0, 0, 0)
	hud.AutomaticSize = Enum.AutomaticSize.XY
	hud.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	hud.BackgroundTransparency = 1
	hud.ZIndex = 60
	hud.Parent = frame.Parent
	local hudCorner = Instance.new("UICorner")
	hudCorner.CornerRadius = UDim.new(0, 8)
	hudCorner.Parent = hud
	local hudStroke = Instance.new("UIStroke")
	hudStroke.Thickness = 1
	hudStroke.Color = Color3.fromRGB(255, 255, 255)
	hudStroke.Transparency = 1
	hudStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	hudStroke.Parent = hud
	local hudPad = Instance.new("UIPadding")
	hudPad.PaddingTop = UDim.new(0, 5)
	hudPad.PaddingBottom = UDim.new(0, 5)
	hudPad.PaddingLeft = UDim.new(0, 10)
	hudPad.PaddingRight = UDim.new(0, 10)
	hudPad.Parent = hud
	local hudL = Instance.new("UIListLayout")
	hudL.FillDirection = Enum.FillDirection.Vertical
	hudL.HorizontalAlignment = Enum.HorizontalAlignment.Center
	hudL.VerticalAlignment = Enum.VerticalAlignment.Top
	hudL.Padding = UDim.new(0, 2)
	hudL.SortOrder = Enum.SortOrder.LayoutOrder
	hudL.Parent = hud
	local hudLabels = {}
	for i = 1, 3 do
		local t = Instance.new("TextLabel")
		t.Name = "Line" .. tostring(i)
		t.Size = UDim2.new(0, 0, 0, 17)
		t.AutomaticSize = Enum.AutomaticSize.X
		t.BackgroundTransparency = 1
		t.Text = ""
		t.TextColor3 = (i == 1) and C.text or C.sub
		t.TextSize = (i == 1) and 15 or 14
		t.Font = (i == 1) and FB or FM
		t.TextTransparency = 1
		t.TextStrokeTransparency = 0.85
		t.LayoutOrder = i
		t.ZIndex = 61
		t.Parent = hud
		hudLabels[i] = t
	end
	local vanish = {
		[statusText] = true,
		[progressText] = true,
		[fragMark] = true,
		[fragLeft] = true,
	}
	local function syncHud()
		pcall(function()
			hudLabels[1].Text = statusText.Text
			local one = (srvMode() == 1)
			hudLabels[2].Visible = not one
			hudLabels[3].Visible = not one
			if one then
				hudLabels[2].Text = ""
				hudLabels[3].Text = ""
			else
				hudLabels[2].Text = progressText.Text
				local mk = fragMark.Text
				if fragLeft.Visible and fragLeft.Text ~= "" then
					mk = fragLeft.Text
				end
				hudLabels[3].Text = mk
			end
		end)
	end
	local function touch()
		frag.lastUiAct = os.clock()
	end
	local function inPanel(pos)
		local ap = frame.AbsolutePosition
		local as = frame.AbsoluteSize
		return pos.X >= ap.X - 26 and pos.X <= ap.X + as.X + 26 and pos.Y >= ap.Y - 26 and pos.Y <= ap.Y + as.Y + 26
	end
	local function skip(o)
		local n = o
		while n and n ~= frame do
			if solid[n] then
				return true
			end
			n = n.Parent
		end
		return false
	end
	local function apply(on)
		if frag.uiFaded == on then
			return
		end
		frag.uiFaded = on
		local rec = frag.fadeOrig
		local list = frame:GetDescendants()
		for i = 1, #list do
			local o = list[i]
			local isObj = o:IsA("GuiObject")
			local isStroke = o:IsA("UIStroke")
			if isStroke or (isObj and not skip(o)) then
				local r = rec[o]
				if not r then
					r = {}
					if isObj then
						r.bg = o.BackgroundTransparency
						local okImg, img = pcall(function()
							return o.ImageTransparency
						end)
						if okImg then
							r.img = img
						end
						if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
							r.tx = o.TextTransparency
						end
					else
						r.st = o.Transparency
					end
					rec[o] = r
				end
				if isObj then
					local props = {}
					props.BackgroundTransparency = (on and math.max(r.bg, DIM_BG)) or r.bg
					if r.img then
						props.ImageTransparency = (on and math.max(r.img, DIM_BG)) or r.img
					end
					if r.tx then
						if on and vanish[o] then
							props.TextTransparency = 1
						else
							props.TextTransparency = (on and math.max(r.tx, DIM_TX)) or r.tx
						end
					end
					tweenTo(o, props, on)
				else
					tweenTo(o, { Transparency = (on and math.max(r.st, DIM_BG)) or r.st }, on)
				end
			end
		end
		local fr = rec.frame
		if not fr then
			fr = { bg = frame.BackgroundTransparency }
			rec.frame = fr
		end
		tweenTo(frame, { BackgroundTransparency = (on and math.max(fr.bg, DIM_BG)) or fr.bg }, on)
		syncHud()
		for i = 1, 3 do
			tweenTo(hudLabels[i], { TextTransparency = (on and 0) or 1 }, on)
		end
		tweenTo(hud, { BackgroundTransparency = (on and 0.78) or 1 }, on)
		tweenTo(hudStroke, { Transparency = (on and 0.4) or 1 }, on)
		pcall(function()
			TS:Create(hudBlur, (on and tiDim) or tiBack, { Size = (on and 4) or 0 }):Play()
		end)
	end
	local uis = game:GetService("UserInputService")
	uis.InputBegan:Connect(function(input)
		if inPanel(input.Position) then
			touch()
		end
	end)
	uis.InputChanged:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseMovement then
			if inPanel(input.Position) and frag.uiFaded then
				touch()
			end
		end
	end)
	task.spawn(function()
		while frame.Parent do
			task.wait(0.2)
			if frame.Visible then
				syncHud()
				if os.clock() - frag.lastUiAct > IDLE_SEC then
					apply(true)
				else
					apply(false)
				end
			else
				apply(false)
			end
		end
	end)
end
setupIdleFade()

applyScale(INIT_W)
	return {
		gui = gui,
		mainBtn = mainBtn,
		fragmentBtn = fragmentBtn,
		showTip = showFragTip,
		closeBtn = closeBtn,
		C = C,
		setStatus = setStatus,
		lockEnd = function()
			endTextLock = true
		end,
		showEndStat = showEndStat,
	}
end)()

local gui = ui and ui.gui
local mainBtn = ui and ui.mainBtn
local fragmentBtn = ui and ui.fragmentBtn
local showFragTip = ui and ui.showTip
local closeBtn = ui and ui.closeBtn
local setStatus = ui and ui.setStatus
local lockEndText = ui and ui.lockEnd
frag.showEndStat = ui and ui.showEndStat
local C = ui and ui.C
if not gui then
	return
end

local hrp = nil
local hum = nil

local function bindCharacter(char)
	hrp = nil
	hum = nil
	task.spawn(function()
		hrp = char:WaitForChild("HumanoidRootPart", 5)
		hum = char:WaitForChild("Humanoid")
		hum.Died:Connect(function()
			hrp = nil
			hum = nil
			currentPoint = nil
			lockedPos = nil
			moveActive = false
			lastUsedChestId = nil
			saveOriginCFrame = nil
		end)
	end)
end

LP.CharacterAdded:Connect(function(ch)
	bindCharacter(ch)
end)
if LP.Character then bindCharacter(LP.Character) end

local function killCharacter()
	moveActive = false
	chestBusy = false
	teleporting = true
	lastTeleportAt = os.clock()
	pcall(function()
		endTextLock = true
		statusText.Text = "正在返回大厅"
	end)
	if frag.showEndStat then
		pcall(frag.showEndStat, frag.coreGain or 0, frag.relicM or 0, frag.relicL or 0, frag.relicE or 0, frag.relicR or 0)
	end
	task.spawn(function()
		while not dead do
			moveActive = false
			teleporting = true
			lastTeleportAt = os.clock()
			pcall(function()
				statusText.Text = "正在返回大厅"
			end)
			task.wait(0.1)
		end
	end)
	if scanConn then
		scanConn:Disconnect()
		scanConn = nil
	end
	if heightConn then
		heightConn:Disconnect()
		heightConn = nil
	end
	pcall(function()
		statusText.Text = "正在返回大厅"
	end)
	pcall(function()
		local args = {
			[1] = {}
		}
		game:GetService("ReplicatedStorage").Packages._Index["sleitnick_knit@1.4.6"].knit.Services.PlayerService.RF.SaveGear:InvokeServer(unpack(args))
	end)

end

local function isPlayerChunk(o)
	for _, plr in ipairs(Players:GetPlayers()) do
		local ch = plr.Character
		if ch then
			if o == ch then return true end
			if o:IsDescendantOf(ch) then return true end
		end
	end
	return false
end

local fixHeightLocked = false

local function findTrackPart()
	local best = nil
	for _, q in ipairs(workspace:GetDescendants()) do
		if q:IsA("BasePart") and q.Name:find("Track", 1, true) then
			local len = q.Size.X > q.Size.Z and q.Size.X or q.Size.Z
			if len >= 100 then
				if not best or len > (best.Size.X > best.Size.Z and best.Size.X or best.Size.Z) then
					best = q
				end
			end
		end
	end
	return best
end

local function fragRoute()
	local ch = LP.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	do
		local tries = 0
		while not root and tries < 120 do
			task.wait(0.1)
			ch = LP.Character
			root = ch and ch:FindFirstChild("HumanoidRootPart")
			tries = tries + 1
		end
	end
	if not root then
		print("[碎片] 12 秒内没拿到角色，放弃点位")
		return
	end
	local function curRoot()
		local ch2 = LP.Character
		return ch2 and ch2:FindFirstChild("HumanoidRootPart")
	end
	local function relicAt(o)
		local ok, v = pcall(function()
			return o:IsA("BasePart") and o.Position or o:GetPivot().Position
		end)
		if ok then return v end
		return nil
	end
	local function goTo(v)
		pcall(function()
			root.CFrame = CFrame.new(v)
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	local function scanPoint(pos)
		local relic = nil
		local n = 0
		pcall(function()
			for _, o in ipairs(workspace:GetDescendants()) do
				if relic == nil and o.Name == "RelicVisual" then
					local ok, rp = pcall(function()
						return o:IsA("BasePart") and o.Position or o:GetPivot().Position
					end)
					if ok and rp and (rp - pos).Magnitude < 278 then
						relic = o
					end
				end
				if o:IsA("BasePart") then
					if (o.Position - pos).Magnitude < 278 then
						n = n + 1
					end
				end
			end
		end)
		return relic, n
	end
	local function touchRelic(o)
		local v = relicAt(o)
		if not v then return end
		for i = 1, 8 do
			goTo(Vector3.new(v.X + 0.78, v.Y + 1.78, v.Z))
			task.wait(0.078)
			if o.Parent == nil then return end
			local nv = relicAt(o)
			if nv then
				v = nv
			end
		end
	end
	if scanConn then
		scanConn:Disconnect()
		scanConn = nil
	end
	moveActive = false
	teleporting = true
	chestBusy = false
	if #frag.cache < 1 then
		frag.lastScan = 0
		fragCollect(true)
	end
	print(string.format("[碎片] 开始跑点位，共 %d 个", #frag.cache))
	frag.sent = 0
	frag.sending = true
	local total = #frag.cache
	if os.clock() >= lobbyLockUntil then
		statusText.Text = "正在尝试寻找碎片"
	end
	local lobbyHit = false
	for idx = 1, total do
		if not scriptRunning then break end
		if lobbyGuardRef and lobbyGuardRef() then
			lobbyHit = true
			break
		end
		local nr = curRoot()
		if nr then
			root = nr
		else
			break
		end
		local q = frag.cache[idx]
		local chestHit = findAnyChestGlobal(true)
		if chestHit then
			teleporting = false
			teleportToChest(chestHit)
			teleporting = true
			chestBusy = true
			nr = curRoot()
			if nr then
				root = nr
			end
		end
		local target = Vector3.new(q.X + 7.891, math.max(q.Y - 6.6666, -7.891), q.Z)
		if os.clock() >= lobbyLockUntil then
			statusText.Text = "正在尝试寻找碎片"
		end
		goTo(target)
		frag.sent = frag.sent + 1
		if os.clock() >= lobbyLockUntil then
			statusText.Text = string.format("已传送%d个被标记宝箱位置", frag.sent)
		end
		local t0 = os.clock()
		local lastN = -1
		local chestGuard = 0
		while os.clock() - t0 < 0.78 do
			if lobbyGuardRef and lobbyGuardRef() then
				lobbyHit = true
				break
			end
			if chestGuard < 8 then
				local chestNow = findAnyChestGlobal(true)
				if chestNow then
					chestGuard = chestGuard + 1
					if os.clock() >= lobbyLockUntil then
						statusText.Text = "已发现被遗漏宝箱"
					end
					teleporting = false
					teleportToChest(chestNow)
					teleporting = true
					chestBusy = false
					local rr = curRoot()
					if rr then
						root = rr
					end
					goTo(target)
					t0 = os.clock()
					lastN = -1
				end
			end
			local relic, n = scanPoint(target)
			if relic then
				if os.clock() >= lobbyLockUntil then
				end
				touchRelic(relic)
				local reTry = 0
				while reTry < 6 do
					reTry = reTry + 1
					task.wait(0.278)
					if not scriptRunning then break end
					if os.clock() < lobbyLockUntil then break end
					local nroot = curRoot()
					if nroot then
						root = nroot
					else
						break
					end
					goTo(target)
					local relic2, n2 = scanPoint(target)
					if not relic2 then break end
					if os.clock() >= lobbyLockUntil then
					end
					touchRelic(relic2)
				end
				break
			end
			if n > 0 and n == lastN then
				break
			end
			lastN = n
			task.wait(0.156)
		end
		if lobbyHit then
			break
		end
	end
	frag.cache = {}
	moveActive = false
	teleporting = false
	frag.sending = false
end

local function startMoveTask()
	if frag.sending then return end
	if not hrp or not hum then return end
	if not fixHeightLocked then
		local tr = findTrackPart()
		if tr then
			FIX_START_Y = tr.Position.Y - (tr.Size.Y * 0.5 + 3) * 1.78 + 1
			fixHeightLocked = true
		end
	end
	startPos = hrp.Position
	moveActive = true
	statusText.Text = "寻找地下城和未锁定宝箱中..."
	hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)

	heightConn = RunService.Heartbeat:Connect(function()
		-- 高度锁：每帧检查，只要不在传送开箱过程中就压回 -7.891
		if hrp and scriptRunning and not teleporting and srvMode() ~= 1 then
			local p = hrp.Position
			if p.Y < -7.891 then
				pcall(function()
					hrp.CFrame = CFrame.new(Vector3.new(p.X, -7.891, p.Z))
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
				end)
			end
		end
	end)

	local function looseChestNear(pos)
		local bestObj, bestD = nil, nil
		pcall(function()
			for _, obj in ipairs(workspace:GetDescendants()) do
				if isChestTarget(obj) and obj ~= lastUsedChestId and not skippedChests[obj] then
					local lm = chestModelOf(obj)
					if lm and (frag.hasIcon(lm) or hasLockIcon(lm)) then
						skippedChests[obj] = true
					else
					local okp, opos = pcall(function()
						return obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
					end)
					if okp and opos then
						local d = (opos - pos).Magnitude
						if d <= 278.91 and (bestD == nil or d < bestD) then
							bestD = d
							bestObj = obj
						end
					end
					end
				end
			end
		end)
		return bestObj
	end

	local GATE_SLIDE_SPEED = 1150.2786
	local function slideTo(target)
		if not hrp or not target then return end
		local start = hrp.CFrame
		local dist = (target.Position - start.Position).Magnitude
		if dist < 0.5 then
			pcall(function()
				hrp.CFrame = target
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
			return
		end
		local dur = math.clamp(dist / GATE_SLIDE_SPEED, 0.05, 0.38)
		local t0 = os.clock()
		while scriptRunning do
			local a = math.clamp((os.clock() - t0) / dur, 0, 1)
			local e = a * a * (3 - 2 * a)
			pcall(function()
				hrp.CFrame = start:Lerp(target, e)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
			if a >= 1 then break end
			task.wait()
		end
		if scriptRunning and hrp then
			pcall(function()
				hrp.CFrame = target
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
		end
	end

	local dir = Vector3.new(1, 0, 0)
	local base = Vector3.new(hrp.Position.X, FIX_START_Y, LOCK_Z)
	hrp.CFrame = CFrame.lookAt(base, base + dir)

	local stepFast = 14.5069849
	local bestCF = hrp.CFrame
	local lastX = hrp.Position.X
	local lastMove = os.clock()
	local nextAheadCheck = 0
	while moveActive and not chestBusy and hrp and scriptRunning do
		if teleporting then
			task.wait(0.05)
			continue
		end
		local rvPre = nil
		pcall(function()
			local refXZ = Vector3.new(hrp.Position.X, FIX_START_Y, LOCK_Z)
			for _, o in ipairs(workspace:GetDescendants()) do
				if rvPre == nil and o.Name == "RelicVisual" and not frag.relicSeen[o] then
					local okR, rp0 = pcall(function()
						return o:IsA("BasePart") and o.Position or o:GetPivot().Position
					end)
					if okR and rp0 and (rp0 - refXZ).Magnitude < 278 then
						rvPre = o
					end
				end
			end
		end)
		if rvPre then
			frag.relicSeen[rvPre] = true
			moveActive = false
			chestBusy = true
			teleporting = true
			statusText.Text = "检测到碎片，优先传送"
			for kk = 1, 8 do
				local okR2, rp2 = pcall(function()
					return rvPre:IsA("BasePart") and rvPre.Position or rvPre:GetPivot().Position
				end)
				if okR2 and rp2 then
					pcall(function()
						hrp.CFrame = CFrame.new(Vector3.new(rp2.X + 0.78, rp2.Y + 1.78, rp2.Z))
						hrp.AssemblyLinearVelocity = Vector3.zero
						hrp.AssemblyAngularVelocity = Vector3.zero
					end)
				end
				task.wait(0.078)
				if rvPre.Parent == nil then break end
			end
			teleporting = false
			chestBusy = false
			moveActive = true
			pcall(function()
				hrp.CFrame = CFrame.new(Vector3.new(hrp.Position.X, FIX_START_Y, LOCK_Z))
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
			continue
		end

		local baseXZ = Vector3.new(hrp.Position.X, FIX_START_Y, LOCK_Z)

		setStatus("正在寻找地下城和宝箱")
		local okScan, room, tc, gc = pcall(scanChests)
		if not okScan then
			room, tc, gc = nil, nil, nil
		end
		if tc and room then
			moveActive = false
			pcall(function()
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
			treasureDone[room] = true
			treasureChestDone[tc] = true
			teleportToChest(tc)
			break
		elseif gc then
			moveActive = false
			pcall(function()
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
			teleportToChest(gc)
			break
		end

		local dig = findDigPrompt(baseXZ, dir)
		if dig then
			teleportToDig(dig)
			break
		end

		local stepLen = stepFast * ((frag.speedMul or 1.5) / 1.5)
		local flatNext = Vector3.new(baseXZ.X + stepLen, FIX_START_Y, LOCK_Z)
		hrp.CFrame = CFrame.lookAt(flatNext, flatNext + dir)

		if flatNext.X > lastX + 5 then
			lastX = flatNext.X
			lastMove = os.clock()
			bestCF = CFrame.lookAt(flatNext, flatNext + dir)
			farCF = bestCF
		end

		if hrp.Position.X >= TARGET_X then
			moveActive = false
			pcall(function()
				hrp.CFrame = CFrame.new(Vector3.new(TARGET_X + 7.891, FIX_START_Y, LOCK_Z))
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
			print(string.format("[终点] 残余宝箱=%s 已标记点位=%d", tostring(frag.mode), #frag.cache))
			local endCh = LP.Character
			local endRoot = endCh and endCh:FindFirstChild("HumanoidRootPart")
			if not endRoot then
				print("[终点] 角色已丢失，跳过后续流程")
				break
			end
			if frag.mode then
				if #frag.cache == 0 then
					frag.lastScan = 0
					fragCollect(true)
				end
				if #frag.cache > 0 then
					print(string.format("[终点] 开始传送 %d 个标记点位", #frag.cache))
					local waitT0 = os.clock()
					local ready = false
					while os.clock() - waitT0 < 12 do
						local c1 = LP.Character
						if c1 and c1:FindFirstChild("HumanoidRootPart") then
							ready = true
							break
						end
						task.wait(0.1)
					end
					if ready then
						fragRoute()
					else
						print("[终点] 角色丢失超过 12 秒，跳过点位")
					end
				else
					print("[终点] 无标记点位")
					statusText.Text = "未有缓存稀有宝箱位置"
					task.wait(0.78)
				end
				local restGuard = 0
				local restMiss = 0
				while restGuard < 20 do
					restGuard = restGuard + 1
					if os.clock() < lobbyLockUntil then break end
					local rvHit = nil
					pcall(function()
						for _, o in ipairs(workspace:GetDescendants()) do
							if rvHit == nil and o.Name == "RelicVisual" and not frag.relicSeen[o] then
								local okR, rp0 = pcall(function()
									return o:IsA("BasePart") and o.Position or o:GetPivot().Position
								end)
								if okR and rp0 and (rp0 - Vector3.new(TARGET_X + 7.891, FIX_START_Y, LOCK_Z)).Magnitude < 278 then
									rvHit = o
								end
							end
						end
					end)
					if rvHit then
						frag.relicSeen[rvHit] = true
						statusText.Text = "还有碎片，正在传送"
						for kk = 1, 8 do
							local c0 = LP.Character
							local r0 = c0 and c0:FindFirstChild("HumanoidRootPart")
							if not r0 then break end
							local okR2, rp2 = pcall(function()
								return rvHit:IsA("BasePart") and rvHit.Position or rvHit:GetPivot().Position
							end)
							if okR2 and rp2 then
								pcall(function()
									r0.CFrame = CFrame.new(Vector3.new(rp2.X + 0.78, rp2.Y + 1.78, rp2.Z))
									r0.AssemblyLinearVelocity = Vector3.zero
									r0.AssemblyAngularVelocity = Vector3.zero
								end)
							end
							task.wait(0.078)
							if rvHit.Parent == nil then break end
						end
						restMiss = 0
					else
						local rest = findAnyChestGlobal(true)
						if rest then
							restMiss = 0
							statusText.Text = "还有可传送宝箱，继续传送"
							teleporting = false
							teleportToChest(rest)
							teleporting = true
						else
							restMiss = restMiss + 1
							if restMiss >= 3 then break end
							task.wait(0.178)
						end
					end
				end
				moveActive = false
				lockEndText()
				statusText.Text = string.format("被标记宝箱已全部传送，已找到%d个碎片", frag.relic)
				task.wait(1.78)
				killCharacter()
				break
			end
			print("[终点] 检查残余宝箱模式未开启，直接自杀")
			lockEndText()
			statusText.Text = "已到达终点，正在返回大厅"
			killCharacter()
			break
		end

		local hit = nil
		local hitSpider = false
		local hitSig = nil
		local gatePos = nil
		local best = math.huge
		if next(frag.gate.list) == nil then
			pcall(function()
				for _, obj in ipairs(workspace:GetDescendants()) do
					frag.noteGate(obj)
				end
			end)
		end
		for gateObj, mark in pairs(frag.gate.list) do
			if gateObj.Parent == nil then
				frag.gate.list[gateObj] = nil
			elseif not gateSaved[gateObj] then
				local okPos, pos = pcall(function()
					return gateObj:IsA("BasePart") and gateObj.Position or gateObj:GetPivot().Position
				end)
				if okPos and pos then
					local sig = tostring(math.floor(pos.X / 78.91)) .. "," .. tostring(math.floor(pos.Z / 78.91))
					local d = (pos - hrp.Position).Magnitude
					if d < best and not frag.gate.done[sig] then
						best = d
						hit = gateObj
						gatePos = pos
						hitSig = sig
						hitSpider = (mark == "spider")
					end
				end
			end
		end

		if hit and os.clock() >= gateCooldownUntil then
			local pct = 0
			if hrp then
				pct = hrp.Position.X / TARGET_X * 100
			end
			if pct < 8 then
				gateSaved[hit] = true
				if hitSig then
					frag.gate.done[hitSig] = true
				end
				statusText.Text = "小于8%路程，取消传送"
			else
				gateCooldownUntil = os.clock() + 1.5
				local rightDir = dir:Cross(Vector3.new(0, 1, 0))
				local side = (gatePos - hrp.Position):Dot(rightDir)
				local sideDir = side > 0 and rightDir or -rightDir
				chestBusy = true
				statusText.Text = "已找到地下城，正在寻找宝箱"
				local gotChest = nil
				local seq = {}
				local gateExtra = hitSpider and 278.91 or 0
				for i, dist in ipairs(GATE_STEPS) do
					local d = dist + gateExtra
					table.insert(seq, { d, 0 })
					if i == 2 then
						table.insert(seq, { d, 278 })
						table.insert(seq, { d, -278 })
					end
				end
				local firstChest = nil
				local tried = 0
				for _, item in ipairs(seq) do
					if not scriptRunning then break end
					local dist, ahead = item[1], item[2]
					local p = gatePos + sideDir * dist + dir * ahead
					local np = Vector3.new(p.X, FIX_START_Y, p.Z)
					slideTo(CFrame.lookAt(np, np + dir))
					local tw = os.clock()
					local found = nil
					while scriptRunning and (os.clock() - tw) < 0.6 do
						local _, _, nearChest = scanChests()
						if nearChest then
							found = nearChest
							break
						end
						local lp = looseChestNear(np)
						if lp then
							found = lp
							break
						end
						task.wait(0.01)
					end
					tried = tried + 1
					if found then
						if not firstChest then
							firstChest = found
						end
						gotChest = found
						if countChestsNear(gatePos, 900) >= 3 then
							break
						end
						task.wait(GATE_STEP_GAP)
					else
						if tried >= 2 and tierLoadedNear(np, hit) then
							break
						end
						task.wait(GATE_STEP_GAP)
					end
				end
				if not gotChest then
					gotChest = firstChest
				end
if gotChest then
					local keepMove = moveActive
					teleportToChest(gotChest)
					if keepMove and scriptRunning then
						moveActive = true
						chestBusy = false
						teleporting = false
						if hrp then
							pcall(function()
								local cp = hrp.Position
								hrp.CFrame = CFrame.new(Vector3.new(cp.X, FIX_START_Y, LOCK_Z))
								hrp.AssemblyLinearVelocity = Vector3.zero
								hrp.AssemblyAngularVelocity = Vector3.zero
							end)
						end
					end
				end
				gateSaved[hit] = true
				frag.gate.retry[hit] = nil
				if hitSig then
					frag.gate.done[hitSig] = true
				end
				chestBusy = false
				setStatus("正在寻找地下城和宝箱")
				if not moveActive then
					break
				end
			end
		end

		task.wait(MOVE_CHUNK_WAIT)
	end

	if heightConn then
		heightConn:Disconnect()
		heightConn = nil
	end
	moveActive = false
	chestBusy = false
	saveOriginCFrame = nil
	teleporting = false
end

local loopBeat = 0

local VIM = nil
pcall(function()
	VIM = game:GetService("VirtualInputManager")
end)

local uiClickAt = 0
local clickedUi = {}

local function uiReallyVisible(g)
	if g:IsA("GuiObject") then
		if not g.Visible then return false end
		if g.AbsoluteSize.X < 4 or g.AbsoluteSize.Y < 4 then return false end
		if g.AbsolutePosition.X < -40 or g.AbsolutePosition.Y < -40 then return false end
		if g.TextTransparency and g.TextTransparency >= 1 then return false end
	end
	local o = g.Parent
	while o and o ~= game do
		if o:IsA("GuiObject") then
			if not o.Visible then return false end
			if o.AbsoluteSize.X < 4 or o.AbsoluteSize.Y < 4 then return false end
		elseif o:IsA("ScreenGui") then
			if not o.Enabled then return false end
		end
		o = o.Parent
	end
	return true
end

local function uiHasText(g)
	return (g:IsA("TextLabel") or g:IsA("TextButton")) and g.Text ~= "" and uiReallyVisible(g)
end

local function uiClick(x, y)
	if not VIM then return false end
	local px = math.floor(x)
	local py = math.floor(y) + 46
	local ok = pcall(function()
		VIM:SendMouseButtonEvent(px, py, 0, true, game, 1)
	end)
	if not ok then return false end
	task.wait(0.04)
	pcall(function()
		VIM:SendMouseButtonEvent(px, py, 0, false, game, 1)
	end)
	return true
end

local FIX_W, FIX_H = 800, 360

local function tapFix(px, py)
	local vp = camera.ViewportSize
	return uiClick(px / FIX_W * vp.X, py / FIX_H * vp.Y)
end

local function tapRawAbs(px, py)
	if not VIM then return false end
	local x = math.floor(px)
	local y = math.floor(py)
	local ok = pcall(function()
		VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
	end)
	if not ok then return false end
	task.wait(0.04)
	pcall(function()
		VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
	end)
	return true
end

local function uiRoots()
	local roots = {}
	local pg = LP:FindFirstChild("PlayerGui")
	if pg then table.insert(roots, pg) end
	if hui then table.insert(roots, hui) end
	if CoreGui then table.insert(roots, CoreGui) end
	return roots
end

local uiIdxTime = 0
local uiIdxList = nil

local function uiIndex()
	if uiIdxList and os.clock() - uiIdxTime < 0.36 then
		return uiIdxList
	end
	uiIdxTime = os.clock()
	local list = {}
	for _, root in ipairs(uiRoots()) do
		pcall(function()
			for _, g in ipairs(root:GetDescendants()) do
				if g:IsA("TextLabel") or g:IsA("TextButton") then
					local t = g.Text
					if t and t ~= "" and uiReallyVisible(g) then
						list[#list + 1] = { obj = g, text = t }
					end
				end
			end
		end)
	end
	uiIdxList = list
	return list
end

local function findUiByText(keys)
	for _, e in ipairs(uiIndex()) do
		for _, k in ipairs(keys) do
			if string.find(e.text, k, 1, true) then
				return e.obj
			end
		end
	end
	return nil
end

local function findUiByTextEq(keys)
	for _, e in ipairs(uiIndex()) do
		local t = string.match(e.text, "^%s*(.-)%s*$") or e.text
		for _, k in ipairs(keys) do
			if t == k then
				return e.obj
			end
		end
	end
	return nil
end

local function clickLobbyRed()
	local btn = findUiByText({ "失去装备", "Lose Gear" })
	if btn then
		local p = btn.AbsolutePosition + btn.AbsoluteSize * 0.5
		return uiClick(p.X, p.Y)
	end
	local lobby = findUiByTextEq({ "返回大厅", "Return to Lobby" })
	if lobby then
		local p = lobby.AbsolutePosition + lobby.AbsoluteSize * 0.5
		return uiClick(p.X, p.Y)
	end
	return tapFix(509, 164)
end

local function guardLobbyUi()
	if os.clock() < lobbyLockUntil then return end
	if os.clock() - uiClickAt < 0.6 then return end
	local dlg = findUiByText({ "返回大厅？", "Return to Lobby?", "是否返回大厅", "失去装备", "Lose Gear" })
	if not dlg then
		dlg = findUiByTextEq({ "返回大厅", "Return to Lobby" })
	end
	if dlg and not (clickedUi[dlg] and os.clock() < clickedUi[dlg]) then
		lobbyLockUntil = os.clock() + 1.78
		statusText.Text = "正在返回大厅"
		clickedUi[dlg] = os.clock() + 2
		uiClickAt = os.clock()
		tapRawAbs(603, 72)
		clickLobbyRed()
		return true
	end
	return false
end

lobbyGuardRef = guardLobbyUi

local function findUiByTextAll(keys)
	for _, e in ipairs(uiIndex()) do
		for _, k in ipairs(keys) do
			if string.find(e.text, k, 1, true) then
				return e.obj
			end
		end
	end
	return nil
end

local function clickEndSession()
	local btn = findUiByTextAll({ "结束会话", "End Session" })
	if btn then
		local p = btn.AbsolutePosition + btn.AbsoluteSize * 0.5
		return uiClick(p.X, p.Y)
	end
	return tapFix(282, 220)
end

local function guardDisconnectUi()
	if os.clock() - uiClickAt < 0.6 then return false end
	local dlg = findUiByTextAll({ "你断开连接了", "You Disconnected", "等等！你确定吗", "Wait! Are you sure", "传送到上一局游戏", "teleport to your last game" })
	if dlg and not (clickedUi[dlg] and os.clock() < clickedUi[dlg]) then
		clickedUi[dlg] = os.clock() + 2
		uiClickAt = os.clock()
		clickEndSession()
		statusText.Text = "正在取消重新连接"
		return true
	end
	return false
end

local function hasDisconnectedText()
	for _, root in ipairs(uiRoots()) do
		local ok, found = pcall(function()
			for _, g in ipairs(root:GetDescendants()) do
				if g:IsA("TextLabel") or g:IsA("TextButton") then
					local t = g.Text
					if t and t ~= "" then
						if string.find(t, "你断开连接了", 1, true) or string.find(t, "You Disconnected", 1, true) then
							return true
						end
					end
				end
			end
			return false
		end)
		if ok and found then
			return true
		end
	end
	return false
end

local disconnectRecheckStarted = false

local function startDisconnectRecheck()
	if disconnectRecheckStarted then return end
	disconnectRecheckStarted = true
	task.spawn(function()
		while not dead do
			task.wait(0.3)
			if srvMode() ~= 1 then
				continue
			end
			if not hasDisconnectedText() then
				continue
			end
			local t0 = os.clock()
			while os.clock() - t0 < 8 do
				task.wait(0.1)
				if not hasDisconnectedText() then break end
			end
			if hasDisconnectedText() then continue end
			if scriptRunning and not dead then
				statusText.Text = "方案一：断线文本已消失，重新调用远程"
				runRemoteOnce()
			end
		end
	end)
end

local skipClickAt = 0

local function clickSkipCutscene()
	local btn = findUiByText({ "Skip Cutscene", "跳过过场动画", "跳过动画", "跳过过场", "跳过剧情" })
	if btn then
		local p = btn.AbsolutePosition + btn.AbsoluteSize * 0.5
		return uiClick(p.X, p.Y)
	end
	return tapFix(669, 332)
end

local function guardSkipCutscene()
	if os.clock() - skipClickAt < 0.6 then return false end
	local btn = findUiByText({ "Skip Cutscene", "跳过过场动画", "跳过动画", "跳过过场", "跳过剧情" })
	if btn and not (clickedUi[btn] and os.clock() < clickedUi[btn]) then
		clickedUi[btn] = os.clock() + 2
		skipClickAt = os.clock()
		clickSkipCutscene()
		return true
	end
	return false
end

-- UI 文字检测 + 模拟点击常驻守护：开箱互动、传送期间也照常运行
task.spawn(function()
	while not dead do
		task.wait(0.1)
		if scriptRunning then
			pcall(guardLobbyUi)
			pcall(guardSkipCutscene)
			if srvMode() == 1 then
				pcall(guardDisconnectUi)
			end
		end
	end
end)

local teleportFailAt = 0
local rejoinGuardStarted = false

local function hasTeleportFailText()
	return findUiByTextAll({ "Teleport failed", "You stayed in this server" }) ~= nil
end

local function teleportOnce(targetId, label)
	local ts = game:GetService("TeleportService")
	print("当前 PlaceId:", game.PlaceId)
	local ok, err = pcall(function()
		ts:Teleport(targetId, LP)
	end)
	if ok then
		print(string.format("请求已发出 → 目标 PlaceId: %d", targetId))
		statusText.Text = label
		return true
	end
	local e = tostring(err)
	print("失败: " .. e)
	if string.find(e, "restricted place", 1, true) or string.find(e, "Verify Teleport", 1, true) then
		statusText.Text = "传送请求被注入器拦截，请前往关闭“Verify Teleports”设置"
		return false
	end
	statusText.Text = "切换失败：" .. e
	return false
end

local function switchServerNow()
	if os.clock() - teleportFailAt < 1.5 then return end
	teleportFailAt = os.clock()
	task.spawn(function()
		local job0 = game.JobId
		local place0 = game.PlaceId
		local ts = game:GetService("TeleportService")
		statusText.Text = "正在重连当前服务器"
		task.spawn(function()
			while not dead do
				if game.JobId ~= job0 or game.PlaceId ~= place0 then break end
				pcall(function()
					ts:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
				end)
				task.wait(0)
			end
		end)
		task.wait(0.178)
		if dead or game.JobId ~= job0 or game.PlaceId ~= place0 then return end
		teleportOnce(TARGET_PLACE_ID, "正在尝试切换至钻探至地球")
		task.wait(3.8)
		if dead or game.JobId ~= job0 or game.PlaceId ~= place0 then return end
		while not dead do
			statusText.Text = "正在重连当前服务器"
			pcall(function()
				ts:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
			end)
			task.wait(2)
			if game.JobId ~= job0 or game.PlaceId ~= place0 then return end
		end
	end)
end

local function startRejoinGuard()
	if rejoinGuardStarted then return end
	rejoinGuardStarted = true
	task.spawn(function()
		local hadRoot = false
		local rootLostAt = 0
		while not dead do
			task.wait(0.38)
			local ch = LP.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root then
				hadRoot = true
				rootLostAt = 0
			elseif hadRoot then
				if rootLostAt == 0 then
					rootLostAt = os.clock()
				end
				if os.clock() - rootLostAt >= 6 then
					rootLostAt = os.clock()
					statusText.Text = "角色丢失，先切指定服"
					switchServerNow()
				end
			end
			if hasTeleportFailText() then
				statusText.Text = "检测到传送失败文本，先切指定服"
				switchServerNow()
			end
		end
	end)
	task.spawn(function()
		local cgS = nil
		pcall(function()
			cgS = game:GetService("CoreGui")
		end)
		repeat task.wait() until cgS and cgS:FindFirstChild("RobloxPromptGui")
		local overlay = nil
		pcall(function()
			overlay = cgS.RobloxPromptGui:FindFirstChild("promptOverlay")
		end)
		if not overlay then return end
		local vimR = game:GetService("VirtualInputManager")
		overlay.ChildAdded:Connect(function(child)
			if child.Name == "ErrorPrompt" then
				while not dead do
					pcall(function()
						vimR:SendMouseButtonEvent(478, 250, 0, true, game, 1)
						vimR:SendMouseButtonEvent(478, 250, 0, false, game, 1)
					end)
					task.wait(0)
				end
			end
		end)
	end)
end

local purchaseClickAt = 0

local function guardPurchasePrompt()
	if os.clock() - purchaseClickAt < 2 then return false end
	local hit = findUiByTextAll({ "Would you like to buy", "你想购买", "购买此", "Purchase", "Buy it now", "立即购买" })
	if hit then
		purchaseClickAt = os.clock()
		return true
	end
	return false
end

local function startPurchaseGuard()
	task.spawn(function()
		while not dead do
			task.wait(0.4)
			guardPurchasePrompt()
		end
	end)
end

local function mainLoop()
	runLoop = task.spawn(function()
		while not dead do
			loopBeat = os.clock()
			if not scriptRunning then
				task.wait(0.1)
				continue
			end
			if teleporting then
				if os.clock() - lastTeleportAt > 8 then
					teleporting = false
					chestBusy = false
				else
					task.wait(0.05)
					continue
				end
			end
			if srvMode() == 1 then
				guardDisconnectUi()
				if hrp then
					if hrp.Position.Z >= Z_LIMIT then
						if os.clock() >= nextTouchSearch then
							nextTouchSearch = os.clock() + 1
							local hasLeave = findUiByText({ "离开队伍", "Leave Party", "Leave Team", "Leave Squad" })
							if hasLeave then
								setStatus("正在开始游戏")
							end
							local curModel = currentTouchModel()
							local model, cachedTouch = nil, nil
							if curModel and not hasLeave then
								model, cachedTouch = findTouchModelExcept(hrp.Position, curModel)
							elseif not curModel then
								model, cachedTouch = findTouchModel(hrp.Position, hasLeave and 1 or 2)
							end
							if model then
								local base = (cachedTouch and cachedTouch.Position) or model:GetPivot().Position
								local p = base - Vector3.new(0, 3, 0)
								pcall(function()
									hrp.CFrame = CFrame.new(p)
									hrp.AssemblyLinearVelocity = Vector3.zero
									hrp.AssemblyAngularVelocity = Vector3.zero
								end)
								lockedPos = p
								startZoneCallLoop()
							end
						end
					end
				end
				task.wait(0.078)
			elseif srvMode() == 2 then
				guardSkipCutscene()
				guardLobbyUi()
				if teleporting and os.clock() - lastTeleportAt > 8 then
					teleporting = false
					chestBusy = false
				end
				if not moveActive and not chestBusy and not teleporting and not frag.sending then
					startMoveTask()
				end
				task.wait(0.1)
			else
				task.wait(0.2)
			end
		end
	end)
end

local function startChestScan()
	scanConn = RunService.Heartbeat:Connect(function()
		if dead or not scriptRunning or teleporting or chestBusy then return end
		if srvMode() ~= 2 then return end
		local now = os.clock()
		if now - lastCheck < CHECK_INTERVAL then return end
		lastCheck = now
		local okScan, room, tc, gc = pcall(scanChests)
		if not okScan then return end
		if tc then
			moveActive = false
			pcall(function()
				if hrp then
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
				end
			end)
			treasureDone[room] = true
			treasureChestDone[tc] = true
			teleportToChest(tc)
		elseif gc then
			moveActive = false
			pcall(function()
				if hrp then
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
				end
			end)
			teleportToChest(gc)
		end
	end)
end

local function rollbackToArchive()
	local target = farCF or archiveCF
	if not target then return end
	local char = LP.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	pcall(function()
		root.CFrame = target
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end)
end

local watchConn = nil

local function startWatchdog()
	if watchConn then
		watchConn:Disconnect()
		watchConn = nil
	end
	watchConn = RunService.Heartbeat:Connect(function()
		if not scriptRunning or dead then return end
		pcall(function()
			local chS = LP.Character
			local humS = chS and chS:FindFirstChildOfClass("Humanoid")
			if humS and humS.Sit then
				humS.Sit = false
				humS.Jump = true
			end
		end)
		pcall(function()
			local chP = LP.Character
			local rp = chP and chP:FindFirstChild("HumanoidRootPart")
			if rp then
				if not teleporting then
					local cx = rp.Position.X
					local base = farCF or archiveCF
					if not base or cx > base.Position.X + 0.1 then
						farCF = rp.CFrame
					end
				end
				if not frag.srvAt or os.clock() - frag.srvAt > 1 then
					frag.srvAt = os.clock()
					frag.srvCache = srvMode()
				end
				if frag.srvCache ~= 1 then
					local py0 = rp.Position.Y
					if py0 < -7.891 then
						pcall(function()
							local pp = rp.Position
							rp.CFrame = CFrame.new(Vector3.new(pp.X, -7.891, pp.Z))
							rp.AssemblyLinearVelocity = Vector3.zero
							rp.AssemblyAngularVelocity = Vector3.zero
						end)
					end
				end
			end
		end)
		if loopBeat > 0 and os.clock() - loopBeat > 3 then
			loopBeat = os.clock()
			mainLoop()
			startChestScan()
		end
	end)
end

local function enableMain()
	scriptRunning = true
	currentPoint = nil
	lockedPos = nil
	moveActive = false
	lastUsedChestId = nil
	saveOriginCFrame = nil
	local char0 = LP.Character
	local root0 = char0 and char0:FindFirstChild("HumanoidRootPart")
	if not archiveCF and root0 then
		pcall(function()
			local cfa = root0.CFrame
			local _, ywa = cfa:ToOrientation()
			archiveCF = CFrame.new(cfa.Position) * CFrame.Angles(0, ywa, 0)
		end)
	end
	if srvMode() ~= 1 then
		rollbackToArchive()
	end
	mainBtn.Text = "刷核心:开"
	mainBtn.BackgroundColor3 = C.bad
	cfg.core = true
	cfgSave()
	frag.cache = {}
	frag.lastScan = 0
	frag.relic = 0
	frag.relicM = 0
	frag.relicL = 0
	frag.relicE = 0
	frag.relicR = 0
	frag.coreGain = 0
	if cfg.frag then
		frag.mode = true
		if fragmentBtn then
			fragmentBtn.Text = "检查残余宝箱模式 开"
			fragmentBtn.BackgroundColor3 = C.bad
		end
	end
	if frag.endStatGui then
		pcall(function()
			frag.endStatGui:Destroy()
		end)
		frag.endStatGui = nil
	end
	frag.openCF = nil
	if root0 then
		pcall(function()
			local cf0 = root0.CFrame
			local _, yw0 = cf0:ToOrientation()
			frag.openCF = CFrame.new(cf0.Position) * CFrame.Angles(0, yw0, 0)
		end)
	end
	fragCollect()
	statusText.Text = "已开启"
	mainLoop()
	startChestScan()
	startWatchdog()
	startRejoinGuard()
	startDisconnectRecheck()
	startPurchaseGuard()
	pcall(function()
		if frag.rank and frag.rank.save then
			frag.rank.save()
		end
	end)
end

local function disableMain()
	scriptRunning = false
	currentPoint = nil
	lockedPos = nil
	moveActive = false
	teleporting = false
	chestBusy = false
	frag.sending = false
	lastUsedChestId = nil
	saveOriginCFrame = nil
	if runLoop then
		pcall(function()
			task.cancel(runLoop)
		end)
	end
	runLoop = nil
	if scanConn then
		scanConn:Disconnect()
		scanConn = nil
	end
	if heightConn then
		heightConn:Disconnect()
		heightConn = nil
	end
	loopBeat = 0
	if watchConn then
		watchConn:Disconnect()
		watchConn = nil
	end
	frag.cache = {}
	frag.lastScan = 0
	frag.relic = 0
	frag.relicM = 0
	frag.relicL = 0
	frag.relicE = 0
	frag.relicR = 0
	frag.coreGain = 0
	frag.relicSeen = {}
	frag.sent = 0
	pcall(function()
		for kk in pairs(gateSaved) do
			gateSaved[kk] = nil
		end
		for kk in pairs(frag.gate.done) do
			frag.gate.done[kk] = nil
		end
		for kk in pairs(skippedChests) do
			skippedChests[kk] = nil
		end
		for kk in pairs(failCooldown) do
			failCooldown[kk] = nil
		end
	end)
	pcall(function()
		fragMark.Text = "已标记0个宝箱"
		fragMark.Visible = true
	end)
	pcall(function()
		fragLeft.Text = "剩余0个被标记宝箱"
	end)
	if frag.closeRank then
		pcall(frag.closeRank)
	end
	local ch1 = LP.Character
	local rp1 = ch1 and ch1:FindFirstChild("HumanoidRootPart")
	if rp1 then
		pcall(function()
			rp1.AssemblyLinearVelocity = Vector3.zero
			rp1.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	frag.openCF = nil
	pcall(function()
		if frag.rank and frag.rank.save then
			frag.rank.save()
		end
	end)
	cfg.core = false
	cfgSave()
	mainBtn.Text = "刷核心:关"
	mainBtn.BackgroundColor3 = C.good
	statusText.Text = "已关闭"
end

mainBtn.Activated:Connect(function()
	if scriptRunning then
		disableMain()
	else
		enableMain()
	end
end)

if fragmentBtn then
	fragmentBtn.Activated:Connect(function()
		frag.mode = not frag.mode
		if frag.mode then
			fragmentBtn.Text = "检查残余宝箱模式 开"
			fragmentBtn.BackgroundColor3 = C.bad
			frag.lastScan = 0
			fragCollect(true)
			if not frag.tip then
				frag.tip = true
				if showFragTip then
					showFragTip()
				end
			end
		else
			fragmentBtn.Text = "检查残余宝箱模式 关"
			fragmentBtn.BackgroundColor3 = C.good
		end
		cfg.frag = frag.mode
		cfgSave()
		pcall(function()
			if frag.rank and frag.rank.save then
				frag.rank.save()
			end
		end)
	end)
end

task.spawn(function()
	while not dead do
		task.wait(0.178)
		fragCollect()
	end
end)

closeBtn.Activated:Connect(function()
	dead = true
	disableMain()
	pcall(function() gui:Destroy() end)
end)

gui.Destroying:Connect(function()
	dead = true
	disableMain()
end)

task.spawn(function()
	local lastPctText = ""
	while not dead do
		task.wait(0.1)
		if progressText then
			if srvMode() == 2 then
				if not progressText.Visible then
					progressText.Visible = true
				end
				local x = 0
				if hrp then
					x = hrp.Position.X
				end
				local pct = x / TARGET_X * 100
				if pct < 0 then pct = 0 end
				if pct > 100 then pct = 100 end
				local s = string.format("已前往%.1f%%路程", pct)
				if s ~= lastPctText then
					lastPctText = s
					progressText.Text = s
				end
			elseif progressText.Visible then
				progressText.Visible = false
			end
		end
	end
end)

task.spawn(function()
	local waitStart = os.clock()
	while not dead do
		task.wait(0.5)
		local ch = LP.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local humanoid = ch and ch:FindFirstChildOfClass("Humanoid")
		if root and humanoid then
			break
		end
		if os.clock() - waitStart >= 20 then
			statusText.Text = "角色模型未加载，切到同游戏服务器"
			switchServerNow()
			task.wait(6)
			waitStart = os.clock()
		end
	end
end)

task.spawn(function()
	if cfg.core then
		if not scriptRunning then
			enableMain()
		end
	else
		statusText.Text = "已关闭"
	end
end)

task.spawn(function()
	task.wait(8)
	while not dead do
		if frag.cloud and frag.cloud.enabled() and frag.rank and frag.rank.applyCloud then
			local all = frag.cloud.pull()
			if all then
				frag.rank.applyCloud(all)
			end
		end
		task.wait(30)
	end
end)
