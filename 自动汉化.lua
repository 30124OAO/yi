--自动汉化
--脚本作者b站UID:647396778
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local P = Players.LocalPlayer
local PlayerGui = P:WaitForChild("PlayerGui")

local req = request or http_request
if type(req) ~= "function" then
	warn("执行器不支持 HTTP 请求，无法联网翻译")
	return
end

local MY_ENDPOINTS = {
	"https://calm-hat-1d2f.493766892.workers.dev/tb",
	"https://tran-2.493766892.workers.dev/tb",
	"https://30124oao.493766892.workers.dev/tb",
}
local MY_ENDPOINT = "https://calm-hat-1d2f.493766892.workers.dev/t"
local BATCH_SIZE = 1

local SPEED_BOOST = 1.38 * 1.78 * 1.6 * 1.38
local SCAN_STEP = 0.4 / SPEED_BOOST
local REQ_GAP = 0.12
local MAX_LEN = 3000

local GLOSS = {
	gold = "金币",
	golds = "金币",
	silver = "银币",
	coin = "金币",
	coins = "金币",
	cash = "现金",
	money = "金钱",
	gem = "宝石",
	gems = "宝石",
	diamond = "钻石",
	diamonds = "钻石",
	crystal = "水晶",
	crystals = "水晶",
	emerald = "绿宝石",
	ruby = "红宝石",
	ore = "矿石",
	ores = "矿石",
	coal = "煤炭",
	iron = "铁",
	copper = "铜",
	obsidian = "黑曜石",
	drill = "钻头",
	drills = "钻头",
	drilling = "钻探",
	dig = "挖",
	digging = "挖掘",
	hp = "生命",
	health = "生命值",
	damage = "伤害",
	dmg = "伤害",
	shield = "护盾",
	armor = "护甲",
	strength = "力量",
	speed = "速度",
	luck = "幸运",
	level = "等级",
	upgrade = "升级",
	upgrades = "升级",
	rebirth = "转生",
	prestige = "转生",
	rank = "排名",
	leaderboard = "排行榜",
	quest = "任务",
	quests = "任务",
	reward = "奖励",
	rewards = "奖励",
	claim = "领取",
	chest = "宝箱",
	chests = "宝箱",
	egg = "蛋",
	eggs = "蛋",
	hatch = "孵化",
	pet = "宠物",
	pets = "宠物",
	inventory = "背包",
	backpack = "背包",
	shop = "商店",
	buy = "购买",
	sell = "出售",
	slots = "槽位",
	boost = "加成",
	boosts = "加成",
	multiplier = "倍率",
	token = "代币",
	tokens = "代币",
	depth = "深度",
	layer = "层",
	tier = "阶段",
	zone = "区域",
	area = "区域",
	stage = "关卡",
	boss = "首领",
	enemy = "敌人",
	enemies = "敌人",
	codes = "兑换码",
	code = "兑换码",
	redeem = "兑换",
	daily = "每日",
	timer = "计时",
	settings = "设置",
	max = "最大",
	equip = "装备",
	unequip = "卸下",
	slot = "槽位",
	total = "总计",
	owned = "已拥有",
	locked = "未解锁",
	unlock = "解锁",
}

local GKEY = {}
for k, v in pairs(GLOSS) do
	GKEY[k] = v
end

local function glossify(s)
	local changed = false
	local out = string.gsub(s, "%a+", function(w)
		local v = GKEY[string.lower(w)]
		if v then
			changed = true
			return v
		end
		return w
	end)
	if not changed then
		return s
	end
	return out
end

local function cleanResult(txt)
	txt = string.gsub(txt, "%s+", " ")
	txt = string.gsub(txt, "^%s*(.-)%s*$", "%1")
	for _ = 1, 4 do
		txt = string.gsub(txt, "([\228-\233][\128-\191][\128-\191])%s+([\228-\233])", "%1%2")
	end
	txt = string.gsub(txt, "%s+([，。！？；：、）】》])", "%1")
	txt = string.gsub(txt, "([（【《])%s+", "%1")
	return txt
end

local CACHE = {}
local QUEUE = {}
local QUEUED = {}
local running = false
local ATTEMPTS = {}
local GAVE_UP = {}
local MAX_TRIES = 2
local throttleUntil = 0

local MAX_SPEED = 38
local speed = 20
local function reqGap()
	if os.clock() < throttleUntil then
		return 0.6
	end
	return (MAX_SPEED + 1 - speed) * 0.12 / SPEED_BOOST
end

