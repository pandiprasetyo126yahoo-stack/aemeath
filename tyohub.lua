-- ==============================================================================
-- TYO HUB V3 (AEMEATH WUTHERING WAVES EDITION) | NO-KEY & MULTI-DEVICE
-- MAP: MOUNT SOREYA UPDATE (EXTREME POTATO & MINIMAL RENDER DISTANCE)
-- + AUTO TRADE (RARITY PRIORITY + DEDUPE + READY/CONFIRM/ACCEPT)
-- + NO AUTO-RECONNECT (AFK SAFE) + CLEAN LOOPS/CONNS/FPS/UI
-- ==============================================================================
if not game:IsLoaded() then
	game.Loaded:Wait()
end

getgenv().TyoHubRunId = (getgenv().TyoHubRunId or 0) + 1
local HUB_RUN_ID = getgenv().TyoHubRunId

if type(getgenv().TyoHubCleanup) == "function" then
	pcall(getgenv().TyoHubCleanup)
end

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UIS = game:GetService("UserInputService")
local Stats = game:GetService("Stats")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

------------------------------------------------------------------
-- CONNECTION & LIFECYCLE MANAGER
------------------------------------------------------------------
local Connections = {}
local function TrackConn(conn)
	if conn then
		table.insert(Connections, conn)
	end
	return conn
end

local function IsAlive()
	return getgenv().TyoHubRunId == HUB_RUN_ID
end

getgenv().TyoHubCleanup = function()
	getgenv().AutoFishingEventRunning = false
	getgenv().SmartAutoFishTpEnabled = false
	getgenv().AutoSellRunning = false
	getgenv().AutoSummitRunning = false
	getgenv().LoopSpotEnabled = false
	getgenv().AutoDetectCoreEvent = false
	getgenv().FishLoopId = (getgenv().FishLoopId or 0) + 1
	getgenv().SummitLoopId = (getgenv().SummitLoopId or 0) + 1

	for i = #Connections, 1, -1 do
		local c = Connections[i]
		Connections[i] = nil
		pcall(function()
			if c and c.Connected then
				c:Disconnect()
			end
		end)
	end

	pcall(function()
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.PlatformStand = false end
	end)
end

------------------------------------------------------------------
-- STAT TRACKER GLOBAL VARIABLES
------------------------------------------------------------------
getgenv().TotalFishCaught = getgenv().TotalFishCaught or 0
getgenv().SessionStartTime = getgenv().SessionStartTime or os.time()

------------------------------------------------------------------
-- CONFIGURATION & FILE SAVE SYSTEM
------------------------------------------------------------------
local SAFE_NAME = tostring(LocalPlayer.UserId or LocalPlayer.Name)
local CONFIG_FILE = "AemeathHubV3_Config_" .. SAFE_NAME .. ".json"

local SPOT_NAMES = {
	"Spot Mancing Jembatan",
	"Spot Mancing Core",
	"Spot Mancing Ikan Anomali",
	"Spot Mancing Danau"
}

getgenv().TyoConfig = {
	BiteDelay = "0.5",
	TapDelay = "0.12",
	MinigameMode = "Legit",
	SelectedSpot = "Spot Mancing Jembatan",
	AutoSellTimer = "5",
	WebhookEnabled = false,
	WebhookUrl = "",
	SelectedTradeTarget = "",
	AutoSaveEnabled = true,
	AutoLoadEnabled = true,
	ShowCoordUnderTitle = false,
	AutoReadyTrade = true,
	AutoConfirmTrade = true,
	AutoAcceptTrade = true,
	AutoAddAllFishTrade = false,
	SpotLoopConfig = {
		["Spot Mancing Jembatan"] = { Enabled = false, Timer = "10" },
		["Spot Mancing Core"] = { Enabled = false, Timer = "10" },
		["Spot Mancing Ikan Anomali"] = { Enabled = false, Timer = "10" },
		["Spot Mancing Danau"] = { Enabled = false, Timer = "10" }
	}
}

getgenv().SpotLoopConfig = getgenv().TyoConfig.SpotLoopConfig

local function EnsureSpotLoopDefaults()
	if type(getgenv().SpotLoopConfig) ~= "table" then
		getgenv().SpotLoopConfig = {}
	end
	for _, sName in ipairs(SPOT_NAMES) do
		local entry = getgenv().SpotLoopConfig[sName]
		if type(entry) ~= "table" then
			getgenv().SpotLoopConfig[sName] = { Enabled = false, Timer = "10" }
		else
			entry.Enabled = entry.Enabled == true
			entry.Timer = tostring(entry.Timer or "10")
		end
	end
	getgenv().TyoConfig.SpotLoopConfig = getgenv().SpotLoopConfig
end

local function SaveConfig()
	pcall(function()
		if writefile and getgenv().TyoConfig.AutoSaveEnabled then
			getgenv().TyoConfig.SelectedSpot = getgenv().SelectedFishingSpot or getgenv().TyoConfig.SelectedSpot
			local data = HttpService:JSONEncode(getgenv().TyoConfig)
			writefile(CONFIG_FILE, data)
		end
	end)
end

local function LoadConfig()
	pcall(function()
		if readfile and isfile and isfile(CONFIG_FILE) then
			local content = readfile(CONFIG_FILE)
			local success, data = pcall(function() return HttpService:JSONDecode(content) end)
			if success and type(data) == "table" then
				for k, v in pairs(data) do
					if getgenv().TyoConfig[k] ~= nil then
						getgenv().TyoConfig[k] = v
					end
				end
				getgenv().SpotLoopConfig = getgenv().TyoConfig.SpotLoopConfig
				EnsureSpotLoopDefaults()

				if getgenv().TyoConfig.SelectedSpot then
					getgenv().SelectedFishingSpot = getgenv().TyoConfig.SelectedSpot
				end
			end
		end
	end)
end

EnsureSpotLoopDefaults()
if getgenv().TyoConfig.AutoLoadEnabled then
	LoadConfig()
end

task.spawn(function()
	while IsAlive() do
		task.wait(30)
		if not IsAlive() then break end
		if getgenv().TyoConfig and getgenv().TyoConfig.AutoSaveEnabled then
			SaveConfig()
		end
	end
end)

local function ResetConfig()
	pcall(function()
		getgenv().TyoConfig = {
			BiteDelay = "0.5",
			TapDelay = "0.12",
			MinigameMode = "Legit",
			SelectedSpot = "Spot Mancing Jembatan",
			AutoSellTimer = "5",
			WebhookEnabled = false,
			WebhookUrl = "",
			SelectedTradeTarget = "",
			AutoSaveEnabled = true,
			AutoLoadEnabled = true,
			ShowCoordUnderTitle = false,
			AutoReadyTrade = true,
			AutoConfirmTrade = true,
			AutoAcceptTrade = true,
			AutoAddAllFishTrade = false,
			SpotLoopConfig = {
				["Spot Mancing Jembatan"] = { Enabled = false, Timer = "10" },
				["Spot Mancing Core"] = { Enabled = false, Timer = "10" },
				["Spot Mancing Ikan Anomali"] = { Enabled = false, Timer = "10" },
				["Spot Mancing Danau"] = { Enabled = false, Timer = "10" }
			}
		}
		getgenv().SpotLoopConfig = getgenv().TyoConfig.SpotLoopConfig
		EnsureSpotLoopDefaults()
		getgenv().SelectedFishingSpot = "Spot Mancing Jembatan"
		if delfile and isfile and isfile(CONFIG_FILE) then
			delfile(CONFIG_FILE)
		end
	end)
end

------------------------------------------------------------------
-- DISCORD WEBHOOK SYSTEM
------------------------------------------------------------------
local function GetHttpRequestFunc()
	return (syn and syn.request) or (http and http.request) or request or (fluxus and fluxus.request)
end

local function SendServerWideWebhook(playerName, catchType, position)
	pcall(function()
		if not getgenv().TyoConfig.WebhookEnabled then return end
		local url = getgenv().TyoConfig.WebhookUrl
		if not url or url == "" or not string.find(url, "api/webhooks") then return end

		local typeLower = string.lower(tostring(catchType))
		local targetPlayer = tostring(playerName or "Unknown Player")

		if string.find(typeLower, "secret") or string.find(typeLower, "forgotten") or string.find(typeLower, "core") or string.find(typeLower, "catch") or string.find(typeLower, "aether") then
			local requestFunc = GetHttpRequestFunc()
			if not requestFunc then return end

			local embedTitle = "👑 Aemeath Wuthering Waves Hub V3 - Mount Soreya Rare Catch Tracker!"
			local alertContent = string.format("@everyone 🚨 **%s Berhasil Mendapatkan Tangkapan Langka!**", targetPlayer)
			local embedColor = 10040319

			if string.find(typeLower, "core") or string.find(typeLower, "aether") then
				alertContent = string.format("@everyone ⚡ **%s Mendapatkan Item Spesial / Aether Material!**", targetPlayer)
				embedTitle = "💎 Aemeath Wuthering Waves Hub V3 - Mount Soreya Event Tracker!"
				embedColor = 16776960
			end

			local posStr = position and string.format("%.1f, %.1f, %.1f", position.X, position.Y, position.Z) or "N/A"

			local data = {
				["content"] = alertContent,
				["embeds"] = {
					{
						["title"] = embedTitle,
						["description"] = string.format("Pemain **%s** di dalam server Mount Soreya baru saja mendapatkan item spesial!", targetPlayer),
						["color"] = embedColor,
						["fields"] = {
							{ ["name"] = "👤 Nama Player", ["value"] = targetPlayer, ["inline"] = true },
							{ ["name"] = "🎯 Tipe Tangkapan", ["value"] = tostring(catchType), ["inline"] = true },
							{ ["name"] = "📍 Koordinat", ["value"] = posStr, ["inline"] = true }
						},
						["footer"] = { ["text"] = "Aemeath Wuthering Waves Edition • Monitor" },
						["timestamp"] = os.date("!%Y-%m-%dT%H:%M:%SZ")
					}
				}
			}

			requestFunc({
				Url = url,
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = HttpService:JSONEncode(data)
			})
		end
	end)
end

task.spawn(function()
	pcall(function()
		local CutsceneBroadcastRemote = ReplicatedStorage:FindFirstChild("CutsceneBroadcast")
		if CutsceneBroadcastRemote and CutsceneBroadcastRemote:IsA("RemoteEvent") then
			TrackConn(CutsceneBroadcastRemote.OnClientEvent:Connect(function(catchType, position, targetPlayer)
				if not IsAlive() then return end
				local playerName = targetPlayer and targetPlayer.Name or "Unknown Player"
				SendServerWideWebhook(playerName, catchType, position)
			end))
		end
	end)
end)

------------------------------------------------------------------
-- REAL-TIME CATCH MONITOR & STATS COUNTER
------------------------------------------------------------------
local hookedRemotes = {}
local function ProcessNotifyClient(actionType)
	if not IsAlive() then return end
	if actionType == "GotFish" then
		pcall(function()
			getgenv().TotalFishCaught = (getgenv().TotalFishCaught or 0) + 1
		end)
	end
end

local function AttachNotifyHook(remote)
	if remote and remote:IsA("RemoteEvent") and not hookedRemotes[remote] then
		hookedRemotes[remote] = true
		TrackConn(remote.OnClientEvent:Connect(ProcessNotifyClient))
	end
end

local function ScanContainerForNotify(container)
	if not container then return end
	for _, v in ipairs(container:GetDescendants()) do
		if v:IsA("RemoteEvent") and v.Name == "NotifyClient" then
			AttachNotifyHook(v)
		end
	end
end

local function ListenToFishCatch()
	pcall(function()
		ScanContainerForNotify(ReplicatedStorage)
		TrackConn(ReplicatedStorage.DescendantAdded:Connect(function(v)
			if not IsAlive() then return end
			if v:IsA("RemoteEvent") and v.Name == "NotifyClient" then
				AttachNotifyHook(v)
			end
		end))
		local function ScanCharacter(char)
			if not char then return end
			ScanContainerForNotify(char)
			TrackConn(char.DescendantAdded:Connect(function(v)
				if not IsAlive() then return end
				if v:IsA("RemoteEvent") and v.Name == "NotifyClient" then
					AttachNotifyHook(v)
				end
			end))
		end
		if LocalPlayer.Character then ScanCharacter(LocalPlayer.Character) end
		TrackConn(LocalPlayer.CharacterAdded:Connect(function(char)
			if IsAlive() then ScanCharacter(char) end
		end))
	end)
end

task.spawn(function()
	task.wait(1)
	if IsAlive() then ListenToFishCatch() end
end)

----------------------------------------------------
-- AUTO EQUIP ROD SYSTEM
----------------------------------------------------
local function AutoEquipRod()
	pcall(function()
		local character = LocalPlayer.Character
		if not character then return end

		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") and (string.find(string.lower(child.Name), "rod") or string.find(string.lower(child.Name), "pancing")) then
				return
			end
		end

		local backpack = LocalPlayer:FindFirstChild("Backpack")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if backpack and humanoid then
			for _, item in ipairs(backpack:GetChildren()) do
				if item:IsA("Tool") then
					local itemName = string.lower(item.Name)
					if string.find(itemName, "rod") or string.find(itemName, "pancing") then
						humanoid:EquipTool(item)
						break
					end
				end
			end
		end
	end)
end

------------------------------------------------------------------
-- HELPER: AUTO FISHING & TAP CLICKER
------------------------------------------------------------------
local function EnableGameAutoFishing(state)
	if state == nil then state = true end
	local fired = false
	pcall(function()
		local mancing = ReplicatedStorage:FindFirstChild("Remote") and ReplicatedStorage.Remote:FindFirstChild("Mancing")
		local r = mancing and (mancing:FindFirstChild("Auto") or mancing:FindFirstChild("AutoFishing"))
		if r and r:IsA("RemoteEvent") then
			r:FireServer(state)
			fired = true
		end
	end)
	return fired
end

local function ClickGameAutoButton()
	pcall(function()
		local hub = PlayerGui:FindFirstChild("TyoHub")
		for _, v in ipairs(PlayerGui:GetDescendants()) do
			if (v:IsA("TextButton") or v:IsA("ImageButton")) and not (hub and v:IsDescendantOf(hub)) then
				local n = string.lower(v.Name)
				local t = v:IsA("TextButton") and string.lower(v.Text) or ""
				if string.find(n, "auto") or string.find(t, "auto") then
					if firesignal then
						firesignal(v.MouseButton1Click)
						firesignal(v.Activated)
					elseif getconnections then
						for _, c in ipairs(getconnections(v.MouseButton1Click)) do c:Fire() end
					end
					return
				end
			end
		end
	end)
end

local function PerformTapClicker()
	local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
	if isMobile then
		pcall(function()
			local char = LocalPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool then tool:Activate() end
		end)
		return
	end

	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
	local mousePos = UIS:GetMouseLocation()
	local pos = (mousePos.X > 0 and mousePos.Y > 0) and mousePos or Vector2.new(vp.X * 0.5, vp.Y * 0.5)

	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
		task.wait(0.02)
		VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
	end)
