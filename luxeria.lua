--[[ ═══════════════════════════════════════════════════════════════
     LUXERIA HUB v8.0 — Centralized State Architecture
     Fixed Chams · Fixed Noclip · Fixed Keybinds · Fixed UI Syncing
     ═══════════════════════════════════════════════════════════════ ]]
print("[Luxeria v8.0] Booting...")

if _G.LuxeriaGUI then pcall(function() _G.LuxeriaGUI:Destroy() end) end

do
    local Players          = game:GetService("Players")
    local RunService       = game:GetService("RunService")
    local UIS              = game:GetService("UserInputService")
    local TweenService     = game:GetService("TweenService")
    local CoreGui          = game:GetService("CoreGui")
    local Workspace        = game:GetService("Workspace")
    local Lighting         = game:GetService("Lighting")
    local ReplicatedStorage= game:GetService("ReplicatedStorage")
    local LocalPlayer      = Players.LocalPlayer

    -- ═══════════ THEME ═══════════
    local T = {
        Base=Color3.fromRGB(14,14,20), Panel=Color3.fromRGB(20,20,28),
        Surface=Color3.fromRGB(26,26,36), Hover=Color3.fromRGB(34,34,48),
        Accent=Color3.fromRGB(88,120,255), Text=Color3.fromRGB(235,238,250),
        TextDim=Color3.fromRGB(130,135,160), Success=Color3.fromRGB(80,220,140),
        Danger=Color3.fromRGB(255,75,90), Warning=Color3.fromRGB(255,180,50),
        Stroke=Color3.fromRGB(40,40,52),
    }

    -- ═══════════ CENTRAL STATE ═══════════
    local State = {
        silentAim = false,
        espEnabled = false,
        espChams = true,
        noclip = false,
        fly = false,
        pressureJump = false,
        infiniteJump = false,
        noSpread = false,
        fovSize = 180,
        hitChance = 75
    }
    
    local Conn = {}
    local function C(c) table.insert(Conn, c) return c end
    local function hrp(ch) return ch and ch:FindFirstChild("HumanoidRootPart") end
    local function hum(ch) return ch and ch:FindFirstChildOfClass("Humanoid") end
    local function myChar() return LocalPlayer.Character end
    local function myHum() return hum(LocalPlayer.Character) end
    local function myHRP() return hrp(LocalPlayer.Character) end

    -- ═══════════ UI BASE & NOTIFICATIONS ═══════════
    local gui = Instance.new("ScreenGui")
    gui.Name = "LuxeriaGUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    pcall(function() gui.Parent = CoreGui end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    _G.LuxeriaGUI = gui

    local function notify(title, msg)
        local n = Instance.new("Frame", gui)
        n.Size = UDim2.new(0, 280, 0, 60)
        n.Position = UDim2.new(1, 10, 1, -80)
        n.BackgroundColor3 = T.Panel
        n.BorderSizePixel = 0
        Instance.new("UICorner", n).CornerRadius = UDim.new(0, 8)
        local st = Instance.new("UIStroke", n)
        st.Color = T.Accent
        st.Thickness = 1.5
        local tl = Instance.new("TextLabel", n)
        tl.Size = UDim2.new(1, -20, 0, 20)
        tl.Position = UDim2.new(0, 10, 0, 6)
        tl.BackgroundTransparency = 1
        tl.Text = title
        tl.Font = Enum.Font.GothamBold
        tl.TextSize = 12
        tl.TextColor3 = T.Accent
        tl.TextXAlignment = Enum.TextXAlignment.Left
        local ml = Instance.new("TextLabel", n)
        ml.Size = UDim2.new(1, -20, 0, 28)
        ml.Position = UDim2.new(0, 10, 0, 26)
        ml.BackgroundTransparency = 1
        ml.Text = msg
        ml.Font = Enum.Font.GothamMedium
        ml.TextSize = 11
        ml.TextColor3 = T.Text
        ml.TextXAlignment = Enum.TextXAlignment.Left
        ml.TextWrapped = true
        TweenService:Create(n, TweenInfo.new(0.3), { Position = UDim2.new(1, -290, 1, -80) }):Play()
        task.delay(3, function()
            TweenService:Create(n, TweenInfo.new(0.3), { Position = UDim2.new(1, 10, 1, -80) }):Play()
            task.wait(0.35)
            if n then n:Destroy() end
        end)
    end

    -- ═══════════ FEATURE FUNCTIONS (Called by UI, Cmds, and Keys) ═══════════
    
    -- 1. NOCLIP
    local noclipConn = nil
    function ToggleNoclip(val)
        State.noclip = (val ~= nil) and val or not State.noclip
        if State.noclip then
            if not noclipConn then
                noclipConn = RunService.Heartbeat:Connect(function()
                    local ch = myChar()
                    if ch then
                        for _, p in ipairs(ch:GetDescendants()) do
                            if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
                        end
                    end
                end)
            end
            notify("Noclip", "Enabled")
        else
            if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
            notify("Noclip", "Disabled")
        end
        if _G.LuxeriaToggles["Noclip"] then _G.LuxeriaToggles["Noclip"](State.noclip) end
    end

    -- 2. FLY
    local flyConn, flyBV, flyBG = nil, nil, nil
    function ToggleFly(val)
        State.fly = (val ~= nil) and val or not State.fly
        if State.fly then
            local h, r = myHum(), myHRP(); if not h or not r then return end
            h.PlatformStand = true
            flyBG = Instance.new("BodyGyro", r); flyBG.P = 90000; flyBG.maxTorque = Vector3.new(9e9,9e9,9e9); flyBG.cframe = r.CFrame
            flyBV = Instance.new("BodyVelocity", r); flyBV.maxForce = Vector3.new(9e9,9e9,9e9); flyBV.velocity = Vector3.zero
            local cam = Workspace.CurrentCamera
            flyConn = RunService.RenderStepped:Connect(function()
                if not h or not h.Parent or h.Health <= 0 then ToggleFly(false); return end
                h.PlatformStand = true
                local f = (UIS:IsKeyDown(Enum.KeyCode.W) and 1) or 0
                local b = (UIS:IsKeyDown(Enum.KeyCode.S) and -1) or 0
                local l = (UIS:IsKeyDown(Enum.KeyCode.A) and -1) or 0
                local rr = (UIS:IsKeyDown(Enum.KeyCode.D) and 1) or 0
                local u = (UIS:IsKeyDown(Enum.KeyCode.Space) and 1) or 0
                local d = (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and -1) or 0
                local dir = Vector3.new(l+rr, u+d, f+b); if dir.Magnitude > 0 then dir = dir.Unit end
                flyBG.cframe = cam.CFrame
                flyBV.velocity = (cam.CFrame.RightVector * dir.X * 50) + (Vector3.new(0,1,0) * dir.Y * 50) + (cam.CFrame.LookVector * dir.Z * 50)
            end)
            notify("Fly", "Enabled")
        else
            if flyConn then flyConn:Disconnect(); flyConn = nil end
            if flyBV then flyBV:Destroy(); flyBV = nil end
            if flyBG then flyBG:Destroy(); flyBG = nil end
            local h = myHum(); if h then h.PlatformStand = false end
            notify("Fly", "Disabled")
        end
    end

    -- 3. PRESSURE JUMP
    function TogglePressureJump(val)
        State.pressureJump = (val ~= nil) and val or not State.pressureJump
        notify("Pressure Jump", State.pressureJump and "Hold P" or "Disabled")
        if _G.LuxeriaToggles["Pressure Jump"] then _G.LuxeriaToggles["Pressure Jump"](State.pressureJump) end
    end

    -- ═══════════ LOOPS ═══════════
    
    -- Pressure Jump Loop
    local pjLast = 0
    C(RunService.Heartbeat:Connect(function()
        if not State.pressureJump then return end
        if not UIS:IsKeyDown(Enum.KeyCode.P) then return end
        local now = tick(); if now - pjLast < 0.1 then return end; pjLast = now
        local ch, h, r = myChar(), myHum(), myHRP(); if not ch or not h or not r then return end
        local params = RaycastParams.new(); params.FilterDescendantsInstances = {ch}; params.FilterType = Enum.RaycastFilterType.Exclude
        if not Workspace:Raycast(r.Position, Vector3.new(0, 15, 0), params) then return end
        h.Jump = true; h:ChangeState(Enum.HumanoidStateType.Jumping); task.wait(0.02)
        h:ChangeState(Enum.HumanoidStateType.RunningNoPhysics); task.wait(0.02)
        r.AssemblyLinearVelocity = Vector3.new(r.AssemblyLinearVelocity.X, 25, r.AssemblyLinearVelocity.Z)
    end))

    -- Infinite Jump Loop
    C(UIS.JumpRequest:Connect(function()
        if State.infiniteJump then
            local h = myHum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end))

    -- ═══════════ ESP & CHAMS SYSTEM ═══════════
    local espFolder = Instance.new("Folder")
    espFolder.Name = "LuxeriaESP"
    pcall(function() espFolder.Parent = CoreGui end)
    if not espFolder.Parent then espFolder.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    
    local tracers = {}
    local hasDrawing = pcall(function() Drawing.new("Line") end)

    C(RunService.Heartbeat:Connect(function()
        if not State.espEnabled then
            for _, c in ipairs(espFolder:GetChildren()) do c:Destroy() end
            for _, line in pairs(tracers) do line.Visible = false end
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Character then
                    local hl = p.Character:FindFirstChild("LuxeriaChams")
                    if hl then hl:Destroy() end
                end
            end
            return
        end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character.Parent then
                local h = hum(p.Character)
                if h and h.Health > 0 then
                    
                    -- Chams
                    if State.espChams then
                        local hl = p.Character:FindFirstChild("LuxeriaChams")
                        if not hl then
                            hl = Instance.new("Highlight")
                            hl.Name = "LuxeriaChams"
                            hl.Adornee = p.Character
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.FillTransparency = 0.5
                            hl.OutlineTransparency = 0
                            hl.Parent = p.Character
                        end
                        local c = p.TeamColor and p.TeamColor.Color or T.Danger
                        hl.FillColor = c
                        hl.OutlineColor = c
                    else
                        local hl = p.Character:FindFirstChild("LuxeriaChams")
                        if hl then hl:Destroy() end
                    end

                    -- Nametags
                    local espName = "ESP_" .. p.Name
                    local bill = espFolder:FindFirstChild(espName)
                    
                    if not bill then
                        bill = Instance.new("BillboardGui")
                        bill.Name = espName
                        bill.Size = UDim2.new(0, 240, 0, 100)
                        bill.StudsOffset = Vector3.new(0, 3, 0)
                        bill.AlwaysOnTop = true
                        bill.Adornee = p.Character
                        bill.Parent = espFolder

                        local nameLbl = Instance.new("TextLabel", bill)
                        nameLbl.Name = "NameLbl"; nameLbl.Size = UDim2.new(1, 0, 0, 20)
                        nameLbl.BackgroundTransparency = 1; nameLbl.TextSize = 13; nameLbl.Font = Enum.Font.GothamBold
                        nameLbl.TextColor3 = Color3.new(1, 1, 1); nameLbl.TextStrokeTransparency = 0.3; nameLbl.TextStrokeColor3 = Color3.new(0, 0, 0)

                        local hpBG = Instance.new("Frame", bill)
                        hpBG.Name = "HPBG"; hpBG.Size = UDim2.new(0.85, 0, 0, 6); hpBG.Position = UDim2.new(0.075, 0, 0, 22)
                        hpBG.BackgroundColor3 = Color3.fromRGB(45, 45, 55); hpBG.BorderSizePixel = 0
                        Instance.new("UICorner", hpBG).CornerRadius = UDim.new(1, 0)

                        local hpFill = Instance.new("Frame", hpBG)
                        hpFill.Name = "HPFill"; hpFill.Size = UDim2.new(1, 0, 1, 0); hpFill.BorderSizePixel = 0
                        Instance.new("UICorner", hpFill).CornerRadius = UDim.new(1, 0)

                        local distTxt = Instance.new("TextLabel", bill)
                        distTxt.Name = "DistTxt"; distTxt.Size = UDim2.new(1, 0, 0, 12); distTxt.Position = UDim2.new(0, 0, 0, 34)
                        distTxt.BackgroundTransparency = 1; distTxt.TextSize, distTxt.Font = 10, Enum.Font.GothamBold
                        distTxt.TextColor3 = T.Accent; distTxt.TextStrokeTransparency = 0.5
                    end
                    
                    if bill.Adornee ~= p.Character then bill.Adornee = p.Character end

                    local max = math.max(h.MaxHealth, 1)
                    local pct = math.clamp(h.Health / max, 0, 1)
                    bill.HPBG.HPFill.Size = UDim2.new(pct, 0, 1, 0)
                    bill.HPBG.HPFill.BackgroundColor3 = pct > 0.5 and T.Success or T.Danger
                    
                    local myR, theirR = myHRP(), hrp(p.Character)
                    if myR and theirR then
                        bill.DistTxt.Text = string.format("%d studs", math.floor((myR.Position - theirR.Position).Magnitude))
                    end
                    
                    bill.NameLbl.Text = p.DisplayName or p.Name
                end
            end
        end
    end))

    -- ═══════════ MAIN UI CREATION ═══════════
    local main = Instance.new("Frame", gui)
    main.Size = UDim2.new(0, 620, 0, 480)
    main.Position = UDim2.new(0.5, -310, 0.5, -240)
    main.BackgroundColor3 = T.Base; main.BorderSizePixel = 0
    main.Active = true; main.Draggable = true
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
    local stroke = Instance.new("UIStroke", main); stroke.Color = T.Stroke; stroke.Thickness = 1.5

    local titleBar = Instance.new("Frame", main)
    titleBar.Size = UDim2.new(1, 0, 0, 40); titleBar.BackgroundColor3 = T.Panel; titleBar.BorderSizePixel = 0
    Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 12)
    
    local titleLbl = Instance.new("TextLabel", titleBar)
    titleLbl.Size = UDim2.new(1, -60, 1, 0); titleLbl.Position = UDim2.new(0, 16, 0, 0)
    titleLbl.BackgroundTransparency = 1; titleLbl.Text = "LUXERIA HUB  ·  v8.0"
    titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 14; titleLbl.TextColor3 = T.Text
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left

    local closeBtn = Instance.new("TextButton", titleBar)
    closeBtn.Size = UDim2.new(0, 28, 0, 28); closeBtn.Position = UDim2.new(1, -36, 0, 6)
    closeBtn.BackgroundColor3 = T.Surface; closeBtn.BorderSizePixel = 0
    closeBtn.Text = "×"; closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 18; closeBtn.TextColor3 = T.TextDim
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
    closeBtn.MouseButton1Click:Connect(function() gui.Enabled = false end)

    local tabBar = Instance.new("Frame", main)
    tabBar.Size = UDim2.new(1, -24, 0, 32); tabBar.Position = UDim2.new(0, 12, 0, 48)
    tabBar.BackgroundTransparency = 1
    local tabLayout = Instance.new("UIListLayout", tabBar)
    tabLayout.FillDirection = Enum.FillDirection.Horizontal; tabLayout.Padding = UDim.new(0, 4)

    local content = Instance.new("Frame", main)
    content.Size = UDim2.new(1, -24, 1, -132); content.Position = UDim2.new(0, 12, 0, 84)
    content.BackgroundColor3 = T.Panel; content.BorderSizePixel = 0; content.ClipsDescendants = true
    Instance.new("UICorner", content).CornerRadius = UDim.new(0, 10)

    local cmdBar = Instance.new("Frame", main)
    cmdBar.Size = UDim2.new(1, -24, 0, 36); cmdBar.Position = UDim2.new(0, 12, 1, -44)
    cmdBar.BackgroundColor3 = T.Surface; cmdBar.BorderSizePixel = 0
    Instance.new("UICorner", cmdBar).CornerRadius = UDim.new(0, 8)

    local cmdPrefix = Instance.new("TextLabel", cmdBar)
    cmdPrefix.Size = UDim2.new(0, 20, 1, 0); cmdPrefix.Position = UDim2.new(0, 10, 0, 0)
    cmdPrefix.BackgroundTransparency = 1; cmdPrefix.Text = ";"
    cmdPrefix.Font = Enum.Font.GothamBold; cmdPrefix.TextSize = 14; cmdPrefix.TextColor3 = T.Accent

    local cmdInput = Instance.new("TextBox", cmdBar)
    cmdInput.Size = UDim2.new(1, -40, 1, 0); cmdInput.Position = UDim2.new(0, 30, 0, 0)
    cmdInput.BackgroundTransparency = 1; cmdInput.Text = ""
    cmdInput.PlaceholderText = "Type a command… try 'help'"
    cmdInput.PlaceholderColor3 = T.TextDim; cmdInput.TextColor3 = T.Text
    cmdInput.Font = Enum.Font.GothamMedium; cmdInput.TextSize = 13; cmdInput.TextXAlignment = Enum.TextXAlignment.Left

    local tabs, currentTab = {}, nil
    local function makeTab(name, order)
        local btn = Instance.new("TextButton", tabBar)
        btn.Size = UDim2.new(0.155, -3, 1, 0); btn.BackgroundColor3 = T.Surface
        btn.BorderSizePixel = 0; btn.Text = name; btn.Font = Enum.Font.GothamBold; btn.TextSize = 10
        btn.TextColor3 = T.TextDim; btn.LayoutOrder = order
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        
        local scroll = Instance.new("ScrollingFrame", content)
        scroll.Size = UDim2.new(1, 0, 1, 0); scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4; scroll.ScrollBarImageColor3 = T.Accent; scroll.Visible = false; scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        local pad = Instance.new("UIPadding", scroll)
        pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12), UDim.new(0, 12), UDim.new(0, 12)
        local lay = Instance.new("UIListLayout", scroll)
        lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Padding = UDim.new(0, 6)
        lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            scroll.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 24)
        end)
        
        tabs[name] = { btn = btn, scroll = scroll }
        btn.MouseButton1Click:Connect(function()
            for n, t in pairs(tabs) do
                local a = (n == name)
                t.scroll.Visible = a
                TweenService:Create(t.btn, TweenInfo.new(0.15), {
                    BackgroundColor3 = a and T.Accent or T.Surface, TextColor3 = a and Color3.new(1,1,1) or T.TextDim,
                }):Play()
            end
            currentTab = name
        end)
        return scroll
    end

    local function header(p, text, ord)
        local f = Instance.new("Frame", p); f.Size = UDim2.new(1, 0, 0, 22); f.BackgroundTransparency = 1; f.LayoutOrder = ord
        local bar = Instance.new("Frame", f); bar.Size = UDim2.new(0, 3, 0, 14); bar.Position = UDim2.new(0, 0, 0.5, -7)
        bar.BackgroundColor3 = T.Accent; bar.BorderSizePixel = 0; Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
        local lbl = Instance.new("TextLabel", f); lbl.Size = UDim2.new(1, -12, 1, 0); lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1; lbl.Text = string.upper(text); lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 10; lbl.TextColor3 = T.Accent; lbl.TextXAlignment = Enum.TextXAlignment.Left
    end

    local function toggle(p, text, init, cb, ord)
        local f = Instance.new("Frame", p); f.Size = UDim2.new(1, 0, 0, 32); f.BackgroundColor3 = T.Surface; f.BorderSizePixel = 0; f.LayoutOrder = ord
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
        local lbl = Instance.new("TextLabel", f); lbl.Size = UDim2.new(0.7, 0, 1, 0); lbl.Position = UDim2.new(0, 12, 0, 0)
        lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11; lbl.TextColor3 = T.Text; lbl.TextXAlignment = Enum.TextXAlignment.Left
        local sw = Instance.new("TextButton", f); sw.Size = UDim2.new(0, 40, 0, 20); sw.Position = UDim2.new(1, -52, 0.5, -10)
        sw.BackgroundColor3 = init and T.Accent or T.Hover; sw.BorderSizePixel = 0; sw.Text = ""; Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
        local dot = Instance.new("Frame", sw); dot.Size = UDim2.new(0, 14, 0, 14); dot.Position = init and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        dot.BackgroundColor3 = Color3.new(1, 1, 1); dot.BorderSizePixel = 0; Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
        local state = init
        local function set(s)
            state = s
            TweenService:Create(sw, TweenInfo.new(0.15), { BackgroundColor3 = s and T.Accent or T.Hover }):Play()
            TweenService:Create(dot, TweenInfo.new(0.15), { Position = s and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7) }):Play()
        end
        sw.MouseButton1Click:Connect(function() set(not state); cb(state) end)
        
        if not _G.LuxeriaToggles then _G.LuxeriaToggles = {} end
        _G.LuxeriaToggles[text] = set
        return set
    end

    local aimTab = makeTab("Aimbot", 1)
    local espTab = makeTab("ESP", 2)
    local moveTab = makeTab("Movement", 3)
    local tpTab = makeTab("Teleport", 4)
    local cmdTab = makeTab("Commands", 5)

    -- AIMBOT
    header(aimTab, "Silent Aim", 1)
    toggle(aimTab, "Enable Silent Aim", false, function(v) State.silentAim = v end, 2)
    toggle(aimTab, "No Spread", false, function(v) State.noSpread = v end, 3)

    -- ESP
    header(espTab, "ESP Options", 1)
    toggle(espTab, "Enable ESP", false, function(v) State.espEnabled = v end, 2)
    toggle(espTab, "Show Chams (Glow)", true, function(v) State.espChams = v end, 3)

    -- MOVEMENT
    header(moveTab, "Movement (Keybinds: N, F, P)", 1)
    toggle(moveTab, "Noclip", false, function(v) ToggleNoclip(v) end, 2)
    toggle(moveTab, "Fly", false, function(v) ToggleFly(v) end, 3)
    toggle(moveTab, "Infinite Jump", false, function(v) State.infiniteJump = v end, 4)
    toggle(moveTab, "Pressure Jump", false, function(v) TogglePressureJump(v) end, 5)

    -- COMMANDS TAB UI
    header(cmdTab, "Command List", 1)
    local commandList = {
        {"help", "Lists all commands"},
        {"goto [player]", "Teleports to a player"},
        {"fly", "Enable flight"},
        {"unfly", "Disable flight"},
        {"clip", "Enable noclip (go through walls)"},
        {"unnoclip", "Disable noclip"},
        {"god", "Max out your health"},
        {"esp", "Enable ESP"},
        {"unesp", "Disable ESP"},
        {"fullbright", "Enable fullbright"},
        {"invisible", "Make your character invisible"},
        {"view [player]", "Spectate a player"},
        {"serverhop", "Teleports to a different server"},
        {"rejoin", "Rejoins the current server"}
    }
    for i, c in ipairs(commandList) do
        local f = Instance.new("Frame", cmdTab); f.Size = UDim2.new(1, 0, 0, 26); f.BackgroundColor3 = T.Surface; f.BorderSizePixel = 0; f.LayoutOrder = i + 1
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 4)
        local cmdLbl = Instance.new("TextLabel", f); cmdLbl.Size = UDim2.new(0.4, 0, 1, 0); cmdLbl.Position = UDim2.new(0, 8, 0, 0)
        cmdLbl.BackgroundTransparency = 1; cmdLbl.Text = ";" .. c[1]; cmdLbl.Font = Enum.Font.Code; cmdLbl.TextSize = 11; cmdLbl.TextColor3 = T.Accent; cmdLbl.TextXAlignment = Enum.TextXAlignment.Left
        local descLbl = Instance.new("TextLabel", f); descLbl.Size = UDim2.new(0.6, -8, 1, 0); descLbl.Position = UDim2.new(0.4, 0, 0, 0)
        descLbl.BackgroundTransparency = 1; descLbl.Text = c[2]; descLbl.Font = Enum.Font.GothamMedium; descLbl.TextSize = 11; descLbl.TextColor3 = T.TextDim; descLbl.TextXAlignment = Enum.TextXAlignment.Left
    end

    -- Activate first tab
    tabs["Aimbot"].btn.BackgroundColor3 = T.Accent
    tabs["Aimbot"].btn.TextColor3 = Color3.new(1, 1, 1)
    tabs["Aimbot"].scroll.Visible = true

    -- ═══════════ KEYBINDS ═══════════
    C(UIS.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == Enum.KeyCode.N then ToggleNoclip() end
        if input.KeyCode == Enum.KeyCode.F then ToggleFly() end
        if input.KeyCode == Enum.KeyCode.RightShift then gui.Enabled = not gui.Enabled end
    end))

    -- ═══════════ COMMAND PARSER ═══════════
    local cmds = {}
    local function add(name, aliases, func)
        cmds[name:lower()] = func
        for _, a in ipairs(aliases or {}) do cmds[a:lower()] = func end
    end

    add("help", {}, function() notify("Commands", "Check the Commands tab!") end)
    add("clip", {"noclip"}, function() ToggleNoclip(true) end)
    add("unnoclip", {}, function() ToggleNoclip(false) end)
    add("fly", {}, function() ToggleFly(true) end)
    add("unfly", {}, function() ToggleFly(false) end)
    add("esp", {}, function() State.espEnabled = true; if _G.LuxeriaToggles["Enable ESP"] then _G.LuxeriaToggles["Enable ESP"](true) end end)
    add("unesp", {}, function() State.espEnabled = false; if _G.LuxeriaToggles["Enable ESP"] then _G.LuxeriaToggles["Enable ESP"](false) end end)
    add("god", {}, function() local h = myHum(); if h then h.MaxHealth = math.huge; h.Health = math.huge end; notify("God", "On") end)
    add("goto", {"to"}, function(args)
        local p = args[1] and Players:FindFirstChild(args[1])
        if p and p.Character then local r, tr = myHRP(), hrp(p.Character); if r and tr then r.CFrame = tr.CFrame + Vector3.new(3, 1, 0) end end
    end)
    add("invisible", {"invis"}, function() local ch = myChar(); if ch then for _, p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then p.Transparency = 1 end end end end)
    add("fullbright", {"fb"}, function() Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.FogEnd = 100000; notify("Fullbright", "On") end)
    
    add("serverhop", {}, function()
        local http = game:GetService("HttpService")
        local url = string.format("https://games.roblox.com/v1/places/%d/servers/Public?sortOrder=Desc&limit=100", game.PlaceId)
        local success, result = pcall(function() return http:JSONDecode(game:HttpGet(url)) end)
        if success and result and result.data then
            for _, server in ipairs(result.data) do
                if server.playing < server.maxPlayers and server.id ~= game.JobId then
                    game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                    return
                end
            end
        end
        notify("Server Hop", "No servers found.")
    end)
    add("rejoin", {}, function() game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer) end)

    local history, histIdx = {}, 0
    cmdInput.FocusLost:Connect(function(enter)
        if enter and cmdInput.Text ~= "" then
            local input = cmdInput.Text
            if input:sub(1,1) == ";" then input = input:sub(2) end
            table.insert(history, 1, input); if #history > 50 then table.remove(history) end; histIdx = 0
            
            local parts = {}; for w in input:gmatch("%S+") do table.insert(parts, w) end
            local name = parts[1] and parts[1]:lower()
            table.remove(parts, 1)
            
            if cmds[name] then
                local ok, err = pcall(cmds[name], parts)
                if not ok then notify("Error", tostring(err)) end
            else
                notify("Unknown", name)
            end
            cmdInput.Text = ""
        end
    end)

    -- Entrance animation
    main.Size = UDim2.new(0, 0, 0, 0); main.Position = UDim2.new(0.5, 0, 0.5, 0)
    TweenService:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 620, 0, 480), Position = UDim2.new(0.5, -310, 0.5, -240),
    }):Play()

    notify("Luxeria v8.0", "Loaded · RightShift to toggle")
    print("[Luxeria v8.0] Loaded.")
end