local function urlEnc(s)
	return (string.gsub(s, "[^%w%-%._~]", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end

local function hasCJK(s)
	return string.find(s, "[\228-\233]") ~= nil
end

local function looksLikeIdentifier(s)
	if string.find(s, " ") then
		return false
	end
	if string.find(s, "%d") then
		return true
	end
	if string.find(s, "_") then
		return true
	end
	return false
end

local function looksBroken(s)
	if type(s) ~= "string" then
		return false
	end
	if string.find(s, "[\228-\233][\128-\191][\128-\191][a-z]") then
		return true
	end
	if string.find(s, "[a-z][\228-\233][\128-\191][\128-\191]") then
		return true
	end
	return false
end

local lastErr = ""
local failCount = 0

local function gtxTranslate(host, text)
	local url = "https://" .. host .. "/translate_a/single?client=gtx&sl=en&tl=zh-CN&dt=t&q=" .. urlEnc(text)
	local ok, res = pcall(req, {
		Url = url,
		Method = "GET",
		Headers = { ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)" },
	})
	if not ok then
		return nil, "请求异常"
	end
	if type(res) ~= "table" then
		return nil, "无返回"
	end
	if res.StatusCode ~= 200 then
		return nil, "HTTP " .. tostring(res.StatusCode)
	end
	local ok2, data = pcall(function()
		return HttpService:JSONDecode(res.Body)
	end)
	if not ok2 or type(data) ~= "table" or type(data[1]) ~= "table" then
		return nil, "解析失败"
	end
	local parts = {}
	for _, seg in ipairs(data[1]) do
		if type(seg) == "table" and type(seg[1]) == "string" then
			table.insert(parts, seg[1])
		end
	end
	local out = table.concat(parts)
	if out == "" then
		return nil, "空结果"
	end
	out = cleanResult(out)
	if looksBroken(out) then
		return nil, "半中半英"
	end
	if not hasCJK(out) or out == text then
		return nil, "未翻译"
	end
	return out, nil
end

local function myMemoryTranslate(text)
	local url = "https://api.mymemory.translated.net/get?q=" .. urlEnc(text) .. "&langpair=en|zh-CN"
	local ok, res = pcall(req, { Url = url, Method = "GET" })
	if not ok or type(res) ~= "table" or res.StatusCode ~= 200 then
		return nil, "备份接口不可用"
	end
	local ok2, data = pcall(function()
		return HttpService:JSONDecode(res.Body)
	end)
	if not ok2 or type(data) ~= "table" or type(data.responseData) ~= "table" then
		return nil, "备份解析失败"
	end
	local out = data.responseData.translatedText
	if type(out) ~= "string" or out == "" then
		return nil, "备份空结果"
	end
	out = cleanResult(out)
	if looksBroken(out) then
		return nil, "半中半英"
	end
	if not hasCJK(out) or out == text then
		return nil, "未翻译"
	end
	return out, nil
end

-- 走自建 Worker：约定返回 {ok=true, text="译文"}
local function myApiTranslate(text, endpoint)
	local ep = endpoint or MY_ENDPOINT
	if ep == nil or ep == "" then
		return nil, "未配置自建接口"
	end
	local url = ep .. "?sl=en&tl=zh-CN&q=" .. urlEnc(text)
	local ok, res = pcall(req, {
		Url = url,
		Method = "GET",
		Headers = { ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)" },
	})
	if not ok then
		return nil, "自建请求异常"
	end
	if type(res) ~= "table" then
		return nil, "自建无返回"
	end
	if res.StatusCode ~= 200 then
		return nil, "自建 HTTP " .. tostring(res.StatusCode)
	end
	local ok2, data = pcall(function()
		return HttpService:JSONDecode(res.Body)
	end)
	if not ok2 or type(data) ~= "table" then
		return nil, "自建解析失败"
	end
	local out = data.text
	-- 兼容 Worker 返回 Google 原始结构的情况（{ok=true, data=...}）
	if type(out) ~= "string" or out == "" then
		local d = data.data
		if type(d) == "table" and type(d[1]) == "table" then
			local parts = {}
			for _, seg in ipairs(d[1]) do
				if type(seg) == "table" and type(seg[1]) == "string" then
					table.insert(parts, seg[1])
				end
			end
			out = table.concat(parts)
		end
	end
	if type(out) ~= "string" or out == "" then
		return nil, "自建空结果"
	end
	out = cleanResult(out)
	if looksBroken(out) then
		return nil, "半中半英"
	end
	if not hasCJK(out) or out == text then
		return nil, "自建未翻译"
	end
	return out, nil
end

-- 批量走自建接口（POST JSON，无 URL 长度限制，一次最多 BATCH_SIZE 条）
local epIndex = 1
local epBad = {}
local function nextEndpoint()
	local n = #MY_ENDPOINTS
	if n == 0 then
		return nil
	end
	for _ = 1, n do
		local url = MY_ENDPOINTS[epIndex]
		epIndex = (epIndex % n) + 1
		if url and url ~= "" and not epBad[url] then
			return url
		end
	end
	return nil
end

local function myBatchTranslate(texts)
	local url = nextEndpoint()
	if url == nil or #texts == 0 then
		return nil
	end
	local list = {}
	local back = {}
	for i, t in ipairs(texts) do
		if i > BATCH_SIZE then
			break
		end
		local g = glossify(t)
		table.insert(list, g)
		back[g] = t
	end
	local okBody, body = pcall(function()
		return HttpService:JSONEncode({ q = list, sl = "en", tl = "zh-CN" })
	end)
	if not okBody or type(body) ~= "string" then
		return nil
	end
	local ok, res = pcall(req, {
		Url = url,
		Method = "POST",
		Headers = {
			["Content-Type"] = "application/json",
			["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)",
		},
		Body = body,
	})
	if not ok or type(res) ~= "table" or res.StatusCode ~= 200 then
		-- 这个接口坏了就暂时不用它，其他接口顶上
		epBad[url] = true
		return nil
	end
	local ok2, data = pcall(function()
		return HttpService:JSONDecode(res.Body)
	end)
	if not ok2 or type(data) ~= "table" or type(data.items) ~= "table" then
		return nil
	end
	local out = {}
	for _, it in ipairs(data.items) do
		if type(it) == "table" and type(it.q) == "string" and type(it.text) == "string" and it.text ~= "" then
			local orig = back[it.q] or it.q
			out[orig] = cleanResult(it.text)
		end
	end
	return out
end

local function apiTranslate(text)
	-- 先把术语换成固定译名（Gold→金币），整句其余部分仍交给在线接口
	local src = glossify(text)
	-- 直连最快：手机直打 Google，少一跳；直连失败才绕自建 Worker
	local zh, err = gtxTranslate("translate.googleapis.com", src)
	if zh then
		return zh
	end
	lastErr = err or "未知"

	zh, err = myApiTranslate(src)
	if zh then
		return zh
	end
	lastErr = err or lastErr

	zh, err = gtxTranslate("translate.google.com", src)
	if zh then
		return zh
	end
	lastErr = err or lastErr
	zh, err = myMemoryTranslate(src)
	if zh then
		return zh
	end
	lastErr = lastErr .. " / " .. (err or "备份失败")
	return nil
end

local zRank

local function enqueue(text, visible, obj)
	if QUEUED[text] or CACHE[text] or GAVE_UP[text] then
		return
	end
	QUEUED[text] = true
	local pr = 0
	if obj then
		local ok, v = pcall(zRank, obj)
		if ok and type(v) == "number" then
			pr = v
		end
	end
	table.insert(QUEUE, { t = text, p = pr, vis = visible and true or false })
end

local function popBest()
	local bi, bp = nil, -1
	for i, e in ipairs(QUEUE) do
		local score = e.p + (e.vis and 1e9 or 0)
		if score > bp then
			bp = score
			bi = i
		end
	end
	if bi == nil then
		return nil
	end
	local e = table.remove(QUEUE, bi)
	return e and e.t or nil
end

local function getRoots()
	local roots = { PlayerGui }
	local function add(inst)
		if typeof(inst) ~= "Instance" then
			return
		end
		for _, r in ipairs(roots) do
			if r == inst then
				return
			end
		end
		table.insert(roots, inst)
	end

	pcall(function()
		if gethui then
			add(gethui())
		end
		if get_hidden_gui then
			add(get_hidden_gui())
		end
	end)

	pcall(function()
		add(game:GetService("CoreGui"))
	end)

	pcall(function()
		if getgenv and getgenv().getgui then
			add(getgenv().getgui())
		end
	end)
	return roots
end

local NODE_LIMIT = 15000

local function walk(root, cb, depth, budget)
	if depth > 14 or budget.n > NODE_LIMIT then
		return
	end
	local ok, kids = pcall(function()
		return root:GetChildren()
	end)
	if not ok or type(kids) ~= "table" then
		return
	end
	for _, obj in ipairs(kids) do
		budget.n = budget.n + 1
		pcall(cb, obj)
		walk(obj, cb, depth + 1, budget)
	end
end

local function forEachObject(cb)
	for _, root in ipairs(getRoots()) do
		walk(root, cb, 0, { n = 0 })
	end
end

local rangeMode = "current"
local rangeChosen = true
local PREEXIST = setmetatable({}, { __mode = "k" })

local mode = "auto"
local modeChosen = false
local SCRIPT_ROOT = {}
local GAME_ROOT = {}
local CoreGuiRef = nil
pcall(function()
	CoreGuiRef = game:GetService("CoreGui")
end)

for _, child in ipairs(PlayerGui:GetChildren()) do
	if child:IsA("LayerCollector") then
		GAME_ROOT[child] = true
	end
end

PlayerGui.DescendantAdded:Connect(function(obj)
	if obj:IsA("LayerCollector") then
		SCRIPT_ROOT[obj] = true
	end
end)

for _, root in ipairs(getRoots()) do
	pcall(function()
		for _, c in ipairs(root:GetChildren()) do
			if c:IsA("LayerCollector") then
				PREEXIST[c] = true
			end
		end
	end)
end

pcall(function()
	if gethui then
		local h = gethui()
		if typeof(h) == "Instance" then
			SCRIPT_ROOT[h] = true
		end
	end
end)

local NATIVE_NAMES = {
	RobloxGui = true, Chat = true, PlayerList = true, BubbleChat = true,
	NotificationRoot = true, PermissionRequestPrompt = true, TouchGui = true,
	TenFootInterface = true, StartPage = true, InGameMenu = true, TopBarApp = true,
}

local function isRobloxNative(obj)
	local cur = obj
	while cur and cur ~= game do
		if CoreGuiRef and cur.Parent == CoreGuiRef and NATIVE_NAMES[cur.Name] then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function isScriptUI(obj)
	local cur = obj
	local underRobloxGui = false
	while cur and cur ~= game do
		if CoreGuiRef and cur == CoreGuiRef then
			return not underRobloxGui
		end
		if CoreGuiRef and cur.Name == "RobloxGui" and cur.Parent == CoreGuiRef then
			underRobloxGui = true
		end
		if SCRIPT_ROOT[cur] then
			return true
		end
		if GAME_ROOT[cur] then
			return false
		end
		cur = cur.Parent
	end
	return false
end

local function modeAllows(obj)
	if mode == "auto" or not modeChosen then
		return true
	end
	local isScript = isScriptUI(obj)
	if mode == "script" then
		return isScript
	end
	if mode == "game" then
		return not isScript
	end
	return true
end

zRank = function(obj)
	local rank = 0
	local z = 0
	local cur = obj
	while cur and cur ~= game do
		if cur:IsA("LayerCollector") then
			local ok, d = pcall(function()
				return cur.DisplayOrder
			end)
			if ok and type(d) == "number" then
				rank = math.max(rank, d)
			end
		elseif cur:IsA("GuiObject") then
			local ok, zi = pcall(function()
				return cur.ZIndex
			end)
			if ok and type(zi) == "number" then
				z = z + zi * 0.001
			end
		end
		cur = cur.Parent
	end
	return rank * 1000 + z
end

local isOnScreen

local function isNewUI(obj)
	local cur = obj
	while cur and cur ~= game do
		if PREEXIST[cur] then
			return false
		end
		if SCRIPT_ROOT[cur] then
			return true
		end
		cur = cur.Parent
	end

	return true
end

local function rangeAllows(obj)
	if rangeMode == "all" or not rangeChosen then
		return true
	end
	if rangeMode == "current" then
		return isOnScreen(obj)
	end
	if rangeMode == "later" then
		return isNewUI(obj)
	end
	return true
end

isOnScreen = function(obj)
	local cur = obj
	while cur and cur ~= game do
		if cur:IsA("GuiObject") then
			if not cur.Visible then
				return false
			end
		elseif cur:IsA("LayerCollector") then
			if cur.Enabled == false then
				return false
			end
		end
		cur = cur.Parent
	end
	local ok, pos, size, vp = pcall(function()
		local cam = workspace.CurrentCamera
		return obj.AbsolutePosition, obj.AbsoluteSize, (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
	end)
	if not ok then
		return true
	end
	if size.X <= 0 or size.Y <= 0 then
		return false
	end
	return (pos.X + size.X) > 0 and (pos.Y + size.Y) > 0 and pos.X < vp.X and pos.Y < vp.Y
end

local function applyText(obj)
	local t = obj.Text
	if t == "" then
		return
	end
	if isRobloxNative(obj) then
		return
	end
	if not modeAllows(obj) then
		return
	end
	if not rangeAllows(obj) then
		return
	end
	if obj:GetAttribute("ZH_Last") == t then
		return
	end

	local key = string.gsub(t, "%s+", " ")
	key = string.gsub(key, "^%s*(.-)%s*$", "%1")

	local zh = CACHE[key]
	if zh ~= nil and looksBroken(zh) then
		zh = nil
	end

	if zh == nil then
		if #key >= 2 and #key <= MAX_LEN and not hasCJK(key) and string.find(key, "%a")
			and not looksLikeIdentifier(key) then
			enqueue(key, isOnScreen(obj), obj)
		end
		return
	end
	if zh ~= t then
		if obj:GetAttribute("ZH_Orig") == nil then
			obj:SetAttribute("ZH_Orig", t)
		end
		obj:SetAttribute("ZH_Last", zh)
		obj.Text = zh
	end
end

local hooked = setmetatable({}, { __mode = "k" })

local function hook(obj)
	if hooked[obj] then
		return
	end
	hooked[obj] = true
	local conn
	local ok = pcall(function()
		conn = obj:GetPropertyChangedSignal("Text"):Connect(function()
			if not running then
				return
			end
			local t = obj.Text
			if t == "" or obj:GetAttribute("ZH_Last") == t then
				return
			end
			pcall(applyText, obj)
		end)
	end)
	if not ok then
		hooked[obj] = nil
	end
end

local knownSet = {}
local knownList = {}

local function isTextObj(obj)
	return obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")
end

local function scanAll()
	forEachObject(function(obj)
		if isTextObj(obj) then
			if not knownSet[obj] then
				knownSet[obj] = true
				table.insert(knownList, obj)
				hook(obj)
				pcall(applyText, obj)
			else
				hook(obj)
			end
		end
	end)
end

local function registerText(obj)
	if not obj:IsA("TextLabel") and not obj:IsA("TextButton") and not obj:IsA("TextBox") then
		return
	end
	if not knownSet[obj] then
		knownSet[obj] = true
		table.insert(knownList, obj)
	end
	hook(obj)
	if running then
		pcall(applyText, obj)
	end
end

-- 新界面冒出来时直接登记，不用再整棵树重扫
PlayerGui.DescendantAdded:Connect(function(obj)
	if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
		task.defer(function()
			registerText(obj)
		end)
	end
end)

local function scanBillboardTree(root)
	local ok, list = pcall(function()
		return root:GetDescendants()
	end)
	if not ok or type(list) ~= "table" then
		return
	end
	for _, d in ipairs(list) do
		if d:IsA("BillboardGui") then
			local ok2, kids = pcall(function()
				return d:GetDescendants()
			end)
			if ok2 and type(kids) == "table" then
				for _, k in ipairs(kids) do
					registerText(k)
				end
			end
		end
	end
end

local function scanNameplates()
	for _, plr in ipairs(Players:GetPlayers()) do
		local chr = plr.Character
		if chr then
			scanBillboardTree(chr)
		end
	end

	local ok, kids = pcall(function()
		return workspace:GetChildren()
	end)
	if ok and type(kids) == "table" then
		for _, c in ipairs(kids) do
			if c:IsA("BillboardGui") then
				scanBillboardTree(c)
			end
		end
	end
end

workspace.DescendantAdded:Connect(function(obj)
	if obj:IsA("BillboardGui") then
		task.defer(function()
			scanBillboardTree(obj)
		end)
	end
end)

-- 只套已有缓存，不发请求：重新开启时先把整屏一次性变中文，不用等网络
local function applyCachedOnly()
	for _, obj in ipairs(knownList) do
		local t = obj.Text
		if t ~= "" and obj:GetAttribute("ZH_Last") ~= t then
			local key = string.gsub(t, "%s+", " ")
			key = string.gsub(key, "^%s*(.-)%s*$", "%1")
			local zh = CACHE[key]
			if zh ~= nil and not looksBroken(zh) and zh ~= t then
				if obj:GetAttribute("ZH_Orig") == nil then
					obj:SetAttribute("ZH_Orig", t)
				end
				obj:SetAttribute("ZH_Last", zh)
				pcall(function()
					obj.Text = zh
				end)
			end
		end
	end
end

local function fastPass()
	for i = #knownList, 1, -1 do
		local obj = knownList[i]
		if not obj.Parent then
			knownSet[obj] = nil
			table.remove(knownList, i)
		end
	end
	for _, obj in ipairs(knownList) do
		pcall(applyText, obj)
	end
end

local function restoreAll()
	local function restoreOne(obj)
		if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
			local orig = obj:GetAttribute("ZH_Orig")
			if orig ~= nil then
				pcall(function()
					obj.Text = orig
				end)
				pcall(function()
					obj:SetAttribute("ZH_Orig", nil)
					obj:SetAttribute("ZH_Last", nil)
				end)
			end
		end
	end
	for _, obj in ipairs(knownList) do
		restoreOne(obj)
	end
	forEachObject(restoreOne)
end

local gui = Instance.new("ScreenGui")
gui.Name = "汉化控制"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 50
gui.Parent = PlayerGui

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(190, 168)
panel.Position = UDim2.new(0, 10, 0, 10)
panel.BackgroundColor3 = Color3.fromRGB(26, 26, 30)
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui
local pc = Instance.new("UICorner")
pc.CornerRadius = UDim.new(0, 8)
pc.Parent = panel

local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 22)
bar.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
bar.BorderSizePixel = 0
bar.Parent = panel
local bc = Instance.new("UICorner")
bc.CornerRadius = UDim.new(0, 8)
bc.Parent = bar

local barTitle = Instance.new("TextLabel")
barTitle.BackgroundTransparency = 1
barTitle.Size = UDim2.new(1, -34, 1, 0)
barTitle.Position = UDim2.fromOffset(8, 0)
barTitle.Font = Enum.Font.GothamBold
barTitle.TextSize = 11
barTitle.TextColor3 = Color3.fromRGB(235, 235, 240)
barTitle.TextXAlignment = Enum.TextXAlignment.Left
barTitle.Text = "汉化"
barTitle.Parent = bar

local collapseBtn = Instance.new("TextButton")
collapseBtn.Size = UDim2.fromOffset(14, 16)
collapseBtn.Position = UDim2.new(1, -42, 0, 3)
collapseBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
collapseBtn.Font = Enum.Font.GothamBold
collapseBtn.TextSize = 10
collapseBtn.TextColor3 = Color3.fromRGB(235, 235, 240)
collapseBtn.Text = "—"
collapseBtn.Parent = bar
Instance.new("UICorner", collapseBtn).CornerRadius = UDim.new(0, 4)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(20, 16)
closeBtn.Position = UDim2.new(1, -24, 0, 3)
closeBtn.BackgroundColor3 = Color3.fromRGB(110, 42, 42)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 10
closeBtn.TextColor3 = Color3.fromRGB(255, 230, 230)
closeBtn.Text = "×"
closeBtn.Parent = bar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 4)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -12, 0, 24)
toggleBtn.Position = UDim2.fromOffset(6, 26)
toggleBtn.BackgroundColor3 = Color3.fromRGB(90, 70, 45)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 11
toggleBtn.TextColor3 = Color3.fromRGB(225, 255, 225)
toggleBtn.Text = "开始翻译"
toggleBtn.Parent = panel
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 4)