end

------------------------------------------------------------------
-- ANTI-AFK (NO AUTO-RECONNECT)
------------------------------------------------------------------
getgenv().AntiAFKRunning = true

local function TriggerAntiAFKPulse()
	if not IsAlive() or not getgenv().AntiAFKRunning then return end
	pcall(function()
		VirtualUser:CaptureController()
		local cam = Workspace.CurrentCamera
		local cf = cam and cam.CFrame or CFrame.new()
		VirtualUser:SetKeyDown("0x77")
		task.wait(0.04)
		VirtualUser:SetKeyUp("0x77")
		if cam then
			cam.CFrame = cf
		end
	end)
end

TrackConn(LocalPlayer.Idled:Connect(function()
	if not IsAlive() or not getgenv().AntiAFKRunning then return end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new(0, 0), Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame or CFrame.new())
	end)
end))

task.spawn(function()
	while IsAlive() do
		task.wait(50)
		if not IsAlive() then break end
		if getgenv().AntiAFKRunning then
			TriggerAntiAFKPulse()
		end
	end
end)

-- GLOBAL STATES
getgenv().AutoFishingEventRunning = false
getgenv().BiteDelayInput = getgenv().TyoConfig.BiteDelay
getgenv().SelectedFishingSpot = getgenv().TyoConfig.SelectedSpot
getgenv().AutoSellRunning = false
getgenv().AutoSellTimerInput = getgenv().TyoConfig.AutoSellTimer
getgenv().AutoGalatamaRunning = true
getgenv().AutoSummitRunning = false
getgenv().AutoDetectCoreEvent = false
getgenv().LoopSpotEnabled = false
getgenv().HighJumpRunning = false
getgenv().JumpPowerValue = 100

task.spawn(function()
	while IsAlive() do
		if getgenv().AutoGalatamaRunning then
			pcall(function()
				local galatamaRemote = ReplicatedStorage:FindFirstChild("Remote")
					and ReplicatedStorage.Remote:FindFirstChild("Glatama")
					and ReplicatedStorage.Remote.Glatama:FindFirstChild("Ikut")
				if galatamaRemote then
					galatamaRemote:InvokeServer()
				end
			end)
		end
		task.wait(10)
	end
end)

local FishingSpots = {
	["Spot Mancing Jembatan"] = CFrame.new(-6783.74756, 1322.81006, -9757.34473, 0.0899723172, -9.34088291e-08, 0.995944262, 1.76120434e-08, 1, 9.21981638e-08, -0.995944262, 9.24533072e-09, 0.0899723172),
	["Spot Mancing Core"] = CFrame.new(-9069.33887, 1250.32092, -6510.3374, 0.99812746, -7.96398965e-08, -0.0611686334, 8.05492206e-08, 1, 1.24000188e-08, 0.0611686334, -1.73038845e-08, 0.99812746),
	["Spot Mancing Ikan Anomali"] = CFrame.new(-8199.52832, 1238.83752, -6278.13135, -0.999144316, 1.1644854e-08, -0.0413601957, 1.63464247e-08, 1, -1.13335595e-07, 0.0413601957, -1.13914709e-07, -0.999144316),
	["Spot Mancing Danau"] = CFrame.new(-9545.5, 873.5, -10379.8)
}
local NpcSellCFrame = CFrame.new(-7066.7, 1310.7, -9584.8)

local function GetEquippedRod()
	local char = LocalPlayer.Character
	if not char then return nil end
	local rod = char:FindFirstChild("Withering Rod")
	if rod then return rod end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") and c:FindFirstChild("Mechanics") then return c end
	end
	return nil
end

------------------------------------------------------------------
-- ROD SETTINGS
------------------------------------------------------------------
local OriginalRodValues = {}
local function OptimizeRodSettings()
	pcall(function()
		local rod = GetEquippedRod()
		local s = rod and rod:FindFirstChild("Mechanics") and rod.Mechanics:FindFirstChild("Settings")
		if not s then return end
		local t = s:FindFirstChild("Time_before_getfish")
		if t then
			if OriginalRodValues[t] == nil then OriginalRodValues[t] = t.Value end
			t.Value = 0.05
		end
		local m = s:FindFirstChild("EnableMiniGame")
		if m then
			if OriginalRodValues[m] == nil then OriginalRodValues[m] = m.Value end
			m.Value = false
		end
	end)
end

local function RestoreRodSettings()
	pcall(function()
		for inst, val in pairs(OriginalRodValues) do
			if inst and inst.Parent then inst.Value = val end
			OriginalRodValues[inst] = nil
		end
		local rod = GetEquippedRod()
		local s = rod and rod:FindFirstChild("Mechanics") and rod.Mechanics:FindFirstChild("Settings")
		local m = s and s:FindFirstChild("EnableMiniGame")
		if m then m.Value = true end
	end)
end

------------------------------------------------------------------
-- AUTO FISHING
------------------------------------------------------------------
local function RunAutoFishCycle(remoteFolder)
	pcall(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		OptimizeRodSettings()

		remoteFolder.CastEvent:FireServer(true)
		task.wait(0.05)
		remoteFolder.CastEvent:FireServer(false, 100, hrp.CFrame.LookVector)

		local hooked = false
		local conn = remoteFolder.NotifyClient.OnClientEvent:Connect(function(actionType)
			if actionType == "Bite" or actionType == "Hook" then hooked = true end
		end)

		local start = tick()
		while not hooked and IsAlive() and getgenv().AutoFishingEventRunning
			and getgenv().TyoConfig.MinigameMode == "Instant" do
			if tick() - start > 8 then break end
			task.wait(0.05)
		end
		if conn then conn:Disconnect() end

		if hooked and IsAlive() and getgenv().AutoFishingEventRunning
			and getgenv().TyoConfig.MinigameMode == "Instant" then
			task.wait(tonumber(getgenv().TyoConfig.BiteDelay) or 0.5)
			if getgenv().TyoConfig.MinigameMode ~= "Instant" then return end

			local tandaSeruRemote = remoteFolder:FindFirstChild("TandaSeruBersama")
			if tandaSeruRemote then
				local color1 = Color3.fromRGB(23, 255, 151)
				local color2 = Color3.fromRGB(20, 20, 20)
				local seq = ColorSequence.new({
					ColorSequenceKeypoint.new(0, color1),
					ColorSequenceKeypoint.new(1, color1)
				})
				tandaSeruRemote:FireServer(color1, color2, seq, 1.5)
			end

			task.wait(0.1)
			if getgenv().TyoConfig.MinigameMode ~= "Instant" then return end
			remoteFolder.MiniGame:FireServer(true)
			task.wait(0.3)
		end
	end)
end

getgenv().FishLoopId = 0
local function StartFishingLoop()
	getgenv().FishLoopId = getgenv().FishLoopId + 1
	local myId = getgenv().FishLoopId
	task.spawn(function()
		local lastAuto, clickedGui, restored = 0, false, false
		while IsAlive() and getgenv().AutoFishingEventRunning and getgenv().FishLoopId == myId do
			local mode = getgenv().TyoConfig.MinigameMode or "Legit"
			AutoEquipRod()
			if mode == "Legit" then
				if not restored then
					restored = true
					RestoreRodSettings()
					lastAuto = 0
				end
				if tick() - lastAuto > 10 then
					lastAuto = tick()
					local viaRemote = EnableGameAutoFishing(true)
					if not viaRemote and not clickedGui then
						clickedGui = true
						ClickGameAutoButton()
					end
				end
				PerformTapClicker()
				task.wait(math.max(tonumber(getgenv().TyoConfig.TapDelay) or 0.12, 0.04))
			else
				restored = false
				pcall(function()
					local rod = GetEquippedRod()
					local rf = rod and rod:FindFirstChild("Mechanics") and rod.Mechanics:FindFirstChild("Remotes")
					if rf then RunAutoFishCycle(rf) else task.wait(1) end
				end)
				task.wait(0.1)
			end
		end
		if IsAlive() and getgenv().FishLoopId == myId and (getgenv().TyoConfig.MinigameMode or "Legit") == "Legit" then
			EnableGameAutoFishing(false)
		end
	end)
end

local function TriggerSellToNpc()
	pcall(function()
		local character = LocalPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		local currentSpotCFrame = hrp.CFrame
		hrp.CFrame = NpcSellCFrame + Vector3.new(0, 5, 0)
		task.wait(0.8)
		local mancing = ReplicatedStorage:FindFirstChild("Remote") and ReplicatedStorage.Remote:FindFirstChild("Mancing")
		local jualSemua = mancing and mancing:FindFirstChild("JualSemua")
		if jualSemua then jualSemua:InvokeServer() end
		task.wait(0.8)
		if IsAlive() and getgenv().AutoFishingEventRunning and hrp.Parent then
			hrp.CFrame = currentSpotCFrame
		end
	end)
end

------------------------------------------------------------------
-- INVENTORY & AUTO TRADE UTILITIES (FIXED MULTI-TRADE + RARITY)
------------------------------------------------------------------
local TradeSessionActive = false
local LastAddBatchTime = 0
local TradeAddCooldown = 1.5
local MaxItemsPerTrade = math.huge -- ganti mis. 9 jika game membatasi slot
local AddedTradeUUIDs = {}
local SessionAddedCount = 0
local LastTradeInvSnapshot = ""

local function ResetTradeCache()
	table.clear(AddedTradeUUIDs)
	LastTradeInvSnapshot = ""
	LastAddBatchTime = 0
	SessionAddedCount = 0
end

local function NormalizeRarity(r)
	r = string.lower(tostring(r or ""))
	r = string.gsub(r, "^%s*(.-)%s*$", "%1")
	return r
end

local RarityPriority = {
	["aether"] = 9,
	["forgotten"] = 8,
	["secret"] = 7,
	["mythical"] = 6,
	["legendary"] = 5,
	["epic"] = 4,
	["rare"] = 3,
	["uncommon"] = 2,
	["common"] = 1
}

local function GetServerFishData()
	local fishDataList = {}
	pcall(function()
		local ambilSemuaRemote = ReplicatedStorage:FindFirstChild("Remote")
			and ReplicatedStorage.Remote:FindFirstChild("Inventaris")
			and ReplicatedStorage.Remote.Inventaris:FindFirstChild("AmbilSemua")
		if ambilSemuaRemote then
			local ok, res = pcall(function() return {ambilSemuaRemote:InvokeServer()} end)
			if ok and type(res) == "table" and type(res[1]) == "table" then
				for _, fish in ipairs(res[1]) do
					if type(fish) == "table" then
						local uid = fish.uid or fish.UUID or fish.id or fish.Id
						if uid then
							table.insert(fishDataList, {
								UUID = tostring(uid),
								Name = tostring(fish.nama or fish.Name or ""),
								Rarity = NormalizeRarity(fish.rarity or fish.Rarity or ""),
								Mutation = tostring(fish.mutasi or fish.Mutation or ""),
								IsFavorited = (fish.favorit or fish.IsFavorit or fish.IsFavorite) == true
							})
						end
					end
				end
			end
		end
	end)
	return fishDataList
end

local function GetTradeRemote(actionName)
	local res = nil
	pcall(function()
		local tradeFolder = ReplicatedStorage:FindFirstChild("Remote") and ReplicatedStorage.Remote:FindFirstChild("Trade")
		if tradeFolder then
			res = tradeFolder:FindFirstChild(actionName)
		end
	end)
	return res
end

local function IsTradeWindowOpen()
	local open = false
	pcall(function()
		local hub = PlayerGui:FindFirstChild("TyoHub")
		for _, g in ipairs(PlayerGui:GetDescendants()) do
			if (g:IsA("Frame") or g:IsA("ScrollingFrame")) and g.Visible and not (hub and g:IsDescendantOf(hub)) then
				local n = string.lower(g.Name)
				local sizeOk = (g.AbsoluteSize.X >= 180 and g.AbsoluteSize.Y >= 140)
				if sizeOk and string.find(n, "trade") and (string.find(n, "main") or string.find(n, "window") or string.find(n, "frame") or string.find(n, "ui")) then
					open = true
					break
				end
			end
		end
	end)
	return open
end

local function BuildTradeableSnapshot(list)
	local ids = {}
	for _, f in ipairs(list) do
		if not f.IsFavorited then
			table.insert(ids, f.UUID)
		end
	end
	table.sort(ids)
	return table.concat(ids, "|")
end

local function SafeFireOrInvoke(remote, ...)
	if not remote then return false end
	local args = { ... }
	local ok = pcall(function()
		if remote:IsA("RemoteEvent") then
			remote:FireServer(table.unpack(args))
		elseif remote:IsA("RemoteFunction") then
			remote:InvokeServer(table.unpack(args))
		end
	end)
	return ok
end

local function AutoAddAllFishToTrade(force)
	local tradeRemote = GetTradeRemote("AddItem") or GetTradeRemote("AddFish") or GetTradeRemote("TambahItem")
	if not tradeRemote then return end

	local serverData = GetServerFishData()
	if #serverData == 0 then
		ResetTradeCache()
		return
	end

	local snap = BuildTradeableSnapshot(serverData)
	if snap ~= LastTradeInvSnapshot then
		table.clear(AddedTradeUUIDs)
		LastTradeInvSnapshot = snap
	end

	table.sort(serverData, function(a, b)
		local rankA = RarityPriority[a.Rarity] or 0
		local rankB = RarityPriority[b.Rarity] or 0
		if rankA ~= rankB then
			return rankA > rankB
		end
		return a.UUID < b.UUID
	end)

	local addedCount = 0
	for _, fish in ipairs(serverData) do
		if not IsAlive() or SessionAddedCount >= MaxItemsPerTrade then
			break
		end
		if not fish.IsFavorited and (force or not AddedTradeUUIDs[fish.UUID]) then
			if SafeFireOrInvoke(tradeRemote, fish.UUID) then
				AddedTradeUUIDs[fish.UUID] = true
				SessionAddedCount += 1
				addedCount += 1
				task.wait(0.12)
			end
		end
	end

	if addedCount > 0 then
		LastAddBatchTime = tick()
	end
end

local function SendTradeRequestToTarget()
	pcall(function()
		local targetName = getgenv().TyoConfig.SelectedTradeTarget
		if not targetName or targetName == "" then return end
		local targetPlayer = Players:FindFirstChild(targetName)
		if targetPlayer then
			local reqRemote = GetTradeRemote("Request") or GetTradeRemote("SendRequest") or GetTradeRemote("KirimRequest")
			SafeFireOrInvoke(reqRemote, targetPlayer)
		end
	end)
end

