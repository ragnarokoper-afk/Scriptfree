-- [[ MOTION CORE HDRX - SEPARATED FREE & VIP + EXACT MATCH KEY VALIDATION + SEARCH + FIX RUN + ONLINE LIST.JSON & RELEASE LAZY LOAD ]] --
local _0xPlayers = game:GetService("Players")
local _0xRunService = game:GetService("RunService")
local _0xHttpService = game:GetService("HttpService")
local _0xReplicatedStorage = game:GetService("ReplicatedStorage")
local _0xVirtualInputManager = game:GetService("VirtualInputManager")
local _0xCoreGui = game:GetService("CoreGui")

local _0xPlayer = _0xPlayers.LocalPlayer
if not _0xPlayer then
	repeat task.wait() until _0xPlayers.LocalPlayer
	_0xPlayer = _0xPlayers.LocalPlayer
end

-- Pilih tier skrip ini: "FREE" untuk script FREE, atau "VIP" untuk script VIP
local SCRIPT_TIER = "FREE"
-- Penanda unik per repositori agar GUI & file bind tidak bentrok antar repo
local REPO_TAG = "RGN_RELEASE_1"

-- ======================================================================
-- KONFIGURASI ONLINE GITHUB (TANPA FOLDER LOKAL DELTA)
-- 1. LIST_JSON_URL mengambil array ["map.json", ...] dari GitHub (cabang utama).
-- 2. Saat nama map diklik, rute diunduh langsung dari RELEASE_DOWNLOAD_BASE .. namaFile.
-- ======================================================================
local LIST_JSON_URL = "https://raw.githubusercontent.com/ragnarokoper-afk/Scriptfree/refs/heads/utama/List.json"
local RELEASE_DOWNLOAD_BASE = "https://github.com/ragnarokoper-afk/Scriptfree/releases/download/Peta/"
local CONFIG_JSON_URL = "" -- Opsional: isi raw URL Config.json jika ingin cek "aktif" & "pesan_sambutan"

local ONE_DAY_SECONDS = 86400
local WIB_OFFSET_SECONDS = 7 * 3600
local _0xFolderName = "MotionCoreHDRX_" .. SCRIPT_TIER .. "_" .. REPO_TAG
local BIND_STORE_FILE = "MotionCoreHDRX_" .. SCRIPT_TIER .. "_" .. REPO_TAG .. "_KeyBind.json"

-- Harus sama persis dengan TIER_SECRETS di Key Generator
local TIER_SPECS = {
	FREE = {
		id = "FREE",
		prefix = "HDRX-F",
		tierCode = "F01",
		secret = "HDRX_SECRET_FREE_9921_X",
		headerTitle = "INPUT KEY FREE (EXACT MATCH)",
		placeholder = "Paste Key FREE persis dari generator...",
	},
	VIP = {
		id = "VIP",
		prefix = "HDRX-V",
		tierCode = "V09",
		secret = "HDRX_SECRET_VIP_7741_Z",
		headerTitle = "INPUT KEY VIP (EXACT MATCH)",
		placeholder = "Paste Key VIP persis dari generator...",
	},
}

local function _0xGetActiveTierSpec()
	local key = tostring(SCRIPT_TIER or "FREE"):upper()
	return TIER_SPECS[key] or TIER_SPECS.FREE
end

local function _0xGetGuiParent()
	if type(gethui) == "function" then
		local _0xOk, _0xHui = pcall(gethui)
		if _0xOk and typeof(_0xHui) == "Instance" then
			return _0xHui
		end
	end
	local _0xCgOk = pcall(function()
		local _ = _0xCoreGui:FindFirstChild("RobloxGui")
	end)
	if _0xCgOk then
		return _0xCoreGui
	end
	return _0xPlayer:WaitForChild("PlayerGui")
end

local function _0xToRawGitHubUrl(_0xUrl)
	if type(_0xUrl) ~= "string" then return "" end
	local _0xTrimmed = _0xUrl:match("^%s*(.-)%s*$") or ""
	if _0xTrimmed:find("github%.com") and _0xTrimmed:find("/blob/") then
		_0xTrimmed = _0xTrimmed:gsub("https://github%.com/", "https://raw.githubusercontent.com/"):gsub("/blob/", "/")
	end
	return _0xTrimmed
end

local function _0xHttpGetSafe(_0xUrl, _0xConvertBlobRaw)
	local _0xCleanUrl = (type(_0xUrl) == "string") and (_0xUrl:match("^%s*(.-)%s*$") or "") or ""
	if _0xConvertBlobRaw then
		_0xCleanUrl = _0xToRawGitHubUrl(_0xCleanUrl)
	end
	if _0xCleanUrl == "" then
		return false, "URL kosong."
	end

	local _0xOkGet, _0xResGet = pcall(function()
		return game:HttpGet(_0xCleanUrl)
	end)
	if _0xOkGet and type(_0xResGet) == "string" and #_0xResGet > 0 then
		return true, _0xResGet
	end

	local _0xReq = (syn and syn.request) or (http and http.request) or http_request or request
	if type(_0xReq) == "function" then
		local _0xOkReq, _0xResReq = pcall(_0xReq, {
			Url = _0xCleanUrl,
			Method = "GET",
		})
		if _0xOkReq and type(_0xResReq) == "table" and type(_0xResReq.Body) == "string" and #_0xResReq.Body > 0 then
			return true, _0xResReq.Body
		end
	end

	return false, "Gagal mengambil data dari GitHub."
end

------------------------------------------------------------------------
-- 0. WAKTU, EXACT KEY MATCH, AUTO-BIND UID, KEY HANGUS & KICK
------------------------------------------------------------------------
local function _0xParseHttpDateToEpoch(_0xDateHeader)
	if type(_0xDateHeader) ~= "string" then return nil end
	local _0xMonths = {
		Jan = 1, Feb = 2, Mar = 3, Apr = 4, May = 5, Jun = 6,
		Jul = 7, Aug = 8, Sep = 9, Oct = 10, Nov = 11, Dec = 12
	}
	local _0xDay, _0xMonStr, _0xYear, _0xHour, _0xMin, _0xSec =
		_0xDateHeader:match("^%a+,%s+(%d+)%s+(%a+)%s+(%d+)%s+(%d+):(%d+):(%d+)%s+GMT")
	local _0xMon = _0xMonths[_0xMonStr]
	if _0xDay and _0xMon and _0xYear and _0xHour and _0xMin and _0xSec then
		return os.time({
			year = tonumber(_0xYear),
			month = _0xMon,
			day = tonumber(_0xDay),
			hour = tonumber(_0xHour),
			min = tonumber(_0xMin),
			sec = tonumber(_0xSec),
		})
	end
	return nil
end

local function _0xGetTrustedUnixTime()
	local _0xReq = (syn and syn.request) or (http and http.request) or http_request or request
	if type(_0xReq) == "function" then
		local _0xOk, _0xRes = pcall(_0xReq, {
			Url = "https://www.google.com",
			Method = "HEAD",
		})
		if _0xOk and type(_0xRes) == "table" and type(_0xRes.Headers) == "table" then
			local _0xDateVal = _0xRes.Headers.Date or _0xRes.Headers.date
			local _0xParsed = _0xParseHttpDateToEpoch(_0xDateVal)
			if _0xParsed then
				return _0xParsed
			end
		end
	end

	local _0xWtOk, _0xWtRes = pcall(function()
		return _0xHttpService:JSONDecode(_0xHttpService:GetAsync("https://worldtimeapi.org/api/timezone/Etc/UTC"))
	end)
	if _0xWtOk and type(_0xWtRes) == "table" and type(_0xWtRes.unixtime) == "number" then
		return _0xWtRes.unixtime
	end

	return os.time()
end

local function _0xFormatHMS(_0xSec)
	local _0xClamped = math.max(0, math.floor(_0xSec or 0))
	local _0xH = math.floor(_0xClamped / 3600)
	local _0xM = math.floor((_0xClamped % 3600) / 60)
	local _0xS = _0xClamped % 60
	return string.format("%02d:%02d:%02d", _0xH, _0xM, _0xS)
end

local function _0xFormatWIB(_0xUnixSec)
	local _0xWibEpoch = math.floor(_0xUnixSec or 0) + WIB_OFFSET_SECONDS
	local _0xOk, _0xFormatted = pcall(function()
		return os.date("!%Y-%m-%d %H:%M:%S WIB", _0xWibEpoch)
	end)
	if _0xOk and type(_0xFormatted) == "string" then
		return _0xFormatted
	end
	return tostring(_0xUnixSec)
end

local function _0xResolveUsernameByUid(_0xUid)
	if not _0xUid or _0xUid <= 0 then return "Unknown" end
	if _0xUid == _0xPlayer.UserId then
		return "@" .. _0xPlayer.Name
	end
	local _0xOk, _0xName = pcall(function()
		return _0xPlayers:GetNameFromUserIdAsync(_0xUid)
	end)
	if _0xOk and type(_0xName) == "string" and _0xName ~= "" then
		return "@" .. _0xName
	end
	return "UID:" .. tostring(_0xUid)
end

local function _0xComputeTierSignature(secret, tierCode, uidPart, durLabel, nonce, expiresAt, length)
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