local sliderLabel = Instance.new("TextLabel")
sliderLabel.BackgroundTransparency = 1
sliderLabel.Size = UDim2.new(1, -12, 0, 14)
sliderLabel.Position = UDim2.fromOffset(6, 82)
sliderLabel.Font = Enum.Font.GothamBold
sliderLabel.TextSize = 10
sliderLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
sliderLabel.TextXAlignment = Enum.TextXAlignment.Left
sliderLabel.Text = "速度 20 / 38"
sliderLabel.Parent = panel

local track = Instance.new("Frame")
track.Size = UDim2.new(1, -12, 0, 14)
track.Position = UDim2.fromOffset(6, 96)
track.BackgroundColor3 = Color3.fromRGB(48, 48, 56)
track.BorderSizePixel = 0
track.Active = true
track.Parent = panel
Instance.new("UICorner", track).CornerRadius = UDim.new(0, 7)

local fill = Instance.new("Frame")
fill.Size = UDim2.new(19 / 37, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(70, 140, 95)
fill.BorderSizePixel = 0
fill.Parent = track
Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 7)

local knob = Instance.new("Frame")
knob.AnchorPoint = Vector2.new(0.5, 0.5)
knob.Size = UDim2.fromOffset(14, 14)
knob.Position = UDim2.new(19 / 37, 0, 0.5, 0)
knob.BackgroundColor3 = Color3.fromRGB(225, 225, 232)
knob.BorderSizePixel = 0
knob.ZIndex = 3
knob.Parent = track
Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