local function ClickGuiButtonByName(targetNames)
	pcall(function()
		local hub = PlayerGui:FindFirstChild("TyoHub")
		for _, guiObj in ipairs(PlayerGui:GetDescendants()) do
			if (guiObj:IsA("TextButton") or guiObj:IsA("ImageButton")) and guiObj.Visible and not (hub and guiObj:IsDescendantOf(hub)) then
				local textVal = guiObj:IsA("TextButton") and string.lower(guiObj.Text) or ""
				local nameVal = string.lower(guiObj.Name)
				for _, tName in ipairs(targetNames) do
					local targetLower = string.lower(tName)
					if string.find(textVal, targetLower) or string.find(nameVal, targetLower) then
						if firesignal then
							firesignal(guiObj.MouseButton1Click)
							firesignal(guiObj.Activated)
						elseif getconnections then
							for _, c in ipairs(getconnections(guiObj.MouseButton1Click)) do c:Fire() end
						end
						return
					end
				end
			end
		end
	end)
end

task.spawn(function()
	local lastReadyConfirmTick = 0
	local lastReadyFiredAt = 0
	local readyToConfirmGap = 0.4

	while IsAlive() do
		local cfg = getgenv().TyoConfig
		if type(cfg) == "table" then
			local isOpen = IsTradeWindowOpen()

			-- Deteksi transisi trade ke-2, ke-3, dst.
			if isOpen and not TradeSessionActive then
				TradeSessionActive = true
				ResetTradeCache()
				lastReadyConfirmTick = 0
				lastReadyFiredAt = 0
				task.wait(0.35)
			elseif not isOpen and TradeSessionActive then
				TradeSessionActive = false
				ResetTradeCache()
				lastReadyConfirmTick = 0
				lastReadyFiredAt = 0
			end

			if cfg.AutoAddAllFishTrade and isOpen and (tick() - LastAddBatchTime >= TradeAddCooldown) then
				AutoAddAllFishToTrade(false)
			end

			-- Auto Siap & Auto Confirm aktif terus tiap 2 detik (Siap dulu -> Confirm)
			local now = tick()
			if isOpen and (cfg.AutoReadyTrade or cfg.AutoConfirmTrade) and (now - lastReadyConfirmTick >= 2) then
				lastReadyConfirmTick = now

				if cfg.AutoReadyTrade then
					pcall(function() ClickGuiButtonByName({ "siap", "ready" }) end)
					local readyRemote = GetTradeRemote("Ready") or GetTradeRemote("Siap") or GetTradeRemote("SetReady")
					SafeFireOrInvoke(readyRemote, true)
					lastReadyFiredAt = tick()
				end

				if cfg.AutoConfirmTrade then
					if cfg.AutoReadyTrade and lastReadyFiredAt > 0 then
						local waitLeft = readyToConfirmGap - (tick() - lastReadyFiredAt)
						if waitLeft > 0 then
							task.wait(waitLeft)
						end
					end
					pcall(function() ClickGuiButtonByName({ "konfirmasi", "confirm", "ok", "yes" }) end)
					local confirmRemote = GetTradeRemote("Confirm") or GetTradeRemote("Konfirmasi") or GetTradeRemote("SetConfirm")
					SafeFireOrInvoke(confirmRemote)
				end
			end

			if cfg.AutoAcceptTrade then
				pcall(function() ClickGuiButtonByName({ "terima", "accept", "yes" }) end)
				local acceptRemote = GetTradeRemote("Accept") or GetTradeRemote("TerimaTrade")
				SafeFireOrInvoke(acceptRemote)
			end
		end
		task.wait(0.5)
	end
end)

----------------------------------------------------
-- GUI SETUP
----------------------------------------------------
pcall(function()
	local oldGui = PlayerGui:FindFirstChild("TyoHub")
	if oldGui then oldGui:Destroy() end
end)

local Gui = Instance.new("ScreenGui")
Gui.Name = "TyoHub"
Gui.Parent = PlayerGui
Gui.ResetOnSpawn = false
Gui.DisplayOrder = 2147483647

local function MakeDraggable(guiObject, handleObject)
	handleObject = handleObject or guiObject
	local dragging = false
	local dragInput = nil
	local dragStart = Vector3.zero
	local startPos = UDim2.new()
	local isClick = true
	local clickTimeStart = 0

	local function update(input)
		local delta = input.Position - dragStart
		if delta.Magnitude > 6 then
			isClick = false
		end
		local uiScale = guiObject:FindFirstChildOfClass("UIScale")
		local s = uiScale and uiScale.Scale or 1
		guiObject.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + (delta.X / s),
			startPos.Y.Scale, startPos.Y.Offset + (delta.Y / s)
		)
	end

	TrackConn(handleObject.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			isClick = true
			clickTimeStart = tick()
			dragStart = input.Position
			startPos = guiObject.Position

			TrackConn(input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end))
		end
	end))

	TrackConn(handleObject.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end))

	TrackConn(UIS.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			update(input)
		end
	end))

	return function()
		return isClick and (tick() - clickTimeStart < 0.35)
	end
end

local TitleCoordFrame = Instance.new("Frame")
TitleCoordFrame.Name = "TitleCoordHud"
TitleCoordFrame.Parent = Gui
TitleCoordFrame.Size = UDim2.new(0, 178, 0, 22)
TitleCoordFrame.Position = UDim2.new(0.5, -18, 0, 56)
TitleCoordFrame.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
TitleCoordFrame.BackgroundTransparency = 0.15
TitleCoordFrame.BorderSizePixel = 0
TitleCoordFrame.Visible = (getgenv().TyoConfig.ShowCoordUnderTitle == true)
TitleCoordFrame.ZIndex = 2147483640

local tcfCorner = Instance.new("UICorner")
tcfCorner.CornerRadius = UDim.new(0, 6)
tcfCorner.Parent = TitleCoordFrame

local tcfStroke = Instance.new("UIStroke")
tcfStroke.Parent = TitleCoordFrame
tcfStroke.Color = Color3.fromRGB(80, 150, 255)
tcfStroke.Thickness = 1

local TitleCoordLabel = Instance.new("TextLabel")
TitleCoordLabel.Parent = TitleCoordFrame
TitleCoordLabel.Size = UDim2.new(1, -8, 1, 0)
TitleCoordLabel.Position = UDim2.new(0, 4, 0, 0)
TitleCoordLabel.BackgroundTransparency = 1
TitleCoordLabel.Text = "📍 0.0, 0.0, 0.0"
TitleCoordLabel.TextColor3 = Color3.fromRGB(80, 255, 200)
TitleCoordLabel.Font = Enum.Font.GothamBold
TitleCoordLabel.TextSize = 10
TitleCoordLabel.ZIndex = 2147483641

MakeDraggable(TitleCoordFrame, TitleCoordLabel)

task.spawn(function()
	while IsAlive() do
		if TitleCoordFrame.Visible then
			pcall(function()
				local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local p = hrp.Position
					TitleCoordLabel.Text = string.format("📍 %.1f, %.1f, %.1f", p.X, p.Y, p.Z)
				else
					TitleCoordLabel.Text = "📍 Menunggu Karakter..."
				end
			end)
		end
		task.wait(0.2)
	end
end)

local Main = Instance.new("ImageLabel")
Main.Parent = Gui
Main.Visible = true
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Size = UDim2.new(0, 560, 0, 330)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.Image = "rbxassetid://106191671617535"
Main.ImageTransparency = 0.35
Main.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
Main.ScaleType = Enum.ScaleType.Crop
Main.ClipsDescendants = true
Main.ZIndex = 10

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Parent = Main
MainStroke.Color = Color3.fromRGB(80, 150, 255)
MainStroke.Thickness = 1.5

local MainScale = Instance.new("UIScale")
MainScale.Parent = Main

local CameraViewportConn = nil
local function UpdateUIScale()
	if not IsAlive() then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then return end
	MainScale.Scale = math.clamp(math.min((vp.X * 0.88) / 560, (vp.Y * 0.85) / 330), 0.45, 1.15)
end

local function BindCameraViewport()
	if CameraViewportConn then
		CameraViewportConn:Disconnect()
		CameraViewportConn = nil
	end
	local cam = Workspace.CurrentCamera
	if cam then
		CameraViewportConn = TrackConn(cam:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateUIScale))
	end
	UpdateUIScale()
end

BindCameraViewport()
TrackConn(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(BindCameraViewport))

local TopBar = Instance.new("Frame")
TopBar.Parent = Main
TopBar.Size = UDim2.new(1, 0, 0, 35)
TopBar.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
TopBar.ZIndex = 11

local TopCorner = Instance.new("UICorner")
TopCorner.CornerRadius = UDim.new(0, 10)
TopCorner.Parent = TopBar

MakeDraggable(Main, TopBar)

local HubTitle = Instance.new("TextLabel")
HubTitle.Parent = TopBar
HubTitle.Position = UDim2.new(0, 14, 0, 0)
HubTitle.Size = UDim2.new(0, 220, 1, 0)
HubTitle.BackgroundTransparency = 1
HubTitle.Text = "AEMEATH HUB <font color='#50A0FF'>V3</font>"
HubTitle.RichText = true
HubTitle.Font = Enum.Font.GothamBold
HubTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
HubTitle.TextSize = 14
HubTitle.TextXAlignment = Enum.TextXAlignment.Left
HubTitle.ZIndex = 12

local ControlsFrame = Instance.new("Frame")
ControlsFrame.Parent = TopBar
ControlsFrame.Size = UDim2.new(0, 62, 1, 0)
ControlsFrame.Position = UDim2.new(1, -68, 0, 0)
ControlsFrame.BackgroundTransparency = 1
ControlsFrame.ZIndex = 12

local ControlLayout = Instance.new("UIListLayout")
ControlLayout.Parent = ControlsFrame
ControlLayout.FillDirection = Enum.FillDirection.Horizontal
ControlLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
ControlLayout.VerticalAlignment = Enum.VerticalAlignment.Center
ControlLayout.Padding = UDim.new(0, 5)

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Parent = ControlsFrame
MinimizeBtn.Size = UDim2.new(0, 24, 0, 24)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(28, 38, 56)
MinimizeBtn.Text = "-"
MinimizeBtn.TextColor3 = Color3.fromRGB(210, 225, 240)
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 14
MinimizeBtn.ZIndex = 13

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = MinimizeBtn

local CloseBtn = Instance.new("TextButton")
CloseBtn.Parent = ControlsFrame
CloseBtn.Size = UDim2.new(0, 24, 0, 24)
CloseBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 80)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 11
CloseBtn.ZIndex = 13

local clsCorner = Instance.new("UICorner")
clsCorner.CornerRadius = UDim.new(0, 6)
clsCorner.Parent = CloseBtn

TrackConn(CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end))

local PingLabel = Instance.new("TextLabel")
PingLabel.Parent = TopBar
PingLabel.Size = UDim2.new(0, 110, 1, 0)
PingLabel.Position = UDim2.new(1, -184, 0, 0)
PingLabel.BackgroundTransparency = 1
PingLabel.Text = "📡 Ping: ... ms"
PingLabel.TextColor3 = Color3.fromRGB(80, 255, 200)
PingLabel.Font = Enum.Font.GothamBold
PingLabel.TextSize = 11
PingLabel.TextXAlignment = Enum.TextXAlignment.Right
PingLabel.ZIndex = 12

task.spawn(function()
	while IsAlive() do
		pcall(function()
			local pingVal = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
			PingLabel.Text = "📡 Ping: " .. pingVal .. " ms"
		end)
		task.wait(1.5)
	end
end)

local Sidebar = Instance.new("ScrollingFrame")
Sidebar.Parent = Main
Sidebar.Position = UDim2.new(0, 8, 0, 42)
Sidebar.Size = UDim2.new(0, 135, 1, -50)
Sidebar.BackgroundColor3 = Color3.fromRGB(16, 21, 35)
Sidebar.BackgroundTransparency = 0.2
Sidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
Sidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y
Sidebar.ScrollBarThickness = 0
Sidebar.ZIndex = 11

local sbCorner = Instance.new("UICorner")
sbCorner.CornerRadius = UDim.new(0, 8)
sbCorner.Parent = Sidebar

local SidebarLayout = Instance.new("UIListLayout")
SidebarLayout.Parent = Sidebar
SidebarLayout.Padding = UDim.new(0, 4)
SidebarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local Content = Instance.new("Frame")
Content.Parent = Main
Content.Position = UDim2.new(0, 150, 0, 42)
Content.Size = UDim2.new(1, -158, 1, -74)
Content.BackgroundTransparency = 1
Content.ZIndex = 11

local StatPanel = Instance.new("Frame")
StatPanel.Parent = Main
StatPanel.Size = UDim2.new(1, -158, 0, 24)
StatPanel.Position = UDim2.new(0, 150, 1, -28)
StatPanel.BackgroundColor3 = Color3.fromRGB(16, 21, 35)
StatPanel.BackgroundTransparency = 0.2
StatPanel.BorderSizePixel = 0
StatPanel.ZIndex = 11
local stpCorner = Instance.new("UICorner")
stpCorner.CornerRadius = UDim.new(0, 6)
stpCorner.Parent = StatPanel

local isMinimized = false
TrackConn(MinimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	MinimizeBtn.Text = isMinimized and "+" or "-"
	Main:TweenSize(isMinimized and UDim2.new(0, 560, 0, 36) or UDim2.new(0, 560, 0, 330), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true)
	Sidebar.Visible = not isMinimized
	Content.Visible = not isMinimized
	StatPanel.Visible = not isMinimized
end))

local navButtons = {}
local pages = {}

local function CreateNavButton(text)
	local btn = Instance.new("TextButton")
	btn.Parent = Sidebar
	btn.Size = UDim2.new(0, 125, 0, 30)
	btn.BackgroundColor3 = Color3.fromRGB(22, 29, 48)
	btn.BackgroundTransparency = 0.2
	btn.Text = "  " .. text
	btn.TextColor3 = Color3.fromRGB(160, 180, 210)
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 11
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.ZIndex = 12

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = btn

	local indicator = Instance.new("Frame")
	indicator.Name = "Indicator"
	indicator.Parent = btn
	indicator.Size = UDim2.new(0, 3, 0, 18)
	indicator.Position = UDim2.new(0, 3, 0.5, -9)
	indicator.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
	indicator.Visible = false
	indicator.ZIndex = 13

	local indCorner = Instance.new("UICorner")
	indCorner.CornerRadius = UDim.new(0, 2)
	indCorner.Parent = indicator

	return btn
end

local function MakePage()
	local f = Instance.new("ScrollingFrame")
	f.Parent = Content
	f.Size = UDim2.new(1, 0, 1, 0)
	f.BackgroundTransparency = 1
	f.Visible = false
	f.CanvasSize = UDim2.new(0, 0, 0, 0)
	f.AutomaticCanvasSize = Enum.AutomaticSize.Y
	f.ScrollBarThickness = 3
	f.ScrollBarImageColor3 = Color3.fromRGB(80, 150, 255)
	f.ZIndex = 12

	local pad = Instance.new("UIPadding")
	pad.Parent = f
	pad.PaddingTop = UDim.new(0, 5)
	pad.PaddingBottom = UDim.new(0, 14)

	local l = Instance.new("UIListLayout")
	l.Parent = f
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 6)

	return f
