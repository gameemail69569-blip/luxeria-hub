--[[
	╔══════════════════════════════════════════════════════╗
	║          LUXERIA HUB - PRISON LIFE                  ║
	║         Client-Sided Utility Script                  ║
	║         SHARP EDITION — Revamped UI                  ║
	╚══════════════════════════════════════════════════════╝
]]

-- NOTE: The Luau LSP warns about ~500 "Undefined global" entries for Roblox
-- engine APIs (game, Instance, Color3, Vector3, etc.) and executor functions
-- (getgc, hookfunction, newcclosure, etc.). These are NOT real errors — they
-- are expected in any Roblox exploit script and have zero runtime impact.
-- To silence them, see the .luaurc config in this directory.

local SCRIPT_OK, SCRIPT_ERR = pcall(function()

-- ============================
-- SERVICES
-- ============================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

-- ============================
-- CONSTANTS
-- ============================
local LocalPlayer = Players.LocalPlayer
local DISCORD_INVITE_URL = "https://discord.gg/luxeria"

-- ============================
-- COLOR DEFAULTS
-- ============================
_G.FriendColor = Color3.fromRGB(0, 160, 255)
_G.EnemyColor = Color3.fromRGB(255, 60, 90)
_G.UseTeamColor = true

-- ============================
-- SHARP FONT CONSTANTS
-- ============================
-- Safe font fallback — Gotham may not exist on all executors
local function safeFont(name)
	local ok, result = pcall(function() return Enum.Font[name] end)
	if ok and result then return result end
	-- Fallbacks
	local fallbacks = {
		GothamBlack = "SourceSansBold",
		GothamBold = "SourceSansBold",
		GothamSemibold = "SourceSansSemibold",
		Gotham = "SourceSans",
		GothamMedium = "SourceSans",
	}
	local fallbackName = fallbacks[name] or "SourceSans"
	local ok2, fallback = pcall(function() return Enum.Font[fallbackName] end)
	return (ok2 and fallback) or Enum.Font.SourceSans
end

local FONT = {
	black = safeFont("GothamBlack"),
	bold = safeFont("GothamBold"),
	semibold = safeFont("GothamSemibold"),
	regular = safeFont("Gotham"),
	medium = safeFont("GothamMedium"),
}

-- ============================
-- SETTINGS
-- ============================
local Settings = {
	-- Aimbot
	enabled = true,
	toggle_aimbot_key = Enum.KeyCode.G,
	selected_aimbot_teams = {
		["All Inmates"] = true,
		Guards = true,
		Criminals = true,
		["Hostile Inmates"] = false,
		["Trespassing Inmates"] = false,
	},
	selected_hit_parts = {
		Head = true,
		Torso = true,
		["Right Arm"] = false,
		["Left Arm"] = false,
		["Right Leg"] = false,
		["Left Leg"] = false,
	},
	fov_size = 180,
	fov_color = Color3.fromRGB(120, 140, 255),
	hit_chance = 75,
	show_fov = true,
	visible_check = true,
	forcefield_check = true,
	autoshoot = false,

	-- ESP
	esp_enabled = true,
	selected_esp_teams = {
		Inmates = true,
		Guards = true,
		Criminals = true,
	},

	-- UI
	ui_color = Color3.fromRGB(120, 140, 255),
	main_bg_color = Color3.fromRGB(18, 20, 26),
	hide_ui_key = Enum.KeyCode.RightAlt,
	minimize_ui_key = Enum.KeyCode.RightShift,

	-- Movement
	noclip_key = Enum.KeyCode.N,
	fly_key = Enum.KeyCode.F,
	speed_key = Enum.KeyCode.X,

	-- Combat
	antitase = true,
	invisible = false,
	anti_invisible = false,
	infinite_stamina = false,
}

-- ============================
-- STATE
-- ============================
local HitboxEnabled = false
local HitboxSize = 10
local HitboxTransparency = 0.5
local OriginalSizes = {}
local HitboxConnections = {}

local noclipEnabled = false
local noclipConnection = nil

local flying = false
local flySpeed = 50
local flyConnection = nil
local flyBV = nil
local flyBG = nil

local infiniteJumpEnabled = false
local speedHackEnabled = false
local customWalkSpeed = 16
local defaultWalkSpeed = 16

local saved_position = nil

local vehicleFlyEnabled = false
local vehicleFlyHeight = 0
local vehicleMaxSpeedEnabled = false
local vehicleMaxSpeed = 110
local carContainer = Workspace:WaitForChild("CarContainer", 10)
local currentVehicle = nil
local vehicleSeatConnection = nil

-- Weapon giver
local remotes = ReplicatedStorage:WaitForChild("Remotes", 5)
local giverRemote = remotes and remotes:WaitForChild("GiverPressed", 5)
local shootRemote = nil
pcall(function()
	local gunRemotes = ReplicatedStorage:WaitForChild("GunRemotes", 5)
	if gunRemotes then
		shootRemote = gunRemotes:WaitForChild("ShootEvent", 5)
	end
end)

local AutoShootGunTracers = nil
pcall(function()
	local sharedModules = ReplicatedStorage:WaitForChild("SharedModules", 5)
	local tracersModule = sharedModules and sharedModules:WaitForChild("GunTracers", 5)
	if tracersModule then
		AutoShootGunTracers = require(tracersModule)
	end
end)

-- ============================
-- WEAPON DATA
-- ============================
local WEAPONS = {
	M4A1 = {
		targetPos = CFrame.new(847, 91, 2229),
		giverModel = Workspace:FindFirstChild("M4A1Giver") or Workspace:FindFirstChild("TouchGiver"),
	},
	["Remington 870"] = {
		targetPos = CFrame.new(820.298583984375, 77.85000610351562, 2229.396240234375),
	},
	MP5 = {
		targetPos = CFrame.new(813.6986694335938, 77.85000610351562, 2229.396240234375),
	},
	["AK-47"] = {
		targetPos = CFrame.new(-931.7928466796875, 71.27831268310547, 2039.2554931640625),
	},
	FAL = {
		targetPos = CFrame.new(-903, 94, 2047),
	},
	M700 = {
		targetPos = CFrame.new(836, 91, 2229),
	},
}

-- Try to discover weapon givers automatically
pcall(function()
	for _, giver in ipairs(Workspace:QueryDescendants("#TouchGiver")) do
		if giver and giver:IsA("Model") then
			local pos = giver:GetPivot().Position
			local x = math.floor(pos.X)
			local weaponName = nil

			if x == 847 then weaponName = "M4A1"
			elseif x == 820 then weaponName = "Remington 870"
			elseif x == 813 then weaponName = "MP5"
			elseif x == -932 then weaponName = "AK-47"
			elseif x == -903 then weaponName = "FAL"
			elseif x == 835 then weaponName = "M700"
			end

			if weaponName and WEAPONS[weaponName] then
				WEAPONS[weaponName].targetPos = CFrame.new(pos.X, pos.Y - 10, pos.Z)
				WEAPONS[weaponName].giverModel = giver
			end
		end
	end
end)

-- ============================
-- UI THEME TRACKING
-- ============================
local theme_switches = {}
local theme_sliders = {}
local theme_labels = {}
local connections = {}


-- ============================
-- UTILITY FUNCTIONS
-- ============================

local function playSound(soundId, pitch)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. tostring(soundId)
	sound.Volume = 0.5
	sound.Pitch = pitch or 1
	sound.Parent = Workspace
	sound:Play()
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
end

local function getRoot(char)
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function teleportTo(cframe)
	local char = LocalPlayer.Character
	if char then
		local hrp = getRoot(char)
		if hrp then
			hrp.CFrame = cframe
		else
			char:PivotTo(cframe)
		end
	end
end

local function getPlayerTeamName(player)
	if player.Team then
		return player.Team.Name
	end
	return "Inmates"
end

local function hasForcefield(player)
	local char = player.Character
	if not char then return false end
	return char:FindFirstChildOfClass("ForceField") ~= nil
end

local function isVisible(targetCharacter)
	if not targetCharacter then return false end
	local targetHRP = targetCharacter:FindFirstChild("HumanoidRootPart")
	if not targetHRP then return false end
	local localChar = LocalPlayer.Character
	local localHRP = localChar and localChar:FindFirstChild("HumanoidRootPart")
	if not localHRP then return false end
	local origin = targetHRP.Position
	local direction = localHRP.Position - origin
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { LocalPlayer.Character, targetCharacter }
	local result = Workspace:Raycast(origin, direction, params)
	return result == nil
end

local function passesAimbotFilter(targetPlayer)
	local char = targetPlayer.Character
	if not char then return false end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid or (humanoid.Health <= 0) then return false end
	if Settings.forcefield_check and hasForcefield(targetPlayer) then return false end

	local targetTeam = getPlayerTeamName(targetPlayer)
	local isSelected = Settings.selected_aimbot_teams[targetTeam] == true

	if not isSelected and (targetTeam == "Inmates") then
		if Settings.selected_aimbot_teams["Hostile Inmates"]
			and (char:GetAttribute("Hostile") == true) then
			isSelected = true
		elseif Settings.selected_aimbot_teams["Trespassing Inmates"]
			and (char:GetAttribute("Trespassing") == true) then
			isSelected = true
		end
	end

	if not isSelected then return false end
	if Settings.visible_check and not isVisible(char) then return false end
	return true
end

local function passesEspFilter(targetPlayer)
	local targetTeam = getPlayerTeamName(targetPlayer)
	return Settings.selected_esp_teams[targetTeam] == true
end

local function isEnemyTeam(player)
	local myTeam = getPlayerTeamName(LocalPlayer)
	local theirTeam = getPlayerTeamName(player)
	if myTeam == "Guards" then
		return theirTeam == "Criminals" or theirTeam == "Hostile Inmates" or theirTeam == "Trespassing Inmates"
	elseif myTeam == "Criminals" then
		return theirTeam == "Guards"
	end
	return false
end


-- ============================
-- NOCLIP
-- ============================
local function noclipStep()
	local char = LocalPlayer.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide then
			part.CanCollide = false
		end
	end
end

local function toggleNoclip(val)
	if val == nil then
		noclipEnabled = not noclipEnabled
	else
		noclipEnabled = val
	end

	if noclipEnabled then
		if not noclipConnection then
			noclipConnection = RunService.Stepped:Connect(noclipStep)
		end
	elseif noclipConnection then
		noclipConnection:Disconnect()
		noclipConnection = nil
	end

	if set_noclip_switch then
		set_noclip_switch(noclipEnabled)
	end
end

-- Hook character collision functions
pcall(function()
	local hook = newcclosure(function() end)
	for _, obj in next, getgc(false) do
		if typeof(obj) == "function" then
			local ok, source = pcall(function() return debug.info(obj, "s") end)
			if ok and source and source:find("CharacterCollision") then
				pcall(hookfunction, obj, hook)
			end
		end
	end
end)

-- ============================
-- FLY
-- ============================
local function stopFly()
	flying = false
	if flyConnection then
		flyConnection:Disconnect()
		flyConnection = nil
	end
	if flyBV then
		flyBV:Destroy()
		flyBV = nil
	end
	if flyBG then
		flyBG:Destroy()
		flyBG = nil
	end
	local char = LocalPlayer.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.PlatformStand = false
		end
	end
end

local function startFly()
	stopFly()
	local char = LocalPlayer.Character
	if not char then return end
	local hrp = getRoot(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end

	flying = true
	flyBG = Instance.new("BodyGyro")
	flyBG.P = 90000
	flyBG.maxTorque = Vector3.new(8999999488, 8999999488, 8999999488)
	flyBG.cframe = hrp.CFrame
	flyBG.Parent = hrp

	flyBV = Instance.new("BodyVelocity")
	flyBV.velocity = Vector3.zero
	flyBV.maxForce = Vector3.new(8999999488, 8999999488, 8999999488)
	flyBV.Parent = hrp

	hum.PlatformStand = true

	local CONTROL = { F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0 }
	local camera = Workspace.CurrentCamera

	flyConnection = RunService.RenderStepped:Connect(function()
		if not flying or not hrp or not hrp.Parent then
			stopFly()
			return
		end

		local Space = UserInputService:IsKeyDown(Enum.KeyCode.Space)
		local Shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		local W = UserInputService:IsKeyDown(Enum.KeyCode.W)
		local A = UserInputService:IsKeyDown(Enum.KeyCode.A)
		local S = UserInputService:IsKeyDown(Enum.KeyCode.S)
		local D = UserInputService:IsKeyDown(Enum.KeyCode.D)

		CONTROL.F = (W and (flySpeed * 2) or 0) - (S and (flySpeed * 2) or 0)
		CONTROL.Q = (A and (flySpeed * 1.5) or 0) - (D and (flySpeed * 1.5) or 0)
		CONTROL.E = (Space and (flySpeed * 1.25) or 0) - (Shift and (flySpeed * 1.25) or 0)

		local lookVector = camera.CFrame.LookVector
		local rightVector = camera.CFrame.RightVector
		local upVector = Vector3.new(0, ((Space and 1 or 0) - (Shift and 1 or 0)), 0)

		flyBG.cframe = CFrame.new(hrp.Position, hrp.Position + lookVector)
		flyBV.velocity = (lookVector * CONTROL.F) + (rightVector * CONTROL.Q) + (upVector * flySpeed)
	end)
end

local function toggleFly(val)
	if val == nil then
		if flying then stopFly() else startFly() end
	elseif val then
		startFly()
	else
		stopFly()
	end
	if set_fly_switch then
		set_fly_switch(flying)
	end
end


-- ============================
-- SPEED HACK & INFINITE JUMP
-- ============================
local function setWalkSpeed(val)
	customWalkSpeed = val
	if speedHackEnabled then
		local char = LocalPlayer.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = val end
		end
	end
end

local function toggleSpeedHack(val)
	if val == nil then
		speedHackEnabled = not speedHackEnabled
	else
		speedHackEnabled = val
	end

	local char = LocalPlayer.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = speedHackEnabled and customWalkSpeed or defaultWalkSpeed
		end
	end
	if set_speed_switch then
		set_speed_switch(speedHackEnabled)
	end
end

-- Infinite Jump
local infiniteJumpConnection = nil
local function onJumpRequest(char, jumpPower)
	if infiniteJumpEnabled then
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum:GetState() == Enum.HumanoidStateType.Jumping then
			hum:ChangeState(Enum.HumanoidStateType.Seated)
			task.wait(0.01)
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			local hrp = getRoot(char)
			if hrp then
				local bv = Instance.new("BodyVelocity")
				bv.Velocity = Vector3.new(0, (jumpPower or 50) * 1.5, 0)
				bv.MaxForce = Vector3.new(0, 8999999488, 0)
				bv.Parent = hrp
				Debris:AddItem(bv, 0.05)
			end
		end
	end
end

local function toggleInfiniteJump(val)
	if val == nil then
		infiniteJumpEnabled = not infiniteJumpEnabled
	else
		infiniteJumpEnabled = val
	end
end

-- Hook humanoid jump
local jumpConnection = nil
pcall(function()
	local hook = hookmetamethod(game, "__namecall", function(self, ...)
		if not checkcaller() and getnamecallmethod() == "LoadAnimation" and infiniteJumpEnabled then
			task.spawn(function()
				onJumpRequest(LocalPlayer.Character, 50)
			end)
		end
		return hook(self, ...)
	end)
end)

-- Also check UserInputService for jump
	pcall(function()
		table.insert(connections, UserInputService.JumpRequest:Connect(function()
			if infiniteJumpEnabled then
				local char = LocalPlayer.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum then
					task.spawn(function()
						onJumpRequest(char, 50)
					end)
				end
			end
		end))
	end)

-- Character added hook for speed hack
local function onCharacterAdded(char)
	if speedHackEnabled then
		local hum = char:WaitForChild("Humanoid", 5)
		if hum then hum.WalkSpeed = customWalkSpeed end
	end
	if noclipEnabled then
		local hum = char:WaitForChild("Humanoid", 5)
		if hum then
			hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
				if noclipEnabled then
					for _, part in ipairs(char:GetDescendants()) do
						if part:IsA("BasePart") then
							part.CanCollide = false
						end
					end
				end
			end)
		end
	end
end
table.insert(connections, LocalPlayer.CharacterAdded:Connect(onCharacterAdded))


-- ============================
-- ESP
-- ============================

local function createHighlight(color, parent)
	local h = Instance.new("Highlight")
	h.Name = "LuxeriaESP"
	h.FillColor = color
	h.OutlineColor = Color3.fromRGB(255, 255, 255)
	h.FillTransparency = 0.4
	h.OutlineTransparency = 0
	h.Parent = parent
	return h
end

local function updateHighlightColor(h)
	if not h then return end
	if h.FillColor == _G.FriendColor then
		h.FillColor = _G.FriendColor or Color3.fromRGB(0, 160, 255)
	elseif h.FillColor == _G.EnemyColor then
		h.FillColor = _G.EnemyColor or Color3.fromRGB(255, 60, 90)
	end
end

-- ESP name tags
local function createNameTag(player, color)
	local char = player.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local existing = char:FindFirstChild("LuxeriaNametag")
	if existing then return end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "LuxeriaNametag"
	billboard.Size = UDim2.new(0, 200, 0, 36)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = char

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = player.Name
	nameLabel.TextColor3 = color
	nameLabel.TextSize = 14
	nameLabel.Font = FONT.semibold
	nameLabel.TextStrokeTransparency = 0.5
	nameLabel.Parent = billboard
end

local function loadCharacter(player)
	local char = player.Character
	if not char then return end

	local teamName = getPlayerTeamName(player)
	local isEnemy = isEnemyTeam(player)

	-- Highlight
	local existing = char:FindFirstChild("LuxeriaESP")
	if existing then existing:Destroy() end

	local fillColor = _G.FriendColor or Color3.fromRGB(0, 160, 255)
	if isEnemy then
		fillColor = _G.EnemyColor or Color3.fromRGB(255, 60, 90)
	elseif not _G.UseTeamColor then
		fillColor = Color3.fromRGB(120, 140, 255)
	end

	local highlight = createHighlight(fillColor, char)

	-- Health bar
	local existingBar = char:FindFirstChild("LuxeriaHealthBar")
	if existingBar then existingBar:Destroy() end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "LuxeriaHealthBar"
	billboard.Size = UDim2.new(0, 80, 0, 6)
	billboard.StudsOffset = Vector3.new(0, 3.8, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = char

	local bgBar = Instance.new("Frame")
	bgBar.Size = UDim2.new(1, 0, 1, 0)
	bgBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	bgBar.BorderSizePixel = 0
	bgBar.Parent = billboard

	local healthBar = Instance.new("Frame")
	healthBar.Name = "Bar"
	healthBar.Size = UDim2.new(1, 0, 1, 0)
	healthBar.BackgroundColor3 = fillColor
	healthBar.BorderSizePixel = 0
	healthBar.Parent = bgBar

	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		local function updateHealth()
			local health = hum.Health
			local maxHealth = hum.MaxHealth
			local ratio = math.clamp(health / maxHealth, 0, 1)
			healthBar.Size = UDim2.new(ratio, 0, 1, 0)
			if ratio > 0.5 then
				healthBar.BackgroundColor3 = Color3.fromRGB(60, 220, 80)
			elseif ratio > 0.25 then
				healthBar.BackgroundColor3 = Color3.fromRGB(240, 200, 40)
			else
				healthBar.BackgroundColor3 = Color3.fromRGB(240, 60, 60)
			end
		end
		updateHealth()
		local conn
		conn = hum:GetPropertyChangedSignal("Health"):Connect(updateHealth)
		table.insert(HitboxConnections, conn)
	end

	-- Update team color when globals change
	table.insert(HitboxConnections, highlight:GetPropertyChangedSignal("FillColor"):Connect(function()
		updateHighlightColor(highlight)
	end))
end

local function unloadCharacter(player)
	local char = player.Character
	if char then
		local esp = char:FindFirstChild("LuxeriaESP")
		if esp then esp:Destroy() end
		local nametag = char:FindFirstChild("LuxeriaNametag")
		if nametag then nametag:Destroy() end
		local healthBar = char:FindFirstChild("LuxeriaHealthBar")
		if healthBar then healthBar:Destroy() end
	end
end

local function loadPlayer(player)
	loadCharacter(player)
	local function onCharAdded(char)
		task.wait(0.5)
		if Settings.esp_enabled and passesEspFilter(player) then
			loadCharacter(player)
		end
	end
	table.insert(HitboxConnections, player.CharacterAdded:Connect(onCharAdded))
end


-- ============================
-- INVISIBLE
-- ============================
local invisibleParts = {}

local function toggleInvisible(val)
	if val == nil then val = not Settings.invisible end
	Settings.invisible = val
	local char = LocalPlayer.Character
	if not char then return end

	if val then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.Transparency < 1 then
				table.insert(invisibleParts, { part, part.Transparency, part.LocalTransparencyModifier })
				part.Transparency = 1
			end
		end
	else
		for _, data in ipairs(invisibleParts) do
			local p = data[1]
			if p and p.Parent then
				p.Transparency = data[2]
			end
		end
		invisibleParts = {}
	end
end

table.insert(connections, LocalPlayer.CharacterAdded:Connect(function(char)
	if Settings.invisible then
		task.wait(0.1)
		toggleInvisible(true)
	end
end))


-- ============================
-- ANTI-INVISIBLE
-- ============================
local antiInvisibleConnection = nil

local function toggleAntiInvisible(val)
	if val == nil then val = not Settings.anti_invisible end
	Settings.anti_invisible = val

	if antiInvisibleConnection then
		antiInvisibleConnection:Disconnect()
		antiInvisibleConnection = nil
	end

	if val then
		antiInvisibleConnection = RunService.RenderStepped:Connect(function()
			if not Settings.esp_enabled then return end
			for _, v in ipairs(Players:GetPlayers()) do
				if v ~= LocalPlayer and v.Character then
					local char = v.Character
					for _, desc in ipairs(char:GetDescendants()) do
						if desc:IsA("BasePart") and desc.Transparency >= 0.95 then
							desc.Transparency = 0.5
						end
					end
				end
			end
		end)
	end
end


-- ============================
-- INFINITE STAMINA
-- ============================
local staminaConn = nil

local function toggleInfiniteStamina(val)
	if val == nil then val = not Settings.infinite_stamina end
	Settings.infinite_stamina = val

	if staminaConn then staminaConn:Disconnect(); staminaConn = nil end

	if val then
		staminaConn = RunService.Heartbeat:Connect(function()
			local char = LocalPlayer.Character
			if char then
				local stamina = char:FindFirstChild("Stamina")
				if stamina and stamina:IsA("NumberValue") then
					stamina.Value = 100
				end
			end
		end)
	end
end


-- ============================
-- ANTI-TASE
-- ============================
pcall(function()
	local mt = getrawmetatable(game)
	if mt then
		local oldNamecall = mt.__namecall
		setreadonly(mt, false)
		mt.__namecall = newcclosure(function(self, ...)
			local method = getnamecallmethod()
			if not checkcaller() and method == "FireServer" then
				if self.Name == "Wooo" or (tostring(self):find("Tase") or tostring(self):find("tase")) then
					if Settings.antitase then
						return
					end
				end
			end
			return oldNamecall(self, ...)
		end)
		setreadonly(mt, true)
	end
end)

pcall(function()
	for _, obj in next, getgc(true) do
		if typeof(obj) == "function" then
			local ok, source = pcall(function() return debug.info(obj, "s") end)
			if ok and source and (source:find("TasePlayer") or source:find("stunPlayer")) then
				pcall(hookfunction, obj, function() end)
			end
		end
	end
end)


-- ============================
-- HITBOX EXTENDER
-- ============================
local function enlargeHitboxes(char)
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.CanQuery then
			local originalSize = OriginalSizes[part]
			if not originalSize then
				OriginalSizes[part] = part.Size
			end
			part.Size = part.Size * (HitboxSize / 5)
			part.Transparency = HitboxTransparency
			part.CanCollide = false
			part.Massless = true
		end
	end
end

local function restoreHitboxes(char)
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			local originalSize = OriginalSizes[part]
			if originalSize then
				part.Size = originalSize
				OriginalSizes[part] = nil
			end
			part.Transparency = 0
		end
	end
end

local function enableHitbox()
	for _, v in ipairs(Players:GetPlayers()) do
		if v ~= LocalPlayer and v.Character then
			enlargeHitboxes(v.Character)
		end
	end
	local function onCharAdded(player)
		if player ~= LocalPlayer then
			local char = player.Character or player.CharacterAdded:Wait()
			enlargeHitboxes(char)
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local conn = plr.CharacterAdded:Connect(function(char)
				enlargeHitboxes(char)
			end)
			table.insert(HitboxConnections, conn)
		end
	end
end

local function disableHitbox()
	for _, v in ipairs(Players:GetPlayers()) do
		if v ~= LocalPlayer and v.Character then
			restoreHitboxes(v.Character)
		end
	end
	for _, conn in ipairs(HitboxConnections) do
		conn:Disconnect()
	end
	HitboxConnections = {}
end


-- ============================
-- AIMBOT (SILENT AIM)
-- ============================
local TargetPartPriority = {
	Head = Vector3.new(0, 0.5, 0),
	Torso = Vector3.new(0, 0, 0),
	["Right Arm"] = Vector3.new(0.5, 0, 0),
	["Left Arm"] = Vector3.new(-0.5, 0, 0),
	["Right Leg"] = Vector3.new(0.25, -0.5, 0),
	["Left Leg"] = Vector3.new(-0.25, -0.5, 0),
}

local function getTargetOffset()
	for _, partName in ipairs({ "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }) do
		if Settings.selected_hit_parts[partName] then
			return TargetPartPriority[partName] or Vector3.new(0, 0.5, 0)
		end
	end
	return Vector3.new(0, 0.5, 0)
end

-- Weapon giver
local function getWeapon(name)
	local data = WEAPONS[name]
	if not data then return end
	if data.targetPos then
		teleportTo(data.targetPos)
		task.wait(0.6)
		if giverRemote then
			giverRemote:FireServer()
		end
	else
		local char = LocalPlayer.Character
		if char then
			local tool = char:FindFirstChildOfClass("Tool")
			if not tool then
				local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
				if backpack then
					tool = backpack:FindFirstChildOfClass("Tool")
				end
			end
			if tool and tool.Name == name then
				tool.Parent = char
			end
		end
	end
end


-- ============================
-- VEHICLE FLY
-- ============================
local function flipVehicleInstance()
	if currentVehicle and currentVehicle.Parent then
		local seat = currentVehicle:FindFirstChildWhichIsA("VehicleSeat")
		if seat then
			local cframe = seat.CFrame
			seat.CFrame = CFrame.new(cframe.Position, cframe.Position + Vector3.new(0, 0, -1))
		else
			currentVehicle:SetPrimaryPartCFrame(CFrame.new(currentVehicle:GetPivot().Position + Vector3.new(0, 5, 0)))
		end
	end
end

local function enterVehicle(seat)
	if not seat then return end
	currentVehicle = seat.Parent
end

-- Hook vehicle seat
pcall(function()
	for _, v in ipairs(Workspace:GetDescendants()) do
		if v:IsA("VehicleSeat") and not v:FindFirstChild("LuxeriaVFLink") then
			local f = Instance.new("Folder")
			f.Name = "LuxeriaVFLink"
			f.Parent = v
			v:GetPropertyChangedSignal("Occupant"):Connect(function()
				if v.Occupant and v.Occupant.Parent == LocalPlayer.Character then
					enterVehicle(v)
				elseif not v.Occupant and currentVehicle == v.Parent then
					currentVehicle = nil
				end
			end)
		end
	end
	table.insert(connections, Workspace.DescendantAdded:Connect(function(desc)
		if desc:IsA("VehicleSeat") then
			task.wait(0.1)
			if desc:FindFirstChild("LuxeriaVFLink") then return end
			local f = Instance.new("Folder")
			f.Name = "LuxeriaVFLink"
			f.Parent = desc
			desc:GetPropertyChangedSignal("Occupant"):Connect(function()
				if desc.Occupant and desc.Occupant.Parent == LocalPlayer.Character then
					enterVehicle(desc)
				elseif not desc.Occupant and currentVehicle == desc.Parent then
					currentVehicle = nil
				end
			end)
		end
	end))
end)

local vehicleFlyConnection = nil
local function stopVehicleFly()
	vehicleFlyEnabled = false
	if vehicleFlyConnection then
		vehicleFlyConnection:Disconnect()
		vehicleFlyConnection = nil
	end
end

local function startVehicleFly()
	stopVehicleFly()
	vehicleFlyEnabled = true

	vehicleFlyConnection = RunService.RenderStepped:Connect(function()
		if not vehicleFlyEnabled or not currentVehicle then
			if not currentVehicle then stopVehicleFly() end
			return
		end

		local seat = currentVehicle:FindFirstChildWhichIsA("VehicleSeat")
		if not seat then return end

		local hrp = currentVehicle:FindFirstChildWhichIsA("BasePart")
		if not hrp then return end

		local Q = UserInputService:IsKeyDown(Enum.KeyCode.Q)
		local E = UserInputService:IsKeyDown(Enum.KeyCode.E)
		local targetHeight = vehicleFlyHeight

		local currentPos = hrp.Position
		local lookVec = Workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if lookVec.Magnitude > 0 then
			lookVec = lookVec.Unit
		end

		local newCF = CFrame.new(currentPos + Vector3.new(0, (Q and 5 or 0) - (E and 5 or 0)), currentPos + lookVec)
		hrp.CFrame = newCF

		local targetY = currentPos.Y + (Q and 5 or 0) - (E and 5 or 0)
		hrp.CFrame = CFrame.new(currentPos.X, targetY, currentPos.Z) * CFrame.Angles(0, (seat.Steer or 0) * 0.1, 0)

		if seat.Throttle ~= 0 then
			local forward = hrp.CFrame.LookVector * seat.Throttle * 5
			hrp.CFrame = CFrame.new(hrp.Position + forward)
		end
	end)
end

local function toggleVehicleFly(val)
	if val == nil then
		if vehicleFlyEnabled then stopVehicleFly() else startVehicleFly() end
	elseif val then
		startVehicleFly()
	else
		stopVehicleFly()
	end
end


-- ============================
-- FOV CIRCLE
-- ============================
local fovCircle = nil

local function createFovCircle()
	if fovCircle then fovCircle:Destroy() end
	fovCircle = Instance.new("ScreenGui")
	fovCircle.Name = "LuxeriaFOV"
	fovCircle.ResetOnSpawn = false
	pcall(function() fovCircle.Parent = LocalPlayer:WaitForChild("PlayerGui") end)
	if not fovCircle.Parent then
		pcall(function() fovCircle.Parent = CoreGui end)
	end

	local circle = Instance.new("ImageLabel")
	circle.Name = "Circle"
	circle.Size = UDim2.new(0, Settings.fov_size * 2, 0, Settings.fov_size * 2)
	circle.Position = UDim2.new(0.5, -Settings.fov_size, 0.5, -Settings.fov_size)
	circle.BackgroundTransparency = 1
	circle.Image = "rbxassetid://11056558965"
	circle.ImageColor3 = Settings.fov_color
	circle.ImageTransparency = 0.6
	circle.ZIndex = 1000
	circle.Parent = fovCircle

	return circle
end

local fovCircleInstance = nil
if Settings.show_fov then
	fovCircleInstance = createFovCircle()
end

local function updateFovCircle()
	if fovCircleInstance then
		fovCircleInstance:Destroy()
	end
	if Settings.show_fov then
		fovCircleInstance = createFovCircle()
	end
end


-- ============================
-- ESP HIGHLIGHT UPDATE
-- ============================
task.spawn(function()
	while task.wait(1) do
		if Settings.esp_enabled then
			for _, v in ipairs(Players:GetPlayers()) do
				if v ~= LocalPlayer and v.Character then
					local esp = v.Character:FindFirstChild("LuxeriaESP")
					if esp then
						local isEnemy = isEnemyTeam(v)
						if isEnemy then
							esp.FillColor = _G.EnemyColor or Color3.fromRGB(255, 60, 90)
						else
							esp.FillColor = _G.FriendColor or Color3.fromRGB(0, 160, 255)
						end
					end
				end
			end
		end
	end
end)


-- ============================
-- CHAT ESP
-- ============================
local function onPlayerChatted(player, message)
	if not Settings.esp_enabled then return end
	local color = _G.FriendColor or Color3.fromRGB(0, 160, 255)
	if isEnemyTeam(player) then
		color = _G.EnemyColor or Color3.fromRGB(255, 60, 90)
	end

	local char = player.Character
	if char then
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "LuxeriaChatBubble"
		billboard.Size = UDim2.new(0, 200, 0, 30)
		billboard.StudsOffset = Vector3.new(0, 4.5, 0)
		billboard.AlwaysOnTop = true

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = message
		label.TextColor3 = color
		label.TextSize = 12
		label.Font = FONT.semibold
		label.TextStrokeTransparency = 0.3
		label.TextWrapped = true
		label.Parent = billboard

		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			billboard.Parent = hrp
			Debris:AddItem(billboard, 4)
		end
	end
end

-- Hook chat events for chat ESP (legacy chat only)
pcall(function()
	local ok, isLegacy = pcall(function()
		return game:GetService("TextChatService").ChatVersion == Enum.ChatVersion.LegacyChatService
	end)
	if ok and isLegacy then
		table.insert(connections, Players.PlayerChatted:Connect(onPlayerChatted))
	end
end)


-- ============================
-- MAIN SILENT AIM LOOP
-- ============================
local aimConn = nil
local function startAimbot()
	if aimConn then return end
	aimConn = RunService.RenderStepped:Connect(function()
		if not Settings.enabled then return end

		local char = LocalPlayer.Character
		if not char then return end
		local hrp = getRoot(char)
		if not hrp then return end

		local mouse = LocalPlayer:GetMouse()
		local target = nil
		local closestDist = Settings.fov_size

		for _, v in ipairs(Players:GetPlayers()) do
			if v ~= LocalPlayer and passesAimbotFilter(v) and v.Character then
				local vChar = v.Character
				local vHRP = vChar:FindFirstChild("HumanoidRootPart")
				if vHRP then
					local screenPos, onScreen = Workspace.CurrentCamera:WorldToViewportPoint(vHRP.Position + getTargetOffset())
					if onScreen then
						local dist = (Vector2.new(screenPos.X, screenPos.Y) - Vector2.new(mouse.X, mouse.Y)).Magnitude
						if dist < closestDist then
							closestDist = dist
							target = v
						end
					end
				end
			end
		end

		if target and target.Character then
			local vChar = target.Character
			local vHRP = vChar:FindFirstChild("HumanoidRootPart")
			if vHRP then
				local aimPos = vHRP.Position + getTargetOffset()
				if math.random(1, 100) <= Settings.hit_chance then
					local args = { aimPos, vChar }
					-- Fire the remote or use mouse targeting
					pcall(function()
						local mt = getrawmetatable(game)
						if mt then
							local oldNamecall = mt.__namecall
							setreadonly(mt, false)
							mt.__namecall = newcclosure(function(s, ...)
								local method = getnamecallmethod()
								if not checkcaller() and (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList") then
									return vHRP, vHRP.Position
								end
								return oldNamecall(s, ...)
							end)
							setreadonly(mt, true)
						end
					end)
				end
			end
		else
			-- Reset hook
			pcall(function()
				local mt = getrawmetatable(game)
				if mt then
					setreadonly(mt, false)
					mt.__namecall = nil
					setreadonly(mt, true)
				end
			end)
		end

		-- Auto shoot
		if Settings.autoshoot and target then
			pcall(function()
				if shootRemote then
					shootRemote:FireServer()
				end
			end)
		end
	end)
end

local function stopAimbot()
	if aimConn then
		aimConn:Disconnect()
		aimConn = nil
	end
	pcall(function()
		local mt = getrawmetatable(game)
		if mt then
			setreadonly(mt, false)
			mt.__namecall = nil
			setreadonly(mt, true)
		end
	end)
end

startAimbot()

-- FOV update on resize
local fovUpdateConn = nil
fovUpdateConn = RunService.RenderStepped:Connect(function()
	if fovCircleInstance and Settings.show_fov and fovCircleInstance.Parent then
		local circle = fovCircleInstance:FindFirstChild("Circle")
		if circle then
			circle.Size = UDim2.new(0, Settings.fov_size * 2, 0, Settings.fov_size * 2)
			circle.Position = UDim2.new(0.5, -Settings.fov_size, 0.5, -Settings.fov_size)
			circle.ImageColor3 = Settings.fov_color
		end
	end
end)


-- ============================
-- PLAYER JOIN/LEAVE LOGGING
-- ============================
table.insert(connections, Players.PlayerAdded:Connect(function(p)
	if Settings.esp_enabled then
		task.wait(0.5)
		if passesEspFilter(p) then
			loadPlayer(p)
		end
	end
end))

table.insert(connections, Players.PlayerRemoving:Connect(function(p)
	if Settings.esp_enabled then
		unloadCharacter(p)
	end
end))

-- Initial load of existing players
for _, v in ipairs(Players:GetPlayers()) do
	if v ~= LocalPlayer then
		if Settings.esp_enabled and passesEspFilter(v) then
			loadPlayer(v)
		end
	end
end


-- ============================
-- UI CONSTRUCTION — SHARP CORNERS EDITION
-- ============================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LuxeriaHub"
screenGui.ResetOnSpawn = false
pcall(function()
	screenGui.Parent = CoreGui
end)
if not screenGui.Parent then
	screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local is_minimized = false
local is_ui_hidden = false
local default_expanded_height = 460
local expanded_size = UDim2.new(0, 580, 0, default_expanded_height)
local minimized_size = UDim2.new(0, 580, 0, 36)

-- Main Frame
local main_frame = Instance.new("Frame")
main_frame.Name = "MainFrame"
main_frame.Size = expanded_size
main_frame.Position = UDim2.new(0.5, -290, 0.2, 0)
main_frame.BackgroundColor3 = Settings.main_bg_color
main_frame.BorderSizePixel = 0
main_frame.Active = true
main_frame.Draggable = true
main_frame.ClipsDescendants = false
main_frame.Visible = true
main_frame.Parent = screenGui

-- Sharp border stroke instead of rounded corner
local main_stroke = Instance.new("UIStroke")
main_stroke.Color = Color3.fromRGB(35, 40, 52)
main_stroke.Thickness = 1.5
main_stroke.Parent = main_frame

-- Resize handle
local resize_handle = Instance.new("TextButton")
resize_handle.Name = "ResizeHandle"
resize_handle.Size = UDim2.new(0, 20, 0, 20)
resize_handle.Position = UDim2.new(1, -20, 1, -20)
resize_handle.BackgroundTransparency = 1
resize_handle.Text = "◢"
resize_handle.TextColor3 = Color3.fromRGB(180, 185, 205)
resize_handle.TextSize = 14
resize_handle.Font = FONT.bold
resize_handle.ZIndex = 50
resize_handle.Parent = main_frame

local resizing = false
local resizeStartPos = Vector2.new(0, 0)
local startSize = UDim2.new(0, 0, 0, 0)

resize_handle.InputBegan:Connect(function(input)
	if (input.UserInputType == Enum.UserInputType.MouseButton1)
		or (input.UserInputType == Enum.UserInputType.Touch) then
		resizing = true
		main_frame.Draggable = false
		resizeStartPos = Vector2.new(input.Position.X, input.Position.Y)
		startSize = main_frame.Size
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if resizing and ((input.UserInputType == Enum.UserInputType.MouseMovement)
		or (input.UserInputType == Enum.UserInputType.Touch)) then
		local delta = Vector2.new(input.Position.X, input.Position.Y) - resizeStartPos
		local newWidth = math.clamp(startSize.X.Offset + delta.X, 480, 950)
		local newHeight = math.clamp(startSize.Y.Offset + delta.Y, 350, 750)
		expanded_size = UDim2.new(0, newWidth, 0, newHeight)
		if not is_minimized then
			main_frame.Size = expanded_size
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if (input.UserInputType == Enum.UserInputType.MouseButton1)
		or (input.UserInputType == Enum.UserInputType.Touch) then
		if resizing then
			resizing = false
			main_frame.Draggable = true
		end
	end
end)

-- Title Bar
local title_bar = Instance.new("Frame")
title_bar.Name = "TitleBar"
title_bar.Size = UDim2.new(1, 0, 0, 36)
title_bar.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
title_bar.BorderSizePixel = 0
title_bar.Parent = main_frame

local title_bar_bottom_line = Instance.new("Frame")
title_bar_bottom_line.Size = UDim2.new(1, 0, 0, 1)
title_bar_bottom_line.Position = UDim2.new(0, 0, 1, 0)
title_bar_bottom_line.BackgroundColor3 = Color3.fromRGB(35, 40, 52)
title_bar_bottom_line.BorderSizePixel = 0
title_bar_bottom_line.Parent = title_bar

local title_text = Instance.new("TextLabel")
title_text.Size = UDim2.new(1, -50, 1, 0)
title_text.Position = UDim2.new(0, 12, 0, 0)
title_text.BackgroundTransparency = 1
title_text.Text = "LUXERIA HUB — PRISON LIFE"
title_text.TextColor3 = Color3.fromRGB(240, 243, 255)
title_text.TextSize = 13
title_text.Font = FONT.black
title_text.TextXAlignment = Enum.TextXAlignment.Left
title_text.Parent = title_bar

-- Decorative accent line on title
local title_accent = Instance.new("Frame")
title_accent.Size = UDim2.new(0, 3, 1, -6)
title_accent.Position = UDim2.new(0, 6, 0, 3)
title_accent.BackgroundColor3 = Settings.ui_color
title_accent.BorderSizePixel = 0
title_accent.Parent = title_bar

local chrome_btn = Instance.new("TextButton")
chrome_btn.Size = UDim2.new(0, 26, 0, 26)
chrome_btn.Position = UDim2.new(1, -32, 0, 5)
chrome_btn.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
chrome_btn.BorderSizePixel = 0
chrome_btn.Text = "−"
chrome_btn.TextColor3 = Color3.fromRGB(200, 205, 220)
chrome_btn.Font = FONT.bold
chrome_btn.TextSize = 14
chrome_btn.Parent = title_bar

-- Tab Bar
local tab_bar = Instance.new("Frame")
tab_bar.Name = "TabBar"
tab_bar.Size = UDim2.new(1, -20, 0, 32)
tab_bar.Position = UDim2.new(0, 10, 0, 42)
tab_bar.BackgroundTransparency = 1
tab_bar.Parent = main_frame

local tab_layout = Instance.new("UIListLayout")
tab_layout.FillDirection = Enum.FillDirection.Horizontal
tab_layout.SortOrder = Enum.SortOrder.LayoutOrder
tab_layout.Padding = UDim.new(0, 4)
tab_layout.Parent = tab_bar

-- Content Container
local content_container = Instance.new("Frame")
content_container.Name = "ContentContainer"
content_container.Size = UDim2.new(1, -20, 1, -84)
content_container.Position = UDim2.new(0, 10, 0, 76)
content_container.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
content_container.BorderSizePixel = 0
content_container.ClipsDescendants = false
content_container.Parent = main_frame

local content_stroke = Instance.new("UIStroke")
content_stroke.Color = Color3.fromRGB(35, 40, 52)
content_stroke.Thickness = 1
content_stroke.Parent = content_container

-- Tab System
local tabs = {}
local tab_buttons = {}
local active_tab_name = "Aimbot"

local function createTab(name, order)
	local tab_btn = Instance.new("TextButton")
	tab_btn.Size = UDim2.new(0.142, -3, 1, 0)
	tab_btn.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	tab_btn.BorderSizePixel = 0
	tab_btn.Text = name
	tab_btn.TextColor3 = Color3.fromRGB(150, 155, 175)
	tab_btn.Font = FONT.semibold
	tab_btn.TextSize = 11
	tab_btn.LayoutOrder = order
	tab_btn.Parent = tab_bar

	local tab_content = Instance.new("ScrollingFrame")
	tab_content.Name = name .. "Tab"
	tab_content.Size = UDim2.new(1, 0, 1, 0)
	tab_content.BackgroundTransparency = 1
	tab_content.Visible = false
	tab_content.BorderSizePixel = 0
	tab_content.ClipsDescendants = true
	tab_content.ScrollBarThickness = 4
	tab_content.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
	tab_content.CanvasSize = UDim2.new(0, 0, 0, 0)
	tab_content.Parent = content_container

	local tab_padding = Instance.new("UIPadding")
	tab_padding.PaddingTop = UDim.new(0, 10)
	tab_padding.PaddingBottom = UDim.new(0, 20)
	tab_padding.PaddingLeft = UDim.new(0, 10)
	tab_padding.PaddingRight = UDim.new(0, 10)
	tab_padding.Parent = tab_content

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = tab_content

	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		tab_content.CanvasSize = UDim2.new(0, 0, 0,
			layout.AbsoluteContentSize.Y
			+ tab_padding.PaddingTop.Offset
			+ tab_padding.PaddingBottom.Offset)
	end)

	tabs[name] = tab_content
	tab_buttons[name] = tab_btn

	tab_btn.MouseButton1Click:Connect(function()
		active_tab_name = name
		for tabName, container in pairs(tabs) do
			local isActive = tabName == name
			container.Visible = isActive

			local activeBg = Settings.ui_color
			local inactiveBg = Color3.fromRGB(28, 32, 44)
			local activeText = Color3.fromRGB(255, 255, 255)
			local inactiveText = Color3.fromRGB(150, 155, 175)

			TweenService:Create(tab_buttons[tabName],
				TweenInfo.new(0.15),
				{
					BackgroundColor3 = (isActive and activeBg) or inactiveBg,
					TextColor3 = (isActive and activeText) or inactiveText,
				}
			):Play()
		end
	end)

	return tab_content
end

local aimbot_tab = createTab("Aimbot", 1)
local combat_tab = createTab("Combat", 2)
local esp_tab = createTab("ESP", 3)
local movement_tab = createTab("Movement", 4)
local vehicle_tab = createTab("Vehicle", 5)
local tp_tab = createTab("Teleport", 6)
local misc_tab = createTab("Misc", 7)

tabs["Aimbot"].Visible = true
tab_buttons["Aimbot"].BackgroundColor3 = Settings.ui_color
tab_buttons["Aimbot"].TextColor3 = Color3.fromRGB(255, 255, 255)

-- Theme update
local function updateUITheme(newColor)
	Settings.ui_color = newColor
	title_accent.BackgroundColor3 = newColor
	if tab_buttons[active_tab_name] then
		TweenService:Create(tab_buttons[active_tab_name],
			TweenInfo.new(0.15),
			{ BackgroundColor3 = newColor }
		):Play()
	end
	for btn, getState in pairs(theme_switches) do
		if getState() then
			TweenService:Create(btn,
				TweenInfo.new(0.15),
				{ BackgroundColor3 = newColor }
			):Play()
		end
	end
	for _, fill in ipairs(theme_sliders) do
		fill.BackgroundColor3 = newColor
	end
	for _, lbl in ipairs(theme_labels) do
		lbl.TextColor3 = newColor
	end
end

-- Window controls
local function toggleMinimize()
	is_minimized = not is_minimized
	if is_minimized then
		TweenService:Create(main_frame,
			TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Size = minimized_size }
		):Play()
		tab_bar.Visible = false
		content_container.Visible = false
		chrome_btn.Text = "+"
	else
		tab_bar.Visible = true
		content_container.Visible = true
		TweenService:Create(main_frame,
			TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Size = expanded_size }
		):Play()
		chrome_btn.Text = "−"
	end
end

local function toggleHideUI()
	is_ui_hidden = not is_ui_hidden
	main_frame.Visible = not is_ui_hidden
end

chrome_btn.MouseButton1Click:Connect(toggleMinimize)

-- Keybind detection
table.insert(connections, UserInputService.InputBegan:Connect(function(input, gpe)
	if not gpe then
		if input.KeyCode == Settings.minimize_ui_key then
			toggleMinimize()
		elseif input.KeyCode == Settings.hide_ui_key then
			toggleHideUI()
		elseif input.KeyCode == Settings.toggle_aimbot_key then
			Settings.enabled = not Settings.enabled
			if set_aimbot_switch then
				set_aimbot_switch(Settings.enabled)
			end
		elseif input.KeyCode == Settings.noclip_key then
			toggleNoclip()
		elseif input.KeyCode == Settings.fly_key then
			toggleFly()
		elseif input.KeyCode == Settings.speed_key then
			toggleSpeedHack()
		end
	end
end))


-- ============================
-- UI COMPONENT BUILDERS — SHARP EDITION
-- ============================

-- Helper: create sharp card frame
local function createCard(parent, height, order)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, height)
	frame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	frame.BorderSizePixel = 0
	frame.LayoutOrder = order
	frame.Parent = parent

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(38, 42, 56)
	stroke.Thickness = 1
	stroke.Parent = frame

	return frame
end

-- Section Header
local function createSectionHeader(parent, text, order)
	local header_container = Instance.new("Frame")
	header_container.Size = UDim2.new(1, 0, 0, 26)
	header_container.BackgroundTransparency = 1
	header_container.LayoutOrder = order
	header_container.Parent = parent

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 1, 0)
	header.BackgroundTransparency = 1
	header.Text = "▸ " .. string.upper(text)
	header.TextColor3 = Color3.fromRGB(130, 140, 165)
	header.TextSize = 11
	header.Font = FONT.bold
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = header_container

	-- Bottom divider line
	local divider = Instance.new("Frame")
	divider.Size = UDim2.new(1, 0, 0, 1)
	divider.Position = UDim2.new(0, 0, 1, 0)
	divider.BackgroundColor3 = Color3.fromRGB(35, 40, 52)
	divider.BorderSizePixel = 0
	divider.Parent = header_container

	return header