local sliding = false

local function setSpeed(v)
	v = math.clamp(math.floor(v + 0.5), 1, MAX_SPEED)
	speed = v
	local a = (v - 1) / (MAX_SPEED - 1)
	fill.Size = UDim2.new(a, 0, 1, 0)
	knob.Position = UDim2.new(a, 0, 0.5, 0)
	sliderLabel.Text = "速度 " .. v .. " / " .. MAX_SPEED
end

local function alphaFromX(x)
	local abs, size = track.AbsolutePosition, track.AbsoluteSize
	if size.X <= 0 then
		return 0
	end
	return math.clamp((x - abs.X) / size.X, 0, 1)
end

track.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		sliding = true
		setSpeed(alphaFromX(input.Position.X) * (MAX_SPEED - 1) + 1)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not sliding then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	if input.UserInputState ~= Enum.UserInputState.Change and input.UserInputState ~= Enum.UserInputState.Begin then
		sliding = false
		return
	end
	setSpeed(alphaFromX(input.Position.X) * (MAX_SPEED - 1) + 1)
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		sliding = false
	end
end)

local MODE_LABEL = { auto = "自动", script = "脚本UI", game = "游戏UI" }

local modeBtn = Instance.new("TextButton")
modeBtn.Size = UDim2.fromOffset(110, 24)
modeBtn.Position = UDim2.fromOffset(6, 54)
modeBtn.BackgroundColor3 = Color3.fromRGB(55, 62, 85)
modeBtn.Font = Enum.Font.GothamBold
modeBtn.TextSize = 9
modeBtn.TextTruncate = Enum.TextTruncate.AtEnd
modeBtn.TextColor3 = Color3.fromRGB(225, 228, 240)
modeBtn.Text = "选择模式：自动"
modeBtn.ZIndex = 2
modeBtn.Parent = panel
Instance.new("UICorner", modeBtn).CornerRadius = UDim.new(0, 4)

