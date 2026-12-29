--不要相信你的朋友自动拾取脚本
--脚本作者b站UID:647396778
local CFG = {
	CONTAINER_NAMES = { "Pickups", "Pickup", "PickUps" },
	GIFT_ON_SIGHT = true,
	GIFT_CONTAINER = "Gifts",
	GIFT_NAME = "Gift",
	GIFT_BLACKLIST_TRIES = 3,
	PICK_BY_VALUE = true,
	VALUE_ATTR = "Value",
	MAP_NAME = "Map",
	MAP_PICK = "largest",
	MAP_CHILD = nil,
	MAP_TARGET = "Lift/Ceiling",
	MAP_RECT = nil,
	MAP_SIZE_LIMIT = 0,
	MAP_MARGIN = 0,
	UI_FULL_TEXTS = { "BACKPACK FULL", "INVENTORY FULL", "背包已满", "背包满了" },
	BAG_FULL_BY_UI = true,
	FULL_ONLY_BY_UI = true,
	MAX_SLOTS = 6,
	ARRIVE_WAIT = 0.02,
	INTERACT_WAIT = 0.08,
	RETRY_WAIT = 0.378,
	INTERACT_STEP = 0.0178,
	INTERACT_TRIES = 6,
	STATUS_REFRESH = 0.178,
	DROP_SPOT = "Lift/Ceiling",
	DROP_MAX = 6,
	DROP_WAIT = 0.02,
	DROP_CONFIRM_WAIT = 0.35,
	DROP_HOLD_WAIT = 0.06,
	DROP_LAST_WAIT = 0.10,
	DROP_EQUIP_WAIT = 0.03,
	DROP_TELEPORT_EACH = false,
	DROP_BURST_WAIT = 0.03,
	DROP_SAFE_PASS = true,
	DROP_EACH_CONFIRM = 0.12,
	DROP_NEAR_SKIP = 10,
	DROP_ARRIVE_TOL = 12.22,
	DROP_ARRIVE_INSET = 1.78,
	DROP_RECT_MAX = 40,
	DROP_ARRIVE_WAIT = 0.6,
	DEBUG_DROP = false,
	DROP_OFFSET = Vector3.new(0, -6.78, 7.58),
	DROP_ON_EMPTY = true,
	EMPTY_ROUNDS = 4,
	DROP_ON_STOP = true,
	RETURN_ON_EMPTY = true,
	DOWN_ON_EMPTY = true,
	DOWN_PATH = "Lift/Down",
	DOWN_EMPTY_ROUNDS = 1,
	DOWN_COOLDOWN = 0,
	DOWN_TELEPORT = true,
	DOWN_RETURN = true,
	DOWN_PRESS = 3,
	EMERGENCY_BY_UI = true,
	EMERGENCY_AT = 1,
	EMERGENCY_TEXTS = {},
	EMERGENCY_CLEAR = 1.2,
	EMERGENCY_MAX = 25,
	DROP_SESSION_MAX = 8,
	HANDLED_RESET = 20,
	OFFSET = Vector3.new(0, 2.5, 0),
	AUTO_START = false,
	DROP_CFRAME = CFrame.new(223.315292, 3.38819218, 365.822815,
		-0.959604681, 0.0267416351, 0.280077994,
		-0.0542664416, 0.95918864, -0.277510583,
		-0.276068777, -0.281499267, -0.91899085),
}
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer
if not game:IsLoaded() then
	pcall(function()
		game.Loaded:Wait()
	end)
end
local function modelPos(m)
	if m == nil then
		return nil
	end
	local okPos, isPart = pcall(function()
		return m:IsA("BasePart")
	end)
	if okPos and isPart then
		return m.Position
	end
	local okPiv, piv = pcall(function()
		return m:GetPivot().Position
	end)
	if okPiv and piv ~= nil then
		return piv
	end
	local okPart, part = pcall(function()
		return m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	end)
	if okPart and part ~= nil then
		return part.Position
	end
	return nil
end
local function teleportTo(pos, extra)
	local chr = LP.Character
	if chr == nil then
		return false
	end
	local off = CFG.OFFSET
	if extra ~= nil then
		off = off + extra
	end
	local target = CFrame.new(pos + off)
	local okPiv = pcall(function()
		chr:PivotTo(target)
	end)
	if not okPiv then
		local hrp = chr:FindFirstChild("HumanoidRootPart")
		if hrp ~= nil then
			pcall(function()
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.CFrame = target
			end)
		end
	end
	return true
end
local function firePrompt(p)
	if type(fireproximityprompt) == "function" then
		local okFire = pcall(fireproximityprompt, p)
		if okFire then
			return
		end
	end
	pcall(function()
		p:InputHoldBegin()
	end)
	task.delay(math.max(tonumber(p.HoldDuration) or 0, 0) + 0.05, function()
		pcall(function()
			p:InputHoldEnd()
		end)
	end)
end
local interactCache = setmetatable({}, { __mode = "k" })
local function canInteract(model)
	if model == nil then
		return false
	end
	local okTool, isTool = pcall(function()
		return model:IsA("Tool")
	end)
	if okTool and isTool then
		return true
	end
	local okDesc, descs = pcall(function()
		return model:GetDescendants()
	end)
	if okDesc and type(descs) == "table" then
		for _, d in ipairs(descs) do
			local okP, isP = pcall(function()
				return d:IsA("ProximityPrompt") or d:IsA("ClickDetector")
			end)
			if okP and isP then
				return true
			end
		end
	end
	return false
end