end

-- Switch with note — SHARP style (square toggle)
local function createSwitchWithNote(parent, text, noteText, initialState, callback, order)
	local frame = createCard(parent, 32, order)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.45, 0, 1, 0)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = FONT.semibold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local note = Instance.new("TextLabel")
	note.Size = UDim2.new(0.3, 0, 1, 0)
	note.Position = UDim2.new(0.45, 0, 0, 0)
	note.BackgroundTransparency = 1
	note.Text = noteText
	note.TextColor3 = Color3.fromRGB(150, 160, 185)
	note.TextSize = 9
	note.Font = FONT.regular
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.Parent = frame

	-- Sharp square toggle
	local switch_btn = Instance.new("TextButton")
	switch_btn.Size = UDim2.new(0, 40, 0, 20)
	switch_btn.Position = UDim2.new(1, -48, 0.5, -10)
	switch_btn.BackgroundColor3 = (initialState and Settings.ui_color)
		or Color3.fromRGB(42, 46, 60)
	switch_btn.BorderSizePixel = 0
	switch_btn.Text = ""
	switch_btn.Parent = frame

	-- Square dot
	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 14, 0, 14)
	dot.Position = (initialState and UDim2.new(1, -16, 0.5, -7))
		or UDim2.new(0, 2, 0.5, -7)
	dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	dot.BorderSizePixel = 0
	dot.Parent = switch_btn

	local state = initialState
	theme_switches[switch_btn] = function() return state end

	local function setState(newState)
		state = newState
		local targetBg = (state and Settings.ui_color) or Color3.fromRGB(42, 46, 60)
		local targetPos = (state and UDim2.new(1, -16, 0.5, -7))
			or UDim2.new(0, 2, 0.5, -7)
		TweenService:Create(switch_btn, TweenInfo.new(0.15),
			{ BackgroundColor3 = targetBg }):Play()
		TweenService:Create(dot, TweenInfo.new(0.15),
			{ Position = targetPos }):Play()
	end

	switch_btn.MouseButton1Click:Connect(function()
		setState(not state)
		callback(state)
	end)
	return setState