local rangeBtn = Instance.new("TextButton")
rangeBtn.Size = UDim2.fromOffset(66, 24)
rangeBtn.Position = UDim2.fromOffset(118, 54)
rangeBtn.BackgroundColor3 = Color3.fromRGB(52, 84, 66)
rangeBtn.Font = Enum.Font.GothamBold
rangeBtn.TextSize = 8
rangeBtn.TextColor3 = Color3.fromRGB(228, 224, 240)
rangeBtn.Text = "范围：当前页面"
rangeBtn.ZIndex = 2
rangeBtn.Parent = panel
Instance.new("UICorner", rangeBtn).CornerRadius = UDim.new(0, 4)

local modeList = Instance.new("Frame")
modeList.Size = UDim2.new(1, -12, 0, 66)
modeList.Position = UDim2.fromOffset(6, 80)
modeList.BackgroundColor3 = Color3.fromRGB(34, 36, 44)
modeList.BorderSizePixel = 0
modeList.Visible = false
modeList.ZIndex = 20
modeList.Parent = panel
Instance.new("UICorner", modeList).CornerRadius = UDim.new(0, 4)

local function chooseMode(key)
	mode = key
	modeChosen = true
	modeBtn.Text = "选择模式：" .. MODE_LABEL[key]
	modeList.Visible = false
	restoreAll()
	scanAll()
	updateStatus()
