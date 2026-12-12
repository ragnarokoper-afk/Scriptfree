-- [[ HDRX EDITIONS — MOTION CORE V6.1 (REAL ANIM + REMOTE MATCHING + DIRECT PLAYER TP + TRUE AUTO-LOGIN KEY) ]] --
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
if not player then
	repeat task.wait() until Players.LocalPlayer
	player = Players.LocalPlayer
end

local SCRIPT_TIER = "VIP"
local WIB_OFFSET_SECONDS = 7 * 3600
local FOLDER_NAME = "MotionCoreHDRX"
local BIND_STORE_FILE = "MotionCoreHDRX_" .. SCRIPT_TIER .. "_KeyBind.json"
local SAVED_KEY_FILE = "MotionCoreHDRX_" .. SCRIPT_TIER .. "_SavedSession.json"

local VIP_TIER_SPEC = {
	id = "VIP",
	prefix = "HDRX-V",
	tierCode = "V09",
	secret = "HDRX_SECRET_VIP_7741_Z",
}

local INTEGRITY_SALT = "HDRX_EDITIONS_INTEGRITY_99281_VIP"

local function getGuiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	local cgOk = pcall(function()
		local _ = CoreGui:FindFirstChild("RobloxGui")
	end)
	if cgOk then
		return CoreGui
	end
	return player:WaitForChild("PlayerGui")
end

local function computeIntegrityChecksum(payloadStr)
	local str = tostring(payloadStr or "") .. "|" .. INTEGRITY_SALT
	local h1 = 2166136261
	local h2 = 16777619
	for i = 1, #str do
		local b = string.byte(str, i)
		h1 = (h1 * 16777619 + b + i * 17) % 4294967296
		h2 = (h2 * 1103515245 + b * 37 + i * 31) % 2147483647
	end
	return string.format("%08X%08X", h1, h2)
end

local clickSoundTemplate = nil
local function playButtonClickSound()
	pcall(function()
		if not clickSoundTemplate or not clickSoundTemplate.Parent then
			local parentTarget = getGuiParent()
			local s = Instance.new("Sound")
			s.Name = "HDRX_ButtonClickSfx"
			s.SoundId = "rbxassetid://6895079853"
			s.Volume = 0.5
			s.PlaybackSpeed = 1.05
			s.Parent = parentTarget
			clickSoundTemplate = s
		end
		local clone = clickSoundTemplate:Clone()
		clone.Parent = clickSoundTemplate.Parent
		clone:Play()
		clone.Ended:Connect(function()
			if clone and clone.Parent then
				clone:Destroy()
			end
		end)
		task.delay(2, function()
			if clone and clone.Parent then
				clone:Destroy()
			end
		end)
	end)
end

local function attachClickSoundToButton(btn)
	if not btn or not (btn:IsA("TextButton") or btn:IsA("ImageButton")) then return end
	if btn:GetAttribute("HDRX_ClickSfxBound") then return end
	btn:SetAttribute("HDRX_ClickSfxBound", true)
	btn.MouseButton1Click:Connect(function()
		playButtonClickSound()
	end)
end

local function attachClickSoundRecursive(rootInst)
	if not rootInst then return end
	if rootInst:IsA("TextButton") or rootInst:IsA("ImageButton") then
		attachClickSoundToButton(rootInst)
	end
	for _, desc in ipairs(rootInst:GetDescendants()) do
		if desc:IsA("TextButton") or desc:IsA("ImageButton") then
			attachClickSoundToButton(desc)
		end
	end
end

local function makeDraggable(frame, handle, onClickCallback)
	local dragging = false
	local moved = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil

	local function update(input)
		local delta = input.Position - dragStart
		if delta.Magnitude > 5 then
			moved = true
		end
		frame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = frame.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					local wasClick = dragging and (not moved)
					dragging = false
					if wasClick and type(onClickCallback) == "function" then
						playButtonClickSound()
						onClickCallback()
					end
				end
			end)
		end
	end)

	handle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			update(input)
		end
	end)
end

------------------------------------------------------------------------
-- 0. WAKTU, EXACT KEY MATCH VIP, PERSISTENT AUTO-LOGIN KEY, HANGUS & KICK
------------------------------------------------------------------------
local function parseHttpDateToEpoch(dateHeader)
	if type(dateHeader) ~= "string" then return nil end
	local months = {
		Jan = 1, Feb = 2, Mar = 3, Apr = 4, May = 5, Jun = 6,
		Jul = 7, Aug = 8, Sep = 9, Oct = 10, Nov = 11, Dec = 12
	}
	local day, monStr, year, hour, min, sec =
		dateHeader:match("^%a+,%s+(%d+)%s+(%a+)%s+(%d+)%s+(%d+):(%d+):(%d+)%s+GMT")
	local mon = months[monStr]
	if day and mon and year and hour and min and sec then
		return os.time({
			year = tonumber(year),
			month = mon,
			day = tonumber(day),
			hour = tonumber(hour),
			min = tonumber(min),
			sec = tonumber(sec),
		})
	end
	return nil
end

local lastTrustedEpoch = nil
local lastTrustedTick = nil

local function getTrustedUnixTime()
	local req = (syn and syn.request) or (http and http.request) or http_request or request
	if type(req) == "function" then
		local ok, res = pcall(req, {
			Url = "https://www.google.com",
			Method = "HEAD",
		})
		if ok and type(res) == "table" and type(res.Headers) == "table" then
			local dateVal = res.Headers.Date or res.Headers.date
			local parsed = parseHttpDateToEpoch(dateVal)
			if parsed then
				lastTrustedEpoch = parsed
				lastTrustedTick = os.clock()
				return parsed
			end
		end
	end

	local wtOk, wtRes = pcall(function()
		return HttpService:JSONDecode(HttpService:GetAsync("https://worldtimeapi.org/api/timezone/Etc/UTC"))
	end)
	if wtOk and type(wtRes) == "table" and type(wtRes.unixtime) == "number" then
		lastTrustedEpoch = wtRes.unixtime
		lastTrustedTick = os.clock()
		return wtRes.unixtime
	end

	if lastTrustedEpoch and lastTrustedTick then
		return math.floor(lastTrustedEpoch + math.max(0, os.clock() - lastTrustedTick))
	end

	return os.time()
end

local function formatHMS(sec)
	local clamped = math.max(0, math.floor(sec or 0))
	local h = math.floor(clamped / 3600)
	local m = math.floor((clamped % 3600) / 60)
	local s = clamped % 60
	return string.format("%02d:%02d:%02d", h, m, s)
end

local function formatWIB(unixSec)
	local wibEpoch = math.floor(unixSec or 0) + WIB_OFFSET_SECONDS
	local ok, formatted = pcall(function()
		return os.date("!%Y-%m-%d %H:%M:%S WIB", wibEpoch)
	end)
	if ok and type(formatted) == "string" then
		return formatted
	end
	return tostring(unixSec)
end

local function resolveUsernameByUid(uid)
	if not uid or uid <= 0 then return "Unknown" end
	if uid == player.UserId then
		return "@" .. player.Name
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(uid)
	end)
	if ok and type(name) == "string" and name ~= "" then
		return "@" .. name
	end
	return "UID:" .. tostring(uid)
end

local function computeTierSignature(secret, tierCode, uidPart, durLabel, nonce, expiresAt, length)
	local payload = table.concat({
		tostring(secret),
		tostring(tierCode),
		tostring(uidPart),
		tostring(durLabel),
		tostring(nonce),
		tostring(expiresAt),
	}, "|")

	local h1 = 2166136261
	local h2 = 1442695041
	for i = 1, #payload do
		local b = string.byte(payload, i)
		h1 = (h1 * 16777619 + b + i * 13) % 4294967296
		h2 = (h2 * 1103515245 + b * 31 + i * 29) % 2147483647
	end

	local alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	local sig = {}
	for idx = 1, (length or 8) do
		local mix = (h1 + h2 * idx + idx * 97) % #alphabet + 1
		sig[idx] = alphabet:sub(mix, mix)
		h1 = (h1 * 131 + idx * 17) % 4294967296
		h2 = (h2 * 137 + idx * 23) % 2147483647
	end
	return table.concat(sig)
end

local function parseAndVerifyExactVipKey(rawInput)
	if type(rawInput) ~= "string" then
		return nil, "Masukkan Key VIP terlebih dahulu."
	end

	local cleaned = rawInput:gsub("%s+", ""):upper()
	if cleaned == "" then
		return nil, "Key VIP tidak boleh kosong."
	end

	local p1, p2, tierCode, uidPart, durLabel, nonce, sig, expStr =
		cleaned:match("^([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-EXP(%d+)$")

	if not p1 then
		return nil, "Format key VIP tidak valid atau ada karakter yang diubah."
	end

	local fullPrefix = p1 .. "-" .. p2
	if fullPrefix ~= VIP_TIER_SPEC.prefix or tierCode ~= VIP_TIER_SPEC.tierCode then
		return nil, "Key ini bukan Key VIP!"
	end

	local expNum = tonumber(expStr)
	if not expNum or expNum <= 0 then
		return nil, "Timestamp EXP pada Key VIP tidak valid."
	end

	local expectedSig = computeTierSignature(
		VIP_TIER_SPEC.secret,
		tierCode,
		uidPart,
		durLabel,
		nonce,
		expNum,
		8
	)

	if sig ~= expectedSig then
		return nil, "Key VIP tidak cocok! Menu ditolak."
	end

	local canonical = string.format(
		"%s-%s-%s-%s-%s-%s-EXP%d",
		VIP_TIER_SPEC.prefix,
		VIP_TIER_SPEC.tierCode,
		uidPart,
		durLabel,
		nonce,
		expectedSig,
		expNum
	)

	if cleaned ~= canonical then
		return nil, "Key VIP tidak persis dengan hasil generator!"
	end

	return {
		key = canonical,
		uidPart = uidPart,
		durLabel = durLabel,
		expiresAt = expNum,
	}, nil
end

local sessionStore = {}
local activeKey = nil
local activeExpiresAt = nil
local activeBoundUid = nil
local trialExpired = false

local function getFolderPath(fileName)
	return FOLDER_NAME .. "/" .. fileName
end

local function getRuntimeCacheTable()
	pcall(function()
		if type(getgenv) == "function" then
			local env = getgenv()
			if env then
				env.HDRX_RuntimeSession = env.HDRX_RuntimeSession or {}
				return env.HDRX_RuntimeSession
			end
		end
	end)
	if type(shared) == "table" then
		shared.HDRX_RuntimeSession = shared.HDRX_RuntimeSession or {}
		return shared.HDRX_RuntimeSession
	end
	_G.HDRX_RuntimeSession = _G.HDRX_RuntimeSession or {}
	return _G.HDRX_RuntimeSession
end

local function readSignedJsonFileSafe(fileName)
	local candidates = { fileName, getFolderPath(fileName) }
	for _, path in ipairs(candidates) do
		if type(isfile) == "function" and type(readfile) == "function" then
			local okExists, exists = pcall(isfile, path)
			if okExists and exists then
				local ok, raw = pcall(readfile, path)
				if ok and type(raw) == "string" and raw ~= "" and raw ~= "{}" then
					local decOk, envelope = pcall(function()
						return HttpService:JSONDecode(raw)
					end)
					if decOk and type(envelope) == "table" and type(envelope.payload) == "table" and type(envelope.checksum) == "string" then
						local payloadJson = HttpService:JSONEncode(envelope.payload)
						if envelope.checksum == computeIntegrityChecksum(payloadJson) then
							return envelope.payload, true
						end
						return nil, false
					end
				end
			end
		end
	end
	return nil, true
end

local function writeSignedJsonFileSafe(fileName, tbl)
	if type(writefile) == "function" and type(tbl) == "table" then
		if type(makefolder) == "function" and type(isfolder) == "function" then
			local okF, isF = pcall(isfolder, FOLDER_NAME)
			if not (okF and isF) then
				pcall(makefolder, FOLDER_NAME)
			end
		end
		local payloadJson = HttpService:JSONEncode(tbl)
		local envelope = {
			payload = tbl,
			checksum = computeIntegrityChecksum(payloadJson),
		}
		local encOk, encoded = pcall(function()
			return HttpService:JSONEncode(envelope)
		end)
		if encOk and encoded then
			pcall(writefile, fileName, encoded)
			pcall(writefile, getFolderPath(fileName), encoded)
		end
	end
end

local function clearSavedSessionKey()
	local candidates = { SAVED_KEY_FILE, getFolderPath(SAVED_KEY_FILE) }
	for _, path in ipairs(candidates) do
		if type(delfile) == "function" and type(isfile) == "function" then
			local okEx, ex = pcall(isfile, path)
			if okEx and ex then
				pcall(delfile, path)
			end
		end
		if type(writefile) == "function" then
			pcall(writefile, path, "{}")
		end
	end
	local rt = getRuntimeCacheTable()
	rt.savedSession = nil
	pcall(function()
		player:SetAttribute("HDRX_SavedKey", nil)
		player:SetAttribute("HDRX_SavedExp", nil)
		player:SetAttribute("HDRX_SavedUid", nil)
	end)
end

local function saveActiveSessionKey(key, expAt, uid)
	local payload = {
		key = key,
		expires_at = expAt,
		user_id = uid,
	}
	writeSignedJsonFileSafe(SAVED_KEY_FILE, payload)
	local rt = getRuntimeCacheTable()
	rt.savedSession = payload
	pcall(function()
		player:SetAttribute("HDRX_SavedKey", key)
		player:SetAttribute("HDRX_SavedExp", expAt)
		player:SetAttribute("HDRX_SavedUid", uid)
	end)
end

local function loadKeyStore()
	local data, validSig = readSignedJsonFileSafe(BIND_STORE_FILE)
	if not validSig then
		return {}
	end
	return data or {}
end

local function saveKeyStore(tbl)
	writeSignedJsonFileSafe(BIND_STORE_FILE, tbl)
end

local function markKeyBurned(key, expAt, uid)
	if type(key) ~= "string" or key == "" then return end
	local persisted = loadKeyStore()
	local prev = type(persisted[key]) == "table" and persisted[key] or {}
	local record = {
		user_id = uid or prev.user_id or player.UserId,
		expires_at = expAt or prev.expires_at or os.time(),
		burned = true,
	}
	persisted[key] = record
	sessionStore[key] = record
	saveKeyStore(persisted)
	clearSavedSessionKey()
end

local function kickPlayer(message)
	pcall(function()
		player:Kick(message or "\n[HDRX EDITIONS Security]\nWaktu key habis. Key hangus.")
	end)
end

local function activateAndValidateKey(rawInput)
	local parsed, errMsg = parseAndVerifyExactVipKey(rawInput)
	if not parsed then
		return false, nil, nil, nil, errMsg
	end

	local key = parsed.key
	local persisted = loadKeyStore()
	local rec = sessionStore[key] or persisted[key]
	if type(rec) == "number" then
		rec = { user_id = rec }
	end

	if type(rec) == "table" and rec.burned == true then
		clearSavedSessionKey()
		return false, key, rec.expires_at, rec.user_id, "Key VIP ini sudah HANGUS/TERPAKAI."
	end

	local now = getTrustedUnixTime()
	local expiresAt = parsed.expiresAt
	local remaining = expiresAt - now

	if remaining <= 0 then
		markKeyBurned(key, expiresAt, type(rec) == "table" and rec.user_id or nil)
		return false, key, expiresAt, type(rec) == "table" and rec.user_id or nil, "Waktu key VIP habis! Key HANGUS. Masukkan key baru."
	end

	local currentUid = player.UserId
	if parsed.uidPart ~= "ANY" then
		local targetUid = tonumber(parsed.uidPart)
		if targetUid and targetUid ~= currentUid then
			return false, key, expiresAt, targetUid, "Key VIP khusus UID " .. tostring(targetUid) .. " (" .. resolveUsernameByUid(targetUid) .. ")."
		end
	end

	local boundUid = type(rec) == "table" and tonumber(rec.user_id) or nil
	if boundUid then
		if boundUid ~= currentUid then
			return false, key, expiresAt, boundUid, "Key VIP terkunci ke UID " .. tostring(boundUid) .. " (" .. resolveUsernameByUid(boundUid) .. ")."
		end
	else
		boundUid = currentUid
	end

	local updatedRec = {
		user_id = boundUid,
		expires_at = expiresAt,
		burned = false,
	}
	sessionStore[key] = updatedRec
	persisted[key] = updatedRec
	saveKeyStore(persisted)
	saveActiveSessionKey(key, expiresAt, boundUid)

	return true, key, expiresAt, boundUid, "[VIP] Aktif @" .. player.Name .. " | Sisa: " .. formatHMS(remaining)
end