end

-- Switch — SHARP style
local function createSwitch(parent, text, initialState, callback, order)
	local frame = createCard(parent, 32, order)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.65, 0, 1, 0)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = FONT.semibold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local switch_btn = Instance.new("TextButton")
	switch_btn.Size = UDim2.new(0, 40, 0, 20)
	switch_btn.Position = UDim2.new(1, -48, 0.5, -10)
	switch_btn.BackgroundColor3 = (initialState and Settings.ui_color)
		or Color3.fromRGB(42, 46, 60)
	switch_btn.BorderSizePixel = 0
	switch_btn.Text = ""
	switch_btn.Parent = frame

	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 14, 0, 14)
	dot.Position = (initialState and UDim2.new(1, -16, 0.5, -7))
		or UDim2.new(0, 2, 0.5, -7)
	dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	dot.BorderSizePixel = 0
	dot.Parent = switch_btn

	local state = initialState
	theme_switches[switch_btn] = function() return state end

	local function setState(newState)
		state = newState
		local targetBg = (state and Settings.ui_color) or Color3.fromRGB(42, 46, 60)
		local targetPos = (state and UDim2.new(1, -16, 0.5, -7))
			or UDim2.new(0, 2, 0.5, -7)
		TweenService:Create(switch_btn, TweenInfo.new(0.15),
			{ BackgroundColor3 = targetBg }):Play()
		TweenService:Create(dot, TweenInfo.new(0.15),
			{ Position = targetPos }):Play()
	end

	switch_btn.MouseButton1Click:Connect(function()
		setState(not state)
		callback(state)
	end)
	return setState
