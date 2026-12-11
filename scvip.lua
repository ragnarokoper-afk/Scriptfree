-- [[ MOTION CORE HDRX V3 — RIGHT SIDEBAR UI + FLOATING WIDGETS ]] --
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService("UserInputService")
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

local VIP_TIER_SPEC = {
	id = "VIP",
	prefix = "HDRX-V",
	tierCode = "V09",
	secret = "HDRX_SECRET_VIP_7741_Z",
}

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
-- 0. WAKTU, EXACT KEY MATCH VIP, AUTO-BIND USERID, HANGUS & KICK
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
				return parsed
			end
		end
	end

	local wtOk, wtRes = pcall(function()
		return HttpService:JSONDecode(HttpService:GetAsync("https://worldtimeapi.org/api/timezone/Etc/UTC"))
	end)
	if wtOk and type(wtRes) == "table" and type(wtRes.unixtime) == "number" then
		return wtRes.unixtime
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

local function loadKeyStore()
	if type(isfile) == "function" and type(readfile) == "function" and isfile(BIND_STORE_FILE) then
		local ok, raw = pcall(readfile, BIND_STORE_FILE)
		if ok and type(raw) == "string" then
			local decOk, data = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if decOk and type(data) == "table" then
				return data
			end
		end
	end
	return {}
end

local function saveKeyStore(tbl)
	if type(writefile) == "function" then
		local encOk, encoded = pcall(function()
			return HttpService:JSONEncode(tbl)
		end)
		if encOk and encoded then
			pcall(writefile, BIND_STORE_FILE, encoded)
		end
	end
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
end

local function kickPlayer(message)
	pcall(function()
		player:Kick(message or "\n[HDRX VIP Security]\nWaktu trial habis. Key hangus.")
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
		return false, key, rec.expires_at, rec.user_id, "Key VIP ini sudah HANGUS/TERPAKAI."
	end

	local now = getTrustedUnixTime()
	local expiresAt = parsed.expiresAt
	local remaining = expiresAt - now

	if remaining <= 0 then
		markKeyBurned(key, expiresAt, type(rec) == "table" and rec.user_id or nil)
		return false, key, expiresAt, type(rec) == "table" and rec.user_id or nil, "Waktu key VIP habis! Key HANGUS."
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

	return true, key, expiresAt, boundUid, "[VIP] Aktif @" .. player.Name .. " | Sisa: " .. formatHMS(remaining)
end

------------------------------------------------------------------------
-- 1. MENU INPUT KEY VIP
------------------------------------------------------------------------
local function showKeyInputGate(onSuccess)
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
	header.Text = "HDRX HUB • VIP KEY ACCESS"
	header.TextColor3 = Color3.fromRGB(255, 255, 255)
	header.Font = Enum.Font.GothamBold
	header.TextSize = 10
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = boxFrame

	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -20, 0, 30)
	input.Position = UDim2.new(0, 10, 0, 34)
	input.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
	input.PlaceholderText = "Paste Key VIP di sini..."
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
	btnSubmit.Text = "MASUK MENU VIP"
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

	btnSubmit.MouseButton1Click:Connect(function()
		local valid, key, exp, boundUid, reason = activateAndValidateKey(input.Text)
		if valid then
			activeKey = key
			activeExpiresAt = exp
			activeBoundUid = boundUid
			keyGui:Destroy()
			onSuccess()
		else
			msgLbl.Text = reason
			msgLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
			if reason:find("HANGUS") or reason:find("habis") then
				task.wait(0.8)
				keyGui:Destroy()
				kickPlayer("\n[HDRX VIP Security]\n" .. reason)
			end
		end
	end)
end