local function _0xParseAndVerifyExactKey(_0xRawKey, _0xSpec)
	if type(_0xRawKey) ~= "string" then
		return nil, "Masukkan key terlebih dahulu."
	end

	local _0xCleaned = _0xRawKey:gsub("%s+", ""):upper()
	if _0xCleaned == "" then
		return nil, "Key tidak boleh kosong."
	end

	local _0xP1, _0xP2, _0xTierCode, _0xUidPart, _0xDurLabel, _0xNonce, _0xSig, _0xExpStr =
		_0xCleaned:match("^([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-EXP(%d+)$")

	if not _0xP1 then
		return nil, "Format key tidak valid atau ada karakter yang diubah."
	end

	local _0xFullPrefix = _0xP1 .. "-" .. _0xP2
	if _0xFullPrefix ~= _0xSpec.prefix or _0xTierCode ~= _0xSpec.tierCode then
		return nil, "Key ini bukan untuk mode " .. _0xSpec.id .. "! Tidak bisa dipakai di script ini."
	end

	local _0xExpNum = tonumber(_0xExpStr)
	if not _0xExpNum or _0xExpNum <= 0 then
		return nil, "Timestamp EXP pada key tidak valid."
	end

	local _0xExpectedSig = _0xComputeTierSignature(
		_0xSpec.secret,
		_0xTierCode,
		_0xUidPart,
		_0xDurLabel,
		_0xNonce,
		_0xExpNum,
		8
	)

	if _0xSig ~= _0xExpectedSig then
		return nil, "Key tidak cocok / ada perubahan huruf atau angka! Menu ditolak."
	end

	local _0xCanonical = string.format(
		"%s-%s-%s-%s-%s-%s-EXP%d",
		_0xSpec.prefix,
		_0xSpec.tierCode,
		_0xUidPart,
		_0xDurLabel,
		_0xNonce,
		_0xExpectedSig,
		_0xExpNum
	)

	if _0xCleaned ~= _0xCanonical then
		return nil, "Key tidak persis dengan hasil generator! Menu ditolak."
	end

	return {
		key = _0xCanonical,
		tier = _0xSpec.id,
		uidPart = _0xUidPart,
		durLabel = _0xDurLabel,
		expiresAt = _0xExpNum,
	}, nil
end

local _0xSessionStore = {}
local _0xActiveKey = nil
local _0xActiveExpiresAt = nil
local _0xActiveBoundUid = nil
local _0xTrialExpired = false

local function _0xLoadKeyStore()
	if type(isfile) == "function" and type(readfile) == "function" and isfile(BIND_STORE_FILE) then
		local _0xOk, _0xRaw = pcall(readfile, BIND_STORE_FILE)
		if _0xOk and type(_0xRaw) == "string" then
			local _0xDecOk, _0xData = pcall(function()
				return _0xHttpService:JSONDecode(_0xRaw)
			end)
			if _0xDecOk and type(_0xData) == "table" then
				return _0xData
			end
		end
	end
	return {}
end

local function _0xSaveKeyStore(_0xTbl)
	if type(writefile) == "function" then
		local _0xEncOk, _0xEncoded = pcall(function()
			return _0xHttpService:JSONEncode(_0xTbl)
		end)
		if _0xEncOk and _0xEncoded then
			pcall(writefile, BIND_STORE_FILE, _0xEncoded)
		end
	end
end

local function _0xMarkKeyBurned(_0xKey, _0xExpAt, _0xUid)
	if type(_0xKey) ~= "string" or _0xKey == "" then return end
	local _0xPersisted = _0xLoadKeyStore()
	local _0xPrev = type(_0xPersisted[_0xKey]) == "table" and _0xPersisted[_0xKey] or {}
	local _0xRecord = {
		user_id = _0xUid or _0xPrev.user_id or _0xPlayer.UserId,
		expires_at = _0xExpAt or _0xPrev.expires_at or os.time(),
		burned = true,
	}
	_0xPersisted[_0xKey] = _0xRecord
	_0xSessionStore[_0xKey] = _0xRecord
	_0xSaveKeyStore(_0xPersisted)
end

local function _0xKickPlayer(_0xMessage)
	pcall(function()
		_0xPlayer:Kick(_0xMessage or "\n[HDRX Security]\nWaktu trial habis. Key hangus, silakan ambil key baru.")
	end)
end

local function _0xActivateAndValidateKey(_0xRawInput)
	local _0xSpec = _0xGetActiveTierSpec()
	local _0xParsed, _0xErr = _0xParseAndVerifyExactKey(_0xRawInput, _0xSpec)
	if not _0xParsed then
		return false, nil, nil, nil, _0xErr
	end

	local _0xKey = _0xParsed.key
	local _0xPersisted = _0xLoadKeyStore()
	local _0xRec = _0xSessionStore[_0xKey] or _0xPersisted[_0xKey]
	if type(_0xRec) == "number" then
		_0xRec = { user_id = _0xRec }
	end

	if type(_0xRec) == "table" and _0xRec.burned == true then
		return false, _0xKey, _0xRec.expires_at, _0xRec.user_id, "Key ini sudah HANGUS/TERPAKAI. Ambil key baru."
	end

	local _0xNow = _0xGetTrustedUnixTime()
	local _0xExpiresAt = _0xParsed.expiresAt
	local _0xRemaining = _0xExpiresAt - _0xNow

	if _0xRemaining <= 0 then
		_0xMarkKeyBurned(_0xKey, _0xExpiresAt, type(_0xRec) == "table" and _0xRec.user_id or nil)
		return false, _0xKey, _0xExpiresAt, type(_0xRec) == "table" and _0xRec.user_id or nil, "Waktu key habis! Key HANGUS, ambil key baru."
	end

	local _0xCurrentUid = _0xPlayer.UserId
	if _0xParsed.uidPart ~= "ANY" then
		local _0xTargetUid = tonumber(_0xParsed.uidPart)
		if _0xTargetUid and _0xTargetUid ~= _0xCurrentUid then
			return false, _0xKey, _0xExpiresAt, _0xTargetUid, "Key ini khusus UID " .. tostring(_0xTargetUid) .. " (" .. _0xResolveUsernameByUid(_0xTargetUid) .. ")."
		end
	end

	local _0xBoundUid = type(_0xRec) == "table" and tonumber(_0xRec.user_id) or nil
	if _0xBoundUid then
		if _0xBoundUid ~= _0xCurrentUid then
			return false, _0xKey, _0xExpiresAt, _0xBoundUid, "Key terkunci ke UID " .. tostring(_0xBoundUid) .. " (" .. _0xResolveUsernameByUid(_0xBoundUid) .. ")."
		end
	else
		_0xBoundUid = _0xCurrentUid
	end

	local _0xUpdatedRec = {
		user_id = _0xBoundUid,
		expires_at = _0xExpiresAt,
		burned = false,
	}
	_0xSessionStore[_0xKey] = _0xUpdatedRec
	_0xPersisted[_0xKey] = _0xUpdatedRec
	_0xSaveKeyStore(_0xPersisted)

	return true, _0xKey, _0xExpiresAt, _0xBoundUid, "[" .. _0xSpec.id .. "] Aktif @" .. _0xPlayer.Name .. " (" .. tostring(_0xCurrentUid) .. ") | Sisa: " .. _0xFormatHMS(_0xRemaining)
end