------------------------------------------------------------------------
-- 1. MENU INPUT KEY VIP (AUTO-LOGIN OTOMATIS PENUH TANPA INPUT ULANG)
------------------------------------------------------------------------
local function tryAutoLoginSavedKey()
	if type(activeKey) == "string" and activeKey ~= "" and type(activeExpiresAt) == "number" then
		if (activeExpiresAt - getTrustedUnixTime()) > 0 then
			local validMem, key, exp, boundUid = activateAndValidateKey(activeKey)
			if validMem then
				activeKey, activeExpiresAt, activeBoundUid = key, exp, boundUid
				return true
			end
		end
	end

	local rt = getRuntimeCacheTable()
	if type(rt.savedSession) == "table" and type(rt.savedSession.key) == "string" and rt.savedSession.key ~= "" then
		local validRt, key, exp, boundUid = activateAndValidateKey(rt.savedSession.key)
		if validRt then
			activeKey, activeExpiresAt, activeBoundUid = key, exp, boundUid
			return true
		end
	end

	local saved, validSavedFile = readSignedJsonFileSafe(SAVED_KEY_FILE)
	if not validSavedFile then
		clearSavedSessionKey()
	elseif type(saved) == "table" and type(saved.key) == "string" and saved.key ~= "" then
		local validSaved, key, exp, boundUid = activateAndValidateKey(saved.key)
		if validSaved then
			activeKey, activeExpiresAt, activeBoundUid = key, exp, boundUid
			return true
		end
	end

	local attrKey = player:GetAttribute("HDRX_SavedKey")
	if type(attrKey) == "string" and attrKey ~= "" then
		local validAttr, key, exp, boundUid = activateAndValidateKey(attrKey)
		if validAttr then
			activeKey, activeExpiresAt, activeBoundUid = key, exp, boundUid
			return true
		end
	end

	return false
end

local function showKeyInputGate(onSuccess)
	if tryAutoLoginSavedKey() then
		onSuccess()
		return
	end

	local guiParent = getGuiParent()
	local existing = guiParent:FindFirstChild("HDRX_KeyInputGui")
	if existing then existing:Destroy() end

	local keyGui = Instance.new("ScreenGui")
	keyGui.Name = "HDRX_KeyInputGui"
	keyGui.ResetOnSpawn = false
	keyGui.IgnoreGuiInset = true
	keyGui.DisplayOrder = 999999
	keyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	keyGui.Parent = guiParent

	local boxFrame = Instance.new("Frame")
	boxFrame.Size = UDim2.new(0, 276, 0, 162)
	boxFrame.Position = UDim2.new(0.5, -138, 0.34, 0)
	boxFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	boxFrame.BorderSizePixel = 0
	boxFrame.Active = true
	boxFrame.Parent = keyGui
	Instance.new("UICorner", boxFrame).CornerRadius = UDim.new(0, 10)
	makeDraggable(boxFrame, boxFrame)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(56, 189, 248)
	stroke.Parent = boxFrame

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -20, 0, 24)
	header.Position = UDim2.new(0, 10, 0, 6)
	header.BackgroundTransparency = 1
	header.Text = "HDRX EDITIONS • VIP KEY ACCESS"
	header.TextColor3 = Color3.fromRGB(255, 255, 255)
	header.Font = Enum.Font.GothamBold
	header.TextSize = 10
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = boxFrame

	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -20, 0, 30)
	input.Position = UDim2.new(0, 10, 0, 34)
	input.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
	input.PlaceholderText = "Paste Key VIP sekali (otomatis tersimpan)..."
	input.Text = ""
	input.TextColor3 = Color3.fromRGB(255, 255, 255)
	input.PlaceholderColor3 = Color3.fromRGB(140, 150, 170)
	input.Font = Enum.Font.Gotham
	input.TextSize = 9
	input.ClearTextOnFocus = false
	input.Parent = boxFrame
	Instance.new("UICorner", input).CornerRadius = UDim.new(0, 6)

	local btnSubmit = Instance.new("TextButton")
	btnSubmit.Size = UDim2.new(1, -20, 0, 30)
	btnSubmit.Position = UDim2.new(0, 10, 0, 72)
	btnSubmit.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
	btnSubmit.Text = "AKTIFKAN HDRX EDITIONS"
	btnSubmit.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnSubmit.Font = Enum.Font.GothamBold
	btnSubmit.TextSize = 9
	btnSubmit.BorderSizePixel = 0
	btnSubmit.Parent = boxFrame
	Instance.new("UICorner", btnSubmit).CornerRadius = UDim.new(0, 6)

	local msgLbl = Instance.new("TextLabel")
	msgLbl.Size = UDim2.new(1, -20, 0, 42)
	msgLbl.Position = UDim2.new(0, 10, 0, 108)
	msgLbl.BackgroundTransparency = 1
	msgLbl.Text = "@" .. player.Name .. " | UID: " .. tostring(player.UserId)
	msgLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	msgLbl.Font = Enum.Font.Gotham
	msgLbl.TextSize = 8
	msgLbl.TextWrapped = true
	msgLbl.Parent = boxFrame

	attachClickSoundRecursive(keyGui)

	btnSubmit.MouseButton1Click:Connect(function()
		local valid, key, exp, boundUid, reason = activateAndValidateKey(input.Text)
		if valid then
			activeKey = key
			activeExpiresAt = exp
			activeBoundUid = boundUid
			saveActiveSessionKey(key, exp, boundUid)
			keyGui:Destroy()
			onSuccess()
		else
			msgLbl.Text = reason
			msgLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
			if reason:find("HANGUS") or reason:find("habis") then
				task.wait(0.8)
				keyGui:Destroy()
				kickPlayer("\n[HDRX EDITIONS Security]\n" .. reason)
			end
		end
	end)
end

