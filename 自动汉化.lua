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

local SPEED_BOOST = 1.38 * 1.78 * 1.6
local SCAN_STEP = 0.4 / SPEED_BOOST
local REQ_GAP = 0.12
local MAX_LEN = 300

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
		return 0.25
	end
	return (MAX_SPEED + 1 - speed) * 0.035 / SPEED_BOOST
end

local function urlEnc(s)
	return (string.gsub(s, "[^%w%-%._~]", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end

local CJK_RANGES = {
	{ 0x3400, 0x4DBF },
	{ 0x4E00, 0x9FFF },
	{ 0xF900, 0xFAFF },
	{ 0x20000, 0x2FA1F },
	{ 0x3000, 0x303F },
	{ 0xFF00, 0xFFEF },
}
local function hasCJK(s)
	if type(s) ~= "string" or s == "" then
		return false
	end
	if not utf8 or not utf8.codes then
		return string.find(s, "[\228-\233]") ~= nil
	end
	local ok, found = pcall(function()
		for _, cp in utf8.codes(s) do
			for i = 1, #CJK_RANGES do
				local r = CJK_RANGES[i]
				if cp >= r[1] and cp <= r[2] then
					return true
				end
			end
		end
		return false
	end)
	if ok then
		return found
	end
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
transmartOK = false
tmGot = false

local function gtxTranslate(host, text)
	local url = "https://" .. host .. "/translate_a/single?client=gtx&sl=auto&tl=zh-CN&dt=t&q=" .. urlEnc(text)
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

-- 限流冷却：429 时指数退避，冷却期间不发请求
local rlStep = 0
local function markRateLimited(code)
	if code == 429 then
		rlStep = math.min(rlStep + 1, 5)
		local wait = math.min(60, 4 * (2 ^ rlStep))
		throttleUntil = os.clock() + wait
		lastErr = "HTTP 429 限流，冷却 " .. tostring(wait) .. "s"
		return true
	end
	if code == 503 or code == 502 or code == 504 then
		throttleUntil = os.clock() + 6
		lastErr = "HTTP " .. tostring(code) .. " 冷却 6s"
		return true
	end
	return false
end

-- 批量翻译：一次 POST 多条，减少请求数（429 主要来自请求太密）
local GTX_HOSTS = { "translate.googleapis.com", "translate.google.com" }

local function batchPick(item)
	if type(item) ~= "table" then
		return nil
	end
	if type(item[1]) == "string" then
		return item[1]
	end
	if type(item[1]) == "table" and type(item[1][1]) == "string" then
		return item[1][1]
	end
	return nil
end

local function gtxBatch(list)
	if #list == 0 then
		return {}
	end
	local bodyParts = {}
	for _, t in ipairs(list) do
		bodyParts[#bodyParts + 1] = "q=" .. urlEnc(t)
	end
	local body = table.concat(bodyParts, "&") .. "&sl=auto&tl=zh-CN&client=gtx&dt=t"
	local out = {}
	for _, host in ipairs(GTX_HOSTS) do
		local ok, res = pcall(req, {
			Url = "https://" .. host .. "/translate_a/t",
			Method = "POST",
			Headers = {
				["Content-Type"] = "application/x-www-form-urlencoded",
				["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)",
			},
			Body = body,
		})
		if ok and type(res) == "table" then
			if res.StatusCode == 429 then
				markRateLimited(429)
				return out
			end
			if res.StatusCode == 200 then
				local ok2, data = pcall(function()
					return HttpService:JSONDecode(res.Body)
				end)
				if ok2 and type(data) == "table" then
					for i = 1, #list do
						local raw = batchPick(data[i])
						if raw ~= nil then
							local zh = cleanResult(raw)
							if zh ~= "" and not looksBroken(zh) and hasCJK(zh) then
								out[list[i]] = zh
							end
						end
					end
					out.n = #list
					out.ok = true
					rlStep = 0
					return out
				end
			elseif res.StatusCode >= 500 then
				markRateLimited(res.StatusCode)
			end
		end
	end
	return out
end

-- 腾讯 Transmart：客户端直连（国内 IP 通常比 Cloudflare 出口更容易通）
local TRANS_URL = "https://transmart.qq.com/api/imt"

local function transmartBatch(list)
	local out = {}
	if #list == 0 then
		return out
	end
	local body = HttpService:JSONEncode({
		header = { fn = "auto_translation", client_key = "browser-chrome-120.0.0-Windows 10" },
		type = "plain",
		model_category = "normal",
		source = { lang = "auto", text_list = list },
		target = { lang = "zh" },
	})
	local ok, res = pcall(req, {
		Url = TRANS_URL,
		Method = "POST",
		Headers = {
			["Content-Type"] = "application/json",
			["Referer"] = "https://transmart.qq.com/",
			["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120.0.0.0 Safari/537.36",
		},
		Body = body,
	})
	if not ok or type(res) ~= "table" then
		lastErr = "Transmart 请求异常"
		return out
	end
	if res.StatusCode == 429 then
		markRateLimited(429)
		return out
	end
	if res.StatusCode ~= 200 then
		lastErr = "Transmart HTTP " .. tostring(res.StatusCode)
		return out
	end
	local ok2, data = pcall(function()
		return HttpService:JSONDecode(res.Body)
	end)
	if not ok2 or type(data) ~= "table" or type(data.auto_translation) ~= "table" then
		lastErr = "Transmart 解析失败"
		return out
	end
	transmartOK = true
	for i = 1, #list do
		local raw = data.auto_translation[i]
		if type(raw) == "string" then
			local zh = cleanResult(raw)
			if zh ~= "" and not looksBroken(zh) and hasCJK(zh) and zh ~= list[i] then
				out[list[i]] = zh
			end
		end
	end
	return out
end

local function transmartOne(text)
	local got = transmartBatch({ text })
	return got[text]
end

local function youdaoTranslate(text)
	local url = "https://fanyi.youdao.com/translate?&doctype=json&type=AUTO&i=" .. urlEnc(text)
	local ok, res = pcall(req, {
		Url = url,
		Method = "GET",
		Headers = { ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)" },
	})
	if not ok or type(res) ~= "table" then
		return nil, "有道请求异常"
	end
	if res.StatusCode == 429 then
		return nil, "HTTP 429"
	end
	if res.StatusCode ~= 200 then
		return nil, "HTTP " .. tostring(res.StatusCode)
	end
	local ok2, data = pcall(function()
		return HttpService:JSONDecode(res.Body)
	end)
	if not ok2 or type(data) ~= "table" or type(data.translateResult) ~= "table" then
		return nil, "有道解析失败"
	end
	local parts = {}
	for _, row in ipairs(data.translateResult) do
		if type(row) == "table" then
			for _, seg in ipairs(row) do
				if type(seg) == "table" and type(seg.tgt) == "string" then
					table.insert(parts, seg.tgt)
				end
			end
		end
	end
	local out = table.concat(parts)
	if out == "" then
		return nil, "有道空结果"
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

local WORKERS = {
	"https://calm-hat-1d2f.493766892.workers.dev",
	"https://tran-2.493766892.workers.dev",
	"https://30124oao.493766892.workers.dev",
}
local workerIdx = 0
local workerGood = 1
local workerDead = {}

local function workerTranslate(text)
	local order = { workerGood }
	for i = 1, #WORKERS do
		if i ~= workerGood then
			order[#order + 1] = i
		end
	end
	for _, idx in ipairs(order) do
		if not (workerDead[idx] and os.clock() < workerDead[idx]) then
			workerIdx = idx
		local base = WORKERS[idx]
		local ok, res = pcall(req, {
			Url = base .. "/t?q=" .. urlEnc(text),
			Method = "GET",
		})
		if ok and type(res) == "table" and res.StatusCode == 200 then
			local ok2, data = pcall(function()
				return HttpService:JSONDecode(res.Body)
			end)
			if ok2 and type(data) == "table" and data.ok and type(data.text) == "string" then
				local out = cleanResult(data.text)
				if out ~= "" and not looksBroken(out) and hasCJK(out) and out ~= text then
					workerGood = idx
					workerDead[idx] = nil
					return out
				end
			end
			workerDead[idx] = os.clock() + 15
		elseif ok and type(res) == "table" then
			workerDead[idx] = os.clock() + 15
		end
		end
	end
	return nil, "自建接口无结果"
end

local function apiTranslate(text)
	local zh = workerTranslate(text)
	if zh then
		return zh
	end
	lastErr = err or "自建接口失败"

	zh = transmartOne(text)
	if zh ~= nil and zh ~= text then
		return zh
	end
	lastErr = lastErr

	zh, err = gtxTranslate("translate.googleapis.com", text)
	if zh then
		return zh
	end
	lastErr = err or lastErr

	zh, err = youdaoTranslate(text)
	if zh then
		return zh
	end
	lastErr = err or lastErr

	zh, err = gtxTranslate("translate.google.com", text)
	if zh then
		return zh
	end
	lastErr = err or lastErr
	zh, err = myMemoryTranslate(text)
	if zh then
		return zh
	end
	lastErr = lastErr .. " / " .. (err or "备份失败")
	return nil
end

local zRank

local function enqueue(text, visible, obj)
	if type(text) ~= "string" or text == "" then
		return
	end

	if hasCJK(text) then
		return
	end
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

local function shownOf(obj)
	local shown = nil
	pcall(function()
		local ct = obj.ContentText
		if type(ct) == "string" and ct ~= "" then
			shown = ct
		end
	end)
	if shown == nil then
		shown = obj.Text
	end
	return shown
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
	if obj:GetAttribute("ZH_Skip") == t then
		return
	end

	local shown = shownOf(obj)
	if hasCJK(shown) then
		obj:SetAttribute("ZH_Skip", t)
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
			local okShown, shown = pcall(shownOf, obj)
			if okShown and hasCJK(shown) then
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
	pcall(applyText, obj)
end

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
	if os.clock() < throttleUntil then
		txt = txt .. " · 限流冷却 " .. string.format("%.0f", throttleUntil - os.clock()) .. "s"
	end
	if failCount > 0 and lastErr ~= "" then
		txt = txt .. " (" .. lastErr .. ")"
	end
	status.Text = txt
end

toggleBtn.MouseButton1Click:Connect(function()
	running = not running
	if running then
		toggleBtn.Text = "取消翻译"
		GAVE_UP = {}
		ATTEMPTS = {}
		failCount = 0
		rlStep = 0
		throttleUntil = os.clock() + 2
		toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 90, 60)
		scanAll()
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

local BATCH = 6

local function workerBatch(list)
	local order = { workerGood }
	for i = 1, #WORKERS do
		if i ~= workerGood then
			order[#order + 1] = i
		end
	end
	local body = HttpService:JSONEncode({ q = list })
	for _, idx in ipairs(order) do
		if not (workerDead[idx] and os.clock() < workerDead[idx]) then
			local ok, res = pcall(req, {
				Url = WORKERS[idx] .. "/tb?sl=auto&tl=zh-CN",
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = body,
			})
			if ok and type(res) == "table" and res.StatusCode == 200 then
				local ok2, data = pcall(function()
					return HttpService:JSONDecode(res.Body)
				end)
				if ok2 and type(data) == "table" and data.ok and type(data.items) == "table" then
					local out = {}
					for _, it in ipairs(data.items) do
						if type(it) == "table" and type(it.q) == "string" and type(it.text) == "string" then
							local zh = cleanResult(it.text)
							if zh ~= "" and not looksBroken(zh) and hasCJK(zh) then
								out[it.q] = zh
							end
						end
					end
					if next(out) ~= nil then
						workerGood = idx
						workerDead[idx] = nil
						return out
					end
				end
				if res.StatusCode >= 500 or res.StatusCode == 429 then
					workerDead[idx] = os.clock() + 15
				end
			end
		end
	end
	return {}
end

local function takeBatch(n)
	local out = {}
	for _ = 1, n do
		local t = popBest()
		if t == nil then
			break
		end
		QUEUED[t] = nil
		if hasCJK(t) then

		else
			out[#out + 1] = t
		end
	end
	return out
end

local function isLimitErr(e)
	if e == nil then
		return false
	end
	return string.find(e, "429") ~= nil or string.find(e, "502") ~= nil
		or string.find(e, "503") ~= nil or string.find(e, "504") ~= nil
		or string.find(e, "超时") ~= nil or string.find(e, "冷却") ~= nil
end

local function requeue(text, pri)
	if QUEUED[text] then
		return
	end
	QUEUED[text] = true
	table.insert(QUEUE, { t = text, p = pri, vis = false })
end

local function workerLoop()
	while true do
		if #QUEUE == 0 or not running then
			task.wait(0.15)
		elseif os.clock() < throttleUntil then
			updateStatus()
			task.wait(0.2)
		else
			local batch = takeBatch(BATCH)
			if #batch == 0 then
				updateStatus()
				task.wait(reqGap())
			else
				local got = workerBatch(batch)
				if next(got) == nil then
					transmartOK = false
					got = transmartBatch(batch)
					tmGot = transmartOK
					transmartOK = false
				end
				local miss = {}
				for i = 1, #batch do
					local t = batch[i]
					local zh = got[t]
					if zh ~= nil and zh ~= t then
						CACHE[t] = zh
						ATTEMPTS[t] = nil
					elseif CACHE[t] == nil then
						miss[#miss + 1] = t
					end
				end

				-- 批量兜底：一次 POST 多条，比逐条 GET 少几十倍请求
				if #miss > 0 and os.clock() >= throttleUntil then
					local gb = gtxBatch(miss)
					if gb.ok and #miss > 0 then
						local left = {}
						for i = 1, #miss do
							local t = miss[i]
							if gb[t] ~= nil and gb[t] ~= t then
								CACHE[t] = gb[t]
								ATTEMPTS[t] = nil
							elseif CACHE[t] == nil then
								left[#left + 1] = t
							end
						end
						miss = left
					end
				end
				updateStatus()

				for i = 1, #miss do
					local text = miss[i]
					if CACHE[text] == nil then
						if os.clock() < throttleUntil then
							requeue(text, 1)
						else
							local zh2 = apiTranslate(text)
							if zh2 ~= nil and zh2 ~= text then
								CACHE[text] = zh2
								ATTEMPTS[text] = nil
							else
								local lim = isLimitErr(lastErr)
								if lim then
									markRateLimited(429)
									requeue(text, 1)
								else
									failCount = failCount + 1
									local n = (ATTEMPTS[text] or 0) + 1
									ATTEMPTS[text] = n
									if n >= MAX_TRIES then
										GAVE_UP[text] = true
										ATTEMPTS[text] = nil
									else
										requeue(text, 0)
									end
								end
							end
						end
					end
				end
				updateStatus()
				task.wait(reqGap())
			end
		end
	end
end

task.spawn(workerLoop)

task.spawn(function()
	while true do
		task.wait(1)
		if running then
			pcall(scanAll)
			pcall(scanNameplates)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.1)
		if running then
			pcall(fastPass)
		end
	end
end)

updateStatus()
