--[[
	╔════════��══════════════════════════════════╗
	║          LUXERIA HUB - PRISON LIFE        ║
	║         Client-Sided Utility Script        ║
	╚═══════════════════════════════════════════╝
]]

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

local function _playSound(soundId, pitch)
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
		if not flying or not char or not hrp or not hum or (hum.Health <= 0) then
			stopFly()
			return
		end
		hum.PlatformStand = true

		CONTROL.F = (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1) or 0
		CONTROL.B = (UserInputService:IsKeyDown(Enum.KeyCode.S) and -1) or 0
		CONTROL.L = (UserInputService:IsKeyDown(Enum.KeyCode.A) and -1) or 0
		CONTROL.R = (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1) or 0
		CONTROL.Q = (UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1) or 0
		CONTROL.E = (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and -1) or 0

		local moveDir = Vector3.new(
			CONTROL.L + CONTROL.R,
			CONTROL.Q + CONTROL.E,
			CONTROL.F + CONTROL.B
		)
		if moveDir.Magnitude > 0 then
			moveDir = moveDir.Unit
		end

		flyBG.cframe = camera.CFrame

		local targetVel = (camera.CFrame.RightVector * moveDir.X * flySpeed)
			+ (Vector3.new(0, 1, 0) * moveDir.Y * flySpeed)
			+ (camera.CFrame.LookVector * moveDir.Z * flySpeed)
		flyBV.velocity = targetVel
	end)
end

local function toggleFly(val)
	if val == nil then
		flying = not flying
	else
		flying = val
	end
	if flying then
		startFly()
	else
		stopFly()
	end
	if set_fly_switch then
		set_fly_switch(flying)
	end
end

-- ============================
-- INFINITE JUMP
-- ============================
table.insert(connections, UserInputService.JumpRequest:Connect(function()
	if infiniteJumpEnabled then
		local char = LocalPlayer.Character
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end))

local function toggleInfiniteJump(v)
	infiniteJumpEnabled = (v == true)
end

-- ============================
-- SPEED HACK
-- ============================
local function setWalkSpeed(speed)
	customWalkSpeed = speed
	local char = LocalPlayer.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and speedHackEnabled then
			hum.WalkSpeed = customWalkSpeed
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
			if speedHackEnabled then
				hum.WalkSpeed = customWalkSpeed
			else
				hum.WalkSpeed = defaultWalkSpeed
			end
		end
	end
	if set_speed_switch then
		set_speed_switch(speedHackEnabled)
	end
end

-- ============================
-- VEHICLE
-- ============================
local function getCarFromSeat(seat)
	local model = seat
	local loops = 0
	while model and model.Parent and (model.Parent ~= carContainer) do
		model = model.Parent
		loops += 1
		if loops > 20 then return nil end
	end
	if model and (model.Parent == carContainer) then
		return model
	end
	return nil
end

local function updateActiveVehicle(_, seatPart)
	if seatPart and seatPart:IsA("VehicleSeat") then
		currentVehicle = getCarFromSeat(seatPart)
	else
		currentVehicle = nil
	end
end

local function hookCharacterVehicleSeat(char)
	task.spawn(function()
		local humanoid = char:WaitForChild("Humanoid", 5)
		if not humanoid then return end
		if vehicleSeatConnection then
			vehicleSeatConnection:Disconnect()
			vehicleSeatConnection = nil
		end
		currentVehicle = nil
		vehicleSeatConnection = humanoid.Seated:Connect(updateActiveVehicle)
	end)
end

if LocalPlayer.Character then
	hookCharacterVehicleSeat(LocalPlayer.Character)
end
table.insert(connections, LocalPlayer.CharacterAdded:Connect(hookCharacterVehicleSeat))

local function flipVehicleInstance()
	if not currentVehicle then return end
	local main = currentVehicle:FindFirstChild("Body")
		and currentVehicle.Body:FindFirstChild("Main")
	if not main then return end
	currentVehicle.PrimaryPart = main
	local cf = main.CFrame
	local rx, ry, rz = cf:ToEulerAnglesYXZ()
	currentVehicle:PivotTo(
		CFrame.new(cf.Position) * CFrame.Angles(rx + math.pi, ry, rz)
	)
end

-- Vehicle fly thread
task.spawn(function()
	local baseY, targetY, prevSlider = nil, nil, nil
	while true do
		task.wait()
		if not vehicleFlyEnabled then
			baseY, targetY, prevSlider = nil, nil, nil
			if Workspace:FindFirstChild("CustomCarPlatform") then
				Workspace.CustomCarPlatform:Destroy()
			end
			continue
		end
		local car = currentVehicle
		if not car then
			if Workspace:FindFirstChild("CustomCarPlatform") then
				Workspace.CustomCarPlatform:Destroy()
			end
			baseY, targetY, prevSlider = nil, nil, nil
			continue
		end

		local main = car:FindFirstChild("Body") and car.Body:FindFirstChild("Main")
		if not main then continue end
		car.PrimaryPart = main
		local currentPos = main.Position

		if not Workspace:FindFirstChild("CustomCarPlatform") then
			local p = Instance.new("Part")
			p.Size = Vector3.new(100, 1, 100)
			p.Name = "CustomCarPlatform"
			p.Anchored = true
			p.CanCollide = true
			p.Transparency = 1
			p.Parent = Workspace
		end

		if not baseY then
			baseY = currentPos.Y
			targetY = baseY + vehicleFlyHeight
			prevSlider = vehicleFlyHeight
		elseif vehicleFlyHeight ~= prevSlider then
			targetY = baseY + vehicleFlyHeight
			prevSlider = vehicleFlyHeight
		end

		if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
			vehicleFlyHeight = math.clamp(vehicleFlyHeight + 1, 0, 100)
			targetY = baseY + vehicleFlyHeight
			if set_vehicle_altitude_slider then
				set_vehicle_altitude_slider(vehicleFlyHeight)
			end
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.E) then
			vehicleFlyHeight = math.clamp(vehicleFlyHeight - 1, 0, 100)
			targetY = baseY + vehicleFlyHeight
			if set_vehicle_altitude_slider then
				set_vehicle_altitude_slider(vehicleFlyHeight)
			end
		end

		local rx, ry, rz = main.CFrame:ToEulerAnglesYXZ()
		if currentPos.Y < (targetY - 0.1) then
			local newY = math.min(currentPos.Y + 1.5, targetY)
			car:PivotTo(CFrame.new(Vector3.new(currentPos.X, newY, currentPos.Z))
				* CFrame.Angles(rx, ry, rz))
		elseif currentPos.Y > (targetY + 0.1) then
			local newY = math.max(currentPos.Y - 1.5, targetY)
			car:PivotTo(CFrame.new(Vector3.new(currentPos.X, newY, currentPos.Z))
				* CFrame.Angles(rx, ry, rz))
		end
	end
end)