end

local modeKeys = { "auto", "script", "game" }
for i, key in ipairs(modeKeys) do
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, 0, 0, 22)
	row.Position = UDim2.fromOffset(0, (i - 1) * 22)
	row.BackgroundColor3 = Color3.fromRGB(34, 36, 44)
	row.BorderSizePixel = 0
	row.AutoButtonColor = true
	row.Font = Enum.Font.GothamBold
	row.TextSize = 11
	row.TextColor3 = Color3.fromRGB(220, 222, 232)
	row.Text = MODE_LABEL[key]
	row.ZIndex = 21
	row.Parent = modeList
	row.MouseButton1Click:Connect(function()
		chooseMode(key)
	end)
end

local RANGE_LABEL = { all = "全部", current = "当前页面", later = "之后出现" }

local rangeList = Instance.new("Frame")
rangeList.Size = UDim2.fromOffset(130, 66)
rangeList.Position = UDim2.fromOffset(54, 80)
rangeList.BackgroundColor3 = Color3.fromRGB(34, 36, 44)
rangeList.BorderSizePixel = 0
rangeList.Visible = false
rangeList.ZIndex = 22
rangeList.Parent = panel
Instance.new("UICorner", rangeList).CornerRadius = UDim.new(0, 4)

local function chooseRange(key)
	rangeMode = key
	rangeChosen = true
	rangeList.Visible = false
	rangeBtn.Text = "范围：" .. RANGE_LABEL[key]
	restoreAll()
	scanAll()
	updateStatus()