end

local tabList = {"Fishing & Sell", "🤝 Auto Trade", "Galatama", "Teleport Shop", "Summit", "Player", "Teleport Player", "Settings"}

for _, name in ipairs(tabList) do
	local btn = CreateNavButton(name)
	local page = MakePage()
	navButtons[name] = btn
	pages[name] = page

	TrackConn(btn.MouseButton1Click:Connect(function()
		for _, p in pairs(pages) do p.Visible = false end
		for _, b in pairs(navButtons) do
			b.BackgroundColor3 = Color3.fromRGB(22, 29, 48)
			b.TextColor3 = Color3.fromRGB(160, 180, 210)
			if b:FindFirstChild("Indicator") then b.Indicator.Visible = false end
		end
		page.Visible = true
		btn.BackgroundColor3 = Color3.fromRGB(35, 48, 78)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		if btn:FindFirstChild("Indicator") then btn.Indicator.Visible = true end
	end))
end

pages["Fishing & Sell"].Visible = true
navButtons["Fishing & Sell"].BackgroundColor3 = Color3.fromRGB(35, 48, 78)
navButtons["Fishing & Sell"].TextColor3 = Color3.fromRGB(255, 255, 255)
navButtons["Fishing & Sell"].Indicator.Visible = true

local function AddToggle(parent, text, callback, initialValue)
	local frame = Instance.new("Frame")
	frame.Parent = parent
	frame.Size = UDim2.new(1, -5, 0, 36)
	frame.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
	frame.BackgroundTransparency = 0.2
	frame.ZIndex = 13

	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 6)
	fc.Parent = frame

	local label = Instance.new("TextLabel")
	label.Parent = frame
	label.Position = UDim2.new(0, 12, 0, 0)
	label.Size = UDim2.new(0.7, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(210, 225, 240)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 11
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 14

	local switchBg = Instance.new("TextButton")
	switchBg.Parent = frame
	switchBg.Position = UDim2.new(1, -45, 0.5, -10)
	switchBg.Size = UDim2.new(0, 36, 0, 20)
	switchBg.BackgroundColor3 = Color3.fromRGB(30, 40, 64)
	switchBg.Text = ""
	switchBg.ZIndex = 14

	local sbc = Instance.new("UICorner")
	sbc.CornerRadius = UDim.new(1, 0)
	sbc.Parent = switchBg

	local knob = Instance.new("Frame")
	knob.Parent = switchBg
	knob.Position = UDim2.new(0, 2, 0.5, -7)
	knob.Size = UDim2.new(0, 14, 0, 14)
	knob.BackgroundColor3 = Color3.fromRGB(130, 150, 180)
	knob.ZIndex = 15

	local kc = Instance.new("UICorner")
	kc.CornerRadius = UDim.new(1, 0)
	kc.Parent = knob

	local state = initialValue or false
	if state then
		knob.Position = UDim2.new(1, -16, 0.5, -7)
		switchBg.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
		knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	end

	TrackConn(switchBg.MouseButton1Click:Connect(function()
		state = not state
		if state then
			knob:TweenPosition(UDim2.new(1, -16, 0.5, -7), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.15, true)
			switchBg.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
			knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		else
			knob:TweenPosition(UDim2.new(0, 2, 0.5, -7), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.15, true)
			switchBg.BackgroundColor3 = Color3.fromRGB(30, 40, 64)
			knob.BackgroundColor3 = Color3.fromRGB(130, 150, 180)
		end
		callback(state)
	end))
end

----------------------------------------------------
-- 1. FISHING PAGE
----------------------------------------------------
local FishingPage = pages["Fishing & Sell"]

local TitleFish = Instance.new("TextLabel")
TitleFish.Parent = FishingPage
TitleFish.Size = UDim2.new(1, 0, 0, 25)
TitleFish.BackgroundTransparency = 1
TitleFish.Text = "🔥 AUTO FISHING & SELL (MOUNT SOREYA)"
TitleFish.TextColor3 = Color3.fromRGB(80, 150, 255)
TitleFish.Font = Enum.Font.GothamBold
TitleFish.TextSize = 12
TitleFish.ZIndex = 13

local SpotDropdownFrame = Instance.new("Frame")
SpotDropdownFrame.Parent = FishingPage
SpotDropdownFrame.Size = UDim2.new(1, -5, 0, 36)
SpotDropdownFrame.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
SpotDropdownFrame.BackgroundTransparency = 0.2
SpotDropdownFrame.ClipsDescendants = true
SpotDropdownFrame.ZIndex = 13
local sdc = Instance.new("UICorner")
sdc.CornerRadius = UDim.new(0, 6)
sdc.Parent = SpotDropdownFrame

local DropHeader = Instance.new("TextButton")
DropHeader.Parent = SpotDropdownFrame
DropHeader.Size = UDim2.new(1, 0, 0, 36)
DropHeader.BackgroundTransparency = 1
DropHeader.Text = " 📍 Spot: " .. (getgenv().SelectedFishingSpot or "Spot Mancing Jembatan") .. " 🔽"
DropHeader.TextColor3 = Color3.fromRGB(210, 225, 240)
DropHeader.Font = Enum.Font.GothamMedium
DropHeader.TextSize = 11
DropHeader.TextXAlignment = Enum.TextXAlignment.Left
DropHeader.ZIndex = 14

local function SetSpotDisplay(text)
	DropHeader.Text = " 📍 Spot: " .. tostring(text) .. " 🔽"
end

local DropContainer = Instance.new("Frame")
DropContainer.Parent = SpotDropdownFrame
DropContainer.Position = UDim2.new(0, 5, 0, 36)
DropContainer.Size = UDim2.new(1, -10, 0, 128)
DropContainer.BackgroundTransparency = 1
DropContainer.ZIndex = 14

local DropLayout = Instance.new("UIListLayout")
DropLayout.Parent = DropContainer
DropLayout.Padding = UDim.new(0, 4)

local isDropOpen = false
TrackConn(DropHeader.MouseButton1Click:Connect(function()
	isDropOpen = not isDropOpen
	SpotDropdownFrame:TweenSize(isDropOpen and UDim2.new(1, -5, 0, 168) or UDim2.new(1, -5, 0, 36), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true)
end))

for _, spotName in ipairs(SPOT_NAMES) do
	local optBtn = Instance.new("TextButton")
	optBtn.Parent = DropContainer
	optBtn.Size = UDim2.new(1, 0, 0, 28)
	optBtn.BackgroundColor3 = Color3.fromRGB(22, 29, 48)
	optBtn.BackgroundTransparency = 0.2
	optBtn.Text = " " .. spotName
	optBtn.TextColor3 = Color3.fromRGB(160, 180, 210)
	optBtn.Font = Enum.Font.Gotham
	optBtn.TextSize = 11
	optBtn.TextXAlignment = Enum.TextXAlignment.Left
	optBtn.ZIndex = 15
	local obc = Instance.new("UICorner")
	obc.CornerRadius = UDim.new(0, 4)
	obc.Parent = optBtn

	TrackConn(optBtn.MouseButton1Click:Connect(function()
		getgenv().SelectedFishingSpot = spotName
		getgenv().TyoConfig.SelectedSpot = spotName
		SetSpotDisplay(spotName)
		isDropOpen = false
		SpotDropdownFrame:TweenSize(UDim2.new(1, -5, 0, 36), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true)
		SaveConfig()
	end))
end

local ModeDropdownFrame = Instance.new("Frame")
ModeDropdownFrame.Parent = FishingPage
ModeDropdownFrame.Size = UDim2.new(1, -5, 0, 36)
ModeDropdownFrame.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
ModeDropdownFrame.BackgroundTransparency = 0.2
ModeDropdownFrame.ClipsDescendants = true
ModeDropdownFrame.ZIndex = 13
local mdc = Instance.new("UICorner")
mdc.CornerRadius = UDim.new(0, 6)
mdc.Parent = ModeDropdownFrame

local ModeDropHeader = Instance.new("TextButton")
ModeDropHeader.Parent = ModeDropdownFrame
ModeDropHeader.Size = UDim2.new(1, 0, 0, 36)
ModeDropHeader.BackgroundTransparency = 1
ModeDropHeader.Text = " 🎮 Mode Fishing: " .. (getgenv().TyoConfig.MinigameMode or "Legit") .. " 🔽"
ModeDropHeader.TextColor3 = Color3.fromRGB(210, 225, 240)
ModeDropHeader.Font = Enum.Font.GothamMedium
ModeDropHeader.TextSize = 11
ModeDropHeader.TextXAlignment = Enum.TextXAlignment.Left
ModeDropHeader.ZIndex = 14

local ModeDropContainer = Instance.new("Frame")
ModeDropContainer.Parent = ModeDropdownFrame
ModeDropContainer.Position = UDim2.new(0, 5, 0, 36)
ModeDropContainer.Size = UDim2.new(1, -10, 0, 65)
ModeDropContainer.BackgroundTransparency = 1
ModeDropContainer.ZIndex = 14

local ModeDropLayout = Instance.new("UIListLayout")
ModeDropLayout.Parent = ModeDropContainer
ModeDropLayout.Padding = UDim.new(0, 4)

local isModeDropOpen = false
TrackConn(ModeDropHeader.MouseButton1Click:Connect(function()
	isModeDropOpen = not isModeDropOpen
	ModeDropdownFrame:TweenSize(isModeDropOpen and UDim2.new(1, -5, 0, 105) or UDim2.new(1, -5, 0, 36), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true)
end))

local fishingModes = {
	{ Name = "Legit Fishing (Auto Bawaan + Tap-Tap)", Value = "Legit" },
	{ Name = "Instant Fishing (Bypass Cepat)", Value = "Instant" }
}

for _, modeData in ipairs(fishingModes) do
	local mOptBtn = Instance.new("TextButton")
	mOptBtn.Parent = ModeDropContainer
	mOptBtn.Size = UDim2.new(1, 0, 0, 28)
	mOptBtn.BackgroundColor3 = Color3.fromRGB(22, 29, 48)
	mOptBtn.BackgroundTransparency = 0.2
	mOptBtn.Text = " " .. modeData.Name
	mOptBtn.TextColor3 = Color3.fromRGB(160, 180, 210)
	mOptBtn.Font = Enum.Font.Gotham
	mOptBtn.TextSize = 11
	mOptBtn.TextXAlignment = Enum.TextXAlignment.Left
	mOptBtn.ZIndex = 15
	local mobc = Instance.new("UICorner")
	mobc.CornerRadius = UDim.new(0, 4)
	mobc.Parent = mOptBtn

	TrackConn(mOptBtn.MouseButton1Click:Connect(function()
		local oldMode = getgenv().TyoConfig.MinigameMode
		getgenv().TyoConfig.MinigameMode = modeData.Value
		ModeDropHeader.Text = " 🎮 Mode Fishing: " .. modeData.Value .. " 🔽"
		isModeDropOpen = false
		ModeDropdownFrame:TweenSize(UDim2.new(1, -5, 0, 36), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true)
		SaveConfig()
		if oldMode ~= modeData.Value then
			task.spawn(function()
				local wasRunning = getgenv().AutoFishingEventRunning
				getgenv().FishLoopId = getgenv().FishLoopId + 1
				EnableGameAutoFishing(false)
				task.wait(0.6)
				RestoreRodSettings()
				pcall(function()
					local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
					if hum then hum:UnequipTools() end
				end)
				task.wait(0.4)
				AutoEquipRod()
				if wasRunning and IsAlive() and getgenv().AutoFishingEventRunning then StartFishingLoop() end
			end)
		end
	end))
end

getgenv().SmartAutoFishTpEnabled = false
getgenv().SmartAutoFishTpInterval = 1

local function TeleportToSelectedSpot()
	pcall(function()
		local character = LocalPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local targetCFrame = FishingSpots[getgenv().SelectedFishingSpot or "Spot Mancing Jembatan"]
		if hrp and targetCFrame then
			hrp.CFrame = targetCFrame + Vector3.new(0, 5, 0)
		end
	end)
end

AddToggle(FishingPage, "Smart Auto Fishing + Teleport", function(v)
	getgenv().SmartAutoFishTpEnabled = v
	if v then
		TeleportToSelectedSpot()
		if not getgenv().AutoFishingEventRunning then
			getgenv().AutoFishingEventRunning = true
			StartFishingLoop()
		end
	else
		getgenv().AutoFishingEventRunning = false
		getgenv().FishLoopId = (getgenv().FishLoopId or 0) + 1
		EnableGameAutoFishing(false)
	end
end)

local SmartTpIntervalBox = Instance.new("TextBox")
SmartTpIntervalBox.Parent = FishingPage
SmartTpIntervalBox.Size = UDim2.new(1, -5, 0, 36)
SmartTpIntervalBox.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
SmartTpIntervalBox.BackgroundTransparency = 0.2
SmartTpIntervalBox.PlaceholderText = "Interval Teleport (Menit, Cth: 1)"
SmartTpIntervalBox.PlaceholderColor3 = Color3.fromRGB(90, 110, 140)
SmartTpIntervalBox.Text = "1"
SmartTpIntervalBox.TextColor3 = Color3.fromRGB(210, 225, 240)
SmartTpIntervalBox.Font = Enum.Font.GothamMedium
SmartTpIntervalBox.TextSize = 11
SmartTpIntervalBox.ZIndex = 13
local stipCorner = Instance.new("UICorner")
stipCorner.CornerRadius = UDim.new(0, 6)
stipCorner.Parent = SmartTpIntervalBox

TrackConn(SmartTpIntervalBox.FocusLost:Connect(function()
	local val = tonumber(SmartTpIntervalBox.Text)
	if val and val > 0 then
		getgenv().SmartAutoFishTpInterval = val
	end
end))

task.spawn(function()
	local lastTpTime = tick()
	while IsAlive() do
		task.wait(1)
		if getgenv().SmartAutoFishTpEnabled then
			local intervalSec = math.max((tonumber(getgenv().SmartAutoFishTpInterval) or 1) * 60, 5)
			if (tick() - lastTpTime) >= intervalSec then
				TeleportToSelectedSpot()
				lastTpTime = tick()
			end
		else
			lastTpTime = tick()
		end
	end
end)

AddToggle(FishingPage, "Smart Auto Fishing (Di Tempat Saja)", function(v)
	getgenv().AutoFishingEventRunning = v
	if v then
		StartFishingLoop()
	else
		getgenv().FishLoopId = (getgenv().FishLoopId or 0) + 1
		EnableGameAutoFishing(false)
	end
end)

local BiteDelayBox = Instance.new("TextBox")
BiteDelayBox.Parent = FishingPage
BiteDelayBox.Size = UDim2.new(1, -5, 0, 36)
BiteDelayBox.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
BiteDelayBox.BackgroundTransparency = 0.2
BiteDelayBox.PlaceholderText = "Bite Delay (Detik, Cth: 0.5)"
BiteDelayBox.PlaceholderColor3 = Color3.fromRGB(90, 110, 140)
BiteDelayBox.Text = tostring(getgenv().TyoConfig.BiteDelay)
BiteDelayBox.TextColor3 = Color3.fromRGB(210, 225, 240)
BiteDelayBox.Font = Enum.Font.GothamMedium
BiteDelayBox.TextSize = 11
BiteDelayBox.ZIndex = 13
local bdCorner = Instance.new("UICorner")
bdCorner.CornerRadius = UDim.new(0, 6)
bdCorner.Parent = BiteDelayBox
TrackConn(BiteDelayBox.FocusLost:Connect(function()
	getgenv().TyoConfig.BiteDelay = BiteDelayBox.Text
	SaveConfig()
end))

local TapDelayBox = Instance.new("TextBox")
TapDelayBox.Parent = FishingPage
TapDelayBox.Size = UDim2.new(1, -5, 0, 36)
TapDelayBox.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
TapDelayBox.BackgroundTransparency = 0.2
TapDelayBox.PlaceholderText = "Jeda Tap (Detik, Cth: 0.12)"
TapDelayBox.PlaceholderColor3 = Color3.fromRGB(90, 110, 140)
TapDelayBox.Text = tostring(getgenv().TyoConfig.TapDelay or "0.12")
TapDelayBox.TextColor3 = Color3.fromRGB(210, 225, 240)
TapDelayBox.Font = Enum.Font.GothamMedium
TapDelayBox.TextSize = 11
TapDelayBox.ZIndex = 13
local tdCorner = Instance.new("UICorner")
tdCorner.CornerRadius = UDim.new(0, 6)
tdCorner.Parent = TapDelayBox
TrackConn(TapDelayBox.FocusLost:Connect(function()
	getgenv().TyoConfig.TapDelay = TapDelayBox.Text
	SaveConfig()
end))

AddToggle(FishingPage, "Auto Sell Timer ke NPC", function(v)
	getgenv().AutoSellRunning = v
	if v then
		task.spawn(function()
			local lastSellTime = tick()
			while IsAlive() and getgenv().AutoSellRunning do
				task.wait(1)
				local intervalMin = math.max(tonumber(getgenv().TyoConfig.AutoSellTimer) or 5, 0.1)
				if ((tick() - lastSellTime) / 60) >= intervalMin then
					TriggerSellToNpc()
					lastSellTime = tick()
				end
			end
		end)
	end
end)

local SellTimerBox = Instance.new("TextBox")
SellTimerBox.Parent = FishingPage
SellTimerBox.Size = UDim2.new(1, -5, 0, 36)
SellTimerBox.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
SellTimerBox.BackgroundTransparency = 0.2
SellTimerBox.PlaceholderText = "Jeda Waktu Jual (Menit, Cth: 5)"
SellTimerBox.PlaceholderColor3 = Color3.fromRGB(90, 110, 140)
SellTimerBox.Text = tostring(getgenv().TyoConfig.AutoSellTimer)
SellTimerBox.TextColor3 = Color3.fromRGB(210, 225, 240)
SellTimerBox.Font = Enum.Font.GothamMedium
SellTimerBox.TextSize = 11
SellTimerBox.ZIndex = 13
local stCorner = Instance.new("UICorner")
stCorner.CornerRadius = UDim.new(0, 6)
stCorner.Parent = SellTimerBox
TrackConn(SellTimerBox.FocusLost:Connect(function()
	getgenv().TyoConfig.AutoSellTimer = SellTimerBox.Text
	SaveConfig()
end))

local TitleLoop = Instance.new("TextLabel")
TitleLoop.Parent = FishingPage
TitleLoop.Size = UDim2.new(1, -5, 0, 25)
TitleLoop.BackgroundTransparency = 1
TitleLoop.Text = "⏳ ROTASI AUTO SPOT MANCING (TIMER)"
TitleLoop.TextColor3 = Color3.fromRGB(80, 150, 255)
TitleLoop.Font = Enum.Font.GothamBold
TitleLoop.TextSize = 12
TitleLoop.ZIndex = 13

AddToggle(FishingPage, "Aktifkan Loop Spot Mancing (Timer)", function(v) getgenv().LoopSpotEnabled = v end)

local function CreateSpotTimerSetting(parent, spotName)
	if not getgenv().SpotLoopConfig[spotName] then
		getgenv().SpotLoopConfig[spotName] = { Enabled = false, Timer = "10" }
	end
	local frame = Instance.new("Frame")
	frame.Parent = parent
	frame.Size = UDim2.new(1, -5, 0, 36)
	frame.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
	frame.BackgroundTransparency = 0.2
	frame.ZIndex = 13
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 6)
	fc.Parent = frame
	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Parent = frame
	toggleBtn.Size = UDim2.new(0.65, 0, 1, 0)
	toggleBtn.BackgroundTransparency = 1
	toggleBtn.Text = " " .. spotName .. (getgenv().SpotLoopConfig[spotName].Enabled and " [ON]" or " [OFF]")
	toggleBtn.TextColor3 = getgenv().SpotLoopConfig[spotName].Enabled and Color3.fromRGB(80, 255, 200) or Color3.fromRGB(210, 225, 240)
	toggleBtn.Font = Enum.Font.GothamMedium
	toggleBtn.TextSize = 11
	toggleBtn.TextXAlignment = Enum.TextXAlignment.Left
	toggleBtn.ZIndex = 14
	local timeBox = Instance.new("TextBox")
	timeBox.Parent = frame
	timeBox.Size = UDim2.new(0.3, -5, 0, 26)
	timeBox.Position = UDim2.new(0.7, 0, 0.5, -13)
	timeBox.BackgroundColor3 = Color3.fromRGB(24, 32, 52)
	timeBox.BackgroundTransparency = 0.2
	timeBox.Text = tostring(getgenv().SpotLoopConfig[spotName].Timer)
	timeBox.PlaceholderText = "Menit"
	timeBox.TextColor3 = Color3.fromRGB(80, 150, 255)
	timeBox.Font = Enum.Font.GothamBold
	timeBox.TextSize = 11
	timeBox.ZIndex = 14
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 4)
	tc.Parent = timeBox
	TrackConn(toggleBtn.MouseButton1Click:Connect(function()
		local cur = not getgenv().SpotLoopConfig[spotName].Enabled
		getgenv().SpotLoopConfig[spotName].Enabled = cur
		toggleBtn.Text = " " .. spotName .. (cur and " [ON]" or " [OFF]")
		toggleBtn.TextColor3 = cur and Color3.fromRGB(80, 255, 200) or Color3.fromRGB(210, 225, 240)
		SaveConfig()
	end))
	TrackConn(timeBox.FocusLost:Connect(function()
		getgenv().SpotLoopConfig[spotName].Timer = timeBox.Text
		SaveConfig()
	end))