------------------------------------------------------------------------
-- 1. MENU INPUT KEY (EXACT MATCH PER TIER FREE / VIP)
------------------------------------------------------------------------
local function _0xShowKeyInputGate(_0xOnSuccess)
	local _0xSpec = _0xGetActiveTierSpec()
	local _0xGuiParent = _0xGetGuiParent()
	local _0xKeyGuiName = "HDRX_KeyInputGui_" .. _0xSpec.id .. "_" .. REPO_TAG
	local _0xExisting = _0xGuiParent:FindFirstChild(_0xKeyGuiName)
	if _0xExisting then _0xExisting:Destroy() end

	local _0xKeyGui = Instance.new("ScreenGui")
	_0xKeyGui.Name = _0xKeyGuiName
	_0xKeyGui.ResetOnSpawn = false
	_0xKeyGui.Parent = _0xGuiParent

	local _0xBoxFrame = Instance.new("Frame")
	_0xBoxFrame.Size = UDim2.new(0, 264, 0, 156)
	_0xBoxFrame.Position = UDim2.new(0.5, -132, 0.35, 0)
	_0xBoxFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
	_0xBoxFrame.BorderSizePixel = 0
	_0xBoxFrame.Active = true
	_0xBoxFrame.Draggable = true
	_0xBoxFrame.Parent = _0xKeyGui
	Instance.new("UICorner", _0xBoxFrame).CornerRadius = UDim.new(0, 10)

	local _0xStroke = Instance.new("UIStroke")
	_0xStroke.Thickness = 2
	_0xStroke.Color = (_0xSpec.id == "VIP") and Color3.fromRGB(114, 9, 183) or Color3.fromRGB(0, 180, 216)
	_0xStroke.Parent = _0xBoxFrame

	local _0xHeader = Instance.new("TextLabel")
	_0xHeader.Size = UDim2.new(1, -20, 0, 24)
	_0xHeader.Position = UDim2.new(0, 10, 0, 6)
	_0xHeader.BackgroundTransparency = 1
	_0xHeader.Text = _0xSpec.headerTitle
	_0xHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xHeader.Font = Enum.Font.GothamBold
	_0xHeader.TextSize = 10
	_0xHeader.TextXAlignment = Enum.TextXAlignment.Left
	_0xHeader.Parent = _0xBoxFrame

	local _0xInput = Instance.new("TextBox")
	_0xInput.Size = UDim2.new(1, -20, 0, 30)
	_0xInput.Position = UDim2.new(0, 10, 0, 34)
	_0xInput.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	_0xInput.PlaceholderText = _0xSpec.placeholder
	_0xInput.Text = ""
	_0xInput.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xInput.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
	_0xInput.Font = Enum.Font.Gotham
	_0xInput.TextSize = 9
	_0xInput.ClearTextOnFocus = false
	_0xInput.Parent = _0xBoxFrame
	Instance.new("UICorner", _0xInput).CornerRadius = UDim.new(0, 6)

	local _0xBtnSubmit = Instance.new("TextButton")
	_0xBtnSubmit.Size = UDim2.new(1, -20, 0, 30)
	_0xBtnSubmit.Position = UDim2.new(0, 10, 0, 72)
	_0xBtnSubmit.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
	_0xBtnSubmit.Text = "AKTIFKAN & BUKA SCRIPT " .. _0xSpec.id
	_0xBtnSubmit.TextColor3 = Color3.fromRGB(15, 15, 20)
	_0xBtnSubmit.Font = Enum.Font.GothamBold
	_0xBtnSubmit.TextSize = 9
	_0xBtnSubmit.BorderSizePixel = 0
	_0xBtnSubmit.Parent = _0xBoxFrame
	Instance.new("UICorner", _0xBtnSubmit).CornerRadius = UDim.new(0, 6)

	local _0xMsgLbl = Instance.new("TextLabel")
	_0xMsgLbl.Size = UDim2.new(1, -20, 0, 38)
	_0xMsgLbl.Position = UDim2.new(0, 10, 0, 108)
	_0xMsgLbl.BackgroundTransparency = 1
	_0xMsgLbl.Text = "@" .. _0xPlayer.Name .. " | UID: " .. tostring(_0xPlayer.UserId) .. " [" .. _0xSpec.id .. "]"
	_0xMsgLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
	_0xMsgLbl.Font = Enum.Font.Gotham
	_0xMsgLbl.TextSize = 8
	_0xMsgLbl.TextWrapped = true
	_0xMsgLbl.Parent = _0xBoxFrame

	_0xBtnSubmit.MouseButton1Click:Connect(function()
		local _0xValid, _0xKey, _0xExp, _0xBoundUid, _0xReason = _0xActivateAndValidateKey(_0xInput.Text)
		if _0xValid then
			_0xActiveKey = _0xKey
			_0xActiveExpiresAt = _0xExp
			_0xActiveBoundUid = _0xBoundUid
			_0xKeyGui:Destroy()
			_0xOnSuccess()
		else
			_0xMsgLbl.Text = _0xReason
			_0xMsgLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
			if _0xReason:find("HANGUS") or _0xReason:find("habis") then
				task.wait(0.8)
				_0xKeyGui:Destroy()
				_0xKickPlayer("\n[HDRX Security]\n" .. _0xReason)
			end
		end
	end)
end