end

for i, key in ipairs({ "all", "current", "later" }) do
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, 0, 0, 22)
	row.Position = UDim2.fromOffset(0, (i - 1) * 22)
	row.BackgroundColor3 = Color3.fromRGB(34, 36, 44)
	row.BorderSizePixel = 0
	row.Font = Enum.Font.GothamBold
	row.TextSize = 10
	row.TextColor3 = Color3.fromRGB(220, 222, 232)
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.Text = "  " .. RANGE_LABEL[key]
	row.ZIndex = 23
	row.Parent = rangeList
	row.MouseButton1Click:Connect(function()
		chooseRange(key)
	end)
end
rangeBtn.MouseButton1Click:Connect(function()
	rangeList.Visible = not rangeList.Visible
	if rangeList.Visible then
		modeList.Visible = false
	end
end)

modeBtn.MouseButton1Click:Connect(function()
	modeList.Visible = not modeList.Visible
	if modeList.Visible then
		rangeList.Visible = false
	end
end)

local clearBtn = Instance.new("TextButton")
clearBtn.Size = UDim2.new(1, -12, 0, 24)
clearBtn.Position = UDim2.fromOffset(6, 118)
clearBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 64)
clearBtn.Font = Enum.Font.GothamBold
clearBtn.TextSize = 11
clearBtn.TextColor3 = Color3.fromRGB(225, 225, 232)
clearBtn.Text = "清除缓存"
clearBtn.Parent = panel
Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 4)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Size = UDim2.new(1, -12, 0, 16)
status.Position = UDim2.fromOffset(6, 146)
status.Font = Enum.Font.Gotham
status.TextSize = 10
status.TextColor3 = Color3.fromRGB(150, 150, 160)
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextTruncate = Enum.TextTruncate.AtEnd
status.Text = "已缓存 0 句"
status.Parent = panel

local bodyParts = { toggleBtn, modeBtn, rangeBtn, sliderLabel, track, clearBtn, status }
local collapsed = false

local function setCollapsed(v)
	collapsed = v
	for _, part in ipairs(bodyParts) do
		part.Visible = not v
	end
	if v then
		modeList.Visible = false
		rangeList.Visible = false
		panel.Size = UDim2.fromOffset(190, 22)
		collapseBtn.Text = "+"
	else
		panel.Size = UDim2.fromOffset(190, 168)
		collapseBtn.Text = "—"
	end