end

-- Slider — SHARP
local function createSlider(parent, text, min, max, initial, suffix, callback, order)
	local frame = createCard(parent, 42, order)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.6, 0, 0, 16)
	label.Position = UDim2.new(0, 10, 0, 5)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = FONT.semibold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local val_label = Instance.new("TextLabel")
	val_label.Size = UDim2.new(0.3, 0, 0, 16)
	val_label.Position = UDim2.new(0.7, -10, 0, 5)
	val_label.BackgroundTransparency = 1
	val_label.Text = tostring(initial) .. suffix
	val_label.TextColor3 = Settings.ui_color
	val_label.TextSize = 11
	val_label.Font = FONT.bold
	val_label.TextXAlignment = Enum.TextXAlignment.Right
	val_label.Parent = frame
	table.insert(theme_labels, val_label)

	-- SHARP slider track (no rounded corners)
	local slider_track = Instance.new("Frame")
	slider_track.Size = UDim2.new(1, -20, 0, 8)
	slider_track.Position = UDim2.new(0, 10, 1, -12)
	slider_track.BackgroundColor3 = Color3.fromRGB(42, 46, 60)
	slider_track.BorderSizePixel = 0
	slider_track.Parent = frame

	local fillRatio = math.clamp((initial - min) / (max - min), 0, 1)
	local slider_fill = Instance.new("Frame")
	slider_fill.Size = UDim2.new(fillRatio, 0, 1, 0)
	slider_fill.BackgroundColor3 = Settings.ui_color
	slider_fill.BorderSizePixel = 0
	slider_fill.Parent = slider_track
	table.insert(theme_sliders, slider_fill)

	local dragging = false

	local function updateSliderVisual(val)
		local clampedVal = math.clamp(val, min, max)
		local ratio = math.clamp((clampedVal - min) / (max - min), 0, 1)
		slider_fill.Size = UDim2.new(ratio, 0, 1, 0)
		val_label.Text = tostring(clampedVal) .. suffix
	end

	local function updateSlider(input)
		local pos = math.clamp(
			(input.Position.X - slider_track.AbsolutePosition.X)
			/ slider_track.AbsoluteSize.X,
			0, 1
		)
		local val = math.floor(min + ((max - min) * pos))
		updateSliderVisual(val)
		callback(val)
	end

	slider_track.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1)
			or (input.UserInputType == Enum.UserInputType.Touch) then
			dragging = true
			main_frame.Draggable = false
			updateSlider(input)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and ((input.UserInputType == Enum.UserInputType.MouseMovement)
			or (input.UserInputType == Enum.UserInputType.Touch)) then
			updateSlider(input)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1)
			or (input.UserInputType == Enum.UserInputType.Touch) then
			if dragging then
				dragging = false
				main_frame.Draggable = true
			end
		end
	end)

	return updateSliderVisual