-- Platform follow vehicle
RunService.Heartbeat:Connect(function()
	pcall(function()
		local platform = Workspace:FindFirstChild("CustomCarPlatform")
		if not platform or not currentVehicle
			or not currentVehicle:FindFirstChild("Wheels") then
			return
		end
		local wheel = currentVehicle.Wheels:FindFirstChildWhichIsA("BasePart")
		if wheel then
			platform.Position = Vector3.new(
				wheel.Position.X,
				wheel.Position.Y - 1.3,
				wheel.Position.Z
			)
		end
	end)
end)

-- Vehicle speed boost
RunService.RenderStepped:Connect(function()
	local car = currentVehicle
	if car then
		local rwd = car:FindFirstChild("RWD")
		local lw = car:FindFirstChild("LW") and car.LW:FindFirstChild("VS")
		local rw = car:FindFirstChild("RW") and car.RW:FindFirstChild("VS")
		local vseat = car:FindFirstChild("Body") and car.Body:FindFirstChild("VehicleSeat")

		if rwd and lw and rw and vseat then
			if vehicleMaxSpeedEnabled then
				rwd.MaxSpeed = vehicleMaxSpeed
				lw.MaxSpeed = vehicleMaxSpeed
				rw.MaxSpeed = vehicleMaxSpeed
				vseat.MaxSpeed = vehicleMaxSpeed
				rwd.Torque = 5
				lw.Torque = 5
				rw.Torque = 5
				vseat.Torque = 5
			end
		end
	end
end)

-- ============================
-- CHARACTER RESPAWN HANDLER
-- ============================
table.insert(connections, LocalPlayer.CharacterAdded:Connect(function(newChar)
	local hum = newChar:WaitForChild("Humanoid", 5)
	if hum then
		defaultWalkSpeed = hum.WalkSpeed
	end
	if noclipEnabled then
		toggleNoclip(false)
		task.wait(0.5)
		toggleNoclip(true)
	end
	if flying then
		stopFly()
		task.wait(0.5)
		startFly()
	end
	if speedHackEnabled then
		task.wait(0.2)
		if hum then
			hum.WalkSpeed = customWalkSpeed
		end
	end
end))

if LocalPlayer.Character then
	local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		defaultWalkSpeed = hum.WalkSpeed
	end
end

-- ============================
-- ANTI-TASE
-- ============================
local normalWS = 25
local normalJP = 50

local function fixTools()
	local char = LocalPlayer.Character
	if not char then return end
	local hum = char:FindFirstChild("Humanoid")
	if not hum then return end
	hum:UnequipTools()
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if backpack then
		for _, tool in ipairs(backpack:GetChildren()) do
			if tool:IsA("Tool") then
				tool.Enabled = true
			end
		end
	end
	local inputHandler = char:FindFirstChild("ClientInputHandler")
	if inputHandler then
		inputHandler.Disabled = false
	end
end

-- Prevent walk/jump being set to 0 (tase prevention)
task.spawn(function()
	while RunService.Heartbeat:Wait() do
		local char = LocalPlayer.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				if speedHackEnabled then
					hum.WalkSpeed = customWalkSpeed
				elseif Settings.antitase then
					if hum.WalkSpeed == 0 then
						hum.WalkSpeed = normalWS
					else
						normalWS = hum.WalkSpeed
					end
					if hum.JumpPower == 0 then
						hum.JumpPower = normalJP
					else
						normalJP = hum.JumpPower
					end
				end
			end
		end
	end
end)

-- Tase animation interceptor
local function setupAntiTaseListener(char)
	local humanoid = char:WaitForChild("Humanoid")
	local animator = humanoid:WaitForChild("Animator")
	animator.AnimationPlayed:Connect(function(des)
		if Settings.antitase
			and (des.Animation.AnimationId == "rbxassetid://279227693") then
			pcall(function()
				local nbgui = LocalPlayer.PlayerGui.Home.hud.BackpackUI
				des:Stop()
				des:Destroy()
				LocalPlayer.Character.Humanoid.PlatformStand = false
				LocalPlayer.Character.Humanoid.Sit = false
				nbgui.Visible = true
				local wspeed = (speedHackEnabled and customWalkSpeed) or normalWS
				local jpower = normalJP
				humanoid.WalkSpeed = wspeed
				humanoid.JumpPower = jpower
				fixTools()
				task.delay(0.2, fixTools)
			end)
		end
	end)
end

table.insert(connections, LocalPlayer.CharacterAdded:Connect(setupAntiTaseListener))
if LocalPlayer.Character then
	task.spawn(setupAntiTaseListener, LocalPlayer.Character)
end

-- ============================
-- INVISIBLE MODE
-- ============================
local InvisibleRealCFrame = nil
local InvisibleAnimationTrack = nil
local InvisibleRenderKey = "PrecisionInvisibleRender"
local InvisibleOriginalTransparency = {}
local InvisibleOriginalCanCollide = {}