end

collapseBtn.MouseButton1Click:Connect(function()
	setCollapsed(not collapsed)
end)

local function cacheCount()
	local n = 0
	for _ in pairs(CACHE) do
		n = n + 1
	end
	return n
end

local function updateStatus()
	local txt = (running and "翻译中" or "已停止") .. " · 缓存 " .. cacheCount()
		.. " · 待译 " .. #QUEUE .. " · 失败 " .. failCount
	if failCount > 0 and lastErr ~= "" then
		txt = txt .. " (" .. lastErr .. ")"
	end
	status.Text = txt
end

toggleBtn.MouseButton1Click:Connect(function()
	running = not running
	if running then
		toggleBtn.Text = "取消翻译"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 90, 60)
		-- 先用缓存把整屏刷成中文（瞬间完成），剩下的才排网络
		pcall(applyCachedOnly)
		task.spawn(function()
			pcall(scanAll)
		end)
	else

		toggleBtn.Text = "开始翻译"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(90, 70, 45)
	end
	updateStatus()
end)

clearBtn.MouseButton1Click:Connect(function()
	running = false
	toggleBtn.Text = "开始翻译"
	toggleBtn.BackgroundColor3 = Color3.fromRGB(90, 70, 45)
	CACHE = {}
	QUEUE = {}
	QUEUED = {}
	restoreAll()
	updateStatus()
	clearBtn.Text = "已清除"
	task.delay(0.8, function()
		if clearBtn and clearBtn.Parent then
			clearBtn.Text = "清除缓存"
		end
	end)
end)

closeBtn.MouseButton1Click:Connect(function()
	gui:Destroy()
end)

local dragging = false
local dragStart = nil
local dragOrigin = nil

bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		dragStart = input.Position
		dragOrigin = panel.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end
	local delta = input.Position - dragStart
	panel.Position = UDim2.new(
		dragOrigin.X.Scale, dragOrigin.X.Offset + delta.X,
		dragOrigin.Y.Scale, dragOrigin.Y.Offset + delta.Y
	)
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = false
	end
end)

local function recordFail(text)
	failCount = failCount + 1
	if string.find(lastErr, "429") or string.find(lastErr, "503") then
		throttleUntil = os.clock() + 6
	end
	local n = (ATTEMPTS[text] or 0) + 1
	ATTEMPTS[text] = n
	if n >= MAX_TRIES then
		GAVE_UP[text] = true
		ATTEMPTS[text] = nil
	else
		table.insert(QUEUE, { t = text, p = 0, vis = false })
	end
end

local function takeBatch(n)
	local list = {}
	for _ = 1, n do
		local t = popBest()
		if t == nil then
			break
		end
		QUEUED[t] = nil
		if CACHE[t] == nil then
			table.insert(list, t)
		end
	end
	return list
end

local function workerLoop(ep)
	while true do
		if #QUEUE == 0 or not running then
			task.wait(0.05)
		else
			-- 一次只发一条：不攒批，谁先到谁先上屏
			local text = popBest()
			if text == nil then
				task.wait(0.05)
			else
				QUEUED[text] = nil
				if CACHE[text] == nil then
					-- 这条只交给自己的那个接口
					local src = glossify(text)
					local zh, err = myApiTranslate(src, ep)
					if zh == nil then
						-- 自己那条挂了，才临时找别的地儿
						lastErr = err or "接口失败"
						zh = apiTranslate(text)
					end
					if zh ~= nil and zh ~= text and hasCJK(zh) and not looksBroken(zh) then
						CACHE[text] = zh
						ATTEMPTS[text] = nil
					else
						recordFail(text)
					end
					updateStatus()
				end
				task.wait(0.006)
			end
		end
	end
end

-- 预热：开局给每个接口打一枪，把冷启动提前消化掉，第一屏不卡
for _, u in ipairs(MY_ENDPOINTS) do
	task.spawn(function()
		pcall(req, {
			Url = u,
			Method = "POST",
			Headers = {
				["Content-Type"] = "application/json",
				["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)",
			},
			Body = HttpService:JSONEncode({ q = { "OK", "Hi" }, sl = "en", tl = "zh-CN" }),
		})
	end)
end

-- 三路固定分工：一个接口一条循环，各管各的队列消费
for i = 1, math.min(3, #MY_ENDPOINTS) do
	local ep = string.gsub(MY_ENDPOINTS[i], "/tb", "/t")
	task.spawn(function()
		workerLoop(ep)
	end)
end

-- 全树重扫只当兜底：2 秒一次（新界面走 DescendantAdded 自动登记）
task.spawn(function()
	while true do
		task.wait(2)
		if running then
			pcall(scanAll)
			pcall(scanNameplates)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		if running then
			pcall(fastPass)
		end
	end
end)

updateStatus()