------------------------------------------------------------------------
-- 2. SCRIPT UTAMA HDRX EDITIONS V6.1
------------------------------------------------------------------------
local function startMotionCoreV61()
	if makefolder and isfolder then
		local okF, isF = pcall(isfolder, FOLDER_NAME)
		if not (okF and isF) then
			pcall(makefolder, FOLDER_NAME)
		end
	end

	local indexRawUrl = "https://raw.githubusercontent.com/meliahdadang-blip/Project-script/refs/heads/main/maps_vip.json"
	local releaseBaseUrl = "https://github.com/meliahdadang-blip/Project-script/releases/download/V1.0-maps/"

	local fallbackMaps = {
		{ label = "Abysalv2", file = "abysalv2.json" },
		{ label = "Amarta", file = "amarta.json" },
		{ label = "Archadium", file = "archadium.json" },
		{ label = "Archernar Obstacle", file = "ARCHERNAR.OBSTACLE.json" },
		{ label = "Asbung", file = "asbung.json" },
		{ label = "Asco", file = "asco.json" },
		{ label = "Astrael", file = "astrael.json" },
		{ label = "Astronex", file = "astronex.json" },
		{ label = "Atreus", file = "atreus.json" },
		{ label = "Bloodblue", file = "bloodblue.json" },
		{ label = "Zoreni Obstacle", file = "ZORENI.OBSTACLE.json" },
	}

	local rawJsonCache = {}
	local isFetchingMap = false
	local isRefreshingList = false

	local character = player.Character or player.CharacterAdded:Wait()
	local rootPart = character:WaitForChild("HumanoidRootPart")
	local humanoid = character:WaitForChild("Humanoid")

	local recordingSlots = {}
	local activeSlotIndex = 1
	local recordedData = {}
	local visualParts = {}

	local isRecording = false
	local isPlaying = false
	local isPaused = false
	local isRollingBack = false
	local isLoopActive = false
	local isFixRunActive = false
	local isSmoothReplayActive = true
	local isDoubleJumpActive = false
	local isMobilePcOverrideActive = true
	local spoofedDeviceMode = "MOBILE"
	local isFpsBoosterActive = false
	local isAntiFallActive = true
	local isRecoveringFall = false
	local jumpCountInAir = 0
	local canDoubleJump = false

	-- State Animasi Karakter Real + RemoteEvent Bridge
	local activeCustomAnimMode = nil -- "ADIDAS_AURA" | "OLDSCHOOL" | nil
	local activeCustomAnimIds = {}
	local customCharacterTracks = {}
	local customAnimEnforceConn = nil

	local currentReplayIndex = 1
	local currentReplaySource = {}
	local floatIndex = 1
	local safeObstacleStack = {}
	local lastSafeObstacleFrameIdx = nil
	local lastSafeObstacleCFrame = nil

	local isPatching = false
	local patchStartIndex = 1
	local patcholdData = {}

	local MOVEMENT_THRESHOLD = 0.8
	local MIN_RECORD_DISTANCE = 0.15
	local routeColor = Color3.fromRGB(0, 255, 127)
	local obstacleColor = Color3.fromRGB(255, 38, 38)
	local useSpeedGradient = true
	local isFullMenuRgbActive = false
	local averageHorizontalSpeed = 16

	local AERIAL_BOOST_SPEED = 1.15
	local targetDurationMinutes = nil
	local showRoute = true

	local screenGui
	local floatingLayer
	local trialLabel
	local infoLabel
	local heartbeatConn
	local renderConn
	local recordLoopConn
	local jumpRequestConn
	local stateChangedConn
	local replayAnimTracks = {}
	local floatingRegistry = {}
	local selectedTargetPlayer = nil

	local btnRecord, btnReplay, btnPause, btnStepback, btnMirage
	local btnAddSlot, btnNextSlot, btnDelSlot, slotInfoLbl
	local aerialBoostInputBox, targetMinutesBox, btnApplyMinutes, btnClearMinutes, configInfoLbl
	local btnDoubleJump, btnDeviceOverride, btnDeviceSwitch, btnSmoothReplay, btnVisual, btnLoop, btnCekInfo
	local btnAntiFall, btnFixRun, btnCutReplace, btnFixLagFrame, btnFpsBoost, btnCleanWmBg, btnResetTotal
	local btnAnimAdidas, btnAnimOldschool, btnAnimStop, animStatusLbl
	local tpStatusLbl

	local function getRemainingSeconds()
		if type(activeExpiresAt) ~= "number" then return 0 end
		return activeExpiresAt - getTrustedUnixTime()
	end

	local function clearVisualRoute()
		for _, part in ipairs(visualParts) do
			if part and part.Parent then part:Destroy() end
		end
		visualParts = {}
	end

	local function stopReplayAnimations()
		for animId, track in pairs(replayAnimTracks) do
			pcall(function()
				if track and track.IsPlaying then
					track:Stop(0.1)
				end
			end)
			replayAnimTracks[animId] = nil
		end
	end

	local function clearCustomCharacterAnimations()
		if customAnimEnforceConn then
			customAnimEnforceConn:Disconnect()
			customAnimEnforceConn = nil
		end
		for _, item in ipairs(customCharacterTracks) do
			pcall(function()
				local tr = type(item) == "table" and item.track or item
				local animObj = type(item) == "table" and item.anim or nil
				if tr then
					tr:Stop(0.05)
					tr:Destroy()
				end
				if animObj then
					animObj:Destroy()
				end
			end)
		end
		customCharacterTracks = {}
	end

	--------------------------------------------------------------------
	-- PENCARIAN ID ANIMASI & KONEKSI REMOTE EVENT SERVER
	--------------------------------------------------------------------
	local function findMatchingAnimationIdsAndRemotes(targetIds, modeName)
		local matchedIds = {}
		local seenIds = {}

		local function addId(raw)
			local s = tostring(raw or ""):match("^%s*(.-)%s*$")
			if s == "" then return end
			if not s:find("^rbxassetid://") and not s:find("^http") then
				s = "rbxassetid://" .. s
			end
			if not seenIds[s] then
				seenIds[s] = true
				table.insert(matchedIds, s)
			end
		end

		for _, id in ipairs(targetIds) do
			addId(id)
		end

		local searchRoots = { ReplicatedStorage, workspace }
		if character then
			table.insert(searchRoots, character)
		end

		local keywords = (modeName == "ADIDAS_AURA")
			and { "adidas", "aura", "123973978164540" }
			or { "oldschool", "old school", "5319917561", "5319914476", "5319909330" }

		local matchedRemotes = {}
		for _, rootInst in ipairs(searchRoots) do
			pcall(function()
				for _, desc in ipairs(rootInst:GetDescendants()) do
					if desc:IsA("Animation") then
						local idStr = tostring(desc.AnimationId or "")
						local nameLower = string.lower(desc.Name or "")
						for _, kw in ipairs(keywords) do
							if idStr:find(kw, 1, true) or nameLower:find(kw, 1, true) then
								addId(idStr)
								break
							end
						end
					elseif desc:IsA("RemoteEvent") then
						local rName = string.lower(desc.Name or "")
						if rName:find("anim") or rName:find("emote") or rName:find("pose") or rName:find("aura") or rName:find("action") or rName:find("play") or rName:find("char") then
							table.insert(matchedRemotes, desc)
						end
					end
				end
			end)
		end

		return matchedIds, matchedRemotes
	end

	local function fireMatchedRemoteEvents(remotes, modeName, animIds)
		local fired = 0
		for _, rem in ipairs(remotes) do
			pcall(function()
				rem:FireServer(modeName, animIds)
				fired = fired + 1
			end)
			pcall(function()
				rem:FireServer(animIds[1])
			end)
		end
		return fired
	end

	local function enforceCustomAnimationTracks(animator)
		if not animator or #customCharacterTracks == 0 then return end
		pcall(function()
			for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
				local isOurs = false
				for _, entry in ipairs(customCharacterTracks) do
					if tr == entry.track then
						isOurs = true
						break
					end
				end
				if not isOurs and tr.Priority ~= Enum.AnimationPriority.Core then
					tr:AdjustWeight(0.01, 0.05)
				end
			end
			for _, entry in ipairs(customCharacterTracks) do
				local tr = entry.track
				if tr then
					if not tr.IsPlaying then
						tr:Play(0.05, entry.weight, 1)
					end
					tr.Priority = Enum.AnimationPriority.Action4
					tr:AdjustWeight(entry.weight, 0.05)
					tr:AdjustSpeed(1)
				end
			end
		end)
	end

	local function applyAnimationIdsToCharacter(animIds, modeName, statusText)
		if enforceTrialOrKick() then return end
		clearCustomCharacterAnimations()

		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator and hum then
			animator = Instance.new("Animator")
			animator.Parent = hum
		end
		if not animator then
			if animStatusLbl then
				animStatusLbl.Text = "Animator karakter tidak ditemukan."
				animStatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return
		end

		local resolvedIds, matchedRemotes = findMatchingAnimationIdsAndRemotes(animIds, modeName)
		activeCustomAnimMode = modeName
		activeCustomAnimIds = resolvedIds

		local appliedCount = 0
		local weightPerTrack = math.clamp(1 / math.max(1, #resolvedIds), 0.25, 1)

		for _, cleanId in ipairs(resolvedIds) do
			pcall(function()
				local animInst = Instance.new("Animation")
				animInst.Name = "HDRX_" .. modeName .. "_Anim"
				animInst.AnimationId = cleanId
				local track = animator:LoadAnimation(animInst)
				if track then
					track.Priority = Enum.AnimationPriority.Action4
					track.Looped = true
					track:Play(0.05, weightPerTrack, 1)
					table.insert(customCharacterTracks, {
						track = track,
						anim = animInst,
						weight = weightPerTrack,
					})
					appliedCount = appliedCount + 1
				end
			end)
		end

		local remoteFiredCount = fireMatchedRemoteEvents(matchedRemotes, modeName, resolvedIds)

		customAnimEnforceConn = RunService.RenderStepped:Connect(function()
			if trialExpired or activeCustomAnimMode ~= modeName then return end
			local curHum = character and character:FindFirstChildOfClass("Humanoid")
			local curAnim = curHum and curHum:FindFirstChildOfClass("Animator")
			if curAnim then
				enforceCustomAnimationTracks(curAnim)
			end
		end)

		if animStatusLbl then
			animStatusLbl.Text = statusText
				or string.format(
					"%s aktif (%d ID) | Remote cocok: %d (terhubung: %d)",
					modeName,
					appliedCount,
					#matchedRemotes,
					remoteFiredCount
				)
			animStatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
		end
	end

	local function stopCustomCharacterAnimations()
		activeCustomAnimMode = nil
		activeCustomAnimIds = {}
		clearCustomCharacterAnimations()
		if animStatusLbl then
			animStatusLbl.Text = "Animasi karakter dihentikan."
			animStatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
		end
	end

	local function recordSafeObstacleCheckpoint(frameIdx, cf, pos)
		if not cf or not pos then return end
		local entry = {
			frameIdx = frameIdx,
			cframe = cf,
			pos = pos,
		}
		local top = safeObstacleStack[#safeObstacleStack]
		if not top or (top.pos - pos).Magnitude > 2.5 or math.abs(top.pos.Y - pos.Y) > 1.5 then
			table.insert(safeObstacleStack, entry)
			if #safeObstacleStack > 60 then
				table.remove(safeObstacleStack, 1)
			end
		else
			safeObstacleStack[#safeObstacleStack] = entry
		end
		lastSafeObstacleFrameIdx = frameIdx
		lastSafeObstacleCFrame = cf
	end

	local function isCharacterGroundedOnObstacle()
		if not character or not rootPart or not humanoid then return false end
		local st = humanoid:GetState()
		if st == Enum.HumanoidStateType.Landed or st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.RunningNoPhysics then
			return true
		end
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { character }
		local hit = workspace:Raycast(rootPart.Position, Vector3.new(0, -18, 0), rayParams)
		return (hit ~= nil and hit.Instance ~= nil and hit.Instance.CanCollide)
	end

	local function captureCharacterAnimations()
		local animSnapshot = {}
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator then
			return animSnapshot
		end

		local ok, tracks = pcall(function()
			return animator:GetPlayingAnimationTracks()
		end)
		if not ok or type(tracks) ~= "table" then
			return animSnapshot
		end

		for _, track in ipairs(tracks) do
			pcall(function()
				if track.IsPlaying and track.Animation and track.Animation.AnimationId ~= "" then
					table.insert(animSnapshot, {
						AnimationId = tostring(track.Animation.AnimationId),
						Weight = tonumber(track.WeightCurrent) or tonumber(track.WeightTarget) or 1,
						Speed = tonumber(track.Speed) or 1,
						TimePosition = tonumber(track.TimePosition) or 0,
						Looped = track.Looped and true or false,
					})
				end
			end)
		end

		return animSnapshot
	end

	local function applyRecordedAnimations(animSnapshot)
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator or type(animSnapshot) ~= "table" then
			return
		end

		local activeIds = {}
		for _, info in ipairs(animSnapshot) do
			if type(info) == "table" and type(info.AnimationId) == "string" and info.AnimationId ~= "" then
				activeIds[info.AnimationId] = true
				local track = replayAnimTracks[info.AnimationId]
				if not track then
					local animObj = Instance.new("Animation")
					animObj.AnimationId = info.AnimationId
					local okLoad, loaded = pcall(function()
						return animator:LoadAnimation(animObj)
					end)
					if okLoad and loaded then
						track = loaded
						replayAnimTracks[info.AnimationId] = track
					end
				end

				if track then
					pcall(function()
						track.Looped = info.Looped and true or false
						if not track.IsPlaying then
							track:Play(0.08, math.clamp(info.Weight or 1, 0.05, 1), info.Speed or 1)
						else
							track:AdjustWeight(math.clamp(info.Weight or 1, 0.05, 1), 0.08)
							track:AdjustSpeed(info.Speed or 1)
						end
						if type(info.TimePosition) == "number" and info.TimePosition >= 0 then
							track.TimePosition = info.TimePosition
						end
					end)
				end
			end
		end

		for animId, track in pairs(replayAnimTracks) do
			if not activeIds[animId] then
				pcall(function()
					if track and track.IsPlaying then
						track:Stop(0.08)
					end
				end)
			end
		end
	end

	local function detectObstacleAtFrame(currentPos, currentVelocity, lastFrame)
		local isObstacle = false
		local obstaclePos = nil

		if rootPart and character then
			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = { character }

			local forwardVec = Vector3.new(currentVelocity.X, 0, currentVelocity.Z)
			if forwardVec.Magnitude > 0.5 then
				forwardVec = forwardVec.Unit
			else
				local lv = rootPart.CFrame.LookVector
				forwardVec = Vector3.new(lv.X, 0, lv.Z)
				if forwardVec.Magnitude > 0.01 then
					forwardVec = forwardVec.Unit
				else
					forwardVec = Vector3.new(0, 0, -1)
				end
			end

			local probeDirs = {
				forwardVec * 3.2,
				(forwardVec + Vector3.new(0, -0.35, 0)).Unit * 3.0,
				(forwardVec + Vector3.new(0, 0.35, 0)).Unit * 3.0,
				(forwardVec + rootPart.CFrame.RightVector * 0.45).Unit * 2.6,
				(forwardVec - rootPart.CFrame.RightVector * 0.45).Unit * 2.6,
			}

			for _, dirVec in ipairs(probeDirs) do
				local hit = workspace:Raycast(currentPos, dirVec, rayParams)
				if hit and hit.Instance and hit.Instance.CanCollide then
					isObstacle = true
					obstaclePos = { hit.Position.X, hit.Position.Y, hit.Position.Z }
					break
				end
			end
		end

		if not isObstacle and lastFrame and type(lastFrame.RawVelocity) == "Vector3" then
			local prevH = Vector3.new(lastFrame.RawVelocity.X, 0, lastFrame.RawVelocity.Z).Magnitude
			local currH = Vector3.new(currentVelocity.X, 0, currentVelocity.Z).Magnitude
			local deltaV = math.abs(currentVelocity.Y - lastFrame.RawVelocity.Y)
			if (prevH > 6 and currH < prevH * 0.45) or deltaV > 22 then
				isObstacle = true
				obstaclePos = { currentPos.X, currentPos.Y, currentPos.Z }
			end
		end

		return isObstacle, obstaclePos
	end

	local function enforceTrialOrKick()
		if trialExpired then return true end
		local rem = getRemainingSeconds()
		if trialLabel then
			trialLabel.Text = "VIP: " .. formatHMS(rem)
		end
		if rem <= 0 then
			trialExpired = true
			isRecording = false
			isPlaying = false
			isPaused = false
			isRollingBack = false
			isPatching = false
			isLoopActive = false
			isFixRunActive = false
			isDoubleJumpActive = false
			isAntiFallActive = false
			clearCustomCharacterAnimations()
			stopReplayAnimations()
			clearVisualRoute()
			pcall(function()
				if humanoid then humanoid.WalkSpeed = 16 end
			end)
			markKeyBurned(activeKey, activeExpiresAt, activeBoundUid)
			if recordLoopConn then recordLoopConn:Disconnect() end
			if heartbeatConn then heartbeatConn:Disconnect() end
			if renderConn then renderConn:Disconnect() end
			if jumpRequestConn then jumpRequestConn:Disconnect() end
			if stateChangedConn then stateChangedConn:Disconnect() end
			if screenGui and screenGui.Parent then screenGui:Destroy() end
			kickPlayer("\n[HDRX EDITIONS Security]\nWaktu key VIP telah habis.\nKey sudah HANGUS, silakan masukkan key baru.")
			return true
		end
		return false
	end

	if enforceTrialOrKick() then return end

	local function setFloatingActiveVisual(keyId, isOn, onText, offText, onCol)
		local entry = floatingRegistry[keyId]
		if not entry then return end
		entry.label.Text = isOn and onText or offText
		if entry.stroke then
			entry.stroke.Color = isOn and (onCol or Color3.fromRGB(16, 185, 129)) or Color3.fromRGB(100, 116, 139)
		end
	end

	--------------------------------------------------------------------
	-- MODE PERANGKAT (MOBILE / PC) + OVERRIDE TOUCH & KEYBOARD FISIK
	--------------------------------------------------------------------
	local function syncDevicePlatformSignals()
		pcall(function()
			local isPcMode = (spoofedDeviceMode == "PC")
			player:SetAttribute("DeviceType", isPcMode and "PC" or "Mobile")
			player:SetAttribute("IsMobile", not isPcMode)
			player:SetAttribute("IsPC", isPcMode)

			if isMobilePcOverrideActive then
				local pGui = player:FindFirstChild("PlayerGui")
				if pGui then
					local touchGui = pGui:FindFirstChild("TouchGui")
					if touchGui and touchGui:IsA("ScreenGui") then
						touchGui.Enabled = true
					end
				end
				if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter and spoofedDeviceMode == "MOBILE" then
					UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				end
			end

			if hookmetamethod and getnamecallmethod then
				if not player:GetAttribute("HDRX_DeviceHookApplied") then
					player:SetAttribute("HDRX_DeviceHookApplied", true)
					local oldNamecall
					oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
						local method = getnamecallmethod()
						if self == UserInputService and (method == "GetPlatform" or method == "GetLastInputType") then
							if spoofedDeviceMode == "PC" then
								return method == "GetPlatform" and Enum.Platform.Windows or Enum.UserInputType.Keyboard
							else
								return method == "GetPlatform" and Enum.Platform.Android or Enum.UserInputType.Touch
							end
						end
						return oldNamecall(self, ...)
					end)
				end
			end
		end)
	end

	local function applyMobilePcTouchOverride()
		syncDevicePlatformSignals()
	end

	local function applyFixLagAndFpsBooster()
		isFpsBoosterActive = true
		pcall(function()
			Lighting.GlobalShadows = false
			Lighting.FogEnd = 100000
			for _, eff in ipairs(Lighting:GetChildren()) do
				if eff:IsA("PostEffect") or eff:IsA("Atmosphere") or eff:IsA("BloomEffect") or eff:IsA("SunRaysEffect") or eff:IsA("DepthOfFieldEffect") then
					eff.Enabled = false
				end
			end
		end)
		pcall(function()
			for _, obj in ipairs(workspace:GetDescendants()) do
				if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
					obj.Enabled = false
				elseif obj:IsA("BasePart") then
					obj.Material = Enum.Material.SmoothPlastic
					obj.CastShadow = false
				end
			end
		end)
		pcall(function()
			if setfpscap then
				setfpscap(120)
			end
		end)
	end

	local function cleanWatermarksAndBg()
		pcall(function()
			local guiParentRef = getGuiParent()
			for _, guiObj in ipairs(guiParentRef:GetDescendants()) do
				if guiObj ~= screenGui and not guiObj:IsDescendantOf(screenGui) then
					local lname = string.lower(guiObj.Name)
					if lname:find("watermark") or lname:find("bg") or lname:find("background") then
						if guiObj:IsA("GuiObject") then
							guiObj.Visible = false
						end
					end
				end
			end
		end)
	end

	local function serializeSlots(slots)
		local exportPackage = {}
		for _, sData in ipairs(slots) do
			local slotData = {}
			for _, frameData in ipairs(sData) do
				table.insert(slotData, {
					CFrame = {frameData.CFrame:GetComponents()},
					Position = {frameData.Position.X, frameData.Position.Y, frameData.Position.Z},
					RawVelocity = {frameData.RawVelocity.X, frameData.RawVelocity.Y, frameData.RawVelocity.Z},
					CurrentState = frameData.CurrentState.Value,
					IsObstacle = frameData.IsObstacle and true or false,
					ObstaclePos = frameData.ObstaclePos,
					Animations = frameData.Animations or {},
				})
			end
			table.insert(exportPackage, slotData)
		end
		return HttpService:JSONEncode(exportPackage)
	end

	local function triggerBasecampReset()
		local playerGui = player:FindFirstChild("PlayerGui")
		if not playerGui then return end

		local function simulateClick(btn)
			pcall(function()
				if firesignal then
					pcall(function() firesignal(btn.Activated) end)
					pcall(function() firesignal(btn.MouseButton1Click) end)
				end
				btn.Activated:Fire()
				btn.MouseButton1Click:Fire()

				local pos = btn.AbsolutePosition
				local size = btn.AbsoluteSize
				if size.X > 0 and size.Y > 0 then
					local x = pos.X + (size.X / 2)
					local y = pos.Y + (size.Y / 2)
					pcall(function()
						VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
						task.wait(0.05)
						VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
					end)
				end
			end)
		end

		for _, guiObj in ipairs(playerGui:GetDescendants()) do
			if (guiObj:IsA("TextButton") or guiObj:IsA("ImageButton")) and guiObj.Visible then
				local name = string.lower(guiObj.Name)
				local text = guiObj:IsA("TextButton") and string.lower(guiObj.Text) or ""
				local parent = guiObj.Parent and string.lower(guiObj.Parent.Name) or ""

				if string.find(name, "reset") or string.find(name, "checkpoint") or string.find(name, "cp") or string.find(name, "bc") or string.find(name, "spawn") or string.find(name, "home") or string.find(text, "reset") or string.find(parent, "reset") or string.find(parent, "checkpoint") then
					simulateClick(guiObj)
				end
			end
		end

		task.wait(0.3)

		for _, guiObj in ipairs(playerGui:GetDescendants()) do
			if guiObj:IsA("TextButton") and guiObj.Visible then
				local text = string.lower(guiObj.Text)
				if string.find(text, "reset") or string.find(text, "ya") or string.find(text, "yes") or string.find(text, "ok") or string.find(text, "confirm") or string.find(text, "konfirmasi") then
					simulateClick(guiObj)
				end
			end
		end
	end

	local function getSpeedColor(speed)
		if not useSpeedGradient then
			return routeColor
		end
		if speed < 8 then
			return Color3.fromRGB(0, 180, 216)
		elseif speed < 18 then
			return routeColor
		elseif speed < 28 then
			return Color3.fromRGB(255, 214, 10)
		else
			return Color3.fromRGB(255, 0, 110)
		end
	end

	local function drawRouteSegment(posA, posB, speed, isObstacle)
		local distance = (posA - posB).Magnitude
		if distance < 0.05 then return end

		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.Size = isObstacle and Vector3.new(0.38, 0.38, distance) or Vector3.new(0.25, 0.25, distance)
		p.CFrame = CFrame.lookAt(posA:Lerp(posB, 0.5), posB)
		p.Color = isObstacle and obstacleColor or getSpeedColor(speed)
		p.Material = Enum.Material.Neon
		p.Transparency = showRoute and (isObstacle and 0.1 or 0.25) or 1
		p.Parent = workspace
		table.insert(visualParts, p)
		return p
	end

	local function filterAndSmoothData(targetData)
		if #targetData < 2 then return end
		for i = 2, #targetData - 1 do
			local prev = targetData[i-1]
			local curr = targetData[i]
			local nextFrame = targetData[i+1]
			curr.RawVelocity = (prev.RawVelocity + curr.RawVelocity + nextFrame.RawVelocity) / 3
		end
	end

	local function runRouteAndSpeedAnalysis(targetData)
		local data = targetData or recordedData
		if #data < 2 then return end
		clearVisualRoute()
		filterAndSmoothData(data)

		local totalHorizontalSpeed = 0
		local speedSampleCount = 0

		for i = 1, #data - 1 do
			local currentFrame = data[i]
			local nextFrame = data[i+1]

			local hVelocity = Vector3.new(currentFrame.RawVelocity.X, 0, currentFrame.RawVelocity.Z)
			local currentSpeed = hVelocity.Magnitude

			if currentSpeed > MOVEMENT_THRESHOLD then
				totalHorizontalSpeed = totalHorizontalSpeed + currentSpeed
				speedSampleCount = speedSampleCount + 1
			end

			local segObstacle = (currentFrame.IsObstacle or nextFrame.IsObstacle) and true or false
			local part = drawRouteSegment(currentFrame.Position, nextFrame.Position, currentSpeed, segObstacle)
			currentFrame.VisualPart = part
		end

		if speedSampleCount > 0 then
			averageHorizontalSpeed = totalHorizontalSpeed / speedSampleCount
		else
			averageHorizontalSpeed = 16
		end
	end

	local function findNearestFrameIndex(sourceData)
		if not rootPart or #sourceData == 0 then return 1 end

		local currentPos = rootPart.Position
		local nearestIdx = 1
		local minDistance = math.huge

		for i, frameData in ipairs(sourceData) do
			local dist = (frameData.Position - currentPos).Magnitude
			if dist < minDistance then
				minDistance = dist
				nearestIdx = i
			end
		end

		return nearestIdx
	end

	local function computeRouteTotalDistance(sourceData)
		if type(sourceData) ~= "table" or #sourceData < 2 then return 0 end
		local totalDist = 0
		for i = 1, #sourceData - 1 do
			totalDist = totalDist + (sourceData[i + 1].Position - sourceData[i].Position).Magnitude
		end
		return totalDist
	end

	local function computeReplayStepFromTargetMinutes(sourceData, minutesVal)
		if type(sourceData) ~= "table" or #sourceData < 2 then
			return AERIAL_BOOST_SPEED, 0, 0
		end
		local totalDist = computeRouteTotalDistance(sourceData)
		local totalSec = math.max(1, (tonumber(minutesVal) or 1) * 60)
		local neededSpeed = totalDist / totalSec
		local baseRefSpeed = math.max(8, averageHorizontalSpeed or 16)
		local stepRate = math.clamp(neededSpeed / baseRefSpeed, 0.15, 4.0)
		local estimatedSec = totalDist / math.max(0.5, baseRefSpeed * stepRate)
		return stepRate, totalDist, estimatedSec
	end

	--------------------------------------------------------------------
	-- TELEPORT LANGSUNG KE PEMAIN LAIN (TANPA BATAS/PENGARUH JARAK)
	--------------------------------------------------------------------
	local function teleportToTargetPlayerDirect()
		if enforceTrialOrKick() then return end
		if not selectedTargetPlayer then
			if tpStatusLbl then
				tpStatusLbl.Text = "Pilih dulu salah satu player di daftar bawah!"
				tpStatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return
		end

		local curChar = player.Character
		local curRoot = curChar and curChar:FindFirstChild("HumanoidRootPart")
		local curHum = curChar and curChar:FindFirstChildOfClass("Humanoid")
		local targetChar = selectedTargetPlayer.Character
		local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")

		if not curRoot or not targetRoot then
			if tpStatusLbl then
				tpStatusLbl.Text = "Karakter @" .. selectedTargetPlayer.Name .. " belum siap / sudah keluar."
				tpStatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return
		end

		local totalDist = (targetRoot.Position - curRoot.Position).Magnitude
		local destCf = targetRoot.CFrame * CFrame.new(0, 1.5, -4.5)

		pcall(function()
			if curHum then
				curHum.Sit = false
				curHum:ChangeState(Enum.HumanoidStateType.Running)
			end
			curRoot.AssemblyLinearVelocity = Vector3.zero
			curRoot.AssemblyAngularVelocity = Vector3.zero
			curRoot.CFrame = destCf
			if curChar.PivotTo then
				curChar:PivotTo(destCf)
			end
		end)

		task.delay(0.08, function()
			local tChar = selectedTargetPlayer and selectedTargetPlayer.Character
			local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
			local cChar = player.Character
			local cRoot = cChar and cChar:FindFirstChild("HumanoidRootPart")
			if tRoot and cRoot then
				local lockCf = tRoot.CFrame * CFrame.new(0, 1.5, -4.5)
				pcall(function()
					cRoot.AssemblyLinearVelocity = Vector3.zero
					cRoot.CFrame = lockCf
				end)
			end
		end)

		if tpStatusLbl then
			tpStatusLbl.Text = string.format(
				"Teleport langsung ke @%s berhasil (jarak awal %.0f stud).",
				selectedTargetPlayer.Name,
				totalDist
			)
			tpStatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
		end
	end

	--------------------------------------------------------------------
	-- ANTI JATUH KE OBSTACLE SEBELUMNYA (~10 METERAN / ~36 STUDS & DASAR RESPAWN)
	--------------------------------------------------------------------
	local function recoverToSafeObstacle()
		if not isAntiFallActive or isRecoveringFall or not rootPart or not humanoid then return end
		if humanoid.Health <= 0 then return end
		isRecoveringFall = true

		task.spawn(function()
			local maxAttempts = math.max(6, #safeObstacleStack + 4)
			local recovered = false

			for attempt = 1, maxAttempts do
				local candidate = nil
				if #safeObstacleStack > 0 then
					candidate = safeObstacleStack[#safeObstacleStack]
					if attempt > 1 and #safeObstacleStack > 1 then
						table.remove(safeObstacleStack, #safeObstacleStack)
						candidate = safeObstacleStack[#safeObstacleStack]
					end
				end

				local targetCf = candidate and candidate.cframe or lastSafeObstacleCFrame
				if not targetCf and #currentReplaySource > 0 then
					local fallbackIdx = math.clamp((lastSafeObstacleFrameIdx or math.floor(floatIndex)) - (attempt * 12), 1, #currentReplaySource)
					targetCf = currentReplaySource[fallbackIdx].CFrame
				end

				if targetCf then
					pcall(function()
						rootPart.AssemblyLinearVelocity = Vector3.zero
						rootPart.AssemblyAngularVelocity = Vector3.zero
						rootPart.CFrame = targetCf + Vector3.new(0, 1.5, 0)
						humanoid:ChangeState(Enum.HumanoidStateType.Running)
					end)

					if candidate and candidate.frameIdx then
						floatIndex = math.clamp(candidate.frameIdx, 1, math.max(1, #currentReplaySource))
						currentReplayIndex = math.floor(floatIndex + 0.5)
					end

					task.wait(0.24)
					if isCharacterGroundedOnObstacle() then
						recovered = true
						break
					end
				else
					break
				end
			end

			if not recovered and #currentReplaySource > 0 then
				local safeIdx = math.clamp(lastSafeObstacleFrameIdx or 1, 1, #currentReplaySource)
				pcall(function()
					rootPart.AssemblyLinearVelocity = Vector3.zero
					rootPart.CFrame = currentReplaySource[safeIdx].CFrame + Vector3.new(0, 1.8, 0)
				end)
				floatIndex = safeIdx
				currentReplayIndex = safeIdx
			end

			isRecoveringFall = false
		end)
	end

	--------------------------------------------------------------------
	-- DOUBLE JUMP HANDLER
	--------------------------------------------------------------------
	local function performDoubleJumpBoost()
		if not isDoubleJumpActive or not humanoid or not rootPart then return end
		if humanoid.Health <= 0 then return end
		local state = humanoid:GetState()
		local isAirborne = (state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping)
		if isAirborne and canDoubleJump then
			canDoubleJump = false
			jumpCountInAir = jumpCountInAir + 1
			pcall(function()
				humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				local currentVel = rootPart.AssemblyLinearVelocity
				local boostY = math.max(currentVel.Y, 0) + 46
				rootPart.AssemblyLinearVelocity = Vector3.new(currentVel.X * 1.05, math.clamp(boostY, 42, 68), currentVel.Z * 1.05)
			end)
		end
	end

	jumpRequestConn = UserInputService.JumpRequest:Connect(function()
		if trialExpired or not isDoubleJumpActive or not humanoid then return end
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Freefall then
			performDoubleJumpBoost()
		end
	end)

	--------------------------------------------------------------------
	-- FUNGSI AKSI TERPUSAT (DIPAKAI TOMBOL MENU & FLOATING BOX)
	--------------------------------------------------------------------
	local function updateSlotUI()
		if slotInfoLbl then
			slotInfoLbl.Text = "SLOT AKTIF: " .. tostring(activeSlotIndex) .. " / " .. tostring(#recordingSlots) .. " | FRAME: " .. tostring(#recordedData)
		end
	end

	local function startReplayLoop(sourceData, startIndex)
		if enforceTrialOrKick() then return end
		if type(sourceData) ~= "table" or #sourceData == 0 then return end
		currentReplaySource = sourceData
		floatIndex = math.clamp(startIndex or 1, 1, #currentReplaySource)
		currentReplayIndex = math.floor(floatIndex + 0.5)
		isPlaying = true
		isPaused = false
		if btnPause then btnPause.Text = "PAUSE" end
		if btnReplay then
			btnReplay.Text = "STOP REPLAY"
			btnReplay.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
		end
		setFloatingActiveVisual("replay", true, "REPLAY\n[ON]", "REPLAY\n[OFF]", Color3.fromRGB(16, 185, 129))

		task.spawn(function()
			local TARGET_FPS = 60
			local FRAME_TIME = 1 / TARGET_FPS
			local accumulatedTime = 0

			while isPlaying and not trialExpired do
				while isPlaying and not trialExpired and floatIndex <= #currentReplaySource do
					local deltaTime = RunService.Heartbeat:Wait()

					if isPaused then
						stopReplayAnimations()
						task.wait(0.1)
					elseif isRecoveringFall then
						task.wait(0.08)
					else
						accumulatedTime = accumulatedTime + deltaTime

						while accumulatedTime >= FRAME_TIME and isPlaying and not isPaused and not isRecoveringFall and not trialExpired and floatIndex <= #currentReplaySource do
							accumulatedTime = accumulatedTime - FRAME_TIME

							local dataIndex = math.clamp(math.floor(floatIndex + 0.5), 1, #currentReplaySource)
							local data = currentReplaySource[dataIndex]
							local nextData = currentReplaySource[math.clamp(dataIndex + 1, 1, #currentReplaySource)]
							if not rootPart or not humanoid then break end

							if data.IsObstacle and data.CFrame then
								recordSafeObstacleCheckpoint(dataIndex, data.CFrame, data.Position)
							end

							pcall(function()
								local rawVel = data.RawVelocity or Vector3.zero
								local targetCFrame = data.CFrame

								if isSmoothReplayActive then
									local alphaT = math.clamp(floatIndex - math.floor(floatIndex), 0, 1)
									if nextData and nextData.CFrame then
										targetCFrame = data.CFrame:Lerp(nextData.CFrame, alphaT)
									end
									if data.IsObstacle and nextData and nextData.CFrame then
										targetCFrame = rootPart.CFrame:Lerp(nextData.CFrame, 0.35)
										rawVel = Vector3.new(rawVel.X * 0.75, math.clamp(rawVel.Y, -25, 32), rawVel.Z * 0.75)
									end
									local currentVel = rootPart.AssemblyLinearVelocity
									rootPart.AssemblyLinearVelocity = currentVel:Lerp(rawVel, 0.38)
									local blendAlpha = data.IsObstacle and 0.28 or math.clamp(0.32 + (math.min(rawVel.Magnitude, 40) / 130), 0.32, 0.62)
									rootPart.CFrame = rootPart.CFrame:Lerp(targetCFrame, blendAlpha)
								else
									local currentVel = rootPart.AssemblyLinearVelocity
									rootPart.AssemblyLinearVelocity = currentVel:Lerp(rawVel, 0.55)
									local blendAlpha = math.clamp(0.42 + (math.min(rawVel.Magnitude, 40) / 100), 0.42, 0.78)
									rootPart.CFrame = rootPart.CFrame:Lerp(targetCFrame, blendAlpha)
								end

								if data.CurrentState == Enum.HumanoidStateType.Jumping then
									if humanoid:GetState() ~= Enum.HumanoidStateType.Jumping then
										humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
									end
								elseif data.CurrentState == Enum.HumanoidStateType.Freefall then
									if humanoid:GetState() ~= Enum.HumanoidStateType.Freefall then
										humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
									end
								elseif data.CurrentState == Enum.HumanoidStateType.Running then
									if humanoid:GetState() ~= Enum.HumanoidStateType.Running then
										humanoid:ChangeState(Enum.HumanoidStateType.Running)
									end
								end

								if not activeCustomAnimMode and data.Animations and #data.Animations > 0 then
									applyRecordedAnimations(data.Animations)
								end
							end)

							local stepRate = AERIAL_BOOST_SPEED
							if targetDurationMinutes and #currentReplaySource > 1 then
								stepRate = computeReplayStepFromTargetMinutes(currentReplaySource, targetDurationMinutes)
							else
								local isAerialTrick = (data.CurrentState == Enum.HumanoidStateType.Jumping or data.CurrentState == Enum.HumanoidStateType.Freefall)
								stepRate = (isAerialTrick and AERIAL_BOOST_SPEED > 1.0) and AERIAL_BOOST_SPEED or math.max(0.25, AERIAL_BOOST_SPEED)
							end

							floatIndex = floatIndex + stepRate
							currentReplayIndex = math.floor(floatIndex + 0.5)
						end
					end
				end

				if not isPlaying or trialExpired then break end

				if isLoopActive then
					stopReplayAnimations()
					if rootPart and #currentReplaySource > 0 then
						rootPart.CFrame = currentReplaySource[#currentReplaySource].CFrame
					end
					task.wait(0.1)
					triggerBasecampReset()
					task.wait(0.4)
					floatIndex = 1
					if rootPart and #currentReplaySource > 0 then
						rootPart.CFrame = currentReplaySource[1].CFrame
					end
					task.wait(0.1)
				else
					break
				end
			end

			stopReplayAnimations()
			if not isPaused and not trialExpired then
				pcall(function()
					if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Running) end
				end)
				isPlaying = false
				if btnPause then btnPause.Text = "PAUSE / RESUME" end
				if btnReplay then
					btnReplay.Text = "REPLAY RUTE"
					btnReplay.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
				end
				setFloatingActiveVisual("replay", false, "REPLAY\n[ON]", "REPLAY\n[OFF]", Color3.fromRGB(16, 185, 129))
			end
		end)
	end

	local function actionToggleRecord()
		if enforceTrialOrKick() then return end
		if isRecording then
			isRecording = false
			if btnRecord then
				btnRecord.Text = "RECORD GERAKAN"
				btnRecord.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
			end

			if isPatching then
				isPatching = false
				local finalMerged = {}
				for _, f in ipairs(patcholdData) do
					table.insert(finalMerged, f)
				end
				for _, f in ipairs(recordedData) do
					table.insert(finalMerged, f)
				end
				recordedData = finalMerged
			end

			recordingSlots[activeSlotIndex] = recordedData
			if #recordedData >= 2 then
				runRouteAndSpeedAnalysis(recordedData)
			end
			updateSlotUI()
			setFloatingActiveVisual("rec", false, "REC\n[ON]", "REC\n[OFF]", Color3.fromRGB(239, 68, 68))
			return
		end
		if isPlaying or isRollingBack or isPatching then return end
		isRecording = true
		if btnRecord then
			btnRecord.Text = "● STOP REKAMAN"
			btnRecord.BackgroundColor3 = Color3.fromRGB(185, 28, 28)
		end
		setFloatingActiveVisual("rec", true, "REC\n[ON]", "REC\n[OFF]", Color3.fromRGB(239, 68, 68))
	end

	local function actionToggleReplay()
		if enforceTrialOrKick() then return end
		if isPlaying then
			isPlaying = false
			isPaused = false
			stopReplayAnimations()
			if btnPause then btnPause.Text = "PAUSE / RESUME" end
			if btnReplay then
				btnReplay.Text = "REPLAY RUTE"
				btnReplay.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
			end
			setFloatingActiveVisual("replay", false, "REPLAY\n[ON]", "REPLAY\n[OFF]", Color3.fromRGB(16, 185, 129))
			return
		end
		if isRecording or isRollingBack or #recordedData == 0 then return end
		local nearestIdx = findNearestFrameIndex(recordedData)
		pcall(function()
			if rootPart and recordedData[nearestIdx] then
				rootPart.CFrame = recordedData[nearestIdx].CFrame
			end
		end)
		startReplayLoop(recordedData, nearestIdx)
	end

	local function actionTogglePause()
		if enforceTrialOrKick() then return end
		if not isPlaying or #currentReplaySource == 0 then return end
		isPaused = not isPaused
		if isPaused then
			if btnPause then btnPause.Text = "RESUME (NEAREST)" end
			stopReplayAnimations()
		else
			if btnPause then btnPause.Text = "PAUSE" end
			local nearestIdx = findNearestFrameIndex(currentReplaySource)
			floatIndex = nearestIdx
			currentReplayIndex = nearestIdx
			if recordedData[nearestIdx] and rootPart then
				pcall(function()
					rootPart.CFrame = recordedData[nearestIdx].CFrame
				end)
			end
		end
		setFloatingActiveVisual("pause", isPaused, "PAUSED\n[ON]", "PAUSE\n[OFF]", Color3.fromRGB(245, 158, 11))
	end

	local function actionStepback()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or isRollingBack or #recordedData == 0 then return end
		isRollingBack = true
		local stepCount = math.min(45, #recordedData)
		for _ = 1, stepCount do
			local lastIndex = #recordedData
			if lastIndex > 0 then
				local data = recordedData[lastIndex]
				if data.VisualPart and data.VisualPart.Parent then
					data.VisualPart:Destroy()
					local idx = table.find(visualParts, data.VisualPart)
					if idx then table.remove(visualParts, idx) end
				end
				table.remove(recordedData, lastIndex)
			end
		end
		recordingSlots[activeSlotIndex] = recordedData
		if #recordedData > 0 and rootPart then
			pcall(function()
				rootPart.CFrame = recordedData[#recordedData].CFrame
			end)
		end
		updateSlotUI()
		isRollingBack = false
	end

	local function actionToggleMirage()
		if enforceTrialOrKick() then return end
		if isPlaying then
			isPlaying = false
			isPaused = false
			stopReplayAnimations()
			if btnMirage then
				btnMirage.Text = "MIRAGE (GABUNG ALL SLOT)"
				btnMirage.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
			end
			setFloatingActiveVisual("mirage", false, "MIRAGE\n[ON]", "MIRAGE\n[OFF]", Color3.fromRGB(139, 92, 246))
			return
		end
		if isRecording or isRollingBack or #recordingSlots == 0 then return end

		local mergedData = {}
		for _, slotContent in ipairs(recordingSlots) do
			for _, frameData in ipairs(slotContent) do
				table.insert(mergedData, {
					CFrame = frameData.CFrame,
					Position = frameData.Position,
					RawVelocity = frameData.RawVelocity,
					CurrentState = frameData.CurrentState,
					IsObstacle = frameData.IsObstacle,
					ObstaclePos = frameData.ObstaclePos,
					Animations = frameData.Animations,
					VisualPart = nil
				})
			end
		end

		if #mergedData == 0 then return end

		table.insert(recordingSlots, mergedData)
		activeSlotIndex = #recordingSlots
		recordedData = recordingSlots[activeSlotIndex]
		runRouteAndSpeedAnalysis(recordedData)
		updateSlotUI()

		if btnMirage then
			btnMirage.Text = "MIRAGE: [ON]"
			btnMirage.BackgroundColor3 = Color3.fromRGB(109, 40, 217)
		end
		setFloatingActiveVisual("mirage", true, "MIRAGE\n[ON]", "MIRAGE\n[OFF]", Color3.fromRGB(139, 92, 246))
		local nearestIdx = findNearestFrameIndex(recordedData)
		startReplayLoop(recordedData, nearestIdx)
	end

	local function actionNextSlot()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or #recordingSlots == 0 then return end
		activeSlotIndex = (activeSlotIndex % #recordingSlots) + 1
		recordedData = recordingSlots[activeSlotIndex] or {}
		clearVisualRoute()
		if #recordedData > 0 then runRouteAndSpeedAnalysis(recordedData) end
		updateSlotUI()
		setFloatingActiveVisual("slot", true, "SLOT " .. tostring(activeSlotIndex) .. "\n[AKTIF]", "SLOT\n[OFF]", Color3.fromRGB(59, 130, 246))
	end

	local function actionToggleSpeedBoost()
		if enforceTrialOrKick() then return end
		local currentVal = tonumber(aerialBoostInputBox and aerialBoostInputBox.Text) or AERIAL_BOOST_SPEED
		if currentVal <= 1.0 then
			AERIAL_BOOST_SPEED = 1.15
			if aerialBoostInputBox then aerialBoostInputBox.Text = "1.15" end
			setFloatingActiveVisual("speed", true, "SPD\n1.15x", "SPD\n1.0x", Color3.fromRGB(52, 211, 153))
		else
			AERIAL_BOOST_SPEED = 1.0
			if aerialBoostInputBox then aerialBoostInputBox.Text = "1.0" end
			setFloatingActiveVisual("speed", false, "SPD\n1.15x", "SPD\n1.0x", Color3.fromRGB(52, 211, 153))
		end
	end

	local function actionToggleDoubleJump()
		if enforceTrialOrKick() then return end
		isDoubleJumpActive = not isDoubleJumpActive
		canDoubleJump = isDoubleJumpActive
		if btnDoubleJump then
			btnDoubleJump.Text = isDoubleJumpActive and "DOUBLE JUMP: [ON]" or "DOUBLE JUMP: [OFF]"
			btnDoubleJump.BackgroundColor3 = isDoubleJumpActive and Color3.fromRGB(168, 85, 247) or Color3.fromRGB(51, 65, 85)
		end
		setFloatingActiveVisual("djump", isDoubleJumpActive, "2X JUMP\n[ON]", "2X JUMP\n[OFF]", Color3.fromRGB(168, 85, 247))
	end

	local function actionToggleAntiFall()
		if enforceTrialOrKick() then return end
		isAntiFallActive = not isAntiFallActive
		if btnAntiFall then
			btnAntiFall.Text = isAntiFallActive and "ANTI JATUH OBSTACLE: [ON]" or "ANTI JATUH OBSTACLE: [OFF]"
			btnAntiFall.BackgroundColor3 = isAntiFallActive and Color3.fromRGB(16, 185, 129) or Color3.fromRGB(51, 65, 85)
		end
		setFloatingActiveVisual("antifall", isAntiFallActive, "ANTI FALL\n[ON]", "ANTI FALL\n[OFF]", Color3.fromRGB(16, 185, 129))
	end

	--------------------------------------------------------------------
	-- ROOT SCREENGUI & FLOATING LAYER (KOTAK KECIL DRAGGABLE TOGGLE)
	--------------------------------------------------------------------
	local guiParent = getGuiParent()
	local existingMain = guiParent:FindFirstChild("MotionCoreHDRX_RightUI")
	if existingMain then existingMain:Destroy() end

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "MotionCoreHDRX_RightUI"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 999999
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = guiParent

	floatingLayer = Instance.new("Frame")
	floatingLayer.Name = "FloatingWidgetsLayer"
	floatingLayer.Size = UDim2.new(1, 0, 1, 0)
	floatingLayer.BackgroundTransparency = 1
	floatingLayer.Parent = screenGui

	local defaultFloatOffset = 0
	local function createFloatingBox(keyId, shortLabel, accentColor, onTrigger)
		if floatingRegistry[keyId] then
			local existing = floatingRegistry[keyId]
			existing.box.Visible = not existing.box.Visible
			return existing
		end

		local box = Instance.new("Frame")
		box.Name = "Float_" .. keyId
		box.Size = UDim2.new(0, 58, 0, 44)
		box.Position = UDim2.new(0.03, (defaultFloatOffset % 4) * 64, 0.22, math.floor(defaultFloatOffset / 4) * 50)
		defaultFloatOffset = defaultFloatOffset + 1
		box.BackgroundColor3 = Color3.fromRGB(16, 18, 25)
		box.BorderSizePixel = 0
		box.Active = true
		box.Parent = floatingLayer
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)

		local bStroke = Instance.new("UIStroke")
		bStroke.Thickness = 2
		bStroke.Color = accentColor or Color3.fromRGB(56, 189, 248)
		bStroke.Parent = box

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -4, 1, -4)
		lbl.Position = UDim2.new(0, 2, 0, 2)
		lbl.BackgroundTransparency = 1
		lbl.Text = shortLabel
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 8
		lbl.TextWrapped = true
		lbl.Parent = box

		makeDraggable(box, box, function()
			if enforceTrialOrKick() then return end
			if type(onTrigger) == "function" then
				onTrigger()
			end
		end)

		local entry = { box = box, label = lbl, stroke = bStroke }
		floatingRegistry[keyId] = entry
		return entry
	end

	--------------------------------------------------------------------
	-- MAIN FRAME HDRX EDITIONS (SIDEBAR KANAN + KONTEN KIRI)
	--------------------------------------------------------------------
	local mainFrame = Instance.new("Frame")
	mainFrame.Size = UDim2.new(0, 456, 0, 326)
	mainFrame.Position = UDim2.new(0.5, -228, 0.20, 0)
	mainFrame.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
	mainFrame.BorderSizePixel = 0
	mainFrame.Active = true
	mainFrame.Parent = screenGui
	Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

	local neonStroke = Instance.new("UIStroke")
	neonStroke.Thickness = 2
	neonStroke.Color = Color3.fromRGB(56, 189, 248)
	neonStroke.Transparency = 0.15
	neonStroke.Parent = mainFrame

	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, 0, 0, 32)
	topBar.BackgroundColor3 = Color3.fromRGB(23, 27, 36)
	topBar.BorderSizePixel = 0
	topBar.Active = true
	topBar.Parent = mainFrame
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)
	makeDraggable(mainFrame, topBar)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.68, 0, 1, 0)
	title.Position = UDim2.new(0, 12, 0, 0)
	title.Text = "HDRX EDITIONS"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 10
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.BackgroundTransparency = 1
	title.Parent = topBar

	local btnHide = Instance.new("TextButton")
	btnHide.Size = UDim2.new(0, 26, 0, 20)
	btnHide.Position = UDim2.new(1, -58, 0, 6)
	btnHide.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
	btnHide.Text = "—"
	btnHide.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnHide.Font = Enum.Font.GothamBold
	btnHide.TextSize = 11
	btnHide.BorderSizePixel = 0
	btnHide.Parent = topBar
	Instance.new("UICorner", btnHide).CornerRadius = UDim.new(0, 5)

	local btnClose = Instance.new("TextButton")
	btnClose.Size = UDim2.new(0, 26, 0, 20)
	btnClose.Position = UDim2.new(1, -29, 0, 6)
	btnClose.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
	btnClose.Text = "✕"
	btnClose.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnClose.Font = Enum.Font.GothamBold
	btnClose.TextSize = 10
	btnClose.BorderSizePixel = 0
	btnClose.Parent = topBar
	Instance.new("UICorner", btnClose).CornerRadius = UDim.new(0, 5)

	local restoreBtn = Instance.new("TextButton")
	restoreBtn.Size = UDim2.new(0, 118, 0, 28)
	restoreBtn.Position = UDim2.new(0, 10, 0.12, 0)
	restoreBtn.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
	restoreBtn.Text = "HDRX EDITIONS"
	restoreBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	restoreBtn.Font = Enum.Font.GothamBold
	restoreBtn.TextSize = 9
	restoreBtn.BorderSizePixel = 0
	restoreBtn.Visible = false
	restoreBtn.Parent = screenGui
	Instance.new("UICorner", restoreBtn).CornerRadius = UDim.new(0, 7)
	makeDraggable(restoreBtn, restoreBtn)

	local contentContainer = Instance.new("Frame")
	contentContainer.Size = UDim2.new(1, -138, 1, -40)
	contentContainer.Position = UDim2.new(0, 8, 0, 36)
	contentContainer.BackgroundTransparency = 1
	contentContainer.Parent = mainFrame

	local rightSidebar = Instance.new("Frame")
	rightSidebar.Size = UDim2.new(0, 122, 1, -40)
	rightSidebar.Position = UDim2.new(1, -128, 0, 36)
	rightSidebar.BackgroundColor3 = Color3.fromRGB(21, 25, 34)
	rightSidebar.BorderSizePixel = 0
	rightSidebar.Parent = mainFrame
	Instance.new("UICorner", rightSidebar).CornerRadius = UDim.new(0, 8)

	local tabNames = {
		"RECORDER",
		"PENGATURAN",
		"SAVE/LOAD",
		"FIX BUG",
		"TELEPORT",
		"ANIMASI",
		"SET WARNA",
	}

	local tabButtons = {}
	local activeTabIdx = 1

	local function createScrollTab(canvasHeight)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, 0, 1, 0)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 4
		scroll.CanvasSize = UDim2.new(0, 0, 0, canvasHeight or 320)
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.ScrollBarImageColor3 = Color3.fromRGB(56, 189, 248)
		scroll.Visible = false
		scroll.Parent = contentContainer
		return scroll
	end

	local pageRecorder   = createScrollTab(240)
	local pagePengaturan = createScrollTab(320)
	local pageSaveLoad   = createScrollTab(330)
	local pageFixBug     = createScrollTab(260)
	local pageTeleport   = createScrollTab(260)
	local pageAnimasi    = createScrollTab(260)
	local pageSetWarna   = createScrollTab(240)

	local orderedPages = {
		pageRecorder,
		pagePengaturan,
		pageSaveLoad,
		pageFixBug,
		pageTeleport,
		pageAnimasi,
		pageSetWarna,
	}

	local function refreshTabVisuals()
		local activeCol = isFullMenuRgbActive and Color3.fromHSV((tick() % 5) / 5, 0.85, 0.95) or Color3.fromRGB(14, 165, 233)
		for i, btn in ipairs(tabButtons) do
			if i == activeTabIdx then
				btn.BackgroundColor3 = activeCol
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				btn.BackgroundColor3 = isFullMenuRgbActive and Color3.fromRGB(28, 30, 42) or Color3.fromRGB(32, 37, 49)
				btn.TextColor3 = Color3.fromRGB(185, 195, 210)
			end
		end
	end

	local function switchTab(idx)
		activeTabIdx = idx
		for i, page in ipairs(orderedPages) do
			page.Visible = (i == idx)
		end
		refreshTabVisuals()
	end

	for i, name in ipairs(tabNames) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -10, 0, 25)
		btn.Position = UDim2.new(0, 5, 0, 5 + (i - 1) * 29)
		btn.BackgroundColor3 = Color3.fromRGB(32, 37, 49)
		btn.Text = name
		btn.TextColor3 = Color3.fromRGB(185, 195, 210)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 8
		btn.BorderSizePixel = 0
		btn.Parent = rightSidebar
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
		btn.MouseButton1Click:Connect(function()
			switchTab(i)
		end)
		table.insert(tabButtons, btn)
	end

	trialLabel = Instance.new("TextLabel")
	trialLabel.Size = UDim2.new(1, -10, 0, 24)
	trialLabel.Position = UDim2.new(0, 5, 1, -29)
	trialLabel.BackgroundColor3 = Color3.fromRGB(29, 34, 46)
	trialLabel.Text = "VIP: " .. formatHMS(getRemainingSeconds())
	trialLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
	trialLabel.Font = Enum.Font.GothamBold
	trialLabel.TextSize = 8
	trialLabel.Parent = rightSidebar
	Instance.new("UICorner", trialLabel).CornerRadius = UDim.new(0, 5)

	switchTab(1)

	local function createActionButton(parent, text, color, yPos, xPos, width, height)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, width, 0, height or 26)
		btn.Position = UDim2.new(0, xPos or 4, 0, yPos)
		btn.BackgroundColor3 = color
		btn.Text = text
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 8
		btn.BorderSizePixel = 0
		btn.Parent = parent
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
		return btn
	end

	local function createFloatToggleBtn(parent, yPos, xPos, onToggleFloat)
		local fBtn = Instance.new("TextButton")
		fBtn.Size = UDim2.new(0, 44, 0, 26)
		fBtn.Position = UDim2.new(0, xPos, 0, yPos)
		fBtn.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
		fBtn.Text = "FLOAT:OFF"
		fBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
		fBtn.Font = Enum.Font.GothamBold
		fBtn.TextSize = 7
		fBtn.BorderSizePixel = 0
		fBtn.Parent = parent
		Instance.new("UICorner", fBtn).CornerRadius = UDim.new(0, 5)

		local active = false
		fBtn.MouseButton1Click:Connect(function()
			active = not active
			fBtn.Text = active and "FLOAT:ON" or "FLOAT:OFF"
			fBtn.BackgroundColor3 = active and Color3.fromRGB(16, 185, 129) or Color3.fromRGB(51, 65, 85)
			if type(onToggleFloat) == "function" then
				onToggleFloat(active)
			end
		end)
		return fBtn
	end

	--------------------------------------------------------------------
	-- TAB 1: RECORDER
	--------------------------------------------------------------------
	btnRecord = createActionButton(pageRecorder, "RECORD GERAKAN", Color3.fromRGB(239, 68, 68), 6, 4, 252, 26)
	createFloatToggleBtn(pageRecorder, 6, 260, function(state)
		local entry = createFloatingBox("rec", isRecording and "REC\n[ON]" or "REC\n[OFF]", Color3.fromRGB(239, 68, 68), actionToggleRecord)
		entry.box.Visible = state
		setFloatingActiveVisual("rec", isRecording, "REC\n[ON]", "REC\n[OFF]", Color3.fromRGB(239, 68, 68))
	end)

	btnReplay = createActionButton(pageRecorder, "REPLAY RUTE", Color3.fromRGB(16, 185, 129), 36, 4, 252, 26)
	createFloatToggleBtn(pageRecorder, 36, 260, function(state)
		local entry = createFloatingBox("replay", isPlaying and "REPLAY\n[ON]" or "REPLAY\n[OFF]", Color3.fromRGB(16, 185, 129), actionToggleReplay)
		entry.box.Visible = state
		setFloatingActiveVisual("replay", isPlaying, "REPLAY\n[ON]", "REPLAY\n[OFF]", Color3.fromRGB(16, 185, 129))
	end)

	btnPause = createActionButton(pageRecorder, "PAUSE / RESUME", Color3.fromRGB(245, 158, 11), 66, 4, 252, 26)
	createFloatToggleBtn(pageRecorder, 66, 260, function(state)
		local entry = createFloatingBox("pause", isPaused and "PAUSED\n[ON]" or "PAUSE\n[OFF]", Color3.fromRGB(245, 158, 11), actionTogglePause)
		entry.box.Visible = state
		setFloatingActiveVisual("pause", isPaused, "PAUSED\n[ON]", "PAUSE\n[OFF]", Color3.fromRGB(245, 158, 11))
	end)

	btnStepback = createActionButton(pageRecorder, "STEPBACK (-45 FRAME)", Color3.fromRGB(14, 165, 233), 96, 4, 252, 26)
	createFloatToggleBtn(pageRecorder, 96, 260, function(state)
		local entry = createFloatingBox("stepback", "STEP -45\n[KLIK]", Color3.fromRGB(14, 165, 233), function()
			actionStepback()
			setFloatingActiveVisual("stepback", true, "STEP -45\n[DONE]", "STEP -45\n[KLIK]", Color3.fromRGB(14, 165, 233))
			task.delay(0.25, function()
				setFloatingActiveVisual("stepback", false, "STEP -45\n[DONE]", "STEP -45\n[KLIK]", Color3.fromRGB(14, 165, 233))
			end)
		end)
		entry.box.Visible = state
	end)

	btnMirage = createActionButton(pageRecorder, "MIRAGE (GABUNG ALL SLOT)", Color3.fromRGB(139, 92, 246), 126, 4, 252, 26)
	createFloatToggleBtn(pageRecorder, 126, 260, function(state)
		local entry = createFloatingBox("mirage", isPlaying and "MIRAGE\n[ON]" or "MIRAGE\n[OFF]", Color3.fromRGB(139, 92, 246), actionToggleMirage)
		entry.box.Visible = state
		setFloatingActiveVisual("mirage", isPlaying, "MIRAGE\n[ON]", "MIRAGE\n[OFF]", Color3.fromRGB(139, 92, 246))
	end)

	slotInfoLbl = Instance.new("TextLabel")
	slotInfoLbl.Size = UDim2.new(0, 300, 0, 18)
	slotInfoLbl.Position = UDim2.new(0, 4, 0, 156)
	slotInfoLbl.BackgroundTransparency = 1
	slotInfoLbl.Text = "SLOT AKTIF: 1 / 1"
	slotInfoLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
	slotInfoLbl.Font = Enum.Font.GothamBold
	slotInfoLbl.TextSize = 8
	slotInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
	slotInfoLbl.Parent = pageRecorder

	btnAddSlot  = createActionButton(pageRecorder, "+ SLOT", Color3.fromRGB(59, 130, 246), 176, 4, 82, 24)
	btnNextSlot = createActionButton(pageRecorder, "GANTI SLOT", Color3.fromRGB(14, 165, 233), 176, 90, 84, 24)
	btnDelSlot  = createActionButton(pageRecorder, "HAPUS SLOT", Color3.fromRGB(220, 38, 38), 176, 178, 78, 24)
	createFloatToggleBtn(pageRecorder, 176, 260, function(state)
		local entry = createFloatingBox("slot", "SLOT " .. tostring(activeSlotIndex) .. "\n[GANTI]", Color3.fromRGB(59, 130, 246), actionNextSlot)
		entry.box.Visible = state
	end)

	--------------------------------------------------------------------
	-- TAB 2: PENGATURAN
	--------------------------------------------------------------------
	aerialBoostInputBox = Instance.new("TextBox")
	aerialBoostInputBox.Size = UDim2.new(0, 122, 0, 24)
	aerialBoostInputBox.Position = UDim2.new(0, 4, 0, 4)
	aerialBoostInputBox.BackgroundColor3 = Color3.fromRGB(28, 33, 44)
	aerialBoostInputBox.TextColor3 = Color3.fromRGB(52, 211, 153)
	aerialBoostInputBox.PlaceholderText = "Boost Speed (1.15)"
	aerialBoostInputBox.Text = "1.15"
	aerialBoostInputBox.Font = Enum.Font.GothamBold
	aerialBoostInputBox.TextSize = 8
	aerialBoostInputBox.ClearTextOnFocus = false
	aerialBoostInputBox.Parent = pagePengaturan
	Instance.new("UICorner", aerialBoostInputBox).CornerRadius = UDim.new(0, 5)

	targetMinutesBox = Instance.new("TextBox")
	targetMinutesBox.Size = UDim2.new(0, 126, 0, 24)
	targetMinutesBox.Position = UDim2.new(0, 130, 0, 4)
	targetMinutesBox.BackgroundColor3 = Color3.fromRGB(28, 33, 44)
	targetMinutesBox.TextColor3 = Color3.fromRGB(250, 204, 21)
	targetMinutesBox.PlaceholderText = "Target Menit (cth 5)"
	targetMinutesBox.Text = ""
	targetMinutesBox.Font = Enum.Font.GothamBold
	targetMinutesBox.TextSize = 8
	targetMinutesBox.ClearTextOnFocus = false
	targetMinutesBox.Parent = pagePengaturan
	Instance.new("UICorner", targetMinutesBox).CornerRadius = UDim.new(0, 5)

	createFloatToggleBtn(pagePengaturan, 4, 260, function(state)
		local isBoostOn = AERIAL_BOOST_SPEED > 1.0
		local entry = createFloatingBox("speed", isBoostOn and ("SPD\n" .. tostring(AERIAL_BOOST_SPEED) .. "x") or "SPD\n1.0x", Color3.fromRGB(52, 211, 153), actionToggleSpeedBoost)
		entry.box.Visible = state
		setFloatingActiveVisual("speed", isBoostOn, "SPD\n" .. tostring(AERIAL_BOOST_SPEED) .. "x", "SPD\n1.0x", Color3.fromRGB(52, 211, 153))
	end)

	btnApplyMinutes = createActionButton(pagePengaturan, "ATUR KECEPATAN SESUAI TARGET MENIT", Color3.fromRGB(217, 119, 6), 32, 4, 252, 22)
	btnClearMinutes = createActionButton(pagePengaturan, "RESET", Color3.fromRGB(71, 85, 105), 32, 260, 44, 22)

	btnDoubleJump = createActionButton(pagePengaturan, "DOUBLE JUMP: [OFF]", Color3.fromRGB(51, 65, 85), 58, 4, 252, 24)
	createFloatToggleBtn(pagePengaturan, 58, 260, function(state)
		local entry = createFloatingBox("djump", isDoubleJumpActive and "2X JUMP\n[ON]" or "2X JUMP\n[OFF]", Color3.fromRGB(168, 85, 247), actionToggleDoubleJump)
		entry.box.Visible = state
		setFloatingActiveVisual("djump", isDoubleJumpActive, "2X JUMP\n[ON]", "2X JUMP\n[OFF]", Color3.fromRGB(168, 85, 247))
	end)

	btnDeviceSwitch   = createActionButton(pagePengaturan, "PERANGKAT: [MOBILE]", Color3.fromRGB(16, 185, 129), 86, 4, 148, 24)
	btnDeviceOverride = createActionButton(pagePengaturan, "TOUCH+KB OVERRIDE: [ON]", Color3.fromRGB(14, 165, 233), 86, 156, 148, 24)
	btnSmoothReplay   = createActionButton(pagePengaturan, "SMOOTH REPLAY: [ON]", Color3.fromRGB(16, 185, 129), 114, 4, 148, 24)
	btnVisual         = createActionButton(pagePengaturan, "VISUAL RUTE: [ON]", Color3.fromRGB(51, 65, 85), 114, 156, 148, 24)
	btnLoop           = createActionButton(pagePengaturan, "AUTO LOOP: [OFF]", Color3.fromRGB(51, 65, 85), 142, 4, 148, 24)
	btnCekInfo        = createActionButton(pagePengaturan, "CEK WAKTU & UID", Color3.fromRGB(234, 179, 8), 142, 156, 148, 24)
	btnCekInfo.TextColor3 = Color3.fromRGB(15, 23, 42)

	configInfoLbl = Instance.new("TextLabel")
	configInfoLbl.Size = UDim2.new(0, 300, 0, 62)
	configInfoLbl.Position = UDim2.new(0, 4, 0, 170)
	configInfoLbl.BackgroundTransparency = 1
	configInfoLbl.Text = "@" .. player.Name .. " | UID: " .. tostring(player.UserId) .. " | Mode: " .. spoofedDeviceMode
	configInfoLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	configInfoLbl.Font = Enum.Font.Gotham
	configInfoLbl.TextSize = 8
	configInfoLbl.TextWrapped = true
	configInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
	configInfoLbl.Parent = pagePengaturan

	--------------------------------------------------------------------
	-- TAB 3: SAVE/LOAD
	--------------------------------------------------------------------
	local fileNameBox = Instance.new("TextBox")
	fileNameBox.Size = UDim2.new(0, 300, 0, 24)
	fileNameBox.Position = UDim2.new(0, 4, 0, 6)
	fileNameBox.BackgroundColor3 = Color3.fromRGB(28, 33, 44)
	fileNameBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	fileNameBox.PlaceholderText = "Nama File JSON / Share Code..."
	fileNameBox.Text = ""
	fileNameBox.Font = Enum.Font.Gotham
	fileNameBox.TextSize = 8
	fileNameBox.ClearTextOnFocus = false
	fileNameBox.Parent = pageSaveLoad
	Instance.new("UICorner", fileNameBox).CornerRadius = UDim.new(0, 5)

	local btnSaveFile = createActionButton(pageSaveLoad, "SAVE JSON", Color3.fromRGB(22, 163, 74), 34, 4, 96, 24)
	local btnLoadFile = createActionButton(pageSaveLoad, "LOAD JSON", Color3.fromRGB(14, 165, 233), 34, 106, 96, 24)
	local btnRefresh  = createActionButton(pageSaveLoad, "REFRESH", Color3.fromRGB(99, 102, 241), 34, 208, 96, 24)

	local btnShare  = createActionButton(pageSaveLoad, "COPY SHARE", Color3.fromRGB(217, 119, 6), 62, 4, 147, 22)
	local btnImport = createActionButton(pageSaveLoad, "IMPORT KODE", Color3.fromRGB(124, 58, 237), 62, 157, 147, 22)

	local searchMapBox = Instance.new("TextBox")
	searchMapBox.Size = UDim2.new(0, 300, 0, 22)
	searchMapBox.Position = UDim2.new(0, 4, 0, 88)
	searchMapBox.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
	searchMapBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	searchMapBox.PlaceholderText = "Cari pilihan map JSON..."
	searchMapBox.Text = ""
	searchMapBox.Font = Enum.Font.Gotham
	searchMapBox.TextSize = 8
	searchMapBox.ClearTextOnFocus = false
	searchMapBox.Parent = pageSaveLoad
	Instance.new("UICorner", searchMapBox).CornerRadius = UDim.new(0, 5)

	local fileListFrame = Instance.new("ScrollingFrame")
	fileListFrame.Size = UDim2.new(0, 300, 0, 120)
	fileListFrame.Position = UDim2.new(0, 4, 0, 114)
	fileListFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 35)
	fileListFrame.BorderSizePixel = 0
	fileListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	fileListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	fileListFrame.ScrollBarThickness = 4
	fileListFrame.ScrollingDirection = Enum.ScrollingDirection.Y
	fileListFrame.Parent = pageSaveLoad
	Instance.new("UICorner", fileListFrame).CornerRadius = UDim.new(0, 5)

	local fileListLayout = Instance.new("UIListLayout")
	fileListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	fileListLayout.Padding = UDim.new(0, 3)
	fileListLayout.Parent = fileListFrame

	local fileEntries = {}
	local noMatchLbl = Instance.new("TextLabel")
	noMatchLbl.Size = UDim2.new(1, 0, 0, 20)
	noMatchLbl.BackgroundTransparency = 1
	noMatchLbl.Text = "Map JSON tidak ditemukan."
	noMatchLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	noMatchLbl.Font = Enum.Font.Gotham
	noMatchLbl.TextSize = 8
	noMatchLbl.Visible = false
	noMatchLbl.Parent = fileListFrame

	local function applySearchFilter()
		local query = string.lower(searchMapBox.Text or ""):match("^%s*(.-)%s*$") or ""
		local visibleCount = 0
		for _, entry in ipairs(fileEntries) do
			if entry.button and entry.button.Parent then
				local matched = (query == "") or (string.find(string.lower(entry.name), query, 1, true) ~= nil)
				entry.button.Visible = matched
				if matched then visibleCount = visibleCount + 1 end
			end
		end
		noMatchLbl.Visible = (#fileEntries > 0 and visibleCount == 0)
	end
	searchMapBox:GetPropertyChangedSignal("Text"):Connect(applySearchFilter)

	infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(0, 300, 0, 42)
	infoLabel.Position = UDim2.new(0, 4, 0, 240)
	infoLabel.BackgroundTransparency = 1
	infoLabel.Text = "Pilih map JSON atau simpan/muat file."
	infoLabel.TextColor3 = Color3.fromRGB(148, 163, 184)
	infoLabel.Font = Enum.Font.Gotham
	infoLabel.TextSize = 8
	infoLabel.TextWrapped = true
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.Parent = pageSaveLoad

	--------------------------------------------------------------------
	-- TAB 4: FIX BUG
	--------------------------------------------------------------------
	btnAntiFall = createActionButton(pageFixBug, "ANTI JATUH OBSTACLE: [ON]", Color3.fromRGB(16, 185, 129), 6, 4, 252, 24)
	createFloatToggleBtn(pageFixBug, 6, 260, function(state)
		local entry = createFloatingBox("antifall", isAntiFallActive and "ANTI FALL\n[ON]" or "ANTI FALL\n[OFF]", Color3.fromRGB(16, 185, 129), actionToggleAntiFall)
		entry.box.Visible = state
		setFloatingActiveVisual("antifall", isAntiFallActive, "ANTI FALL\n[ON]", "ANTI FALL\n[OFF]", Color3.fromRGB(16, 185, 129))
	end)

	btnFixRun     = createActionButton(pageFixBug, "FIX RUN: [OFF]", Color3.fromRGB(51, 65, 85), 34, 4, 147, 24)
	btnCutReplace = createActionButton(pageFixBug, "POTONG / GANTI RUTE", Color3.fromRGB(234, 88, 12), 34, 157, 147, 24)
	btnFixLagFrame= createActionButton(pageFixBug, "FIX LAG & FIX FRAME", Color3.fromRGB(16, 185, 129), 62, 4, 147, 24)
	btnFpsBoost   = createActionButton(pageFixBug, "STABILIZER FPS BOOSTER", Color3.fromRGB(14, 165, 233), 62, 157, 147, 24)
	btnCleanWmBg  = createActionButton(pageFixBug, "HAPUS WATERMARK & BG", Color3.fromRGB(124, 58, 237), 90, 4, 147, 24)
	btnResetTotal = createActionButton(pageFixBug, "RESET TOTAL", Color3.fromRGB(220, 38, 38), 90, 157, 147, 24)

	local fixBugDesc = Instance.new("TextLabel")
	fixBugDesc.Size = UDim2.new(0, 300, 0, 88)
	fixBugDesc.Position = UDim2.new(0, 4, 0, 120)
	fixBugDesc.BackgroundTransparency = 1
	fixBugDesc.Text = "• ANTI JATUH OBSTACLE: Toleransi loncatan jauh diperluas (~10m+ / ~36 stud) & dasar respawn, pulih ke obstacle sebelumnya.\n• FIX RUN: Gerak lurus aman ke arah kamera.\n• FIX LAG / FPS BOOSTER / HAPUS WM & BG: Optimasi performa & layar."
	fixBugDesc.TextColor3 = Color3.fromRGB(148, 163, 184)
	fixBugDesc.Font = Enum.Font.Gotham
	fixBugDesc.TextSize = 8
	fixBugDesc.TextWrapped = true
	fixBugDesc.TextXAlignment = Enum.TextXAlignment.Left
	fixBugDesc.Parent = pageFixBug

	--------------------------------------------------------------------
	-- TAB 5: TELEPORT
	--------------------------------------------------------------------
	local btnTpStart   = createActionButton(pageTeleport, "TELEPORT KE AWAL RUTE", Color3.fromRGB(14, 165, 233), 6, 4, 147, 24)
	local btnTpEnd     = createActionButton(pageTeleport, "TELEPORT KE TITIK AKHIR", Color3.fromRGB(16, 185, 129), 6, 157, 147, 24)
	local btnTpTarget  = createActionButton(pageTeleport, "TP LANGSUNG KE TARGET", Color3.fromRGB(139, 92, 246), 34, 4, 216, 24)
	local btnRefPlr    = createActionButton(pageTeleport, "REFRESH", Color3.fromRGB(51, 65, 85), 34, 224, 80, 24)

	local playerListFrame = Instance.new("ScrollingFrame")
	playerListFrame.Size = UDim2.new(0, 300, 0, 106)
	playerListFrame.Position = UDim2.new(0, 4, 0, 62)
	playerListFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 35)
	playerListFrame.BorderSizePixel = 0
	playerListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	playerListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	playerListFrame.ScrollBarThickness = 4
	playerListFrame.ScrollingDirection = Enum.ScrollingDirection.Y
	playerListFrame.Parent = pageTeleport
	Instance.new("UICorner", playerListFrame).CornerRadius = UDim.new(0, 5)

	local playerListLayout = Instance.new("UIListLayout")
	playerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	playerListLayout.Padding = UDim.new(0, 3)
	playerListLayout.Parent = playerListFrame

	tpStatusLbl = Instance.new("TextLabel")
	tpStatusLbl.Size = UDim2.new(0, 300, 0, 34)
	tpStatusLbl.Position = UDim2.new(0, 4, 0, 172)
	tpStatusLbl.BackgroundTransparency = 1
	tpStatusLbl.Text = "Target TP: Belum dipilih"
	tpStatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	tpStatusLbl.Font = Enum.Font.Gotham
	tpStatusLbl.TextSize = 8
	tpStatusLbl.TextWrapped = true
	tpStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	tpStatusLbl.Parent = pageTeleport

	local playerRowButtons = {}
	local function refreshServerPlayerList()
		for _, child in ipairs(playerListFrame:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		playerRowButtons = {}

		local others = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				table.insert(others, plr)
			end
		end

		if selectedTargetPlayer and not table.find(others, selectedTargetPlayer) then
			selectedTargetPlayer = nil
		end

		if #others == 0 then
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.Size = UDim2.new(1, 0, 0, 22)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Text = "Tidak ada player lain di server."
			emptyLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
			emptyLbl.Font = Enum.Font.Gotham
			emptyLbl.TextSize = 8
			emptyLbl.Parent = playerListFrame
			tpStatusLbl.Text = "Target TP: Tidak ada player lain"
			return
		end

		for _, plr in ipairs(others) do
			local isSel = (plr == selectedTargetPlayer)
			local pBtn = Instance.new("TextButton")
			pBtn.Size = UDim2.new(1, -6, 0, 22)
			pBtn.BackgroundColor3 = isSel and Color3.fromRGB(14, 165, 233) or Color3.fromRGB(30, 36, 48)
			pBtn.Text = (isSel and "[TARGET] " or "Pilih: ") .. plr.DisplayName .. " (@" .. plr.Name .. ")"
			pBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			pBtn.Font = Enum.Font.GothamBold
			pBtn.TextSize = 8
			pBtn.TextXAlignment = Enum.TextXAlignment.Left
			pBtn.BorderSizePixel = 0
			pBtn.Parent = playerListFrame
			Instance.new("UICorner", pBtn).CornerRadius = UDim.new(0, 4)
			attachClickSoundToButton(pBtn)
			table.insert(playerRowButtons, { plr = plr, btn = pBtn })

			pBtn.MouseButton1Click:Connect(function()
				selectedTargetPlayer = plr
				tpStatusLbl.Text = "Target TP dipilih: @" .. plr.Name .. " (" .. plr.DisplayName .. ")"
				tpStatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
				refreshServerPlayerList()
			end)
		end
	end

	--------------------------------------------------------------------
	-- TAB 6: ANIMASI (ADIDAS AURA & OLDSCHOOL MULTI-ID + REMOTE BRIDGE)
	--------------------------------------------------------------------
	btnAnimAdidas = createActionButton(
		pageAnimasi,
		"ADIDAS AURA (ID: 123973978164540)",
		Color3.fromRGB(14, 165, 233),
		6,
		4,
		300,
		28
	)

	btnAnimOldschool = createActionButton(
		pageAnimasi,
		"OLDSCHOOL (5319917561 • 5319914476 • 5319909330)",
		Color3.fromRGB(139, 92, 246),
		40,
		4,
		300,
		28
	)

	btnAnimStop = createActionButton(
		pageAnimasi,
		"HENTIKAN ANIMASI KARAKTER",
		Color3.fromRGB(220, 38, 38),
		74,
		4,
		300,
		26
	)

	animStatusLbl = Instance.new("TextLabel")
	animStatusLbl.Size = UDim2.new(0, 300, 0, 74)
	animStatusLbl.Position = UDim2.new(0, 4, 0, 108)
	animStatusLbl.BackgroundTransparency = 1
	animStatusLbl.Text = "Status Animasi: Siap (cari ID + hubungkan RemoteEvent otomatis).\n• ADIDAS AURA: 123973978164540\n• OLDSCHOOL: 5319917561, 5319914476, 5319909330"
	animStatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	animStatusLbl.Font = Enum.Font.Gotham
	animStatusLbl.TextSize = 8
	animStatusLbl.TextWrapped = true
	animStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	animStatusLbl.Parent = pageAnimasi

	--------------------------------------------------------------------
	-- TAB 7: SET WARNA
	--------------------------------------------------------------------
	local btnRgbAllMenu = createActionButton(pageSetWarna, "NEON RGB SELURUH MENU: [OFF]", Color3.fromRGB(30, 41, 59), 6, 4, 300, 26)

	local palette = {
		{ name = "HIJAU NEON", col = Color3.fromRGB(0, 255, 127) },
		{ name = "CYAN BIRU", col = Color3.fromRGB(56, 189, 248) },
		{ name = "UNGU NEON", col = Color3.fromRGB(168, 85, 247) },
		{ name = "PINK / MERAH", col = Color3.fromRGB(244, 63, 94) },
		{ name = "KUNING EMAS", col = Color3.fromRGB(250, 204, 21) },
		{ name = "PUTIH BERSIH", col = Color3.fromRGB(248, 250, 252) },
	}

	local function applyStaticMenuTheme(col)
		routeColor = col
		neonStroke.Color = col
		mainFrame.BackgroundColor3 = Color3.fromRGB(
			math.clamp(math.floor(col.R * 255 * 0.14), 12, 34),
			math.clamp(math.floor(col.G * 255 * 0.14), 12, 34),
			math.clamp(math.floor(col.B * 255 * 0.18), 16, 40)
		)
		topBar.BackgroundColor3 = Color3.fromRGB(
			math.clamp(math.floor(col.R * 255 * 0.22), 18, 52),
			math.clamp(math.floor(col.G * 255 * 0.22), 18, 52),
			math.clamp(math.floor(col.B * 255 * 0.28), 24, 60)
		)
		rightSidebar.BackgroundColor3 = Color3.fromRGB(
			math.clamp(math.floor(col.R * 255 * 0.18), 16, 44),
			math.clamp(math.floor(col.G * 255 * 0.18), 16, 44),
			math.clamp(math.floor(col.B * 255 * 0.24), 20, 52)
		)
		for _, entry in pairs(floatingRegistry) do
			if entry.stroke then entry.stroke.Color = col end
			if entry.box then
				entry.box.BackgroundColor3 = Color3.fromRGB(
					math.clamp(math.floor(col.R * 255 * 0.2), 15, 48),
					math.clamp(math.floor(col.G * 255 * 0.2), 15, 48),
					math.clamp(math.floor(col.B * 255 * 0.25), 18, 56)
				)
			end
		end
		refreshTabVisuals()
		if #recordedData >= 2 then
			runRouteAndSpeedAnalysis(recordedData)
		end
	end

	btnRgbAllMenu.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		isFullMenuRgbActive = not isFullMenuRgbActive
		btnRgbAllMenu.Text = isFullMenuRgbActive and "NEON RGB SELURUH MENU: [ON]" or "NEON RGB SELURUH MENU: [OFF]"
		btnRgbAllMenu.BackgroundColor3 = isFullMenuRgbActive and Color3.fromRGB(16, 185, 129) or Color3.fromRGB(30, 41, 59)
		if not isFullMenuRgbActive then
			applyStaticMenuTheme(routeColor)
		end
	end)

	for idx, item in ipairs(palette) do
		local colIdx = (idx - 1) % 2
		local rowIdx = math.floor((idx - 1) / 2)
		local pBtn = createActionButton(
			pageSetWarna,
			item.name,
			item.col,
			38 + rowIdx * 30,
			4 + colIdx * 154,
			146,
			24
		)
		pBtn.TextColor3 = Color3.fromRGB(15, 23, 42)
		pBtn.MouseButton1Click:Connect(function()
			if enforceTrialOrKick() then return end
			isFullMenuRgbActive = false
			btnRgbAllMenu.Text = "NEON RGB SELURUH MENU: [OFF]"
			btnRgbAllMenu.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
			applyStaticMenuTheme(item.col)
		end)
	end

	local btnSpeedMode = createActionButton(pageSetWarna, "MODE WARNA: SPEED GRADIENT [ON]", Color3.fromRGB(30, 41, 59), 130, 4, 300, 26)
	btnSpeedMode.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		useSpeedGradient = not useSpeedGradient
		btnSpeedMode.Text = useSpeedGradient and "MODE WARNA: SPEED GRADIENT [ON]" or "MODE WARNA: WARNA TUNGGAL [ON]"
		if #recordedData >= 2 then
			runRouteAndSpeedAnalysis(recordedData)
		end
	end)

	--------------------------------------------------------------------
	-- LOGIKA SLOT, JSON, MAP & REPLAY
	--------------------------------------------------------------------
	local function safeState(val)
		if type(val) == "number" then
			local ok, enumVal = pcall(function() return Enum.HumanoidStateType:FromValue(val) end)
			if ok and enumVal then return enumVal end
		end
		return Enum.HumanoidStateType.Running
	end

	local function loadDecodedSlotsIntoSession(decoded, statusText)
		if type(decoded) ~= "table" then return false end
		recordingSlots = {}
		safeObstacleStack = {}
		lastSafeObstacleFrameIdx = nil
		lastSafeObstacleCFrame = nil
		clearVisualRoute()

		local normalizedList = decoded
		if decoded[1] and type(decoded[1]) == "table" and decoded[1].Position then
			normalizedList = { decoded }
		end

		for _, sData in ipairs(normalizedList) do
			if type(sData) == "table" then
				local newSlot = {}
				for _, item in ipairs(sData) do
					if type(item) == "table" and item.Position and #item.Position >= 3 then
						local pos = Vector3.new(item.Position[1], item.Position[2], item.Position[3])
						local vel = (type(item.RawVelocity) == "table" and #item.RawVelocity >= 3)
							and Vector3.new(item.RawVelocity[1], item.RawVelocity[2], item.RawVelocity[3])
							or Vector3.zero
						local cf = (type(item.CFrame) == "table" and #item.CFrame >= 12)
							and CFrame.new(unpack(item.CFrame))
							or CFrame.new(pos)
						table.insert(newSlot, {
							CFrame = cf,
							Position = pos,
							RawVelocity = vel,
							CurrentState = safeState(item.CurrentState),
							IsObstacle = item.IsObstacle and true or false,
							ObstaclePos = item.ObstaclePos,
							Animations = type(item.Animations) == "table" and item.Animations or {},
						})
					end
				end
				if #newSlot > 0 then
					table.insert(recordingSlots, newSlot)
				end
			end
		end

		if #recordingSlots == 0 then
			return false
		end

		activeSlotIndex = 1
		recordedData = recordingSlots[1] or {}
		if #recordedData > 0 then
			runRouteAndSpeedAnalysis(recordedData)
		end
		updateSlotUI()
		if infoLabel and statusText then
			infoLabel.Text = statusText
			infoLabel.TextColor3 = Color3.fromRGB(52, 211, 153)
		end
		return true
	end

	local function parseJSONString(rawStr, dispName)
		local cleaned = tostring(rawStr or ""):gsub("^\239\187\191", "")
		local okDec, decoded = pcall(function()
			return HttpService:JSONDecode(cleaned)
		end)
		if okDec and loadDecodedSlotsIntoSession(decoded, "Loaded: [" .. tostring(dispName) .. "] (" .. #recordedData .. " Frame)") then
			return true
		end
		return false
	end

	local function encodeSpaces(str)
		return (str:gsub(" ", "%%20"))
	end

	local function formatLabelFromFile(fileName)
		local base = fileName:gsub("%.json$", ""):gsub("[._-]+", " "):gsub("^%s*(.-)%s*$", "%1")
		local formatted = base:gsub("(%a)([%w']*)", function(f, r)
			return string.upper(f) .. string.lower(r)
		end)
		return (formatted ~= "" and formatted) or fileName
	end

	local function httpGetSafe(url)
		local ok, res = pcall(function()
			return game:HttpGet(url, true)
		end)
		if ok and type(res) == "string" and #res > 0 then
			return true, res
		end
		local ok2, res2 = pcall(function()
			return game:HttpGet(url)
		end)
		if ok2 and type(res2) == "string" and #res2 > 0 then
			return true, res2
		end
		return false, tostring(res2 or res or "HttpGet gagal")
	end

	local function fetchReleaseAssetList()
		local cacheBustUrl = indexRawUrl .. "?t=" .. tostring(os.time())
		local ok, rawIndex = httpGetSafe(cacheBustUrl)
		if not ok then
			ok, rawIndex = httpGetSafe(indexRawUrl)
		end

		if not ok then
			local fallbackCopy = {}
			for _, item in ipairs(fallbackMaps) do
				table.insert(fallbackCopy, {
					label = item.label,
					file = item.file,
					url = releaseBaseUrl .. encodeSpaces(item.file),
				})
			end
			return fallbackCopy, false, "Fallback list"
		end

		rawIndex = rawIndex:gsub("^\239\187\191", "")
		local decOk, decoded = pcall(function()
			return HttpService:JSONDecode(rawIndex)
		end)

		if not decOk or type(decoded) ~= "table" then
			local fallbackCopy = {}
			for _, item in ipairs(fallbackMaps) do
				table.insert(fallbackCopy, {
					label = item.label,
					file = item.file,
					url = releaseBaseUrl .. encodeSpaces(item.file),
				})
			end
			return fallbackCopy, false, "JSON invalid"
		end

		local found = {}
		local seen = {}
		for _, entry in ipairs(decoded) do
			local fileName = type(entry) == "table" and entry.file or entry
			if type(fileName) == "string" then
				fileName = fileName:match("^%s*(.-)%s*$")
				if fileName ~= "" and not fileName:match("%.json$") then
					fileName = fileName .. ".json"
				end
				if fileName ~= "" and not seen[fileName] then
					seen[fileName] = true
					local label = (type(entry) == "table" and type(entry.label) == "string" and entry.label ~= "")
						and entry.label
						or formatLabelFromFile(fileName)
					table.insert(found, {
						label = label,
						file = fileName,
						url = releaseBaseUrl .. encodeSpaces(fileName),
					})
				end
			end
		end

		table.sort(found, function(a, b)
			return string.lower(a.label) < string.lower(b.label)
		end)

		return found, (#found > 0), "OK"
	end

	local function fetchReleaseJson(mapInfo)
		local key = mapInfo.file
		if rawJsonCache[key] then
			return true, rawJsonCache[key]
		end
		local url = mapInfo.url or (releaseBaseUrl .. encodeSpaces(key))
		local ok, body = httpGetSafe(url)
		if not ok then
			return false, "Gagal ambil JSON: " .. tostring(body)
		end
		body = body:gsub("^\239\187\191", "")
		rawJsonCache[key] = body
		return true, body
	end

	local function loadFileByPath(filePath, dispName)
		if enforceTrialOrKick() then return end
		if not (isfile and readfile and isfile(filePath)) then
			if infoLabel then
				infoLabel.Text = "File tidak ditemukan!"
				infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return
		end
		local okRead, content = pcall(readfile, filePath)
		if not okRead or type(content) ~= "string" then
			if infoLabel then
				infoLabel.Text = "Gagal membaca file!"
				infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return
		end
		if parseJSONString(content, dispName) then
			fileNameBox.Text = tostring(dispName)
		end
	end

	local function renderMapButtons(mapList)
		fileEntries = {}
		noMatchLbl.Visible = false
		for _, child in ipairs(fileListFrame:GetChildren()) do
			if child:IsA("TextButton") or (child:IsA("TextLabel") and child ~= noMatchLbl) then
				child:Destroy()
			end
		end

		for _, mapInfo in ipairs(mapList) do
			local disp = mapInfo.label
			local fb = Instance.new("TextButton")
			fb.Size = UDim2.new(1, -6, 0, 22)
			fb.BackgroundColor3 = Color3.fromRGB(30, 36, 48)
			fb.Text = "JSON: " .. disp
			fb.TextColor3 = Color3.fromRGB(226, 232, 240)
			fb.Font = Enum.Font.Gotham
			fb.TextSize = 8
			fb.TextXAlignment = Enum.TextXAlignment.Left
			fb.BorderSizePixel = 0
			fb.Parent = fileListFrame
			Instance.new("UICorner", fb).CornerRadius = UDim.new(0, 4)
			attachClickSoundToButton(fb)
			table.insert(fileEntries, { name = disp, button = fb })

			fb.MouseButton1Click:Connect(function()
				if enforceTrialOrKick() or isFetchingMap then return end
				isFetchingMap = true
				if infoLabel then
					infoLabel.Text = "Mengunduh [" .. disp .. "]..."
					infoLabel.TextColor3 = Color3.fromRGB(56, 189, 248)
				end
				task.spawn(function()
					local ok, contentOrErr = fetchReleaseJson(mapInfo)
					if ok then
						task.wait()
						if parseJSONString(contentOrErr, disp) then
							fileNameBox.Text = tostring(disp)
						end
					elseif infoLabel then
						infoLabel.Text = tostring(contentOrErr)
						infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
					end
					isFetchingMap = false
				end)
			end)
		end

		if listfiles and isfolder and isfolder(FOLDER_NAME) then
			local files = listfiles(FOLDER_NAME)
			for _, path in ipairs(files) do
				local fileName = path:match("[^/\\]+$") or path
				if fileName:match("%.json$") then
					local disp = fileName:sub(1, -6)
					local fb = Instance.new("TextButton")
					fb.Size = UDim2.new(1, -6, 0, 22)
					fb.BackgroundColor3 = Color3.fromRGB(24, 42, 38)
					fb.Text = "LOKAL: " .. disp
					fb.TextColor3 = Color3.fromRGB(167, 243, 208)
					fb.Font = Enum.Font.Gotham
					fb.TextSize = 8
					fb.TextXAlignment = Enum.TextXAlignment.Left
					fb.BorderSizePixel = 0
					fb.Parent = fileListFrame
					Instance.new("UICorner", fb).CornerRadius = UDim.new(0, 4)
					attachClickSoundToButton(fb)
					table.insert(fileEntries, { name = disp, button = fb })

					fb.MouseButton1Click:Connect(function()
						loadFileByPath(path, disp)
					end)
				end
			end
		end

		fileListFrame.CanvasPosition = Vector2.zero
		applySearchFilter()
	end

	local function refreshFileListUI(showFeedback)
		if isRefreshingList then return end
		isRefreshingList = true
		if showFeedback and infoLabel then
			infoLabel.Text = "Memuat daftar map JSON..."
			infoLabel.TextColor3 = Color3.fromRGB(56, 189, 248)
		end
		task.spawn(function()
			local maps, fromIndex, detail = fetchReleaseAssetList()
			renderMapButtons(maps)
			if infoLabel then
				infoLabel.Text = fromIndex and (tostring(#maps) .. " map JSON siap.") or ("Fallback (" .. tostring(#maps) .. ") - " .. tostring(detail))
				infoLabel.TextColor3 = fromIndex and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(250, 204, 21)
			end
			isRefreshingList = false
		end)
	end

	local function setupCharacter(newChar)
		character = newChar
		rootPart = character:WaitForChild("HumanoidRootPart")
		humanoid = character:WaitForChild("Humanoid")
		replayAnimTracks = {}
		clearCustomCharacterAnimations()
		canDoubleJump = true
		jumpCountInAir = 0

		if activeCustomAnimMode and #activeCustomAnimIds > 0 then
			local modeSnapshot = activeCustomAnimMode
			local idsSnapshot = activeCustomAnimIds
			task.defer(function()
				applyAnimationIdsToCharacter(idsSnapshot, modeSnapshot, modeSnapshot .. " diterapkan ulang ke karakter.")
			end)
		end

		if stateChangedConn then stateChangedConn:Disconnect() end
		stateChangedConn = humanoid.StateChanged:Connect(function(_, newState)
			if newState == Enum.HumanoidStateType.Landed or newState == Enum.HumanoidStateType.Running or newState == Enum.HumanoidStateType.RunningNoPhysics then
				canDoubleJump = true
				jumpCountInAir = 0
			elseif newState == Enum.HumanoidStateType.Jumping then
				canDoubleJump = true
			end
		end)

		humanoid.Died:Connect(function()
			isRecording = false
			isPlaying = false
			isPaused = false
			isRollingBack = false
			isPatching = false
			isFixRunActive = false
			canDoubleJump = false
			stopReplayAnimations()
			if btnRecord then btnRecord.Text = "RECORD GERAKAN" end
			if btnPause then btnPause.Text = "PAUSE / RESUME" end
			if btnFixRun then
				btnFixRun.Text = "FIX RUN: [OFF]"
				btnFixRun.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
			end
		end)
	end

	setupCharacter(character)
	player.CharacterAdded:Connect(setupCharacter)

	recordLoopConn = RunService.Heartbeat:Connect(function()
		if trialExpired or not isRecording or not rootPart or not humanoid or isRollingBack then return end

		local currentVelocity = rootPart.AssemblyLinearVelocity
		local speed = Vector3.new(currentVelocity.X, 0, currentVelocity.Z).Magnitude
		local currentState = humanoid:GetState()
		local currentPos = rootPart.Position

		local lastFrame = recordedData[#recordedData]
		local distFromLast = lastFrame and (currentPos - lastFrame.Position).Magnitude or math.huge
		local isObstacle, obstaclePos = detectObstacleAtFrame(currentPos, currentVelocity, lastFrame)

		if isObstacle then
			recordSafeObstacleCheckpoint(#recordedData + 1, rootPart.CFrame, currentPos)
		end

		if isObstacle or
			(speed > MOVEMENT_THRESHOLD and distFromLast >= MIN_RECORD_DISTANCE) or
			currentState == Enum.HumanoidStateType.Jumping or
			currentState == Enum.HumanoidStateType.Freefall or
			(lastFrame and lastFrame.CurrentState ~= currentState) then

			local animSnap = captureCharacterAnimations()
			table.insert(recordedData, {
				CFrame = rootPart.CFrame,
				Position = currentPos,
				RawVelocity = currentVelocity,
				CurrentState = currentState,
				IsObstacle = isObstacle,
				ObstaclePos = obstaclePos,
				Animations = animSnap,
				VisualPart = nil
			})

			if #recordedData >= 2 then
				local prevF = recordedData[#recordedData - 1]
				local currF = recordedData[#recordedData]
				local segObs = (prevF.IsObstacle or currF.IsObstacle) and true or false
				prevF.VisualPart = drawRouteSegment(prevF.Position, currF.Position, speed, segObs)
			end

			updateSlotUI()
		end
	end)

	--------------------------------------------------------------------
	-- KONEKSI TOMBOL MENU (TUTUP/CLOSE TETAP MENJAGA KEY TERSIMPAN)
	--------------------------------------------------------------------
	btnHide.MouseButton1Click:Connect(function()
		mainFrame.Visible = false
		restoreBtn.Visible = true
	end)

	restoreBtn.MouseButton1Click:Connect(function()
		mainFrame.Visible = true
		restoreBtn.Visible = false
	end)

	btnClose.MouseButton1Click:Connect(function()
		isRecording = false
		isPlaying = false
		isFixRunActive = false
		isDoubleJumpActive = false
		isAntiFallActive = false
		clearCustomCharacterAnimations()
		stopReplayAnimations()
		clearVisualRoute()
		if activeKey and activeExpiresAt and getRemainingSeconds() > 0 then
			saveActiveSessionKey(activeKey, activeExpiresAt, activeBoundUid or player.UserId)
		end
		if humanoid then humanoid.WalkSpeed = 16 end
		if recordLoopConn then recordLoopConn:Disconnect() end
		if heartbeatConn then heartbeatConn:Disconnect() end
		if renderConn then renderConn:Disconnect() end
		if jumpRequestConn then jumpRequestConn:Disconnect() end
		if stateChangedConn then stateChangedConn:Disconnect() end
		screenGui:Destroy()
	end)

	btnRecord.MouseButton1Click:Connect(actionToggleRecord)
	btnReplay.MouseButton1Click:Connect(actionToggleReplay)
	btnPause.MouseButton1Click:Connect(actionTogglePause)
	btnStepback.MouseButton1Click:Connect(actionStepback)
	btnMirage.MouseButton1Click:Connect(actionToggleMirage)
	btnNextSlot.MouseButton1Click:Connect(actionNextSlot)

	btnAddSlot.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying then return end
		table.insert(recordingSlots, {})
		activeSlotIndex = #recordingSlots
		recordedData = recordingSlots[activeSlotIndex]
		clearVisualRoute()
		updateSlotUI()
	end)

	btnDelSlot.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or #recordingSlots == 0 then return end
		table.remove(recordingSlots, activeSlotIndex)
		if #recordingSlots == 0 then
			table.insert(recordingSlots, {})
		end
		if activeSlotIndex > #recordingSlots then
			activeSlotIndex = math.max(1, #recordingSlots)
		end
		recordedData = recordingSlots[activeSlotIndex] or {}
		clearVisualRoute()
		if #recordedData > 0 then runRouteAndSpeedAnalysis(recordedData) end
		updateSlotUI()
	end)

	aerialBoostInputBox.FocusLost:Connect(function()
		local val = tonumber(aerialBoostInputBox.Text)
		if val and val > 0 then
			targetDurationMinutes = nil
			AERIAL_BOOST_SPEED = val
			aerialBoostInputBox.Text = tostring(val)
			setFloatingActiveVisual("speed", val > 1.0, "SPD\n" .. tostring(AERIAL_BOOST_SPEED) .. "x", "SPD\n1.0x", Color3.fromRGB(52, 211, 153))
		else
			aerialBoostInputBox.Text = tostring(AERIAL_BOOST_SPEED)
		end
	end)

	btnApplyMinutes.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		local mins = tonumber(targetMinutesBox.Text)
		if not mins or mins <= 0 then
			configInfoLbl.Text = "Masukkan angka target menit > 0 (contoh: 5 atau 2.5)."
			configInfoLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
			return
		end
		if #recordedData < 2 then
			configInfoLbl.Text = "Muat atau rekam rute minimal 2 frame dulu."
			configInfoLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
			return
		end
		targetDurationMinutes = mins
		local stepRate, totalDist, estSec = computeReplayStepFromTargetMinutes(recordedData, mins)
		AERIAL_BOOST_SPEED = stepRate
		aerialBoostInputBox.Text = string.format("%.2f", stepRate)
		configInfoLbl.Text = string.format(
			"Target: %.1f mnt | Jarak: %.0f stud | Est: %.1f dtk (Step %.2fx)",
			mins, totalDist, estSec, stepRate
		)
		configInfoLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
		setFloatingActiveVisual("speed", true, string.format("SPD\n%.2fx", stepRate), "SPD\n1.0x", Color3.fromRGB(52, 211, 153))
	end)

	btnClearMinutes.MouseButton1Click:Connect(function()
		targetDurationMinutes = nil
		targetMinutesBox.Text = ""
		AERIAL_BOOST_SPEED = 1.15
		aerialBoostInputBox.Text = "1.15"
		configInfoLbl.Text = "Target menit direset ke speed normal (1.15)."
		configInfoLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	end)

	btnDoubleJump.MouseButton1Click:Connect(actionToggleDoubleJump)

	btnDeviceSwitch.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		spoofedDeviceMode = (spoofedDeviceMode == "MOBILE") and "PC" or "MOBILE"
		btnDeviceSwitch.Text = "PERANGKAT: [" .. spoofedDeviceMode .. "]"
		btnDeviceSwitch.BackgroundColor3 = (spoofedDeviceMode == "PC") and Color3.fromRGB(139, 92, 246) or Color3.fromRGB(16, 185, 129)
		syncDevicePlatformSignals()
		configInfoLbl.Text = "Mode perangkat diubah ke: " .. spoofedDeviceMode .. " | @" .. player.Name
		configInfoLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
	end)

	btnDeviceOverride.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		isMobilePcOverrideActive = not isMobilePcOverrideActive
		btnDeviceOverride.Text = isMobilePcOverrideActive and "TOUCH+KB OVERRIDE: [ON]" or "TOUCH+KB OVERRIDE: [OFF]"
		btnDeviceOverride.BackgroundColor3 = isMobilePcOverrideActive and Color3.fromRGB(14, 165, 233) or Color3.fromRGB(51, 65, 85)
		applyMobilePcTouchOverride()
	end)

	btnSmoothReplay.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		isSmoothReplayActive = not isSmoothReplayActive
		btnSmoothReplay.Text = isSmoothReplayActive and "SMOOTH REPLAY: [ON]" or "SMOOTH REPLAY: [OFF]"
		btnSmoothReplay.BackgroundColor3 = isSmoothReplayActive and Color3.fromRGB(16, 185, 129) or Color3.fromRGB(51, 65, 85)
	end)

	btnVisual.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		showRoute = not showRoute
		btnVisual.Text = showRoute and "VISUAL RUTE: [ON]" or "VISUAL RUTE: [OFF]"
		for _, part in ipairs(visualParts) do
			if part and part.Parent then
				part.Transparency = showRoute and 0.25 or 1
			end
		end
	end)

	btnLoop.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		isLoopActive = not isLoopActive
		btnLoop.Text = isLoopActive and "AUTO LOOP: [ON]" or "AUTO LOOP: [OFF]"
		btnLoop.BackgroundColor3 = isLoopActive and Color3.fromRGB(14, 165, 233) or Color3.fromRGB(51, 65, 85)
	end)

	btnCekInfo.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		local rem = getRemainingSeconds()
		local uid = activeBoundUid or player.UserId
		configInfoLbl.Text = "Sisa: " .. formatHMS(rem)
			.. " | Exp: " .. formatWIB(activeExpiresAt)
			.. "\nAkun: @" .. player.Name .. " | UID: " .. tostring(uid) .. " | " .. spoofedDeviceMode
	end)

	btnSaveFile.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if #recordingSlots == 0 then return end
		local name = fileNameBox.Text ~= "" and fileNameBox.Text or ("MotionCore_" .. os.date("%H-%M-%S"))
		local encoded = serializeSlots(recordingSlots)
		if writefile then
			pcall(writefile, FOLDER_NAME .. "/" .. name .. ".json", encoded)
			refreshFileListUI(false)
			if infoLabel then
				infoLabel.Text = "Tersimpan: [" .. name .. ".json]"
				infoLabel.TextColor3 = Color3.fromRGB(52, 211, 153)
			end
		end
	end)

	btnLoadFile.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		local name = fileNameBox.Text
		if name == "" then return end
		loadFileByPath(FOLDER_NAME .. "/" .. name .. ".json", name)
	end)

	btnRefresh.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		refreshFileListUI(true)
	end)

	btnShare.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if #recordingSlots == 0 then return end
		local encoded = serializeSlots(recordingSlots)
		if setclipboard then
			pcall(setclipboard, encoded)
			if infoLabel then
				infoLabel.Text = "Share code disalin ke clipboard!"
				infoLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
			end
		end
	end)

	btnImport.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		local encoded = fileNameBox.Text
		local success, decoded = pcall(function() return HttpService:JSONDecode(encoded) end)
		if success and loadDecodedSlotsIntoSession(decoded, "Import kode berhasil!") then
			-- OK
		elseif infoLabel then
			infoLabel.Text = "Kode share JSON tidak valid!"
			infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
		end
	end)

	btnAntiFall.MouseButton1Click:Connect(actionToggleAntiFall)

	btnFixRun.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		isFixRunActive = not isFixRunActive
		btnFixRun.Text = isFixRunActive and "FIX RUN: [ON]" or "FIX RUN: [OFF]"
		btnFixRun.BackgroundColor3 = isFixRunActive and Color3.fromRGB(16, 185, 129) or Color3.fromRGB(51, 65, 85)
		if humanoid then
			humanoid.WalkSpeed = isFixRunActive and 22 or 16
		end
	end)

	btnCutReplace.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or isRollingBack or #recordedData == 0 then return end

		local cutIdx = findNearestFrameIndex(recordedData)
		local prefixFrames = {}
		for i = 1, cutIdx do
			table.insert(prefixFrames, recordedData[i])
		end

		patchStartIndex = cutIdx + 1
		patcholdData = prefixFrames
		isPatching = true
		recordedData = {}
		isRecording = true
		btnRecord.Text = "● STOP REKAMAN"
		if infoLabel then
			infoLabel.Text = "Rute dipotong di frame #" .. tostring(cutIdx) .. ". Rekam rute pengganti lalu klik STOP."
			infoLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
		end
	end)

	btnFixLagFrame.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		applyFixLagAndFpsBooster()
		btnFixLagFrame.Text = "FIX LAG & FRAME: [DONE]"
		btnFixLagFrame.BackgroundColor3 = Color3.fromRGB(5, 150, 105)
	end)

	btnFpsBoost.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		applyFixLagAndFpsBooster()
		btnFpsBoost.Text = "FPS BOOSTER: [ACTIVE]"
		btnFpsBoost.BackgroundColor3 = Color3.fromRGB(2, 132, 199)
	end)

	btnCleanWmBg.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		cleanWatermarksAndBg()
		btnCleanWmBg.Text = "WM & BG: [CLEANED]"
		btnCleanWmBg.BackgroundColor3 = Color3.fromRGB(109, 40, 217)
	end)

	btnResetTotal.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying then return end
		recordingSlots = { {} }
		safeObstacleStack = {}
		lastSafeObstacleFrameIdx = nil
		lastSafeObstacleCFrame = nil
		activeSlotIndex = 1
		recordedData = recordingSlots[1]
		clearVisualRoute()
		updateSlotUI()
		if infoLabel then
			infoLabel.Text = "Reset total selesai."
			infoLabel.TextColor3 = Color3.fromRGB(148, 163, 184)
		end
	end)

	btnTpStart.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if #recordedData == 0 or not rootPart then return end
		pcall(function()
			rootPart.CFrame = recordedData[1].CFrame + Vector3.new(0, 2, 0)
		end)
		tpStatusLbl.Text = "Teleport ke AWAL rute berhasil."
	end)

	btnTpEnd.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if #recordedData == 0 or not rootPart then return end
		pcall(function()
			rootPart.CFrame = recordedData[#recordedData].CFrame + Vector3.new(0, 2, 0)
		end)
		tpStatusLbl.Text = "Teleport ke TITIK AKHIR rute berhasil."
	end)

	btnRefPlr.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		refreshServerPlayerList()
	end)

	btnTpTarget.MouseButton1Click:Connect(teleportToTargetPlayerDirect)

	btnAnimAdidas.MouseButton1Click:Connect(function()
		applyAnimationIdsToCharacter(
			{ "123973978164540" },
			"ADIDAS_AURA",
			nil
		)
	end)

	btnAnimOldschool.MouseButton1Click:Connect(function()
		applyAnimationIdsToCharacter(
			{ "5319917561", "5319914476", "5319909330" },
			"OLDSCHOOL",
			nil
		)
	end)

	btnAnimStop.MouseButton1Click:Connect(stopCustomCharacterAnimations)

	Players.PlayerAdded:Connect(refreshServerPlayerList)
	Players.PlayerRemoving:Connect(function(leftPlr)
		if leftPlr == selectedTargetPlayer then
			selectedTargetPlayer = nil
		end
		refreshServerPlayerList()
	end)

	attachClickSoundRecursive(screenGui)
	screenGui.DescendantAdded:Connect(function(desc)
		if desc:IsA("TextButton") or desc:IsA("ImageButton") then
			attachClickSoundToButton(desc)
		end
	end)

	local countdownAcc = 0
	local rgbAcc = 0
	local overrideAcc = 0
	local antiFallAcc = 0
	heartbeatConn = RunService.Heartbeat:Connect(function(dt)
		local stepDt = dt or 0
		countdownAcc = countdownAcc + stepDt
		if countdownAcc >= 1 then
			countdownAcc = 0
			if enforceTrialOrKick() then return end
		end

		if isAntiFallActive and not isRecoveringFall and rootPart and humanoid and humanoid.Health > 0 then
			antiFallAcc = antiFallAcc + stepDt
			if antiFallAcc >= 0.1 then
				antiFallAcc = 0
				if isCharacterGroundedOnObstacle() then
					local idxHint = isPlaying and currentReplayIndex or #recordedData
					recordSafeObstacleCheckpoint(idxHint, rootPart.CFrame, rootPart.Position)
				else
					local anchorPos = lastSafeObstacleCFrame and lastSafeObstacleCFrame.Position or nil
					local velY = rootPart.AssemblyLinearVelocity.Y
					local fallThresholdY = workspace.FallenPartsDestroyHeight and (workspace.FallenPartsDestroyHeight + 28) or -120
					local nearRespawnFloor = (rootPart.Position.Y <= fallThresholdY) and (velY < -20)
					local droppedFarBelowAnchor = anchorPos and (rootPart.Position.Y < anchorPos.Y - 36) and (velY < -22)
					local severeFreefallDrop = (velY < -92) and (#safeObstacleStack > 0 or lastSafeObstacleCFrame ~= nil)
					if nearRespawnFloor or droppedFarBelowAnchor or severeFreefallDrop then
						recoverToSafeObstacle()
					end
				end
			end
		end

		if isMobilePcOverrideActive then
			overrideAcc = overrideAcc + stepDt
			if overrideAcc >= 0.4 then
				overrideAcc = 0
				applyMobilePcTouchOverride()
			end
		end

		if isFullMenuRgbActive then
			rgbAcc = rgbAcc + stepDt
			if rgbAcc >= 0.05 then
				rgbAcc = 0
				local hue = (tick() % 5) / 5
				local rgbCol = Color3.fromHSV(hue, 0.85, 0.95)
				local darkTint = Color3.fromHSV(hue, 0.55, 0.18)
				local barTint = Color3.fromHSV(hue, 0.65, 0.26)
				routeColor = rgbCol
				neonStroke.Color = rgbCol
				mainFrame.BackgroundColor3 = darkTint
				topBar.BackgroundColor3 = barTint
				rightSidebar.BackgroundColor3 = barTint
				for _, entry in pairs(floatingRegistry) do
					if entry.stroke then entry.stroke.Color = rgbCol end
					if entry.box then entry.box.BackgroundColor3 = barTint end
				end
				refreshTabVisuals()
			end
		end
	end)

	renderConn = RunService.RenderStepped:Connect(function()
		if trialExpired then return end
		if isFixRunActive and humanoid and rootPart and humanoid.Health > 0 then
			local camera = workspace.CurrentCamera
			if camera then
				local lookVector = camera.CFrame.LookVector
				local flatDir = Vector3.new(lookVector.X, 0, lookVector.Z)
				if flatDir.Magnitude > 0.001 then
					humanoid:Move(flatDir.Unit, true)
				end
			end
		end
	end)

	syncDevicePlatformSignals()
	table.insert(recordingSlots, {})
	updateSlotUI()
	refreshServerPlayerList()
	refreshFileListUI(true)
end

showKeyInputGate(startMotionCoreV61)