local function loadInvisibleAnimation(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local animation = Instance.new("Animation")
	animation.AnimationId = (isR15 and "rbxassetid://18665825805") or "rbxassetid://215384594"
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action4
	track:Play(0, 0.001, 0)
	animation:Destroy()
	task.delay(0, function()
		track.TimePosition = (isR15 and 1.95) or 0.4
	end)
	return track
end

local function stopInvisible()
	pcall(function()
		RunService:UnbindFromRenderStep(InvisibleRenderKey)
	end)
	if InvisibleAnimationTrack then
		InvisibleAnimationTrack:Stop()
		InvisibleAnimationTrack:Destroy()
		InvisibleAnimationTrack = nil
	end
	local character = LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if rootPart and InvisibleRealCFrame then
		rootPart.CFrame = InvisibleRealCFrame
		local currentVelocity = rootPart.AssemblyLinearVelocity
		rootPart.AssemblyLinearVelocity = Vector3.new(currentVelocity.X, 0, currentVelocity.Z)
	end
	InvisibleRealCFrame = nil

	if character then
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") and (part ~= rootPart) then
				if InvisibleOriginalTransparency[part] ~= nil then
					part.Transparency = InvisibleOriginalTransparency[part]
				end
				if InvisibleOriginalCanCollide[part] ~= nil then
					part.CanCollide = InvisibleOriginalCanCollide[part]
				end
			end
		end
		if rootPart then
			rootPart.Transparency = 1
		end
	end
	table.clear(InvisibleOriginalTransparency)
	table.clear(InvisibleOriginalCanCollide)
end

local function startInvisible()
	local character = LocalPlayer.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart then return end

	InvisibleAnimationTrack = loadInvisibleAnimation(character)
	InvisibleRealCFrame = nil
	table.clear(InvisibleOriginalTransparency)
	table.clear(InvisibleOriginalCanCollide)

	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and (part ~= rootPart) then
			InvisibleOriginalTransparency[part] = part.Transparency
			InvisibleOriginalCanCollide[part] = part.CanCollide
			part.Transparency = 0.5
			part.CanCollide = false
		end
	end
	rootPart.Transparency = 1

	pcall(function()
		RunService:UnbindFromRenderStep(InvisibleRenderKey)
	end)
	RunService:BindToRenderStep(InvisibleRenderKey,
		Enum.RenderPriority.Camera.Value - 1,
		function()
			if Settings.invisible and InvisibleRealCFrame and rootPart.Parent then
				rootPart.CFrame = InvisibleRealCFrame
				if InvisibleAnimationTrack then
					InvisibleAnimationTrack:AdjustWeight(0.001)
				end
			end
		end
	)
end

RunService.Heartbeat:Connect(function()
	if not Settings.invisible then return end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart then return end

	local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local dropOffset = (humanoid.HipHeight + (rootPart.Size.Y / 2)) - 1
	InvisibleRealCFrame = rootPart.CFrame
	rootPart.CFrame = (rootPart.CFrame - Vector3.new(0, dropOffset, 0))
		* CFrame.Angles(math.rad((isR15 and 180) or 90), 0, 0)
	local currentVelocity = rootPart.AssemblyLinearVelocity
	rootPart.AssemblyLinearVelocity = Vector3.new(currentVelocity.X, 0, currentVelocity.Z)
	if InvisibleAnimationTrack then
		InvisibleAnimationTrack:AdjustWeight(100)
	end
end)

table.insert(connections, LocalPlayer.CharacterAdded:Connect(function(character)
	if Settings.invisible then
		task.wait(0.5)
		startInvisible()
	end
end))

local function toggleInvisible(v)
	Settings.invisible = (v == true)
	if Settings.invisible then
		startInvisible()
	else
		stopInvisible()
	end
end

-- ============================
-- ANTI-INVISIBLE (Block others' invisibility animations)
-- ============================
local AntiInvisibleThreads = {}
local AntiInvisibleConnections = {}
local AntiInvisibleWhitelist = {
	["http://www.roblox.com/asset/?id=125750702"] = true,
	["http://www.roblox.com/asset/?id=128777973"] = true,
	["http://www.roblox.com/asset/?id=128853357"] = true,
	["http://www.roblox.com/asset/?id=129423030"] = true,
	["http://www.roblox.com/asset/?id=129423131"] = true,
	["http://www.roblox.com/asset/?id=129967390"] = true,
	["http://www.roblox.com/asset/?id=129967478"] = true,
	["http://www.roblox.com/asset/?id=178130996"] = true,
	["http://www.roblox.com/asset/?id=180426354"] = true,
	["http://www.roblox.com/asset/?id=180435571"] = true,
	["http://www.roblox.com/asset/?id=180435792"] = true,
	["http://www.roblox.com/asset/?id=180436148"] = true,
	["http://www.roblox.com/asset/?id=180436334"] = true,
	["http://www.roblox.com/asset/?id=182393478"] = true,
	["http://www.roblox.com/asset/?id=182435998"] = true,
	["http://www.roblox.com/asset/?id=182436842"] = true,
	["http://www.roblox.com/asset/?id=182436935"] = true,
	["http://www.roblox.com/asset/?id=182491037"] = true,
	["http://www.roblox.com/asset/?id=182491065"] = true,
	["http://www.roblox.com/asset/?id=182491248"] = true,
	["http://www.roblox.com/asset/?id=182491277"] = true,
	["http://www.roblox.com/asset/?id=182491368"] = true,
	["http://www.roblox.com/asset/?id=182491423"] = true,
	["rbxassetid://279227693"] = true,
	["rbxassetid://279229192"] = true,
	["rbxassetid://287112271"] = true,
	["rbxassetid://388723916"] = true,
	["rbxassetid://388726667"] = true,
	["rbxassetid://389472570"] = true,
	["rbxassetid://405194080"] = true,
	["rbxassetid://405212265"] = true,
	["rbxassetid://481088553"] = true,
	["rbxassetid://481089053"] = true,
	["rbxassetid://484200742"] = true,
	["rbxassetid://484926359"] = true,
	["rbxassetid://83690472549256"] = true,
	["rbxassetid://107176344504758"] = true,
	["rbxassetid://111090572475133"] = true,
	["rbxassetid://113267949064300"] = true,
	["rbxassetid://131326339350805"] = true,
	["rbxassetid://18665825805"] = true,
	["rbxassetid://215384594"] = true,
}

-- Add all animations from ReplicatedStorage to whitelist
pcall(function()
	for _, animation in ipairs(ReplicatedStorage:GetDescendants()) do
		if animation:IsA("Animation") then
			AntiInvisibleWhitelist[animation.AnimationId] = true
		end
	end
end)

local function watchAnimationTrack(track)
	local animationId = track.Animation and track.Animation.AnimationId
	if not animationId or AntiInvisibleWhitelist[animationId] then return end

	if AntiInvisibleThreads[track] then
		task.cancel(AntiInvisibleThreads[track])
	end
	AntiInvisibleThreads[track] = task.spawn(function()
		repeat
			track:AdjustWeight(0, 0)
			task.wait()
		until not (track.IsPlaying and Settings.anti_invisible)
		AntiInvisibleThreads[track] = nil
	end)
end

local function hookCharacterAnimations(character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid then return end
	local animator = humanoid:WaitForChild("Animator", 5)
	if not animator then return end

	local connection = animator.AnimationPlayed:Connect(function(track)
		if Settings.anti_invisible then
			watchAnimationTrack(track)
		end
	end)
	AntiInvisibleConnections[character] = connection

	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		if Settings.anti_invisible then
			watchAnimationTrack(track)
		end
	end
end

local function hookPlayerAnimations(plr)
	if plr == LocalPlayer then return end
	if plr.Character then
		task.spawn(hookCharacterAnimations, plr.Character)
	end
	table.insert(connections, plr.CharacterAdded:Connect(function(character)
		task.spawn(hookCharacterAnimations, character)
	end))
end

for _, plr in ipairs(Players:GetPlayers()) do
	hookPlayerAnimations(plr)
end
table.insert(connections, Players.PlayerAdded:Connect(hookPlayerAnimations))

local function toggleAntiInvisible(v)
	Settings.anti_invisible = (v == true)
end

-- ============================
-- INFINITE STAMINA
-- ============================
RunService.Heartbeat:Connect(function()
	local char = LocalPlayer.Character
	if not char then return end
	local antiJump = char:FindFirstChild("AntiJump")
	if antiJump then
		antiJump.Disabled = Settings.infinite_stamina
	end
end)

local function toggleInfiniteStamina(v)
	Settings.infinite_stamina = (v == true)
end

-- ============================
-- WEAPON GIVER
-- ============================
local activeConn = nil
local backpackConn = nil

local function getWeapon(weaponName)
	local weaponData = WEAPONS[weaponName]
	if not weaponData then return end

	local backpack = LocalPlayer:FindFirstChild("Backpack")
	local char = LocalPlayer.Character

	if (backpack and backpack:FindFirstChild(weaponName))
		or (char and char:FindFirstChild(weaponName)) then
		return
	end

	if activeConn then
		activeConn:Disconnect()
		activeConn = nil
	end
	if backpackConn then
		backpackConn:Disconnect()
		backpackConn = nil
	end
	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local oldcf = hrp.CFrame
	local received = false

	if backpack then
		backpackConn = backpack.ChildAdded:Connect(function(child)
			if child.Name == weaponName then
				received = true
				if activeConn then
					activeConn:Disconnect()
					activeConn = nil
				end
				if backpackConn then
					backpackConn:Disconnect()
					backpackConn = nil
				end
				hrp.CFrame = oldcf
			end
		end)
	end

	local startTime = tick()
	local maxDuration = 1
	activeConn = RunService.Heartbeat:Connect(function()
		if received or ((tick() - startTime) > maxDuration) then
			if activeConn then
				activeConn:Disconnect()
				activeConn = nil
			end
			if backpackConn then
				backpackConn:Disconnect()
				backpackConn = nil
			end
			hrp.CFrame = oldcf
			return
		end
		local currentHrp = LocalPlayer.Character
			and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not currentHrp then return end

		if weaponName == "FAL" then
			local offsetX = math.random(-3, 3)
			local offsetZ = math.random(-3, 3)
			currentHrp.CFrame = CFrame.new(
				weaponData.targetPos.X + offsetX,
				weaponData.targetPos.Y,
				weaponData.targetPos.Z + offsetZ
			)
		else
			currentHrp.CFrame = weaponData.targetPos
		end

		if weaponData.giverModel and giverRemote then
			pcall(function()
				giverRemote:FireServer(weaponData.giverModel)
			end)
		end
	end)
end

-- ============================
-- HITBOX EXTENDER
-- ============================
local function restoreHitboxes(char)
	for part, size in pairs(OriginalSizes) do
		if part and part.Parent then
			part.Size = size
			part.Transparency = 0
		end
	end
	OriginalSizes = {}
end

local function enlargeHitboxes(char)
	if not char then return end
	local part = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
	if part then
		if not OriginalSizes[part] then
			OriginalSizes[part] = part.Size
		end
		part.Size = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
		part.Transparency = HitboxTransparency
		part.CanCollide = false
	end
end

local function setupPlayerHitbox(plr)
	if plr == LocalPlayer then return end
	if plr.Character then
		enlargeHitboxes(plr.Character)
	end
	HitboxConnections[plr] = plr.CharacterAdded:Connect(function(char)
		task.wait(0.2)
		if HitboxEnabled then
			enlargeHitboxes(char)
		end
	end)
end

local function enableHitbox()
	for _, plr in ipairs(Players:GetPlayers()) do
		setupPlayerHitbox(plr)
	end
	HitboxConnections["_PlayerAdded"] = Players.PlayerAdded:Connect(setupPlayerHitbox)
end

local function disableHitbox()
	HitboxEnabled = false
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			restoreHitboxes(plr.Character)
		end
	end
	for _, conn in pairs(HitboxConnections) do
		if conn and conn.Disconnect then
			conn:Disconnect()
		end
	end
	HitboxConnections = {}
end

-- ============================
-- AIMBOT / SILENT AIM
-- ============================
local function getEffectiveHitPart(character)
	local valid_parts = {}
	for partName, enabled in pairs(Settings.selected_hit_parts) do
		if enabled then
			local check_names = {}
			if partName == "Head" then
				table.insert(check_names, "Head")
			elseif partName == "Torso" then
				table.insert(check_names, "Torso")
				table.insert(check_names, "UpperTorso")
			elseif partName == "Right Arm" then
				table.insert(check_names, "Right Arm")
				table.insert(check_names, "RightUpperArm")
			elseif partName == "Left Arm" then
				table.insert(check_names, "Left Arm")
				table.insert(check_names, "LeftUpperArm")
			elseif partName == "Right Leg" then
				table.insert(check_names, "Right Leg")
				table.insert(check_names, "RightUpperLeg")
			elseif partName == "Left Leg" then
				table.insert(check_names, "Left Leg")
				table.insert(check_names, "LeftUpperLeg")
			end
			for _, name in ipairs(check_names) do
				if character:FindFirstChild(name) then
					table.insert(valid_parts, name)
				end
			end
		end
	end
	if #valid_parts > 0 then
		return valid_parts[math.random(1, #valid_parts)]
	end
	return "Head"
end

-- FOV Circle
local fov_circle = nil
pcall(function()
	fov_circle = Drawing.new("Circle")
	fov_circle.Position = UserInputService:GetMouseLocation()
	fov_circle.Visible = Settings.show_fov
	fov_circle.Color = Settings.fov_color
	fov_circle.Radius = Settings.fov_size
	fov_circle.Transparency = 0.8
	fov_circle.Thickness = 1.5
	fov_circle.Filled = false
	fov_circle.NumSides = 64
end)

if fov_circle then
	table.insert(connections, RunService.PreRender:Connect(function()
		fov_circle.Position = UserInputService:GetMouseLocation()
		fov_circle.Radius = Settings.fov_size
		fov_circle.Visible = Settings.show_fov
		fov_circle.Color = Settings.fov_color
	end))
end

-- Get closest player to crosshair
local function getClosestPlayer(fov)
	fov = fov or math.huge
	local closestPlayer = nil
	local closestPart = nil
	local closestPosition = nil
	local closestDistance = fov

	for _, player in Players:GetPlayers() do
		if (player == LocalPlayer) or not passesAimbotFilter(player) then
			continue
		end
		local character = player.Character
		if not character then continue end
		local hum = character:FindFirstChildOfClass("Humanoid")
		if not hum or (hum.Health <= 0) then continue end

		local chosenPartName = getEffectiveHitPart(character)
		local part = character:FindFirstChild(chosenPartName)
		if not part then continue end

		local screenPosition = Workspace.CurrentCamera:WorldToViewportPoint(part.Position)
		if screenPosition.Z <= 0 then continue end

		local screenCenter = UserInputService:GetMouseLocation()
		local screenDistance = (Vector2.new(screenPosition.X, screenPosition.Y) - screenCenter).Magnitude

		if screenDistance < closestDistance then
			closestPlayer = player
			closestPart = part
			closestPosition = part.Position
			closestDistance = screenDistance
		end
	end
	return closestPlayer, closestPart, closestPosition
end

-- Auto shoot
local function getEquippedWeapon()
	local char = LocalPlayer.Character
	if not char then return nil end
	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Tool") then
			return child
		end
	end
	return nil
end

local autoShootParams = RaycastParams.new()
autoShootParams.FilterType = Enum.RaycastFilterType.Exclude
autoShootParams.CollisionGroup = "ClientBullet"
local lastAutoShotByWeapon = {}
local AutoShootRaycastInProgress = false

local function updateAmmoLabel(weapon, currentAmmo)
	local ok, gunFrame = pcall(function()
		return LocalPlayer.PlayerGui:WaitForChild("Home", 3)
		:WaitForChild("hud", 3)
		:WaitForChild("BottomRightFrame", 3)
		:WaitForChild("GunFrame", 3)
	end)
	if not ok or not gunFrame then return end
	local bulletsLabel = gunFrame:FindFirstChild("BulletsLabel")
	if not bulletsLabel then return end

	local behavior = weapon:GetAttribute("Behavior")
	if behavior == "Sniper" then
		local stored = weapon:GetAttribute("StoredAmmo") or 0
		bulletsLabel.Text = currentAmmo .. " | " .. stored
	else
		local maxAmmo = weapon:GetAttribute("MaxAmmo") or currentAmmo
		bulletsLabel.Text = currentAmmo .. "/" .. maxAmmo
	end
end

local function castPelletRay(weapon, origin, aimPoint, spreadRadius)
	local roll = math.random()
	local behavior = weapon:GetAttribute("Behavior")
	if (behavior == "Sniper") or (behavior == "Shotgun") then
		roll = math.sqrt(roll)
	end
	local range = weapon:GetAttribute("Range") or 1000
	local lookCFrame = CFrame.new(origin, aimPoint)
	local rollAngle = 360 - (720 * math.random())
	local direction = (lookCFrame
		* CFrame.Angles(0, 0, math.rad(rollAngle))
		* CFrame.Angles(0, roll * spreadRadius, 0)
	).LookVector * range

	AutoShootRaycastInProgress = true
	local result = Workspace:Raycast(origin, direction, autoShootParams)
	AutoShootRaycastInProgress = false
	local hitInstance = (result and result.Instance) or nil
	local hitPosition = (result and result.Position) or (origin + direction)
	return hitInstance, hitPosition
end

local function performAutoShot(weapon)
	if not weapon or not shootRemote then return end
	local _, closestPart, closestPosition = getClosestPlayer(Settings.fov_size)
	if not closestPart then return end

	local behavior = weapon:GetAttribute("Behavior")
	local reloadSession = weapon:GetAttribute("Local_ReloadSession") or 0
	local currentAmmo = weapon:GetAttribute("Local_CurrentAmmo") or 0

	if reloadSession ~= 0 then return end
	if currentAmmo <= 0 then return end

	local char = LocalPlayer.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end

	local origin = head.Position
	autoShootParams.FilterDescendantsInstances = { char }
	local aimPoint = closestPosition
	local projectileCount = weapon:GetAttribute("ProjectileCount") or 1
	local spreadRadius = weapon:GetAttribute("SpreadRadius") or 0
	local muzzle = weapon:FindFirstChild("Muzzle")
	local muzzlePos = (muzzle and muzzle.Position) or origin
	local bulletData = {}

	for i = 1, projectileCount do
		local hitInstance, hitPosition = castPelletRay(weapon, origin, aimPoint, spreadRadius)
		table.insert(bulletData, { origin, hitPosition, hitInstance })

		if AutoShootGunTracers then
			pcall(function()
				if behavior == "Sniper" then
					AutoShootGunTracers.createSniper(muzzlePos, hitPosition)
				elseif behavior == "Taser" then
					AutoShootGunTracers.createTaser(muzzlePos, hitPosition)
				else
					AutoShootGunTracers.createBullet(muzzlePos, hitPosition)
				end
			end)
		end
	end

	shootRemote:FireServer(bulletData)
	local newAmmo = currentAmmo - 1
	weapon:SetAttribute("Local_CurrentAmmo", newAmmo)
	updateAmmoLabel(weapon, newAmmo)

	pcall(function()
		local handle = weapon:FindFirstChild("Handle")
		if handle then
			local shootSound = handle:FindFirstChild("ShootSound")
			if shootSound then
				local cloned = shootSound:Clone()
				cloned.Parent = handle
				cloned:Play()
				Debris:AddItem(cloned, 5)
			end
			local flare = handle:FindFirstChild("Flare")
			if flare then
				flare.Enabled = true
				task.delay(0.05, function()
					if flare then flare.Enabled = false end
				end)
			end
		end
	end)
end

-- Auto shot loop
RunService.Heartbeat:Connect(function()
	if not shootRemote then return end
	if not Settings.enabled or not Settings.autoshoot then return end

	local _, closestPart = getClosestPlayer(Settings.fov_size)
	if not closestPart then return end

	local char = LocalPlayer.Character
	local myHumanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not myHumanoid or (myHumanoid.Health <= 0) then return end

	local weapon = getEquippedWeapon()
	if not weapon then return end

	local fireRate = weapon:GetAttribute("FireRate") or 0.1
	local weaponAutoFireAttr = weapon:GetAttribute("AutoFire")
	if not weaponAutoFireAttr then
		fireRate = fireRate * 1.5
	end
	if weapon.Name == "Remington 870" then
		fireRate = 0.45
	end

	local lastShotTime = lastAutoShotByWeapon[weapon.Name] or 0
	if (tick() - lastShotTime) < fireRate then return end
	lastAutoShotByWeapon[weapon.Name] = tick()
	performAutoShot(weapon)
end)

-- Silent aim hook
local LPH_NO_UPVALUES = function(Function)
	return function(...)
		return Function(...)
	end
end

local castRay = filtergc and filtergc("function", { Name = "castRay" }, true)
local old
if castRay and hookfunction then
	old = hookfunction(castRay, LPH_NO_UPVALUES(function(...)
		if Settings.enabled
			and (math.random(1, 100) <= Settings.hit_chance) then
			local closestPlayer, closestPart, closestPosition = getClosestPlayer(Settings.fov_size)
			if closestPlayer and closestPart and closestPosition then
				return closestPart, closestPosition
			end
		end
		return old(...)
	end))
end

-- ============================
-- ESP
-- ============================
local function restoreDefaultNametag(v)
	if v and v.Character and v.Character:FindFirstChildOfClass("Humanoid") then
		pcall(function()
			v.Character:FindFirstChildOfClass("Humanoid").DisplayDistanceType
				= Enum.HumanoidDisplayDistanceType.Viewer
		end)
	end
end

local Holder = Instance.new("Folder")
Holder.Name = "ESP"
pcall(function()
	Holder.Parent = CoreGui
end)
if not Holder.Parent then
	Holder.Parent = Workspace
end

local Box = Instance.new("BoxHandleAdornment")
Box.Name = "nilBox"
Box.Size = Vector3.new(1, 2, 1)
Box.Color3 = Color3.new(100 / 255, 100 / 255, 100 / 255)
Box.Transparency = 0.7
Box.ZIndex = 0
Box.AlwaysOnTop = false
Box.Visible = false

local NameTag = Instance.new("BillboardGui")
NameTag.Name = "nilNameTag"
NameTag.Enabled = false
NameTag.Size = UDim2.new(0, 200, 0, 50)
NameTag.AlwaysOnTop = true
NameTag.StudsOffset = Vector3.new(0, 1.8, 0)
local Tag = Instance.new("TextLabel", NameTag)
Tag.Name = "Tag"
Tag.BackgroundTransparency = 1
Tag.Position = UDim2.new(0, -50, 0, 0)
Tag.Size = UDim2.new(0, 300, 0, 20)
Tag.TextSize = 11
Tag.TextColor3 = Color3.new(1, 1, 1)
Tag.TextStrokeColor3 = Color3.new(0, 0, 0)
Tag.TextStrokeTransparency = 0.4
Tag.Text = "nil"
Tag.Font = Enum.Font.GothamBold

local function unloadCharacter(v)
	local vHolder = Holder:FindFirstChild(v.Name)
	if vHolder then
		vHolder:ClearAllChildren()
	end
	if v.Character and v.Character:FindFirstChild("GetReal") then
		v.Character.GetReal:Destroy()
	end
	restoreDefaultNametag(v)
end

local function loadCharacter(v)
	if not Settings.esp_enabled or not passesEspFilter(v) then
		unloadCharacter(v)
		return
	end
	repeat task.wait() until v.Character ~= nil
	local humanoid = v.Character:WaitForChild("Humanoid", 5)
	if not humanoid then return end

	local vHolder = Holder:FindFirstChild(v.Name)
	if not vHolder then return end
	vHolder:ClearAllChildren()

	-- Box
	local b = Box:Clone()
	b.Name = v.Name .. "Box"
	b.Adornee = v.Character
	b.Parent = vHolder

	-- Nametag
	local t = NameTag:Clone()
	t.Name = v.Name .. "NameTag"
	t.Enabled = true
	t.Parent = vHolder
	t.Adornee = v.Character:WaitForChild("Head", 5)
	if not t.Adornee then
		unloadCharacter(v)
		return
	end
	t.Tag.Text = v.Name

	local teamColor = (v.TeamColor
		and Color3.new(v.TeamColor.r, v.TeamColor.g, v.TeamColor.b))
		or Color3.fromRGB(255, 255, 255)
	b.Color3 = teamColor
	t.Tag.TextColor3 = teamColor

	local updateNameTag = function()
		if not pcall(function()
			v.Character.Humanoid.DisplayDistanceType
				= Enum.HumanoidDisplayDistanceType.Viewer
		end) then
			if update then update:Disconnect() end
		end
	end
	updateNameTag()
	local nameUpdate = v.Character.Humanoid.Changed:Connect(updateNameTag)
	table.insert(connections, nameUpdate)
	return
end

local function loadPlayer(v)
	local vHolder = Holder:FindFirstChild(v.Name) or Instance.new("Folder", Holder)
	vHolder.Name = v.Name

	table.insert(connections, v.CharacterAdded:Connect(function()
		pcall(loadCharacter, v)
	end))
	table.insert(connections, v.CharacterRemoving:Connect(function()
		pcall(unloadCharacter, v)
	end))
	table.insert(connections, v.Changed:Connect(function(prop)
		if (prop == "TeamColor") or (prop == "Team") then
			unloadCharacter(v)
			task.wait()
			loadCharacter(v)
		end
	end))

	if v.Character then
		pcall(loadCharacter, v)
	end
end

for _, v in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		pcall(loadPlayer, v)
	end)
end
table.insert(connections, Players.PlayerAdded:Connect(function(v)
	pcall(loadPlayer, v)
end))

-- Highlight ESP
local function espHighlight(target, color)
	if not Settings.esp_enabled or not passesEspFilter(target) then
		if target.Character and target.Character:FindFirstChild("GetReal") then
			target.Character.GetReal.Enabled = false
		end
		return
	end
	if target.Character then
		local highlight = target.Character:FindFirstChild("GetReal")
		if not highlight then
			highlight = Instance.new("Highlight")
			highlight.Name = "GetReal"
			highlight.Adornee = target.Character
			highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			highlight.FillColor = color
			highlight.Parent = target.Character
		else
			highlight.FillColor = color
			highlight.Enabled = true
		end
	end
end

-- ESP loop
local isRunning = true
task.spawn(function()
	while isRunning and task.wait(0.1) do
		if Settings.esp_enabled then
			for _, v in ipairs(Players:GetPlayers()) do
				if v ~= LocalPlayer then
					if passesEspFilter(v) then
						local targetColor = (_G.UseTeamColor
							and ((v.TeamColor and v.TeamColor.Color)
								or Color3.fromRGB(255, 255, 255)))
							or (isEnemyTeam(v) and _G.EnemyColor)
							or _G.FriendColor
						espHighlight(v, targetColor)
					else
						unloadCharacter(v)
					end
				end
			end
		else
			for _, v in ipairs(Players:GetPlayers()) do
				unloadCharacter(v)
			end
			Holder:ClearAllChildren()
		end
	end
end)

-- ============================
-- GUI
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

local main_corner = Instance.new("UICorner")
main_corner.CornerRadius = UDim.new(0, 8)
main_corner.Parent = main_frame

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
resize_handle.Font = Enum.Font.GothamBold
resize_handle.ZIndex = 50
resize_handle.Parent = main_frame

local resizing = false
local resizeStartPos = Vector2.zero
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

local title_corner = Instance.new("UICorner")
title_corner.CornerRadius = UDim.new(0, 8)
title_corner.Parent = title_bar

local title_text = Instance.new("TextLabel")
title_text.Size = UDim2.new(1, -50, 1, 0)
title_text.Position = UDim2.new(0, 12, 0, 0)
title_text.BackgroundTransparency = 1
title_text.Text = "LUXERIA HUB - PRISON LIFE"
title_text.TextColor3 = Color3.fromRGB(240, 243, 255)
title_text.TextSize = 12
title_text.Font = Enum.Font.GothamBold
title_text.TextXAlignment = Enum.TextXAlignment.Left
title_text.Parent = title_bar

local chrome_btn = Instance.new("TextButton")
chrome_btn.Size = UDim2.new(0, 26, 0, 26)
chrome_btn.Position = UDim2.new(1, -32, 0, 5)
chrome_btn.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
chrome_btn.BorderSizePixel = 0
chrome_btn.Text = "−"
chrome_btn.TextColor3 = Color3.fromRGB(200, 205, 220)
chrome_btn.Font = Enum.Font.GothamBold
chrome_btn.TextSize = 14
chrome_btn.Parent = title_bar

local chrome_corner = Instance.new("UICorner")
chrome_corner.CornerRadius = UDim.new(0, 6)
chrome_corner.Parent = chrome_btn

-- Tab Bar
local tab_bar = Instance.new("Frame")
tab_bar.Name = "TabBar"
tab_bar.Size = UDim2.new(1, -20, 0, 30)
tab_bar.Position = UDim2.new(0, 10, 0, 44)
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
content_container.Size = UDim2.new(1, -20, 1, -86)
content_container.Position = UDim2.new(0, 10, 0, 78)
content_container.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
content_container.BorderSizePixel = 0
content_container.ClipsDescendants = false
content_container.Parent = main_frame

local content_corner = Instance.new("UICorner")
content_corner.CornerRadius = UDim.new(0, 8)
content_corner.Parent = content_container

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
	tab_btn.Font = Enum.Font.GothamBold
	tab_btn.TextSize = 10
	tab_btn.LayoutOrder = order
	tab_btn.Parent = tab_bar

	local tab_corner = Instance.new("UICorner")
	tab_corner.CornerRadius = UDim.new(0, 6)
	tab_corner.Parent = tab_btn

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
-- UI COMPONENT BUILDERS
-- ============================

-- Section Header
local function createSectionHeader(parent, text, order)
	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, 22)
	header.BackgroundTransparency = 1
	header.Text = "— " .. string.upper(text) .. " —"
	header.TextColor3 = Color3.fromRGB(130, 140, 165)
	header.TextSize = 10
	header.Font = Enum.Font.GothamBold
	header.LayoutOrder = order
	header.Parent = parent
	return header
end

-- Switch with note
local function createSwitchWithNote(parent, text, noteText, initialState, callback, order)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	frame.BorderSizePixel = 0
	frame.LayoutOrder = order
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = frame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.45, 0, 1, 0)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local note = Instance.new("TextLabel")
	note.Size = UDim2.new(0.3, 0, 1, 0)
	note.Position = UDim2.new(0.45, 0, 0, 0)
	note.BackgroundTransparency = 1
	note.Text = noteText
	note.TextColor3 = Color3.fromRGB(150, 160, 185)
	note.TextSize = 9
	note.Font = Enum.Font.GothamMedium
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.Parent = frame

	local switch_btn = Instance.new("TextButton")
	switch_btn.Size = UDim2.new(0, 40, 0, 20)
	switch_btn.Position = UDim2.new(1, -48, 0.5, -10)
	switch_btn.BackgroundColor3 = (initialState and Settings.ui_color)
		or Color3.fromRGB(42, 46, 60)
	switch_btn.BorderSizePixel = 0
	switch_btn.Text = ""
	switch_btn.Parent = frame
	local switch_corner = Instance.new("UICorner")
	switch_corner.CornerRadius = UDim.new(1, 0)
	switch_corner.Parent = switch_btn

	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 14, 0, 14)
	dot.Position = (initialState and UDim2.new(1, -16, 0.5, -7))
		or UDim2.new(0, 2, 0.5, -7)
	dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	dot.BorderSizePixel = 0
	dot.Parent = switch_btn
	local dot_corner = Instance.new("UICorner")
	dot_corner.CornerRadius = UDim.new(1, 0)
	dot_corner.Parent = dot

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

-- Switch
local function createSwitch(parent, text, initialState, callback, order)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	frame.BorderSizePixel = 0
	frame.LayoutOrder = order
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = frame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.65, 0, 1, 0)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = Enum.Font.GothamMedium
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
	local switch_corner = Instance.new("UICorner")
	switch_corner.CornerRadius = UDim.new(1, 0)
	switch_corner.Parent = switch_btn

	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 14, 0, 14)
	dot.Position = (initialState and UDim2.new(1, -16, 0.5, -7))
		or UDim2.new(0, 2, 0.5, -7)
	dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	dot.BorderSizePixel = 0
	dot.Parent = switch_btn
	local dot_corner = Instance.new("UICorner")
	dot_corner.CornerRadius = UDim.new(1, 0)
	dot_corner.Parent = dot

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