end

-- Button — SHARP
local function createButton(parent, text, bgColor, callback, order)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = bgColor
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = FONT.semibold
	btn.TextSize = 11
	btn.LayoutOrder = order
	btn.Parent = parent

	local btn_stroke = Instance.new("UIStroke")
	btn_stroke.Color = Color3.fromRGB(45, 50, 65)
	btn_stroke.Thickness = 1
	btn_stroke.Parent = btn

	btn.MouseButton1Click:Connect(function()
		callback(btn)
	end)
	return btn
end

-- Keybind Picker — SHARP
local function createKeybindPicker(parent, title, defaultKey, onChanged, order)
	local frame = createCard(parent, 32, order)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.55, 0, 1, 0)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = title
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = FONT.semibold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local bind_btn = Instance.new("TextButton")
	bind_btn.Size = UDim2.new(0.4, -10, 0, 22)
	bind_btn.Position = UDim2.new(0.6, 0, 0.5, -11)
	bind_btn.BackgroundColor3 = Color3.fromRGB(36, 40, 54)
	bind_btn.BorderSizePixel = 0
	bind_btn.Text = defaultKey.Name
	bind_btn.TextColor3 = Settings.ui_color
	bind_btn.Font = FONT.semibold
	bind_btn.TextSize = 10
	bind_btn.Parent = frame

	local bind_stroke = Instance.new("UIStroke")
	bind_stroke.Color = Color3.fromRGB(45, 50, 65)
	bind_stroke.Thickness = 1
	bind_stroke.Parent = bind_btn

	local isBinding = false
	bind_btn.MouseButton1Click:Connect(function()
		if isBinding then return end
		isBinding = true
		bind_btn.Text = "Press Key..."
		bind_btn.TextColor3 = Color3.fromRGB(255, 200, 100)

		local bindConn
		bindConn = UserInputService.InputBegan:Connect(function(input, gpe)
			if input.UserInputType == Enum.UserInputType.Keyboard then
				bindConn:Disconnect()
				isBinding = false
				local newKey = input.KeyCode
				bind_btn.Text = newKey.Name
				bind_btn.TextColor3 = Settings.ui_color
				onChanged(newKey)
			end
		end)
	end)