end

for _, spotName in ipairs(SPOT_NAMES) do
	CreateSpotTimerSetting(FishingPage, spotName)
end

task.spawn(function()
	while IsAlive() do
		if getgenv().LoopSpotEnabled and not getgenv().AutoDetectCoreEvent then
			for _, name in ipairs(SPOT_NAMES) do
				local cfg = getgenv().SpotLoopConfig[name]
				if IsAlive() and getgenv().LoopSpotEnabled and cfg and cfg.Enabled then
					getgenv().SelectedFishingSpot = name
					SetSpotDisplay(name)
					pcall(function()
						local character = LocalPlayer.Character
						local hrp = character and character:FindFirstChild("HumanoidRootPart")
						local targetCFrame = FishingSpots[name]
						if hrp and targetCFrame then hrp.CFrame = targetCFrame + Vector3.new(0, 5, 0) end
					end)
					local duration = math.max((tonumber(cfg.Timer) or 10) * 60, 1)
					local timerStart = tick()
					while IsAlive() and getgenv().LoopSpotEnabled and not getgenv().AutoDetectCoreEvent and cfg.Enabled and (tick() - timerStart < duration) do
						task.wait(1)
					end
				end
			end
		end
		task.wait(1)
	end
end)

----------------------------------------------------
-- 2. AUTO TRADE PAGE
----------------------------------------------------
local TradePage = pages["🤝 Auto Trade"]

local TitleTrade = Instance.new("TextLabel")
TitleTrade.Parent = TradePage
TitleTrade.Size = UDim2.new(1, -5, 0, 25)
TitleTrade.BackgroundTransparency = 1
TitleTrade.Text = "🤝 AUTO TRADE & MULTI-ACCOUNT"
TitleTrade.TextColor3 = Color3.fromRGB(80, 150, 255)
TitleTrade.Font = Enum.Font.GothamBold
TitleTrade.TextSize = 12
TitleTrade.ZIndex = 13

local RefreshTradePlayersBtn = Instance.new("TextButton")
RefreshTradePlayersBtn.Parent = TradePage
RefreshTradePlayersBtn.Size = UDim2.new(1, -5, 0, 34)
RefreshTradePlayersBtn.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
RefreshTradePlayersBtn.Text = "🔄 Refresh Player di Trade"
RefreshTradePlayersBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RefreshTradePlayersBtn.Font = Enum.Font.GothamBold
RefreshTradePlayersBtn.TextSize = 11
RefreshTradePlayersBtn.ZIndex = 13
local rtpb = Instance.new("UICorner")
rtpb.CornerRadius = UDim.new(0, 6)
rtpb.Parent = RefreshTradePlayersBtn

local TradeTargetDropFrame = Instance.new("Frame")
TradeTargetDropFrame.Parent = TradePage
TradeTargetDropFrame.Size = UDim2.new(1, -5, 0, 36)
TradeTargetDropFrame.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
TradeTargetDropFrame.BackgroundTransparency = 0.2
TradeTargetDropFrame.ClipsDescendants = true
TradeTargetDropFrame.ZIndex = 13
local ttdc = Instance.new("UICorner")
ttdc.CornerRadius = UDim.new(0, 6)
ttdc.Parent = TradeTargetDropFrame

local TradeTargetHeader = Instance.new("TextButton")
TradeTargetHeader.Parent = TradeTargetDropFrame
TradeTargetHeader.Size = UDim2.new(1, 0, 0, 36)
TradeTargetHeader.BackgroundTransparency = 1
TradeTargetHeader.Text = " 🎯 Target Trade: " .. (getgenv().TyoConfig.SelectedTradeTarget ~= "" and getgenv().TyoConfig.SelectedTradeTarget or "Pilih Player") .. " 🔽"
TradeTargetHeader.TextColor3 = Color3.fromRGB(210, 225, 240)
TradeTargetHeader.Font = Enum.Font.GothamMedium
TradeTargetHeader.TextSize = 11
TradeTargetHeader.TextXAlignment = Enum.TextXAlignment.Left
TradeTargetHeader.ZIndex = 14

local TradeTargetContainer = Instance.new("ScrollingFrame")
TradeTargetContainer.Parent = TradeTargetDropFrame
TradeTargetContainer.Position = UDim2.new(0, 5, 0, 36)
TradeTargetContainer.Size = UDim2.new(1, -10, 0, 110)
TradeTargetContainer.BackgroundTransparency = 1
TradeTargetContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
TradeTargetContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
TradeTargetContainer.ScrollBarThickness = 3
TradeTargetContainer.ZIndex = 14

local TradeListLayout = Instance.new("UIListLayout")
TradeListLayout.Parent = TradeTargetContainer
TradeListLayout.Padding = UDim.new(0, 4)
TradeListLayout.SortOrder = Enum.SortOrder.LayoutOrder

local isTradeDropOpen = false
TrackConn(TradeTargetHeader.MouseButton1Click:Connect(function()
	isTradeDropOpen = not isTradeDropOpen
	TradeTargetDropFrame:TweenSize(isTradeDropOpen and UDim2.new(1, -5, 0, 150) or UDim2.new(1, -5, 0, 36), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true)
end))

local function RefreshTradeTargets()
	if not IsAlive() then return end
	for _, child in ipairs(TradeTargetContainer:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local btn = Instance.new("TextButton")
			btn.Parent = TradeTargetContainer
			btn.Size = UDim2.new(1, -5, 0, 28)
			btn.BackgroundColor3 = Color3.fromRGB(22, 29, 48)
			btn.BackgroundTransparency = 0.2
			btn.Text = " 👤 " .. plr.Name
			btn.TextColor3 = Color3.fromRGB(160, 180, 210)
			btn.Font = Enum.Font.Gotham
			btn.TextSize = 11
			btn.TextXAlignment = Enum.TextXAlignment.Left
			btn.ZIndex = 15
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 4)
			bc.Parent = btn
			TrackConn(btn.MouseButton1Click:Connect(function()
				getgenv().TyoConfig.SelectedTradeTarget = plr.Name
				TradeTargetHeader.Text = " 🎯 Target Trade: " .. plr.Name .. " 🔽"
				isTradeDropOpen = false
				TradeTargetDropFrame:TweenSize(UDim2.new(1, -5, 0, 36), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true)
				SaveConfig()
			end))
		end
	end
end

RefreshTradeTargets()
TrackConn(RefreshTradePlayersBtn.MouseButton1Click:Connect(function()
	RefreshTradeTargets()
	RefreshTradePlayersBtn.Text = "✅ Daftar Player Diperbarui!"
	task.wait(1)
	if IsAlive() then RefreshTradePlayersBtn.Text = "🔄 Refresh Player di Trade" end
end))
TrackConn(Players.PlayerAdded:Connect(RefreshTradeTargets))
TrackConn(Players.PlayerRemoving:Connect(RefreshTradeTargets))

AddToggle(TradePage, "Auto Add All Ikan (Prioritas Rarity)", function(v)
	getgenv().TyoConfig.AutoAddAllFishTrade = v
	ResetTradeCache()
	SaveConfig()
end, getgenv().TyoConfig.AutoAddAllFishTrade)

local AddAllTradeBtn = Instance.new("TextButton")
AddAllTradeBtn.Parent = TradePage
AddAllTradeBtn.Size = UDim2.new(1, -5, 0, 34)
AddAllTradeBtn.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
AddAllTradeBtn.Text = "📦 Manual Add All Ikan ke Trade"
AddAllTradeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AddAllTradeBtn.Font = Enum.Font.GothamBold
AddAllTradeBtn.TextSize = 11
AddAllTradeBtn.ZIndex = 13
local aatc = Instance.new("UICorner")
aatc.CornerRadius = UDim.new(0, 6)
aatc.Parent = AddAllTradeBtn
TrackConn(AddAllTradeBtn.MouseButton1Click:Connect(function()
	ResetTradeCache()
	AutoAddAllFishToTrade(true)
	AddAllTradeBtn.Text = "✅ Ikan Ditambahkan!"
	task.wait(1)
	if IsAlive() then AddAllTradeBtn.Text = "📦 Manual Add All Ikan ke Trade" end
end))