-- Slider
local function createSlider(parent, text, min, max, initial, suffix, callback, order)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 42)
	frame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	frame.BorderSizePixel = 0
	frame.LayoutOrder = order
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = frame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.6, 0, 0, 16)
	label.Position = UDim2.new(0, 10, 0, 5)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local val_label = Instance.new("TextLabel")
	val_label.Size = UDim2.new(0.3, 0, 0, 16)
	val_label.Position = UDim2.new(0.7, -10, 0, 5)
	val_label.BackgroundTransparency = 1
	val_label.Text = tostring(initial) .. suffix
	val_label.TextColor3 = Settings.ui_color
	val_label.TextSize = 11
	val_label.Font = Enum.Font.GothamBold
	val_label.TextXAlignment = Enum.TextXAlignment.Right
	val_label.Parent = frame
	table.insert(theme_labels, val_label)

	local slider_track = Instance.new("Frame")
	slider_track.Size = UDim2.new(1, -20, 0, 8)
	slider_track.Position = UDim2.new(0, 10, 1, -12)
	slider_track.BackgroundColor3 = Color3.fromRGB(42, 46, 60)
	slider_track.BorderSizePixel = 0
	slider_track.Parent = frame
	local track_corner = Instance.new("UICorner")
	track_corner.CornerRadius = UDim.new(1, 0)
	track_corner.Parent = slider_track

	local fillRatio = math.clamp((initial - min) / (max - min), 0, 1)
	local slider_fill = Instance.new("Frame")
	slider_fill.Size = UDim2.new(fillRatio, 0, 1, 0)
	slider_fill.BackgroundColor3 = Settings.ui_color
	slider_fill.BorderSizePixel = 0
	slider_fill.Parent = slider_track
	table.insert(theme_sliders, slider_fill)
	local fill_corner = Instance.new("UICorner")
	fill_corner.CornerRadius = UDim.new(1, 0)
	fill_corner.Parent = slider_fill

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