end

-- Color Picker — SHARP
local function createColorPicker(parent, title, defaultColor, onChange, order)
	local h, s, v = defaultColor:ToHSV()
	local isOpen = false

	local frame = createCard(parent, 32, order)
	frame.ClipsDescendants = true

	local headerBtn = Instance.new("TextButton")
	headerBtn.Size = UDim2.new(1, 0, 0, 32)
	headerBtn.BackgroundTransparency = 1
	headerBtn.Text = ""
	headerBtn.Parent = frame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.65, 0, 1, 0)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = title
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = FONT.semibold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = headerBtn

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 20, 1, 0)
	arrow.Position = UDim2.new(1, -26, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = "▼"
	arrow.TextColor3 = Color3.fromRGB(150, 155, 175)
	arrow.TextSize = 9
	arrow.Font = FONT.bold
	arrow.Parent = headerBtn

	local preview = Instance.new("Frame")
	preview.Size = UDim2.new(0, 24, 0, 14)
	preview.Position = UDim2.new(1, -54, 0.5, -7)
	preview.BackgroundColor3 = defaultColor
	preview.BorderSizePixel = 0
	preview.Parent = headerBtn

	local sliderContainer = Instance.new("Frame")
	sliderContainer.Size = UDim2.new(1, -20, 0, 70)
	sliderContainer.Position = UDim2.new(0, 10, 0, 34)
	sliderContainer.BackgroundTransparency = 1
	sliderContainer.Parent = frame

	local satGradient, valGradient

	local function updateColor()
		local newCol = Color3.fromHSV(h, s, v)
		preview.BackgroundColor3 = newCol
		if satGradient then
			satGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromHSV(h, 1, 1)),
			})
		end
		if valGradient then
			valGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 0, 0)),
				ColorSequenceKeypoint.new(1, Color3.fromHSV(h, s, 1)),
			})
		end
		onChange(newCol)
	end

	local function buildChannelSlider(yPos, initialVal, gradientColorSeq)
		local track = Instance.new("Frame")
		track.Size = UDim2.new(1, 0, 0, 8)
		track.Position = UDim2.new(0, 0, 0, yPos)
		track.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		track.BorderSizePixel = 0
		track.Parent = sliderContainer
		local grad = Instance.new("UIGradient")
		grad.Color = gradientColorSeq
		grad.Parent = track
		local cursor = Instance.new("Frame")
		cursor.Size = UDim2.new(0, 6, 1, 4)
		cursor.Position = UDim2.new(initialVal, -3, 0, -2)
		cursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		cursor.BorderSizePixel = 0
		cursor.Parent = track
		return track, cursor, grad
	end

	local hueTrack, hueCursor = buildChannelSlider(4, h,
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
			ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
			ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
			ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
		})
	)
	local satTrack, satCursor
	satTrack, satCursor, satGradient = buildChannelSlider(26, s,
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(h, 1, 1)),
		})
	)
	local valTrack, valCursor
	valTrack, valCursor, valGradient = buildChannelSlider(48, v,
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 0, 0)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(h, s, 1)),
		})
	)

	headerBtn.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		arrow.Text = (isOpen and "▲") or "▼"
		local targetHeight = (isOpen and 110) or 32
		TweenService:Create(frame, TweenInfo.new(0.15,
			Enum.EasingStyle.Quart,
			Enum.EasingDirection.Out),
			{ Size = UDim2.new(1, 0, 0, targetHeight) }
		):Play()
		if not is_minimized then
			local mainTargetH = (isOpen and (default_expanded_height + 80))
				or default_expanded_height
			expanded_size = UDim2.new(0, 580, 0, mainTargetH)
			TweenService:Create(main_frame, TweenInfo.new(0.15,
				Enum.EasingStyle.Quart,
				Enum.EasingDirection.Out),
				{ Size = expanded_size }
			):Play()
		end
	end)

	local draggingHue, draggingSat, draggingVal = false, false, false

	hueTrack.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1)
			or (input.UserInputType == Enum.UserInputType.Touch) then
			draggingHue = true
			main_frame.Draggable = false
			h = math.clamp((input.Position.X - hueTrack.AbsolutePosition.X)
				/ hueTrack.AbsoluteSize.X, 0, 1)
			hueCursor.Position = UDim2.new(h, -3, 0, -2)
			updateColor()
		end
	end)

	satTrack.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1)
			or (input.UserInputType == Enum.UserInputType.Touch) then
			draggingSat = true
			main_frame.Draggable = false
			s = math.clamp((input.Position.X - satTrack.AbsolutePosition.X)
				/ satTrack.AbsoluteSize.X, 0, 1)
			satCursor.Position = UDim2.new(s, -3, 0, -2)
			updateColor()
		end
	end)

	valTrack.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1)
			or (input.UserInputType == Enum.UserInputType.Touch) then
			draggingVal = true
			main_frame.Draggable = false
			v = math.clamp((input.Position.X - valTrack.AbsolutePosition.X)
				/ valTrack.AbsoluteSize.X, 0, 1)
			valCursor.Position = UDim2.new(v, -3, 0, -2)
			updateColor()
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseMovement)
			or (input.UserInputType == Enum.UserInputType.Touch) then
			if draggingHue then
				h = math.clamp((input.Position.X - hueTrack.AbsolutePosition.X)
					/ hueTrack.AbsoluteSize.X, 0, 1)
				hueCursor.Position = UDim2.new(h, -3, 0, -2)
				updateColor()
			elseif draggingSat then
				s = math.clamp((input.Position.X - satTrack.AbsolutePosition.X)
					/ satTrack.AbsoluteSize.X, 0, 1)
				satCursor.Position = UDim2.new(s, -3, 0, -2)
				updateColor()
			elseif draggingVal then
				v = math.clamp((input.Position.X - valTrack.AbsolutePosition.X)
					/ valTrack.AbsoluteSize.X, 0, 1)
				valCursor.Position = UDim2.new(v, -3, 0, -2)
				updateColor()
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1)
			or (input.UserInputType == Enum.UserInputType.Touch) then
			if draggingHue or draggingSat or draggingVal then
				draggingHue = false
				draggingSat = false
				draggingVal = false
				main_frame.Draggable = true
			end
		end
	end)

	updateColor()