AddToggle(TradePage, "Auto Siap (Ready Trade)", function(v)
	getgenv().TyoConfig.AutoReadyTrade = v
	SaveConfig()
end, getgenv().TyoConfig.AutoReadyTrade)

AddToggle(TradePage, "Auto Konfirmasi (Confirm Trade)", function(v)
	getgenv().TyoConfig.AutoConfirmTrade = v
	SaveConfig()
end, getgenv().TyoConfig.AutoConfirmTrade)

AddToggle(TradePage, "Auto Accept Trade (Terima Otomatis)", function(v)
	getgenv().TyoConfig.AutoAcceptTrade = v
	SaveConfig()
end, getgenv().TyoConfig.AutoAcceptTrade)

local SendTradeReqBtn = Instance.new("TextButton")
SendTradeReqBtn.Parent = TradePage
SendTradeReqBtn.Size = UDim2.new(1, -5, 0, 34)
SendTradeReqBtn.BackgroundColor3 = Color3.fromRGB(60, 120, 220)
SendTradeReqBtn.Text = "🚀 Kirim Request Trade ke Target"
SendTradeReqBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SendTradeReqBtn.Font = Enum.Font.GothamBold
SendTradeReqBtn.TextSize = 11
SendTradeReqBtn.ZIndex = 13
local strc = Instance.new("UICorner")
strc.CornerRadius = UDim.new(0, 6)
strc.Parent = SendTradeReqBtn
TrackConn(SendTradeReqBtn.MouseButton1Click:Connect(function()
	SendTradeRequestToTarget()
	SendTradeReqBtn.Text = "✅ Request Terkirim!"
	task.wait(1)
	if IsAlive() then SendTradeReqBtn.Text = "🚀 Kirim Request Trade ke Target" end
end))

----------------------------------------------------
-- 3. GALATAMA PAGE
----------------------------------------------------
local GalatamaPage = pages["Galatama"]

local TitleGal = Instance.new("TextLabel")
TitleGal.Parent = GalatamaPage
TitleGal.Size = UDim2.new(1, -5, 0, 25)
TitleGal.BackgroundTransparency = 1
TitleGal.Text = "🏆 GALATAMA & CORE EVENT UTILITIES"
TitleGal.TextColor3 = Color3.fromRGB(80, 150, 255)
TitleGal.Font = Enum.Font.GothamBold
TitleGal.TextSize = 12
TitleGal.ZIndex = 13

local TeleportGalatamaBtn = Instance.new("TextButton")
TeleportGalatamaBtn.Parent = GalatamaPage
TeleportGalatamaBtn.Size = UDim2.new(1, -5, 0, 34)
TeleportGalatamaBtn.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
TeleportGalatamaBtn.Text = "📍 Teleport ke Galatama"
TeleportGalatamaBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TeleportGalatamaBtn.Font = Enum.Font.GothamBold
TeleportGalatamaBtn.TextSize = 11
TeleportGalatamaBtn.ZIndex = 13
local tgc = Instance.new("UICorner")
tgc.CornerRadius = UDim.new(0, 6)
tgc.Parent = TeleportGalatamaBtn
TrackConn(TeleportGalatamaBtn.MouseButton1Click:Connect(function()
	pcall(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then hrp.CFrame = CFrame.new(-8008.12744, 1227.96838, -6091.92627) + Vector3.new(0, 5, 0) end
	end)
end))

AddToggle(GalatamaPage, "Aktifkan Auto Join Galatama", function(v)
	getgenv().AutoGalatamaRunning = v
end, true)

local TitleCoreEvent = Instance.new("TextLabel")
TitleCoreEvent.Parent = GalatamaPage
TitleCoreEvent.Size = UDim2.new(1, -5, 0, 25)
TitleCoreEvent.BackgroundTransparency = 1
TitleCoreEvent.Text = "💎 AUTO DETECT WITHERING CORE EVENT"
TitleCoreEvent.TextColor3 = Color3.fromRGB(255, 200, 0)
TitleCoreEvent.Font = Enum.Font.GothamBold
TitleCoreEvent.TextSize = 12
TitleCoreEvent.ZIndex = 13

AddToggle(GalatamaPage, "Auto Teleport Saat Event Core Berlangsung", function(v) getgenv().AutoDetectCoreEvent = v end)

local SavedPreviousSpot = nil
local IsAtCoreEvent = false
task.spawn(function()
	while IsAlive() do
		if getgenv().AutoDetectCoreEvent then
			pcall(function()
				local currentMinute = tonumber(os.date("%M")) or 0
				local isEventTime = (currentMinute >= 0 and currentMinute <= 10)

				if isEventTime then
					if not IsAtCoreEvent then
						SavedPreviousSpot = getgenv().SelectedFishingSpot
						IsAtCoreEvent = true
					end
					getgenv().SelectedFishingSpot = "Spot Mancing Core"
					SetSpotDisplay("Spot Mancing Core (⚡ Event Core)")

					local character = LocalPlayer.Character
					local hrp = character and character:FindFirstChild("HumanoidRootPart")
					local targetCFrame = FishingSpots["Spot Mancing Core"]
					if hrp and targetCFrame and (hrp.Position - targetCFrame.Position).Magnitude > 20 then
						hrp.CFrame = targetCFrame + Vector3.new(0, 5, 0)
					end
				elseif IsAtCoreEvent then
					IsAtCoreEvent = false
					if SavedPreviousSpot and FishingSpots[SavedPreviousSpot] then
						getgenv().SelectedFishingSpot = SavedPreviousSpot
						SetSpotDisplay(SavedPreviousSpot)
						local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
						if hrp then hrp.CFrame = FishingSpots[SavedPreviousSpot] + Vector3.new(0, 5, 0) end
					end
				end
			end)
		end
		task.wait(5)
	end
end)

----------------------------------------------------
-- 4. TELEPORT SHOP PAGE
----------------------------------------------------
local TeleportShopPage = pages["Teleport Shop"]

local TitleShop = Instance.new("TextLabel")
TitleShop.Parent = TeleportShopPage
TitleShop.Size = UDim2.new(1, -5, 0, 25)
TitleShop.BackgroundTransparency = 1
TitleShop.Text = "🛒 TELEPORT TO SHOPS & NPCS"
TitleShop.TextColor3 = Color3.fromRGB(80, 150, 255)
TitleShop.Font = Enum.Font.GothamBold
TitleShop.TextSize = 12
TitleShop.ZIndex = 13

local function AddShopTeleportBtn(parent, name, cf)
	local btn = Instance.new("TextButton")
	btn.Parent = parent
	btn.Size = UDim2.new(1, -5, 0, 34)
	btn.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
	btn.BackgroundTransparency = 0.2
	btn.Text = "📍 Teleport ke " .. name
	btn.TextColor3 = Color3.fromRGB(210, 225, 240)
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 11
	btn.ZIndex = 13
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn
	TrackConn(btn.MouseButton1Click:Connect(function()
		pcall(function()
			local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if hrp then hrp.CFrame = cf + Vector3.new(0, 5, 0) end
		end)
	end))
end

AddShopTeleportBtn(TeleportShopPage, "Tempat Jual Ikan", CFrame.new(-7066.7, 1310.7, -9584.8))
AddShopTeleportBtn(TeleportShopPage, "Skin Shop", CFrame.new(-7086.5, 1310.7, -9605.2))
AddShopTeleportBtn(TeleportShopPage, "Pet Shop", CFrame.new(-7086.4, 1310.7, -9630.8))
AddShopTeleportBtn(TeleportShopPage, "Upgrade Pet", CFrame.new(-7089.1, 1310.7, -9663.9))
AddShopTeleportBtn(TeleportShopPage, "Rod Shop", CFrame.new(-7087.1, 1310.7, -9692.6))
AddShopTeleportBtn(TeleportShopPage, "Title Shop", CFrame.new(-7065.5, 1310.7, -9716.9))
AddShopTeleportBtn(TeleportShopPage, "Toko Mutiara", CFrame.new(381.3, 444.8, -8790.7))

----------------------------------------------------
-- 5. SUMMIT PAGE (SAFE PACED TP)
----------------------------------------------------
local SummitPage = pages["Summit"]

local TitleSum = Instance.new("TextLabel")
TitleSum.Parent = SummitPage
TitleSum.Size = UDim2.new(1, -5, 0, 25)
TitleSum.BackgroundTransparency = 1
TitleSum.Text = "⛰️ AUTO SUMMIT FARM (SAFE PACED TP)"
TitleSum.TextColor3 = Color3.fromRGB(80, 150, 255)
TitleSum.Font = Enum.Font.GothamBold
TitleSum.TextSize = 12
TitleSum.ZIndex = 13

getgenv().SummitDelay = 0.85
getgenv().SummitCpHeight = 1.5
getgenv().SummitUseRemote = false
getgenv().SummitHeight = 6
getgenv().SummitLoopId = getgenv().SummitLoopId or 0

local SummitPoints = {
	{"Cp1", CFrame.new(463.3, 446.8, -8942.2)},
	{"Tengah 1", CFrame.new(474.590057, 447.956573, -9159.24023)},
	{"Cp2", CFrame.new(449.7, 493.1, -9568.7)},
	{"Tengah 2", CFrame.new(445.483307, 621.606934, -9778.32324)},
	{"Cp3", CFrame.new(390.6, 633.1, -10113.9)},
	{"Tengah 3", CFrame.new(395.853546, 635.549683, -10386.791)},
	{"Cp4", CFrame.new(489.6, 641.1, -10681.5)},
	{"Tengah 4", CFrame.new(956.084595, 697.091187, -10802.7363)},
	{"Cp5", CFrame.new(1085.5, 728.1, -11156.4)},
	{"Tengah 5", CFrame.new(1057.28174, 733.071716, -11465.1123)},
	{"Cp6", CFrame.new(972.1, 737.3, -11810.8)},
	{"Tengah 6", CFrame.new(691.74884, 797.521545, -11823.7451)},
	{"Cp7", CFrame.new(394.5, 889.3, -11830.1)},
	{"Tengah 7", CFrame.new(49.462944, 888.104858, -11861.6387)},
	{"Cp8", CFrame.new(-324.6, 853.1, -11727.9)},
	{"Tengah 8", CFrame.new(-586.720459, 854.341248, -11757.834)},
	{"Cp9", CFrame.new(-873.571655, 857.913574, -11736.6006)},
	{"Tengah 9", CFrame.new(-1278.78198, 862.183228, -11790.2275)},
	{"Cp10", CFrame.new(-1282.57056, 863.854065, -12096.4014)},
	{"Tengah 10", CFrame.new(-1163.88379, 880.556641, -12491.4229)},
	{"Cp11", CFrame.new(-1314.84912, 896.930481, -12835.1504)},
	{"Tengah 11", CFrame.new(-1935.85815, 918.891724, -12822.8037)},
	{"Cp12", CFrame.new(-2314.6, 917.3, -12695.2)},
	{"Tengah 12", CFrame.new(-2335.94287, 919.825073, -12331.4092)},
	{"Cp13", CFrame.new(-2312.1, 921.1, -11857.2)},
	{"Tengah 13", CFrame.new(-2340.36206, 951.430298, -11351.1699)},
	{"Cp14", CFrame.new(-2445.9, 963.1, -11055.6)},
	{"Tengah 14", CFrame.new(-3044.74292, 981.493469, -11030.8037)},
	{"Cp15", CFrame.new(-3479.9, 985.5, -11031.0)},
	{"Tengah 15", CFrame.new(-3854.48242, 985.936829, -11009.2061)},
	{"Cp16", CFrame.new(-4227.4, 1005.1, -11014.3)},
	{"Tengah 16", CFrame.new(-4490.48242, 1038.65771, -11328.7051)},
	{"Cp17", CFrame.new(-4649.7, 1085.1, -11665.5)},
	{"Tengah 17", CFrame.new(-5027.59277, 1094.36035, -11674.2949)},
	{"Cp18", CFrame.new(-5545.5, 1105.1, -11653.6)},
	{"Tengah 18", CFrame.new(-6414.31885, 1107.92029, -11711.4941)},
	{"Cp19", CFrame.new(-6758.2, 1101.1, -11505.7)},
	{"Tengah 19", CFrame.new(-6762.13184, 1099.67126, -11186.042)},
	{"Cp20", CFrame.new(-6759.7, 1106.6, -10798.8)}
}

local function GetLiveCharacterParts()
	local char = LocalPlayer.Character
	if not char or not char.Parent then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or not hrp.Parent or hum.Health <= 0 then return char, hum, nil end
	return char, hum, hrp
end

local function SetPlatformStand(state)
	pcall(function()
		local _, hum = GetLiveCharacterParts()
		if hum then hum.PlatformStand = state end
	end)
end

local function ApplyCFrameClean(hrp, targetCF)
	if not hrp or not hrp.Parent then return end
	pcall(function()
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = targetCF
	end)
end

local CheckpointPartCache = {}
local function MatchCheckpointName(objName, cpNumber)
	local n = string.lower(objName)
	local s = tostring(cpNumber)
	return n == ("checkpoint " .. s) or n == ("cp" .. s) or n == s
end

local function FindCheckpointPartCached(cpNumber, approxCF)
	local cached = CheckpointPartCache[cpNumber]
	if cached and cached:IsA("BasePart") and cached.Parent and (cached.Position - approxCF.Position).Magnitude < 80 then
		return cached
	end
	local searchRoots = {}
	for _, folderName in ipairs({"Checkpoints", "Checkpoint", "Map", "Summit"}) do
		local f = Workspace:FindFirstChild(folderName)
		if f then table.insert(searchRoots, f) end
	end
	if #searchRoots == 0 then table.insert(searchRoots, Workspace) end
	for _, root in ipairs(searchRoots) do
		local checked = 0
		for _, obj in ipairs(root:GetDescendants()) do
			checked += 1
			if checked > 2500 then break end
			if obj:IsA("BasePart") and MatchCheckpointName(obj.Name, cpNumber) and (obj.Position - approxCF.Position).Magnitude < 80 then
				CheckpointPartCache[cpNumber] = obj
				return obj
			end
		end
	end
	return nil
end

AddToggle(SummitPage, "Auto Summit Loop (Safe Paced TP)", function(v)
	getgenv().AutoSummitRunning = v
	getgenv().SummitLoopId = getgenv().SummitLoopId + 1
	if not v then
		SetPlatformStand(false)
		pcall(function()
			local _, _, hrp = GetLiveCharacterParts()
			if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end
		end)
	end
end)

local function AddSummitBox(placeholder, default, onChange)
	local box = Instance.new("TextBox")
	box.Parent = SummitPage
	box.Size = UDim2.new(1, -5, 0, 36)
	box.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
	box.BackgroundTransparency = 0.2
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Color3.fromRGB(90, 110, 140)
	box.Text = tostring(default)
	box.TextColor3 = Color3.fromRGB(210, 225, 240)
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 11
	box.ZIndex = 13
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 6)
	bc.Parent = box
	TrackConn(box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		if n then onChange(n) end
	end))