local function collectInteract(model)
	local info = { prompts = {}, clicks = {}, isTool = false }
	local okTool, isTool = pcall(function()
		return model:IsA("Tool")
	end)
	info.isTool = okTool and isTool
	local okDesc, descs = pcall(function()
		return model:GetDescendants()
	end)
	if okDesc and type(descs) == "table" then
		for _, d in ipairs(descs) do
			local okPrompt, isPrompt = pcall(function()
				return d:IsA("ProximityPrompt")
			end)
			if okPrompt and isPrompt then
				info.prompts[#info.prompts + 1] = d
			else
				local okClick, isClick = pcall(function()
					return d:IsA("ClickDetector")
				end)
				if okClick and isClick then
					info.clicks[#info.clicks + 1] = d
				end
			end
		end
	end
	return info
end
local function interact(model)
	local chr = LP.Character
	if chr == nil then
		return
	end
	local info = interactCache[model]
	if info == nil then
		info = collectInteract(model)
		interactCache[model] = info
	end
	for _, pr in ipairs(info.prompts) do
		firePrompt(pr)
	end
	if type(fireclickdetector) == "function" then
		for _, ck in ipairs(info.clicks) do
			pcall(fireclickdetector, ck)
		end
	end
	if info.isTool then
		pcall(function()
			model.Parent = chr
		end)
	end
end
local function invCount()
	local bp = LP:FindFirstChild("Backpack")
	local n = 0
	if bp ~= nil then
		for _, ch in ipairs(bp:GetChildren()) do
			local okTool, isTool = pcall(function()
				return ch:IsA("Tool")
			end)
			if okTool and isTool then
				n = n + 1
			end
		end
	end
	return n
end
local function readNum(inst, names)
	for _, nm in ipairs(names) do
		local okAttr, v = pcall(function()
			return inst:GetAttribute(nm)
		end)
		if okAttr and tonumber(v) ~= nil then
			return tonumber(v)
		end
	end
	local ls = inst:FindFirstChild("leaderstats")
	if ls ~= nil then
		for _, nm in ipairs(names) do
			local d = ls:FindFirstChild(nm)
			if d ~= nil then
				local okVal, v = pcall(function()
					return d.Value
				end)
				if okVal and tonumber(v) ~= nil then
					return tonumber(v)
				end
			end
		end
	end
	return nil
end
local function textReallyVisible(obj)
	local cur = obj
	local guard = 0
	while cur ~= nil and cur ~= game and guard < 64 do
		guard = guard + 1
		local okGui, isGui = pcall(function()
			return cur:IsA("GuiObject")
		end)
		if okGui and isGui then
			if not cur.Visible then
				return false
			end
			local okSz, sz = pcall(function()
				return cur.AbsoluteSize
			end)
			if okSz and sz ~= nil and (sz.X < 1 or sz.Y < 1) then
				return false
			end
			local okTxt, isTxt = pcall(function()
				return cur:IsA("TextLabel") or cur:IsA("TextButton") or cur:IsA("TextBox")
			end)
			if okTxt and isTxt and (cur.TextTransparency or 0) > 0.85 then
				return false
			end
			local okCg, isCg = pcall(function()
				return cur:IsA("CanvasGroup")
			end)
			if okCg and isCg and (cur.GroupTransparency or 0) > 0.85 then
				return false
			end
		else
			local okLc, isLc = pcall(function()
				return cur:IsA("LayerCollector")
			end)
			if okLc and isLc and not cur.Enabled then
				return false
			end
		end
		cur = cur.Parent
	end
	return true
end
local function uiRoots()
	local t = {}
	local pg = LP:FindFirstChild("PlayerGui")
	if pg ~= nil then
		t[#t + 1] = pg
	end
	local okH, hui = pcall(function()
		if type(gethui) == "function" then
			return gethui()
		end
		return nil
	end)
	if okH and hui ~= nil then
		t[#t + 1] = hui
	end
	return t
end
local uiCandidates = {}
local uiCandAt = -1e9
local hookedRoots = setmetatable({}, { __mode = "k" })
local function isTextObj(o)
	local ok, v = pcall(function()
		return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
	end)
	return ok and v
end
local function hookRoot(root)
	if root == nil or hookedRoots[root] then
		return
	end
	hookedRoots[root] = true
	pcall(function()
		root.DescendantAdded:Connect(function(d)
			if isTextObj(d) then
				uiCandidates[#uiCandidates + 1] = d
			end
		end)
	end)
end
local function refreshUiCandidates()
	local t = {}
	for _, root in ipairs(uiRoots()) do
		hookRoot(root)
		local okList, list = pcall(function()
			return root:GetDescendants()
		end)
		if okList and type(list) == "table" then
			for _, o in ipairs(list) do
				if isTextObj(o) then
					t[#t + 1] = o
				end
			end
		end
	end
	uiCandidates = t
	uiCandAt = os.clock()
end
local function uiSaysFull()
	if os.clock() - uiCandAt > 0.5 then
		refreshUiCandidates()
	end
	for _, o in ipairs(uiCandidates) do
		if o.Parent ~= nil then
			local txt = o.Text
			if type(txt) == "string" and txt ~= "" then
				local up = string.upper((string.gsub(txt, "%s+", " ")))
				for _, key in ipairs(CFG.UI_FULL_TEXTS) do
					if string.find(up, string.upper(key), 1, true) then
						if textReallyVisible(o) then
							return true
						end
						break
					end
				end
			end
		end
	end
	return false
end
local function uiSaysAny(list)
	if list == nil or #list == 0 then
		return nil
	end
	if os.clock() - uiCandAt > 0.5 then
		refreshUiCandidates()
	end
	for _, o in ipairs(uiCandidates) do
		if o.Parent ~= nil then
			local okTxt, txt = pcall(function()
				return o.Text
			end)
			if okTxt and type(txt) == "string" and txt ~= "" then
				local up = string.upper((string.gsub(txt, "%s+", " ")))
				for _, key in ipairs(list) do
					if string.find(up, string.upper(key), 1, true) then
						if textReallyVisible(o) then
							return key
						end
						break
					end
				end
			end
		end
	end
	return nil
end
local visCacheVal = setmetatable({}, { __mode = "k" })
local visCacheAt = setmetatable({}, { __mode = "k" })
local function visFast(o)
	local now = os.clock()
	local at = visCacheAt[o]
	if at ~= nil and (now - at) < 0.15 and visCacheVal[o] ~= nil then
		return visCacheVal[o]
	end
	local v = textReallyVisible(o)
	visCacheAt[o] = now
	visCacheVal[o] = v
	return v
end

local function countdownFrom(text)
	if type(text) ~= "string" or text == "" then
		return nil
	end
	local compact = string.gsub(string.upper(text), "%s+", "")
	local isTimer = (string.find(compact, "GOINGDOWN", 1, true) ~= nil)
		or (string.find(compact, "SECOND", 1, true) ~= nil)
		or (string.find(compact, "GOINGDOWNN", 1, true) ~= nil)
	if not isTimer then
		return nil
	end
	local m, s2 = string.match(compact, "(%d+):(%d%d)")
	if m ~= nil then
		return (tonumber(m) or 0) * 60 + (tonumber(s2) or 0)
	end
	local n = string.match(compact, "GOINGDOWNIN:?(%d+)")
	if n ~= nil then
		return tonumber(n)
	end
	local k = string.match(compact, "(%d+)SECOND")
	if k ~= nil then
		return tonumber(k)
	end
	return nil
end
local timerObjs = {}
local timerSeen = setmetatable({}, { __mode = "k" })
local function noteTimer(o)
	if not timerSeen[o] then
		timerSeen[o] = true
		timerObjs[#timerObjs + 1] = o
	end
end
local function uiCountdownSecs()
	if os.clock() - uiCandAt > 0.5 then
		refreshUiCandidates()
	end
	local best = nil
	for i = #timerObjs, 1, -1 do
		local o = timerObjs[i]
		if o == nil or o.Parent == nil then
			table.remove(timerObjs, i)
		else
			local okTxt, txt = pcall(function()
				return o.Text
			end)
			if okTxt and type(txt) == "string" and txt ~= "" then
				local sec = countdownFrom(txt)
				if sec ~= nil then
					if visFast(o) and (best == nil or sec < best) then
						best = sec
					end
				end
			end
		end
	end
	if best ~= nil then
		return best
	end
	local groups = nil
	for _, o in ipairs(uiCandidates) do
		if o.Parent ~= nil and not timerSeen[o] then
			local okTxt, txt = pcall(function()
				return o.Text
			end)
			if okTxt and type(txt) == "string" and txt ~= "" and string.find(txt, "%d") ~= nil then
				local sec = countdownFrom(txt)
				if sec ~= nil then
					noteTimer(o)
					if visFast(o) and (best == nil or sec < best) then
						best = sec
					end
				elseif (string.find(txt, ":") ~= nil or #txt <= 4) and visFast(o) then
					local par = o.Parent
					if par ~= nil then
						if groups == nil then
							groups = {}
						end
						local g = groups[par]
						if g == nil then
							g = {}
							groups[par] = g
						end
						g[#g + 1] = { obj = o, txt = txt }
					end
				end
			end
		end
	end
	if best ~= nil then
		return best
	end
	if groups ~= nil then
		for _, g in pairs(groups) do
			if #g > 1 then
				table.sort(g, function(a, b)
					local ax, bx = 0, 0
					pcall(function()
						ax = a.obj.AbsolutePosition.X
					end)
					pcall(function()
						bx = b.obj.AbsolutePosition.X
					end)
					return ax < bx
				end)
				local joined = ""
				for _, it in ipairs(g) do
					joined = joined .. it.txt
				end
				local sec = countdownFrom(joined)
				if sec ~= nil and (best == nil or sec < best) then
					best = sec
				end
			end
		end
	end
	return best
end

local uiAnyCache = { at = -1e9, val = nil }
local function uiEmergency()
	local now = os.clock()
	if now - uiAnyCache.at < 0.05 then
		return uiAnyCache.val
	end
	uiAnyCache.at = now
	uiAnyCache.val = nil
	if not CFG.EMERGENCY_BY_UI then
		return nil
	end
	local list = CFG.EMERGENCY_TEXTS
	if type(list) == "table" and #list > 0 then
		local hit = uiSaysAny(list)
		if hit ~= nil then
			uiAnyCache.val = tostring(hit)
			return uiAnyCache.val
		end
	end
	local at = tonumber(CFG.EMERGENCY_AT)
	if at ~= nil and at >= 0 then
		local sec = uiCountdownSecs()
		if sec ~= nil and sec <= at then
			uiAnyCache.val = "倒计时剩 " .. tostring(sec) .. " 秒"
			return uiAnyCache.val
		end
	end
	return nil
end
local uiFullCache = { at = -1e9, val = false }
local function uiFull()
	local now = os.clock()
	if now - uiFullCache.at < 0.05 then
		return uiFullCache.val
	end
	uiFullCache.at = now
	uiFullCache.val = uiSaysFull()
	return uiFullCache.val
end
local function invFull()
	if CFG.BAG_FULL_BY_UI and uiFull() then
		return true
	end
	if CFG.FULL_ONLY_BY_UI then
		return false
	end
	local used = readNum(LP, { "CarryUsage", "CarryUsed", "UsedCarry", "BackpackUsed" })
	local cap = readNum(LP, { "CarryCapacity", "CarryMax", "CarryLimit", "MaxSlots" })
	if used ~= nil and cap ~= nil and cap > 0 then
		return used >= cap
	end
	local maxn = tonumber(CFG.MAX_SLOTS) or 0
	if maxn <= 0 then
		return false
	end
	if cap ~= nil and cap > 0 then
		maxn = cap
	end
	return invCount() >= maxn
end
local function findContainer()
	for _, nm in ipairs(CFG.CONTAINER_NAMES) do
		local c = workspace:FindFirstChild(nm)
		if c ~= nil then
			return c
		end
	end
	for _, nm in ipairs(CFG.CONTAINER_NAMES) do
		local okFind, c = pcall(function()
			return workspace:FindFirstChild(nm, true)
		end)
		if okFind and c ~= nil then
			return c
		end
	end
	return nil
end
local giftContainerCache = { at = -1e9, inst = nil }
local giftHandled = setmetatable({}, { __mode = "k" })
local giftTries = setmetatable({}, { __mode = "k" })

local function itemValue(m)
	local key = CFG.VALUE_ATTR or "Value"
	local v = nil
	pcall(function()
		v = m:GetAttribute(key)
	end)
	if type(v) ~= "number" then
		v = nil
	end
	if v == nil then
		pcall(function()
			local inst = m:FindFirstChild(key, true)
			if inst ~= nil then
				local n = tonumber(inst.Value)
				if n ~= nil then
					v = n
				end
			end
		end)
	end
	return v
end

local function findGiftContainer()
	local now = os.clock()
	if now - giftContainerCache.at < 1 then
		return giftContainerCache.inst
	end
	giftContainerCache.at = now
	local name = CFG.GIFT_CONTAINER or "Gifts"
	local c = workspace:FindFirstChild(name)
	if c == nil then
		local ok, v = pcall(function()
			return workspace:FindFirstChild(name, true)
		end)
		c = ok and v or nil
	end
	giftContainerCache.inst = c
	return c
end

local function giftHasInteract(m)
	local info = interactCache[m]
	if info == nil then
		info = collectInteract(m)
		interactCache[m] = info
	end
	if info.isTool then
		return true
	end
	return (#info.prompts > 0) or (#info.clicks > 0)
end

local function findInteractableGift()
	local cont = findGiftContainer()
	if cont == nil then
		return nil
	end
	local key = string.lower(tostring(CFG.GIFT_NAME or "Gift"))
	local origin = Vector3.zero
	local chr = LP.Character
	if chr ~= nil then
		local hrp = chr:FindFirstChild("HumanoidRootPart")
		if hrp ~= nil then
			origin = hrp.Position
		end
	end
	local best = nil
	local bestD = math.huge
	local okList, kids = pcall(function()
		return cont:GetChildren()
	end)
	if not okList or type(kids) ~= "table" then
		return nil
	end
	for _, m in ipairs(kids) do
		if giftHandled[m] == nil then
			local okKind, kind = pcall(function()
				return m:IsA("Model") or m:IsA("BasePart")
			end)
			if okKind and kind and string.find(string.lower(tostring(m.Name)), key, 1, true) then
				local p = modelPos(m)
				if p ~= nil and giftHasInteract(m) then
					local d = (p - origin).Magnitude
					if d < bestD then
						best = m
						bestD = d
					end
				end
			end
		end
	end
	return best
end

local function resolvePath(root, path)
	if path == nil or path == "" then
		return root
	end
	local cur = root
	for seg in string.gmatch(path, "[^/\\]+") do
		if cur == nil then
			return nil
		end
		local nxt = nil
		local ok, v = pcall(function()
			return cur:FindFirstChild(seg, true)
		end)
		nxt = ok and v or nil
		if nxt == nil then
			local ok2, g = pcall(function()
				return workspace:FindFirstChild(seg, true)
			end)
			nxt = ok2 and g or nil
		end
		cur = nxt
	end
	return cur
end
local function instAABB(inst)
	local lo = nil
	local hi = nil
	local function acc(p, s)
		local a = p - s / 2
		local b = p + s / 2
		if lo == nil then
			lo = a
			hi = b
		else
			lo = Vector3.new(math.min(lo.X, a.X), math.min(lo.Y, a.Y), math.min(lo.Z, a.Z))
			hi = Vector3.new(math.max(hi.X, b.X), math.max(hi.Y, b.Y), math.max(hi.Z, b.Z))
		end
	end
	local okSelf, isPart = pcall(function()
		return inst:IsA("BasePart")
	end)
	if okSelf and isPart then
		acc(inst.Position, inst.Size)
	end
	local okList, list = pcall(function()
		return inst:GetDescendants()
	end)
	if okList and type(list) == "table" then
		for _, d in ipairs(list) do
			local okPart, isP = pcall(function()
				return d:IsA("BasePart")
			end)
			if okPart and isP then
				acc(d.Position, d.Size)
			end
		end
	end
	if lo == nil then
		return nil, nil
	end
	return lo, hi
end
local function measure(node)
	local okBB, bcf, bsz = pcall(function()
		return node:GetBoundingBox()
	end)
	if okBB and bcf ~= nil and bsz ~= nil then
		return bcf, bsz
	end
	local lo, hi = instAABB(node)
	if lo == nil or hi == nil then
		return nil, nil
	end
	return CFrame.new((lo + hi) / 2), hi - lo
end
local function mapCandidates()
	local t = {}
	local exact = workspace:FindFirstChild(CFG.MAP_NAME)
	if exact ~= nil then
		t[#t + 1] = exact
	end
	local ok, list = pcall(function()
		return workspace:GetDescendants()
	end)
	if ok and type(list) == "table" then
		for _, d in ipairs(list) do
			local okN, nm = pcall(function()
				return d.Name
			end)
			if okN and nm == CFG.MAP_NAME and d ~= exact then
				t[#t + 1] = d
			end
		end
	end
	return t
end
local function findMap()
	local cands = mapCandidates()
	local n = #cands
	if n == 0 then
		return nil, 0
	end
	if (CFG.MAP_PICK or "largest") ~= "largest" then
		return cands[1], n
	end
	local best = nil
	local bestArea = -1
	local tried = 0
	for _, c in ipairs(cands) do
		if tried >= 24 then
			break
		end
		tried = tried + 1
		local _, sz = measure(c)
		local area = 0
		if sz ~= nil then
			area = math.abs(sz.X) * math.abs(sz.Z)
		end
		if area > bestArea then
			best = c
			bestArea = area
		end
	end
	return best or cands[1], n
end
local mapCache = { at = -1e9, bounds = nil }
local mapDiag = "还没量"
local lastDiag = nil
local function setDiag(s)
	mapDiag = s
	if s ~= lastDiag then
		lastDiag = s
		pcall(function()
			print("[拾取] Map 范围：" .. s)
		end)
	end
end
local function mapXZBounds()
	local now = os.clock()
	if now - mapCache.at < 5 then
		return mapCache.bounds
	end
	mapCache.at = now
	mapCache.bounds = nil
	local margin = CFG.MAP_MARGIN or 0
	local r = CFG.MAP_RECT
	if type(r) == "table" and r.x ~= nil and r.z ~= nil and r.hw ~= nil and r.hd ~= nil then
		setDiag(string.format("手动矩形 中心(%0.1f, %0.1f) 半宽%0.1f 半深%0.1f", r.x, r.z, r.hw, r.hd))
		mapCache.bounds = { cf = CFrame.new(r.x, 0, r.z), size = Vector3.new(r.hw * 2, 1, r.hd * 2), margin = margin }
		return mapCache.bounds
	end
	local map, candN = findMap()
	if map == nil then
		setDiag("没找到 " .. tostring(CFG.MAP_NAME) .. " → 不排除任何东西")
		return nil
	end
	local node = map
	local label = "最大 Map"
	local target = CFG.MAP_TARGET
	if target ~= nil then
		local n = resolvePath(map, target)
		if n == nil then
			setDiag("Map 下没找到 " .. tostring(target) .. " → 暂时不排除")
			return nil
		end
		node = n
		label = tostring(target)
	end
	local cf, size = measure(node)
	if cf == nil or size == nil then
		setDiag(label .. " 量不出包围盒 → 暂时不排除")
		return nil
	end
	local limit = tonumber(CFG.MAP_SIZE_LIMIT) or 0
	if limit > 0 and math.max(size.X, size.Z) > limit then
		setDiag(string.format("%s 水平 %.0f×%.0f 超限 %d → 已停止排除（可在 MAP_TARGET 里填电梯子项名）", label, size.X, size.Z, limit))
		pcall(function()
			local names = {}
			for _, c in ipairs(node:GetChildren()) do
				if #names < 12 then
					local cf2, sz2 = measure(c)
					if sz2 ~= nil then
						names[#names + 1] = string.format("%s[%.0f×%.0f]", c.Name, sz2.X, sz2.Z)
					else
						names[#names + 1] = c.Name
					end
				end
			end
			print("[拾取] " .. label .. " 的子项：" .. table.concat(names, "  "))
		end)
		return nil
	end
	local prefix = label
	if target == nil then
		prefix = string.format("取最大 Map（同名%d个）", candN or 0)
	end
	setDiag(string.format("%s 水平 %.1f×%.1f 中心(%0.1f, %0.1f) 边距%+.1f", prefix, size.X, size.Z, cf.Position.X, cf.Position.Z, margin))
	mapCache.bounds = { cf = cf, size = size, margin = margin }
	return mapCache.bounds
end
local function insideMapXZ(pos, bounds)
	if pos == nil or bounds == nil then
		return false
	end
	local l = bounds.cf:PointToObjectSpace(pos)
	local m = bounds.margin
	return math.abs(l.X) <= bounds.size.X / 2 + m
		and math.abs(l.Z) <= bounds.size.Z / 2 + m
end
local function findDropRemote()
	local rem = RS:FindFirstChild("Remotes")
	if rem == nil then
		local okFind, v = pcall(function()
			return RS:FindFirstChild("Remotes", true)
		end)
		rem = okFind and v or nil
	end
	if rem == nil then
		return nil
	end
	local d = rem:FindFirstChild("Drop")
	if d == nil then
		local okFind, v = pcall(function()
			return rem:FindFirstChild("Drop", true)
		end)
		d = okFind and v or nil
	end
	return d
end
local lastDropSpot = nil
local function equippedTool()
	local ch = LP.Character
	if ch == nil then
		return nil
	end
	local ok, t = pcall(function()
		return ch:FindFirstChildOfClass("Tool")
	end)
	return ok and t or nil
end
local function backpackTools()
	local t = {}
	local bp = LP:FindFirstChild("Backpack")
	if bp ~= nil then
		for _, c in ipairs(bp:GetChildren()) do
			local okT, isT = pcall(function()
				return c:IsA("Tool")
			end)
			if okT and isT then
				t[#t + 1] = c
			end
		end
	end
	return t
end
local function hasItems()
	if equippedTool() ~= nil then
		return true
	end
	if #backpackTools() > 0 then
		return true
	end
	if invCount() > 0 then
		return true
	end
	if CFG.BAG_FULL_BY_UI then
		uiFullCache.at = -1e9
		if uiFull() then
			return true
		end
	end
	return false
end
local function itemsLeft()
	if equippedTool() ~= nil then
		return true
	end
	if #backpackTools() > 0 then
		return true
	end
	if invCount() > 0 then
		return true
	end
	return false
end
local function itemsCount()
	local n = invCount()
	if equippedTool() ~= nil then
		n = n + 1
	end
	return n
end

local function teleportToDropSpot(force)
	local map = findMap()
	if map == nil then
		return false
	end
	local path = CFG.DROP_SPOT
	if path == nil then
		path = CFG.MAP_CHILD
	end
	local spot = map
	if path ~= nil then
		local child = resolvePath(map, path)
		if child ~= nil then
			spot = child
		end
	end
	pcall(function()
		local full = spot:GetFullName()
		if full ~= lastDropSpot then
			lastDropSpot = full
			print("[拾取] 丢包点：" .. full)
		end
	end)
	local pos = modelPos(spot)
	if pos == nil then
		return false
	end
	local off = CFG.DROP_OFFSET or Vector3.new(0, 0, 0)
	local target = pos + off
	local tol = tonumber(CFG.DROP_ARRIVE_TOL) or 12.22
	local rect = nil
	do
		local okM, cf, size = pcall(measure, spot)
		if okM and cf ~= nil and size ~= nil then
			local inset = tonumber(CFG.DROP_ARRIVE_INSET) or 0
			local hw = (size.X / 2) - inset
			local hd = (size.Z / 2) - inset
			local cap = tonumber(CFG.DROP_RECT_MAX) or 40
			if hw > 0 and hd > 0 and hw <= cap and hd <= cap then
				rect = { cx = cf.Position.X, cz = cf.Position.Z, hw = hw, hd = hd }
			end
		end
	end
	local function here()
		local hrp = nil
		if LP.Character ~= nil then
			hrp = LP.Character:FindFirstChild("HumanoidRootPart")
		end
		if hrp == nil then
			return false
		end
		if rect ~= nil then
			local dx = math.abs(hrp.Position.X - rect.cx)
			local dz = math.abs(hrp.Position.Z - rect.cz)
			return dx <= rect.hw and dz <= rect.hd
		end
		return (hrp.Position - target).Magnitude <= tol
	end
	if (not force) and here() then
		return true
	end
	teleportTo(pos, CFG.DROP_OFFSET)
	local waitMax = tonumber(CFG.DROP_ARRIVE_WAIT) or 0.6
	if force then
		waitMax = tonumber(CFG.DROP_EACH_CONFIRM) or 0.12
	end
	local t0 = os.clock()
	while (os.clock() - t0) < waitMax do
		if here() then
			return true
		end
		task.wait(0.01)
	end
	return here()
end
local emergencyTick
local function findDown()
	local map = findMap()
	if map ~= nil then
		local node = nil
		if CFG.DOWN_PATH ~= nil then
			node = resolvePath(map, CFG.DOWN_PATH)
		end
		if node == nil then
			pcall(function()
				node = map:FindFirstChild("Down", true)
			end)
		end
		if node ~= nil then
			return node
		end
	end
	local ok, v = pcall(function()
		return workspace:FindFirstChild("Down", true)
	end)
	if ok and v ~= nil then
		return v
	end
	return nil
end
local lastDownAt = -1e9
local function pressDown()
	if uiCountdownSecs() ~= nil then
		return false, "有倒计时，先不按 Down"
	end
	local node = findDown()
	if node == nil then
		return false, "找不到 Down"
	end
	if CFG.DOWN_TELEPORT then
		local pos = modelPos(node)
		if pos == nil then
			return false, "Down 没有位置"
		end
		teleportTo(pos)
		task.wait(CFG.ARRIVE_WAIT + 0.05)
	end
	local times = math.max(tonumber(CFG.DOWN_PRESS) or 1, 1)
	for _ = 1, times do
		if emergencyTick() then
			break
		end
		interact(node)
		task.wait(0.06)
	end
	if CFG.DOWN_RETURN then
		teleportToDropSpot(true)
		task.wait(CFG.ARRIVE_WAIT + 0.05)
	end
	return true
end
local function dropAll()
	local drop = findDropRemote()
	if drop == nil then
		return false, "没有 Drop 远程", false
	end
	local arrived = teleportToDropSpot()
	if not arrived then
		for _ = 1, 2 do
			task.wait(0.05)
			arrived = teleportToDropSpot()
			if arrived then
				break
			end
		end
	end
	if not arrived then
		return false, "没确认到电梯，先不丢", false
	end
	local fired = 0
	local maxFire = math.max(tonumber(CFG.DROP_MAX) or 6, 1)
	local hasTools = (equippedTool() ~= nil) or (#backpackTools() > 0)
	local debugDrop = CFG.DEBUG_DROP
	if hasTools then
		local hum = nil
		if LP.Character ~= nil then
			hum = LP.Character:FindFirstChildOfClass("Humanoid")
		end
		local function hold(t)
			if t == nil then
				return nil
			end
			local chr = LP.Character
			if chr == nil then
				return nil
			end
			pcall(function()
				t.Parent = chr
			end)
			if t.Parent == chr then
				return t
			end
			if hum ~= nil then
				pcall(function()
					hum:EquipTool(t)
				end)
				local got = equippedTool()
				if got ~= nil then
					return got
				end
			end
			return nil
		end
		local tried = setmetatable({}, { __mode = "k" })
		local function pickNext()
			for _, t in ipairs(backpackTools()) do
				if not tried[t] then
					return t
				end
			end
			return nil
		end
		local stuck = 0
		local limit = maxFire + 2
		while fired < limit do
			if emergencyTick() then
				break
			end
			local cand = pickNext()
			if cand == nil then
				break
			end
			local stale = equippedTool()
			if stale ~= nil and stale ~= cand and tried[stale] then
				pcall(function()
					stale.Parent = LP.Backpack
				end)
			end
			local held = hold(cand)
			if held == nil then
				stuck = stuck + 1
				if stuck >= 2 then
					break
				end
				task.wait()
			else
				pcall(function()
					drop:FireServer(CFG.DROP_CFRAME)
				end)
				fired = fired + 1
				stuck = 0
				tried[held] = true
				if debugDrop then
					print(string.format("[丢包] 第 %d 刀 %s（流水线，不等消失）", fired, tostring(held.Name)))
				end
				local w = tonumber(CFG.DROP_BURST_WAIT) or 0
				if w > 0 then
					task.wait(w)
				end
			end
		end
		if CFG.DROP_SAFE_PASS then
			local guard = 0
			while guard < (maxFire + 2) do
				guard = guard + 1
				if emergencyTick() then
					break
				end
				local held = equippedTool()
				if held == nil then
					local any = nil
					for _, t in ipairs(backpackTools()) do
						any = t
						break
					end
					held = hold(any)
				end
				if held == nil then
					break
				end
				pcall(function()
					drop:FireServer(CFG.DROP_CFRAME)
				end)
				fired = fired + 1
				local grace = (tonumber(CFG.DROP_HOLD_WAIT) or 0.06)
				if #backpackTools() <= 1 then
					grace = (tonumber(CFG.DROP_LAST_WAIT) or 0.1)
				end
				local t0 = os.clock()
				if equippedTool() == held then
					task.wait()
				end
				while (os.clock() - t0) < grace and equippedTool() == held do
					task.wait()
				end
				if debugDrop then
					print(string.format("[丢包] 补漏第 %d 刀 %s：等 %.2fs %s",
						fired, tostring(held.Name), os.clock() - t0,
						(equippedTool() ~= held) and "已消失" or "仍未消失"))
				end
			end
		end
	else
		while fired < maxFire do
			if emergencyTick() then
				break
			end
			pcall(function()
				drop:FireServer(CFG.DROP_CFRAME)
			end)
			fired = fired + 1
			task.wait(CFG.DROP_WAIT)
		end
	end
	local cleared = not itemsLeft()
	if not cleared then
		local t0 = os.clock()
		while (os.clock() - t0) < (tonumber(CFG.DROP_CONFIRM_WAIT) or 0.6) do
			if not itemsLeft() then
				cleared = true
				break
			end
			task.wait()
		end
	end
	return true, fired, cleared
end
local running = false
local picked = 0
local excluded = 0
local phase = "待机"
local dropFails = 0
local emptyRounds = 0
local dropping = false
local leftCount = 0
local dropSessionAt = 0
local dropStall = 0
local dropGateUntil = 0
local lastHandledReset = 0
local handled = setmetatable({}, { __mode = "k" })
local tries = setmetatable({}, { __mode = "k" })
local paintRef = nil
local emergencyOn = false
local emergencySeenAt = 0
local emergencyStartAt = 0
emergencyTick = function()
	if not CFG.EMERGENCY_BY_UI then
		emergencyOn = false
		return false
	end
	local hit = uiEmergency()
	local now = os.clock()
	if hit ~= nil then
		if not emergencyOn then
			emergencyOn = true
			emergencyStartAt = now
			pcall(function()
				print("[拾取] 检测到电梯提示：" .. tostring(hit))
			end)
		end
		emergencySeenAt = now
	elseif emergencyOn and (now - emergencySeenAt) > (tonumber(CFG.EMERGENCY_CLEAR) or 1.2) then
		emergencyOn = false
	end
	if emergencyOn and (now - emergencyStartAt) > (tonumber(CFG.EMERGENCY_MAX) or 25) then
		emergencyOn = false
	end
	return emergencyOn
end
local function handleGift()
	if not CFG.GIFT_ON_SIGHT then
		return false
	end
	local didAny = false
	for _ = 1, 100 do
		if emergencyTick() then
			break
		end
		local gift = findInteractableGift()
		if gift == nil then
			break
		end
		local gp = modelPos(gift)
		if gp == nil then
			giftHandled[gift] = true
		else
			phase = "发现有礼物"
			if paintRef ~= nil then
				pcall(paintRef)
			end
			teleportTo(gp)
			task.wait(CFG.ARRIVE_WAIT)
			local rounds = math.max(tonumber(CFG.INTERACT_TRIES) or 6, 1)
			for _ = 1, rounds do
				if emergencyTick() then
					break
				end
				if gift.Parent == nil then
					break
				end
				interact(gift)
				if gift.Parent == nil then
					break
				end
				task.wait(tonumber(CFG.INTERACT_STEP) or 0.0178)
			end
			giftHandled[gift] = true
			didAny = true
			if gift.Parent == nil then
				phase = "礼物已开"
				if paintRef ~= nil then
					pcall(paintRef)
				end
			end
		end
	end
	if didAny then
		phase = "礼物已开"
		if paintRef ~= nil then
			pcall(paintRef)
		end
	end
	return didAny
end

local function loopStep()
	if os.clock() - lastHandledReset > (tonumber(CFG.HANDLED_RESET) or 20) then
		lastHandledReset = os.clock()
		handled = setmetatable({}, { __mode = "k" })
		tries = setmetatable({}, { __mode = "k" })
	end
	local chr = LP.Character
	local hum = nil
	if chr ~= nil then
		hum = chr:FindFirstChildOfClass("Humanoid")
	end
	if chr == nil or hum == nil then
		phase = "等待角色"
		task.wait(0.5)
	elseif emergencyTick() then
		if dropping then
			dropping = false
			dropGateUntil = 0
		end
		phase = "电梯要下去了，紧急返航"
		if paintRef ~= nil then
			pcall(paintRef)
		end
		teleportToDropSpot()
		task.wait(0.12)
	elseif handleGift() then
		task.wait(0.02)
	elseif (dropping or invFull()) and os.clock() >= dropGateUntil then
		if not dropping and not itemsLeft() and not invFull() then
			dropping = false
			phase = "身上是空的"
			task.wait(0.2)
		else
			if not dropping then
				dropping = true
				dropSessionAt = os.clock()
				dropStall = 0
			end
			phase = "回电梯丢包"
			if paintRef ~= nil then
				pcall(paintRef)
			end
			local before = itemsCount()
			local okDrop, info, cleared = dropAll()
			task.wait(0.02)
			if not okDrop then
				phase = tostring(info or "没有 Drop 远程")
				local overtime2 = (os.clock() - dropSessionAt) > (tonumber(CFG.DROP_SESSION_MAX) or 8)
				if overtime2 then
					dropping = false
					dropStall = 0
					dropFails = 0
					dropGateUntil = os.clock() + 3
				end
				task.wait(0.35)
			elseif cleared and not itemsLeft() then
				dropping = false
				dropFails = 0
				dropStall = 0
				phase = "全部丢完，继续拾取"
				task.wait(0.06)
			else
				local after = itemsCount()
				if after >= before then
					dropStall = dropStall + 1
				else
					dropStall = 0
				end
				local overtime = (os.clock() - dropSessionAt) > (tonumber(CFG.DROP_SESSION_MAX) or 8)
				if dropStall >= 2 or overtime then
					dropping = false
					dropStall = 0
					dropFails = 0
					dropGateUntil = os.clock() + 3
					phase = "有丢不掉的物品，先继续拾取"
					task.wait(0.3)
				else
					dropFails = dropFails + 1
					phase = "还有没丢完（已喊 " .. tostring(info) .. " 次）"
					if after < before then
						dropFails = 0
						task.wait(0.03)
					else
						task.wait(math.min(0.15 * dropFails, 1))
					end
				end
			end
		end
	else
		local cont = findContainer()
		local bounds = mapXZBounds()
		local list = {}
		local posCache = {}
		local skipped = 0
		if cont ~= nil then
			for _, m in ipairs(cont:GetChildren()) do
				local okKind, kind = pcall(function()
					return m:IsA("Model") or m:IsA("BasePart")
				end)
				if okKind and kind and handled[m] == nil then
					local p = modelPos(m)
					if p == nil then
						handled[m] = true
					elseif insideMapXZ(p, bounds) then
						skipped = skipped + 1
					else
						posCache[m] = p
						list[#list + 1] = m
					end
				end
			end
		end
		excluded = skipped
		leftCount = #list
		if #list == 0 then
			if cont == nil then
				phase = "找不到 Pickups"
			else
				phase = "等刷新"
			end
			emptyRounds = emptyRounds + 1
			local carry = hasItems()
			if CFG.RETURN_ON_EMPTY then
				if phase ~= "物品已拾取完，正在前往下一层" then
					phase = "物品已拾取完，正在前往下一层"
					if paintRef ~= nil then
						pcall(paintRef)
					end
				end
				teleportToDropSpot()
			end
			if carry and CFG.DROP_ON_EMPTY and emptyRounds >= (tonumber(CFG.EMPTY_ROUNDS) or 4) then
				emptyRounds = 0
				phase = "物品已拾取完，正在前往下一层"
				if paintRef ~= nil then
					pcall(paintRef)
				end
				local okD, _, cl = dropAll()
				if okD and not cl then
					dropping = true
					phase = "没丢完，继续丢"
				elseif okD then
					phase = "已回电梯并丢完"
				end
				task.wait(0.05)
			elseif (not carry) and CFG.DOWN_ON_EMPTY
				and emptyRounds >= (tonumber(CFG.DOWN_EMPTY_ROUNDS) or 3)
				and (os.clock() - lastDownAt) >= (tonumber(CFG.DOWN_COOLDOWN) or 6)
				and uiCountdownSecs() == nil then
				emptyRounds = 0
				lastDownAt = os.clock()
				phase = "物品已拾取完，正在前往下一层"
				if paintRef ~= nil then
					pcall(paintRef)
				end
				local okD, why = pressDown()
				if not okD then
					phase = tostring(why or "按 Down 失败")
				end
				task.wait(0.15)
			end
			task.wait(CFG.RETRY_WAIT)
		else
			emptyRounds = 0
			local hrp = chr:FindFirstChild("HumanoidRootPart")
			local origin = hrp ~= nil and hrp.Position or Vector3.zero
			local valueCache = {}
			if CFG.PICK_BY_VALUE then
				for _, m in ipairs(list) do
					valueCache[m] = itemValue(m)
				end
			end
			table.sort(list, function(a, b)
				if CFG.PICK_BY_VALUE then
					local va, vb = valueCache[a], valueCache[b]
					if va ~= nil and vb ~= nil and va ~= vb then
						return va > vb
					elseif va ~= nil and vb == nil then
						return true
					elseif va == nil and vb ~= nil then
						return false
					end
				end
				local pa, pb = posCache[a], posCache[b]
				if pa == nil then
					return false
				end
				if pb == nil then
					return true
				end
				return (pa - origin).Magnitude < (pb - origin).Magnitude
			end)
			for _, m in ipairs(list) do
				if not running then
					break
				end
				if dropping or invFull() then
					break
				end
				if emergencyTick() then
					break
				end
				local pos = posCache[m]
				if pos == nil or m.Parent == nil then
					handled[m] = true
				else
					phase = "拾取中"
					teleportTo(pos)
					task.wait(CFG.ARRIVE_WAIT)
					local okPick = false
					local rounds = math.max(tonumber(CFG.INTERACT_TRIES) or 6, 1)
					for _ = 1, rounds do
						if emergencyTick() then
							break
						end
						if insideMapXZ(pos, bounds) then
							break
						end
						if m.Parent == nil then
							okPick = true
							break
						end
						interact(m)
						if m.Parent == nil then
							okPick = true
							break
						end
						uiFullCache.at = -1e9
						if CFG.BAG_FULL_BY_UI and uiFull() then
							phase = "背包已满→回电梯丢"
							break
						end
						task.wait(tonumber(CFG.INTERACT_STEP) or 0.0178)
					end
					if okPick then
						picked = picked + 1
						uiFullCache.at = -1e9
					else
						tries[m] = (tries[m] or 0) + 1
						if tries[m] >= 3 then
							handled[m] = true
						end
					end
					if paintRef ~= nil and (picked % 2 == 0) then
						pcall(paintRef)
					end
					if CFG.BAG_FULL_BY_UI and uiFull() then
						break
					end
				end
			end
		end
	end
	if paintRef ~= nil then
		pcall(paintRef)
	end
	task.wait(0.012)
end
local function emergencyWatch()
	while true do
		task.wait(0.05)
		local ok, err = pcall(function()
			if not running then
				return
			end
			if emergencyTick() then
				teleportToDropSpot()
			end
		end)
		if not ok then
			pcall(function()
				print("[拾取] 看门线程出错：" .. tostring(err))
			end)
		end
	end
end
local function refreshCounts()
	local cont = findContainer()
	if cont == nil then
		return
	end
	local bounds = mapXZBounds()
	local excl, left = 0, 0
	for _, m in ipairs(cont:GetChildren()) do
		local okKind, kind = pcall(function()
			return m:IsA("Model") or m:IsA("BasePart")
		end)
		if okKind and kind and handled[m] == nil then
			local p = modelPos(m)
			if p ~= nil then
				if insideMapXZ(p, bounds) then
					excl = excl + 1
				else
					left = left + 1
				end
			end
		end
	end
	excluded = excl
	leftCount = left
end
local function statusWatch()
	while true do
		task.wait(tonumber(CFG.STATUS_REFRESH) or 0.178)
		local ok, err = pcall(function()
			refreshCounts()
			if paintRef ~= nil then
				paintRef()
			end
		end)
		if not ok then
			pcall(function()
				print("[拾取] 状态刷新出错：" .. tostring(err))
			end)
		end
	end
end
local function mainLoop()
	while true do
		if not running then
			task.wait(0.15)
		else
			local ok, err = pcall(loopStep)
			if not ok then
				phase = "运行出错，已跳过"
				pcall(function()
					print("[拾取] 循环出错：" .. tostring(err))
				end)
				task.wait(0.4)
			end
		end
	end
end
local function mount()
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
		return nil
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "AutoPickStandalone"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 9999
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = parent
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -12, 0, 12)
	panel.Size = UDim2.fromOffset(300, 95)
	panel.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	panel.BackgroundTransparency = 0.12
	panel.BorderSizePixel = 0
	panel.Parent = sg
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke")
	st.Thickness = 1
	st.Color = Color3.new(1, 1, 1)
	st.Transparency = 0.78
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = panel
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Position = UDim2.fromOffset(12, 6)
	title.Size = UDim2.new(1, -24, 0, 18)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextColor3 = Color3.fromRGB(206, 210, 222)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "自动拾取（可拖动）"
	title.Parent = panel
	local btn = Instance.new("TextButton")
	btn.Name = "Toggle"
	btn.Position = UDim2.fromOffset(12, 28)
	btn.Size = UDim2.new(1, -24, 0, 34)
	btn.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
	btn.BackgroundTransparency = 0.25
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.TextColor3 = Color3.fromRGB(176, 184, 200)
	btn.Text = "自动拾取:关"
	btn.Parent = panel
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Position = UDim2.fromOffset(12, 62)
	status.Size = UDim2.new(1, -24, 0, 30)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.Gotham
	status.TextSize = 11
	status.TextColor3 = Color3.fromRGB(150, 156, 172)
	status.TextWrapped = true
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.TextYAlignment = Enum.TextYAlignment.Top
	status.Text = "点上面的按钮开始 / 停止"
	status.Parent = panel
	local function paint()
		btn.Text = "自动拾取:" .. (running and "开" or "关")
		btn.TextColor3 = running and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(176, 184, 200)
		btn.BackgroundColor3 = running and Color3.fromRGB(26, 46, 38) or Color3.fromRGB(30, 33, 42)
		status.Text = "状态：" .. phase
			.. "\n电梯内物品: " .. tostring(excluded) .. "    剩余物品: " .. tostring(leftCount)
	end
	paintRef = paint
	btn.Activated:Connect(function()
		running = not running
		if running then
			picked = 0
			excluded = 0
			phase = "启动"
			handled = setmetatable({}, { __mode = "k" })
			tries = setmetatable({}, { __mode = "k" })
			dropping = false
			dropFails = 0
			emptyRounds = 0
			dropStall = 0
			dropGateUntil = 0
			pcall(function()
				print("[拾取] 已开启")
			end)
		else
			phase = "待机"
			pcall(function()
				print("[拾取] 已关闭")
			end)
			paint()
			if CFG.DROP_ON_STOP then
				task.spawn(function()
					if hasItems() then
						phase = "关闭→回电梯丢"
						pcall(paint)
						local okD, _, cl = dropAll()
						if okD then
							phase = cl and "已回电梯并丢完" or "回电梯了，没丢干净"
						else
							phase = "关闭：没有 Drop 远程"
						end
					else
						phase = "关闭→回电梯"
						pcall(paint)
						if teleportToDropSpot() then
							phase = "已回电梯"
						else
							phase = "回电梯失败（没找到丢点）"
						end
					end
					pcall(paint)
				end)
			end
		end
		paint()
	end)
	local dragging = false
	local dragStart = nil
	local startPos = nil
	title.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = panel.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not dragging or dragStart == nil or startPos == nil then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - dragStart
			panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	paint()
	return sg
end
mount()
task.spawn(mainLoop)
task.spawn(emergencyWatch)
task.spawn(statusWatch)
if CFG.AUTO_START then
	running = true
	phase = "启动"
	if paintRef ~= nil then
		pcall(paintRef)
	end
end
print("[拾取] 自动拾取独立版已加载")