end

-- Multi-select Dropdown — SHARP
local function createMultiselectDropdown(parent, title, options, stateTable, onChange, order)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	frame.BorderSizePixel = 0
	frame.LayoutOrder = order
	frame.ClipsDescendants = false
	frame.ZIndex = 10 - order
	frame.Parent = parent

	local frame_stroke = Instance.new("UIStroke")
	frame_stroke.Color = Color3.fromRGB(38, 42, 56)
	frame_stroke.Thickness = 1
	frame_stroke.Parent = frame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.5, 0, 0, 32)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = title
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = FONT.semibold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = frame.ZIndex
	label.Parent = frame

	local dropBtn = Instance.new("TextButton")
	dropBtn.Size = UDim2.new(0.45, -10, 0, 22)
	dropBtn.Position = UDim2.new(0.55, 0, 0, 5)
	dropBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 54)
	dropBtn.BorderSizePixel = 0
	dropBtn.TextColor3 = Settings.ui_color
	dropBtn.Font = FONT.semibold
	dropBtn.TextSize = 10
	dropBtn.ZIndex = frame.ZIndex
	dropBtn.Parent = frame

	local drop_stroke = Instance.new("UIStroke")
	drop_stroke.Color = Color3.fromRGB(45, 50, 65)
	drop_stroke.Thickness = 1
	drop_stroke.Parent = dropBtn

	local listFrame = Instance.new("Frame")
	listFrame.Size = UDim2.new(0.45, -10, 0, #options * 24)
	listFrame.Position = UDim2.new(0.55, 0, 1, 3)
	listFrame.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
	listFrame.BorderSizePixel = 0
	listFrame.Visible = false
	listFrame.ZIndex = frame.ZIndex + 5
	listFrame.Parent = frame

	local list_stroke = Instance.new("UIStroke")
	list_stroke.Color = Color3.fromRGB(35, 40, 52)
	list_stroke.Thickness = 1
	list_stroke.Parent = listFrame

	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = listFrame

	local isOpen = false

	local function updateSummaryText()
		local selectedCount = 0
		for _, opt in ipairs(options) do
			if stateTable[opt] then
				selectedCount = selectedCount + 1
			end
		end
		local textStr = ""
		if selectedCount == #options then
			textStr = "All Selected"
		elseif selectedCount == 0 then
			textStr = "None Selected"
		else
			textStr = selectedCount .. " Selected"
		end
		dropBtn.Text = textStr .. ((isOpen and "  ▲") or "  ▼")
	end

	updateSummaryText()

	dropBtn.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		listFrame.Visible = isOpen
		updateSummaryText()
	end)

	for i, opt in ipairs(options) do
		local optBtn = Instance.new("TextButton")
		optBtn.Size = UDim2.new(1, 0, 0, 24)
		optBtn.BackgroundTransparency = 1
		optBtn.Font = FONT.medium
		optBtn.TextSize = 10
		optBtn.TextXAlignment = Enum.TextXAlignment.Left
		optBtn.LayoutOrder = i
		optBtn.ZIndex = listFrame.ZIndex + 1
		optBtn.Parent = listFrame

		local function refreshOptText()
			local prefix = (stateTable[opt] and "  ▣ ") or "  □ "
			optBtn.Text = prefix .. opt
			optBtn.TextColor3 = (stateTable[opt] and Settings.ui_color)
				or Color3.fromRGB(150, 155, 175)
		end
		refreshOptText()

		optBtn.MouseButton1Click:Connect(function()
			stateTable[opt] = not stateTable[opt]
			refreshOptText()
			updateSummaryText()
			if onChange then onChange() end
		end)
	end
end


-- ============================
-- POPULATE AIMBOT TAB
-- ============================
createSectionHeader(aimbot_tab, "Silent Aim Toggle", 1)
set_aimbot_switch = createSwitch(aimbot_tab, "Silent Aim Toggle",
	Settings.enabled, function(val) Settings.enabled = val end, 2)
createKeybindPicker(aimbot_tab, "Silent Aim Keybind",
	Settings.toggle_aimbot_key,
	function(newKey) Settings.toggle_aimbot_key = newKey end, 3)
createMultiselectDropdown(aimbot_tab, "Target Teams",
	{ "All Inmates", "Guards", "Criminals", "Hostile Inmates", "Trespassing Inmates" },
	Settings.selected_aimbot_teams, nil, 4)

createSectionHeader(aimbot_tab, "Advanced Features", 5)
createSwitch(aimbot_tab, "Wall Check (Visible Check)",
	Settings.visible_check, function(val) Settings.visible_check = val end, 6)
createSwitch(aimbot_tab, "Forcefield Check",
	Settings.forcefield_check, function(val) Settings.forcefield_check = val end, 6.5)
createSwitch(aimbot_tab, "Auto Shoot",
	Settings.autoshoot, function(val) Settings.autoshoot = val end, 7)
createSwitch(aimbot_tab, "Hitbox Extender", false,
	function(state)
		HitboxEnabled = state
		if state then enableHitbox() else disableHitbox() end
	end, 8)
createSlider(aimbot_tab, "Hitbox Size", 2, 10, HitboxSize, " studs",
	function(val)
		HitboxSize = val
		if HitboxEnabled then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					enlargeHitboxes(plr.Character)
				end
			end
		end
	end, 9)
createSlider(aimbot_tab, "Hitbox Transparency", 0, 10,
	math.floor(HitboxTransparency * 10), "",
	function(val)
		HitboxTransparency = val / 10
		if HitboxEnabled then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					enlargeHitboxes(plr.Character)
				end
			end
		end
	end, 10)

createSectionHeader(aimbot_tab, "Silent Aim Accuracy", 11)
createSlider(aimbot_tab, "Hit Chance", 0, 100, Settings.hit_chance, "%",
	function(val) Settings.hit_chance = val end, 12)
createSlider(aimbot_tab, "FOV Radius", 10, 600, Settings.fov_size, "px",
	function(val) Settings.fov_size = val end, 13)
createSwitch(aimbot_tab, "Draw FOV Circle",
	Settings.show_fov, function(val) Settings.show_fov = val end, 14)
createColorPicker(aimbot_tab, "FOV Circle Color",
	Settings.fov_color, function(color) Settings.fov_color = color end, 15)
createMultiselectDropdown(aimbot_tab, "Target Body Parts",
	{ "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" },
	Settings.selected_hit_parts, nil, 16)


-- ============================
-- POPULATE COMBAT TAB
-- ============================
createSectionHeader(combat_tab, "Player Settings", 1)
createSwitch(combat_tab, "Anti Tase",
	Settings.antitase, function(val) Settings.antitase = val end, 2)
createSwitch(combat_tab, "Invisible",
	Settings.invisible, function(val) toggleInvisible(val) end, 3)
createSwitch(combat_tab, "Target Invisible Player",
	Settings.anti_invisible, function(val) toggleAntiInvisible(val) end, 4)
createSwitch(combat_tab, "Infinite Stamina",
	Settings.infinite_stamina, function(val) toggleInfiniteStamina(val) end, 5)

createSectionHeader(combat_tab, "Weapon Giver", 6)
local weaponOrder = 7
for name, _ in pairs(WEAPONS) do
	createButton(combat_tab, name, Color3.fromRGB(36, 40, 54),
		function() getWeapon(name) end, weaponOrder)
	weaponOrder = weaponOrder + 1
end


-- ============================
-- POPULATE ESP TAB
-- ============================
createSectionHeader(esp_tab, "Visual ESP Settings", 1)
createSwitch(esp_tab, "ESP Wallhack", Settings.esp_enabled,
	function(val)
		Settings.esp_enabled = val
		for _, v in ipairs(Players:GetPlayers()) do
			if v ~= LocalPlayer then
				if Settings.esp_enabled then
					pcall(loadPlayer, v)
				else
					unloadCharacter(v)
				end
			end
		end
	end, 2)
createMultiselectDropdown(esp_tab, "Target Teams",
	{ "Inmates", "Guards", "Criminals" },
	Settings.selected_esp_teams,
	function()
		for _, v in ipairs(Players:GetPlayers()) do
			if v ~= LocalPlayer then
				unloadCharacter(v)
				if Settings.esp_enabled and passesEspFilter(v) then
					pcall(loadCharacter, v)
				end
			end
		end
	end, 3)


-- ============================
-- POPULATE MOVEMENT TAB
-- ============================
createSectionHeader(movement_tab, "Movement Modifiers", 1)
set_noclip_switch = createSwitch(movement_tab, "Noclip Toggle",
	noclipEnabled, function(val) toggleNoclip(val) end, 2)
createKeybindPicker(movement_tab, "Noclip Keybind",
	Settings.noclip_key,
	function(newKey) Settings.noclip_key = newKey end, 3)
set_fly_switch = createSwitchWithNote(movement_tab, "Flight Toggle",
	"Space=Up, Shift=Down",
	flying, function(val) toggleFly(val) end, 4)
createKeybindPicker(movement_tab, "Flight Keybind",
	Settings.fly_key,
	function(newKey) Settings.fly_key = newKey end, 5)