end

AddSummitBox("Tinggi di titik Tengah (Cth: 6)", 6, function(n) getgenv().SummitHeight = n end)
AddSummitBox("Tinggi di titik Cp (Cth: 1.5)", 1.5, function(n) getgenv().SummitCpHeight = n end)
AddToggle(SummitPage, "Pakai Remote Checkpoint (opsional)", function(v) getgenv().SummitUseRemote = v end)
AddSummitBox("Jeda Aman di tiap Cp (detik, Cth: 0.85)", 0.85, function(n) getgenv().SummitDelay = math.max(n, 0.35) end)

task.spawn(function()
	while IsAlive() do
		if getgenv().AutoSummitRunning then
			local myLoopId = getgenv().SummitLoopId
			local finished = false
			pcall(function()
				local _, hum, hrp = GetLiveCharacterParts()
				if not hrp or not hum then task.wait(0.5); return end
				SetPlatformStand(true)
				local midHeight = tonumber(getgenv().SummitHeight) or 6
				local cpHeight = tonumber(getgenv().SummitCpHeight) or 1.5
				local cpDelay = math.max(tonumber(getgenv().SummitDelay) or 0.85, 0.35)

				for _, point in ipairs(SummitPoints) do
					if not IsAlive() or not getgenv().AutoSummitRunning or getgenv().SummitLoopId ~= myLoopId then return end
					_, hum, hrp = GetLiveCharacterParts()
					if not hrp or not hum then return end

					local name = point[1]
					local cpIndex = string.match(name, "^Cp(%d+)$")
					local destCF = point[2] + Vector3.new(0, cpIndex and cpHeight or midHeight, 0)
					ApplyCFrameClean(hrp, destCF)

					if cpIndex then
						local cpNum = tonumber(cpIndex)
						local part = FindCheckpointPartCached(cpNum, point[2])
						if part and part.Parent then
							ApplyCFrameClean(hrp, part.CFrame + Vector3.new(0, 1, 0))
							if firetouchinterest then
								pcall(function() firetouchinterest(hrp, part, 0); task.wait(0.05); firetouchinterest(hrp, part, 1) end)
							end
						end
						local elapsed = 0
						while elapsed < cpDelay do
							if not IsAlive() or not getgenv().AutoSummitRunning or getgenv().SummitLoopId ~= myLoopId then return end
							local step = math.min(0.08, cpDelay - elapsed)
							task.wait(step)
							elapsed = elapsed + step
						end
						if getgenv().SummitUseRemote then
							pcall(function()
								local cpRemote = ReplicatedStorage:FindFirstChild("Remote")
									and ReplicatedStorage.Remote:FindFirstChild("Checkpoint")
									and ReplicatedStorage.Remote.Checkpoint:FindFirstChild("TpToCheckpoint")
								if cpRemote then cpRemote:FireServer(cpNum) end
							end)
						end
					else
						task.wait(0.25)
					end
				end
				finished = true
			end)
			if finished and IsAlive() and getgenv().AutoSummitRunning and getgenv().SummitLoopId == myLoopId then
				SetPlatformStand(false)
				local _, _, hrp = GetLiveCharacterParts()
				if hrp then
					ApplyCFrameClean(hrp, CFrame.new(-6767.1, 1313.2, -10083.6))
					task.wait(1.5)
					ApplyCFrameClean(hrp, CFrame.new(-6830.55, 1312.5, -9846.85))
				end
			end
			task.wait(0.75)
		else
			SetPlatformStand(false)
			task.wait(0.4)
		end
	end
end)

----------------------------------------------------
-- 6. PLAYER PAGE
----------------------------------------------------
local PlayerPage = pages["Player"]

local TitlePly = Instance.new("TextLabel")
TitlePly.Parent = PlayerPage
TitlePly.Size = UDim2.new(1, -5, 0, 25)
TitlePly.BackgroundTransparency = 1
TitlePly.Text = "⚡ PLAYER SETTINGS & MOVEMENT"
TitlePly.TextColor3 = Color3.fromRGB(80, 150, 255)
TitlePly.Font = Enum.Font.GothamBold
TitlePly.TextSize = 12
TitlePly.ZIndex = 13

AddToggle(PlayerPage, "📍 Tampilkan Koordinat di Bawah Title", function(v)
	getgenv().TyoConfig.ShowCoordUnderTitle = v
	TitleCoordFrame.Visible = v
	SaveConfig()
end, getgenv().TyoConfig.ShowCoordUnderTitle)

local PencatatLokasiBtn = Instance.new("TextButton")
PencatatLokasiBtn.Parent = PlayerPage
PencatatLokasiBtn.Size = UDim2.new(1, -5, 0, 34)
PencatatLokasiBtn.BackgroundColor3 = Color3.fromRGB(80, 255, 200)
PencatatLokasiBtn.Text = "📍 Pencatat Lokasi"
PencatatLokasiBtn.TextColor3 = Color3.fromRGB(12, 16, 26)
PencatatLokasiBtn.Font = Enum.Font.GothamBold
PencatatLokasiBtn.TextSize = 11
PencatatLokasiBtn.ZIndex = 13
local plc = Instance.new("UICorner")
plc.CornerRadius = UDim.new(0, 6)
plc.Parent = PencatatLokasiBtn
TrackConn(PencatatLokasiBtn.MouseButton1Click:Connect(function()
	pcall(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local outStr = "CFrame.new(" .. tostring(hrp.CFrame) .. ")"
			print(outStr)
			if setclipboard then setclipboard(outStr) end
			PencatatLokasiBtn.Text = "✅ Tersalin!"
		else
			PencatatLokasiBtn.Text = "❌ Karakter Belum Siap!"
		end
		task.wait(1.5)
		if IsAlive() then PencatatLokasiBtn.Text = "📍 Pencatat Lokasi" end
	end)
end))

local SpeedBox = Instance.new("TextBox")
SpeedBox.Parent = PlayerPage
SpeedBox.Size = UDim2.new(1, -5, 0, 36)
SpeedBox.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
SpeedBox.BackgroundTransparency = 0.2
SpeedBox.PlaceholderText = "Ketik WalkSpeed (Cth: 50)"
SpeedBox.PlaceholderColor3 = Color3.fromRGB(90, 110, 140)
SpeedBox.Text = ""
SpeedBox.TextColor3 = Color3.fromRGB(210, 225, 240)
SpeedBox.Font = Enum.Font.GothamMedium
SpeedBox.TextSize = 11
SpeedBox.ZIndex = 13
local spc = Instance.new("UICorner")
spc.CornerRadius = UDim.new(0, 6)
spc.Parent = SpeedBox
TrackConn(SpeedBox.FocusLost:Connect(function()
	local num = tonumber(SpeedBox.Text)
	if num then
		pcall(function()
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = num end
		end)
	end
end))

local JumpBox = Instance.new("TextBox")
JumpBox.Parent = PlayerPage
JumpBox.Size = UDim2.new(1, -5, 0, 36)
JumpBox.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
JumpBox.BackgroundTransparency = 0.2
JumpBox.PlaceholderText = "Ketik Tinggi Lompat (Cth: 100 / 200)"
JumpBox.PlaceholderColor3 = Color3.fromRGB(90, 110, 140)
JumpBox.Text = "100"
JumpBox.TextColor3 = Color3.fromRGB(210, 225, 240)
JumpBox.Font = Enum.Font.GothamMedium
JumpBox.TextSize = 11
JumpBox.ZIndex = 13
local jbc = Instance.new("UICorner")
jbc.CornerRadius = UDim.new(0, 6)
jbc.Parent = JumpBox
TrackConn(JumpBox.FocusLost:Connect(function()
	local num = tonumber(JumpBox.Text)
	if num then getgenv().JumpPowerValue = num end
end))

AddToggle(PlayerPage, "🦘 Aktifkan High Jump", function(v) getgenv().HighJumpRunning = v end, false)

task.spawn(function()
	while IsAlive() do
		if getgenv().HighJumpRunning then
			pcall(function()
				local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					pcall(function() hum.UseJumpPower = true; hum.JumpPower = getgenv().JumpPowerValue end)
					pcall(function() hum.JumpHeight = getgenv().JumpPowerValue / 3 end)
				end
			end)
		end
		task.wait(0.5)
	end
end)

AddToggle(PlayerPage, "Anti-AFK", function(v) getgenv().AntiAFKRunning = v end, true)

----------------------------------------------------
-- 7. TELEPORT PLAYER PAGE
----------------------------------------------------
local PlayerTpPage = pages["Teleport Player"]

local TitleTpPly = Instance.new("TextLabel")
TitleTpPly.Parent = PlayerTpPage
TitleTpPly.Size = UDim2.new(1, -5, 0, 25)
TitleTpPly.BackgroundTransparency = 1
TitleTpPly.Text = "👥 TELEPORT TO OTHER PLAYERS"
TitleTpPly.TextColor3 = Color3.fromRGB(80, 150, 255)
TitleTpPly.Font = Enum.Font.GothamBold
TitleTpPly.TextSize = 12
TitleTpPly.ZIndex = 13

local RefreshPlayerBtn = Instance.new("TextButton")
RefreshPlayerBtn.Parent = PlayerTpPage
RefreshPlayerBtn.Size = UDim2.new(1, -5, 0, 34)
RefreshPlayerBtn.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
RefreshPlayerBtn.Text = "🔄 Refresh / Scan Pemain"
RefreshPlayerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RefreshPlayerBtn.Font = Enum.Font.GothamBold
RefreshPlayerBtn.TextSize = 11
RefreshPlayerBtn.ZIndex = 13
local rpc = Instance.new("UICorner")
rpc.CornerRadius = UDim.new(0, 6)
rpc.Parent = RefreshPlayerBtn

local PlayerListContainer = Instance.new("ScrollingFrame")
PlayerListContainer.Parent = PlayerTpPage
PlayerListContainer.Size = UDim2.new(1, -5, 0, 200)
PlayerListContainer.BackgroundTransparency = 1
PlayerListContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
PlayerListContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
PlayerListContainer.ScrollBarThickness = 3
PlayerListContainer.ScrollBarImageColor3 = Color3.fromRGB(80, 150, 255)
PlayerListContainer.ZIndex = 13

local ListLayout = Instance.new("UIListLayout")
ListLayout.Parent = PlayerListContainer
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Padding = UDim.new(0, 4)

local function GetCharacterRootPart(char)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Head")
end

local function ScanAndDisplayPlayers()
	if not IsAlive() then return end
	for _, child in ipairs(PlayerListContainer:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then child:Destroy() end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local card = Instance.new("Frame")
			card.Parent = PlayerListContainer
			card.Size = UDim2.new(1, -5, 0, 34)
			card.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
			card.BackgroundTransparency = 0.2
			card.ZIndex = 14
			local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 6); cc.Parent = card

			local pName = Instance.new("TextLabel")
			pName.Parent = card
			pName.Position = UDim2.new(0, 10, 0, 0)
			pName.Size = UDim2.new(0.65, 0, 1, 0)
			pName.BackgroundTransparency = 1
			pName.Text = "👤 " .. plr.Name
			pName.TextColor3 = Color3.fromRGB(210, 225, 240)
			pName.Font = Enum.Font.GothamMedium
			pName.TextSize = 11
			pName.TextXAlignment = Enum.TextXAlignment.Left
			pName.ZIndex = 15

			local tpBtn = Instance.new("TextButton")
			tpBtn.Parent = card
			tpBtn.Position = UDim2.new(1, -70, 0.5, -11)
			tpBtn.Size = UDim2.new(0, 60, 0, 22)
			tpBtn.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
			tpBtn.Text = "Teleport"
			tpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			tpBtn.Font = Enum.Font.GothamBold
			tpBtn.TextSize = 10
			tpBtn.ZIndex = 15
			local tpc = Instance.new("UICorner"); tpc.CornerRadius = UDim.new(0, 4); tpc.Parent = tpBtn

			TrackConn(tpBtn.MouseButton1Click:Connect(function()
				task.spawn(function()
					pcall(function()
						local targetPart = GetCharacterRootPart(plr.Character)
						local myPart = GetCharacterRootPart(LocalPlayer.Character)
						if targetPart and myPart then
							pcall(function() LocalPlayer:RequestStreamAroundAsync(targetPart.Position, 10) end)
							task.wait(0.2)
							ApplyCFrameClean(myPart, targetPart.CFrame * CFrame.new(0, 3, 2))
							tpBtn.Text = "Berhasil!"
						else
							tpBtn.Text = "Gagal!"
						end
						task.wait(1)
						if IsAlive() then tpBtn.Text = "Teleport" end
					end)
				end)
			end))
		end
	end
end

TrackConn(RefreshPlayerBtn.MouseButton1Click:Connect(ScanAndDisplayPlayers))
task.spawn(function() task.wait(2); ScanAndDisplayPlayers() end)
TrackConn(Players.PlayerAdded:Connect(ScanAndDisplayPlayers))
TrackConn(Players.PlayerRemoving:Connect(ScanAndDisplayPlayers))

----------------------------------------------------
-- 8. SETTINGS & PERFORMANCE PAGE
----------------------------------------------------
local SettingsPage = pages["Settings"]

local TitleSet = Instance.new("TextLabel")
TitleSet.Parent = SettingsPage
TitleSet.Size = UDim2.new(1, -5, 0, 25)
TitleSet.BackgroundTransparency = 1
TitleSet.Text = "⚙️ SETTINGS & PERFORMANCE BOOST"
TitleSet.TextColor3 = Color3.fromRGB(80, 150, 255)
TitleSet.Font = Enum.Font.GothamBold
TitleSet.TextSize = 12
TitleSet.ZIndex = 13

AddToggle(SettingsPage, "Auto Save Config", function(v)
	getgenv().TyoConfig.AutoSaveEnabled = v
	if v then SaveConfig() end
end, getgenv().TyoConfig.AutoSaveEnabled)

AddToggle(SettingsPage, "Auto Load Config saat Start", function(v)
	getgenv().TyoConfig.AutoLoadEnabled = v
	SaveConfig()
end, getgenv().TyoConfig.AutoLoadEnabled)

local AntiLagBtn = Instance.new("TextButton")
AntiLagBtn.Parent = SettingsPage
AntiLagBtn.Size = UDim2.new(1, -5, 0, 34)
AntiLagBtn.BackgroundColor3 = Color3.fromRGB(80, 255, 200)
AntiLagBtn.Text = "⚡ EXTREME POTATO: Hapus Tembok & Min Render"
AntiLagBtn.TextColor3 = Color3.fromRGB(12, 16, 26)
AntiLagBtn.Font = Enum.Font.GothamBold
AntiLagBtn.TextSize = 11
AntiLagBtn.ZIndex = 13
local alc = Instance.new("UICorner"); alc.CornerRadius = UDim.new(0, 6); alc.Parent = AntiLagBtn

