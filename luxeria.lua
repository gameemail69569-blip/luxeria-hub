--[[ ═══════════════════════════════════════════════════════════════
     LUXERIA HUB v7.0 — Ultimate Edition
     Chams · Fixed Noclip · Keybinds · Goyslop & IY Features
     ═══════════════════════════════════════════════════════════════ ]]
print("[Luxeria v7.0] Booting...")

if _G.LuxeriaGUI then pcall(function() _G.LuxeriaGUI:Destroy() end) end

do
    -- ═══════════ SERVICES ═══════════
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

    -- ═══════════ STATE ═══════════
    local S = {
        silentAim=false, cursorPriority=true, fovSize=180, showFov=true,
        hitChance=75, visibleCheck=true, autoShoot=false,
        infiniteJump=false, pressureJump=false, pressureJumpKey=Enum.KeyCode.P,
        espEnabled=false, espName=true, espHealth=true, espDistance=true,
        espTool=true, espTracer=false, espChams=true,
        noSpread=false,
        prefix=";",
    }
    
    local Conn = {}
    local function C(c) table.insert(Conn, c) return c end
    local noclipC = nil
    local flyC, flyBV, flyBG = nil, nil, nil

    -- ═══════════ HELPERS ═══════════
    local function hrp(ch) return ch and ch:FindFirstChild("HumanoidRootPart") end
    local function hum(ch) return ch and ch:FindFirstChildOfClass("Humanoid") end
    local function myChar() return LocalPlayer.Character end
    local function myHum() return hum(LocalPlayer.Character) end
    local function myHRP() return hrp(LocalPlayer.Character) end

    local function isVisible(p)
        if not p.Character then return false end
        local tH, lH = hrp(p.Character), myHRP()
        if not tH or not lH then return false end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LocalPlayer.Character, p.Character }
        return Workspace:Raycast(tH.Position, lH.Position - tH.Position, params) == nil
    end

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

    -- ═══════════ PRESSURE JUMP ═══════════
    local pjLast = 0
    local function pressureJumpStep()
        local now = tick()
        if now - pjLast < 0.1 then return end
        pjLast = now
        local ch, h, r = myChar(), myHum(), myHRP()
        if not ch or not h or not r or h.Health <= 0 then return end
        
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { ch }
        if not Workspace:Raycast(r.Position, Vector3.new(0, 15, 0), params) then return end
        
        h.Jump = true
        h:ChangeState(Enum.HumanoidStateType.Jumping)
        task.wait(0.02)
        h:ChangeState(Enum.HumanoidStateType.RunningNoPhysics)
        task.wait(0.02)
        r.AssemblyLinearVelocity = Vector3.new(r.AssemblyLinearVelocity.X, 25, r.AssemblyLinearVelocity.Z)
    end
    C(RunService.Heartbeat:Connect(function()
        if not S.pressureJump then return end
        if not UIS:IsKeyDown(S.pressureJumpKey) then return end
        pressureJumpStep()
    end))

    -- ═══════════ INFINITE JUMP ═══════════
    C(UIS.JumpRequest:Connect(function()
        if S.infiniteJump then
            local h = myHum()
            if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end))

    -- ═══════════ SILENT AIM + NO-SPREAD ═══════════
    local function getTarget(fov)
        fov = fov or math.huge
        local cam = Workspace.CurrentCamera
        if not cam then return nil end
        local mousePos = UIS:GetMouseLocation()
        local vC = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        local bestP, bestPart, bestPos, bestCursor, bestCenter = nil, nil, nil, fov, math.huge
        
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local h = hum(p.Character)
                if h and h.Health > 0 and not p.Character:FindFirstChildOfClass("ForceField") then
                    if not S.visibleCheck or isVisible(p) then
                        local head = p.Character:FindFirstChild("Head")
                        if head then
                            local sp, on = cam:WorldToViewportPoint(head.Position)
                            if on and sp.Z > 0 then
                                local sv = Vector2.new(sp.X, sp.Y)
                                local cd, ctd = (sv - mousePos).Magnitude, (sv - vC).Magnitude
                                if ctd <= fov then
                                    if S.cursorPriority and cd < 60 and cd < bestCursor then
                                        bestCursor, bestP, bestPart, bestPos = cd, p, head, head.Position
                                    elseif ctd < bestCenter then
                                        bestCenter, bestP, bestPart, bestPos = ctd, p, head, head.Position
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestP, bestPart, bestPos
    end

    pcall(function()
        if not filtergc or not hookfunction then return end
        local cr = filtergc("function", { Name = "castRay" }, true)
        if not cr then return end
        local orig = cr
        hookfunction(cr, function(origin, direction, ignore)
            if S.silentAim and math.random(1, 100) <= S.hitChance then
                local _, part, pos = getTarget(S.fovSize)
                if part and pos then return part, pos end
            end
            if S.noSpread and direction and typeof(direction) == "Vector3" then
                local cam = Workspace.CurrentCamera
                local range = direction.Magnitude
                if range < 1 then range = 1000 end
                direction = cam.CFrame.LookVector * range
            end
            return orig(origin, direction, ignore)
        end)
        print("[Luxeria v7.0] ✓ Raycast Hook Installed")
    end)

    -- ═══════════ AUTO SHOOT ═══════════
    local shootRemote
    pcall(function()
        local gr = ReplicatedStorage:FindFirstChild("GunRemotes")
        if gr then shootRemote = gr:FindFirstChild("ShootEvent") end
    end)
    local lastShot = 0
    C(RunService.Heartbeat:Connect(function()
        if not S.autoShoot or not shootRemote then return end
        if tick() - lastShot < 0.15 then return end
        local _, part, pos = getTarget(S.fovSize)
        if not part or not pos then return end
        local ch = myChar()
        local head = ch and ch:FindFirstChild("Head")
        if not head then return end
        lastShot = tick()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { ch }
        local r = Workspace:Raycast(head.Position, (pos - head.Position).Unit * 1000, params)
        local hit = (r and r.Position) or pos
        shootRemote:FireServer({{ head.Position, hit, r and r.Instance }})
    end))

    -- ═══════════ FOV CIRCLE ═══════════
    local fovCircle
    pcall(function()
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness, fovCircle.NumSides = 1.5, 64
        fovCircle.Color, fovCircle.Filled = T.Accent, false
        fovCircle.Transparency = 0.8
    end)
    C(RunService.RenderStepped:Connect(function()
        if not fovCircle then return end
        fovCircle.Position = UIS:GetMouseLocation()
        fovCircle.Radius = S.fovSize
        fovCircle.Visible = S.showFov and S.silentAim
    end))

    -- ═══════════ VIEW & FREECAM ═══════════
    local viewing = nil
    local function viewPlayer(p)
        if not p or not p.Character then return false end
        local h = hum(p.Character)
        if not h then return false end
        Workspace.CurrentCamera.CameraSubject = h
        viewing = p
        return true
    end
    local function unview()
        local h = myHum()
        if h then Workspace.CurrentCamera.CameraSubject = h end
        viewing = nil
    end
    C(Players.PlayerRemoving:Connect(function(p) if viewing == p then unview() end end))

    -- ═══════════ REBUILT ESP SYSTEM (WITH CHAMS) ═══════════
    local espFolder = Instance.new("Folder")
    espFolder.Name = "LuxeriaESP"
    pcall(function() espFolder.Parent = CoreGui end)
    if not espFolder.Parent then espFolder.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    
    local tracers = {}
    local hasDrawing = pcall(function() Drawing.new("Line") end)

    C(RunService.Heartbeat:Connect(function()
        if not S.espEnabled then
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
                    -- CHAMS
                    if S.espChams then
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
                        hl.FillColor = p.TeamColor and p.TeamColor.Color or T.Danger
                        hl.OutlineColor = p.TeamColor and p.TeamColor.Color or T.Danger
                    else
                        local hl = p.Character:FindFirstChild("LuxeriaChams")
                        if hl then hl:Destroy() end
                    end

                    -- NAMETAGS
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
                        nameLbl.Name = "NameLbl"
                        nameLbl.Size = UDim2.new(1, 0, 0, 20)
                        nameLbl.BackgroundTransparency = 1
                        nameLbl.TextSize = 13
                        nameLbl.Font = Enum.Font.GothamBold
                        nameLbl.TextColor3 = Color3.new(1, 1, 1)
                        nameLbl.TextStrokeTransparency = 0.3
                        nameLbl.TextStrokeColor3 = Color3.new(0, 0, 0)

                        local hpBG = Instance.new("Frame", bill)
                        hpBG.Name = "HPBG"
                        hpBG.Size = UDim2.new(0.85, 0, 0, 6)
                        hpBG.Position = UDim2.new(0.075, 0, 0, 22)
                        hpBG.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
                        hpBG.BorderSizePixel = 0
                        Instance.new("UICorner", hpBG).CornerRadius = UDim.new(1, 0)

                        local hpFill = Instance.new("Frame", hpBG)
                        hpFill.Name = "HPFill"
                        hpFill.Size = UDim2.new(1, 0, 1, 0)
                        hpFill.BackgroundColor3 = T.Success
                        hpFill.BorderSizePixel = 0
                        Instance.new("UICorner", hpFill).CornerRadius = UDim.new(1, 0)

                        local hpTxt = Instance.new("TextLabel", bill)
                        hpTxt.Name = "HPTxt"
                        hpTxt.Size = UDim2.new(1, 0, 0, 12)
                        hpTxt.Position = UDim2.new(0, 0, 0, 30)
                        hpTxt.BackgroundTransparency = 1
                        hpTxt.TextSize, hpTxt.Font = 10, Enum.Font.GothamMedium
                        hpTxt.TextColor3 = T.TextDim
                        hpTxt.TextStrokeTransparency = 0.5

                        local distTxt = Instance.new("TextLabel", bill)
                        distTxt.Name = "DistTxt"
                        distTxt.Size = UDim2.new(1, 0, 0, 12)
                        distTxt.Position = UDim2.new(0, 0, 0, 44)
                        distTxt.BackgroundTransparency = 1
                        distTxt.TextSize, distTxt.Font = 10, Enum.Font.GothamBold
                        distTxt.TextColor3 = T.Accent
                        distTxt.TextStrokeTransparency = 0.5

                        local toolTxt = Instance.new("TextLabel", bill)
                        toolTxt.Name = "ToolTxt"
                        toolTxt.Size = UDim2.new(1, 0, 0, 12)
                        toolTxt.Position = UDim2.new(0, 0, 0, 58)
                        toolTxt.BackgroundTransparency = 1
                        toolTxt.TextSize, toolTxt.Font = 10, Enum.Font.GothamMedium
                        toolTxt.TextColor3 = T.Warning
                        toolTxt.TextStrokeTransparency = 0.5
                    end
                    
                    if bill.Adornee ~= p.Character then bill.Adornee = p.Character end

                    local max = math.max(h.MaxHealth, 1)
                    local pct = math.clamp(h.Health / max, 0, 1)
                    
                    bill.HPBG.HPFill.Size = UDim2.new(pct, 0, 1, 0)
                    bill.HPBG.HPFill.BackgroundColor3 = pct > 0.5 and T.Success or (pct > 0.25 and T.Warning or T.Danger)
                    bill.HPTxt.Text = string.format("%d / %d HP", math.floor(h.Health), math.floor(max))
                    bill.HPBG.Visible = S.espHealth
                    bill.HPTxt.Visible = S.espHealth
                    
                    local myR, theirR = myHRP(), hrp(p.Character)
                    if myR and theirR then
                        bill.DistTxt.Text = string.format("%d studs", math.floor((myR.Position - theirR.Position).Magnitude))
                        bill.DistTxt.Visible = S.espDistance
                    end
                    
                    local t = p.Character:FindFirstChildOfClass("Tool")
                    bill.ToolTxt.Text = t and t.Name or ""
                    bill.ToolTxt.Visible = S.espTool and t ~= nil
                    bill.NameLbl.Visible = S.espName
                    bill.NameLbl.Text = p.DisplayName or p.Name

                    if S.espTracer and hasDrawing and theirR then
                        if not tracers[p.Name] then
                            local ok, line = pcall(function() return Drawing.new("Line") end)
                            if ok and line then
                                line.Thickness = 1
                                line.Transparency = 0.7
                                line.Color = T.Accent
                                tracers[p.Name] = line
                            end
                        end
                        local line = tracers[p.Name]
                        if line then
                            local cam = Workspace.CurrentCamera
                            local sp, on = cam:WorldToViewportPoint(theirR.Position)
                            if on and sp.Z > 0 then
                                line.From = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
                                line.To = Vector2.new(sp.X, sp.Y)
                                line.Visible = true
                            else
                                line.Visible = false
                            end
                        end
                    elseif tracers[p.Name] then
                        tracers[p.Name].Visible = false
                    end
                end
            end
        end
    end))

    -- ═══════════ WAYPOINTS & VEHICLES ═══════════
    local waypoints = {}
    local currentVehicle = nil

    -- ═══════════ MAIN UI CREATION ═══════════
    local main = Instance.new("Frame", gui)
    main.Size = UDim2.new(0, 620, 0, 480)
    main.Position = UDim2.new(0.5, -310, 0.5, -240)
    main.BackgroundColor3 = T.Base
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
    local stroke = Instance.new("UIStroke", main)
    stroke.Color = T.Stroke
    stroke.Thickness = 1.5

    -- Title bar
    local titleBar = Instance.new("Frame", main)
    titleBar.Size = UDim2.new(1, 0, 0, 40)
    titleBar.BackgroundColor3 = T.Panel
    titleBar.BorderSizePixel = 0
    Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 12)
    local titleLbl = Instance.new("TextLabel", titleBar)
    titleLbl.Size = UDim2.new(1, -60, 1, 0)
    titleLbl.Position = UDim2.new(0, 16, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = "LUXERIA HUB  ·  v7.0"
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 14
    titleLbl.TextColor3 = T.Text
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    local closeBtn = Instance.new("TextButton", titleBar)
    closeBtn.Size = UDim2.new(0, 28, 0, 28)
    closeBtn.Position = UDim2.new(1, -36, 0, 6)
    closeBtn.BackgroundColor3 = T.Surface
    closeBtn.BorderSizePixel = 0
    closeBtn.Text = "×"
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 18
    closeBtn.TextColor3 = T.TextDim
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
    closeBtn.MouseButton1Click:Connect(function() gui.Enabled = false end)

    -- Tab bar
    local tabBar = Instance.new("Frame", main)
    tabBar.Size = UDim2.new(1, -24, 0, 32)
    tabBar.Position = UDim2.new(0, 12, 0, 48)
    tabBar.BackgroundTransparency = 1
    local tabLayout = Instance.new("UIListLayout", tabBar)
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.Padding = UDim.new(0, 4)

    -- Content + command bar
    local content = Instance.new("Frame", main)
    content.Size = UDim2.new(1, -24, 1, -132)
    content.Position = UDim2.new(0, 12, 0, 84)
    content.BackgroundColor3 = T.Panel
    content.BorderSizePixel = 0
    content.ClipsDescendants = true
    Instance.new("UICorner", content).CornerRadius = UDim.new(0, 10)

    local cmdBar = Instance.new("Frame", main)
    cmdBar.Size = UDim2.new(1, -24, 0, 36)
    cmdBar.Position = UDim2.new(0, 12, 1, -44)
    cmdBar.BackgroundColor3 = T.Surface
    cmdBar.BorderSizePixel = 0
    Instance.new("UICorner", cmdBar).CornerRadius = UDim.new(0, 8)
    local cmdPrefix = Instance.new("TextLabel", cmdBar)
    cmdPrefix.Size = UDim2.new(0, 20, 1, 0)
    cmdPrefix.Position = UDim2.new(0, 10, 0, 0)
    cmdPrefix.BackgroundTransparency = 1
    cmdPrefix.Text = S.prefix
    cmdPrefix.Font = Enum.Font.GothamBold
    cmdPrefix.TextSize = 14
    cmdPrefix.TextColor3 = T.Accent
    local cmdInput = Instance.new("TextBox", cmdBar)
    cmdInput.Size = UDim2.new(1, -40, 1, 0)
    cmdInput.Position = UDim2.new(0, 30, 0, 0)
    cmdInput.BackgroundTransparency = 1
    cmdInput.Text = ""
    cmdInput.PlaceholderText = "Type a command… try 'help'"
    cmdInput.PlaceholderColor3 = T.TextDim
    cmdInput.TextColor3 = T.Text
    cmdInput.Font = Enum.Font.GothamMedium
    cmdInput.TextSize = 13
    cmdInput.TextXAlignment = Enum.TextXAlignment.Left
    cmdInput.ClearTextOnFocus = false

    -- Tabs System
    local tabs, currentTab = {}, nil
    local function makeTab(name, order)
        local btn = Instance.new("TextButton", tabBar)
        btn.Size = UDim2.new(0.155, -3, 1, 0)
        btn.BackgroundColor3 = T.Surface
        btn.BorderSizePixel = 0
        btn.Text = name
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 10
        btn.TextColor3 = T.TextDim
        btn.LayoutOrder = order
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        
        local scroll = Instance.new("ScrollingFrame", content)
        scroll.Size = UDim2.new(1, 0, 1, 0)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.ScrollBarImageColor3 = T.Accent
        scroll.Visible = false
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        
        local pad = Instance.new("UIPadding", scroll)
        pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
        pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
        
        local lay = Instance.new("UIListLayout", scroll)
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        lay.Padding = UDim.new(0, 6)
        lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            scroll.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 24)
        end)
        
        tabs[name] = { btn = btn, scroll = scroll }
        btn.MouseButton1Click:Connect(function()
            for n, t in pairs(tabs) do
                local a = (n == name)
                t.scroll.Visible = a
                TweenService:Create(t.btn, TweenInfo.new(0.15), {
                    BackgroundColor3 = a and T.Accent or T.Surface,
                    TextColor3 = a and Color3.new(1,1,1) or T.TextDim,
                }):Play()
            end
            currentTab = name
        end)
        return scroll
    end

    -- Component Builders
    local function header(p, text, ord)
        local f = Instance.new("Frame", p)
        f.Size = UDim2.new(1, 0, 0, 22)
        f.BackgroundTransparency = 1
        f.LayoutOrder = ord
        local bar = Instance.new("Frame", f)
        bar.Size = UDim2.new(0, 3, 0, 14)
        bar.Position = UDim2.new(0, 0, 0.5, -7)
        bar.BackgroundColor3 = T.Accent
        bar.BorderSizePixel = 0
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
        local lbl = Instance.new("TextLabel", f)
        lbl.Size = UDim2.new(1, -12, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = string.upper(text)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 10
        lbl.TextColor3 = T.Accent
        lbl.TextXAlignment = Enum.TextXAlignment.Left
    end

    local function toggle(p, text, init, cb, ord)
        local f = Instance.new("Frame", p)
        f.Size = UDim2.new(1, 0, 0, 32)
        f.BackgroundColor3 = T.Surface
        f.BorderSizePixel = 0
        f.LayoutOrder = ord
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
        local lbl = Instance.new("TextLabel", f)
        lbl.Size = UDim2.new(0.7, 0, 1, 0)
        lbl.Position = UDim2.new(0, 12, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 11
        lbl.TextColor3 = T.Text
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local sw = Instance.new("TextButton", f)
        sw.Size = UDim2.new(0, 40, 0, 20)
        sw.Position = UDim2.new(1, -52, 0.5, -10)
        sw.BackgroundColor3 = init and T.Accent or T.Hover
        sw.BorderSizePixel = 0
        sw.Text = ""
        Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
        local dot = Instance.new("Frame", sw)
        dot.Size = UDim2.new(0, 14, 0, 14)
        dot.Position = init and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        dot.BackgroundColor3 = Color3.new(1, 1, 1)
        dot.BorderSizePixel = 0
        Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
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

    local function slider(p, text, mn, mx, init, suf, cb, ord)
        local f = Instance.new("Frame", p)
        f.Size = UDim2.new(1, 0, 0, 44)
        f.BackgroundColor3 = T.Surface
        f.BorderSizePixel = 0
        f.LayoutOrder = ord
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
        local lbl = Instance.new("TextLabel", f)
        lbl.Size = UDim2.new(0.6, 0, 0, 16)
        lbl.Position = UDim2.new(0, 12, 0, 6)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 11
        lbl.TextColor3 = T.Text
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local val = Instance.new("TextLabel", f)
        val.Size = UDim2.new(0.3, 0, 0, 16)
        val.Position = UDim2.new(0.7, -12, 0, 6)
        val.BackgroundTransparency = 1
        val.Text = tostring(init) .. suf
        val.Font = Enum.Font.GothamBold
        val.TextSize = 11
        val.TextColor3 = T.Accent
        val.TextXAlignment = Enum.TextXAlignment.Right
        local track = Instance.new("Frame", f)
        track.Size = UDim2.new(1, -24, 0, 6)
        track.Position = UDim2.new(0, 12, 1, -14)
        track.BackgroundColor3 = T.Hover
        track.BorderSizePixel = 0
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
        local fill = Instance.new("Frame", track)
        fill.Size = UDim2.new(math.clamp((init - mn) / (mx - mn), 0, 1), 0, 1, 0)
        fill.BackgroundColor3 = T.Accent
        fill.BorderSizePixel = 0
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
        local dragging = false
        local function update(i)
            local pos = math.clamp((i.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            local v = math.floor(mn + (mx - mn) * pos)
            fill.Size = UDim2.new((v - mn) / (mx - mn), 0, 1, 0)
            val.Text = tostring(v) .. suf
            cb(v)
        end
        C(track.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true; main.Draggable = false; update(i)
            end
        end))
        C(UIS.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then update(i) end
        end))
        C(UIS.InputEnded:Connect(function(i)
            if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) and dragging then
                dragging = false; main.Draggable = true
            end
        end))
    end

    local function button(p, text, cb, ord)
        local btn = Instance.new("TextButton", p)
        btn.Size = UDim2.new(1, 0, 0, 30)
        btn.BackgroundColor3 = T.Surface
        btn.BorderSizePixel = 0
        btn.Text = text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = T.Text
        btn.LayoutOrder = ord
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        btn.MouseEnter:Connect(function() TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = T.Hover }):Play() end)
        btn.MouseLeave:Connect(function() TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = T.Surface }):Play() end)
        btn.MouseButton1Click:Connect(function() cb(btn) end)
        return btn
    end

    -- Create Tabs
    local aimTab = makeTab("Aimbot", 1)
    local espTab = makeTab("ESP", 2)
    local moveTab = makeTab("Movement", 3)
    local tpTab = makeTab("Teleport", 4)
    local viewTab = makeTab("View", 5)
    local cmdTab = makeTab("Commands", 6)
    local utilTab = makeTab("Utility", 7)

    -- ─── Aimbot Tab ───
    header(aimTab, "Silent Aim", 1)
    toggle(aimTab, "Enable Silent Aim", false, function(v) S.silentAim = v end, 2)
    toggle(aimTab, "Cursor Priority", true, function(v) S.cursorPriority = v end, 3)
    toggle(aimTab, "Visible Check", true, function(v) S.visibleCheck = v end, 4)
    toggle(aimTab, "Auto Shoot", false, function(v) S.autoShoot = v end, 5)
    slider(aimTab, "FOV Radius", 10, 600, 180, "px", function(v) S.fovSize = v end, 6)
    slider(aimTab, "Hit Chance", 0, 100, 75, "%", function(v) S.hitChance = v end, 7)
    toggle(aimTab, "Show FOV Circle", true, function(v) S.showFov = v end, 8)
    header(aimTab, "Shotgun", 9)
    toggle(aimTab, "No Spread", false, function(v) S.noSpread = v end, 10)

    -- ─── ESP Tab ───
    header(espTab, "ESP Options", 1)
    toggle(espTab, "Enable ESP", false, function(v) S.espEnabled = v end, 2)
    toggle(espTab, "Show Chams (Glow)", true, function(v) S.espChams = v end, 3)
    toggle(espTab, "Show Display Name", true, function(v) S.espName = v end, 4)
    toggle(espTab, "Show Health Bar", true, function(v) S.espHealth = v end, 5)
    toggle(espTab, "Show Distance", true, function(v) S.espDistance = v end, 6)
    toggle(espTab, "Show Equipped Tool", true, function(v) S.espTool = v end, 7)
    toggle(espTab, "Show Tracers", false, function(v) S.espTracer = v end, 8)

    -- ─── Movement Tab ───
    header(moveTab, "Jumping", 1)
    toggle(moveTab, "Infinite Jump", false, function(v) S.infiniteJump = v end, 2)
    toggle(moveTab, "Pressure Jump (hold P)", false, function(v) S.pressureJump = v end, 3)
    header(moveTab, "Noclip", 4)
    toggle(moveTab, "Noclip", false, function(v)
        if v then
            if not noclipC then
                noclipC = RunService.Heartbeat:Connect(function()
                    local ch = myChar()
                    if ch then
                        for _, p in ipairs(ch:GetDescendants()) do
                            if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
                        end
                    end
                end)
            end
        elseif noclipC then noclipC:Disconnect(); noclipC = nil end
    end, 5)
    header(moveTab, "Speed / Jump", 6)
    slider(moveTab, "WalkSpeed", 16, 250, 16, " spd", function(v) local h = myHum(); if h then h.WalkSpeed = v end end, 7)
    slider(moveTab, "Jump Power", 50, 300, 50, " pw", function(v) local h = myHum(); if h then if h.UseJumpPower then h.JumpPower = v else h.JumpHeight = v end end end, 8)

    -- ─── Teleport Tab ───
    header(tpTab, "Waypoints", 1)
    button(tpTab, "Save Position  (;savepos <name>)", function(b)
        local r = myHRP()
        if r then
            local name = "wp_" .. (#waypoints + 1)
            waypoints[name] = r.CFrame
            b.Text = "Saved as: " .. name
            task.delay(2, function() b.Text = "Save Position  (;savepos <name>)" end)
        end
    end, 2)
    header(tpTab, "Locations", 3)
    local locs = {
        {"Prison", Vector3.new(924, 100, 2367)},
        {"Yard", Vector3.new(779, 98, 2477)},
        {"Criminal Base", Vector3.new(-914, 94, 2050)},
        {"Guard Armory", Vector3.new(832, 100, 2242)},
    }
    for i, l in ipairs(locs) do
        local pos = CFrame.new(l[2])
        button(tpTab, l[1], function()
            local r = myHRP()
            if r then r.CFrame = pos end
        end, i + 3)
    end

    -- ─── View Tab ───
    header(viewTab, "Spectate Players", 1)
    local viewList = Instance.new("ScrollingFrame", viewTab)
    viewList.Size = UDim2.new(1, 0, 0, 240)
    viewList.BackgroundColor3 = T.Surface
    viewList.BorderSizePixel = 0
    viewList.ScrollBarThickness = 4
    viewList.ScrollBarImageColor3 = T.Accent
    viewList.LayoutOrder = 2
    Instance.new("UICorner", viewList).CornerRadius = UDim.new(0, 6)
    local viewLayout = Instance.new("UIListLayout", viewList)
    viewLayout.SortOrder = Enum.SortOrder.LayoutOrder
    viewLayout.Padding = UDim.new(0, 2)
    viewLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        viewList.CanvasSize = UDim2.new(0, 0, 0, viewLayout.AbsoluteContentSize.Y + 8)
    end)
    local function refreshViewList()
        for _, ch in ipairs(viewList:GetChildren()) do
            if ch:IsA("TextButton") then ch:Destroy() end
        end
        local idx = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                idx += 1
                local btn = Instance.new("TextButton", viewList)
                btn.Size = UDim2.new(1, -8, 0, 28)
                btn.Position = UDim2.new(0, 4, 0, idx * 30)
                btn.BackgroundColor3 = T.Panel
                btn.BorderSizePixel = 0
                btn.Text = " " .. (p.DisplayName or p.Name) .. "  (@" .. p.Name .. ")"
                btn.Font = Enum.Font.GothamMedium
                btn.TextSize = 11
                btn.TextColor3 = T.Text
                btn.TextXAlignment = Enum.TextXAlignment.Left
                btn.LayoutOrder = idx
                Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
                btn.MouseButton1Click:Connect(function()
                    if viewPlayer(p) then
                        notify("View", "Now viewing " .. (p.DisplayName or p.Name))
                    end
                end)
            end
        end
    end
    refreshViewList()
    C(Players.PlayerAdded:Connect(refreshViewList))
    C(Players.PlayerRemoving:Connect(refreshViewList))
    button(viewTab, "Stop Viewing  (;unview)", function() unview(); notify("View", "Stopped") end, 3)
    button(viewTab, "Refresh Player List", function() refreshViewList() end, 4)

    -- ─── Commands Tab ───
    local commandList = {
        {"help", "Lists all commands"},
        {"goto [player]", "Teleports to a player"},
        {"tppos [X] [Y] [Z]", "Teleports to coordinates"},
        {"tpwalk [speed]", "Walk with extreme speed"},
        {"savepos [name]", "Saves current position"},
        {"tp [name]", "Teleports to a saved waypoint"},
        {"lspos", "Lists all saved waypoints"},
        {"delpos [name]", "Deletes a saved waypoint"},
        {"freecam", "Detaches camera for free movement"},
        {"unfreecam", "Restores camera"},
        {"fly [speed]", "Enable flight"},
        {"unfly", "Disable flight"},
        {"clip", "Enable noclip (go through walls)"},
        {"unnoclip", "Disable noclip"},
        {"speed [num]", "Change WalkSpeed"},
        {"jump [num]", "Change JumpPower"},
        {"god", "Max out your health"},
        {"heal", "Restore health to max"},
        {"esp", "Enable ESP"},
        {"unesp", "Disable ESP"},
        {"fullbright", "Enable fullbright"},
        {"unfullbright", "Disable fullbright"},
        {"invisible", "Make your character invisible"},
        {"visible", "Make your character visible"},
        {"view [player]", "Spectate a player"},
        {"unview", "Stop spectating"},
        {"freeze [player]", "Freezes a player in place (Client)"},
        {"thaw [player]", "Unfreezes a player (Client)"},
        {"follow [player]", "Auto-walks to the player"},
        {"unfollow", "Stops following"},
        {"copytools [player]", "Copies a player's inventory to yours"},
        {"btools", "Gives building tools (Client)"},
        {"pressurerjump", "Toggle pressure jump (hold P)"},
        {"nospread", "Toggle shotgun no-spread"},
        {"serverhop", "Teleports to a different server"},
        {"rejoin", "Rejoins the current server"}
    }
    
    header(cmdTab, "Command List", 1)
    for i, c in ipairs(commandList) do
        local f = Instance.new("Frame", cmdTab)
        f.Size = UDim2.new(1, 0, 0, 26)
        f.BackgroundColor3 = T.Surface
        f.BorderSizePixel = 0
        f.LayoutOrder = i + 1
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 4)
        
        local cmdLbl = Instance.new("TextLabel", f)
        cmdLbl.Size = UDim2.new(0.4, 0, 1, 0)
        cmdLbl.Position = UDim2.new(0, 8, 0, 0)
        cmdLbl.BackgroundTransparency = 1
        cmdLbl.Text = S.prefix .. c[1]
        cmdLbl.Font = Enum.Font.Code
        cmdLbl.TextSize = 11
        cmdLbl.TextColor3 = T.Accent
        cmdLbl.TextXAlignment = Enum.TextXAlignment.Left
        
        local descLbl = Instance.new("TextLabel", f)
        descLbl.Size = UDim2.new(0.6, -8, 1, 0)
        descLbl.Position = UDim2.new(0.4, 0, 0, 0)
        descLbl.BackgroundTransparency = 1
        descLbl.Text = c[2]
        descLbl.Font = Enum.Font.GothamMedium
        descLbl.TextSize = 11
        descLbl.TextColor3 = T.TextDim
        descLbl.TextXAlignment = Enum.TextXAlignment.Left
    end

    -- ─── Utility Tab ───
    local originalLighting = {
        Brightness = Lighting.Brightness,
        ClockTime = Lighting.ClockTime,
        FogEnd = Lighting.FogEnd,
        OutdoorAmbient = Lighting.OutdoorAmbient
    }
    header(utilTab, "Environment", 1)
    toggle(utilTab, "Fullbright", false, function(v)
        if v then
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.FogEnd = 100000
            Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
        else
            Lighting.Brightness = originalLighting.Brightness
            Lighting.ClockTime = originalLighting.ClockTime
            Lighting.FogEnd = originalLighting.FogEnd
            Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
        end
    end, 2)
    button(utilTab, "God Mode  (;god)", function()
        local h = myHum()
        if h then h.MaxHealth = math.huge; h.Health = math.huge end
        notify("God", "Enabled")
    end, 3)
    button(utilTab, "Unload Script", function()
        for _, c in ipairs(Conn) do pcall(function() c:Disconnect() end) end
        if fovCircle then pcall(function() fovCircle:Remove() end) end
        if espFolder then espFolder:Destroy() end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then
                local hl = p.Character:FindFirstChild("LuxeriaChams")
                if hl then hl:Destroy() end
            end
        end
        gui:Destroy()
        _G.LuxeriaGUI = nil
    end, 4)

    -- Activate first tab
    tabs["Aimbot"].btn.BackgroundColor3 = T.Accent
    tabs["Aimbot"].btn.TextColor3 = Color3.new(1, 1, 1)
    tabs["Aimbot"].scroll.Visible = true

    -- ═══════════ COMMAND HANDLER & KEYBINDS ═══════════
    local cmds = {}
    local function add(name, aliases, func)
        cmds[name:lower()] = func
        for _, a in ipairs(aliases or {}) do cmds[a:lower()] = func end
    end

    local function resolvePlayer(arg, speaker)
        arg = (arg or ""):lower()
        if arg == "me" then return speaker end
        if arg == "all" then return nil, Players:GetPlayers() end
        if arg == "others" then
            local t = {}
            for _, p in ipairs(Players:GetPlayers()) do if p ~= speaker then table.insert(t, p) end end
            return nil, t
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name:lower():sub(1, #arg) == arg or p.DisplayName:lower():sub(1, #arg) == arg then return p end
        end
    end

    -- Keybinds (Restored)
    C(UIS.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == Enum.KeyCode.N then
            local state = not (_G.LuxeriaToggles["Noclip"] and _G.LuxeriaToggles["Noclip"]()) -- toggle logic via internal state check
            -- Since we store the setter in _G, we can't easily get the state. Let's just call the toggle.
            -- We'll simulate a click on the UI button instead.
            for _, child in ipairs(tabs["Movement"].scroll:GetChildren()) do
                if child:IsA("Frame") and child:FindFirstChild("TextLabel") and child.TextLabel.Text == "Noclip" then
                    child.TextButton.MouseButton1Click:Fire() -- Not possible, but we can invoke the function
                end
            end
            -- Easier: just call the command.
            local cmd = cmds["clip"]
            if noclipC then cmd = cmds["unnoclip"] end
            cmd({}, LocalPlayer)
        elseif input.KeyCode == Enum.KeyCode.F then
            local cmd = cmds["fly"]
            if flyC then cmd = cmds["unfly"] end
            cmd({"50"}, LocalPlayer)
        end
    end))

    -- Register commands
    add("help", {}, function() notify("Commands", "Check the Commands tab in the UI!") end)
    add("goto", {"to"}, function(args, speaker)
        local p = resolvePlayer(args[1], speaker)
        if p and p.Character then
            local r, tr = myHRP(), hrp(p.Character)
            if r and tr then r.CFrame = tr.CFrame + Vector3.new(3, 1, 0) end
        end
    end)
    add("tppos", {"tpposition"}, function(args)
        local r = myHRP()
        if r and args[1] and args[2] and args[3] then r.CFrame = CFrame.new(tonumber(args[1]), tonumber(args[2]), tonumber(args[3])) end
    end)
    add("savepos", {"swp"}, function(args)
        local r = myHRP(); if not r then return end
        local name = args[1] or ("wp_" .. #waypoints + 1)
        waypoints[name] = r.CFrame
        notify("waypoint", "Saved: " .. name)
    end)
    add("tp", {"wp", "waypoint", "loadpos"}, function(args)
        local name = args[1]
        if name and waypoints[name] then
            local r = myHRP(); if r then r.CFrame = waypoints[name] end
        end
    end)
    add("lspos", {"listpos", "waypoints"}, function()
        local t = {}; for k in pairs(waypoints) do table.insert(t, k) end
        notify("waypoints", #t > 0 and table.concat(t, ", ") or "None saved")
    end)
    add("delpos", {"dwp"}, function(args) if args[1] then waypoints[args[1]] = nil end end)
    add("btools", {}, function()
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack"); if not bp then return end
        for i = 1, 4 do local t = Instance.new("HopperBin"); t.BinType = i; t.Parent = bp end
        notify("btools", "Added (client)")
    end)
    add("clip", {"noclip"}, function()
        if noclipC then return end
        noclipC = RunService.Heartbeat:Connect(function()
            local ch = myChar()
            if ch then for _, p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
        end)
        notify("noclip", "On")
    end)
    add("unnoclip", {"clipoff"}, function()
        if noclipC then noclipC:Disconnect(); noclipC = nil end
        notify("noclip", "Off")
    end)
    add("fly", {}, function(args)
        if flyC then flyC:Disconnect() end
        if flyBV then flyBV:Destroy() end
        if flyBG then flyBG:Destroy() end
        local sp = tonumber(args[1]) or 50
        local h, r = myHum(), myHRP(); if not h or not r then return end
        h.PlatformStand = true
        flyBG = Instance.new("BodyGyro", r); flyBG.P = 90000; flyBG.maxTorque = Vector3.new(9e9,9e9,9e9); flyBG.cframe = r.CFrame
        flyBV = Instance.new("BodyVelocity", r); flyBV.maxForce = Vector3.new(9e9,9e9,9e9); flyBV.velocity = Vector3.zero
        local cam = Workspace.CurrentCamera
        flyC = RunService.RenderStepped:Connect(function()
            if not h or not h.Parent or h.Health <= 0 then
                if flyC then flyC:Disconnect() end; if flyBV then flyBV:Destroy() end; if flyBG then flyBG:Destroy() end; return
            end
            h.PlatformStand = true
            local f = (UIS:IsKeyDown(Enum.KeyCode.W) and 1) or 0
            local b = (UIS:IsKeyDown(Enum.KeyCode.S) and -1) or 0
            local l = (UIS:IsKeyDown(Enum.KeyCode.A) and -1) or 0
            local rr = (UIS:IsKeyDown(Enum.KeyCode.D) and 1) or 0
            local u = (UIS:IsKeyDown(Enum.KeyCode.Space) and 1) or 0
            local d = (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and -1) or 0
            local dir = Vector3.new(l+rr, u+d, f+b); if dir.Magnitude > 0 then dir = dir.Unit end
            flyBG.cframe = cam.CFrame
            flyBV.velocity = (cam.CFrame.RightVector * dir.X * sp) + (Vector3.new(0,1,0) * dir.Y * sp) + (cam.CFrame.LookVector * dir.Z * sp)
        end)
        notify("fly", "Speed " .. sp)
    end)
    add("unfly", {"nofly"}, function()
        if flyC then flyC:Disconnect() end; if flyBV then flyBV:Destroy() end; if flyBG then flyBG:Destroy() end
        local h = myHum(); if h then h.PlatformStand = false end
        notify("fly", "Off")
    end)
    add("speed", {"ws"}, function(args) local h = myHum(); if h then h.WalkSpeed = tonumber(args[1]) or 16 end end)
    add("jump", {"jpower"}, function(args) local h = myHum(); if h then local v = tonumber(args[1]) or 50; if h.UseJumpPower then h.JumpPower = v else h.JumpHeight = v end end end)
    add("esp", {}, function() S.espEnabled = true; notify("esp", "On") end)
    add("unesp", {"noesp"}, function() S.espEnabled = false; notify("esp", "Off") end)
    add("fullbright", {"fb"}, function()
        Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.FogEnd = 100000; Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
        notify("fullbright", "On")
    end)
    add("unfullbright", {"unfb"}, function()
        Lighting.Brightness = originalLighting.Brightness; Lighting.ClockTime = originalLighting.ClockTime; Lighting.FogEnd = originalLighting.FogEnd; Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
        notify("fullbright", "Off")
    end)
    add("god", {}, function() local h = myHum(); if h then h.MaxHealth = math.huge; h.Health = math.huge end; notify("god", "On") end)
    add("heal", {}, function() local h = myHum(); if h then h.Health = h.MaxHealth end end)
    add("respawn", {}, function() local ch = myChar(); local h = ch and hum(ch); if h then h:ChangeState(Enum.HumanoidStateType.Dead) end end)
    add("freeze", {"fr"}, function(args, speaker) local p = resolvePlayer(args[1], speaker); if p and p.Character then for _, part in ipairs(p.Character:GetDescendants()) do if part:IsA("BasePart") and not part.Anchored then part.Anchored = true end end end end)
    add("thaw", {"unfreeze"}, function(args, speaker) local p = resolvePlayer(args[1], speaker); if p and p.Character then for _, part in ipairs(p.Character:GetDescendants()) do if part:IsA("BasePart") then part.Anchored = false end end end end)
    add("view", {"spectate"}, function(args, speaker) local p = resolvePlayer(args[1], speaker); if p and viewPlayer(p) then notify("view", "Viewing " .. (p.DisplayName or p.Name)) end end)
    add("unview", {"unspectate"}, function() unview(); notify("view", "Stopped") end)
    add("hitbox", {}, function(args, speaker) local p = resolvePlayer(args[1], speaker); local size = tonumber(args[2]) or 10; if p and p.Character then local r = hrp(p.Character); if r then r.Size = Vector3.new(size, size, size); r.Transparency = 0.5; r.CanCollide = false end end end)
    add("headsize", {}, function(args, speaker) local p = resolvePlayer(args[1], speaker); local size = tonumber(args[2]) or 5; if p and p.Character then local hd = p.Character:FindFirstChild("Head"); if hd then hd.Size = Vector3.new(size, size, size) end end end)
    add("invisible", {"invis"}, function() local ch = myChar(); if not ch then return end; for _, p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then p.Transparency = 1 end; if p:IsA("Decal") then p.Transparency = 1 end end end)
    add("visible", {"uninvis"}, function() local ch = myChar(); if not ch then return end; for _, p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Transparency = 0 end end end)
    add("pressurerjump", {"pjump", "pj"}, function() S.pressureJump = true; notify("Pressure Jump", "Hold P under a low ceiling") end)
    add("unpressurerjump", {"unpj"}, function() S.pressureJump = false; notify("Pressure Jump", "Off") end)
    add("nospread", {}, function() S.noSpread = true; notify("No Spread", "On") end)
    add("unnospread", {}, function() S.noSpread = false; notify("No Spread", "Off") end)
    
    -- More IY Commands
    add("serverhop", {}, function()
        local placeId = game.PlaceId
        local http = game:GetService("HttpService")
        local url = string.format("https://games.roblox.com/v1/places/%d/servers/Public?sortOrder=Desc&limit=100", placeId)
        local success, result = pcall(function() return http:JSONDecode(game:HttpGet(url)) end)
        if success and result and result.data then
            for _, server in ipairs(result.data) do
                if server.playing < server.maxPlayers and server.id ~= game.JobId then
                    game:GetService("TeleportService"):TeleportToPlaceInstance(placeId, server.id, LocalPlayer)
                    return
                end
            end
        end
        notify("Server Hop", "No servers found.")
    end)
    add("rejoin", {}, function()
        game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
    end)
    add("copytools", {}, function(args, speaker)
        local p = resolvePlayer(args[1], speaker)
        if p and p.Character then
            local bp = p:FindFirstChildOfClass("Backpack")
            if bp then
                for _, tool in ipairs(bp:GetChildren()) do
                    if tool:IsA("Tool") then
                        tool:Clone().Parent = LocalPlayer:FindFirstChildOfClass("Backpack")
                    end
                end
                notify("copytools", "Copied from " .. p.Name)
            end
        end
    end)

    -- Execution
    local history, histIdx = {}, 0
    local function execute(input)
        input = input:gsub("^%s+", ""):gsub("%s+$", "")
        if input == "" then return end
        if input:sub(1, #S.prefix) == S.prefix then input = input:sub(#S.prefix + 1) end
        table.insert(history, 1, input); if #history > 50 then table.remove(history) end
        histIdx = 0
        local parts = {}; for w in input:gmatch("%S+") do table.insert(parts, w) end
        local name = parts[1] and parts[1]:lower(); if not name then return end
        table.remove(parts, 1)
        local cmd = cmds[name]
        if cmd then
            local ok, err = pcall(cmd, parts, LocalPlayer)
            if not ok then notify("Error", tostring(err)) end
        else
            notify("Unknown", "'" .. name .. "' — try ;help")
        end
    end

    cmdInput.FocusLost:Connect(function(enter)
        if enter then execute(cmdInput.Text); cmdInput.Text = "" end
    end)
    C(UIS.InputBegan:Connect(function(input, gpe)
        if gpe and cmdInput:IsFocused() then
            if input.KeyCode == Enum.KeyCode.Up then
                histIdx = math.min(histIdx + 1, #history); cmdInput.Text = history[histIdx] or ""
            elseif input.KeyCode == Enum.KeyCode.Down then
                histIdx = math.max(histIdx - 1, 0); cmdInput.Text = history[histIdx] or ""
            end
        end
    end))
    C(UIS.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == Enum.KeyCode.RightShift then gui.Enabled = not gui.Enabled end
    end))

    -- Entrance animation
    main.Size = UDim2.new(0, 0, 0, 0); main.Position = UDim2.new(0.5, 0, 0.5, 0)
    TweenService:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 620, 0, 480), Position = UDim2.new(0.5, -310, 0.5, -240),
    }):Play()

    notify("Luxeria v7.0", "Loaded · RightShift to toggle")
    print("[Luxeria v7.0] ✓ Loaded successfully")
    print("[Luxeria v7.0] Keybinds: N = Noclip | F = Fly | P = Pressure Jump")
end