createSlider(movement_tab, "Flight Speed", 10, 300, flySpeed, " spd",
	function(val) flySpeed = val end, 6)
createSwitch(movement_tab, "Infinite Jump",
	infiniteJumpEnabled, function(val) toggleInfiniteJump(val) end, 7)
set_speed_switch = createSwitch(movement_tab, "Speed Hack Toggle",
	speedHackEnabled, function(val) toggleSpeedHack(val) end, 8)
createKeybindPicker(movement_tab, "Speed Hack Keybind",
	Settings.speed_key,
	function(newKey) Settings.speed_key = newKey end, 9)
createSlider(movement_tab, "WalkSpeed", 16, 250, customWalkSpeed, " spd",
	function(val) setWalkSpeed(val) end, 10)


-- ============================
-- POPULATE VEHICLE TAB
-- ============================
createSectionHeader(vehicle_tab, "Vehicle Modifiers", 1)
createSwitchWithNote(vehicle_tab, "Vehicle Fly", "Q=Up, E=Down",
	vehicleFlyEnabled, function(val) vehicleFlyEnabled = val end, 2)
set_vehicle_altitude_slider = createSlider(vehicle_tab, "Fly Altitude",
	0, 100, vehicleFlyHeight, " studs",
	function(val) vehicleFlyHeight = val end, 3)
createSwitch(vehicle_tab, "Vehicle Speed Boost",
	vehicleMaxSpeedEnabled,
	function(val) vehicleMaxSpeedEnabled = val end, 4)
createSlider(vehicle_tab, "Max Speed Limit", 50, 300, vehicleMaxSpeed, " spd",
	function(val) vehicleMaxSpeed = val end, 5)
createButton(vehicle_tab, "Flip Vehicle", Color3.fromRGB(50, 100, 140),
	function() flipVehicleInstance() end, 6)


-- ============================
-- POPULATE TELEPORT TAB
-- ============================
createSectionHeader(tp_tab, "Position Teleports", 1)
createButton(tp_tab, "Save Position", Color3.fromRGB(50, 120, 80),
	function(btn)
		local char = LocalPlayer.Character
		local hrp = char and getRoot(char)
		if hrp then
			saved_position = hrp.CFrame
			btn.Text = "Position Saved!"
			task.delay(1.5, function()
				btn.Text = "Save Position"
			end)
		end
	end, 2)
createButton(tp_tab, "TP To Saved Position", Color3.fromRGB(40, 90, 130),
	function()
		if saved_position then
			teleportTo(saved_position)
		end
	end, 3)

createSectionHeader(tp_tab, "Location Teleports", 4)
local teleports = {
	{ "Guards Armory", Vector3.new(832, 100, 2242) },
	{ "Guard Tower 1", Vector3.new(510, 120, 2328) },
	{ "Guard Tower 2", Vector3.new(818, 126, 2583) },
	{ "Criminal Base", Vector3.new(-914, 94, 2050) },
	{ "City Rooftop", Vector3.new(-351, 114, 1979) },
	{ "Prison", Vector3.new(924, 100, 2367) },
	{ "Yard", Vector3.new(779, 98, 2477) },
}
for i, tp in ipairs(teleports) do
	createButton(tp_tab, tp[1], Color3.fromRGB(36, 40, 54),
		function() teleportTo(CFrame.new(tp[2])) end, i + 4)
end

createSectionHeader(tp_tab, "Player Teleport", #teleports + 5)

local selectedPlayerTarget = nil
local playerListVisible = true

local togglePlayerListBtn = createButton(tp_tab, "Toggle Player List ▲",
	Color3.fromRGB(36, 40, 54),
	function(btn)
		playerListVisible = not playerListVisible
		btn.Text = playerListVisible and "Toggle Player List ▲"
			or "Toggle Player List ▼"
	end, #teleports + 6)

local playerTPFrame = Instance.new("Frame")
playerTPFrame.Size = UDim2.new(1, 0, 0, 115)
playerTPFrame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
playerTPFrame.BorderSizePixel = 0
playerTPFrame.LayoutOrder = #teleports + 7
playerTPFrame.Parent = tp_tab

local playerTP_stroke = Instance.new("UIStroke")
playerTP_stroke.Color = Color3.fromRGB(38, 42, 56)
playerTP_stroke.Thickness = 1
playerTP_stroke.Parent = playerTPFrame

-- Fix toggle
togglePlayerListBtn.MouseButton1Click:Connect(function()
	playerTPFrame.Visible = playerListVisible
end)

-- Search box
local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -12, 0, 24)
searchBox.Position = UDim2.new(0, 6, 0, 6)
searchBox.BackgroundColor3 = Color3.fromRGB(36, 40, 54)
searchBox.BorderSizePixel = 0
searchBox.PlaceholderText = "Search player name..."
searchBox.Text = ""
searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBox.PlaceholderColor3 = Color3.fromRGB(130, 135, 155)
searchBox.Font = FONT.semibold
searchBox.TextSize = 10
searchBox.Parent = playerTPFrame

local search_stroke = Instance.new("UIStroke")
search_stroke.Color = Color3.fromRGB(45, 50, 65)
search_stroke.Thickness = 1
search_stroke.Parent = searchBox

local playerListFrame = Instance.new("ScrollingFrame")
playerListFrame.Size = UDim2.new(1, -12, 0, 75)
playerListFrame.Position = UDim2.new(0, 6, 0, 34)
playerListFrame.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
playerListFrame.BorderSizePixel = 0
playerListFrame.ScrollBarThickness = 3
playerListFrame.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
playerListFrame.Parent = playerTPFrame

local playerList_stroke = Instance.new("UIStroke")
playerList_stroke.Color = Color3.fromRGB(35, 40, 52)
playerList_stroke.Thickness = 1
playerList_stroke.Parent = playerListFrame

local playerListLayout = Instance.new("UIListLayout")
playerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
playerListLayout.Parent = playerListFrame
playerListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	playerListFrame.CanvasSize = UDim2.new(0, 0, 0,
		playerListLayout.AbsoluteContentSize.Y)
end)

local function populatePlayerList()
	for _, child in ipairs(playerListFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local filterText = searchBox.Text:lower()
	local index = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local matches = (filterText == "")
				or p.Name:lower():find(filterText, 1, true)
				or p.DisplayName:lower():find(filterText, 1, true)
			if matches then
				index = index + 1
				local pBtn = Instance.new("TextButton")
				pBtn.Size = UDim2.new(1, -4, 0, 20)
				pBtn.BackgroundTransparency = 1
				pBtn.Text = "  " .. p.DisplayName .. " (@" .. p.Name .. ")"
				pBtn.TextColor3 = (selectedPlayerTarget == p)
					and Settings.ui_color
					or Color3.fromRGB(150, 155, 175)
				pBtn.Font = FONT.medium
				pBtn.TextSize = 10
				pBtn.TextXAlignment = Enum.TextXAlignment.Left
				pBtn.LayoutOrder = index
				pBtn.Parent = playerListFrame
				pBtn.MouseButton1Click:Connect(function()
					selectedPlayerTarget = p
					searchBox.Text = p.Name
					populatePlayerList()
				end)
			end
		end
	end
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	if selectedPlayerTarget
		and not selectedPlayerTarget.Name:lower():find(searchBox.Text:lower(), 1, true) then
		selectedPlayerTarget = nil
	end
	populatePlayerList()
end)
populatePlayerList()
table.insert(connections, Players.PlayerAdded:Connect(populatePlayerList))
table.insert(connections, Players.PlayerRemoving:Connect(function(p)
	if selectedPlayerTarget == p then
		selectedPlayerTarget = nil
		searchBox.Text = ""
	end
	populatePlayerList()
end))

createButton(tp_tab, "Teleport To Player", Color3.fromRGB(40, 115, 75),
	function()
		local target = selectedPlayerTarget
		if not target then
			local searchText = searchBox.Text:lower()
			if searchText ~= "" then
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= LocalPlayer
						and (p.Name:lower():find(searchText, 1, true)
							or p.DisplayName:lower():find(searchText, 1, true)) then
						target = p
						break
					end
				end
			end
		end
		if target and target.Character then
			local hrp = getRoot(target.Character)
			if hrp then
				teleportTo(hrp.CFrame)
			end
		end
	end, #teleports + 8)


-- ============================
-- POPULATE MISC TAB
-- ============================
createSectionHeader(misc_tab, "Keybinds", 1)
createKeybindPicker(misc_tab, "Hide UI Key", Settings.hide_ui_key,
	function(newKey) Settings.hide_ui_key = newKey end, 2)
createKeybindPicker(misc_tab, "Minimize UI Key", Settings.minimize_ui_key,
	function(newKey) Settings.minimize_ui_key = newKey end, 3)

createSectionHeader(misc_tab, "Theme", 4)
createColorPicker(misc_tab, "Accent Color", Settings.ui_color,
	function(color) updateUITheme(color) end, 5)

createSectionHeader(misc_tab, "Links", 6)
createButton(misc_tab, "Discord: " .. DISCORD_INVITE_URL,
	Color3.fromRGB(50, 90, 160),
	function()
		if setclipboard then setclipboard(DISCORD_INVITE_URL) end
	end, 7)

-- ============================
-- CLEANUP
-- ============================
print("[LuxeriaHub] Script loaded successfully!")
print("[LuxeriaHub] Press RightAlt to hide UI, RightShift to minimize")
print("[LuxeriaHub] Press G to toggle Silent Aim")

end) -- end pcall

if not SCRIPT_OK then
	local errMsg = "[LuxeriaHub] SCRIPT ERROR: " .. tostring(SCRIPT_ERR)
	print(errMsg)
	warn(errMsg)
	-- Try to alert user visually
	pcall(function()
		local errGui = Instance.new("ScreenGui")
		errGui.Name = "LuxeriaError"
		errGui.ResetOnSpawn = false
		pcall(function() errGui.Parent = game:GetService("CoreGui") end)
		if not errGui.Parent then errGui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") end
		local errLabel = Instance.new("TextLabel")
		errLabel.Size = UDim2.new(1, -20, 1, -20)
		errLabel.Position = UDim2.new(0, 10, 0, 10)
		errLabel.BackgroundTransparency = 1
		errLabel.Text = "LUXERIA HUB — ERROR\n\n" .. tostring(SCRIPT_ERR)
		errLabel.TextColor3 = Color3.fromRGB(255, 60, 60)
		errLabel.TextSize = 14
		errLabel.Font = Enum.Font.SourceSans
		errLabel.TextWrapped = true
		errLabel.Parent = errGui
	end)
end