-- Button
local function createButton(parent, text, bgColor, callback, order)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = bgColor
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.LayoutOrder = order
	btn.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(function()
		callback(btn)
	end)
	return btn
end

-- Keybind Picker
local function createKeybindPicker(parent, title, defaultKey, onChanged, order)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	frame.BorderSizePixel = 0
	frame.LayoutOrder = order
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = frame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.55, 0, 1, 0)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = title
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local bind_btn = Instance.new("TextButton")
	bind_btn.Size = UDim2.new(0.4, -10, 0, 22)
	bind_btn.Position = UDim2.new(0.6, 0, 0.5, -11)
	bind_btn.BackgroundColor3 = Color3.fromRGB(36, 40, 54)
	bind_btn.BorderSizePixel = 0
	bind_btn.Text = defaultKey.Name
	bind_btn.TextColor3 = Settings.ui_color
	bind_btn.Font = Enum.Font.GothamBold
	bind_btn.TextSize = 10
	bind_btn.Parent = frame
	local bind_corner = Instance.new("UICorner")
	bind_corner.CornerRadius = UDim.new(0, 4)
	bind_corner.Parent = bind_btn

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

-- Color Picker
local function createColorPicker(parent, title, defaultColor, onChange, order)
	local h, s, v = defaultColor:ToHSV()
	local colorOpen = false

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	frame.BorderSizePixel = 0
	frame.LayoutOrder = order
	frame.ClipsDescendants = true
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = frame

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
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = headerBtn

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 20, 1, 0)
	arrow.Position = UDim2.new(1, -26, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = "▼"
	arrow.TextColor3 = Color3.fromRGB(150, 155, 175)
	arrow.TextSize = 9
	arrow.Font = Enum.Font.GothamBold
	arrow.Parent = headerBtn

	local preview = Instance.new("Frame")
	preview.Size = UDim2.new(0, 24, 0, 14)
	preview.Position = UDim2.new(1, -54, 0.5, -7)
	preview.BackgroundColor3 = defaultColor
	preview.BorderSizePixel = 0
	preview.Parent = headerBtn
	local previewCorner = Instance.new("UICorner")
	previewCorner.CornerRadius = UDim.new(0, 4)
	previewCorner.Parent = preview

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
		local trackCorner = Instance.new("UICorner")
		trackCorner.CornerRadius = UDim.new(1, 0)
		trackCorner.Parent = track
		local grad = Instance.new("UIGradient")
		grad.Color = gradientColorSeq
		grad.Parent = track
		local cursor = Instance.new("Frame")
		cursor.Size = UDim2.new(0, 6, 1, 4)
		cursor.Position = UDim2.new(initialVal, -3, 0, -2)
		cursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		cursor.BorderSizePixel = 0
		cursor.Parent = track
		local cursorCorner = Instance.new("UICorner")
		cursorCorner.CornerRadius = UDim.new(1, 0)
		cursorCorner.Parent = cursor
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
		colorOpen = not colorOpen
		arrow.Text = (colorOpen and "▲") or "▼"
		local targetHeight = (colorOpen and 110) or 32
		TweenService:Create(frame, TweenInfo.new(0.15,
			Enum.EasingStyle.Quart,
			Enum.EasingDirection.Out),
			{ Size = UDim2.new(1, 0, 0, targetHeight) }
		):Play()
		if not is_minimized then
			local mainTargetH = (colorOpen and (default_expanded_height + 80))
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

-- Multi-select Dropdown
local function createMultiselectDropdown(parent, title, options, stateTable, onChange, order)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	frame.BorderSizePixel = 0
	frame.LayoutOrder = order
	frame.ClipsDescendants = false
	frame.ZIndex = 10 - order
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = frame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.5, 0, 0, 32)
	label.Position = UDim2.new(0, 10, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = title
	label.TextColor3 = Color3.fromRGB(210, 215, 230)
	label.TextSize = 11
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = frame.ZIndex
	label.Parent = frame

	local dropBtn = Instance.new("TextButton")
	dropBtn.Size = UDim2.new(0.45, -10, 0, 22)
	dropBtn.Position = UDim2.new(0.55, 0, 0, 5)
	dropBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 54)
	dropBtn.BorderSizePixel = 0
	dropBtn.TextColor3 = Settings.ui_color
	dropBtn.Font = Enum.Font.GothamBold
	dropBtn.TextSize = 10
	dropBtn.ZIndex = frame.ZIndex
	dropBtn.Parent = frame
	local dropCorner = Instance.new("UICorner")
	dropCorner.CornerRadius = UDim.new(0, 4)
	dropCorner.Parent = dropBtn

	local listFrame = Instance.new("Frame")
	listFrame.Size = UDim2.new(0.45, -10, 0, #options * 24)
	listFrame.Position = UDim2.new(0.55, 0, 1, 3)
	listFrame.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
	listFrame.BorderSizePixel = 0
	listFrame.Visible = false
	listFrame.ZIndex = frame.ZIndex + 5
	listFrame.Parent = frame
	local listCorner = Instance.new("UICorner")
	listCorner.CornerRadius = UDim.new(0, 4)
	listCorner.Parent = listFrame
	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = listFrame

	local function updateSummaryText()
		local selectedCount = 0
		for _, opt in ipairs(options) do
			if stateTable[opt] then
				selectedCount += 1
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
		dropBtn.Text = textStr .. ((dropOpen and "  ▲") or "  ▼")
	end

	local dropOpen = false
	updateSummaryText()

	dropBtn.MouseButton1Click:Connect(function()
		dropOpen = not dropOpen
		listFrame.Visible = dropOpen
		updateSummaryText()
	end)

	for i, opt in ipairs(options) do
		local optBtn = Instance.new("TextButton")
		optBtn.Size = UDim2.new(1, 0, 0, 24)
		optBtn.BackgroundTransparency = 1
		optBtn.Font = Enum.Font.GothamMedium
		optBtn.TextSize = 10
		optBtn.TextXAlignment = Enum.TextXAlignment.Left
		optBtn.LayoutOrder = i
		optBtn.ZIndex = listFrame.ZIndex + 1
		optBtn.Parent = listFrame

		local function refreshOptText()
			local prefix = (stateTable[opt] and "  [✓] ") or "  [  ] "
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
	weaponOrder += 1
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
local playerTPCorner = Instance.new("UICorner")
playerTPCorner.CornerRadius = UDim.new(0, 6)
playerTPCorner.Parent = playerTPFrame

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
searchBox.Font = Enum.Font.GothamMedium
searchBox.TextSize = 10
searchBox.Parent = playerTPFrame
local searchCorner = Instance.new("UICorner")
searchCorner.CornerRadius = UDim.new(0, 4)
searchCorner.Parent = searchBox

local playerListFrame = Instance.new("ScrollingFrame")
playerListFrame.Size = UDim2.new(1, -12, 0, 75)
playerListFrame.Position = UDim2.new(0, 6, 0, 34)
playerListFrame.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
playerListFrame.BorderSizePixel = 0
playerListFrame.ScrollBarThickness = 3
playerListFrame.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
playerListFrame.Parent = playerTPFrame
local playerListCorner = Instance.new("UICorner")
playerListCorner.CornerRadius = UDim.new(0, 4)
playerListCorner.Parent = playerListFrame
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
				index += 1
				local pBtn = Instance.new("TextButton")
				pBtn.Size = UDim2.new(1, -4, 0, 20)
				pBtn.BackgroundTransparency = 1
				pBtn.Text = "  " .. p.DisplayName .. " (@" .. p.Name .. ")"
				pBtn.TextColor3 = (selectedPlayerTarget == p)
					and Settings.ui_color
					or Color3.fromRGB(150, 155, 175)
				pBtn.Font = Enum.Font.GothamMedium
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

if SCRIPT_OK then
	print("[LuxeriaHub] All systems OK")
else
	warn("[LuxeriaHub] SCRIPT ERROR: " .. tostring(SCRIPT_ERR))
	warn("[LuxeriaHub] Check your executor console for details")
end