------------------------------------------------------------------------
-- 2. SCRIPT UTAMA MOTION CORE HDRX (100% ONLINE GITHUB LIST.JSON & RELEASE LAZY LOAD)
------------------------------------------------------------------------
local function _0xStartMotionCore()
	local _0xSpec = _0xGetActiveTierSpec()

	local _0xChar = _0xPlayer.Character or _0xPlayer.CharacterAdded:Wait()
	local _0xRoot = _0xChar:WaitForChild("HumanoidRootPart")
	local _0xHumanoid = _0xChar:WaitForChild("Humanoid")

	local _0xRecordedData = {}
	local _0xIsPlaying = false
	local _0xIsPaused = false
	local _0xIsLoopActive = false
	local _0xReplayIdx = 1
	local _0xReplaySrc = {}
	local _0xFloatIdx = 1
	local _0xReplayAnimTracks = {}
	local _0xSpeedMult = 1.0

	local _0xMoveThresh = 0.8
	local _0xAvgSpeed = 16

	local _0xTailSampleFrames = 45
	local _0xNearStartRadius = 18
	local _0xMinApproachDelta = 4
	local _0xMinWalkFrames = 6

	local _0xIsFixRunActive = false
	local _0xLockedMoveDir = nil

	local function _0xComputeFlatCharForward()
		if not _0xRoot then return Vector3.zAxis * -1 end
		local _0xLook = _0xRoot.CFrame.LookVector
		local _0xFlat = Vector3.new(_0xLook.X, 0, _0xLook.Z)
		if _0xFlat.Magnitude > 1e-4 then
			return _0xFlat.Unit
		end
		return Vector3.new(0, 0, -1)
	end

	local function _0xStopReplayAnimations()
		for _0xAnimId, _0xTrack in pairs(_0xReplayAnimTracks) do
			pcall(function()
				if _0xTrack and _0xTrack.IsPlaying then
					_0xTrack:Stop(0.1)
				end
			end)
			_0xReplayAnimTracks[_0xAnimId] = nil
		end
	end

	local function _0xApplyRecordedAnimations(_0xAnimSnapshot)
		local _0xHum = _0xChar and _0xChar:FindFirstChildOfClass("Humanoid")
		local _0xAnimator = _0xHum and _0xHum:FindFirstChildOfClass("Animator")
		if not _0xAnimator or type(_0xAnimSnapshot) ~= "table" then
			return
		end

		local _0xActiveIds = {}
		for _, _0xInfo in ipairs(_0xAnimSnapshot) do
			if type(_0xInfo) == "table" and type(_0xInfo.AnimationId) == "string" and _0xInfo.AnimationId ~= "" then
				_0xActiveIds[_0xInfo.AnimationId] = true
				local _0xTrack = _0xReplayAnimTracks[_0xInfo.AnimationId]
				if not _0xTrack then
					local _0xAnimObj = Instance.new("Animation")
					_0xAnimObj.AnimationId = _0xInfo.AnimationId
					local _0xOkLoad, _0xLoaded = pcall(function()
						return _0xAnimator:LoadAnimation(_0xAnimObj)
					end)
					if _0xOkLoad and _0xLoaded then
						_0xTrack = _0xLoaded
						_0xReplayAnimTracks[_0xInfo.AnimationId] = _0xTrack
					end
				end

				if _0xTrack then
					pcall(function()
						_0xTrack.Looped = _0xInfo.Looped and true or false
						if not _0xTrack.IsPlaying then
							_0xTrack:Play(0.08, math.clamp(_0xInfo.Weight or 1, 0.05, 1), _0xInfo.Speed or 1)
						else
							_0xTrack:AdjustWeight(math.clamp(_0xInfo.Weight or 1, 0.05, 1), 0.08)
							_0xTrack:AdjustSpeed(_0xInfo.Speed or 1)
						end
						if type(_0xInfo.TimePosition) == "number" and _0xInfo.TimePosition >= 0 then
							_0xTrack.TimePosition = _0xInfo.TimePosition
						end
					end)
				end
			end
		end

		for _0xAnimId, _0xTrack in pairs(_0xReplayAnimTracks) do
			if not _0xActiveIds[_0xAnimId] then
				pcall(function()
					if _0xTrack and _0xTrack.IsPlaying then
						_0xTrack:Stop(0.08)
					end
				end)
			end
		end
	end

	local function _0xFilterAndSmoothData(_0xTargetData)
		if #_0xTargetData < 2 then return end
		for _0xI = 2, #_0xTargetData - 1 do
			local _0xPrev = _0xTargetData[_0xI - 1]
			local _0xCurr = _0xTargetData[_0xI]
			local _0xNext = _0xTargetData[_0xI + 1]
			_0xCurr.RawVelocity = (_0xPrev.RawVelocity + _0xCurr.RawVelocity + _0xNext.RawVelocity) / 3
		end
	end

	local _0xGui
	local _0xTrialLbl
	local _0xStatusLbl
	local _0xHeartbeatConn
	local _0xRenderConn

	local function _0xGetRemainingSeconds()
		if type(_0xActiveExpiresAt) ~= "number" then return 0 end
		return _0xActiveExpiresAt - _0xGetTrustedUnixTime()
	end

	local function _0xEnforceTrialOrKick()
		if _0xTrialExpired then return true end
		local _0xRem = _0xGetRemainingSeconds()
		if _0xTrialLbl then
			_0xTrialLbl.Text = "[" .. _0xSpec.id .. "] Sisa Waktu: " .. _0xFormatHMS(_0xRem)
		end
		if _0xRem <= 0 then
			_0xTrialExpired = true
			_0xIsPlaying = false
			_0xIsPaused = false
			_0xIsLoopActive = false
			_0xIsFixRunActive = false
			_0xLockedMoveDir = nil
			_0xStopReplayAnimations()
			pcall(function()
				if _0xHumanoid then
					_0xHumanoid.WalkSpeed = 16
					_0xHumanoid:Move(Vector3.zero, false)
				end
			end)
			_0xMarkKeyBurned(_0xActiveKey, _0xActiveExpiresAt, _0xActiveBoundUid)
			if _0xHeartbeatConn then _0xHeartbeatConn:Disconnect() end
			if _0xRenderConn then _0xRenderConn:Disconnect() end
			if _0xGui and _0xGui.Parent then _0xGui:Destroy() end
			_0xKickPlayer("\n[HDRX Security]\nWaktu key " .. _0xSpec.id .. " telah habis.\nKey sudah HANGUS dan tidak bisa dipakai lagi, silakan ambil key baru.")
			return true
		end
		return false
	end

	if _0xEnforceTrialOrKick() then return end

	local function _0xCalcSpeed(_0xTarget)
		local _0xData = _0xTarget or _0xRecordedData
		if #_0xData < 2 then return end

		local _0xTotalSpeed = 0
		local _0xCount = 0

		for _0xI = 1, #_0xData - 1 do
			local _0xFrame = _0xData[_0xI]
			local _0xHVel = Vector3.new(_0xFrame.RawVelocity.X, 0, _0xFrame.RawVelocity.Z)
			if _0xHVel.Magnitude > _0xMoveThresh then
				_0xTotalSpeed = _0xTotalSpeed + _0xHVel.Magnitude
				_0xCount = _0xCount + 1
			end
		end

		if _0xCount > 0 then
			_0xAvgSpeed = _0xTotalSpeed / _0xCount
		else
			_0xAvgSpeed = 16
		end
	end

	local function _0xFindNearest(_0xSrc)
		if not _0xRoot or #_0xSrc == 0 then return 1 end
		local _0xCurPos = _0xRoot.Position
		local _0xBestIdx = 1
		local _0xMinDist = math.huge

		for _0xI, _0xFr in ipairs(_0xSrc) do
			local _0xDist = (_0xFr.Position - _0xCurPos).Magnitude
			if _0xDist < _0xMinDist then
				_0xMinDist = _0xDist
				_0xBestIdx = _0xI
			end
		end
		return _0xBestIdx
	end

	local function _0xHasWalkBackToBC(_0xSrc)
		if not _0xSrc or #_0xSrc < 2 then return false end

		local _0xStartPos = _0xSrc[1].Position
		local _0xEndPos = _0xSrc[#_0xSrc].Position
		local _0xEndDist = (_0xEndPos - _0xStartPos).Magnitude

		if _0xEndDist <= _0xNearStartRadius then
			return true
		end

		local _0xSampleStart = math.max(1, #_0xSrc - _0xTailSampleFrames)
		local _0xSamplePos = _0xSrc[_0xSampleStart].Position
		local _0xSampleDist = (_0xSamplePos - _0xStartPos).Magnitude
		local _0xApproachDelta = _0xSampleDist - _0xEndDist

		local _0xActiveWalkFrames = 0
		for _0xI = _0xSampleStart, #_0xSrc do
			local _0xFr = _0xSrc[_0xI]
			local _0xHVel = Vector3.new(_0xFr.RawVelocity.X, 0, _0xFr.RawVelocity.Z)
			if _0xHVel.Magnitude > _0xMoveThresh then
				_0xActiveWalkFrames = _0xActiveWalkFrames + 1
			end
		end

		if _0xApproachDelta >= _0xMinApproachDelta and _0xActiveWalkFrames >= _0xMinWalkFrames then
			return true
		end

		return false
	end

	local _0xGuiParent = _0xGetGuiParent()
	local _0xMainGuiName = "HDRX_ReplayPlayer_" .. _0xSpec.id .. "_" .. REPO_TAG
	local _0xExistingMain = _0xGuiParent:FindFirstChild(_0xMainGuiName)
	if _0xExistingMain then _0xExistingMain:Destroy() end

	_0xGui = Instance.new("ScreenGui")
	_0xGui.Name = _0xMainGuiName
	_0xGui.ResetOnSpawn = false
	_0xGui.Parent = _0xGuiParent

	local function _0xIsExcludedControl(_0xObj)
		local _0xChain = string.lower(_0xObj.Name)
		if _0xObj.Parent then
			_0xChain = _0xChain .. " " .. string.lower(_0xObj.Parent.Name)
			if _0xObj.Parent.Parent then
				_0xChain = _0xChain .. " " .. string.lower(_0xObj.Parent.Parent.Name)
			end
		end
		if _0xObj:IsA("TextButton") then
			_0xChain = _0xChain .. " " .. string.lower(_0xObj.Text)
		end

		local _0xBlocked = {
			"emote", "emot", "dance", "pose", "anim",
			"equip", "unequip", "slot", "hotbar", "tool", "item", "ganti", "swap", "switch",
			"backpack", "bag", "inv", "shop", "store", "pass", "skip", "stage", "next"
		}

		for _, _0xWord in ipairs(_0xBlocked) do
			if string.find(_0xChain, _0xWord, 1, true) then
				return true
			end
		end
		return false
	end

	local function _0xIsBasecampTrigger(_0xObj)
		if not (_0xObj:IsA("TextButton") or _0xObj:IsA("ImageButton")) then return false end
		if not _0xObj.Visible or _0xIsExcludedControl(_0xObj) then return false end

		local _0xName = string.lower(_0xObj.Name)
		local _0xText = _0xObj:IsA("TextButton") and string.lower(_0xObj.Text) or ""
		local _0xParent = _0xObj.Parent and string.lower(_0xObj.Parent.Name) or ""

		if _0xObj:IsDescendantOf(_0xGui) then return false end

		local _0xExactOrPhrase = {
			"balik bc", "kembali bc", "ke bc", "basecamp", "base camp",
			"balik basecamp", "kembali basecamp", "checkpoint", "reset checkpoint", "reset cp"
		}
		for _, _0xPhrase in ipairs(_0xExactOrPhrase) do
			if string.find(_0xName, _0xPhrase, 1, true) or string.find(_0xText, _0xPhrase, 1, true) or string.find(_0xParent, _0xPhrase, 1, true) then
				return true
			end
		end

		local function _0xHasWord(_0xStr, _0xTargetWord)
			return string.find(" " .. _0xStr .. " ", "[^%w]" .. _0xTargetWord .. "[^%w]") ~= nil
		end

		if _0xHasWord(_0xName, "bc") or _0xHasWord(_0xText, "bc") or _0xHasWord(_0xParent, "bc")
			or _0xHasWord(_0xName, "cp") or _0xHasWord(_0xText, "cp")
			or _0xHasWord(_0xName, "checkpoint") or _0xHasWord(_0xText, "checkpoint") then
			return true
		end

		return false
	end

	local function _0xTriggerBasecampReset()
		local _0xPlayerGui = _0xPlayer:FindFirstChild("PlayerGui")
		if not _0xPlayerGui then return false end

		local function _0xFireButtonOnly(_0xBtn)
			local _0xTriggered = false
			pcall(function()
				if firesignal then
					pcall(function()
						firesignal(_0xBtn.MouseButton1Click)
						_0xTriggered = true
					end)
					pcall(function()
						firesignal(_0xBtn.Activated)
						_0xTriggered = true
					end)
				end
				if not _0xTriggered then
					pcall(function() _0xBtn.MouseButton1Click:Fire() end)
					pcall(function() _0xBtn.Activated:Fire() end)
				end
			end)
			return true
		end

		local _0xClickedBC = false

		for _, _0xGuiObj in ipairs(_0xPlayerGui:GetDescendants()) do
			if _0xIsBasecampTrigger(_0xGuiObj) then
				_0xFireButtonOnly(_0xGuiObj)
				_0xClickedBC = true
			end
		end

		if not _0xClickedBC then
			return false
		end

		task.wait(0.3)

		for _, _0xGuiObj in ipairs(_0xPlayerGui:GetDescendants()) do
			if _0xGuiObj:IsA("TextButton") and _0xGuiObj.Visible and not _0xIsExcludedControl(_0xGuiObj) and not _0xGuiObj:IsDescendantOf(_0xGui) then
				local _0xText = string.lower(_0xGuiObj.Text)
				local _0xName = string.lower(_0xGuiObj.Name)
				local _0xIsConfirmBtn = (_0xText == "ya" or _0xText == "yes" or _0xText == "ok" or _0xText == "konfirmasi" or _0xText == "confirm" or _0xText == "reset"
					or string.find(_0xName, "confirm", 1, true) or string.find(_0xName, "yes", 1, true) or string.find(_0xName, "accept", 1, true))

				if _0xIsConfirmBtn then
					local _0xParent = _0xGuiObj.Parent
					local _0xParentInfo = _0xParent and (string.lower(_0xParent.Name) .. " " .. (_0xParent.Parent and string.lower(_0xParent.Parent.Name) or "")) or ""
					if string.find(_0xParentInfo, "confirm", 1, true)
						or string.find(_0xParentInfo, "popup", 1, true)
						or string.find(_0xParentInfo, "dialog", 1, true)
						or string.find(_0xParentInfo, "modal", 1, true)
						or string.find(_0xParentInfo, "bc", 1, true)
						or string.find(_0xParentInfo, "basecamp", 1, true)
						or string.find(_0xParentInfo, "checkpoint", 1, true) then
						_0xFireButtonOnly(_0xGuiObj)
					end
				end
			end
		end

		return true
	end

	local _0xMain = Instance.new("Frame")
	_0xMain.Size = UDim2.new(0, 280, 0, 444)
	_0xMain.Position = UDim2.new(0.5, -140, 0.16, 0)
	_0xMain.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	_0xMain.BorderSizePixel = 0
	_0xMain.Active = true
	_0xMain.Draggable = true
	_0xMain.Parent = _0xGui
	Instance.new("UICorner", _0xMain).CornerRadius = UDim.new(0, 10)

	local _0xNeon = Instance.new("UIStroke")
	_0xNeon.Thickness = 2.5
	_0xNeon.Transparency = 0.15
	_0xNeon.Parent = _0xMain

	local _0xCountdownAcc = 0
	_0xHeartbeatConn = _0xRunService.Heartbeat:Connect(function(_0xDT)
		_0xCountdownAcc = _0xCountdownAcc + (_0xDT or 0)
		if _0xCountdownAcc >= 1 then
			_0xCountdownAcc = 0
			if _0xEnforceTrialOrKick() then
				return
			end
		end

		local _0xHue = (tick() % 6) / 6
		_0xNeon.Color = Color3.fromHSV(_0xHue, 1, 1)
	end)

	local _0xTopBar = Instance.new("Frame")
	_0xTopBar.Size = UDim2.new(1, 0, 0, 32)
	_0xTopBar.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
	_0xTopBar.BorderSizePixel = 0
	_0xTopBar.Parent = _0xMain
	Instance.new("UICorner", _0xTopBar).CornerRadius = UDim.new(0, 10)

	local _0xTitle = Instance.new("TextLabel")
	_0xTitle.Size = UDim2.new(0.7, 0, 1, 0)
	_0xTitle.Position = UDim2.new(0, 10, 0, 0)
	_0xTitle.Text = "HDRX REPLAY [" .. _0xSpec.id .. " | " .. REPO_TAG .. "]"
	_0xTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xTitle.Font = Enum.Font.GothamBold
	_0xTitle.TextSize = 10
	_0xTitle.TextXAlignment = Enum.TextXAlignment.Left
	_0xTitle.BackgroundTransparency = 1
	_0xTitle.Parent = _0xTopBar

	local _0xBtnHide = Instance.new("TextButton")
	_0xBtnHide.Size = UDim2.new(0, 26, 0, 22)
	_0xBtnHide.Position = UDim2.new(1, -56, 0, 5)
	_0xBtnHide.BackgroundColor3 = Color3.fromRGB(74, 78, 105)
	_0xBtnHide.Text = "—"
	_0xBtnHide.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xBtnHide.Font = Enum.Font.GothamBold
	_0xBtnHide.TextSize = 11
	_0xBtnHide.BorderSizePixel = 0
	_0xBtnHide.Parent = _0xTopBar
	Instance.new("UICorner", _0xBtnHide).CornerRadius = UDim.new(0, 4)

	local _0xBtnClose = Instance.new("TextButton")
	_0xBtnClose.Size = UDim2.new(0, 26, 0, 22)
	_0xBtnClose.Position = UDim2.new(1, -28, 0, 5)
	_0xBtnClose.BackgroundColor3 = Color3.fromRGB(217, 4, 41)
	_0xBtnClose.Text = "✕"
	_0xBtnClose.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xBtnClose.Font = Enum.Font.GothamBold
	_0xBtnClose.TextSize = 10
	_0xBtnClose.BorderSizePixel = 0
	_0xBtnClose.Parent = _0xTopBar
	Instance.new("UICorner", _0xBtnClose).CornerRadius = UDim.new(0, 4)

	local _0xRestore = Instance.new("TextButton")
	_0xRestore.Size = UDim2.new(0, 140, 0, 30)
	_0xRestore.Position = UDim2.new(0, 10, 0.1, 0)
	_0xRestore.BackgroundColor3 = Color3.fromRGB(114, 9, 183)
	_0xRestore.Text = "📂 HDRX MENU"
	_0xRestore.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xRestore.Font = Enum.Font.GothamBold
	_0xRestore.TextSize = 10
	_0xRestore.Visible = false
	_0xRestore.Parent = _0xGui
	Instance.new("UICorner", _0xRestore).CornerRadius = UDim.new(0, 8)

	_0xBtnHide.MouseButton1Click:Connect(function() _0xMain.Visible = false; _0xRestore.Visible = true end)
	_0xRestore.MouseButton1Click:Connect(function() _0xMain.Visible = true; _0xRestore.Visible = false end)
	_0xBtnClose.MouseButton1Click:Connect(function()
		_0xIsPlaying = false
		_0xIsFixRunActive = false
		_0xLockedMoveDir = nil
		_0xStopReplayAnimations()
		if _0xHumanoid then
			_0xHumanoid.WalkSpeed = 16
			_0xHumanoid:Move(Vector3.zero, false)
		end
		if _0xHeartbeatConn then _0xHeartbeatConn:Disconnect() end
		if _0xRenderConn then _0xRenderConn:Disconnect() end
		_0xGui:Destroy()
	end)

	local _0xContent = Instance.new("Frame")
	_0xContent.Size = UDim2.new(1, -20, 1, -42)
	_0xContent.Position = UDim2.new(0, 10, 0, 37)
	_0xContent.BackgroundTransparency = 1
	_0xContent.Parent = _0xMain

	local function _0xCreateBtn(_0xP, _0xT, _0xC, _0xY, _0xX, _0xW, _0xH)
		local _0xBtn = Instance.new("TextButton")
		_0xBtn.Size = UDim2.new(0, _0xW or 260, 0, _0xH or 28)
		_0xBtn.Position = UDim2.new(0, _0xX or 0, 0, _0xY)
		_0xBtn.BackgroundColor3 = _0xC
		_0xBtn.Text = _0xT
		_0xBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		_0xBtn.Font = Enum.Font.GothamBold
		_0xBtn.TextSize = 9
		_0xBtn.BorderSizePixel = 0
		_0xBtn.Parent = _0xP
		Instance.new("UICorner", _0xBtn).CornerRadius = UDim.new(0, 6)
		return _0xBtn
	end

	local _0xSearchBox = Instance.new("TextBox")
	_0xSearchBox.Size = UDim2.new(1, 0, 0, 22)
	_0xSearchBox.Position = UDim2.new(0, 0, 0, 0)
	_0xSearchBox.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	_0xSearchBox.PlaceholderText = "🔍 Cari nama map dari GitHub List.json..."
	_0xSearchBox.Text = ""
	_0xSearchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xSearchBox.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
	_0xSearchBox.Font = Enum.Font.Gotham
	_0xSearchBox.TextSize = 9
	_0xSearchBox.ClearTextOnFocus = false
	_0xSearchBox.BorderSizePixel = 0
	_0xSearchBox.Parent = _0xContent
	Instance.new("UICorner", _0xSearchBox).CornerRadius = UDim.new(0, 6)

	local _0xSearchPad = Instance.new("UIPadding")
	_0xSearchPad.PaddingLeft = UDim.new(0, 8)
	_0xSearchPad.PaddingRight = UDim.new(0, 8)
	_0xSearchPad.Parent = _0xSearchBox

	local _0xFileList = Instance.new("ScrollingFrame")
	_0xFileList.Size = UDim2.new(1, 0, 0, 82)
	_0xFileList.Position = UDim2.new(0, 0, 0, 26)
	_0xFileList.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
	_0xFileList.BorderSizePixel = 0
	_0xFileList.CanvasSize = UDim2.new(0, 0, 0, 0)
	_0xFileList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	_0xFileList.ScrollBarThickness = 4
	_0xFileList.Parent = _0xContent
	Instance.new("UICorner", _0xFileList).CornerRadius = UDim.new(0, 6)

	local _0xUIList = Instance.new("UIListLayout")
	_0xUIList.SortOrder = Enum.SortOrder.LayoutOrder
	_0xUIList.Padding = UDim.new(0, 4)
	_0xUIList.Parent = _0xFileList

	local _0xUIPad = Instance.new("UIPadding")
	_0xUIPad.PaddingTop = UDim.new(0, 4)
	_0xUIPad.PaddingBottom = UDim.new(0, 4)
	_0xUIPad.PaddingLeft = UDim.new(0, 4)
	_0xUIPad.PaddingRight = UDim.new(0, 4)
	_0xUIPad.Parent = _0xFileList

	local _0xFileEntries = {}
	local _0xNoMatchLbl = Instance.new("TextLabel")
	_0xNoMatchLbl.Size = UDim2.new(1, 0, 0, 24)
	_0xNoMatchLbl.BackgroundTransparency = 1
	_0xNoMatchLbl.Text = "Map tidak ditemukan di List.json GitHub."
	_0xNoMatchLbl.TextColor3 = Color3.fromRGB(165, 165, 175)
	_0xNoMatchLbl.Font = Enum.Font.Gotham
	_0xNoMatchLbl.TextSize = 8
	_0xNoMatchLbl.Visible = false
	_0xNoMatchLbl.Parent = _0xFileList

	local function _0xApplySearchFilter()
		local _0xQuery = string.lower(_0xSearchBox.Text or ""):match("^%s*(.-)%s*$") or ""
		local _0xVisibleCount = 0

		for _, _0xEntry in ipairs(_0xFileEntries) do
			if _0xEntry.button and _0xEntry.button.Parent then
				local _0xMatched = (_0xQuery == "") or (string.find(string.lower(_0xEntry.name), _0xQuery, 1, true) ~= nil)
				_0xEntry.button.Visible = _0xMatched
				if _0xMatched then
					_0xVisibleCount = _0xVisibleCount + 1
				end
			end
		end

		_0xNoMatchLbl.Visible = (#_0xFileEntries > 0 and _0xVisibleCount == 0)
	end

	_0xSearchBox:GetPropertyChangedSignal("Text"):Connect(_0xApplySearchFilter)

	local _0xBtnRefresh = _0xCreateBtn(_0xContent, "🔄 REFRESH GITHUB LIST.JSON", Color3.fromRGB(58, 12, 163), 112, 0, 260, 22)
	local _0xBtnPlay    = _0xCreateBtn(_0xContent, "▶️ PLAY REPLAY", Color3.fromRGB(6, 214, 160), 138, 0, 260, 26)
	local _0xBtnPause   = _0xCreateBtn(_0xContent, "⏸ PAUSE REPLAY", Color3.fromRGB(255, 183, 3), 168, 0, 127, 26)
	_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)
	local _0xBtnLoop    = _0xCreateBtn(_0xContent, "🔁 AUTO LOOP: [OFF]", Color3.fromRGB(60, 60, 75), 168, 133, 127, 26)
	local _0xBtnFixRun  = _0xCreateBtn(_0xContent, "🏃 FIX RUN: [OFF]", Color3.fromRGB(60, 60, 75), 198, 0, 260, 26)
	local _0xBtnSpeed   = _0xCreateBtn(_0xContent, "⚡ SPEED: 1.0x", Color3.fromRGB(114, 9, 183), 228, 0, 127, 24)
	local _0xBtnCekInfo = _0xCreateBtn(_0xContent, "⏱ CEK WAKTU & UID", Color3.fromRGB(255, 183, 3), 228, 133, 127, 24)
	_0xBtnCekInfo.TextColor3 = Color3.fromRGB(15, 15, 20)

	_0xTrialLbl = Instance.new("TextLabel")
	_0xTrialLbl.Size = UDim2.new(1, 0, 0, 18)
	_0xTrialLbl.Position = UDim2.new(0, 0, 0, 256)
	_0xTrialLbl.BackgroundTransparency = 1
	_0xTrialLbl.Text = "[" .. _0xSpec.id .. "] Sisa Waktu: " .. _0xFormatHMS(_0xGetRemainingSeconds())
	_0xTrialLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
	_0xTrialLbl.Font = Enum.Font.GothamBold
	_0xTrialLbl.TextSize = 9
	_0xTrialLbl.TextXAlignment = Enum.TextXAlignment.Center
	_0xTrialLbl.Parent = _0xContent

	_0xStatusLbl = Instance.new("TextLabel")
	_0xStatusLbl.Size = UDim2.new(1, 0, 0, 120)
	_0xStatusLbl.Position = UDim2.new(0, 0, 0, 276)
	_0xStatusLbl.Text = "@" .. _0xPlayer.Name .. " | UID: " .. tostring(_0xPlayer.UserId) .. " [" .. _0xSpec.id .. "]"
	_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 255, 127)
	_0xStatusLbl.Font = Enum.Font.Gotham
	_0xStatusLbl.TextSize = 8
	_0xStatusLbl.TextWrapped = true
	_0xStatusLbl.BackgroundTransparency = 1
	_0xStatusLbl.TextXAlignment = Enum.TextXAlignment.Center
	_0xStatusLbl.Parent = _0xContent

	_0xBtnCekInfo.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() then return end
		local _0xRem = _0xGetRemainingSeconds()
		local _0xBoundUid = _0xActiveBoundUid or _0xPlayer.UserId
		_0xStatusLbl.Text = "[" .. _0xSpec.id .. "] Sisa: " .. _0xFormatHMS(_0xRem)
			.. " | Exp: " .. _0xFormatWIB(_0xActiveExpiresAt)
			.. "\nAkun: @" .. _0xPlayer.Name .. " | UID: " .. tostring(_0xBoundUid)
		_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 212, 255)
	end)

	local function _0xSafeState(_0xVal)
		if type(_0xVal) == "number" then
			local _0xOk, _0xEnum = pcall(function() return Enum.HumanoidStateType:FromValue(_0xVal) end)
			if _0xOk and _0xEnum then return _0xEnum end
		end
		return Enum.HumanoidStateType.Running
	end

	local function _0xParseJSON(_0xStr)
		local _0xSucc, _0xRaw = pcall(function() return _0xHttpService:JSONDecode(_0xStr) end)
		if _0xSucc and type(_0xRaw) == "table" then
			local _0xParsed = {}
			local _0xSlot = (_0xRaw[1] and _0xRaw[1][1] and type(_0xRaw[1][1]) == "table") and _0xRaw[1] or _0xRaw
			for _, _0xItem in ipairs(_0xSlot) do
				if type(_0xItem) == "table" and type(_0xItem.Position) == "table" and #_0xItem.Position >= 3 then
					local _0xPos = Vector3.new(_0xItem.Position[1], _0xItem.Position[2], _0xItem.Position[3])
					local _0xVel = (type(_0xItem.RawVelocity) == "table" and #_0xItem.RawVelocity >= 3)
						and Vector3.new(_0xItem.RawVelocity[1], _0xItem.RawVelocity[2], _0xItem.RawVelocity[3]) or Vector3.zero
					local _0xCF = (type(_0xItem.CFrame) == "table" and #_0xItem.CFrame >= 12)
						and CFrame.new(table.unpack(_0xItem.CFrame)) or CFrame.new(_0xPos)
					table.insert(_0xParsed, {
						CFrame = _0xCF,
						Position = _0xPos,
						RawVelocity = _0xVel,
						CurrentState = _0xSafeState(_0xItem.CurrentState),
						Animations = type(_0xItem.Animations) == "table" and _0xItem.Animations or {},
					})
				end
			end
			if #_0xParsed > 0 then
				_0xRecordedData = _0xParsed
				_0xFilterAndSmoothData(_0xRecordedData)
				_0xCalcSpeed(_0xRecordedData)
				return true
			end
		end
		return false
	end

	local _0xIsLoadingList = false
	local _0xIsLoadingMap = false

	-- Opsional: cek Config.json online jika URL diisi
	local function _0xCheckRemoteConfig(_0xOnDone)
		if type(CONFIG_JSON_URL) ~= "string" or CONFIG_JSON_URL:match("^%s*(.-)%s*$") == "" then
			_0xOnDone(true, nil)
			return
		end

		local _0xOk, _0xRaw = _0xHttpGetSafe(CONFIG_JSON_URL, true)
		if not _0xOk then
			_0xOnDone(true, nil)
			return
		end

		local _0xDecOk, _0xCfg = pcall(function()
			return _0xHttpService:JSONDecode(_0xRaw)
		end)
		if _0xDecOk and type(_0xCfg) == "table" then
			if _0xCfg.aktif == false then
				_0xOnDone(false, "Script sedang dinonaktifkan di Config.json.")
				return
			end
			if type(_0xCfg.nama_script) == "string" and _0xCfg.nama_script ~= "" then
				local _0xVer = (type(_0xCfg.versi) == "string" and _0xCfg.versi ~= "") and (" v" .. _0xCfg.versi) or ""
				_0xTitle.Text = _0xCfg.nama_script .. _0xVer .. " [" .. _0xSpec.id .. "]"
			end
			_0xOnDone(true, _0xCfg.pesan_sambutan)
			return
		end

		_0xOnDone(true, nil)
	end

	-- Menguraikan array nama file .json murni dari List.json online (tanpa membaca folder lokal Delta)
	local function _0xDecodeFileNameList(_0xRawText)
		if type(_0xRawText) ~= "string" or _0xRawText == "" then
			return nil
		end

		local _0xCleanText = _0xRawText:gsub("^\239\187\191", "")
		local _0xOk, _0xDecoded = pcall(function()
			return _0xHttpService:JSONDecode(_0xCleanText)
		end)

		if not _0xOk or type(_0xDecoded) ~= "table" then
			return nil
		end

		local _0xFiles = {}
		local _0xSeen = {}

		local function _0xAddName(_0xVal)
			if type(_0xVal) ~= "string" then return end
			local _0xClean = _0xVal:match("^%s*(.-)%s*$") or ""
			if _0xClean == "" then return end
			if not _0xClean:match("%.json$") then
				_0xClean = _0xClean .. ".json"
			end
			if not _0xSeen[_0xClean] then
				_0xSeen[_0xClean] = true
				table.insert(_0xFiles, _0xClean)
			end
		end

		if #_0xDecoded > 0 then
			for _, _0xEntry in ipairs(_0xDecoded) do
				_0xAddName(_0xEntry)
			end
		else
			for _0xKey, _ in pairs(_0xDecoded) do
				_0xAddName(_0xKey)
			end
		end

		return _0xFiles
	end

	local function _0xBuildReleaseUrl(_0xFileName)
		local _0xBase = (RELEASE_DOWNLOAD_BASE or ""):match("^%s*(.-)%s*$") or ""
		if _0xBase ~= "" and _0xBase:sub(-1) ~= "/" then
			_0xBase = _0xBase .. "/"
		end
		return _0xBase .. _0xFileName
	end

	-- Online lazy load: mengunduh rute map dari GitHub Releases saat nama map diklik
	local function _0xDownloadReleaseRouteOnClick(_0xFileName)
		if _0xEnforceTrialOrKick() then return end
		if _0xIsLoadingMap then
			_0xStatusLbl.Text = "Status: Sedang mengunduh rute lain dari GitHub, tunggu..."
			_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
			return
		end

		_0xIsLoadingMap = true
		_0xStatusLbl.Text = "Status: Mengunduh rute [" .. _0xFileName .. "] dari GitHub Releases..."
		_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 183, 3)

		task.spawn(function()
			local _0xUrl = _0xBuildReleaseUrl(_0xFileName)
			local _0xOk, _0xBody = _0xHttpGetSafe(_0xUrl, false)
			_0xIsLoadingMap = false

			if not _0xOk then
				_0xStatusLbl.Text = "Status: Gagal unduh [" .. _0xFileName .. "] (" .. tostring(_0xBody) .. ")"
				_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
				return
			end

			if _0xParseJSON(_0xBody) then
				_0xStatusLbl.Text = "Status: Loaded Online [" .. _0xFileName .. "] (" .. #_0xRecordedData .. " Frame)"
				_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 255, 127)
			else
				_0xStatusLbl.Text = "Status: Format JSON rute [" .. _0xFileName .. "] tidak valid!"
				_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
			end
		end)
	end

	local function _0xBuildFileButtons(_0xFileNames, _0xWelcomeMsg)
		_0xFileEntries = {}
		_0xNoMatchLbl.Visible = false
		for _, _0xChild in ipairs(_0xFileList:GetChildren()) do
			if _0xChild:IsA("TextButton") or (_0xChild:IsA("TextLabel") and _0xChild ~= _0xNoMatchLbl) then
				_0xChild:Destroy()
			end
		end

		for _, _0xFileName in ipairs(_0xFileNames) do
			local _0xFB = Instance.new("TextButton")
			_0xFB.Size = UDim2.new(1, 0, 0, 24)
			_0xFB.BackgroundColor3 = Color3.fromRGB(29, 53, 87)
			_0xFB.Text = "🌐 " .. _0xFileName
			_0xFB.TextColor3 = Color3.fromRGB(220, 245, 255)
			_0xFB.Font = Enum.Font.GothamBold
			_0xFB.TextSize = 9
			_0xFB.TextXAlignment = Enum.TextXAlignment.Left
			_0xFB.Parent = _0xFileList
			Instance.new("UICorner", _0xFB).CornerRadius = UDim.new(0, 4)
			table.insert(_0xFileEntries, { name = _0xFileName, button = _0xFB })

			_0xFB.MouseButton1Click:Connect(function()
				_0xDownloadReleaseRouteOnClick(_0xFileName)
			end)
		end

		_0xFileList.CanvasPosition = Vector2.zero
		_0xApplySearchFilter()

		local _0xBaseStatus = tostring(#_0xFileNames) .. " map online dari GitHub siap (klik untuk unduh rute)"
		if type(_0xWelcomeMsg) == "string" and _0xWelcomeMsg ~= "" then
			_0xStatusLbl.Text = _0xWelcomeMsg .. "\n" .. _0xBaseStatus
		else
			_0xStatusLbl.Text = "Status: " .. _0xBaseStatus
		end
		_0xStatusLbl.TextColor3 = Color3.fromRGB(112, 224, 0)
	end

	-- Memuat daftar nama file dari List.json online saja (tidak membaca folder lokal Delta)
	local function _0xRefreshMapList()
		if _0xIsLoadingList then return end
		_0xIsLoadingList = true
		_0xStatusLbl.Text = "Status: Memuat daftar map online dari GitHub..."
		_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 183, 3)

		task.spawn(function()
			local _0xAllowed, _0xBlockReason = true, nil
			_0xCheckRemoteConfig(function(_0xOkCfg, _0xReason)
				_0xAllowed = _0xOkCfg
				_0xBlockReason = _0xReason
			end)

			if not _0xAllowed then
				_0xIsLoadingList = false
				_0xStatusLbl.Text = "Status: " .. tostring(_0xBlockReason or "Nonaktif")
				_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
				return
			end

			local _0xOk, _0xRawList = _0xHttpGetSafe(LIST_JSON_URL, true)
			_0xIsLoadingList = false

			if not _0xOk then
				local _0xFallbackList = {
					"abysalv2.json", "amarta.json", "arunika.json", "asbung.json",
					"asco.json", "astrael.json", "bloodblue.json", "Breesky.json",
					"capt.json", "chy.json", "ciaa.json", "cymora.json",
					"derace.json", "diablorace.json", "dini.json", "dragon.json",
					"Dranix.json", "fiher.json", "gfriend.json", "glacier.json",
					"glitch.json", "gloryes.json", "habegnaga.json", "jamaica.json",
					"jawara.json", "jk.json", "loyalty.json", "lunexa.json",
					"luxyra.json", "MONOCROME.json", "monolith.json", "montel.json",
					"mount.anikal.json", "mumbula.json", "nom.obstacle.json", "pika.json",
					"piknik.json", "punspar.json", "revil.json", "runners.json",
					"RYL.json", "SANTUY.json", "SEVENOCEAN.OBSTACLE.json", "shinobi.json",
					"sica.json", "sivoria.json", "soreya.json", "SPECTRAL.json",
					"STARSIX.json", "suna.json", "victory.json"
				}
				_0xBuildFileButtons(_0xFallbackList, "Cadangan aktif (Gagal ambil List.json: " .. tostring(_0xRawList) .. ")")
				return
			end

			local _0xFileNames = _0xDecodeFileNameList(_0xRawList)
			if not _0xFileNames or #_0xFileNames == 0 then
				local _0xFallbackList = {
					"abysalv2.json", "amarta.json", "arunika.json", "asbung.json",
					"asco.json", "astrael.json", "bloodblue.json", "Breesky.json",
					"capt.json", "chy.json", "ciaa.json", "cymora.json",
					"derace.json", "diablorace.json", "dini.json", "dragon.json",
					"Dranix.json", "fiher.json", "gfriend.json", "glacier.json",
					"glitch.json", "gloryes.json", "habegnaga.json", "jamaica.json",
					"jawara.json", "jk.json", "loyalty.json", "lunexa.json",
					"luxyra.json", "MONOCROME.json", "monolith.json", "montel.json",
					"mount.anikal.json", "mumbula.json", "nom.obstacle.json", "pika.json",
					"piknik.json", "punspar.json", "revil.json", "runners.json",
					"RYL.json", "SANTUY.json", "SEVENOCEAN.OBSTACLE.json", "shinobi.json",
					"sica.json", "sivoria.json", "soreya.json", "SPECTRAL.json",
					"STARSIX.json", "suna.json", "victory.json"
				}
				_0xBuildFileButtons(_0xFallbackList, "Cadangan aktif (Format List.json tidak valid)")
				return
			end

			_0xBuildFileButtons(_0xFileNames, nil)
		end)
	end

	_0xBtnRefresh.MouseButton1Click:Connect(function()
		if not _0xEnforceTrialOrKick() then
			_0xRefreshMapList()
		end
	end)

	------------------------------------------------------------------------
	-- SISTEM PEMUTARAN RUTE (REPLAY LOOP — NORMAL SPEED)
	------------------------------------------------------------------------
	local function _0xStartReplay(_0xSrcData, _0xStartIdx)
		if _0xEnforceTrialOrKick() then return end
		_0xReplaySrc = _0xSrcData
		_0xFloatIdx = _0xStartIdx or 1
		_0xReplayIdx = math.floor(_0xFloatIdx + 0.5)
		_0xIsPlaying = true
		_0xIsPaused = false
		_0xBtnPause.Text = "⏸ PAUSE REPLAY"
		_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
		_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)

		task.spawn(function()
			local _0xTargetFPS = 60
			local _0xFrameTime = 1 / _0xTargetFPS
			local _0xAccTime = 0

			while _0xIsPlaying and not _0xTrialExpired do
				while _0xIsPlaying and not _0xTrialExpired and _0xFloatIdx <= #_0xReplaySrc do
					local _0xDT = _0xRunService.Heartbeat:Wait()

					if _0xIsPaused then
						_0xStopReplayAnimations()
						task.wait(0.1)
					else
						_0xAccTime = _0xAccTime + (_0xDT * _0xSpeedMult)

						while _0xAccTime >= _0xFrameTime and _0xIsPlaying and not _0xIsPaused and not _0xTrialExpired and _0xFloatIdx <= #_0xReplaySrc do
							_0xAccTime = _0xAccTime - _0xFrameTime

							local _0xDataIdx = math.clamp(math.floor(_0xFloatIdx + 0.5), 1, #_0xReplaySrc)
							local _0xData = _0xReplaySrc[_0xDataIdx]
							if not _0xRoot or not _0xHumanoid then break end

							pcall(function()
								local _0xRawVel = _0xData.RawVelocity or Vector3.zero
								local _0xCurVel = _0xRoot.AssemblyLinearVelocity
								local _0xSmoothVel = _0xCurVel:Lerp(_0xRawVel, 0.55)
								_0xRoot.AssemblyLinearVelocity = _0xSmoothVel

								local _0xBlendAlpha = math.clamp(0.42 + (math.min(_0xRawVel.Magnitude, 40) / 100), 0.42, 0.78)
								_0xRoot.CFrame = _0xRoot.CFrame:Lerp(_0xData.CFrame, _0xBlendAlpha)

								if _0xData.CurrentState == Enum.HumanoidStateType.Jumping then
									if _0xHumanoid:GetState() ~= Enum.HumanoidStateType.Jumping then
										_0xHumanoid:ChangeState(Enum.HumanoidStateType.Jumping)
									end
								elseif _0xData.CurrentState == Enum.HumanoidStateType.Freefall then
									if _0xHumanoid:GetState() ~= Enum.HumanoidStateType.Freefall then
										_0xHumanoid:ChangeState(Enum.HumanoidStateType.Freefall)
									end
								elseif _0xData.CurrentState == Enum.HumanoidStateType.Running then
									if _0xHumanoid:GetState() ~= Enum.HumanoidStateType.Running then
										_0xHumanoid:ChangeState(Enum.HumanoidStateType.Running)
									end
								end

								if _0xData.Animations and #_0xData.Animations > 0 then
									_0xApplyRecordedAnimations(_0xData.Animations)
								end
							end)

							_0xFloatIdx = _0xFloatIdx + 1.0
							_0xReplayIdx = math.floor(_0xFloatIdx + 0.5)
						end
					end
				end

				if not _0xIsPlaying or _0xTrialExpired then break end

				if _0xIsLoopActive and #_0xReplaySrc > 0 then
					_0xStopReplayAnimations()
					if _0xHasWalkBackToBC(_0xReplaySrc) then
						local _0xResetTriggered = _0xTriggerBasecampReset()
						if _0xResetTriggered then
							_0xStatusLbl.Text = "Status: Memicu Basecamp / Checkpoint..."
							_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 212, 255)
							task.wait(0.8)
						end
					end

					_0xFloatIdx = 1
					_0xReplayIdx = 1
					_0xAccTime = 0
					if _0xRoot then
						_0xRoot.AssemblyLinearVelocity = Vector3.zero
						_0xRoot.CFrame = _0xReplaySrc[1].CFrame
					end
					if _0xHumanoid then _0xHumanoid:ChangeState(Enum.HumanoidStateType.Running) end
					_0xStatusLbl.Text = "Status: Auto Loop Mengulang ke Awal..."
					_0xStatusLbl.TextColor3 = Color3.fromRGB(6, 214, 160)
					task.wait(0.05)
				else
					break
				end
			end

			_0xStopReplayAnimations()
			if not _0xIsPaused and not _0xTrialExpired then
				if _0xHumanoid then _0xHumanoid:ChangeState(Enum.HumanoidStateType.Running) end
				_0xIsPlaying = false
				_0xBtnPause.Text = "⏸ PAUSE REPLAY"
				_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
				_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)
				_0xStatusLbl.Text = "Status: Replay Selesai"
				_0xStatusLbl.TextColor3 = Color3.fromRGB(180, 180, 180)
			end
		end)
	end

	_0xBtnPlay.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() then return end
		if #_0xRecordedData == 0 then
			_0xStatusLbl.Text = "Status: Klik salah satu nama map dulu untuk unduh rute online!"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
			return
		end
		if _0xIsPlaying then
			_0xIsPlaying = false
			task.wait(0.1)
		end
		local _0xStartIdx = _0xFindNearest(_0xRecordedData)
		if _0xRoot then
			_0xRoot.CFrame = _0xRecordedData[_0xStartIdx].CFrame
		end
		task.wait(0.1)
		_0xStatusLbl.Text = "Status: Memutar dari Rute Terdekat (Idx: " .. _0xStartIdx .. ")..."
		_0xStatusLbl.TextColor3 = Color3.fromRGB(6, 214, 160)
		_0xStartReplay(_0xRecordedData, _0xStartIdx)
	end)

	_0xBtnPause.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() or not _0xIsPlaying or #_0xReplaySrc == 0 then return end
		_0xIsPaused = not _0xIsPaused
		if _0xIsPaused then
			_0xStopReplayAnimations()
			_0xBtnPause.Text = "▶ RESUME REPLAY"
			_0xBtnPause.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
			_0xBtnPause.TextColor3 = Color3.fromRGB(15, 15, 20)
			_0xStatusLbl.Text = "Status: Replay Di-Pause"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
		else
			_0xBtnPause.Text = "⏸ PAUSE REPLAY"
			_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
			_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)
			_0xStatusLbl.Text = "Status: Memutar Replay..."
			_0xStatusLbl.TextColor3 = Color3.fromRGB(6, 214, 160)
			local _0xNearest = _0xFindNearest(_0xReplaySrc)
			_0xFloatIdx = _0xNearest
			_0xReplayIdx = _0xNearest
			if _0xRecordedData[_0xNearest] and _0xRoot then
				pcall(function()
					_0xRoot.CFrame = _0xRecordedData[_0xNearest].CFrame
				end)
			end
		end
	end)

	_0xBtnLoop.MouseButton1Click:Connect(function()
		_0xIsLoopActive = not _0xIsLoopActive
		_0xBtnLoop.Text = _0xIsLoopActive and "🔁 AUTO LOOP: [ON]" or "🔁 AUTO LOOP: [OFF]"
		_0xBtnLoop.BackgroundColor3 = _0xIsLoopActive and Color3.fromRGB(114, 9, 183) or Color3.fromRGB(60, 60, 75)
		_0xStatusLbl.Text = _0xIsLoopActive and "Status: Auto Loop Aktif" or "Status: Auto Loop Dimatikan"
		_0xStatusLbl.TextColor3 = _0xIsLoopActive and Color3.fromRGB(114, 9, 183) or Color3.fromRGB(180, 180, 180)
	end)

	_0xBtnFixRun.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() then return end
		_0xIsFixRunActive = not _0xIsFixRunActive
		if _0xIsFixRunActive then
			_0xLockedMoveDir = _0xComputeFlatCharForward()
			_0xBtnFixRun.Text = "🏃 FIX RUN: [ON]"
			_0xBtnFixRun.BackgroundColor3 = Color3.fromRGB(46, 196, 182)
			_0xStatusLbl.Text = "Status: Fix Run Aktif (Arah Karakter)"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(46, 196, 182)
			if _0xHumanoid then
				_0xHumanoid.WalkSpeed = 22
			end
		else
			_0xLockedMoveDir = nil
			_0xBtnFixRun.Text = "🏃 FIX RUN: [OFF]"
			_0xBtnFixRun.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
			_0xStatusLbl.Text = "Status: Fix Run Dimatikan"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(180, 180, 180)
			if _0xHumanoid then
				_0xHumanoid.WalkSpeed = 16
				_0xHumanoid:Move(Vector3.zero, false)
			end
		end
	end)

	local _0xSpeedCycle = { 1.0, 1.25, 1.5, 2.0 }
	local _0xSpeedIdx = 1
	_0xBtnSpeed.MouseButton1Click:Connect(function()
		_0xSpeedIdx = (_0xSpeedIdx % #_0xSpeedCycle) + 1
		_0xSpeedMult = _0xSpeedCycle[_0xSpeedIdx]
		_0xBtnSpeed.Text = "⚡ SPEED: " .. tostring(_0xSpeedMult) .. "x"
	end)

	_0xRenderConn = _0xRunService.RenderStepped:Connect(function()
		if _0xTrialExpired then return end
		if _0xIsFixRunActive and _0xHumanoid and _0xRoot and _0xHumanoid.Health > 0 then
			if not _0xLockedMoveDir or _0xLockedMoveDir.Magnitude < 1e-4 then
				_0xLockedMoveDir = _0xComputeFlatCharForward()
			end
			_0xHumanoid:Move(_0xLockedMoveDir, false)
		end
	end)

	_0xPlayer.CharacterAdded:Connect(function(_0xNC)
		_0xChar = _0xNC
		_0xRoot = _0xChar:WaitForChild("HumanoidRootPart")
		_0xHumanoid = _0xChar:WaitForChild("Humanoid")
		_0xReplayAnimTracks = {}
		_0xHumanoid.Died:Connect(function()
			_0xIsPlaying = false
			_0xIsPaused = false
			_0xStopReplayAnimations()
			_0xBtnPause.Text = "⏸ PAUSE REPLAY"
			_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
			_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)
			_0xIsFixRunActive = false
			_0xLockedMoveDir = nil
			_0xBtnFixRun.Text = "🏃 FIX RUN: [OFF]"
			_0xBtnFixRun.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
		end)
	end)

	_0xRefreshMapList()
end

_0xShowKeyInputGate(_0xStartMotionCore)