------------------------------------------------------------------------
-- 2. SCRIPT UTAMA MOTION CORE HDRX V3 (RIGHT SIDEBAR + FLOATING BOXES)
------------------------------------------------------------------------
local function startMotionCoreV3()
	if makefolder and isfolder and not isfolder(FOLDER_NAME) then
		pcall(makefolder, FOLDER_NAME)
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
	local currentReplayIndex = 1
	local currentReplaySource = {}
	local floatIndex = 1

	local isPatching = false
	local patchStartIndex = 1
	local patcholdData = {}

	local MOVEMENT_THRESHOLD = 0.8
	local MIN_RECORD_DISTANCE = 0.15
	local routeColor = Color3.fromRGB(0, 255, 127)
	local obstacleColor = Color3.fromRGB(255, 38, 38)
	local useSpeedGradient = true
	local averageHorizontalSpeed = 16

	local HABEG_REPLAY_SPEED = 1.15
	local showRoute = true

	-- Challenge Save/Load state
	local challengeMode = "NONE" -- "NONE" | "NO_SAVE_RUN" | "TARGET_FRAME" | "CHECKPOINT_SAVE"
	local challengeTargetFrames = 120
	local challengeSaveCount = 0
	local challengeLoadCount = 0

	local screenGui
	local floatingLayer
	local trialLabel
	local infoLabel
	local challengeStatusLbl
	local heartbeatConn
	local renderConn
	local recordLoopConn
	local replayAnimTracks = {}
	local floatingRegistry = {}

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
			stopReplayAnimations()
			clearVisualRoute()
			pcall(function()
				if humanoid then humanoid.WalkSpeed = 16 end
			end)
			markKeyBurned(activeKey, activeExpiresAt, activeBoundUid)
			if recordLoopConn then recordLoopConn:Disconnect() end
			if heartbeatConn then heartbeatConn:Disconnect() end
			if renderConn then renderConn:Disconnect() end
			if screenGui and screenGui.Parent then screenGui:Destroy() end
			kickPlayer("\n[HDRX VIP Security]\nWaktu key VIP telah habis.\nKey sudah HANGUS.")
			return true
		end
		return false
	end

	if enforceTrialOrKick() then return end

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

	--------------------------------------------------------------------
	-- ROOT SCREENGUI & FLOATING LAYER (KOTAK KECIL DRAGGABLE)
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
		box.Size = UDim2.new(0, 56, 0, 44)
		box.Position = UDim2.new(0.03, (defaultFloatOffset % 4) * 62, 0.22, math.floor(defaultFloatOffset / 4) * 50)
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
	-- MAIN FRAME ALA SCREENSHOT (SIDEBAR KANAN + KONTEN KIRI)
	--------------------------------------------------------------------
	local mainFrame = Instance.new("Frame")
	mainFrame.Size = UDim2.new(0, 456, 0, 314)
	mainFrame.Position = UDim2.new(0.5, -228, 0.22, 0)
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
	title.Text = "HDRX HUB • MOTION CORE V3"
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
	restoreBtn.Text = "BUKA HDRX HUB"
	restoreBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	restoreBtn.Font = Enum.Font.GothamBold
	restoreBtn.TextSize = 9
	restoreBtn.BorderSizePixel = 0
	restoreBtn.Visible = false
	restoreBtn.Parent = screenGui
	Instance.new("UICorner", restoreBtn).CornerRadius = UDim.new(0, 7)
	makeDraggable(restoreBtn, restoreBtn)

	-- AREA KONTEN DI SEBELAH KIRI
	local contentContainer = Instance.new("Frame")
	contentContainer.Size = UDim2.new(1, -138, 1, -40)
	contentContainer.Position = UDim2.new(0, 8, 0, 36)
	contentContainer.BackgroundTransparency = 1
	contentContainer.Parent = mainFrame

	-- SIDEBAR NAVIGASI DI SEBELAH KANAN (SESUAI REQUEST)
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
		"SET WARNA",
	}

	local tabButtons = {}
	local tabPages = {}

	local function createScrollTab(canvasHeight)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, 0, 1, 0)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 4
		scroll.CanvasSize = UDim2.new(1, 0, 0, canvasHeight or 320)
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.ScrollBarImageColor3 = Color3.fromRGB(56, 189, 248)
		scroll.Visible = false
		scroll.Parent = contentContainer
		return scroll
	end

	local pageRecorder   = createScrollTab(310)
	local pagePengaturan = createScrollTab(270)
	local pageSaveLoad   = createScrollTab(450)
	local pageFixBug     = createScrollTab(240)
	local pageTeleport   = createScrollTab(260)
	local pageSetWarna   = createScrollTab(260)

	local orderedPages = {
		pageRecorder,
		pagePengaturan,
		pageSaveLoad,
		pageFixBug,
		pageTeleport,
		pageSetWarna,
	}

	local function switchTab(idx)
		for i, btn in ipairs(tabButtons) do
			if i == idx then
				btn.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				btn.BackgroundColor3 = Color3.fromRGB(32, 37, 49)
				btn.TextColor3 = Color3.fromRGB(185, 195, 210)
			end
		end
		for i, page in ipairs(orderedPages) do
			page.Visible = (i == idx)
		end
	end

	for i, name in ipairs(tabNames) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -10, 0, 26)
		btn.Position = UDim2.new(0, 5, 0, 5 + (i - 1) * 30)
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
	-- TAB 1: RECORDER (RECORD, REPLAY, PAUSE, STEPBACK, MIRAGE, SLOT + FLOATING)
	--------------------------------------------------------------------
	local btnRecord   = createActionButton(pageRecorder, "RECORD GERAKAN", Color3.fromRGB(239, 68, 68), 6, 4, 252, 26)
	local floatRecord = createFloatToggleBtn(pageRecorder, 6, 260, function(state)
		local entry = createFloatingBox("rec", isRecording and "STOP\nREC" or "REC", Color3.fromRGB(239, 68, 68), function()
			btnRecord.MouseButton1Click:Fire()
		end)
		entry.box.Visible = state
	end)

	local btnReplay   = createActionButton(pageRecorder, "REPLAY RUTE", Color3.fromRGB(16, 185, 129), 36, 4, 252, 26)
	local floatReplay = createFloatToggleBtn(pageRecorder, 36, 260, function(state)
		local entry = createFloatingBox("replay", "REPLAY", Color3.fromRGB(16, 185, 129), function()
			btnReplay.MouseButton1Click:Fire()
		end)
		entry.box.Visible = state
	end)

	local btnPause   = createActionButton(pageRecorder, "PAUSE / RESUME", Color3.fromRGB(245, 158, 11), 66, 4, 252, 26)
	local floatPause = createFloatToggleBtn(pageRecorder, 66, 260, function(state)
		local entry = createFloatingBox("pause", "PAUSE", Color3.fromRGB(245, 158, 11), function()
			btnPause.MouseButton1Click:Fire()
		end)
		entry.box.Visible = state
	end)

	local btnStepback   = createActionButton(pageRecorder, "STEPBACK (-45 FRAME)", Color3.fromRGB(14, 165, 233), 96, 4, 252, 26)
	local floatStepback = createFloatToggleBtn(pageRecorder, 96, 260, function(state)
		local entry = createFloatingBox("stepback", "STEP\nBACK", Color3.fromRGB(14, 165, 233), function()
			btnStepback.MouseButton1Click:Fire()
		end)
		entry.box.Visible = state
	end)

	local btnMirage   = createActionButton(pageRecorder, "MIRAGE (GABUNG ALL SLOT)", Color3.fromRGB(139, 92, 246), 126, 4, 252, 26)
	local floatMirage = createFloatToggleBtn(pageRecorder, 126, 260, function(state)
		local entry = createFloatingBox("mirage", "MIRAGE", Color3.fromRGB(139, 92, 246), function()
			btnMirage.MouseButton1Click:Fire()
		end)
		entry.box.Visible = state
	end)

	local slotInfoLbl = Instance.new("TextLabel")
	slotInfoLbl.Size = UDim2.new(0, 300, 0, 18)
	slotInfoLbl.Position = UDim2.new(0, 4, 0, 156)
	slotInfoLbl.BackgroundTransparency = 1
	slotInfoLbl.Text = "SLOT AKTIF: 1 / 1"
	slotInfoLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
	slotInfoLbl.Font = Enum.Font.GothamBold
	slotInfoLbl.TextSize = 8
	slotInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
	slotInfoLbl.Parent = pageRecorder

	local btnAddSlot  = createActionButton(pageRecorder, "+ SLOT", Color3.fromRGB(59, 130, 246), 176, 4, 82, 24)
	local btnNextSlot = createActionButton(pageRecorder, "GANTI SLOT", Color3.fromRGB(14, 165, 233), 176, 90, 84, 24)
	local btnDelSlot  = createActionButton(pageRecorder, "HAPUS SLOT", Color3.fromRGB(220, 38, 38), 176, 178, 78, 24)
	local floatSlot   = createFloatToggleBtn(pageRecorder, 176, 260, function(state)
		local entry = createFloatingBox("slot", "SLOT\nNEXT", Color3.fromRGB(59, 130, 246), function()
			btnNextSlot.MouseButton1Click:Fire()
		end)
		entry.box.Visible = state
	end)

	--------------------------------------------------------------------
	-- TAB 2: PENGATURAN (SPEED + FLOATING, VISUAL RUTE, LOOP, INFO)
	--------------------------------------------------------------------
	local speedTitleLbl = Instance.new("TextLabel")
	speedTitleLbl.Size = UDim2.new(0, 300, 0, 18)
	speedTitleLbl.Position = UDim2.new(0, 4, 0, 6)
	speedTitleLbl.BackgroundTransparency = 1
	speedTitleLbl.Text = "REPLAY SPEED (HABEGGER / UDARA)"
	speedTitleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	speedTitleLbl.Font = Enum.Font.GothamBold
	speedTitleLbl.TextSize = 8
	speedTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	speedTitleLbl.Parent = pagePengaturan

	local habegInputBox = Instance.new("TextBox")
	habegInputBox.Size = UDim2.new(0, 252, 0, 26)
	habegInputBox.Position = UDim2.new(0, 4, 0, 26)
	habegInputBox.BackgroundColor3 = Color3.fromRGB(28, 33, 44)
	habegInputBox.TextColor3 = Color3.fromRGB(52, 211, 153)
	habegInputBox.PlaceholderText = "Speed (contoh: 1.15)"
	habegInputBox.Text = "1.15"
	habegInputBox.Font = Enum.Font.GothamBold
	habegInputBox.TextSize = 9
	habegInputBox.ClearTextOnFocus = false
	habegInputBox.Parent = pagePengaturan
	Instance.new("UICorner", habegInputBox).CornerRadius = UDim.new(0, 5)

	local speedPresets = { 1.0, 1.15, 1.35, 1.5 }
	local speedPresetIdx = 2

	local floatSpeed = createFloatToggleBtn(pagePengaturan, 26, 260, function(state)
		local entry = createFloatingBox("speed", "SPD\n" .. tostring(HABEG_REPLAY_SPEED), Color3.fromRGB(52, 211, 153), function()
			speedPresetIdx = (speedPresetIdx % #speedPresets) + 1
			HABEG_REPLAY_SPEED = speedPresets[speedPresetIdx]
			habegInputBox.Text = tostring(HABEG_REPLAY_SPEED)
			if floatingRegistry["speed"] then
				floatingRegistry["speed"].label.Text = "SPD\n" .. tostring(HABEG_REPLAY_SPEED)
			end
		end)
		entry.box.Visible = state
	end)

	local btnVisual = createActionButton(pagePengaturan, "VISUAL RUTE: [ON]", Color3.fromRGB(51, 65, 85), 58, 4, 146, 26)
	local btnLoop   = createActionButton(pagePengaturan, "AUTO LOOP: [OFF]", Color3.fromRGB(51, 65, 85), 58, 156, 148, 26)

	local btnCekInfo = createActionButton(pagePengaturan, "CEK WAKTU & UID", Color3.fromRGB(234, 179, 8), 90, 4, 300, 24)
	btnCekInfo.TextColor3 = Color3.fromRGB(15, 23, 42)

	local configInfoLbl = Instance.new("TextLabel")
	configInfoLbl.Size = UDim2.new(0, 300, 0, 56)
	configInfoLbl.Position = UDim2.new(0, 4, 0, 120)
	configInfoLbl.BackgroundTransparency = 1
	configInfoLbl.Text = "@" .. player.Name .. " | UID: " .. tostring(player.UserId)
	configInfoLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	configInfoLbl.Font = Enum.Font.Gotham
	configInfoLbl.TextSize = 8
	configInfoLbl.TextWrapped = true
	configInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
	configInfoLbl.Parent = pagePengaturan

	--------------------------------------------------------------------
	-- TAB 3: SAVE/LOAD (LOAD, SAVE, PILIHAN MAP JSON, TANTANGAN SAVE/LOAD)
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
	fileListFrame.Size = UDim2.new(0, 300, 0, 86)
	fileListFrame.Position = UDim2.new(0, 4, 0, 114)
	fileListFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 35)
	fileListFrame.BorderSizePixel = 0
	fileListFrame.CanvasSize = UDim2.new(1, 0, 0, 0)
	fileListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	fileListFrame.ScrollBarThickness = 4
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

	-- TANTANGAN SAVE & LOAD
	local challengeLbl = Instance.new("TextLabel")
	challengeLbl.Size = UDim2.new(0, 300, 0, 18)
	challengeLbl.Position = UDim2.new(0, 4, 0, 204)
	challengeLbl.BackgroundTransparency = 1
	challengeLbl.Text = "TANTANGAN SAVE & LOAD:"
	challengeLbl.TextColor3 = Color3.fromRGB(250, 204, 21)
	challengeLbl.Font = Enum.Font.GothamBold
	challengeLbl.TextSize = 8
	challengeLbl.TextXAlignment = Enum.TextXAlignment.Left
	challengeLbl.Parent = pageSaveLoad

	local btnChalNoSave = createActionButton(pageSaveLoad, "TANTANGAN: NO-SAVE RUN", Color3.fromRGB(185, 28, 28), 224, 4, 147, 22)
	local btnChalTarget = createActionButton(pageSaveLoad, "TANTANGAN: 120 FRAME", Color3.fromRGB(79, 70, 229), 224, 157, 147, 22)
	local btnChalCP     = createActionButton(pageSaveLoad, "TANTANGAN: MAX 2 SAVE/LOAD", Color3.fromRGB(15, 118, 110), 250, 4, 300, 22)

	challengeStatusLbl = Instance.new("TextLabel")
	challengeStatusLbl.Size = UDim2.new(0, 300, 0, 36)
	challengeStatusLbl.Position = UDim2.new(0, 4, 0, 276)
	challengeStatusLbl.BackgroundTransparency = 1
	challengeStatusLbl.Text = "Mode Tantangan: BEBAS (Save: 0 | Load: 0)"
	challengeStatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
	challengeStatusLbl.Font = Enum.Font.Gotham
	challengeStatusLbl.TextSize = 8
	challengeStatusLbl.TextWrapped = true
	challengeStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	challengeStatusLbl.Parent = pageSaveLoad

	infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(0, 300, 0, 38)
	infoLabel.Position = UDim2.new(0, 4, 0, 314)
	infoLabel.BackgroundTransparency = 1
	infoLabel.Text = "Pilih map JSON atau simpan/muat file."
	infoLabel.TextColor3 = Color3.fromRGB(148, 163, 184)
	infoLabel.Font = Enum.Font.Gotham
	infoLabel.TextSize = 8
	infoLabel.TextWrapped = true
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.Parent = pageSaveLoad

	local function refreshChallengeLabel()
		if not challengeStatusLbl then return end
		if challengeMode == "NO_SAVE_RUN" then
			challengeStatusLbl.Text = "Tantangan NO-SAVE AKTIF: Save & Load dikunci! Rekam sampai STOP."
		elseif challengeMode == "TARGET_FRAME" then
			challengeStatusLbl.Text = "Tantangan " .. tostring(challengeTargetFrames) .. " FRAME: Frame saat ini " .. tostring(#recordedData) .. "/" .. tostring(challengeTargetFrames)
		elseif challengeMode == "CHECKPOINT_SAVE" then
			challengeStatusLbl.Text = "Tantangan MAX 2 SAVE/LOAD: Save=" .. tostring(challengeSaveCount) .. "/2 | Load=" .. tostring(challengeLoadCount) .. "/2"
		else
			challengeStatusLbl.Text = "Mode Tantangan: BEBAS (Save: " .. tostring(challengeSaveCount) .. " | Load: " .. tostring(challengeLoadCount) .. ")"
		end
	end

	--------------------------------------------------------------------
	-- TAB 4: FIX BUG (FIX RUN, PEMOTONG/MENGGANTI RUTE, RESET TOTAL)
	--------------------------------------------------------------------
	local btnFixRun     = createActionButton(pageFixBug, "FIX RUN: [OFF]", Color3.fromRGB(51, 65, 85), 8, 4, 300, 28)
	local btnCutReplace = createActionButton(pageFixBug, "POTONG / GANTI RUTE (DARI TITIK TERDEKAT)", Color3.fromRGB(234, 88, 12), 42, 4, 300, 28)
	local btnResetTotal = createActionButton(pageFixBug, "RESET TOTAL DATA & RUTE", Color3.fromRGB(220, 38, 38), 76, 4, 300, 28)

	local fixBugDesc = Instance.new("TextLabel")
	fixBugDesc.Size = UDim2.new(0, 300, 0, 72)
	fixBugDesc.Position = UDim2.new(0, 4, 0, 110)
	fixBugDesc.BackgroundTransparency = 1
	fixBugDesc.Text = "• FIX RUN: Gerak lurus aman ke arah kamera tanpa bug vektor nol.\n• POTONG / GANTI RUTE: Potong sisa rute setelah posisi terdekat lalu rekam pengganti, klik STOP & STABILKAN untuk menyambung.\n• RESET TOTAL: Bersihkan seluruh slot & rute visual."
	fixBugDesc.TextColor3 = Color3.fromRGB(148, 163, 184)
	fixBugDesc.Font = Enum.Font.Gotham
	fixBugDesc.TextSize = 8
	fixBugDesc.TextWrapped = true
	fixBugDesc.TextXAlignment = Enum.TextXAlignment.Left
	fixBugDesc.Parent = pageFixBug

	--------------------------------------------------------------------
	-- TAB 5: TELEPORT (KE AWAL, KE SEMUA PLAYER 1 SERVER BARENG, KE TITIK AKHIR)
	--------------------------------------------------------------------
	local btnTpStart   = createActionButton(pageTeleport, "TELEPORT KE AWAL RUTE", Color3.fromRGB(14, 165, 233), 8, 4, 300, 28)
	local btnTpEnd     = createActionButton(pageTeleport, "TELEPORT KE TITIK AKHIR RUTE", Color3.fromRGB(16, 185, 129), 42, 4, 300, 28)
	local btnTpAllPlr  = createActionButton(pageTeleport, "TELEPORT KE SEMUA PLAYER (1 SERVER BARENG)", Color3.fromRGB(139, 92, 246), 76, 4, 300, 28)

	local tpStatusLbl = Instance.new("TextLabel")
	tpStatusLbl.Size = UDim2.new(0, 300, 0, 66)
	tpStatusLbl.Position = UDim2.new(0, 4, 0, 110)
	tpStatusLbl.BackgroundTransparency = 1
	tpStatusLbl.Text = "Siap teleport ke awal, akhir rute, atau berurutan ke semua player di server."
	tpStatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	tpStatusLbl.Font = Enum.Font.Gotham
	tpStatusLbl.TextSize = 8
	tpStatusLbl.TextWrapped = true
	tpStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	tpStatusLbl.Parent = pageTeleport

	--------------------------------------------------------------------
	-- TAB 6: SET WARNA
	--------------------------------------------------------------------
	local colorLbl = Instance.new("TextLabel")
	colorLbl.Size = UDim2.new(0, 300, 0, 18)
	colorLbl.Position = UDim2.new(0, 4, 0, 6)
	colorLbl.BackgroundTransparency = 1
	colorLbl.Text = "PILIH WARNA RUTE & MENU"
	colorLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	colorLbl.Font = Enum.Font.GothamBold
	colorLbl.TextSize = 8
	colorLbl.TextXAlignment = Enum.TextXAlignment.Left
	colorLbl.Parent = pageSetWarna

	local palette = {
		{ name = "HIJAU NEON", col = Color3.fromRGB(0, 255, 127) },
		{ name = "CYAN BIRU", col = Color3.fromRGB(56, 189, 248) },
		{ name = "UNGU NEON", col = Color3.fromRGB(168, 85, 247) },
		{ name = "PINK / MERAH", col = Color3.fromRGB(244, 63, 94) },
		{ name = "KUNING EMAS", col = Color3.fromRGB(250, 204, 21) },
		{ name = "PUTIH BERSIH", col = Color3.fromRGB(248, 250, 252) },
	}

	for idx, item in ipairs(palette) do
		local colIdx = (idx - 1) % 2
		local rowIdx = math.floor((idx - 1) / 2)
		local pBtn = createActionButton(
			pageSetWarna,
			item.name,
			item.col,
			28 + rowIdx * 32,
			4 + colIdx * 154,
			146,
			26
		)
		pBtn.TextColor3 = Color3.fromRGB(15, 23, 42)
		pBtn.MouseButton1Click:Connect(function()
			if enforceTrialOrKick() then return end
			routeColor = item.col
			neonStroke.Color = item.col
			for _, entry in pairs(floatingRegistry) do
				if entry.stroke then
					entry.stroke.Color = item.col
				end
			end
			if #recordedData >= 2 then
				runRouteAndSpeedAnalysis(recordedData)
			end
		end)
	end

	local btnSpeedMode = createActionButton(pageSetWarna, "MODE WARNA: SPEED GRADIENT [ON]", Color3.fromRGB(30, 41, 59), 128, 4, 300, 26)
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
	local function updateSlotUI()
		slotInfoLbl.Text = "SLOT AKTIF: " .. tostring(activeSlotIndex) .. " / " .. tostring(#recordingSlots) .. " | FRAME: " .. tostring(#recordedData)
		refreshChallengeLabel()
	end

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

	local function canExecuteLoad()
		if challengeMode == "NO_SAVE_RUN" then
			if infoLabel then
				infoLabel.Text = "Terkunci oleh Tantangan NO-SAVE RUN!"
				infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return false
		end
		if challengeMode == "CHECKPOINT_SAVE" and challengeLoadCount >= 2 then
			if infoLabel then
				infoLabel.Text = "Batas 2x LOAD pada tantangan tercapai!"
				infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return false
		end
		return true
	end

	local function canExecuteSave()
		if challengeMode == "NO_SAVE_RUN" then
			if infoLabel then
				infoLabel.Text = "Terkunci oleh Tantangan NO-SAVE RUN!"
				infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return false
		end
		if challengeMode == "CHECKPOINT_SAVE" and challengeSaveCount >= 2 then
			if infoLabel then
				infoLabel.Text = "Batas 2x SAVE pada tantangan tercapai!"
				infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
			end
			return false
		end
		return true
	end

	local function loadFileByPath(filePath, dispName)
		if enforceTrialOrKick() or not canExecuteLoad() then return end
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
			challengeLoadCount = challengeLoadCount + 1
			fileNameBox.Text = tostring(dispName)
			refreshChallengeLabel()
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
			fb.Size = UDim2.new(1, 0, 0, 22)
			fb.BackgroundColor3 = Color3.fromRGB(30, 36, 48)
			fb.Text = "JSON: " .. disp
			fb.TextColor3 = Color3.fromRGB(226, 232, 240)
			fb.Font = Enum.Font.Gotham
			fb.TextSize = 8
			fb.TextXAlignment = Enum.TextXAlignment.Left
			fb.Parent = fileListFrame
			Instance.new("UICorner", fb).CornerRadius = UDim.new(0, 4)
			table.insert(fileEntries, { name = disp, button = fb })

			fb.MouseButton1Click:Connect(function()
				if enforceTrialOrKick() or isFetchingMap or not canExecuteLoad() then return end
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
							challengeLoadCount = challengeLoadCount + 1
							fileNameBox.Text = tostring(disp)
							refreshChallengeLabel()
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
					fb.Size = UDim2.new(1, 0, 0, 22)
					fb.BackgroundColor3 = Color3.fromRGB(24, 42, 38)
					fb.Text = "LOKAL: " .. disp
					fb.TextColor3 = Color3.fromRGB(167, 243, 208)
					fb.Font = Enum.Font.Gotham
					fb.TextSize = 8
					fb.TextXAlignment = Enum.TextXAlignment.Left
					fb.Parent = fileListFrame
					Instance.new("UICorner", fb).CornerRadius = UDim.new(0, 4)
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

		humanoid.Died:Connect(function()
			isRecording = false
			isPlaying = false
			isPaused = false
			isRollingBack = false
			isPatching = false
			isFixRunActive = false
			stopReplayAnimations()
			btnRecord.Text = "RECORD GERAKAN"
			btnPause.Text = "PAUSE / RESUME"
			btnFixRun.Text = "FIX RUN: [OFF]"
			btnFixRun.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
		end)
	end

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

			if challengeMode == "TARGET_FRAME" and #recordedData >= challengeTargetFrames then
				isRecording = false
				btnRecord.Text = "RECORD GERAKAN"
				if infoLabel then
					infoLabel.Text = "Tantangan " .. tostring(challengeTargetFrames) .. " FRAME selesai!"
					infoLabel.TextColor3 = Color3.fromRGB(52, 211, 153)
				end
			end

			updateSlotUI()
		end
	end)

	local function startReplayLoop(sourceData, startIndex)
		if enforceTrialOrKick() then return end
		currentReplaySource = sourceData
		floatIndex = startIndex or 1
		currentReplayIndex = math.floor(floatIndex + 0.5)
		isPlaying = true
		isPaused = false
		btnPause.Text = "PAUSE"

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
					else
						accumulatedTime = accumulatedTime + deltaTime

						while accumulatedTime >= FRAME_TIME and isPlaying and not isPaused and not trialExpired and floatIndex <= #currentReplaySource do
							accumulatedTime = accumulatedTime - FRAME_TIME

							local dataIndex = math.clamp(math.floor(floatIndex + 0.5), 1, #currentReplaySource)
							local data = currentReplaySource[dataIndex]
							if not rootPart or not humanoid then break end

							pcall(function()
								local rawVel = data.RawVelocity or Vector3.zero
								local currentVel = rootPart.AssemblyLinearVelocity
								rootPart.AssemblyLinearVelocity = currentVel:Lerp(rawVel, 0.55)

								local blendAlpha = math.clamp(0.42 + (math.min(rawVel.Magnitude, 40) / 100), 0.42, 0.78)
								rootPart.CFrame = rootPart.CFrame:Lerp(data.CFrame, blendAlpha)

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

								if data.Animations and #data.Animations > 0 then
									applyRecordedAnimations(data.Animations)
								end
							end)

							local isAerialTrick = (data.CurrentState == Enum.HumanoidStateType.Jumping or data.CurrentState == Enum.HumanoidStateType.Freefall)
							local speedStep = (isAerialTrick and HABEG_REPLAY_SPEED > 1.0) and HABEG_REPLAY_SPEED or 1.0

							floatIndex = floatIndex + speedStep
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
				btnPause.Text = "PAUSE / RESUME"
			end
		end)
	end

	--------------------------------------------------------------------
	-- KONEKSI TOMBOL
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
		stopReplayAnimations()
		clearVisualRoute()
		if humanoid then humanoid.WalkSpeed = 16 end
		if recordLoopConn then recordLoopConn:Disconnect() end
		if heartbeatConn then heartbeatConn:Disconnect() end
		if renderConn then renderConn:Disconnect() end
		screenGui:Destroy()
	end)

	btnRecord.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording then
			isRecording = false
			btnRecord.Text = "RECORD GERAKAN"
			recordingSlots[activeSlotIndex] = recordedData
			if #recordedData >= 2 then
				runRouteAndSpeedAnalysis(recordedData)
			end
			updateSlotUI()
			if floatingRegistry["rec"] then
				floatingRegistry["rec"].label.Text = "REC"
			end
			return
		end
		if isPlaying or isRollingBack or isPatching then return end
		isRecording = true
		btnRecord.Text = "● STOP REKAMAN"
		if floatingRegistry["rec"] then
			floatingRegistry["rec"].label.Text = "STOP\nREC"
		end
	end)

	btnReplay.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isRollingBack or #recordedData == 0 then return end
		if isPlaying then isPlaying = false; task.wait(0.1) end
		local nearestIdx = findNearestFrameIndex(recordedData)
		pcall(function()
			rootPart.CFrame = recordedData[nearestIdx].CFrame
		end)
		task.wait(0.1)
		startReplayLoop(recordedData, nearestIdx)
	end)

	btnPause.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if not isPlaying or #currentReplaySource == 0 then return end
		isPaused = not isPaused
		if isPaused then
			btnPause.Text = "RESUME (NEAREST)"
			stopReplayAnimations()
		else
			btnPause.Text = "PAUSE"
			local nearestIdx = findNearestFrameIndex(currentReplaySource)
			floatIndex = nearestIdx
			currentReplayIndex = nearestIdx
			if recordedData[nearestIdx] then
				pcall(function()
					rootPart.CFrame = recordedData[nearestIdx].CFrame
				end)
			end
		end
	end)

	btnStepback.MouseButton1Click:Connect(function()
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
		if #recordedData > 0 then
			pcall(function()
				rootPart.CFrame = recordedData[#recordedData].CFrame
			end)
		end
		updateSlotUI()
		isRollingBack = false
	end)

	btnMirage.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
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

		if isPlaying then isPlaying = false; task.wait(0.1) end
		local nearestIdx = findNearestFrameIndex(recordedData)
		startReplayLoop(recordedData, nearestIdx)
	end)

	btnAddSlot.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying then return end
		table.insert(recordingSlots, {})
		activeSlotIndex = #recordingSlots
		recordedData = recordingSlots[activeSlotIndex]
		clearVisualRoute()
		updateSlotUI()
	end)

	btnNextSlot.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or #recordingSlots == 0 then return end
		activeSlotIndex = (activeSlotIndex % #recordingSlots) + 1
		recordedData = recordingSlots[activeSlotIndex] or {}
		clearVisualRoute()
		if #recordedData > 0 then runRouteAndSpeedAnalysis(recordedData) end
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

	habegInputBox.FocusLost:Connect(function()
		local val = tonumber(habegInputBox.Text)
		if val and val > 0 then
			HABEG_REPLAY_SPEED = val
			habegInputBox.Text = tostring(val)
			if floatingRegistry["speed"] then
				floatingRegistry["speed"].label.Text = "SPD\n" .. tostring(HABEG_REPLAY_SPEED)
			end
		else
			habegInputBox.Text = tostring(HABEG_REPLAY_SPEED)
		end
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
			.. "\nAkun: @" .. player.Name .. " | UID: " .. tostring(uid)
	end)

	btnSaveFile.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() or not canExecuteSave() then return end
		if #recordingSlots == 0 then return end
		local name = fileNameBox.Text ~= "" and fileNameBox.Text or ("MotionCore_" .. os.date("%H-%M-%S"))
		local encoded = serializeSlots(recordingSlots)
		if writefile then
			pcall(writefile, FOLDER_NAME .. "/" .. name .. ".json", encoded)
			challengeSaveCount = challengeSaveCount + 1
			refreshChallengeLabel()
			refreshFileListUI(false)
			if infoLabel then
				infoLabel.Text = "Tersimpan: [" .. name .. ".json]"
				infoLabel.TextColor3 = Color3.fromRGB(52, 211, 153)
			end
		end
	end)

	btnLoadFile.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() or not canExecuteLoad() then return end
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
		if enforceTrialOrKick() or not canExecuteLoad() then return end
		local encoded = fileNameBox.Text
		local success, decoded = pcall(function() return HttpService:JSONDecode(encoded) end)
		if success and loadDecodedSlotsIntoSession(decoded, "Import kode berhasil!") then
			challengeLoadCount = challengeLoadCount + 1
			refreshChallengeLabel()
		elseif infoLabel then
			infoLabel.Text = "Kode share JSON tidak valid!"
			infoLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
		end
	end)

	btnChalNoSave.MouseButton1Click:Connect(function()
		challengeMode = (challengeMode == "NO_SAVE_RUN") and "NONE" or "NO_SAVE_RUN"
		refreshChallengeLabel()
	end)

	btnChalTarget.MouseButton1Click:Connect(function()
		challengeMode = (challengeMode == "TARGET_FRAME") and "NONE" or "TARGET_FRAME"
		refreshChallengeLabel()
	end)

	btnChalCP.MouseButton1Click:Connect(function()
		challengeMode = (challengeMode == "CHECKPOINT_SAVE") and "NONE" or "CHECKPOINT_SAVE"
		refreshChallengeLabel()
	end)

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

	btnResetTotal.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying then return end
		recordingSlots = { {} }
		activeSlotIndex = 1
		recordedData = recordingSlots[1]
		challengeSaveCount = 0
		challengeLoadCount = 0
		challengeMode = "NONE"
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

	btnTpAllPlr.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		task.spawn(function()
			local targets = {}
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
					table.insert(targets, plr)
				end
			end
			if #targets == 0 then
				tpStatusLbl.Text = "Tidak ada player lain di server ini."
				return
			end
			for idx, targetPlr in ipairs(targets) do
				if enforceTrialOrKick() then return end
				local targetRoot = targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart")
				if rootPart and targetRoot then
					pcall(function()
						rootPart.CFrame = targetRoot.CFrame + Vector3.new(0, 2.5, 0)
					end)
					tpStatusLbl.Text = "TP Server (" .. tostring(idx) .. "/" .. tostring(#targets) .. "): @" .. targetPlr.Name
				end
				task.wait(0.35)
			end
			tpStatusLbl.Text = "Selesai teleport ke semua player (" .. tostring(#targets) .. ") di server."
		end)
	end)

	local countdownAcc = 0
	heartbeatConn = RunService.Heartbeat:Connect(function(dt)
		countdownAcc = countdownAcc + (dt or 0)
		if countdownAcc >= 1 then
			countdownAcc = 0
			enforceTrialOrKick()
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

	table.insert(recordingSlots, {})
	updateSlotUI()
	refreshFileListUI(true)
end

showKeyInputGate(startMotionCoreV3)