local isPotatoBusy = false
local function ApplyExtremePotatoAndNoWalls()
	if isPotatoBusy then return end
	isPotatoBusy = true
	task.spawn(function()
		pcall(function()
			Lighting.GlobalShadows = false
			Lighting.FogEnd = 100
			Lighting.FogStart = 0
			Lighting.Brightness = 2
			pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
			pcall(function() LocalPlayer.CameraMaxZoomDistance = 30; LocalPlayer.CameraMinZoomDistance = 5 end)
			for _, v in ipairs(Lighting:GetChildren()) do
				if v:IsA("PostEffect") or v:IsA("Sky") or v:IsA("Atmosphere") then v:Destroy() end
			end
			local descendants = Workspace:GetDescendants()
			for i, v in ipairs(descendants) do
				if not IsAlive() then break end
				pcall(function()
					local nameLower = string.lower(v.Name)
					if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") or v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles") or v:IsA("Explosion") or v:IsA("Highlight") or v:IsA("Decal") or v:IsA("Texture") then
						v:Destroy()
					elseif v:IsA("BasePart") then
						if string.find(nameLower, "wall") or string.find(nameLower, "tembok") or string.find(nameLower, "dinding") or string.find(nameLower, "prop") or string.find(nameLower, "rock") or string.find(nameLower, "tree") then
							v:Destroy()
						else
							v.Material = Enum.Material.SmoothPlastic
							v.Reflectance = 0
							v.CastShadow = false
						end
					end
				end)
				if i % 350 == 0 then task.wait() end
			end
			local terrain = Workspace:FindFirstChildOfClass("Terrain")
			if terrain then
				terrain.WaterWaveSize = 0; terrain.WaterWaveSpeed = 0; terrain.WaterTransparency = 1; terrain.WaterReflectance = 0
				pcall(function() sethiddenproperty(terrain, "Decoration", false) end)
			end
		end)
		isPotatoBusy = false
	end)
end

TrackConn(AntiLagBtn.MouseButton1Click:Connect(function()
	ApplyExtremePotatoAndNoWalls()
	AntiLagBtn.Text = "⚡ Tembok Dihapus & Render Diminimalkan!"
	AntiLagBtn.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
	AntiLagBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
end))

local BlackScreenGui = nil
local BlackScreenToggleBtn = Instance.new("TextButton")
BlackScreenToggleBtn.Parent = SettingsPage
BlackScreenToggleBtn.Size = UDim2.new(1, -5, 0, 36)
BlackScreenToggleBtn.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
BlackScreenToggleBtn.BackgroundTransparency = 0.2
BlackScreenToggleBtn.Text = " 📱 Black Screen (Battery Saver): [OFF]"
BlackScreenToggleBtn.TextColor3 = Color3.fromRGB(210, 225, 240)
BlackScreenToggleBtn.Font = Enum.Font.GothamMedium
BlackScreenToggleBtn.TextSize = 11
BlackScreenToggleBtn.TextXAlignment = Enum.TextXAlignment.Left
BlackScreenToggleBtn.ZIndex = 13
local bsc = Instance.new("UICorner"); bsc.CornerRadius = UDim.new(0, 6); bsc.Parent = BlackScreenToggleBtn
local isBlackScreen = false

TrackConn(BlackScreenToggleBtn.MouseButton1Click:Connect(function()
	isBlackScreen = not isBlackScreen
	BlackScreenToggleBtn.Text = " 📱 Black Screen (Battery Saver): " .. (isBlackScreen and "[ON]" or "[OFF]")
	BlackScreenToggleBtn.BackgroundColor3 = isBlackScreen and Color3.fromRGB(80, 150, 255) or Color3.fromRGB(18, 24, 38)
	if isBlackScreen then
		if not BlackScreenGui then
			BlackScreenGui = Instance.new("ScreenGui")
			BlackScreenGui.Name = "AemeathBlackScreen"
			BlackScreenGui.Parent = PlayerGui
			BlackScreenGui.DisplayOrder = 2147483647
			BlackScreenGui.IgnoreGuiInset = true
			local frame = Instance.new("Frame"); frame.Parent = BlackScreenGui; frame.Size = UDim2.new(1, 0, 1, 0); frame.BackgroundColor3 = Color3.fromRGB(6, 9, 15)
			local txt = Instance.new("TextLabel"); txt.Parent = frame; txt.Size = UDim2.new(1, 0, 0, 60); txt.Position = UDim2.new(0, 0, 0.45, 0); txt.BackgroundTransparency = 1
			txt.Text = "🌙 AEMEATH WUTHERING WAVES HUB V3 - BATTERY SAVER ACTIVE\n(Sentuh Layar Untuk Kembali)"
			txt.TextColor3 = Color3.fromRGB(80, 150, 255); txt.Font = Enum.Font.GothamBold; txt.TextSize = 12
			TrackConn(frame.InputBegan:Connect(function()
				isBlackScreen = false
				BlackScreenToggleBtn.Text = " 📱 Black Screen (Battery Saver): [OFF]"
				BlackScreenToggleBtn.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
				BlackScreenGui.Enabled = false
			end))
		else
			BlackScreenGui.Enabled = true
		end
	elseif BlackScreenGui then
		BlackScreenGui.Enabled = false
	end
end))

local WebhookToggleBtn = Instance.new("TextButton")
WebhookToggleBtn.Parent = SettingsPage
WebhookToggleBtn.Size = UDim2.new(1, -5, 0, 36)
WebhookToggleBtn.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
WebhookToggleBtn.BackgroundTransparency = 0.2
WebhookToggleBtn.Text = " Webhook Server-Wide (Rare & Core): " .. (getgenv().TyoConfig.WebhookEnabled and "[ON]" or "[OFF]")
WebhookToggleBtn.TextColor3 = Color3.fromRGB(210, 225, 240)
WebhookToggleBtn.Font = Enum.Font.GothamMedium
WebhookToggleBtn.TextSize = 11
WebhookToggleBtn.TextXAlignment = Enum.TextXAlignment.Left
WebhookToggleBtn.ZIndex = 13
local wtc = Instance.new("UICorner"); wtc.CornerRadius = UDim.new(0, 6); wtc.Parent = WebhookToggleBtn
TrackConn(WebhookToggleBtn.MouseButton1Click:Connect(function()
	getgenv().TyoConfig.WebhookEnabled = not getgenv().TyoConfig.WebhookEnabled
	WebhookToggleBtn.Text = " Webhook Server-Wide (Rare & Core): " .. (getgenv().TyoConfig.WebhookEnabled and "[ON]" or "[OFF]")
	SaveConfig()
end))

local WebhookBox = Instance.new("TextBox")
WebhookBox.Parent = SettingsPage
WebhookBox.Size = UDim2.new(1, -5, 0, 36)
WebhookBox.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
WebhookBox.BackgroundTransparency = 0.2
WebhookBox.PlaceholderText = "Paste Discord Webhook URL di sini..."
WebhookBox.PlaceholderColor3 = Color3.fromRGB(90, 110, 140)
WebhookBox.Text = tostring(getgenv().TyoConfig.WebhookUrl or "")
WebhookBox.TextColor3 = Color3.fromRGB(210, 225, 240)
WebhookBox.Font = Enum.Font.GothamMedium
WebhookBox.TextSize = 11
WebhookBox.ZIndex = 13
local wbc = Instance.new("UICorner"); wbc.CornerRadius = UDim.new(0, 6); wbc.Parent = WebhookBox
TrackConn(WebhookBox.FocusLost:Connect(function() getgenv().TyoConfig.WebhookUrl = WebhookBox.Text; SaveConfig() end))

local TestWebhookBtn = Instance.new("TextButton")
TestWebhookBtn.Parent = SettingsPage
TestWebhookBtn.Size = UDim2.new(1, -5, 0, 34)
TestWebhookBtn.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
TestWebhookBtn.Text = "🧪 Test Kirim Webhook ke Discord"
TestWebhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TestWebhookBtn.Font = Enum.Font.GothamBold
TestWebhookBtn.TextSize = 11
TestWebhookBtn.ZIndex = 13
local twc = Instance.new("UICorner"); twc.CornerRadius = UDim.new(0, 6); twc.Parent = TestWebhookBtn
TrackConn(TestWebhookBtn.MouseButton1Click:Connect(function()
	pcall(function()
		local url = getgenv().TyoConfig.WebhookUrl
		if not url or url == "" or not string.find(url, "api/webhooks") then
			TestWebhookBtn.Text = "❌ URL Webhook Salah / Belum Diisi!"
			task.wait(2)
			if IsAlive() then TestWebhookBtn.Text = "🧪 Test Kirim Webhook ke Discord" end
			return
		end
		local requestFunc = GetHttpRequestFunc()
		if requestFunc then
			requestFunc({
				Url = url, Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = HttpService:JSONEncode({ ["content"] = "✅ **Aemeath Hub V3 Webhook Test Berhasil!**" })
			})
			TestWebhookBtn.Text = "✅ Pesan Test Berhasil Dikirim!"
		else
			TestWebhookBtn.Text = "❌ Executor Tidak Mendukung Request!"
		end
		task.wait(2)
		if IsAlive() then TestWebhookBtn.Text = "🧪 Test Kirim Webhook ke Discord" end
	end)
end))

local SaveConfigBtn = Instance.new("TextButton")
SaveConfigBtn.Parent = SettingsPage
SaveConfigBtn.Size = UDim2.new(1, -5, 0, 34)
SaveConfigBtn.BackgroundColor3 = Color3.fromRGB(80, 255, 200)
SaveConfigBtn.Text = "💾 Simpan Konfigurasi (Manual Save)"
SaveConfigBtn.TextColor3 = Color3.fromRGB(12, 16, 26)
SaveConfigBtn.Font = Enum.Font.GothamBold
SaveConfigBtn.TextSize = 11
SaveConfigBtn.ZIndex = 13
local scc = Instance.new("UICorner"); scc.CornerRadius = UDim.new(0, 6); scc.Parent = SaveConfigBtn
TrackConn(SaveConfigBtn.MouseButton1Click:Connect(function() SaveConfig(); SaveConfigBtn.Text = "✅ Config Berhasil Disimpan!"; task.wait(1.5); if IsAlive() then SaveConfigBtn.Text = "💾 Simpan Konfigurasi (Manual Save)" end end))

local LoadConfigBtn = Instance.new("TextButton")
LoadConfigBtn.Parent = SettingsPage
LoadConfigBtn.Size = UDim2.new(1, -5, 0, 34)
LoadConfigBtn.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
LoadConfigBtn.Text = "📂 Muat Konfigurasi (Manual Load)"
LoadConfigBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
LoadConfigBtn.Font = Enum.Font.GothamBold
LoadConfigBtn.TextSize = 11
LoadConfigBtn.ZIndex = 13
local lcc = Instance.new("UICorner"); lcc.CornerRadius = UDim.new(0, 6); lcc.Parent = LoadConfigBtn
TrackConn(LoadConfigBtn.MouseButton1Click:Connect(function() LoadConfig(); TitleCoordFrame.Visible = (getgenv().TyoConfig.ShowCoordUnderTitle == true); LoadConfigBtn.Text = "✅ Config Berhasil Dimuat!"; task.wait(1.5); if IsAlive() then LoadConfigBtn.Text = "📂 Muat Konfigurasi (Manual Load)" end end))

local ResetConfigBtn = Instance.new("TextButton")
ResetConfigBtn.Parent = SettingsPage
ResetConfigBtn.Size = UDim2.new(1, -5, 0, 34)
ResetConfigBtn.BackgroundColor3 = Color3.fromRGB(220, 70, 70)
ResetConfigBtn.Text = "🔄 Reset Konfigurasi"
ResetConfigBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ResetConfigBtn.Font = Enum.Font.GothamBold
ResetConfigBtn.TextSize = 11
ResetConfigBtn.ZIndex = 13
local rcc = Instance.new("UICorner"); rcc.CornerRadius = UDim.new(0, 6); rcc.Parent = ResetConfigBtn
TrackConn(ResetConfigBtn.MouseButton1Click:Connect(function() ResetConfig(); TitleCoordFrame.Visible = (getgenv().TyoConfig.ShowCoordUnderTitle == true); ResetConfigBtn.Text = "🔄 Config Direset!"; task.wait(1.5); if IsAlive() then ResetConfigBtn.Text = "🔄 Reset Konfigurasi" end end))

----------------------------------------------------
-- BOTTOM PANEL: SESSION STAT TRACKER
----------------------------------------------------
local StatLabel = Instance.new("TextLabel")
StatLabel.Parent = StatPanel
StatLabel.Size = UDim2.new(1, -10, 1, 0)
StatLabel.Position = UDim2.new(0, 5, 0, 0)
StatLabel.BackgroundTransparency = 1
StatLabel.Text = "📊 Total Ikan: 0 | ⏱️ Play Time: 00s"
StatLabel.TextColor3 = Color3.fromRGB(80, 150, 255)
StatLabel.Font = Enum.Font.GothamBold
StatLabel.TextSize = 10
StatLabel.TextXAlignment = Enum.TextXAlignment.Left
StatLabel.ZIndex = 12

task.spawn(function()
	while IsAlive() do
		pcall(function()
			local elapsed = os.time() - getgenv().SessionStartTime
			local hours = math.floor(elapsed / 3600)
			local mins = math.floor((elapsed % 3600) / 60)
			local secs = elapsed % 60
			local timeStr = hours > 0 and string.format("%02dh %02dm %02ds", hours, mins, secs)
				or (mins > 0 and string.format("%02dm %02ds", mins, secs) or string.format("%02ds", secs))
			StatLabel.Text = string.format("📊 Total Ikan: %d | ⏱️ Play: %s", getgenv().TotalFishCaught, timeStr)
		end)
		task.wait(1)
	end
end)

----------------------------------------------------
-- FLOATING BUTTON
----------------------------------------------------
local Float = Instance.new("ImageButton")
Float.Parent = Gui
Float.Size = UDim2.new(0, 48, 0, 48)
Float.Position = UDim2.new(0, 20, 0, 120)
Float.BackgroundColor3 = Color3.fromRGB(16, 21, 35)
Float.Image = "rbxassetid://137785805499299"
Float.ScaleType = Enum.ScaleType.Crop
Float.Active = true
Float.Selectable = true
Float.ZIndex = 2147483647

local flCorner = Instance.new("UICorner"); flCorner.CornerRadius = UDim.new(1, 0); flCorner.Parent = Float
local flStroke = Instance.new("UIStroke"); flStroke.Parent = Float; flStroke.Color = Color3.fromRGB(80, 150, 255); flStroke.Thickness = 2

local isFloatClick = MakeDraggable(Float, Float)
TrackConn(Float.MouseButton1Click:Connect(function()
	if isFloatClick() then Main.Visible = not Main.Visible end
end))

print("Aemeath Wuthering Waves Hub V3 + Auto Trade Loaded Successfully!")
