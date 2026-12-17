------------------------------------------------------------
-- PHẦN 7: GIAO DIỆN FLUENT — BỐ CỤC MODERN DASHBOARD
------------------------------------------------------------

-- Tách toàn bộ UI khỏi chunk chính để tránh chạm giới hạn local/register của Luau.
local function buildMainInterface()
RuntimeEnv.HAOTOOL_MENU_VISIBLE = true

local viewport = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
local isMobileUI = UserInputService.TouchEnabled and (not UserInputService.KeyboardEnabled or viewport.X < 900)
local winWidth = math.clamp(math.floor(viewport.X - 36), 440, 720)
local winHeight = math.clamp(math.floor(viewport.Y - 36), 310, 540)
local tabWidth = isMobileUI and 142 or 182

local Window = Fluent:CreateWindow({
    Title    = ">_ HAOTOOL // ROOT",
    SubTitle = "v" .. RequestedScriptVersion .. "  •  SEA-" .. WorldSea .. "  •  [BLOX FRUITS TERMINAL]",
    TabWidth = tabWidth,
    Size     = UDim2.fromOffset(winWidth, winHeight),
    Acrylic  = false,
    Theme    = "Hacker",
    MinimizeKey = Enum.KeyCode.RightControl, -- Phím ẩn/hiện GUI
})
RuntimeEnv.HAOTOOL_WINDOW = Window

-- ====== LOGO NỔI CYBER TERMINAL: LUÔN CÓ THỂ MỞ LẠI MENU ======
local launcherStatusDot = nil
local launcherConnections = {}

local function updateLauncherStatusDot(visible)
    if launcherStatusDot then
        pcall(function()
            launcherStatusDot.BackgroundColor3 = visible
                and Color3.fromRGB(0, 255, 136)
                or Color3.fromRGB(0, 212, 255)
        end)
    end
end

local function setMainWindowVisible(visible)
    local isVis = visible == true
    RuntimeEnv.HAOTOOL_MENU_VISIBLE = isVis
    if not isVis then
        RuntimeEnv.HAOTOOL_MENU_CLOSED_AT = os.clock()
    end
    updateLauncherStatusDot(isVis)
    if Fluent and Fluent.GUI then
        pcall(function() Fluent.GUI.Enabled = true end)
    end
    if not Window then return false end

    local changed = false
    if Window.Root then
        local okVisible = pcall(function()
            Window.Root.Visible = visible
        end)
        local okEnabled = pcall(function()
            if Window.Root:IsA("ScreenGui") then
                Window.Root.Enabled = visible
            end
        end)
        changed = okVisible or okEnabled
    end
    Window.Minimized = not visible
    return changed
end

local function rebuildMainInterface()
    if RuntimeEnv.HAOTOOL_RELOADING then return false end
    local cachedSource = RuntimeEnv.HAOTOOL_CACHED_SOURCE
    if type(cachedSource) ~= "string" or cachedSource == "" then
        if type(readfile) ~= "function" then
            RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = "Không có bản nguồn trong RAM và executor không hỗ trợ readfile."
            return false
        end
    end

    RuntimeEnv.HAOTOOL_RELOADING = true
    task.spawn(function()
        local source = cachedSource
        if type(source) ~= "string" or source == "" then
            local readOk, fileSource = pcall(function()
                return readfile(TELEPORT_SCRIPT_FILE)
            end)
            if not readOk or type(fileSource) ~= "string" or fileSource == "" then
                RuntimeEnv.HAOTOOL_RELOADING = nil
                RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = "Không đọc được file phục hồi giao diện: " .. tostring(fileSource)
                warn("[HAOTOOL] " .. RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR)
                return
            end
            source = fileSource
        end

        local runner, compileError = loadstring(source)
        if not runner then
            RuntimeEnv.HAOTOOL_RELOADING = nil
            RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = "Không biên dịch được file phục hồi: " .. tostring(compileError)
            warn("[HAOTOOL] " .. RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR)
            return
        end

        pcall(stopFarmMovement)
        pcall(clearAllESP)
        saveTeleportState()
        pcall(function()
            RuntimeEnv.HAOTOOL_TELEPORT_STATE = HttpService:JSONDecode(
                readfile(TELEPORT_STATE_FILE)
            )
        end)

        local destroyOldUI = RuntimeEnv.HAOTOOL_DESTROY_UI
        RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
        RuntimeEnv.HAOTOOL_RUNNING = nil
        RuntimeEnv.HAOTOOL_TOGGLE_MENU = nil
        RuntimeEnv.HAOTOOL_DESTROY_UI = nil
        if type(destroyOldUI) == "function" then pcall(destroyOldUI) end
        task.wait()

        local runOk, runError = pcall(runner)
        RuntimeEnv.HAOTOOL_RELOADING = nil
        if not runOk then
            RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
            RuntimeEnv.HAOTOOL_RUNNING = nil
            RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = tostring(runError)
            warn("[HAOTOOL] Phục hồi giao diện lỗi: " .. tostring(runError))
        else
            RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = nil
        end
    end)
    return true
end

local function toggleMainWindow()
    if Window and Window.Root and Window.Root.Parent then
        local isCurrentlyVisible = false
        pcall(function() isCurrentlyVisible = Window.Root.Visible == true end)
        if Window.Minimized == true then isCurrentlyVisible = false end
        setMainWindowVisible(not isCurrentlyVisible)
    else
        rebuildMainInterface()
    end
end

RuntimeEnv.HAOTOOL_TOGGLE_MENU = toggleMainWindow

local function createLauncherButton()
    local oldLauncher = findInGuiContainers("HAOTOOL_Launcher")
    if oldLauncher then pcall(function() oldLauncher:Destroy() end) end

    local launcherGui = Instance.new("ScreenGui")
    launcherGui.Name = "HAOTOOL_Launcher"
    launcherGui.ResetOnSpawn = false
    launcherGui.IgnoreGuiInset = true
    launcherGui.DisplayOrder = 1000000
    launcherGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local targetParent = getSafeGuiContainer()
    local okParent = pcall(function() launcherGui.Parent = targetParent end)
    if not okParent or not launcherGui.Parent then
        local pg = Player:FindFirstChildOfClass("PlayerGui") or Player:WaitForChild("PlayerGui", 10)
        if pg then pcall(function() launcherGui.Parent = pg end) end
    end

    pcall(function()
        local protect = protectgui or (syn and syn.protect_gui)
        if protect then protect(launcherGui) end
    end)

    local btnSize = isMobileUI and 52 or 60
    local button = Instance.new("TextButton")
    button.Name = "LogoButton"
    button.Size = UDim2.fromOffset(btnSize, btnSize)
    -- Đặt góc trên-phải (tránh đè hoàn toàn lên cụm nút Skill / Haki / Nhảy bên phải màn hình Mobile!)
    button.Position = isMobileUI
        and UDim2.new(1, -(btnSize + 72), 0, 10)
        or UDim2.new(1, -(btnSize + 24), 0, 14)
    button.BackgroundColor3 = Color3.fromRGB(6, 16, 13)
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Text = ">_"
    button.TextColor3 = Color3.fromRGB(0, 255, 136)
    button.TextSize = isMobileUI and 20 or 23
    button.Font = Enum.Font.RobotoMono
    button.TextYAlignment = Enum.TextYAlignment.Top
    button.Active = true
    button.ZIndex = 100000
    button.Parent = launcherGui

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, isMobileUI and 7 or 9)
    pad.Parent = button

    local subTag = Instance.new("TextLabel")
    subTag.Name = "CyberSubTag"
    subTag.Size = UDim2.new(1, 0, 0, 14)
    subTag.Position = UDim2.new(0, 0, 1, -16)
    subTag.BackgroundTransparency = 1
    subTag.Text = "HAO"
    subTag.TextColor3 = Color3.fromRGB(0, 229, 255)
    subTag.TextSize = isMobileUI and 9 or 10
    subTag.Font = Enum.Font.RobotoMono
    subTag.ZIndex = 100001
    subTag.Parent = button

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 14)
    corner.Parent = button

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(0, 255, 136)
    stroke.Thickness = 2
    stroke.Transparency = 0.08
    stroke.Parent = button

    local strokeGrad = Instance.new("UIGradient")
    strokeGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 255, 136)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 229, 255)),
    })
    strokeGrad.Rotation = 45
    strokeGrad.Parent = stroke

    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 38, 30)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(4, 11, 9)),
    })
    gradient.Rotation = 135
    gradient.Parent = button

    -- Đèn LED trạng thái (xanh Matrix = đang mở, xanh Cyan = đang ẩn)
    local statusDot = Instance.new("Frame")
    statusDot.Name = "StatusDot"
    statusDot.Size = UDim2.fromOffset(10, 10)
    statusDot.Position = UDim2.new(1, -11, 0, 3)
    statusDot.BackgroundColor3 = Color3.fromRGB(0, 255, 136)
    statusDot.BorderSizePixel = 0
    statusDot.ZIndex = 100002
    statusDot.Parent = button
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = statusDot
    local dotStroke = Instance.new("UIStroke")
    dotStroke.Color = Color3.fromRGB(4, 12, 10)
    dotStroke.Thickness = 2
    dotStroke.Parent = statusDot
    launcherStatusDot = statusDot

    -- Kéo thả nút mượt mà toàn màn hình (không bị tuột khi kéo nhanh) + Nhấp để Bật/Tắt Menu
    local dragging = false
    local dragDistance = 0
    local dragStart, startPos = nil, nil

    table.insert(launcherConnections, button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragDistance = 0
            dragStart = input.Position
            startPos = button.Position
        end
    end))

    table.insert(launcherConnections, UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
        end
    end))

    table.insert(launcherConnections, UserInputService.InputChanged:Connect(function(input)
        if dragging and dragStart
            and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            dragDistance = math.max(dragDistance, delta.Magnitude)
            button.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))

    local lastLauncherToggle = 0
    table.insert(launcherConnections, button.Activated:Connect(function()
        if dragDistance >= 10 then
            dragDistance = 0
            return
        end
        local now = os.clock()
        if now - lastLauncherToggle < 0.25 then return end
        lastLauncherToggle = now
        toggleMainWindow()
    end))
    return launcherGui
end

local LauncherGui = createLauncherButton()

pcall(function()
    if Window and Window.Root then
        Window.Root.Name = "HAOTOOL_MainWindow"
    end
end)

RuntimeEnv.HAOTOOL_DESTROY_UI = function()
    RuntimeEnv.HAOTOOL_MENU_VISIBLE = nil
    RuntimeEnv.HAOTOOL_WINDOW = nil
    launcherStatusDot = nil
    pcall(stopFarmMovement)
    pcall(function() setNoclip(false) end)
    pcall(function()
        if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.Cleanup then
            RuntimeEnv.HAOTOOL_PERF.Cleanup()
        end
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.CleanupHUD then
            RuntimeEnv.HAOTOOL_SECRET3000.CleanupHUD()
        end
    end)
    pcall(disconnectAllTrackedConnections)
    for _, conn in ipairs(launcherConnections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(launcherConnections)
    restoreAttackAnimationWeights()
    if silentAnimationConnection then
        pcall(function() silentAnimationConnection:Disconnect() end)
        silentAnimationConnection = nil
    end
    silentAnimator = nil
    pcall(function()
        if LauncherGui and LauncherGui.Parent then LauncherGui:Destroy() end
    end)
    pcall(function()
        if Fluent and Fluent.GUI and typeof(Fluent.GUI) == "Instance" then
            Fluent.GUI:Destroy()
        elseif Window and Window.Root and Window.Root.Parent then
            Window.Root:Destroy()
        end
    end)
end

-- Nút X an toàn phủ lên nút hủy mặc định của Fluent.
pcall(function()
    local originalClose = Window.TitleBar and Window.TitleBar.CloseButton
        and Window.TitleBar.CloseButton.Frame
    if originalClose then
        if type(getconnections) == "function" then
            for _, connection in ipairs(getconnections(originalClose.MouseButton1Click)) do
                pcall(function()
                    if connection.Disable then
                        connection:Disable()
                    elseif connection.Disconnect then
                        connection:Disconnect()
                    end
                end)
            end
        end
        originalClose.Active = false
        originalClose.Visible = false
    end


    local safeClose = Instance.new("TextButton")
    safeClose.Name = "SafeMinimizeButton"
    safeClose.Size = UDim2.fromOffset(30, 24)
    safeClose.AnchorPoint = Vector2.new(1, 0)
    safeClose.Position = UDim2.new(1, -8, 0, 9)
    safeClose.BackgroundColor3 = Color3.fromRGB(12, 34, 27)
    safeClose.BackgroundTransparency = 0.15
    safeClose.BorderSizePixel = 0
    safeClose.Text = "[X]"
    safeClose.TextColor3 = Color3.fromRGB(0, 255, 136)
    safeClose.TextSize = 13
    safeClose.Font = Enum.Font.RobotoMono
    safeClose.Active = true
    safeClose.ZIndex = 10000
    safeClose.Parent = Window.Root
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = safeClose
    local closeStroke = Instance.new("UIStroke")
    closeStroke.Color = Color3.fromRGB(0, 210, 125)
    closeStroke.Thickness = 1
    closeStroke.Transparency = 0.25
    closeStroke.Parent = safeClose
    trackConnection(safeClose.Activated:Connect(function()
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        setMainWindowVisible(false)
    end))
end)

-- ====== LỚP GIAO DIỆN CYBER / HACKER TERMINAL (KHUNG NEON, LASER BAR, GÓC HUD, FOOTER LIVE) ======
local function applyHackerTerminalSkin()
    if not Window or not Window.Root then return end
    local root = Window.Root
    pcall(function()
        -- 1. Viền Neon Laser Gradient quanh cửa sổ chính
        local oldStroke = root:FindFirstChild("HAOTOOL_CyberStroke")
        if oldStroke then oldStroke:Destroy() end
        local outerStroke = Instance.new("UIStroke")
        outerStroke.Name = "HAOTOOL_CyberStroke"
        outerStroke.Color = Color3.fromRGB(0, 255, 136)
        outerStroke.Thickness = 1.6
        outerStroke.Transparency = 0.12
        outerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        outerStroke.Parent = root
        local strokeGrad = Instance.new("UIGradient")
        strokeGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 255, 136)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 229, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 136)),
        })
        strokeGrad.Rotation = 25
        strokeGrad.Parent = outerStroke

        -- 2. Thanh laser neon 2px dọc mép trên cùng
        local laser = Instance.new("Frame")
        laser.Name = "HAOTOOL_TopLaser"
        laser.Size = UDim2.new(1, -16, 0, 2)
        laser.Position = UDim2.new(0, 8, 0, 0)
        laser.BackgroundColor3 = Color3.fromRGB(0, 255, 136)
        laser.BorderSizePixel = 0
        laser.ZIndex = 9995
        laser.Parent = root
        local laserGrad = Instance.new("UIGradient")
        laserGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 255, 136)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 240, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 136)),
        })
        laserGrad.Parent = laser

        -- 3. 4 dấu ngoặc góc HUD (cyber corner brackets — không chặn chạm)
        local function addBracket(name, anchorX, anchorY, posX, posY, offX, offY)
            local h = Instance.new("Frame")
            h.Name = "HAOTOOL_BrH_" .. name
            h.Size = UDim2.fromOffset(14, 2)
            h.AnchorPoint = Vector2.new(anchorX, anchorY)
            h.Position = UDim2.new(posX, offX, posY, offY)
            h.BackgroundColor3 = Color3.fromRGB(0, 255, 136)
            h.BorderSizePixel = 0
            h.ZIndex = 9996
            h.Parent = root

            local v = Instance.new("Frame")
            v.Name = "HAOTOOL_BrV_" .. name
            v.Size = UDim2.fromOffset(2, 14)
            v.AnchorPoint = Vector2.new(anchorX, anchorY)
            v.Position = UDim2.new(posX, offX, posY, offY)
            v.BackgroundColor3 = Color3.fromRGB(0, 229, 255)
            v.BorderSizePixel = 0
            v.ZIndex = 9996
            v.Parent = root
        end
        addBracket("TL", 0, 0, 0, 0, 2, 2)
        addBracket("TR", 1, 0, 1, 0, -2, 2)
        addBracket("BL", 0, 1, 0, 1, 2, -2)
        addBracket("BR", 1, 1, 1, 1, -2, -2)

        -- 4. Thanh trạng thái Terminal live ở đáy cửa sổ
        local footer = Instance.new("Frame")
        footer.Name = "HAOTOOL_CyberFooter"
        footer.Size = UDim2.new(1, -12, 0, 20)
        footer.AnchorPoint = Vector2.new(0.5, 1)
        footer.Position = UDim2.new(0.5, 0, 1, -4)
        footer.BackgroundColor3 = Color3.fromRGB(4, 11, 9)
        footer.BackgroundTransparency = 0.14
        footer.BorderSizePixel = 0
        footer.ZIndex = 9992
        footer.Parent = root
        local fCorner = Instance.new("UICorner")
        fCorner.CornerRadius = UDim.new(0, 6)
        fCorner.Parent = footer
        local fStroke = Instance.new("UIStroke")
        fStroke.Color = Color3.fromRGB(0, 170, 105)
        fStroke.Thickness = 1
        fStroke.Transparency = 0.45
        fStroke.Parent = footer

        local fText = Instance.new("TextLabel")
        fText.Name = "FooterTelemetry"
        fText.Size = UDim2.new(1, -14, 1, 0)
        fText.Position = UDim2.new(0, 8, 0, 0)
        fText.BackgroundTransparency = 1
        fText.TextXAlignment = Enum.TextXAlignment.Left
        fText.TextColor3 = Color3.fromRGB(0, 255, 136)
        fText.TextSize = isMobileUI and 10 or 11
        fText.Font = Enum.Font.RobotoMono
        fText.TextTruncate = Enum.TextTruncate.AtEnd
        fText.ZIndex = 9993
        fText.Text = "[●] SYS://ONLINE  |  SEA-" .. WorldSea .. "  |  LV." .. tostring(getPlayerLevel()) .. "  |  v" .. RequestedScriptVersion
        fText.Parent = footer

        task.spawn(function()
            while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                task.wait(1.5)
                if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and fText.Parent then
                    local perf = RuntimeEnv.HAOTOOL_PERF
                    local fpsNow = perf and perf.GetFPS and perf.GetFPS() or 60
                    local pingNow = perf and perf.GetPingMs and perf.GetPingMs() or 0
                    local statusTitle, statusDetail = nil, nil
                    if perf and perf.GetActivityInfo then
                        statusTitle, statusDetail = perf.GetActivityInfo()
                    end
                    statusTitle = statusTitle or tostring(getActiveMovementMode() or "Đang chờ")
                    local statusDisplay = (type(statusDetail) == "string" and statusDetail ~= "" and statusDetail ~= statusTitle)
                        and (statusTitle .. " • " .. statusDetail)
                        or statusTitle
                    fText.Text = string.format(
                        "[●] %s  |  SEA-%d  |  LV.%d  |  %d FPS  |  %dms",
                        statusDisplay,
                        WorldSea,
                        getPlayerLevel(),
                        fpsNow,
                        pingNow
                    )
                end
            end
        end)

        -- 5. Đổi font tiêu đề TitleBar sang RobotoMono sắc nét (hỗ trợ đủ dấu tiếng Việt)
        for _, obj in ipairs(root:GetDescendants()) do
            if obj:IsA("TextLabel") and obj.Parent and obj.Name ~= "FooterTelemetry" then
                local txt = obj.Text or ""
                if string.find(txt, ">_ HAOTOOL", 1, true) then
                    obj.Font = Enum.Font.RobotoMono
                    obj.TextColor3 = Color3.fromRGB(0, 255, 136)
                elseif string.find(txt, "[BLOX FRUITS TERMINAL]", 1, true) then
                    obj.Font = Enum.Font.RobotoMono
                    obj.TextColor3 = Color3.fromRGB(0, 229, 255)
                end
            end
        end
    end)
end
applyHackerTerminalSkin()

-- ==================== TAB 1: MAIN ====================
-- Tên tab ngắn, đồng nhất và ưu tiên tiếng Việt để dễ quét nhanh.
local createdTabCount = 0
local function addTabSafe(name, title)
    -- Không dùng icon mạng ở đây: một icon tải lỗi không được phép chặn các tab sau.
    local ok, tabOrError = pcall(function()
        return Window:AddTab({Title = title})
    end)
    if ok and tabOrError then
        createdTabCount = createdTabCount + 1
        return tabOrError
    end

    featureErrors["Tab " .. name] = tostring(tabOrError)
    return nil
end

-- Tạo tuần tự toàn bộ 11 tab phân nhóm rõ ràng theo phong cách Cyber Terminal (dễ tìm, 1 chạm tới đúng chức năng).
local UITabs = {}
UITabs.Main      = addTabSafe("Tổng quan",     "01 // Tổng quan")
UITabs.Farm      = addTabSafe("Auto Farm",     "02 // Auto Farm")
UITabs.BossEvent = addTabSafe("Boss & Sự kiện","03 // Boss & Sự kiện")
UITabs.Raid      = addTabSafe("Đột kích",      "04 // Đột kích")
UITabs.Fruit     = addTabSafe("Trái ác quỷ",   "05 // Trái ác quỷ")
UITabs.RaceQuest = addTabSafe("Nâng Tộc & NV", "06 // Nâng Tộc & NV")
UITabs.Combat    = addTabSafe("Chiến đấu",     "07 // Chiến đấu & Shop")
UITabs.Teleport  = addTabSafe("Dịch chuyển",   "08 // Dịch chuyển")
UITabs.ESP       = addTabSafe("Radar ESP",     "09 // Radar ESP")
UITabs.Misc      = addTabSafe("Hiệu năng",     "10 // Hiệu năng & Tiện ích")
UITabs.Settings  = addTabSafe("Hệ thống",      "11 // Hệ thống")
RuntimeEnv.HAOTOOL_TAB_COUNT = createdTabCount
local currentBossNames = {}
local bossStatusLabels = {}
local bossStatusLabelToName = {}
local bossNameToStatusLabel = {}
local bossStatusSummary = ""
local bossStatusSignature = ""
local bossStatusParagraph = nil
local refreshBossInterface = nil
local islandNames

local weaponLabels = {"Cận chiến", "Kiếm", "Súng", "Trái ác quỷ"}
local weaponLabelToValue = {
    ["Cận chiến"] = "Melee",
    ["Kiếm"] = "Sword",
    ["Súng"] = "Gun",
    ["Trái ác quỷ"] = "Blox Fruit",
}
local weaponValueToLabel = {
    ["Melee"] = "Cận chiến",
    ["Sword"] = "Kiếm",
    ["Gun"] = "Súng",
    ["Blox Fruit"] = "Trái ác quỷ",
}
local farmMethodLabels = {"Nhiệm vụ", "Quái gần nhất", "Quái đã chọn"}
local farmMethodLabelToValue = {
    ["Nhiệm vụ"] = "Quest",
    ["Quái gần nhất"] = "Nearest",
    ["Quái đã chọn"] = "Selected Mob",
}
local farmMethodValueToLabel = {
    ["Quest"] = "Nhiệm vụ",
    ["Nearest"] = "Quái gần nhất",
    ["Selected Mob"] = "Quái đã chọn",
}
local statLabels = {"Cận chiến", "Phòng thủ", "Kiếm", "Súng", "Trái ác quỷ"}
local statLabelToValue = {
    ["Cận chiến"] = "Melee",
    ["Phòng thủ"] = "Defense",
    ["Kiếm"] = "Sword",
    ["Súng"] = "Gun",
    ["Trái ác quỷ"] = "Blox Fruit",
}
local statValueToLabel = {
    ["Melee"] = "Cận chiến",
    ["Defense"] = "Phòng thủ",
    ["Sword"] = "Kiếm",
    ["Gun"] = "Súng",
    ["Blox Fruit"] = "Trái ác quỷ",
}
local teamLabels = {"Hải Tặc", "Hải Quân"}
local teamLabelToValue = {
    ["Hải Tặc"] = "Pirates",
    ["Hải Quân"] = "Marines",
}
local teamValueToLabel = {
    ["Pirates"] = "Hải Tặc",
    ["Marines"] = "Hải Quân",
}
local raidPriceLabels = {
    "≤ 100k (Rocket → Smoke)",
    "≤ 350k (Rocket → Ice)",
    "≤ 600k (Rocket → Diamond)",
    "≤ 960k (Rocket → Magma — dưới 1M)",
}
local raidPriceLabelToValue = {
    ["≤ 100k (Rocket → Smoke)"] = 100000,
    ["≤ 350k (Rocket → Ice)"] = 350000,
    ["≤ 600k (Rocket → Diamond)"] = 600000,
    ["≤ 960k (Rocket → Magma — dưới 1M)"] = 960000,
}
local raidPriceValueToLabel = {
    [100000] = "≤ 100k (Rocket → Smoke)",
    [350000] = "≤ 350k (Rocket → Ice)",
    [600000] = "≤ 600k (Rocket → Diamond)",
    [960000] = "≤ 960k (Rocket → Magma — dưới 1M)",
}
local fpsCapLabels = {
    "30 FPS (Siêu mát máy / Tiết kiệm pin)",
    "60 FPS (Mượt chuẩn)",
    "90 FPS",
    "120 FPS",
    "Không giới hạn (Max FPS)",
}
local fpsCapLabelToValue = {
    ["30 FPS (Siêu mát máy / Tiết kiệm pin)"] = 30,
    ["60 FPS (Mượt chuẩn)"] = 60,
    ["90 FPS"] = 90,
    ["120 FPS"] = 120,
    ["Không giới hạn (Max FPS)"] = 0,
}
local fpsCapValueToLabel = {
    [30] = "30 FPS (Siêu mát máy / Tiết kiệm pin)",
    [60] = "60 FPS (Mượt chuẩn)",
    [90] = "90 FPS",
    [120] = "120 FPS",
    [0] = "Không giới hạn (Max FPS)",
}

local function refreshBossCache()
    currentBossNames = getBossList()
    bossStatusLabels, bossStatusLabelToName, bossNameToStatusLabel,
        bossStatusSummary, bossStatusSignature = getBossStatusList(currentBossNames)
end
refreshBossCache()

local MainTab = UITabs.Main
runFeature("Giao diện Tổng quan", function()

local tabStatus = "Đã tạo " .. createdTabCount .. "/9 tab"
if createdTabCount < 9 then
    for featureName, message in pairs(featureErrors) do
        if string.sub(featureName, 1, 4) == "Tab " then
            tabStatus = tabStatus .. "\n" .. featureName .. ": " .. string.sub(tostring(message), 1, 220)
            break
        end
    end
end
MainTab:AddParagraph({
    Title = ">_ [SYS.BOOT] HAOTOOL v" .. RequestedScriptVersion .. " // ONLINE",
    Content = "MODULES: " .. tabStatus .. "  |  THEME: HACKER_TERMINAL",
})
MainTab:AddParagraph({
    Title = ">_ USER: " .. Player.DisplayName .. "  [ROOT_ACCESS]",
    Content = "SEA: " .. WorldSea
        .. "   |   LEVEL: " .. tostring(getPlayerLevel())
        .. "   |   BELI: " .. tostring(getPlayerBeli())
        .. "\nNODE_ID: " .. game.JobId:sub(1, 10) .. "..."
        .. "\nHOTKEY: RightControl hoặc nút [>_] để ẩn / hiện Terminal"
})

local ServerSection = MainTab:AddSection("Kết nối máy chủ")

ServerSection:AddParagraph({
    Title = "Máy chủ hiện tại",
    Content = tostring(#Players:GetPlayers()) .. " người đang chơi",
})

ServerSection:AddParagraph({
    Title = "Trạng thái tự chọn phe",
    Content = tostring(RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS or "Chưa chạy"),
})

ServerSection:AddSlider("LowServerMaxPlayersSlider", {
    Title = "Số người tối đa mong muốn",
    Description = "Hệ thống ưu tiên máy chủ có số người bằng hoặc thấp hơn mức này.",
    Min = 1,
    Max = 12,
    Default = _G.LowServerMaxPlayers,
    Rounding = 0,
    Callback = function(v) _G.LowServerMaxPlayers = v end,
})

ServerSection:AddToggle("AutoChooseTeamToggle", {
    Title = "Tự chọn phe khi vào game",
    Description = "Tự chọn lại phe sau khi vào game hoặc đổi máy chủ.",
    Default = _G.AutoChooseTeam,
    Callback = function(v)
        _G.AutoChooseTeam = v
        if v and not teamIsSelected() then
            task.spawn(function() choosePreferredTeam(true) end)
        end
    end,
})

ServerSection:AddDropdown("PreferredTeamDrop", {
    Title = "Phe ưu tiên",
    Description = "Phe sẽ tự chọn ở màn hình bắt đầu.",
    Values = teamLabels,
    Default = teamValueToLabel[_G.PreferredTeam] or teamLabels[1],
    Callback = function(v)
        _G.PreferredTeam = teamLabelToValue[v] or _G.PreferredTeam
    end,
})

ServerSection:AddButton({
    Title = "Chọn phe ngay",
    Description = "Gửi lại yêu cầu nếu đang dừng ở màn hình chọn phe.",
    Callback = function()
        task.spawn(function()
            local ok, message = choosePreferredTeam(true)
            local label = teamValueToLabel[normalizedPreferredTeam()] or normalizedPreferredTeam()
            notify(ok and "Đã chọn phe" or "Chưa chọn được phe", ok and label or tostring(message), 4)
        end)
    end,
})

ServerSection:AddToggle("AutoHopAdminToggle", {
    Title = "Tự động đổi máy chủ khi Admin/Staff vào",
    Description = "Tự động phát hiện Quản trị viên/Admin/Mod Blox Fruits và đổi máy chủ bảo vệ nick.",
    Default = _G.AutoHopAdmin,
    Callback = function(v)
        _G.AutoHopAdmin = v
    end,
})

ServerSection:AddButton({
    Title = "Chuyển sang máy chủ ít người",
    Description = "Ưu tiên __ServerBrowser gốc Blox Fruits (không lỗi 429) và tự thử máy chủ kế tiếp nếu đầy.",
    Callback = function()
        task.spawn(function()
            notify("Đổi máy chủ", "Đang quét máy chủ ít người...", 3)
            local ok, res = serverHop(true, _G.LowServerMaxPlayers)
            if ok and type(res) == "table" then
                notify("Đổi máy chủ", string.format("Đang kết nối máy chủ (%d/%d người)...", tonumber(res.playing) or 0, tonumber(res.maxPlayers) or 12), 5)
            elseif not ok then
                notify("Không thể đổi máy chủ", tostring(res), 6)
            end
        end)
    end,
})

ServerSection:AddButton({
    Title = "Vào lại máy chủ",
    Description = "Lưu cấu hình và kết nối lại đúng máy chủ hiện tại.",
    Callback = function()
        task.spawn(function()
            notify("Vào lại máy chủ", "Đang lưu cấu hình & kết nối lại...", 3)
            saveTeleportState()
            local targetPlaceId = getCurrentSeaPlaceId()
            local rejoinFailed, rejoinErr = false, nil
            local rjConn = nil
            pcall(function()
                rjConn = trackConnection(TeleportService.TeleportInitFailed:Connect(function(plr, tpResult, errMsg)
                    if plr == Player and tpResult ~= Enum.TeleportResult.IsTeleporting then
                        rejoinFailed = true
                        rejoinErr = tostring((errMsg and errMsg ~= "" and errMsg) or tpResult or "TeleportInitFailed")
                    end
                end))
            end)
            local okTp, errTp = pcall(function()
                if type(game.JobId) == "string" and game.JobId ~= "" then
                    TeleportService:TeleportToPlaceInstance(targetPlaceId, game.JobId, Player)
                else
                    TeleportService:Teleport(targetPlaceId, Player)
                end
            end)
            if not okTp then
                rejoinFailed = true
                rejoinErr = tostring(errTp)
            else
                local waitEnd = os.clock() + 2.5
                while os.clock() < waitEnd and not rejoinFailed and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    task.wait(0.2)
                end
            end
            if rjConn then pcall(function() rjConn:Disconnect() end) end
            if rejoinFailed then
                local sb = ReplicatedStorage:FindFirstChild("__ServerBrowser")
                if sb and sb:IsA("RemoteFunction") and type(game.JobId) == "string" and game.JobId ~= "" then
                    local okNative = pcall(function() sb:InvokeServer("teleport", game.JobId) end)
                    if okNative then return end
                end
                notify("Lỗi vào lại máy chủ", tostring(rejoinErr or "Không thể kết nối lại máy chủ hiện tại."), 6)
            end
        end)
    end
})

ServerSection:AddButton({
    Title = "Chuyển máy chủ ngẫu nhiên",
    Description = "Chuyển sang máy chủ công khai khác (tự thử lại nếu máy chủ bị đầy).",
    Callback = function()
        task.spawn(function()
            notify("Đổi máy chủ", "Đang tìm máy chủ công khai khác...", 3)
            local ok, res = serverHop(false)
            if ok and type(res) == "table" then
                if res.fallbackAuto then
                    notify("Đổi máy chủ", "Đang ghép tự động vào máy chủ mới...", 5)
                else
                    notify("Đổi máy chủ", string.format("Đang chuyển sang máy chủ (%d/%d người)...", tonumber(res.playing) or 0, tonumber(res.maxPlayers) or 12), 5)
                end
            elseif not ok then
                notify("Không thể đổi máy chủ", tostring(res), 6)
            end
        end)
    end
})
ServerSection:AddButton({
    Title = "Buộc dựng lại toàn bộ menu",
    Description = "Xóa cửa sổ hiện tại và nạp lại đủ 9 tab từ bản đã lưu.",
    Callback = function()
        RuntimeEnv.HAOTOOL_UI_READY = false
        rebuildMainInterface()
    end
})

end)

-- ==================== TAB 2: FARM ====================
local FarmTab = UITabs.Farm
runFeature("Giao diện Farm", function()

local FarmCoreSection = FarmTab:AddSection("Luyện cấp và thông thạo")
local changingCoreFarmMode = false

local function disableOtherCoreFarm(optionId, globalKey)
    _G[globalKey] = false
    local option = Fluent.Options and Fluent.Options[optionId]
    if option and option.SetValue then
        pcall(function() option:SetValue(false) end)
    end
end

if WorldSea == 1 then
    FarmCoreSection:AddToggle("AutoSea2QuestToggle", {
        Title = "🌊 Tự động làm nhiệm vụ qua Biển 2 (Lv 700+)",
        Description = "Gặp Military Detective lấy Key → mở cửa Frozen Village → đánh Ice Admiral → báo Detective → tự qua Biển 2. Bật sẵn dưới Lv 700 vẫn farm cấp bình thường.",
        Default = _G.AutoSea2Quest,
        Callback = function(v)
            _G.AutoSea2Quest = v
            if v then
                if getPlayerLevel() < 700 then
                    notify("🌊 Đã bật chờ Lv 700", "Hiện cấp " .. getPlayerLevel() .. " — hệ thống vẫn farm cấp bình thường và sẽ tự qua Biển 2 ngay khi đạt 700.", 5)
                else
                    notify("🌊 Bắt đầu mở Biển 2", "Đang kiểm tra tiến độ Military Detective → Key → Ice Admiral...", 5)
                end
            else
                stopFarmMovement()
            end
        end,
    })

    FarmCoreSection:AddButton({
        Title = "🔍 Xem tiến độ qua Biển 2 (từ Server)",
        Description = "Kiểm tra trực tiếp TalkedDetective / UsedKey / KilledIceBoss / Key / Cửa Ice Admiral.",
        Callback = function()
            task.spawn(function()
                notify("🌊 Tiến độ qua Biển 2", Sea2Quest.GetDiagnostic(), 9)
            end)
        end,
    })
elseif WorldSea == 2 then
    FarmCoreSection:AddToggle("AutoSea3QuestToggle", {
        Title = "🌊 Tự động làm nhiệm vụ qua Biển 3 (Lv 1500+)",
        Description = "Tự làm chuỗi Bartilo → Trevor & Don Swan → King Red Head & rip_indra → Mr. Captain qua Biển 3. Bật sẵn dưới Lv 1500 vẫn farm cấp bình thường.",
        Default = _G.AutoSea3Quest,
        Callback = function(v)
            _G.AutoSea3Quest = v
            if v then
                if getPlayerLevel() < 1500 then
                    notify("🌊 Đã bật chờ Lv 1500", "Hiện cấp " .. getPlayerLevel() .. " — hệ thống vẫn farm cấp Biển 2 bình thường và sẽ tự làm chuỗi qua Biển 3 khi đạt 1500.", 6)
                else
                    notify("🌊 Bắt đầu mở Biển 3", "Đang kiểm tra Bartilo → Trevor/Don Swan → King Red Head/rip_indra...", 5)
                end
            else
                stopFarmMovement()
            end
        end,
    })

    FarmCoreSection:AddButton({
        Title = "🔍 Xem tiến độ qua Biển 3 (từ Server)",
        Description = "Kiểm tra trực tiếp Bartilo (0-3) / Trevor / Don Swan / ZQuestProgress (rip_indra).",
        Callback = function()
            task.spawn(function()
                notify("🌊 Tiến độ qua Biển 3", Sea3Quest.GetDiagnostic(), 9)
            end)
        end,
    })
end

local autoFarmLevelDesc = WorldSea == 1
    and "Tự động nhận nhiệm vụ → đánh quái → lên cấp; đạt cấp 700 sẽ tự mở và qua Biển 2"
    or (WorldSea == 2
        and "Tự động nhận nhiệm vụ → đánh quái → lên cấp; đạt cấp 1500 sẽ tự làm chuỗi qua Biển 3"
        or "Tự động nhận nhiệm vụ → đánh quái → lên cấp tại Biển 3")

FarmCoreSection:AddToggle("AutoFarmLevel", {
    Title = "Tự động luyện cấp",
    Description = autoFarmLevelDesc,
    Default = _G.AutoFarmLevel,
    Callback = function(v)
        _G.AutoFarmLevel = v
        RuntimeEnv._modeCacheAt = 0
        RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
        RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = false
        RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = false
        if v and not changingCoreFarmMode then
            changingCoreFarmMode = true
            disableOtherCoreFarm("AutoFarmMastery", "AutoFarmMastery")
            disableOtherCoreFarm("AutoFarmFruitMasteryToggle", "AutoFarmFruitMastery")
            changingCoreFarmMode = false
        end
        if v then
            acceptedQuestSignature = nil
            if QuestTracker and QuestTracker.Reset then QuestTracker.Reset() end
            if _G.AutoKen or _G.AutoObsV2 then activateObservation(true) end
        end
        if not v and not _G.AutoFarmMastery and not _G.AutoFarmBoss
            and not _G.AutoFarmSeaBeast then
            stopFarmMovement()
        end
    end,
})

FarmCoreSection:AddToggle("AutoFarmBossQuestToggle", {
    Title = "⚔️ Tự đánh Boss theo cấp khi làm nhiệm vụ",
    Description = "Mặc định BẬT — khi đến cấp có Boss, nếu Boss đang xuất hiện sẽ tự nhận nhiệm vụ Boss để hạ rồi quay lại làm nhiệm vụ thường.",
    Default = _G.AutoFarmBossQuest,
    Callback = function(v)
        _G.AutoFarmBossQuest = v
    end,
})

FarmCoreSection:AddToggle("AutoFarmMastery", {
    Title = "Tự động luyện thông thạo",
    Description = "Tự động tăng thông thạo cho vũ khí được chọn",
    Default = _G.AutoFarmMastery,
    Callback = function(v)
        _G.AutoFarmMastery = v
        if v and not changingCoreFarmMode then
            changingCoreFarmMode = true
            disableOtherCoreFarm("AutoFarmLevel", "AutoFarmLevel")
            disableOtherCoreFarm("AutoFarmFruitMasteryToggle", "AutoFarmFruitMastery")
            changingCoreFarmMode = false
        end
        if v and (_G.AutoKen or _G.AutoObsV2) then activateObservation(true) end
        if not v and not _G.AutoFarmLevel and not _G.AutoFarmBoss
            and not _G.AutoFarmSeaBeast then
            stopFarmMovement()
        end
    end,
})

FarmCoreSection:AddDropdown("MasteryWeaponDrop", {
    Title = "Vũ khí luyện thông thạo",
    Values = weaponLabels,
    Default = weaponValueToLabel[_G.MasteryWeapon] or weaponLabels[1],
    Callback = function(v) _G.MasteryWeapon = weaponLabelToValue[v] or _G.MasteryWeapon end,
})

do
    local FruitMasterySection = FarmTab:AddSection("🍎 Farm Level (Thông Thạo) Trái Ác Quỷ — Rút Máu & Kết Liễu")

    local fmStatusParagraph = FruitMasterySection:AddParagraph({
        Title = "📌 Trạng thái Farm Thông Thạo Trái (Trực tiếp)",
        Content = tostring(RuntimeEnv.HAOTOOL_FRUIT_MASTERY_STATUS or "Chờ bật Farm Thông Thạo Trái..."),
    })

    local lastFmRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 1.5 or 5.5)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and fmStatusParagraph and fmStatusParagraph.SetDesc then
                local txt = tostring(RuntimeEnv.HAOTOOL_FRUIT_MASTERY_STATUS or "")
                if txt ~= "" and txt ~= lastFmRendered then
                    lastFmRendered = txt
                    pcall(function() fmStatusParagraph:SetDesc(txt) end)
                end
            end
        end
    end)

    FruitMasterySection:AddToggle("AutoFarmFruitMasteryToggle", {
        Title = "🍎 Tự động Farm Level Trái (Đánh gần chết -> Chiêu Trái kết liễu)",
        Description = "Dùng Cận chiến/Kiếm đánh gom quái về ngưỡng máu tử, tự khóa đánh thường, đổi sang Trái Ác Quỷ xoay hướng & tung chiêu Z/X/C/V/F kết liễu để dồn 100% điểm Thông thạo vào Trái!",
        Default = _G.AutoFarmFruitMastery,
        Callback = function(v)
            _G.AutoFarmFruitMastery = v
            RuntimeEnv._modeCacheAt = 0
            if v and not changingCoreFarmMode then
                changingCoreFarmMode = true
                disableOtherCoreFarm("AutoFarmLevel", "AutoFarmLevel")
                disableOtherCoreFarm("AutoFarmMastery", "AutoFarmMastery")
                changingCoreFarmMode = false
            end
            if v then
                acceptedQuestSignature = nil
                if QuestTracker and QuestTracker.Reset then QuestTracker.Reset() end
                if _G.AutoKen or _G.AutoObsV2 then activateObservation(true) end
                notify("🍎 Farm Thông Thạo Trái", string.format("Đã bật: đánh rút máu tới ≤ %d%% bằng %s rồi chuyển Trái tung chiêu kết liễu!", tonumber(_G.FruitMasteryHpPct) or 25, tostring(_G.FruitMasteryPrepWeapon or "Melee")), 6)
            else
                RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
                if not _G.AutoFarmLevel and not _G.AutoFarmMastery and not _G.AutoFarmBoss and not _G.AutoFarmSeaBeast then
                    stopFarmMovement()
                end
            end
        end,
    })

    FruitMasterySection:AddToggle("FruitFinisherUniversalToggle", {
        Title = "⚡ Kết liễu bằng Chiêu Trái cho MỌI chế độ Farm (Xương / Level / Boss / Cake)",
        Description = "Bật nút này khi đang bật Tự động kiếm Xương, Farm Level, Săn Boss hoặc Cake Prince: hệ thống tự rút máu bằng vũ khí thường rồi đổi sang Trái dùng chiêu Z/X/C/V/F kết liễu để vừa farm Xương/Level vừa cày Thông thạo Trái!",
        Default = _G.FruitFinisherUniversal,
        Callback = function(v)
            _G.FruitFinisherUniversal = v
            if not v then
                RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
            else
                notify("⚡ Combo Farm + Level Trái", string.format("Đã bật Kết liễu Trái toàn cục (≤ %d%% HP)! Có thể bật chung với Farm Xương, Farm Level hoặc Săn Boss.", tonumber(_G.FruitMasteryHpPct) or 25), 6)
            end
        end,
    })

    FruitMasterySection:AddSlider("FruitMasteryHpPctSlider", {
        Title = "🩸 Ngưỡng máu tử chuyển sang Trái kết liễu (%)",
        Description = "Tự đo sát thương 1 đòn Melee/Kiếm để không bao giờ đánh lố giết mất quái; kéo lên 100% để dùng thẳng chiêu Trái từ đầu (rất tiện cho Portal/trái yếu).",
        Min = 10,
        Max = 100,
        Default = _G.FruitMasteryHpPct,
        Rounding = 0,
        Callback = function(v) _G.FruitMasteryHpPct = v end,
    })

    local prepLabels = { "Cận chiến (Melee)", "Kiếm (Sword)" }
    local prepToVal = { ["Cận chiến (Melee)"] = "Melee", ["Kiếm (Sword)"] = "Sword" }
    local valToPrep = { Melee = "Cận chiến (Melee)", Sword = "Kiếm (Sword)" }
    FruitMasterySection:AddDropdown("FruitMasteryPrepWeaponDrop", {
        Title = "⚔️ Vũ khí đánh rút máu ban đầu",
        Values = prepLabels,
        Default = valToPrep[_G.FruitMasteryPrepWeapon] or prepLabels[1],
        Callback = function(v) _G.FruitMasteryPrepWeapon = prepToVal[v] or "Melee" end,
    })

    local fmModeLabels = {
        "Theo Nhiệm Vụ theo cấp (Nhiều EXP nhất)",
        "Lâu đài ma — Vừa Farm Xương vừa Farm Trái (Biển 3)",
        "Quái gần nhân vật (Bãi đang đứng)",
    }
    local fmModeToVal = {
        ["Theo Nhiệm Vụ theo cấp (Nhiều EXP nhất)"] = "Quest",
        ["Lâu đài ma — Vừa Farm Xương vừa Farm Trái (Biển 3)"] = "Bone",
        ["Quái gần nhân vật (Bãi đang đứng)"] = "Nearest",
    }
    local valToFmMode = { Quest = fmModeLabels[1], Bone = fmModeLabels[2], Nearest = fmModeLabels[3] }
    FruitMasterySection:AddDropdown("FruitMasteryModeDrop", {
        Title = "📍 Chế độ chọn bãi quái",
        Values = fmModeLabels,
        Default = valToFmMode[_G.FruitMasteryMode] or fmModeLabels[1],
        Callback = function(v) _G.FruitMasteryMode = fmModeToVal[v] or "Quest" end,
    })

    FruitMasterySection:AddToggle("FruitMasterySkillZToggle", {
        Title = "✨ Dùng chiêu [Z] của Trái để kết liễu",
        Default = _G.FruitMasterySkillZ,
        Callback = function(v) _G.FruitMasterySkillZ = v end,
    })
    FruitMasterySection:AddToggle("FruitMasterySkillXToggle", {
        Title = "✨ Dùng chiêu [X] của Trái để kết liễu",
        Default = _G.FruitMasterySkillX,
        Callback = function(v) _G.FruitMasterySkillX = v end,
    })
    FruitMasterySection:AddToggle("FruitMasterySkillCToggle", {
        Title = "✨ Dùng chiêu [C] của Trái để kết liễu",
        Default = _G.FruitMasterySkillC,
        Callback = function(v) _G.FruitMasterySkillC = v end,
    })
    FruitMasterySection:AddToggle("FruitMasterySkillVToggle", {
        Title = "✨ Dùng chiêu [V] của Trái để kết liễu",
        Default = _G.FruitMasterySkillV,
        Callback = function(v) _G.FruitMasterySkillV = v end,
    })
    FruitMasterySection:AddToggle("FruitMasterySkillFToggle", {
        Title = "💨 Dùng thêm chiêu [F] của Trái (Tắt mặc định tránh bay lệch bãi)",
        Default = _G.FruitMasterySkillF,
        Callback = function(v) _G.FruitMasterySkillF = v end,
    })
    FruitMasterySection:AddToggle("FruitMasteryAllowM1Toggle", {
        Title = "👊 Cho phép đánh thường M1 của Trái khi chờ hồi chiêu",
        Description = "Rất hữu ích cho trái có M1 như Băng (Ice), Ánh Sáng (Light), Kitsune, T-Rex, Gas, Dragon, Buddha...",
        Default = _G.FruitMasteryAllowM1,
        Callback = function(v) _G.FruitMasteryAllowM1 = v end,
    })
end

FarmCoreSection:AddDropdown("SelectWeaponDrop", {
    Title = "Chọn vũ khí để đánh",
    Values = weaponLabels,
    Default = weaponValueToLabel[_G.SelectWeapon] or weaponLabels[1],
    Callback = function(v) _G.SelectWeapon = weaponLabelToValue[v] or _G.SelectWeapon end,
})

FarmCoreSection:AddDropdown("FarmMethodDrop", {
    Title = "Phương thức luyện cấp",
    Values = farmMethodLabels,
    Default = farmMethodValueToLabel[_G.FarmMethod] or farmMethodLabels[1],
    Callback = function(v) _G.FarmMethod = farmMethodLabelToValue[v] or _G.FarmMethod end,
})

local currentEnemyNames = getEnemyList()
if _G.SelectedMob == "" and currentEnemyNames[1] ~= "(Không có quái)" then
    _G.SelectedMob = currentEnemyNames[1]
end
FarmCoreSection:AddDropdown("SelectedMobDrop", {
    Title = "Chọn quái (khi dùng Quái đã chọn)",
    Values = currentEnemyNames,
    Default = (_G.SelectedMob ~= "" and _G.SelectedMob or 1),
    Callback = function(v) _G.SelectedMob = v end,
})

local FarmPositionSection = UITabs.Combat:AddSection("⚙️ Tốc độ đánh, Gom quái & Kỹ năng")

FarmPositionSection:AddSlider("FarmHeightSlider", {
    Title = "Độ cao so với quái (Boss tự +8)",
    Description = "Mặc định 24 studs (quái không đánh tới, mình đánh trúng 100%). Khi gặp Boss hệ thống tự nâng lên ≥ 32 studs để né đòn Boss.",
    Min = 10,
    Max = 45,
    Default = _G.FarmHeight,
    Rounding = 0,
    Callback = function(v) _G.FarmHeight = v end,
})

FarmPositionSection:AddSlider("FarmDistanceSlider", {
    Title = "Khoảng cách trước / sau",
    Description = "0 là ngay trên quái; tăng để lùi ra sau.",
    Min = 0,
    Max = 25,
    Default = _G.FarmDistance,
    Rounding = 0,
    Callback = function(v) _G.FarmDistance = v end,
})

FarmPositionSection:AddToggle("HoldFarmPositionToggle", {
    Title = "Giữ vị trí khi đánh",
    Description = "Ngăn nhân vật vừa đánh vừa chạy hoặc giật quanh quái.",
    Default = _G.HoldFarmPosition,
    Callback = function(v) _G.HoldFarmPosition = v end,
})

FarmPositionSection:AddToggle("FreezeTargetToggle", {
    Title = "Khóa di chuyển của quái",
    Description = "Giữ mục tiêu đứng yên trong lúc đánh.",
    Default = _G.FreezeTarget,
    Callback = function(v)
        _G.FreezeTarget = v
        if not v then restoreFrozenMobs() end
    end,
})

FarmPositionSection:AddToggle("SafetyModeToggle", {
    Title = "Giới hạn hoạt động",
    Description = "Giới hạn tốc độ, vùng đánh và phạm vi gom quái để giảm thao tác quá nhanh.",
    Default = _G.SafetyMode,
    Callback = function(v)
        _G.SafetyMode = v
        notify(
            v and "Đã bật giới hạn an toàn" or "Đã tắt giới hạn an toàn",
            v and "Tốc độ tối thiểu 0.05, hitbox tối đa 18, gom quái tối đa 350."
                or "Tốc độ và phạm vi cao hơn có thể làm tăng rủi ro.",
            5
        )
    end,
})

FarmPositionSection:AddToggle("BackgroundAttackToggle", {
    Title = "Đánh nền, không chiếm chuột",
    Description = "Ưu tiên bộ điều khiển chiến đấu của game và tự dùng phương án dự phòng khi cần.",
    Default = _G.BackgroundAttack,
    Callback = function(v) _G.BackgroundAttack = v end,
})

FarmPositionSection:AddToggle("NoAttackAnimationToggle", {
    Title = "Ẩn hoạt ảnh đánh thường",
    Description = "Ẩn chuyển động đấm/chém nhưng không dừng mốc sát thương; tạm nhường khi dùng kỹ năng.",
    Default = _G.NoAttackAnimation,
    Callback = function(v)
        _G.NoAttackAnimation = v
        if not v then restoreAttackAnimationWeights() end
    end,
})

FarmPositionSection:AddSlider("AttackDelaySlider", {
    Title = "Độ trễ đánh thường",
    Description = "Thấp hơn sẽ nhanh hơn; khi giới hạn an toàn bật, mức thực tế không thấp hơn 0.05.",
    Min = 0.01,
    Max = 0.50,
    Default = _G.AttackDelay,
    Rounding = 2,
    Callback = function(v) _G.AttackDelay = v end,
})

FarmPositionSection:AddSlider("HitboxSizeSlider", {
    Title = "Kích thước vùng tiếp xúc",
    Min = 2,
    Max = 30,
    Default = _G.HitboxSize,
    Rounding = 0,
    Callback = function(v) _G.HitboxSize = v end,
})

FarmPositionSection:AddToggle("BringMobToggle", {
    Title = "Gom quái cùng loại",
    Description = "Kéo các quái cùng tên về mục tiêu đang đánh.",
    Default = _G.BringMob,
    Callback = function(v)
        _G.BringMob = v
        if not v then restoreFrozenMobs() end
    end,
})

FarmPositionSection:AddSlider("BringRadiusSlider", {
    Title = "Bán kính gom quái",
    Min = 50,
    Max = 1000,
    Default = _G.BringRadius,
    Rounding = 0,
    Callback = function(v) _G.BringRadius = v end,
})

FarmPositionSection:AddToggle("AutoSkillToggle", {
    Title = "Tự dùng kỹ năng Z, X, C, V",
    Description = "Dùng lần lượt các kỹ năng khi đang giữ vị trí.",
    Default = _G.AutoSkill,
    Callback = function(v) _G.AutoSkill = v end,
})

FarmPositionSection:AddSlider("SkillCDSlider", {
    Title = "Hồi chiêu kỹ năng",
    Min = 0.5,
    Max = 5,
    Default = _G.SkillCooldown,
    Rounding = 1,
    Callback = function(v) _G.SkillCooldown = v end,
})

local FarmResourceSection = FarmTab:AddSection("📦 Tài nguyên & Haki Quan Sát")

FarmResourceSection:AddToggle("AutoFarmObs", {
    Title = "Tự động luyện Haki quan sát",
    Description = "Tự bay tới bãi quái chuẩn (Shanda / quái có Aura xuyên Logia), bật Haki Quan Sát cho quái đánh để cày né, hết né tự bay cao hồi 16s.",
    Default = _G.AutoFarmObs,
    Callback = function(v)
        _G.AutoFarmObs = v
        ObsTrainer.Reset()
        stopFarmMovement()
        if v then
            activateObservation(true)
            notify("👁️ Luyện Haki Quan Sát", "Đã bắt đầu tự động bay tới bãi quái, dụ đòn tăng né và tự bay cao hồi né khi cạn.", 6)
        else
            notify("👁️ Luyện Haki Quan Sát", "Đã dừng luyện Haki Quan Sát.", 4)
        end
    end,
})

FarmResourceSection:AddToggle("AutoFarmBone", {
    Title = "Tự động kiếm Xương",
    Description = "Tự động đánh quái tại Lâu đài ma (Haunted Castle — Biển 3) để tích Xương; kết hợp mượt với Tự động Random Xương bên dưới.",
    Default = _G.AutoFarmBone,
    Callback = function(v) _G.AutoFarmBone = v end,
})

do
    local boneStatusParagraph = FarmResourceSection:AddParagraph({
        Title = "🦴 Trạng thái Xương & Death King (Biển 3)",
        Content = tostring(RuntimeEnv.HAOTOOL_BONE_STATUS or "Sẵn sàng kiểm tra số Xương & lượt quay Death King"),
    })

    local lastBoneRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 3.0 or 6.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and boneStatusParagraph and boneStatusParagraph.SetDesc then
                local br = RuntimeEnv.HAOTOOL_BONE_RANDOMIZER
                local txt = (br and br.GetStatus and br.GetStatus()) or tostring(RuntimeEnv.HAOTOOL_BONE_STATUS or "")
                if txt ~= "" and txt ~= lastBoneRendered then
                    lastBoneRendered = txt
                    pcall(function() boneStatusParagraph:SetDesc(txt) end)
                end
            end
        end
    end)

    FarmResourceSection:AddToggle("AutoRandomBoneToggle", {
        Title = "🎲 Tự động Random Xương (Death King)",
        Description = "Tự quay Random Surprise (50 Xương/lượt, tối đa 10 lượt/2 giờ) tại Biển 3 song song khi đang farm. Tự tránh spam khi hết lượt & tự báo Fire Essence / Hallow Essence / Beli / Fragments.",
        Default = _G.AutoRandomBone,
        Callback = function(v)
            _G.AutoRandomBone = v
            local br = RuntimeEnv.HAOTOOL_BONE_RANDOMIZER
            if v then
                if br and br.ResetCooldown then br.ResetCooldown() end
                task.spawn(function()
                    if br and br.CheckStatus then
                        br.CheckStatus(true)
                    end
                end)
            else
                notify("🎲 Tự động Random Xương", "Đã tắt tự động Random Xương.", 4)
            end
        end,
    })

    FarmResourceSection:AddButton({
        Title = "🎲 Random Xương ngay (1 lượt — 50 Xương)",
        Description = "Quay ngay 1 lượt Random Surprise tại Death King (Biển 3) và hiển thị phần thưởng.",
        Callback = function()
            task.spawn(function()
                local br = RuntimeEnv.HAOTOOL_BONE_RANDOMIZER
                if br and br.RollOnce then
                    br.ResetCooldown()
                    br.RollOnce(true, false)
                    if boneStatusParagraph and boneStatusParagraph.SetDesc and br.GetStatus then
                        pcall(function() boneStatusParagraph:SetDesc(br.GetStatus()) end)
                    end
                end
            end)
        end,
    })

    FarmResourceSection:AddButton({
        Title = "🔥 Xả hết Xương đang có (Tối đa 10 lượt)",
        Description = "Tự động quay liên tiếp toàn bộ Xương hiện có cho tới khi hết Xương hoặc hết 10/10 lượt 2 giờ.",
        Callback = function()
            task.spawn(function()
                local br = RuntimeEnv.HAOTOOL_BONE_RANDOMIZER
                if br and br.RollAllNow then
                    br.RollAllNow()
                    if boneStatusParagraph and boneStatusParagraph.SetDesc and br.GetStatus then
                        pcall(function() boneStatusParagraph:SetDesc(br.GetStatus()) end)
                    end
                end
            end)
        end,
    })

    FarmResourceSection:AddButton({
        Title = "🦴 Kiểm tra số Xương & lượt quay Death King",
        Description = "Cập nhật chính xác số Xương đang có, số lượt còn lại (/10) và thời gian hồi chiêu.",
        Callback = function()
            task.spawn(function()
                local br = RuntimeEnv.HAOTOOL_BONE_RANDOMIZER
                if br and br.CheckStatus then
                    br.CheckStatus(true)
                    if boneStatusParagraph and boneStatusParagraph.SetDesc and br.GetStatus then
                        pcall(function() boneStatusParagraph:SetDesc(br.GetStatus()) end)
                    end
                end
            end)
        end,
    })

    local specialItemParagraph = FarmResourceSection:AddParagraph({
        Title = "✨ Vật phẩm Mở Boss & Mở Võ đang giữ (Hallow / Fire Essence, Fist, Chalice, Keys)",
        Content = (RuntimeEnv.HAOTOOL_SPECIAL_ITEMS and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetStatus and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetStatus())
            or "Đang kiểm tra túi vật phẩm mở Boss / Mở Võ...",
    })

    local lastSpecialRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 2.5 or 6.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and specialItemParagraph and specialItemParagraph.SetDesc then
                local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
                local txt = (sp and sp.GetStatus and sp.GetStatus()) or ""
                if txt ~= "" and txt ~= lastSpecialRendered then
                    lastSpecialRendered = txt
                    pcall(function() specialItemParagraph:SetDesc(txt) end)
                end
            end
        end
    end)

    FarmResourceSection:AddToggle("AutoSummonBossItemsToggle", {
        Title = "👻 Tự động dùng Vật phẩm mở & đánh Boss",
        Description = "Tự ưu tiên dùng Hallow Essence (Tinh Chất Linh Thiêng -> Soul Reaper), Fist of Darkness (-> Darkbeard), God's/Sweet Chalice (-> rip_indra / Dough King) và đánh hạ Boss ngay.",
        Default = _G.AutoSummonBossItems,
        Callback = function(v)
            _G.AutoSummonBossItems = v
            local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
            if v then
                if sp and sp.ClearBackoff then sp.ClearBackoff() end
                RuntimeEnv._modeCacheAt = 0
                notify("👻 Auto Vật Phẩm Mở Boss", "Đã bật: vừa có Hallow Essence / Fist of Darkness / Chalice sẽ tự mang triệu hồi & đánh hạ Boss!", 6)
            else
                if sp and sp.StopOneShot then sp.StopOneShot() end
                stopFarmMovement()
            end
        end,
    })

    FarmResourceSection:AddToggle("AutoUnlockMeleeItemsToggle", {
        Title = "🔥 Tự động nộp Vật phẩm mở Võ (Melee)",
        Description = "Vừa có Fire Essence (Tinh Chất Lửa -> Uzoth mở Dragon Talon), Water Key (-> Daigrock mở Sharkman Karate) hoặc Library Key (-> Ice Castle mở Death Step) sẽ tự bay nộp ngay để không bị mất!",
        Default = _G.AutoUnlockMeleeItems,
        Callback = function(v)
            _G.AutoUnlockMeleeItems = v
            local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
            if v then
                if sp and sp.ClearBackoff then sp.ClearBackoff() end
                RuntimeEnv._modeCacheAt = 0
                notify("🔥 Auto Nộp Vật Phẩm Mở Võ", "Đã bật: vừa quay/nhặt ra Fire Essence / Water Key / Library Key sẽ tự bay nộp mở khóa Võ ngay!", 6)
            else
                if sp and sp.StopOneShot then sp.StopOneShot() end
                stopFarmMovement()
            end
        end,
    })

    FarmResourceSection:AddButton({
        Title = "👻 Dùng Hallow Essence triệu hồi & đánh Soul Reaper ngay",
        Description = "Dùng ngay Tinh Chất Linh Thiêng (Hallow Essence) đang giữ tại Bệ thờ Haunted Castle rồi tự đánh Boss Soul Reaper.",
        Callback = function()
            task.spawn(function()
                local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
                if sp and sp.RunOneShot then sp.RunOneShot("hallow") end
            end)
        end,
    })

    FarmResourceSection:AddButton({
        Title = "🔥 Nộp Fire Essence cho Uzoth (Mở Dragon Talon) ngay",
        Description = "Bay thẳng tới Uzoth (Hydra Island — Dragon Dojo) nộp Tinh Chất Lửa mở khóa vĩnh viễn Võ Dragon Talon.",
        Callback = function()
            task.spawn(function()
                local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
                if sp and sp.RunOneShot then sp.RunOneShot("fire") end
            end)
        end,
    })

    FarmResourceSection:AddButton({
        Title = "⚡ Tự động kích hoạt vật phẩm Boss / Mở Võ đang cầm",
        Description = "Quét túi (Hallow/Fire Essence, Fist of Darkness, Chalice, Water/Library Key) và tự bay đi kích hoạt ngay 1 lượt.",
        Callback = function()
            task.spawn(function()
                local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
                if sp and sp.RunOneShot then sp.RunOneShot("any") end
            end)
        end,
    })
end

FarmResourceSection:AddToggle("AutoFarmFragment", {
    Title = "Tự động kiếm Mảnh qua đột kích",
    Description = "Mua chip, bắt đầu đột kích và đánh quái để nhận Mảnh.",
    Default = _G.AutoFarmFragment,
    Callback = function(v)
        _G.AutoFarmFragment = v
        if v then
            if type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
                RuntimeEnv.HAOTOOL_RESET_RAID_FN()
            end
        else
            stopFarmMovement()
        end
    end,
})

FarmResourceSection:AddToggle("AutoFarmChest", {
    Title = "Tự động nhặt Rương",
    Description = "Tự động tìm và mở rương",
    Default = _G.AutoFarmChest,
    Callback = function(v) _G.AutoFarmChest = v end,
})

local FarmBossSection = UITabs.BossEvent:AddSection("👑 Săn Boss, Quái biển & Nhà máy")

refreshBossCache()
if #currentBossNames > 0 and (_G.SelectedBoss == "" or not table.find(currentBossNames, _G.SelectedBoss)) then
    _G.SelectedBoss = currentBossNames[1]
end

bossStatusParagraph = FarmBossSection:AddParagraph({
    Title = "Trạng thái Trùm trong máy chủ",
    Content = bossStatusSummary,
})

FarmBossSection:AddToggle("AutoFarmBoss", {
    Title = "Tự động đánh Trùm",
    Description = "Tự động tìm và đánh Trùm được chọn",
    Default = _G.AutoFarmBoss,
    Callback = function(v)
        _G.AutoFarmBoss = v
        if not v and not _G.AutoFarmLevel and not _G.AutoFarmMastery
            and not _G.AutoFarmSeaBeast then
            stopFarmMovement()
        end
    end,
})

FarmBossSection:AddDropdown("SelectedBossDrop", {
    Title = "Chọn Trùm",
    Values = bossStatusLabels,
    Default = bossNameToStatusLabel[_G.SelectedBoss] or bossStatusLabels[1],
    Callback = function(v)
        _G.SelectedBoss = bossStatusLabelToName[v] or _G.SelectedBoss
    end,
})

refreshBossInterface = function(showNotice)
    local previousSignature = bossStatusSignature
    refreshBossCache()
    if not showNotice and previousSignature == bossStatusSignature then return end

    if #currentBossNames > 0 and not table.find(currentBossNames, _G.SelectedBoss) then
        _G.SelectedBoss = currentBossNames[1]
    end
    if #currentBossNames > 0 and not table.find(currentBossNames, _G.SelectedBossTP) then
        _G.SelectedBossTP = currentBossNames[1]
    end

    local selectedByOption = {
        SelectedBossDrop = _G.SelectedBoss,
        BossTPDrop = _G.SelectedBossTP,
    }
    for optionId, selectedName in pairs(selectedByOption) do
        local option = Fluent.Options and Fluent.Options[optionId]
        if option then
            pcall(function() option:SetValues(bossStatusLabels) end)
            local selectedLabel = bossNameToStatusLabel[selectedName] or bossStatusLabels[1]
            if selectedLabel and option.SetValue then
                pcall(function() option:SetValue(selectedLabel) end)
            end
        end
    end

    if bossStatusParagraph and bossStatusParagraph.SetDesc then
        pcall(function() bossStatusParagraph:SetDesc(bossStatusSummary) end)
    end
    if showNotice then
        notify("Danh sách Trùm", "Đã cập nhật trạng thái " .. #currentBossNames .. " Trùm.", 3)
    end
end

FarmBossSection:AddButton({
    Title = "Làm mới danh sách Trùm",
    Description = "Cập nhật ngay trạng thái đang xuất hiện hoặc chưa xuất hiện.",
    Callback = function() refreshBossInterface(true) end,
})
FarmBossSection:AddToggle("AutoFarmSeaBeast", {
    Title = "🐉 Tự động săn Quái biển & Hải tặc biển",
    Description = "Tự động đánh Sea Beast, Terrorshark, Shark, Piranha và Tàu Hải Tặc Biển (Biển 2 & Biển 3).",
    Default = _G.AutoFarmSeaBeast,
    Callback = function(v)
        _G.AutoFarmSeaBeast = v
        if not v and not _G.AutoFarmLevel and not _G.AutoFarmMastery
            and not _G.AutoFarmBoss and not _G.AutoFactory then
            stopFarmMovement()
        end
    end,
})

FarmBossSection:AddToggle("AutoFactory", {
    Title = "Tự động đánh Nhà Máy (Sea 2)",
    Description = "Tự động bay đến khu vực Nhà Máy và phá hủy Lõi (Core) khi sự kiện mở ra.",
    Default = _G.AutoFactory,
    Callback = function(v)
        _G.AutoFactory = v
        if not v and not _G.AutoFarmLevel and not _G.AutoFarmMastery
            and not _G.AutoFarmBoss and not _G.AutoFarmSeaBeast then
            stopFarmMovement()
        end
    end,
})

do
    local SeaHuntSection = UITabs.BossEvent:AddSection("🌊 Săn Biển, Đảo Bí Ẩn, Kitsune, Tiền Sử & Sea Beast (Update 30)")
    local sh = RuntimeEnv.HAOTOOL_SEA_HUNT
    local dangerLabels = (sh and sh.GetDangerLabels and sh.GetDangerLabels()) or {
        "Danger 6 (??? — Mirage / Kitsune / Tiền Sử / Leviathan)",
    }
    local boatLabels = (sh and sh.GetBoatOptions and sh.GetBoatOptions()) or { "Guardian", "Miracle", "Dinghy" }

    local seaRadarParagraph = SeaHuntSection:AddParagraph({
        Title = "📡 Radar Biển & Đảo Đặc Biệt (Trực tiếp)",
        Content = (sh and sh.GetLiveRadarSummary and sh.GetLiveRadarSummary()) or "Đang quét Đảo Bí Ẩn / Kitsune / Tiền Sử / Sea Beast...",
    })

    local lastSeaRadarRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 2.5 or 6.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and seaRadarParagraph and seaRadarParagraph.SetDesc
                and RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.GetLiveRadarSummary then
                local txt = RuntimeEnv.HAOTOOL_SEA_HUNT.GetLiveRadarSummary()
                if txt ~= lastSeaRadarRendered then
                    lastSeaRadarRendered = txt
                    pcall(function() seaRadarParagraph:SetDesc(txt) end)
                end
            end
        end
    end)

    SeaHuntSection:AddToggle("AutoSailSeaEventToggle", {
        Title = "⛵ Tự lái thuyền Săn Biển (Sea Events — Biển 2 & Biển 3)",
        Description = "Tự bay về bến Tiki Outpost mua & lên thuyền, lướt êm trên sóng ra đúng vùng Danger 1–6 (né đá/sét Rough Sea), tự xử lý Sea Beast / Terrorshark / Piranha / Tàu Hải Tặc & tự lên lại thuyền!",
        Default = _G.AutoSailSeaEvent,
        Callback = function(v)
            _G.AutoSailSeaEvent = v
            RuntimeEnv._modeCacheAt = 0
            if not v then
                stopFarmMovement()
            else
                notify("⛵ Săn Biển Update 30", "Đã bật tự mua thuyền, tiến ra " .. tostring(_G.SeaDangerLevel) .. " và tự săn toàn bộ sự kiện biển đã chọn!", 6)
            end
        end,
    })

    SeaHuntSection:AddDropdown("SeaDangerLevelDrop", {
        Title = "🌊 Chọn vùng Sea Danger Level (Biển 3)",
        Description = "Danger 6 (???) xuất hiện đầy đủ Mirage Island, Kitsune Island, Đảo Tiền Sử (Volcano), Frozen Dimension, Terrorshark & Rumbling Waters.",
        Values = dangerLabels,
        Default = _G.SeaDangerLevel,
        Callback = function(v) _G.SeaDangerLevel = v end,
    })

    SeaHuntSection:AddDropdown("SelectedBoatNameDrop", {
        Title = "🚤 Chọn loại Thuyền tự mua tại bến",
        Description = "Nếu chưa sở hữu thuyền đã chọn, hệ thống tự động dự phòng xuống Guardian / PirateBrigade / Dinghy miễn phí.",
        Values = boatLabels,
        Default = _G.SelectedBoatName,
        Callback = function(v) _G.SelectedBoatName = v end,
    })

    SeaHuntSection:AddSlider("SeaBoatSpeedSlider", {
        Title = "⚡ Tốc độ lướt thuyền (studs/s)",
        Description = "Mặc định 220 studs/s — vừa nhanh vừa an toàn chống kéo lùi trên mặt biển.",
        Min = 100,
        Max = 350,
        Default = _G.SeaBoatSpeed,
        Rounding = 0,
        Callback = function(v) _G.SeaBoatSpeed = v end,
    })

    SeaHuntSection:AddToggle("AutoHuntSeaBeastToggle", {
        Title = "🐉 Tự săn Sea Beast & Rumbling Waters (Tự xoay chiêu Z/X/C/V)",
        Description = "Tự bay cao né tia nước và xoay kỹ năng Z/X/C/V các vũ khí để hạ nhanh Sea Beast (vì Sea Beast không nhận sát thương M1).",
        Default = _G.AutoHuntSeaBeast,
        Callback = function(v) _G.AutoHuntSeaBeast = v end,
    })

    SeaHuntSection:AddToggle("AutoHuntTerrorsharkToggle", {
        Title = "🦈 Tự săn Terrorshark (Cá Mập Kinh Hoàng / Shark Anchor)",
        Description = "Ưu tiên bay lên trên mặt nước né đòn và hạ gục ngay khi Terrorshark xuất hiện.",
        Default = _G.AutoHuntTerrorshark,
        Callback = function(v) _G.AutoHuntTerrorshark = v end,
    })

    SeaHuntSection:AddToggle("AutoHuntSeaMobsToggle", {
        Title = "🐟 Tự diệt Piranha / Shark / Fish Crew bảo vệ thuyền",
        Description = "Xử lý ngay đàn Piranha & Cá mập tránh cắn vỡ thuyền giữa biển.",
        Default = _G.AutoHuntSeaMobs,
        Callback = function(v) _G.AutoHuntSeaMobs = v end,
    })

    SeaHuntSection:AddToggle("AutoHuntShipRaidToggle", {
        Title = "🏴‍☠️ Tự đánh Tàu Hải Tặc Biển & Tàu Ma (Ghost Ship)",
        Description = "Hạ gục Pirate Brigade, Pirate Grand Brigade và Haunted/Ghost Ship rơi Trái & Mảnh.",
        Default = _G.AutoHuntShipRaid,
        Callback = function(v) _G.AutoHuntShipRaid = v end,
    })

    SeaHuntSection:AddToggle("AutoMirageIslandToggle", {
        Title = "🏝️ Tự săn Đảo Bí Ẩn (Mirage Island + Advanced Fruit Dealer)",
        Description = "Vừa phát hiện Đảo Bí Ẩn (Mirage) sẽ tự bay tới đảo, dọn Rương và tìm Advanced Fruit Dealer (kết hợp tốt với Auto Blue Gear ở Tab 06).",
        Default = _G.AutoMirageIsland,
        Callback = function(v)
            _G.AutoMirageIsland = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    SeaHuntSection:AddToggle("AutoMirageChestToggle", {
        Title = "💰 Tự nhặt toàn bộ Rương trên Đảo Bí Ẩn (Mirage)",
        Description = "Tự động bay nhặt toàn bộ Rương Fragment/Beli khi đang ở trên Đảo Bí Ẩn.",
        Default = _G.AutoMirageChest,
        Callback = function(v) _G.AutoMirageChest = v end,
    })

    SeaHuntSection:AddToggle("AutoKitsuneIslandToggle", {
        Title = "🦊 Tự săn Đảo Kitsune (Gom Azure Embers + Đền Kitsune)",
        Description = "Vừa phát hiện Kitsune Island sẽ bay tới Đền Kitsune, kích hoạt và tự bay gom toàn bộ đốm lửa xanh Azure Embers.",
        Default = _G.AutoKitsuneIsland,
        Callback = function(v)
            _G.AutoKitsuneIsland = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    SeaHuntSection:AddToggle("AutoPrehistoricIslandToggle", {
        Title = "🌋 Tự săn Đảo Tiền Sử (Volcano + Bịt khe Lava + Lava Golem + Trứng Rồng)",
        Description = "Update 24–30: tự tới Đảo Tiền Sử kích hoạt Volcano Skull, bịt khe dung nham giảm áp suất, diệt Lava Golem bảo vệ Di tích và nhặt Dragon Egg / Xương Khủng Long!",
        Default = _G.AutoPrehistoricIsland,
        Callback = function(v)
            _G.AutoPrehistoricIsland = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    SeaHuntSection:AddToggle("AutoFrozenDimensionToggle", {
        Title = "❄️ Tự dừng & hỗ trợ Đảo Băng Leviathan (Frozen Dimension)",
        Description = "Báo lớn và tự neo lại khi phát hiện Frozen Dimension tại Danger 6, tự hỗ trợ đánh Leviathan khi xuất hiện.",
        Default = _G.AutoFrozenDimension,
        Callback = function(v)
            _G.AutoFrozenDimension = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    SeaHuntSection:AddButton({
        Title = "🏝️ Bay thẳng tới Đảo Bí Ẩn (Mirage Island) ngay",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland("mirage")
                end
            end)
        end,
    })

    SeaHuntSection:AddButton({
        Title = "🦊 Bay thẳng tới Đảo Kitsune ngay",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland("kitsune")
                end
            end)
        end,
    })

    SeaHuntSection:AddButton({
        Title = "🌋 Bay thẳng tới Đảo Tiền Sử (Prehistoric Island) ngay",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland("prehistoric")
                end
            end)
        end,
    })

    SeaHuntSection:AddButton({
        Title = "🚤 Mua & Triệu hồi Thuyền ngay tại bến (Tiki Outpost / Biển 2)",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.SpawnBoatNow then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.SpawnBoatNow()
                end
            end)
        end,
    })
end

local FarmEventSection = UITabs.BossEvent:AddSection("⚡ Sự kiện thế giới (Auto Events)")

local eventStatusParagraph = FarmEventSection:AddParagraph({
    Title = "Trạng thái sự kiện máy chủ",
    Content = EventModule.GetSummary and EventModule.GetSummary() or "Đang quét...",
})

local lastEventSummaryRendered = nil
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(4)
        if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
            and eventStatusParagraph and eventStatusParagraph.SetDesc and EventModule.GetSummary then
            local summary = EventModule.GetSummary()
            if summary ~= lastEventSummaryRendered then
                lastEventSummaryRendered = summary
                pcall(function() eventStatusParagraph:SetDesc(summary) end)
            end
        end
    end
end)

FarmEventSection:AddButton({
    Title = "Quét lại sự kiện ngay",
    Description = "Kiểm tra Magnet Event (U30), Boss Thức Tỉnh (U30), Trăng tròn, Mirage, Kitsune, Prehistoric, Factory, Pirate Raid, Boss hiếm.",
    Callback = function()
        task.spawn(function()
            local summary = EventModule.Scan and EventModule.Scan(true) or "Không có dữ liệu."
            if eventStatusParagraph and eventStatusParagraph.SetDesc then
                pcall(function() eventStatusParagraph:SetDesc(summary) end)
            end
        end)
    end,
})

FarmEventSection:AddToggle("EventNotifierToggle", {
    Title = "Cảnh báo sự kiện tự động",
    Description = "Tự hiện thông báo khi xuất hiện Magnet Event, Boss Thức Tỉnh, Full Moon, Mirage, Kitsune, Prehistoric, Boss hiếm.",
    Default = _G.EventNotifier,
    Callback = function(v) _G.EventNotifier = v end,
})

FarmEventSection:AddToggle("AutoMagnetEventToggle", {
    Title = "Tự động săn Magnet Event (Update 30)",
    Description = "Đầu mỗi giờ (XX:00–XX:10), tự săn quái [Magnetized] / [Overcharged Magnetized] cày Magnet Tokens.",
    Default = _G.AutoMagnetEvent,
    Callback = function(v)
        _G.AutoMagnetEvent = v
        if not v then stopFarmMovement() end
    end,
})

FarmEventSection:AddToggle("AutoAwakenedBossToggle", {
    Title = "Tự động săn Boss Thức Tỉnh (Update 30)",
    Description = "Tự phát hiện và hạ Boss Thức Tỉnh theo giờ tại Biển 1 để nhận Awakened Boss Gacha.",
    Default = _G.AutoAwakenedBoss,
    Callback = function(v)
        _G.AutoAwakenedBoss = v
        if not v then stopFarmMovement() end
    end,
})

FarmEventSection:AddToggle("AutoHolidayEventToggle", {
    Title = "Tự động sự kiện theo mùa (Giáng sinh / Quà / Kẹo)",
    Description = "Tự tìm & nhặt hộp quà, kẹo, trứng, bí ngô rơi trên map và đánh quái/boss sự kiện mùa.",
    Default = _G.AutoHolidayEvent,
    Callback = function(v)
        _G.AutoHolidayEvent = v
        if not v then stopFarmMovement() end
    end,
})

FarmEventSection:AddToggle("AutoDarkbeardToggle", {
    Title = "☠️ Tự săn Râu Đen (Darkbeard) khi xuất hiện",
    Description = "Biển 2: vừa phát hiện Râu Đen (Darkbeard) spawn sẽ tự tạm dừng farm, bay thẳng tới Dark Arena tiêu diệt rồi quay lại farm tiếp.",
    Default = _G.AutoDarkbeard,
    Callback = function(v)
        _G.AutoDarkbeard = v
        if not v then stopFarmMovement() end
    end,
})

FarmEventSection:AddToggle("AutoCursedCaptainToggle", {
    Title = "👻 Tự săn Boss lấy Tộc Quỷ (Cursed Captain)",
    Description = "Biển 2: vừa thấy Cursed Captain xuất hiện sẽ tự dịch chuyển vào Cursed Ship tiêu diệt (rơi Hellfire Torch đổi tộc Ghoul) rồi quay lại farm tiếp.",
    Default = _G.AutoCursedCaptain,
    Callback = function(v)
        _G.AutoCursedCaptain = v
        if not v then stopFarmMovement() end
    end,
})

FarmEventSection:AddToggle("AutoEventBossToggle", {
    Title = "👑 Tự động săn tất cả Boss sự kiện hiếm",
    Description = "Ưu tiên đánh ngay khi xuất hiện Darkbeard, Cursed Captain, Order, rip_indra, Dough King, Cake Prince, Soul Reaper, Tyrant.",
    Default = _G.AutoEventBoss,
    Callback = function(v)
        _G.AutoEventBoss = v
        if not v then stopFarmMovement() end
    end,
})

FarmEventSection:AddToggle("AutoPirateRaidToggle", {
    Title = "🏴‍☠️ Tự động đánh Pirate Raid (Hải tặc Lâu Đài — Sea 3)",
    Description = "Tự bắt thông báo sự kiện từ mọi đảo Sea 3, bay về Castle on the Sea dọn đợt Hải tặc nhận Trái ác quỷ rồi quay lại farm.",
    Default = _G.AutoPirateRaid,
    Callback = function(v)
        _G.AutoPirateRaid = v
        if not v then stopFarmMovement() end
    end,
})

FarmEventSection:AddToggle("AutoCakePrinceToggle", {
    Title = "Tự động săn Cake Prince / Dough King (Sea 3)",
    Description = "Tự đánh quái tại Cake Land tích 500 kill và đánh ngay khi Cake Prince / Dough King xuất hiện.",
    Default = _G.AutoCakePrince,
    Callback = function(v)
        _G.AutoCakePrince = v
        if not v then stopFarmMovement() end
    end,
})

FarmEventSection:AddToggle("AutoEliteHunterToggle", {
    Title = "Tự động săn Elite Hunter (Sea 3)",
    Description = "Tự nhận nhiệm vụ Elite Hunter và hạ Diablo, Deandre, Urban (cày Yama / God's Chalice).",
    Default = _G.AutoEliteHunter,
    Callback = function(v)
        _G.AutoEliteHunter = v
        if not v then stopFarmMovement() end
    end,
})

end)

-- ==================== TAB 3: RAID ====================
local RaidTab = UITabs.Raid
runFeature("Giao diện Raid", function()

local RaidMainSection = RaidTab:AddSection("Đột kích & thức tỉnh")

RaidMainSection:AddToggle("AutoRaidToggle", {
    Title = "Tự động bắt đầu đột kích",
    Description = "Tự động mua chip (ưu tiên trái rẻ không hồi chiêu 2h), bước vào buồng và bấm nút bắt đầu đột kích",
    Default = _G.AutoRaid,
    Callback = function(v)
        _G.AutoRaid = v
        if v then
            if type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
                RuntimeEnv.HAOTOOL_RESET_RAID_FN()
            end
        elseif not _G.AutoRaidFarm and not _G.AutoFarmFragment then
            stopFarmMovement()
        end
    end,
})

RaidMainSection:AddToggle("AutoRaidFarmToggle", {
    Title = "Tự động đánh trong đột kích",
    Description = "Tự động đánh quái và chuyển đảo 1 → 5 bên trong khu đột kích",
    Default = _G.AutoRaidFarm,
    Callback = function(v)
        _G.AutoRaidFarm = v
        if v then
            if type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
                RuntimeEnv.HAOTOOL_RESET_RAID_FN()
            end
        elseif not _G.AutoFarmLevel and not _G.AutoFarmMastery
            and not _G.AutoFarmBoss and not _G.AutoFarmSeaBeast and not _G.AutoRaid then
            stopFarmMovement()
        end
    end,
})

RaidMainSection:AddDropdown("RaidChipDrop", {
    Title = "Chọn chip đột kích",
    Values = RaidChips,
    Default = _G.RaidChip,
    Callback = function(v) _G.RaidChip = v end,
})

RaidMainSection:AddToggle("UseCheapFruitForRaidToggle", {
    Title = "Ưu tiên dùng trái ít tiền để mua Chip Raid",
    Description = "Tự rút trái rẻ nhất trong túi (Rocket → Spin → Blade → Spring...) đổi Chip không hồi chiêu 2h; tuyệt đối không dùng trái ≥ 1M Beli.",
    Default = _G.UseCheapFruitForRaid,
    Callback = function(v) _G.UseCheapFruitForRaid = v end,
})

RaidMainSection:AddDropdown("RaidMaxFruitPriceDrop", {
    Title = "Giới hạn giá trái dùng để Raid",
    Description = "Chỉ lấy trái có giá nhỏ hơn hoặc bằng mức này (luôn ưu tiên trái rẻ nhất trước).",
    Values = raidPriceLabels,
    Default = raidPriceValueToLabel[tonumber(_G.RaidMaxFruitPrice)] or raidPriceLabels[3],
    Callback = function(v)
        _G.RaidMaxFruitPrice = raidPriceLabelToValue[v] or 600000
    end,
})

RaidMainSection:AddToggle("AutoAwakeningToggle", {
    Title = "Tự động thức tỉnh",
    Description = "Tự kiểm tra và thức tỉnh kỹ năng khi đang ở phòng Thức tỉnh",
    Default = _G.AutoAwakening,
    Callback = function(v) _G.AutoAwakening = v end,
})

RaidMainSection:AddButton({
    Title = "🔄 Bắt đầu đột kích ngay",
    Description = "Mua chip, vào buồng xanh và kích hoạt đột kích ngay với chip đã chọn",
    Callback = function()
        if WorldSea == 1 then
            notify("Đột kích", "Đột kích chỉ mở tại Biển 2 hoặc Biển 3.", 4)
            return
        end
        task.spawn(function()
            if type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
                RuntimeEnv.HAOTOOL_RESET_RAID_FN()
            end
            if startSelectedRaid(true) then
                notify("⚡ Đột kích", "Đã kích hoạt đột kích " .. tostring(_G.RaidChip) .. "!", 3)
            end
        end)
    end
})

local LawRaidSection = RaidTab:AddSection("Raid Law (Order — Biển 2)")

LawRaidSection:AddToggle("AutoLawRaidToggle", {
    Title = "⚡ Tự động Raid Law (Order — 1.000 Mảnh/lượt)",
    Description = "Biển 2: tự mua Law Microchip (1.000 Fragments) → bấm nút triệu hồi Order → tự hạ boss Order (cày Core Brain / Koko / Zebra Cap / Level).",
    Default = _G.AutoLawRaid,
    Callback = function(v)
        _G.AutoLawRaid = v
        if v then
            if type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
                RuntimeEnv.HAOTOOL_RESET_RAID_FN()
            end
            if WorldSea ~= 2 then
                notify("⚡ Raid Law", "Raid Law chỉ mở tại Biển 2 (Hot & Cold Lab).", 4)
            end
        else
            stopFarmMovement()
        end
    end,
})

LawRaidSection:AddButton({
    Title = "🚀 Chạy 1 lượt Raid Law (Order) ngay",
    Description = "Mua Law Microchip (1.000 Fragments) và bấm nút triệu hồi Order tại Hot & Cold.",
    Callback = function()
        task.spawn(function()
            if stepLawRaid then stepLawRaid(true) end
        end)
    end,
})

end)

-- ==================== TAB 4: FRUIT ====================
local FruitTab = UITabs.Fruit
runFeature("Giao diện Trái", function()

local FruitAutoSection = FruitTab:AddSection("Theo dõi & tự động nhặt")

FruitAutoSection:AddToggle("AutoFindFruitToggle", {
    Title = "Báo khi Trái xuất hiện",
    Description = "Thông báo khi có Trái ác quỷ xuất hiện trên bản đồ",
    Default = _G.AutoFruitFinder,
    Callback = function(v) _G.AutoFruitFinder = v end,
})

FruitAutoSection:AddToggle("AutoCollectFruitToggle", {
    Title = "Tự động nhặt Trái",
    Description = "Nếu đang dưới biển: nổi lên, ghé bờ rồi mới bay tới Trái; sau đó quay lại luyện cấp",
    Default = _G.AutoCollectFruit,
    Callback = function(v)
        local wasFruitMode = getActiveMovementMode(true) == "fruit"
        _G.AutoCollectFruit = v
        RuntimeEnv._modeCacheAt = 0
        if not v then
            activeFruitTarget = nil
            if wasFruitMode then stopFarmMovement() end
        end
    end,
})

FruitAutoSection:AddToggle("AutoStoreFruitToggle", {
    Title = "Tự động cất Trái ác quỷ vào túi",
    Description = "Tự cất trái đang giữ và trái vừa tự nhặt vào túi; nếu đã có trong túi sẽ báo 1 lần và không spam cất lại.",
    Default = _G.AutoStoreFruit,
    Callback = function(v)
        _G.AutoStoreFruit = v
        if v and FruitStorage and FruitStorage.StoreNow then
            task.spawn(function() FruitStorage.StoreNow(false) end)
        end
    end,
})

FruitAutoSection:AddToggle("FruitESPToggle", {
    Title = "Đánh dấu Trái ác quỷ (Toàn bản đồ)",
    Description = "Hiển thị vị trí mọi Trái ác quỷ trên toàn bản đồ không giới hạn khoảng cách",
    Default = _G.FruitESP,
    Callback = function(v)
        _G.FruitESP = v
        if not v then clearESPKind("fruit") end
    end,
})

FruitAutoSection:AddToggle("AutoGachaToggle", {
    Title = "Tự động random Trái (mỗi 2 giờ)",
    Description = "Tự động kiểm tra Lv 50+, Beli & hồi chiêu 2 giờ; random thành công sẽ tự cất kho.",
    Default = _G.AutoGachaFruit,
    Callback = function(v) _G.AutoGachaFruit = v end,
})

local FruitActionSection = FruitTab:AddSection("Thao tác nhanh")

FruitActionSection:AddButton({
    Title = "Kiểm tra và cất trái đang giữ",
    Description = "Cất trái chưa có trong kho; trái trùng sẽ được giữ ngoài tay.",
    Callback = function()
        task.spawn(function()
            local stored, duplicates, failed = FruitStorage.StoreNow(true)
            notify(
                "Kiểm tra kho trái",
                string.format("Đã cất %d • Trùng %d • Lỗi %d\n%s",
                    stored, duplicates, failed, FruitStorage.GetStatus()),
                6
            )
        end)
    end,
})

FruitActionSection:AddButton({
    Title = "Random Trái ngẫu nhiên ngay (Gacha)",
    Description = "Kiểm tra Lv 50+, Beli, hồi chiêu 2 giờ; tự báo tên Trái vừa quay ra và tự cất kho.",
    Callback = function()
        task.spawn(function()
            if FruitStorage and FruitStorage.RollGacha then
                FruitStorage.RollGacha(true)
            end
        end)
    end
})

FruitActionSection:AddButton({
    Title = "Bay tới NPC Zioles (Blox Fruit Gacha)",
    Description = "Bay thẳng tới NPC Zioles tại Biển hiện tại (Middle Town / Cafe / Mansion).",
    Callback = function()
        if FruitStorage and FruitStorage.TeleportToGacha then
            FruitStorage.TeleportToGacha()
        end
    end
})

FruitActionSection:AddButton({
    Title = "Quét trái trên toàn bản đồ",
    Description = "Quét các Trái thật đang nằm trên bản đồ (hiển thị khoảng cách & tọa độ)",
    Callback = function()
        local fruits = getSpawnedFruits(true)
        if #fruits == 0 then
            notify("🔍 Quét xong", "Không tìm thấy trái nào trên map", 3)
            return
        end
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        for index, fruit in ipairs(fruits) do
            local handle = getFruitHandle(fruit)
            local distStr = (hrp and handle) and (" [" .. math.floor((handle.Position - hrp.Position).Magnitude) .. "m]") or ""
            notify("🍎 Trái #" .. index, fruit.Name .. distStr .. " tại " .. tostring(handle and handle.Position), 5)
        end
        notify("🔍 Quét xong", "Tìm thấy " .. #fruits .. " trái!", 3)
    end
})


local FruitShopSection = FruitTab:AddSection("🛒 Cửa hàng Trái Ác Quỷ (Stock trực tiếp)")

local selectedStockFruitLabel = ""
local stockLabelToEntry = {}
local pendingStockBuyLabel = nil
local pendingStockBuyUntil = 0
local fruitStockParagraph = FruitShopSection:AddParagraph({
    Title = "Trái đang bán bằng Beli hiện tại",
    Content = "Bấm 'Xem / Làm mới Stock cửa hàng' để tải danh sách trái đang mở bán.",
})

local stockFruitDropdown = FruitShopSection:AddDropdown("StockFruitDrop", {
    Title = "Chọn trái đang bán để mua",
    Values = {"(Bấm 'Xem / Làm mới Stock' trước)"},
    Default = "(Bấm 'Xem / Làm mới Stock' trước)",
    Callback = function(v)
        if type(v) == "string" and stockLabelToEntry[v] then
            selectedStockFruitLabel = v
            pendingStockBuyLabel = nil
        end
    end,
})

local function refreshFruitStockUI(tryOpenGameUi, silent)
    task.spawn(function()
        local opened = false
        local stock
        if tryOpenGameUi and FruitStorage and FruitStorage.OpenNativeShop then
            opened, stock = FruitStorage.OpenNativeShop()
        elseif FruitStorage and FruitStorage.FetchStock then
            stock = FruitStorage.FetchStock()
        end
        if stock then
            stockLabelToEntry = stock.LabelToEntry or {}
            if fruitStockParagraph and fruitStockParagraph.SetDesc then
                pcall(function() fruitStockParagraph:SetDesc(stock.Summary) end)
            end
            if stockFruitDropdown and stockFruitDropdown.SetValues then
                local prevLabel = (type(stockFruitDropdown.Value) == "string" and stockFruitDropdown.Value) or selectedStockFruitLabel
                pcall(function() stockFruitDropdown:SetValues(stock.Labels) end)
                -- Giữ nguyên trái người dùng đang chọn nếu vẫn còn trong Stock (KHÔNG reset ngầm về Rocket gây mua nhầm!)
                local nextLabel = (prevLabel and stockLabelToEntry[prevLabel]) and prevLabel or stock.Labels[1]
                if stockFruitDropdown.SetValue and nextLabel then
                    pcall(function() stockFruitDropdown:SetValue(nextLabel) end)
                    -- Ép gọi Display() vì Fluent SetValue() không tự cập nhật chữ hiển thị trên nút Dropdown!
                    if stockFruitDropdown.Display then
                        pcall(function() stockFruitDropdown:Display() end)
                    end
                    selectedStockFruitLabel = stockLabelToEntry[nextLabel] and nextLabel or ""
                end
            end
            if not silent then
                notify(
                    "🍎 Cửa hàng Trái (" .. tostring(stock.Count) .. " trái đang bán)",
                    stock.Count > 0 and stock.Summary or (opened and "Đã mở bảng cửa hàng game." or stock.Summary),
                    8
                )
            end
        end
    end)
end

-- Tự tải trước danh sách Stock cửa hàng 1 lần sau khi mở Menu (3s) để xem được ngay mà không cần bấm
task.delay(3, function()
    if RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken then
        refreshFruitStockUI(false, true)
    end
end)

FruitShopSection:AddButton({
    Title = "🔄 Xem / Làm mới Stock Trái đang bán",
    Description = "Tải toàn bộ trái đang bán bằng Beli (Thường + Mirage) hiển thị trực tiếp ngay trong Menu.",
    Callback = function()
        refreshFruitStockUI(false, false)
    end,
})

FruitShopSection:AddButton({
    Title = "🏪 Mở bảng Cửa hàng Trái của game",
    Description = "Gọi giao diện Fruit Shop gốc của game (nếu bản Update 30 chặn mở từ xa, hãy dùng danh sách Stock ở trên hoặc bay tới Dealer).",
    Callback = function()
        refreshFruitStockUI(true, false)
    end,
})

FruitShopSection:AddButton({
    Title = "🛒 Mua trái đang chọn bằng Beli (bấm 2 lần xác nhận)",
    Description = "Bấm lần 1 để kiểm tra đúng tên & giá trái, bấm lần 2 trong 8 giây để xác nhận mua (tránh mua nhầm thay trái đang ăn!).",
    Callback = function()
        local liveLabel = (stockFruitDropdown and type(stockFruitDropdown.Value) == "string" and stockFruitDropdown.Value) or selectedStockFruitLabel
        local entry = liveLabel and stockLabelToEntry[liveLabel] or nil
        if not entry then
            notify("🛒 Cửa hàng trái", "Hãy bấm 'Xem / Làm mới Stock' rồi chọn đúng 1 trái đang bán trong danh sách trước.", 5)
            return
        end
        local now = os.clock()
        if pendingStockBuyLabel ~= liveLabel or now > pendingStockBuyUntil then
            pendingStockBuyLabel = liveLabel
            pendingStockBuyUntil = now + 8
            notify(
                "⚠️ Xác nhận mua Trái",
                "Bạn đang chọn: " .. liveLabel .. "\nBấm lại nút 'Mua trái đang chọn' trong 8 giây để xác nhận (sẽ thay thế trái đang ăn)!",
                8
            )
            return
        end
        pendingStockBuyLabel = nil
        pendingStockBuyUntil = 0
        task.spawn(function()
            if FruitStorage and FruitStorage.BuyStockFruit then
                FruitStorage.BuyStockFruit(entry)
            end
        end)
    end,
})

FruitShopSection:AddButton({
    Title = "🧭 Bay tới NPC Blox Fruit Dealer",
    Description = "Bay thẳng tới người bán Trái Ác Quỷ (Middle Town / Café / Port Town).",
    Callback = function()
        if FruitStorage and FruitStorage.TeleportToDealer then
            FruitStorage.TeleportToDealer()
        end
    end,
})

end)

-- ==================== TAB 5: ESP ====================
local ESPTab = UITabs.ESP
runFeature("Giao diện ESP", function()

local ESPTargetSection = ESPTab:AddSection("Đối tượng hiển thị")

ESPTargetSection:AddToggle("ESPPlayerToggle", {
    Title = "Đánh dấu người chơi",
    Description = "Hiển thị người chơi khác và có thể bỏ qua đồng đội",
    Default = _G.ESPPlayer,
    Callback = function(v) _G.ESPPlayer = v; if not v then clearESPKind("player") end end,
})

ESPTargetSection:AddToggle("ESPTeamCheckToggle", {
    Title = "Bỏ qua đồng đội",
    Description = "Bỏ qua đồng đội",
    Default = _G.ESPTeamCheck,
    Callback = function(v) _G.ESPTeamCheck = v end,
})

ESPTargetSection:AddToggle("ESPMobToggle", {
    Title = "Đánh dấu quái",
    Description = "Hiển thị quái thường",
    Default = _G.ESPMob,
    Callback = function(v) _G.ESPMob = v; if not v then clearESPKind("mob") end end,
})

ESPTargetSection:AddToggle("ESPBossToggle", {
    Title = "Đánh dấu Trùm",
    Description = "Hiển thị các Trùm thường, Trùm đột kích và Trùm trong dữ liệu",
    Default = _G.ESPBoss,
    Callback = function(v) _G.ESPBoss = v; if not v then clearESPKind("boss") end end,
})

ESPTargetSection:AddToggle("ESPChestToggle", {
    Title = "Đánh dấu Rương",
    Description = "Hiển thị rương",
    Default = _G.ESPChest,
    Callback = function(v) _G.ESPChest = v; if not v then clearESPKind("chest") end end,
})

ESPTargetSection:AddToggle("ESPFlowerToggle", {
    Title = "Đánh dấu Hoa",
    Description = "Hiển thị hoa",
    Default = _G.ESPFlower,
    Callback = function(v) _G.ESPFlower = v; if not v then clearESPKind("flower") end end,
})

ESPTargetSection:AddToggle("ESPIslandToggle", {
    Title = "Đánh dấu Đảo",
    Description = "Hiển thị tên đảo",
    Default = _G.ESPIsland,
    Callback = function(v)
        _G.ESPIsland = v
        setIslandESP(v)
    end,
})

local ESPStyleSection = ESPTab:AddSection("Khoảng cách & màu sắc")

ESPStyleSection:AddSlider("ESPDistSlider", {
    Title = "Khoảng cách hiển thị",
    Min = 100,
    Max = 10000,
    Default = _G.ESPDistance,
    Rounding = 0,
    Callback = function(v) _G.ESPDistance = v end,
})

ESPStyleSection:AddColorpicker("ESPPlayerColor", {
    Title = "Màu người chơi",
    Default = _G.ESPPlayerColor,
    Callback = function(v) _G.ESPPlayerColor = v end,
})

ESPStyleSection:AddColorpicker("ESPMobColorPick", {
    Title = "Màu quái",
    Default = _G.ESPMobColor,
    Callback = function(v) _G.ESPMobColor = v end,
})

ESPStyleSection:AddColorpicker("ESPBossColorPick", {
    Title = "Màu Trùm",
    Default = _G.ESPBossColor,
    Callback = function(v) _G.ESPBossColor = v end,
})

ESPStyleSection:AddColorpicker("ESPFruitColorPick", {
    Title = "Màu Trái",
    Default = _G.ESPFruitColor,
    Callback = function(v) _G.ESPFruitColor = v end,
})

ESPStyleSection:AddButton({
    Title = "Tắt và xóa toàn bộ đánh dấu",
    Callback = function()
        _G.ESPPlayer = false
        _G.ESPMob = false
        _G.ESPBoss = false
        _G.ESPChest = false
        _G.ESPFlower = false
        _G.ESPIsland = false
        _G.FruitESP = false
        for _, optionId in ipairs({
            "ESPPlayerToggle", "ESPMobToggle", "ESPBossToggle",
            "ESPChestToggle", "ESPFlowerToggle", "ESPIslandToggle", "FruitESPToggle",
        }) do
            local option = Fluent.Options and Fluent.Options[optionId]
            if option and option.SetValue then pcall(function() option:SetValue(false) end) end
        end
        clearAllESP()
        notify("ESP", "Đã tắt và xóa tất cả ESP", 2)
    end
})

end)

-- ==================== TAB 6: TELEPORT ====================
local TeleportTab = UITabs.Teleport
runFeature("Giao diện Di chuyển", function()

local IslandSection = TeleportTab:AddSection("Đảo tại Biển " .. WorldSea)

-- Lấy danh sách đảo theo Sea hiện tại
local currentIslands = getSeaIslands()
islandNames = {}
for name, _ in pairs(currentIslands) do
    table.insert(islandNames, name)
end
table.sort(islandNames)
if #islandNames > 0 and (_G.SelectedIsland == "" or not currentIslands[_G.SelectedIsland]) then
    _G.SelectedIsland = islandNames[1]
end

IslandSection:AddDropdown("IslandDrop", {
    Title = "Chọn Đảo (Biển " .. WorldSea .. ")",
    Values = islandNames,
    Default = (_G.SelectedIsland ~= "" and _G.SelectedIsland or 1),
    Callback = function(v) _G.SelectedIsland = v end,
})

-- Tạm tắt Auto Farm Level khi người dùng bấm tự bay sang đảo/NPC khác để không bị kéo ngược về đảo cũ
local function pauseAutoFarmForManualTeleport()
    if _G.AutoFarmLevel and (_G.FarmMethod or "Quest") == "Quest" then
        _G.AutoFarmLevel = false
        local opt = Fluent and Fluent.Options and Fluent.Options.AutoFarmLevel
        if opt and opt.SetValue then pcall(function() opt:SetValue(false) end) end
        notify("✈️ Tự do di chuyển", "Đã tạm tắt Auto Farm Level để giữ bạn ở đảo mới.", 4)
    end
end

local function resolveLiveIslandCFrame(islandName, fallbackPos)
    local ok, cf = pcall(function()
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local locations = origin and origin:FindFirstChild("Locations")
        if not locations then return nil end
        local aliases = {
            ["Starter Island"] = {"Pirate Starter", "Starter Island"},
            ["Marine Starter"] = {"Marine Starter", "Marine"},
            ["Café"] = {"Cafe", "Café"},
            ["Cake Land"] = {"Cake Land", "Cake Island", "Sea of Treats"},
            ["Peanut Island"] = {"Peanut Land", "Peanut Island"},
            ["Ice Cream Island"] = {"Ice Cream Land", "Ice Cream Island"},
            ["Chocolate Land"] = {"Chocolate Land", "Loaf"},
            ["Candy Land"] = {"Candy Cane", "Candy Land", "North Pole"},
            ["Mob Island"] = {"Mob Island", "Pirate"},
        }
        -- Không ghi đè các tầng Đảo Trời 2 (vì Locations["Skylands"] là điểm chung của tầng 1)
        if string.find(tostring(islandName), "Upper Skylands", 1, true) then
            return nil
        end
        local candidates = aliases[islandName] or {islandName}
        for _, cand in ipairs(candidates) do
            local loc = locations:FindFirstChild(cand)
            if loc and loc:IsA("BasePart") then
                return loc.CFrame + Vector3.new(0, 45, 0)
            end
        end
        return nil
    end)
    if ok and cf then return cf end
    if fallbackPos then
        local isSub = islandName == "Submerged Island"
        return CFrame.new(WorldResolver.EnsureSafeAboveWater(fallbackPos, isSub, isSub and 10 or 16))
    end
    return nil
end

local function findLiveNpcModelCFrame(npc)
    if not npc then return nil end
    local searchNames = npc.SearchNames or {npc.Name}
    local npcsFolder = workspace:FindFirstChild("NPCs")
    local containers = npcsFolder and {npcsFolder, workspace} or {workspace}
    for _, container in ipairs(containers) do
        if container then
            for _, wanted in ipairs(searchNames) do
                local exact = container:FindFirstChild(wanted)
                if exact then
                    local part = exact:FindFirstChild("HumanoidRootPart") or exact:FindFirstChild("Head") or (exact:IsA("Model") and exact.PrimaryPart) or exact:FindFirstChildWhichIsA("BasePart")
                    if part then return part.CFrame * CFrame.new(0, 2, -4), true end
                end
            end
            local wantedLow = {}
            for _, wanted in ipairs(searchNames) do
                table.insert(wantedLow, string.lower(wanted))
            end
            for _, obj in ipairs(container:GetChildren()) do
                if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
                    local low = string.lower(obj.Name)
                    for _, w in ipairs(wantedLow) do
                        if string.find(low, w, 1, true) then
                            local part = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                            if part then return part.CFrame * CFrame.new(0, 2, -4), true end
                        end
                    end
                end
            end
        end
    end
    return nil, false
end

local function resolveLiveNpcCFrame(npc)
    local liveCF, found = findLiveNpcModelCFrame(npc)
    if found and liveCF then return liveCF, true end
    -- Nếu NPC chưa stream in, ưu tiên bay tới đảo thực tế từ _WorldOrigin.Locations[npc.Island] rồi quét lại sau khi tới đảo!
    if npc and npc.Island then
        local islandCF = resolveLiveIslandCFrame(npc.Island, currentIslands[npc.Island] or npc.Position)
        if islandCF then return islandCF, false end
    end
    return npc and npc.Position and CFrame.new(npc.Position) or nil, false
end

local ISLAND_PORTAL_ENTRANCES = {
    ["Upper Skylands (Tầng 1)"]     = Vector3.new(-4607.823, 872.542, -1667.557),
    ["Upper Skylands (Đảo Trời 2)"] = Vector3.new(-7894.618, 5547.142, -380.291),
    ["Upper Skylands (Đền Royal)"]  = Vector3.new(-7894.618, 5547.142, -380.291),
    ["Underwater City"]             = Vector3.new(61163.852, 11.680, 1819.785),
    ["Cursed Ship"]                 = Vector3.new(923.213, 126.976, 32852.832),
}

IslandSection:AddButton({
    Title = "✈️ Bay Tới Đảo",
    Description = "Tự động mở cổng dịch chuyển (Đảo Trời 2 / Đảo Cá / Tàu Ma / Submerged) + tọa độ thực Update 30",
    Callback = function()
        local selected = _G.SelectedIsland
        local targetCF = resolveLiveIslandCFrame(selected, currentIslands[selected])
        if targetCF then
            pauseAutoFarmForManualTeleport()
            notify("✈️ Teleport", "Đang bay tới " .. tostring(selected) .. "...", 3)
            task.spawn(function()
                local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if selected == "Submerged Island" and rootPart and rootPart.Position.Y > -1000 then
                    manualTeleportTo(CFrame.new(-16269.704, 25.229, 1373.660))
                    task.wait(0.8)
                    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                    local subRem = remotes and remotes:FindFirstChild("RF/SubmarineWorkerSpeak")
                    if subRem then
                        pcall(function() subRem:InvokeServer("TravelToSubmergedIsland") end)
                        task.wait(4)
                    end
                    notify("✅ Đã yêu cầu xuống Submerged Island", tostring(selected), 3)
                    return
                end
                local entrance = ISLAND_PORTAL_ENTRANCES[selected]
                if entrance and rootPart and (rootPart.Position - targetCF.Position).Magnitude > 2500 then
                    safeCommF("requestEntrance", entrance)
                    task.wait(0.8)
                end
                local arrived = manualTeleportTo(targetCF)
                notify(arrived and "✅ Đã Đến" or "⚠️ Di chuyển bị gián đoạn", tostring(selected), 2)
            end)
        else
            notify("❌ Lỗi", "Không tìm thấy đảo", 2)
        end
    end
})

IslandSection:AddButton({
    Title = "🔄 Quét thêm Đảo thực tế trên Map (Update 30)",
    Description = "Đọc trực tiếp tất cả điểm đảo trong _WorldOrigin.Locations (kể cả đảo mới / đảo sự kiện).",
    Callback = function()
        local added = 0
        pcall(function()
            local origin = workspace:FindFirstChild("_WorldOrigin")
            local locations = origin and origin:FindFirstChild("Locations")
            if not locations then return end
            for _, loc in ipairs(locations:GetChildren()) do
                if loc:IsA("BasePart") and loc.Name ~= "" and loc.Name ~= "Sea" and loc.Name ~= "Ocean" then
                    if not currentIslands[loc.Name] then
                        currentIslands[loc.Name] = loc.Position + Vector3.new(0, 40, 0)
                        table.insert(islandNames, loc.Name)
                        added = added + 1
                    end
                end
            end
            table.sort(islandNames)
            local opt = Fluent and Fluent.Options and Fluent.Options.IslandDrop
            if opt and opt.SetValues then opt:SetValues(islandNames) end
        end)
        notify("🗺️ Quét Đảo thực tế", string.format("Tổng %d đảo (mới thêm %d đảo từ bản đồ).", #islandNames, added), 4)
    end
})

-- Teleport NPC quan trọng + NPC live trên bản đồ
if #ImportantNPCs > 0 then
    local NPCSection = TeleportTab:AddSection("NPC quan trọng (Update 30)")

    local npcByName = {}
    local npcNames = {}
    for _, npc in ipairs(ImportantNPCs) do
        npcByName[npc.Name] = npc
        table.insert(npcNames, npc.Name)
    end
    if _G.SelectedNPC == "" or not table.find(npcNames, _G.SelectedNPC) then
        _G.SelectedNPC = npcNames[1]
    end

    NPCSection:AddDropdown("NPCDrop", {
        Title = "Chọn NPC",
        Values = npcNames,
        Default = (_G.SelectedNPC ~= "" and _G.SelectedNPC or 1),
        Callback = function(v) _G.SelectedNPC = v end,
    })

    NPCSection:AddButton({
        Title = "👤 Bay Tới NPC",
        Description = "Tự mở cổng nếu cần, bay tới đảo thật rồi đáp sát đúng model NPC sau khi tải xong.",
        Callback = function()
            local selectedNpc = _G.SelectedNPC
            local npc = npcByName[selectedNpc]
            if not npc then return end
            pauseAutoFarmForManualTeleport()
            notify("✈️ Teleport", "Đang bay tới " .. npc.Name, 3)
            task.spawn(function()
                local targetCF, isDirectLive = resolveLiveNpcCFrame(npc)
                local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                local portal = npc.Portal or (npc.Island and ISLAND_PORTAL_ENTRANCES[npc.Island])
                if not isDirectLive and portal and rootPart and targetCF
                    and (rootPart.Position - targetCF.Position).Magnitude > 2500 then
                    safeCommF("requestEntrance", portal)
                    task.wait(0.8)
                end
                local arrived = targetCF and manualTeleportTo(targetCF) or false
                if arrived and not isDirectLive then
                    -- Chờ NPC trên đảo mới stream in rồi bay đáp sát đúng model NPC thật!
                    task.wait(0.5)
                    local liveCF, foundNow = findLiveNpcModelCFrame(npc)
                    if foundNow and liveCF then
                        arrived = manualTeleportTo(liveCF)
                    end
                end
                notify(arrived and "✅ Đã đến NPC" or "⚠️ Di chuyển bị gián đoạn", npc.Name, 2)
            end)
        end
    })

    NPCSection:AddButton({
        Title = "🔄 Quét NPC đang có quanh đây (Live)",
        Description = "Thêm tất cả NPC thực tế trong workspace.NPCs (kể cả NPC bí mật Update 30) vào danh sách.",
        Callback = function()
            local added = 0
            pcall(function()
                local npcsFolder = workspace:FindFirstChild("NPCs")
                if not npcsFolder then return end
                for _, obj in ipairs(npcsFolder:GetChildren()) do
                    if obj:IsA("Model") and obj.Name ~= "" then
                        local part = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart
                        if part then
                            local label = "[Live] " .. obj.Name
                            if not npcByName[label] then
                                npcByName[label] = {
                                    Name = label,
                                    Position = part.Position,
                                    SearchNames = {obj.Name},
                                }
                                table.insert(npcNames, label)
                                added = added + 1
                            else
                                npcByName[label].Position = part.Position
                            end
                        end
                    end
                end
                local opt = Fluent and Fluent.Options and Fluent.Options.NPCDrop
                if opt and opt.SetValues then opt:SetValues(npcNames) end
            end)
            notify("👤 Quét NPC Live", string.format("Đã cập nhật %d NPC (thêm mới %d NPC quanh bạn).", #npcNames, added), 4)
        end
    })
end

-- Teleport Boss
local BossTeleportSection = TeleportTab:AddSection("Trùm")

if _G.SelectedBossTP == "" or not table.find(currentBossNames, _G.SelectedBossTP) then
    _G.SelectedBossTP = currentBossNames[1] or ""
end

BossTeleportSection:AddDropdown("BossTPDrop", {
    Title = "Chọn Trùm",
    Values = bossStatusLabels,
    Default = bossNameToStatusLabel[_G.SelectedBossTP] or bossStatusLabels[1],
    Callback = function(v)
        _G.SelectedBossTP = bossStatusLabelToName[v] or _G.SelectedBossTP
    end,
})

BossTeleportSection:AddButton({
    Title = "💀 Bay tới Trùm",
    Description = "Ưu tiên đọc vị trí thực của Trùm đang xuất hiện trên map",
    Callback = function()
        local bossData = getBossData(_G.SelectedBossTP)
        local targetName = bossData and bossData.Name or _G.SelectedBossTP
        local livePos = WorldResolver.GetLiveBossPos(targetName, bossData and bossData.Position)
        if livePos then
            pauseAutoFarmForManualTeleport()
            notify("✈️ Teleport", "Đang bay tới " .. tostring(targetName), 3)
            task.spawn(function()
                local safePos = WorldResolver.EnsureSafeAboveWater(livePos, false, 14)
                local arrived = manualTeleportTo(CFrame.new(safePos))
                notify(arrived and "✅ Đã đến Trùm" or "⚠️ Di chuyển bị gián đoạn", tostring(targetName), 2)
            end)
        end
    end
})

-- Teleport tới Fruit
local FruitTeleportSection = TeleportTab:AddSection("Trái ác quỷ")

FruitTeleportSection:AddButton({
    Title = "🍎 Bay Tới Trái Gần Nhất",
    Description = "Tìm và bay tới trái ác quỷ gần nhất",
    Callback = function()
        local closestFruit = findNearestFruit()
        local handle = getFruitHandle(closestFruit)
        if closestFruit and handle then
            notify("Dịch chuyển Trái", "Đang kiểm tra đường đi tới " .. closestFruit.Name, 3)
            task.spawn(function()
                local arrived = moveToFruitSafely(closestFruit, true)
                notify(arrived and "✅ Đã đến trái" or "⚠️ Di chuyển bị gián đoạn", closestFruit.Name, 2)
            end)
        else
            notify("❌", "Không tìm thấy trái trên map", 2)
        end
    end
})


-- Quick Teleport đến các Sea khác (dùng đúng remote CommF_ của Blox Fruits, tránh lỗi Error 773)
local SeaSection = TeleportTab:AddSection("Chuyển vùng biển")

local function travelToSea(remoteCmd, seaLabel)
    task.spawn(function()
        saveTeleportState()
        notify("🌊 Chuyển Biển", "Đang gửi yêu cầu chuyển sang " .. seaLabel .. "...", 4)
        local ok, res = pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local commF = remotes and remotes:FindFirstChild("CommF_")
            if commF then
                return commF:InvokeServer(remoteCmd)
            end
            return nil
        end)
        if not ok then
            notify("❌ Chuyển Biển", "Không thể chuyển sang " .. seaLabel .. " (kiểm tra đã mở khóa biển này chưa).", 5)
        end
    end)
end

SeaSection:AddButton({
    Title = "🌊 Đi Biển 1 (First Sea)",
    Callback = function() travelToSea("TravelMain", "Biển 1") end,
})

SeaSection:AddButton({
    Title = "🌊 Đi Biển 2 (Second Sea)",
    Description = "Yêu cầu đã mở khóa Biển 2 (Lv 700+).",
    Callback = function() travelToSea("TravelDressrosa", "Biển 2") end,
})

SeaSection:AddButton({
    Title = "🌊 Đi Biển 3 (Third Sea)",
    Description = "Yêu cầu đã mở khóa Biển 3 (Lv 1500+).",
    Callback = function() travelToSea("TravelZou", "Biển 3") end,
})

end)

-- ==================== TAB 7: COMBAT ====================
local CombatTab = UITabs.Combat
runFeature("Giao diện Chiến đấu", function()

local CombatAutoSection = CombatTab:AddSection("Haki & phòng thủ tự động")

CombatAutoSection:AddToggle("AutoBusoToggle", {
    Title = "Tự động bật Haki vũ trang",
    Description = "Tự động bật Buso Haki (Haki Vũ Trang)",
    Default = _G.AutoHaki,
    Callback = function(v) _G.AutoHaki = v end,
})

CombatAutoSection:AddToggle("AutoKenToggle", {
    Title = "Tự động bật Haki quan sát",
    Description = "Mặc định BẬT — tự động bật và duy trì Haki Quan Sát khi Auto Farm / hồi sinh",
    Default = _G.AutoKen,
    Callback = function(v) _G.AutoKen = v; if v then activateObservation(true) end end,
})

CombatAutoSection:AddToggle("AutoObsV2Toggle", {
    Title = "Duy trì Haki quan sát",
    Description = "Duy trì Observation sau khi hồi sinh; không tự mở khóa V2",
    Default = _G.AutoObsV2,
    Callback = function(v) _G.AutoObsV2 = v; if v then activateObservation(true) end end,
})

CombatAutoSection:AddToggle("AutoDodgeToggle", {
    Title = "Tự động né đòn",
    Description = "Tự động né tránh đạn/đòn đánh",
    Default = _G.AutoDodge,
    Callback = function(v) _G.AutoDodge = v end,
})

local SaberQuestSection = UITabs.RaceQuest:AddSection("⚔️ Saber Puzzle & Kiểm tra Haki Quan Sát")

SaberQuestSection:AddToggle("AutoSaberQuestToggle", {
    Title = "Tự động làm nhiệm vụ lấy Saber",
    Description = "Dành cho Biển 1, cấp 200 trở lên; tự làm puzzle, đánh Mob Leader và Saber Expert.",
    Default = _G.AutoSaberQuest,
    Callback = function(v)
        _G.AutoSaberQuest = v
        stopFarmMovement()
        if v then
            SaberQuest.PrepareStart()
            notify(
                "Saber Puzzle",
                "Đã bắt đầu. Tính năng Saber được ưu tiên di chuyển hơn các chế độ Auto Farm khác.",
                6
            )
        else
            notify("Saber Puzzle", "Đã dừng: " .. SaberQuest.GetStatus(), 4)
        end
    end,
})

SaberQuestSection:AddButton({
    Title = "Xem tiến độ Saber hiện tại",
    Description = "Hiển thị bước mà hệ thống đang thực hiện hoặc điều kiện còn thiếu.",
    Callback = function()
        notify("Tiến độ Saber Puzzle", SaberQuest.GetStatus(), 7)
    end,
})

SaberQuestSection:AddButton({
    Title = "Xem tiến độ luyện Haki Quan Sát",
    Description = "Kiểm tra trạng thái luyện né và phản hồi trực tiếp từ KenTalk.",
    Callback = function()
        task.spawn(function()
            notify("👁️ Tiến độ Haki Quan Sát", ObsTrainer.CheckExp(), 7)
        end)
    end,
})

do
    local SwordQuestSection = UITabs.RaceQuest:AddSection("⚔️ AUTO NHIỆM VỤ LẤY KIẾM & SONG KIẾM (CDK, YAMA, TUSHITA, TTK, RENGOKU)")
    local swController = RuntimeEnv.HAOTOOL_SWORD_QUESTS
    local swLabels = (swController and swController.GetOptionLabels and swController.GetOptionLabels()) or {
        "⚔️ Song Kiếm CDK Trọn Gói (Yama + Tushita + 350 Mas + 6 Ải)",
    }

    local swStatusParagraph = SwordQuestSection:AddParagraph({
        Title = "📌 TIẾN ĐỘ SỞ HỮU KIẾM & SONG KIẾM (TRỰC TIẾP)",
        Content = (swController and swController.GetLiveSummaryText and swController.GetLiveSummaryText())
            or "Chọn Kiếm / Song Kiếm bên dưới và bật Auto để tự động làm nhiệm vụ, cày Mastery 300/350 và săn Boss mở khóa!",
    })

    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 2.0 or 6.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and swStatusParagraph and swStatusParagraph.SetDesc
                and RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetLiveSummaryText then
                pcall(function()
                    swStatusParagraph:SetDesc(RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetLiveSummaryText())
                end)
            end
        end
    end)

    SwordQuestSection:AddDropdown("SelectedSwordAutoDrop", {
        Title = "🎯 Chọn Kiếm / Song Kiếm muốn tự động lấy",
        Description = "Hỗ trợ Song Kiếm CDK (trọn gói A-Z: Yama -> Tushita -> 350 Mas -> 6 Ải -> Boss cuối), Tam Kiếm TTK, Yama, Tushita, Rengoku, Saber, Twin Hooks, Canvander, Buddy Sword, Spikey/Dragon Trident, Pole V1.",
        Values = swLabels,
        Default = (swController and swController.GetOptionLabel and swController.GetOptionLabel(_G.SelectedSwordAuto)) or swLabels[1],
        Callback = function(v)
            if swController and swController.GetOptionId then
                _G.SelectedSwordAuto = swController.GetOptionId(v)
            else
                _G.SelectedSwordAuto = v
            end
        end,
    })

    local syncingSwToggle = false
    local autoSwToggle = SwordQuestSection:AddToggle("AutoSwordQuestToggle", {
        Title = "⚔️ Tự động làm nhiệm vụ lấy Kiếm / Song Kiếm đã chọn",
        Description = "Tự chuyển Biển 1/2/3, tự cày đủ 300/350 Mastery, tự săn Elite/Boss/Dealer, tự chạy 5 Đuốc Tushita & 6 Ải Song Kiếm CDK (gồm cả 2 chiều không gian + Boss Cursed Skeleton)!",
        Default = _G.AutoSwordQuest,
        Callback = function(v)
            _G.AutoSwordQuest = v
            RuntimeEnv._modeCacheAt = 0
            if syncingSwToggle then return end
            stopFarmMovement()
            if v then
                if RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.PrepareStart then
                    RuntimeEnv.HAOTOOL_SWORD_QUESTS.PrepareStart()
                end
                local lbl = (swController and swController.GetOptionLabel and swController.GetOptionLabel(_G.SelectedSwordAuto)) or tostring(_G.SelectedSwordAuto)
                notify("⚔️ Đã bật Auto NV Kiếm / Song Kiếm", "Mục tiêu: " .. lbl, 6)
            else
                local st = (RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetStatus and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetStatus()) or "Đã dừng"
                notify("⚔️ Auto NV Kiếm / Song Kiếm", "Đã tắt: " .. st, 4)
            end
        end,
    })

    if swController then
        swController._onUiSync = function()
            syncingSwToggle = true
            pcall(function()
                if autoSwToggle and autoSwToggle.SetValue then
                    autoSwToggle:SetValue(_G.AutoSwordQuest == true)
                end
            end)
            syncingSwToggle = false
        end
    end

    SwordQuestSection:AddToggle("AutoSwordHopBossToggle", {
        Title = "🔄 Tự đổi server khi thiếu Boss / Dealer (Elite, rip_indra, Cake Queen, LSD)",
        Description = "Bật để tự động đổi server khi Boss/Elite/Legendary Sword Dealer chưa xuất hiện; tắt sẽ đứng chờ tại đảo.",
        Default = _G.AutoSwordHopBoss,
        Callback = function(v)
            _G.AutoSwordHopBoss = v
        end,
    })

    SwordQuestSection:AddButton({
        Title = "📊 Xem chi tiết tiến độ Kiếm, Song Kiếm CDK & Mastery",
        Description = "Kiểm tra ngay kho kiếm hiện có (CDK, Yama, Tushita, TTK, Rengoku, Saber) và bước nhiệm vụ hiện tại.",
        Callback = function()
            task.spawn(function()
                local txt = (RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetLiveSummaryText and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetLiveSummaryText()) or "Chưa khởi tạo"
                notify("⚔️ Tiến độ Kiếm & Song Kiếm", txt, 9)
            end)
        end,
    })
end

local FightingStyleQuestSection = UITabs.RaceQuest:AddSection("🥊 AUTO NHIỆM VỤ LẤY TOÀN BỘ VÕ V1 & V2 (Trọn Gói)")

local fsController = RuntimeEnv.HAOTOOL_FIGHTING_STYLES
local fsOptionLabels = (fsController and fsController.GetOptionLabels and fsController.GetOptionLabels()) or {
    "🔥 Tự động lấy TẤT CẢ Võ V1 -> V2 (Trọn gói A-Z)",
}
local fsLiveParagraph = FightingStyleQuestSection:AddParagraph({
    Title = "📌 TIẾN ĐỘ SỞ HỮU & THÔNG THẠO VÕ V1 / V2 (TRỰC TIẾP)",
    Content = (fsController and fsController.GetLiveSummaryText and fsController.GetLiveSummaryText())
        or "Chọn Võ V1 / V2 bên dưới và bật Auto để tự động mở khóa, cày đủ 300/400 Mastery, săn chìa khóa Boss & làm nhiệm vụ mua võ!",
})

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 1.8 or 6.0)
        if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
            and fsLiveParagraph and fsLiveParagraph.SetDesc
            and RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetLiveSummaryText then
            pcall(function()
                fsLiveParagraph:SetDesc(RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetLiveSummaryText())
            end)
        end
    end
end)

FightingStyleQuestSection:AddDropdown("SelectedFightingStyleAutoDrop", {
    Title = "🎯 Chọn Võ V1 / V2 muốn làm NV & mở khóa",
    Description = "Có thể chọn lấy trọn gói TẤT CẢ Võ V1 -> V2 theo thứ tự chuẩn, chỉ lấy đủ 4 Võ V1, hoặc chọn lẻ từng Võ V1 / V2 cụ thể.",
    Values = fsOptionLabels,
    Default = (fsController and fsController.GetStyleLabel and fsController.GetStyleLabel(_G.SelectedFightingStyleAuto)) or fsOptionLabels[1],
    Callback = function(v)
        if fsController and fsController.GetStyleId then
            _G.SelectedFightingStyleAuto = fsController.GetStyleId(v)
        else
            _G.SelectedFightingStyleAuto = v
        end
    end,
})

local syncingFsToggle = false
local autoFsQuestToggle = FightingStyleQuestSection:AddToggle("AutoFightingStyleQuestToggle", {
    Title = "🥊 Tự động làm NV, luyện Mastery & lấy Võ V1 / V2 đã chọn",
    Description = "Tự động mở Võ V1 điều kiện -> cày đủ 300/400 Mastery -> chuyển Biển 1/2/3 -> làm NV Tia Sét U30 / săn Library Key & Water Key / chạy Mansion 30s / farm Xương quay Fire Essence -> tự mua võ!",
    Default = _G.AutoFightingStyleQuest,
    Callback = function(v)
        _G.AutoFightingStyleQuest = v
        RuntimeEnv._modeCacheAt = 0
        if syncingFsToggle then return end
        stopFarmMovement()
        if v then
            if RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.PrepareStart then
                RuntimeEnv.HAOTOOL_FIGHTING_STYLES.PrepareStart()
            end
            local targetLbl = (fsController and fsController.GetStyleLabel and fsController.GetStyleLabel(_G.SelectedFightingStyleAuto)) or tostring(_G.SelectedFightingStyleAuto)
            notify("🥊 Đã bật Auto NV Võ V1 & V2", "Mục tiêu: " .. targetLbl, 6)
        else
            local st = (RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStatus and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStatus()) or "Đã dừng"
            notify("🥊 Auto NV Võ V1 & V2", "Đã tắt: " .. st, 4)
        end
    end,
})

if fsController then
    fsController._onUiSync = function()
        syncingFsToggle = true
        pcall(function()
            if autoFsQuestToggle and autoFsQuestToggle.SetValue then
                autoFsQuestToggle:SetValue(_G.AutoFightingStyleQuest == true)
            end
        end)
        syncingFsToggle = false
    end
end

FightingStyleQuestSection:AddToggle("AutoFSHopBossToggle", {
    Title = "🔄 Tự đổi server khi săn Boss rơi Chìa khóa (Ice Admiral / Tide Keeper)",
    Description = "Bật để tự đổi server Biển 2 nếu Awakened Ice Admiral (Library Key) hoặc Tide Keeper (Water Key) chưa hồi sinh; tắt sẽ đứng farm quái quanh sảnh chờ Boss ra.",
    Default = _G.AutoFSHopBoss,
    Callback = function(v)
        _G.AutoFSHopBoss = v
    end,
})

FightingStyleQuestSection:AddButton({
    Title = "📊 Xem chi tiết tiến độ Võ V1 / V2 & Mastery đã lưu",
    Description = "Hiển thị danh sách toàn bộ Võ V1 & V2 đã sở hữu, mốc Thông thạo và bước nhiệm vụ hiện tại.",
    Callback = function()
        local txt = (RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetLiveSummaryText and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetLiveSummaryText()) or "Chưa khởi tạo"
        notify("🥊 Tiến độ Võ V1 & V2", txt, 9)
    end,
})

FightingStyleQuestSection:AddButton({
    Title = "🗑️ Đặt lại sổ nhớ Võ V1/V2 (Ép kiểm tra lại toàn bộ võ từ đầu)",
    Description = "Xóa danh sách Võ đã ghi nhận trong ổ đĩa để hệ thống đối chiếu và kiểm tra trang bị lại từng võ từ đầu.",
    Callback = function()
        if RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.ResetLedger then
            RuntimeEnv.HAOTOOL_FIGHTING_STYLES.ResetLedger()
        end
    end,
})

local ElectricV1Section = UITabs.RaceQuest:AddSection("⚡ Nhiệm vụ & Mua lẻ Electric V1 (Update 30)")

ElectricV1Section:AddToggle("AutoElectricV1QuestToggle", {
    Title = "⚡ Tự động làm NV & mua Electric V1 (500k Beli)",
    Description = "Tự thử mua nhanh BuyElectro; nếu chưa mở khóa sẽ về Biển 1 (Skylands) gặp Mad Scientist, săn mây bão xám lấy Lightning Bolt, nộp và mua Electric V1.",
    Default = _G.AutoElectricV1Quest,
    Callback = function(v)
        _G.AutoElectricV1Quest = v
        stopFarmMovement()
        if v then
            if RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.PrepareStart then
                RuntimeEnv.HAOTOOL_ELECTRIC_V1.PrepareStart()
            end
            notify(
                "⚡ NV Electric V1 (Update 30)",
                "Đã bắt đầu! Tự kiểm tra BuyElectro -> về Biển 1 Skylands săn mây bão lấy Lightning Bolt -> nộp Mad Scientist & mua 500k Beli.",
                6
            )
        else
            local st = (RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus()) or "Đã tắt"
            notify("⚡ NV Electric V1", "Đã dừng: " .. st, 4)
        end
    end,
})

ElectricV1Section:AddButton({
    Title = "Xem tiến độ NV Electric V1",
    Description = "Hiển thị bước hiện tại (mua nhanh / chuyển Biển 1 / săn mây bão / nộp Mad Scientist).",
    Callback = function()
        local st = (RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus()) or "Chưa khởi chạy"
        notify("⚡ Tiến độ Electric V1", st, 7)
    end,
})

local Secret3000Section = UITabs.RaceQuest:AddSection("🌟 AUTO NV LEVEL 3000 (40 Bí mật Biển 1 — U30.1.7)")

local secretLiveTaskParagraph = Secret3000Section:AddParagraph({
    Title = "📌 NHIỆM VỤ ĐANG LÀM & CÁCH LÀM (TRỰC TIẾP)",
    Content = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetLiveTaskBoxText and RuntimeEnv.HAOTOOL_SECRET3000.GetLiveTaskBoxText())
        or "Chưa bật Auto NV Level 3000 — bật công tắc bên dưới để hiện bảng theo dõi nhiệm vụ & cách làm trực tiếp trên màn hình!",
})

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(1.2)
        if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
            and secretLiveTaskParagraph and secretLiveTaskParagraph.SetDesc
            and RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetLiveTaskBoxText then
            pcall(function()
                secretLiveTaskParagraph:SetDesc(RuntimeEnv.HAOTOOL_SECRET3000.GetLiveTaskBoxText())
            end)
        end
    end
end)

local syncingSecret3000Ui = false

local secretAutoAllToggle = Secret3000Section:AddToggle("AutoSecret3000Toggle", {
    Title = "🤖 Bật AUTO Toàn Bộ NV Level 3000 (40 Bí mật + Bảng HUD)",
    Description = "Chạy trọn bộ 40 Bí mật (Mở đếm tàu 8h + Canh Janus :00/:30 + 10 Boss Thức Tỉnh + Làm Ngay + Trực Sự Kiện) kèm bảng HUD trực tiếp trên màn hình.",
    Default = _G.AutoSecret3000,
    Callback = function(v)
        _G.AutoSecret3000 = v
        RuntimeEnv._modeCacheAt = 0
        if syncingSecret3000Ui then return end
        local sec = RuntimeEnv.HAOTOOL_SECRET3000
        if not v and not _G.AutoSecret3000DoNow and not _G.AutoSecret3000ByMap then
            stopFarmMovement()
            if sec and sec.ResetModeState then sec.ResetModeState("stop_all") end
            if sec and sec.CleanupHUD then sec.CleanupHUD() end
        elseif v then
            if sec and sec.RefreshHUD then sec.RefreshHUD() end
            if WorldSea ~= 1 and not _G.AutoSecret3000Patrol then
                notify("🌟 Auto NV Lv 3000", "Hãy bật 'Tự về Biển 1 & tuần tra 13 đảo' hoặc bấm nút 'Về Biển 1' bên dưới!", 5)
            end
        end
    end,
})

local secretDoNowToggle = Secret3000Section:AddToggle("AutoSecret3000DoNowToggle", {
    Title = "⚡ Auto Làm Các NV Có Thể Làm Ngay (Không Phải Đợi)",
    Description = "Chỉ làm liền mạch các nhiệm vụ làm được ngay lập tức (bỏ qua 100% chờ tuyết rơi, chờ đêm, chờ Boss giờ :00/:30 & chờ chữ đỏ). Quét xong 13 đảo tự dừng gọn!",
    Default = _G.AutoSecret3000DoNow,
    Callback = function(v)
        _G.AutoSecret3000DoNow = v
        RuntimeEnv._modeCacheAt = 0
        if syncingSecret3000Ui then return end
        local sec = RuntimeEnv.HAOTOOL_SECRET3000
        if v then
            if sec and sec.ResetModeState then sec.ResetModeState("donow") end
            if sec and sec.RefreshHUD then sec.RefreshHUD() end
            notify("⚡ Chế độ NV Làm Ngay (Không Đợi)", _G.AutoSecret3000ByMap
                and "Đang giải toàn bộ nhiệm vụ Làm Ngay của đúng Map đang chọn (không phải đợi)!"
                or "Đang càn quét toàn bộ nhiệm vụ Làm Ngay trên 13 đảo Biển 1 (0 giây chờ sự kiện)!", 5)
        elseif not _G.AutoSecret3000 and not _G.AutoSecret3000ByMap then
            stopFarmMovement()
            if sec and sec.ResetModeState then sec.ResetModeState("stop_all") end
            if sec and sec.CleanupHUD then sec.CleanupHUD() end
        end
    end,
})

local secret3000Islands = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetIslandNames and RuntimeEnv.HAOTOOL_SECRET3000.GetIslandNames())
    or {"📍 Map Đang Đứng Hiện Tại (Tự nhận diện gần nhất)", "Auto (Tuần tra toàn bộ 13 đảo)"}
local selectedSecretIsland = table.find(secret3000Islands, _G.SelectedSecretIsland) and _G.SelectedSecretIsland or "Auto (Tuần tra toàn bộ 13 đảo)"
if not table.find(secret3000Islands, selectedSecretIsland) then
    selectedSecretIsland = secret3000Islands[1]
end
_G.SelectedSecretIsland = selectedSecretIsland

local secretByMapToggle = Secret3000Section:AddToggle("AutoSecret3000ByMapToggle", {
    Title = "🗺️ Auto Làm Nhiệm Vụ Theo Map (Khóa Map Đã Chọn / Đang Đứng)",
    Description = "Chỉ làm nhiệm vụ của đúng 1 Map đã chọn ở mục dưới (hoặc tự nhận diện Map bạn đang đứng), không bao giờ bay lệch sang đảo khác!",
    Default = _G.AutoSecret3000ByMap,
    Callback = function(v)
        _G.AutoSecret3000ByMap = v
        RuntimeEnv._modeCacheAt = 0
        if syncingSecret3000Ui then return end
        local sec = RuntimeEnv.HAOTOOL_SECRET3000
        if v then
            if sec and sec.ResetModeState then sec.ResetModeState("bymap") end
            if sec and sec.RefreshHUD then sec.RefreshHUD() end
            if WorldSea ~= 1 and not _G.AutoSecret3000Patrol and not _G.AutoSecret3000DoNow then
                notify("🗺️ Auto NV Theo Map", "Bạn đang ở Biển " .. WorldSea .. " — hãy bấm nút 'Về Biển 1' hoặc bật 'Tự về Biển 1'!", 5)
            else
                notify("🗺️ Đã bật Làm NV Theo Map", "Map mục tiêu: " .. tostring(_G.SelectedSecretIsland or selectedSecretIsland), 5)
            end
        elseif not _G.AutoSecret3000 and not _G.AutoSecret3000DoNow then
            stopFarmMovement()
            if sec and sec.ResetModeState then sec.ResetModeState("stop_all") end
            if sec and sec.CleanupHUD then sec.CleanupHUD() end
        end
    end,
})

local secretGuideParagraph = Secret3000Section:AddParagraph({
    Title = "📖 Hướng dẫn 3 Bí mật của Map đang chọn (40 Bí mật = +200 Lv)",
    Content = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide(selectedSecretIsland)) or "",
})

local secretIslandDrop = Secret3000Section:AddDropdown("Secret3000IslandDrop", {
    Title = "🗺️ Chọn Map Biển 1 (Theo Map Đang Đứng / Chọn Đảo Cụ Thể 01-13)",
    Description = "Chọn '📍 Map Đang Đứng Hiện Tại' để tự làm đảo bạn đang đứng, hoặc chọn đích danh 1 trong 13 đảo để bay tới giải trọn gói đảo đó.",
    Values = secret3000Islands,
    Default = selectedSecretIsland,
    Callback = function(v)
        if type(v) == "string" and v ~= "" then
            selectedSecretIsland = v
            _G.SelectedSecretIsland = v
            if not syncingSecret3000Ui and RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.OnMapSelectionChanged then
                RuntimeEnv.HAOTOOL_SECRET3000.OnMapSelectionChanged(v)
            end
            if secretGuideParagraph and secretGuideParagraph.SetDesc and RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide then
                pcall(function() secretGuideParagraph:SetDesc(RuntimeEnv.HAOTOOL_SECRET3000.GetGuide(v)) end)
            end
        end
    end,
})

if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.BindUiSync then
    RuntimeEnv.HAOTOOL_SECRET3000.BindUiSync(function()
        syncingSecret3000Ui = true
        pcall(function()
            if secretDoNowToggle and secretDoNowToggle.SetValue then
                secretDoNowToggle:SetValue(_G.AutoSecret3000DoNow == true)
            end
            if secretByMapToggle and secretByMapToggle.SetValue then
                secretByMapToggle:SetValue(_G.AutoSecret3000ByMap == true)
            end
            if secretAutoAllToggle and secretAutoAllToggle.SetValue then
                secretAutoAllToggle:SetValue(_G.AutoSecret3000 == true)
            end
            if type(_G.SelectedSecretIsland) == "string" and _G.SelectedSecretIsland ~= "" then
                selectedSecretIsland = _G.SelectedSecretIsland
                if secretIslandDrop and secretIslandDrop.SetValue then
                    secretIslandDrop:SetValue(_G.SelectedSecretIsland)
                end
                if secretGuideParagraph and secretGuideParagraph.SetDesc and RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide then
                    secretGuideParagraph:SetDesc(RuntimeEnv.HAOTOOL_SECRET3000.GetGuide(_G.SelectedSecretIsland))
                end
            end
        end)
        syncingSecret3000Ui = false
    end)
end

Secret3000Section:AddButton({
    Title = "▶️ Làm Ngay NV Của Map Đang Chọn (Chạy 1 Lượt Xong Nghỉ)",
    Description = "Giải trọn gói các nhiệm vụ hiện có trên đúng Map đang chọn (hoặc Map bạn đang đứng), làm xong tự dừng ngay tại Map đó!",
    Callback = function()
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.RunSelectedMapOnce then
            RuntimeEnv.HAOTOOL_SECRET3000.RunSelectedMapOnce(selectedSecretIsland)
        end
    end,
})

Secret3000Section:AddButton({
    Title = "📍 Nhận diện & Gán đúng Map bạn đang đứng hiện tại",
    Description = "Tự xác định bạn đang đứng ở đảo nào trên Biển 1 và gán thẳng vào mục Chọn Map + hiển thị hướng dẫn 3 Bí mật của Map đó.",
    Callback = function()
        local sec = RuntimeEnv.HAOTOOL_SECRET3000
        if sec and sec.DetectCurrentMapName then
            local mapName, msg = sec.DetectCurrentMapName()
            if mapName then
                selectedSecretIsland = mapName
                _G.SelectedSecretIsland = mapName
                syncingSecret3000Ui = true
                pcall(function()
                    if secretIslandDrop and secretIslandDrop.SetValue then
                        secretIslandDrop:SetValue(mapName)
                    end
                    if secretGuideParagraph and secretGuideParagraph.SetDesc and sec.GetGuide then
                        secretGuideParagraph:SetDesc(sec.GetGuide(mapName))
                    end
                end)
                syncingSecret3000Ui = false
                notify("📍 Đã khóa Map hiện tại", "Bạn đang ở: " .. mapName, 5)
            else
                notify("📍 Nhận diện Map", tostring(msg or "Hãy về Biển 1 trước!"), 5)
            end
        end
    end,
})

Secret3000Section:AddButton({
    Title = "⏭ Bỏ qua Map/Đảo hiện tại -> Chuyển sang Map kế tiếp",
    Description = "Bấm nếu Map này bạn đã đủ 3/3 Sao hoặc muốn nhảy ngay sang Map kế tiếp trong danh sách 13 đảo.",
    Callback = function()
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.SkipCurrentIsland then
            RuntimeEnv.HAOTOOL_SECRET3000.SkipCurrentIsland()
        end
    end,
})

Secret3000Section:AddButton({
    Title = "🗑️ Xóa sổ nhớ NV đã hoàn thành (Ép quét kiểm tra lại từ đầu)",
    Description = "Mặc định nhiệm vụ nào đã làm xong sẽ được lưu vĩnh viễn theo tài khoản để KHÔNG làm lại. Chỉ bấm nút này nếu bạn muốn ép quét kiểm tra lại toàn bộ.",
    Callback = function()
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.ResetCompletedLedger then
            RuntimeEnv.HAOTOOL_SECRET3000.ResetCompletedLedger(true)
        end
    end,
})

Secret3000Section:AddToggle("AutoSecret3000PatrolToggle", {
    Title = "🧭 Tự về Biển 1 & tuần tra toàn bộ 13 đảo",
    Description = "Nếu đang ở Biển 2/3 sẽ tự lưu cấu hình về Biển 1, tự ghé Secrets Master và quét lần lượt toàn bộ 13 đảo có bí mật.",
    Default = _G.AutoSecret3000Patrol,
    Callback = function(v)
        _G.AutoSecret3000Patrol = v
        RuntimeEnv._modeCacheAt = 0
    end,
})

Secret3000Section:AddToggle("AutoSecret3000HopToggle", {
    Title = "🔄 Tự đổi server sau 1 vòng 13 đảo (Săn Boss giờ)",
    Description = "Khi quét xong cả 13 đảo mà chưa đủ Lv 3000, tự đổi máy chủ Biển 1 để săn Boss Thức Tỉnh & sự kiện Tavern/Snowfall mới.",
    Default = _G.AutoSecret3000Hop,
    Callback = function(v)
        _G.AutoSecret3000Hop = v
    end,
})

Secret3000Section:AddToggle("Secret3000ESPToggle", {
    Title = "🔍 Radar ESP Bí mật Lv 3000 (5 màu phân loại)",
    Description = "Đánh dấu xuyên tường: 👑 Boss Thức Tỉnh • ⚔️ Quái Bí mật • 💥 Vật phá • ✨ Vật nhặt • 🔑 Nút giải đố • ⭐ NPC Bí mật.",
    Default = _G.Secret3000ESP,
    Callback = function(v)
        _G.Secret3000ESP = v
        if not v and RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.ClearESP then
            RuntimeEnv.HAOTOOL_SECRET3000.ClearESP()
        elseif v and WorldSea ~= 1 then
            notify("🌟 Radar Bí mật Lv 3000", "40 Bí mật cấp 3000 nằm tại Biển 1 — hãy bấm nút 'Về Biển 1' bên dưới!", 5)
        end
    end,
})

local secretStrategyList = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetStrategyOptions and RuntimeEnv.HAOTOOL_SECRET3000.GetStrategyOptions()) or {
    "Lộ trình NoopBF Tối Ưu (Ưu tiên -> Làm Ngay -> Sự kiện)",
    "Nhóm 2: Chỉ chạy NV Làm Ngay (Đảo Khỉ -> Water 7)",
    "Nhóm 1: Săn 10 Boss Thức Tỉnh & Canh Janus (:00 / :30)",
    "Nhóm 3: Trực Sự Kiện Đảo (Chữ Đỏ / Ban Đêm / Bản Đồ)",
}
local selectedSecretStrategy = table.find(secretStrategyList, _G.Secret3000Strategy) and _G.Secret3000Strategy or secretStrategyList[1]
_G.Secret3000Strategy = selectedSecretStrategy

Secret3000Section:AddDropdown("Secret3000StrategyDrop", {
    Title = "🎯 Lộ trình chi tiết (Khi chạy Auto Toàn Bộ 13 Đảo)",
    Description = "Chọn lộ trình tổng hợp tối ưu hoặc lọc riêng Nhóm 1 (10 Boss + Janus), Nhóm 2 (Làm Ngay), Nhóm 3 (Chờ Chữ Đỏ).",
    Values = secretStrategyList,
    Default = selectedSecretStrategy,
    Callback = function(v)
        if type(v) == "string" and v ~= "" then
            _G.Secret3000Strategy = v
        end
    end,
})

Secret3000Section:AddButton({
    Title = "📊 Xem tiến độ Lv 3000 & Quét mục tiêu quanh đây",
    Description = "Hiển thị số Bí mật ước tính (X/40), cấp đã tăng trong phiên, đảo hiện tại và số vật bí mật quanh bạn.",
    Callback = function()
        local rep = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetProgressReport and RuntimeEnv.HAOTOOL_SECRET3000.GetProgressReport()) or "Chưa khởi tạo"
        notify("🌟 Tiến độ NV Level 3000", rep, 10)
    end,
})

Secret3000Section:AddButton({
    Title = "🔬 Quét chẩn đoán chi tiết đảo hiện tại",
    Description = "Liệt kê chính xác tên NPC, Quái, Prompt và vật giải đố đang tồn tại trên đảo bạn đứng (xem nhanh trong thông báo & Console F9).",
    Callback = function()
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.InspectCurrentIsland then
            RuntimeEnv.HAOTOOL_SECRET3000.InspectCurrentIsland()
        end
    end,
})

Secret3000Section:AddButton({
    Title = "✈️ Bay tới Đảo Bí mật đang chọn (Biển 1)",
    Description = "Tự mở cổng Upper Skylands / Underwater City và bay thẳng tới đảo đã chọn.",
    Callback = function()
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.TeleportToIsland then
            RuntimeEnv.HAOTOOL_SECRET3000.TeleportToIsland(selectedSecretIsland)
        end
    end,
})

Secret3000Section:AddButton({
    Title = "🔑 Quét & Tương tác / Phá vật bí mật gần nhất",
    Description = "Bay tới và kích hoạt hoặc đánh vật giải đố / NPC bí mật gần nhất trong bán kính 500 studs.",
    Callback = function()
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.InteractNearestNow then
            RuntimeEnv.HAOTOOL_SECRET3000.InteractNearestNow()
        end
    end,
})

Secret3000Section:AddButton({
    Title = "🚨 Vào thẳng gara kiểm tra JANUS ngay (:00 / :30 UTC)",
    Description = "Bay xuyên thẳng vào trong gara cạnh Experienced Captain (bỏ qua lỗi cửa kính không vỡ) để kiểm tra Janus & xem đồng hồ mốc :00/:30 UTC.",
    Callback = function()
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.CheckJanusNow then
            RuntimeEnv.HAOTOOL_SECRET3000.CheckJanusNow()
        end
    end,
})

Secret3000Section:AddButton({
    Title = "⭐ Hỏi Secrets Master (Xem & Khóa Boss Thức Tỉnh phút :30)",
    Description = "Bay tới tầng 2 Middle Town hỏi Secrets Master (mở từ phút :30) và tự ghim đảo làm nghi thức gọi Boss ở phút :00.",
    Callback = function()
        if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.TeleportToSecretsMaster then
            RuntimeEnv.HAOTOOL_SECRET3000.TeleportToSecretsMaster()
        end
    end,
})

Secret3000Section:AddButton({
    Title = "🌊 Chuyển nhanh về Biển 1 (làm 40 Bí mật Lv 3000)",
    Description = "Lưu cấu hình hiện tại và dịch chuyển về First Sea ngay.",
    Callback = function()
        task.spawn(function()
            saveTeleportState()
            notify("🌊 Chuyển về Biển 1", "Đang dịch chuyển về First Sea để làm 40 Bí mật Lv 3000...", 4)
            safeCommF("TravelMain")
        end)
    end,
})

local CombatShopSection = CombatTab:AddSection("Cửa hàng phong cách cận chiến")

CombatShopSection:AddDropdown("FightingStyleShopDrop", {
    Title = "Chọn phong cách muốn mua",
    Description = "Giá được hiển thị ngay cạnh tên; mua lại phong cách đã sở hữu thường sẽ trang bị lại.",
    Values = CombatShop.StyleLabels,
    Default = CombatShop.GetStyleLabel(_G.SelectedFightingStyleShop),
    Callback = function(v)
        _G.SelectedFightingStyleShop = CombatShop.GetStyleId(v)
    end,
})

CombatShopSection:AddButton({
    Title = "Mua / trang bị phong cách đã chọn",
    Description = "Gửi đúng lệnh mua/trang bị (tự thử đủ kiểu remote & kiểm tra Balo).",
    Callback = function()
        task.spawn(function() CombatShop.BuyStyle(_G.SelectedFightingStyleShop) end)
    end,
})

CombatShopSection:AddButton({
    Title = "✈️ Bay tới NPC dạy võ đã chọn",
    Description = "Bay thẳng tới thầy dạy võ (nếu game yêu cầu đứng gần NPC khi mua).",
    Callback = function()
        CombatShop.TeleportToTeacher(_G.SelectedFightingStyleShop)
    end,
})

CombatShopSection:AddButton({
    Title = "Xem giá và điều kiện",
    Description = "Hiện đầy đủ điều kiện của phong cách đang chọn.",
    Callback = function()
        CombatShop.ShowStyleInfo(_G.SelectedFightingStyleShop)
    end,
})

local AbilityShopSection = CombatTab:AddSection("Cửa hàng Haki & kỹ năng cơ bản")

AbilityShopSection:AddButton({
    Title = "Mua Nhảy trên không — 10.000 Beli",
    Description = "Tên nội bộ: Geppo / Air Jump.",
    Callback = function() task.spawn(function() CombatShop.BuyAbility("AirJump") end) end,
})

AbilityShopSection:AddButton({
    Title = "Mua Haki Vũ Trang — 25.000 Beli",
    Description = "Aura/Buso giúp đánh trúng mục tiêu hệ Nguyên tố.",
    Callback = function() task.spawn(function() CombatShop.BuyAbility("Aura") end) end,
})

AbilityShopSection:AddButton({
    Title = "Mua Bước nhanh — 100.000 Beli",
    Description = "Flash Step/Soru.",
    Callback = function() task.spawn(function() CombatShop.BuyAbility("FlashStep") end) end,
})

AbilityShopSection:AddButton({
    Title = "Mua Haki Quan Sát — 750.000 Beli",
    Description = "Yêu cầu cấp 300 trở lên và hoàn thành Saber Puzzle.",
    Callback = function() task.spawn(function() CombatShop.BuyAbility("Instinct") end) end,
})

AbilityShopSection:AddButton({
    Title = "Mua toàn bộ kỹ năng cơ bản — 885.000 Beli",
    Description = "Mua Air Jump, Aura, Flash Step và Instinct; game tự kiểm tra kỹ năng đã sở hữu.",
    Callback = function()
        task.spawn(function() CombatShop.BuyAllAbilities() end)
    end,
})

local CombatActionSection = CombatTab:AddSection("Kích hoạt nhanh")

CombatActionSection:AddButton({
    Title = "Bật Buso Haki",
    Callback = function()
        task.spawn(function()
            safeCommF("Buso")
            notify("🥋", "Đã bật Buso Haki", 2)
        end)
    end
})

CombatActionSection:AddButton({
    Title = "Bật Ken Haki",
    Callback = function()
        if activateObservation(true) then
            notify("👁️", "Đã gửi thao tác bật Observation", 2)
        end
    end
})

CombatActionSection:AddButton({
    Title = "Duy trì Haki quan sát",
    Description = "Chỉ bật/duy trì Observation hiện có; không tự mở khóa V2.",
    Callback = function()
        if activateObservation(true) then
            notify("🔮", "Đã gửi thao tác duy trì Observation", 2)
        end
    end
})

local RaceUpgradeSection = UITabs.RaceQuest:AddSection("🧬 Nâng Tộc (Race V2 / V3 / V4)")

local raceStatusParagraph = RaceUpgradeSection:AddParagraph({
    Title = "Trạng thái Nâng Tộc",
    Content = RaceModule.GetStatus and RaceModule.GetStatus() or "Đang kiểm tra tộc...",
})

local lastRaceStatusRendered = nil
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(2.5)
        if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
            and raceStatusParagraph and raceStatusParagraph.SetDesc and RaceModule.GetStatus then
            local statusText = RaceModule.GetStatus()
            if statusText ~= lastRaceStatusRendered then
                lastRaceStatusRendered = statusText
                pcall(function() raceStatusParagraph:SetDesc(statusText) end)
            end
        end
    end
end)

RaceUpgradeSection:AddToggle("AutoRaceV2Toggle", {
    Title = "Tự động nâng Tộc V2 (Sea 2)",
    Description = "Tự nhận quest Alchemist, tìm 3 Hoa (Xanh ban đêm, Đỏ ban ngày, Vàng đánh Swan Pirate) và trả quest nâng V2.",
    Default = _G.AutoRaceV2,
    Callback = function(v)
        _G.AutoRaceV2 = v
        if not v then stopFarmMovement() end
    end,
})

RaceUpgradeSection:AddToggle("AutoRaceV3Toggle", {
    Title = "Tự động nâng Tộc V3 (Sea 2)",
    Description = "Tự nhận quest Arowe và làm đúng nhiệm vụ tộc (Mink 30 Rương, Human 3 Boss, Shark Sea Beast, Cyborg/Angel/Ghoul tự trả).",
    Default = _G.AutoRaceV3,
    Callback = function(v)
        _G.AutoRaceV3 = v
        if not v then stopFarmMovement() end
    end,
})

RaceUpgradeSection:AddToggle("AutoMirageGearToggle", {
    Title = "Tự động săn Blue Gear — Mirage V4 (Sea 3)",
    Description = "Khi Mirage Island xuất hiện: tự lên đỉnh nhìn Mặt trăng, bật Tộc V3 kích sáng và bay nhặt Blue Gear.",
    Default = _G.AutoMirageGear,
    Callback = function(v)
        _G.AutoMirageGear = v
        if not v then stopFarmMovement() end
    end,
})

RaceUpgradeSection:AddToggle("AutoRaceTrialToggle", {
    Title = "Tự động vượt ải Trial V4 (Sea 3)",
    Description = "Tự bay tới đích (Mink/Angel) hoặc tự đánh quái trong phòng Trial (Human/Shark/Ghoul/Cyborg).",
    Default = _G.AutoRaceTrial,
    Callback = function(v)
        _G.AutoRaceTrial = v
        if not v then stopFarmMovement() end
    end,
})

RaceUpgradeSection:AddToggle("AutoRaceV3SkillToggle", {
    Title = "Tự động bật kỹ năng Tộc V3 / Awakening V4",
    Description = "Tự kích hoạt buff Tộc V3 (CommE + T) và tự biến hình V4 (Awakening + Y) khi đầy thanh năng lượng.",
    Default = _G.AutoRaceV3Skill,
    Callback = function(v) _G.AutoRaceV3Skill = v end,
})

RaceUpgradeSection:AddButton({
    Title = "🔎 Kiểm tra chi tiết cấp Tộc (V1–V4) & Điều kiện",
    Description = "Kiểm tra bậc Tộc hiện tại, Full Moon, Mirage Island, Mirror Fractal và số Beli.",
    Callback = function()
        task.spawn(function()
            if RaceModule.CheckFullStatus then
                notify("🧬 Kiểm tra Nâng Tộc V1–V4", RaceModule.CheckFullStatus(), 9)
            end
        end)
    end,
})

RaceUpgradeSection:AddButton({
    Title = "Bay tới NPC Alchemist (V2 • Sea 2)",
    Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("Alchemist") end end,
})

RaceUpgradeSection:AddButton({
    Title = "Bay tới NPC Arowe (V3 • Sea 2)",
    Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("Arowe") end end,
})

RaceUpgradeSection:AddButton({
    Title = "Di chuyển tới Temple of Time (V4 • Sea 3)",
    Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("TempleOfTime") end end,
})

RaceUpgradeSection:AddButton({
    Title = "Di chuyển tới Cửa Trial đúng Tộc (V4 • Sea 3)",
    Description = "Tự nhận diện tộc hiện tại và bay đúng cửa phòng Trial.",
    Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("RaceDoor") end end,
})

RaceUpgradeSection:AddButton({
    Title = "Di chuyển tới Cần Gạt — Pull Lever (V4 • Sea 3)",
    Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("Lever") end end,
})

RaceUpgradeSection:AddButton({
    Title = "Bay lên đỉnh Mirage Island (Sea 3)",
    Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("MirageTop") end end,
})

end)

-- ==================== TAB 10: HIỆU NĂNG & TIỆN ÍCH ====================
local MiscTab = UITabs.Misc
runFeature("Giao diện Tiện ích", function()

-- FPS Boost & Tối ưu mượt toàn diện
local PerformanceSection = MiscTab:AddSection("🚀 Hiệu năng, Chống Văng Game & Tối ưu mượt")

do
    local ramHealthParagraph = PerformanceSection:AddParagraph({
        Title = "🛡️ Tình trạng RAM, FPS & Độ ổn định (Trực tiếp)",
        Content = (RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.GetHealthSummary and RuntimeEnv.HAOTOOL_PERF.GetHealthSummary())
            or "Đang đo RAM / FPS / số chức năng đang chạy...",
    })

    local lastRamRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 2.5 or 6.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and ramHealthParagraph and ramHealthParagraph.SetDesc
                and RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.GetHealthSummary then
                local txt = RuntimeEnv.HAOTOOL_PERF.GetHealthSummary()
                if txt ~= lastRamRendered then
                    lastRamRendered = txt
                    pcall(function() ramHealthParagraph:SetDesc(txt) end)
                end
            end
        end
    end)

    PerformanceSection:AddButton({
        Title = "🛡️ Bật chế độ Treo Đa Chức Năng Chống Văng (1 chạm)",
        Description = "Tự cấu hình tối ưu cho Android/Mobile khi bật nhiều chức năng cùng lúc: 30 FPS + Dọn RAM tự động + Tắt VFX/Bóng/Damage/Hoạt ảnh + Tự kết nối lại.",
        Callback = function()
            if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.ApplyMultiFeaturePreset then
                RuntimeEnv.HAOTOOL_PERF.ApplyMultiFeaturePreset()
            end
        end,
    })

    PerformanceSection:AddToggle("AutoAntiCrashToggle", {
        Title = "🛡️ Chống Văng Game & Dọn RAM Tự Động (Anti-Crash)",
        Description = "Mặc định BẬT — giới hạn nghẽn mạng CommF_, chia sẻ cache kho, tự dọn rác VFX & Lua GC mỗi 15s và tự hạ tải khi chạy >= 3 chức năng hoặc RAM > 760 MB.",
        Default = _G.AutoAntiCrash,
        Callback = function(v)
            _G.AutoAntiCrash = v
            if v and RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.RunRamCleanup then
                RuntimeEnv.HAOTOOL_PERF.RunRamCleanup(false)
            end
        end,
    })

    PerformanceSection:AddToggle("AutoReconnectToggle", {
        Title = "🔁 Tự kết nối lại khi mất mạng / văng server (Auto Reconnect)",
        Description = "Mặc định BẬT — nếu gặp lỗi mất kết nối (Error 277/266/reset server), tự lưu toàn bộ công tắc và vào lại game tự động.",
        Default = _G.AutoReconnect,
        Callback = function(v) _G.AutoReconnect = v end,
    })

    PerformanceSection:AddButton({
        Title = "🧹 Dọn RAM & Xóa rác VFX ngay lập tức",
        Description = "Xóa rác hiệu ứng chiến đấu, xả bộ nhớ đệm nội bộ và gom rác Lua ngay để giải phóng RAM.",
        Callback = function()
            if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.RunRamCleanup then
                RuntimeEnv.HAOTOOL_PERF.RunRamCleanup(true)
            end
        end,
    })
end

PerformanceSection:AddToggle("AutoFPSBoostToggle", {
    Title = "🚀 Chế độ Siêu Mượt (Tự tối ưu liên tục)",
    Description = "Tắt bóng đổ, sóng nước 3D, cỏ 3D, vật liệu nặng & tự tối ưu đảo mới tải vào theo từng đợt (không đứng hình).",
    Default = _G.AutoFPSBoost,
    Callback = function(v)
        _G.AutoFPSBoost = v
        if v and RuntimeEnv.HAOTOOL_PERF then
            RuntimeEnv.HAOTOOL_PERF.RunBoost(true, false)
        end
    end,
})

PerformanceSection:AddToggle("AutoClearVFXToggle", {
    Title = "✨ Tắt hiệu ứng chiêu thức & hạt chiến đấu",
    Description = "Mặc định BẬT — chặn Particle/Beam/Trail/Ánh sáng mới sinh khi đánh quái/boss, giảm 50–70% giật lag lúc combat.",
    Default = _G.AutoClearVFX,
    Callback = function(v)
        _G.AutoClearVFX = v
        if RuntimeEnv.HAOTOOL_PERF then
            RuntimeEnv.HAOTOOL_PERF.SetClearVFX(v)
        end
    end,
})

PerformanceSection:AddToggle("HideDamageCounterToggle", {
    Title = "🔢 Ẩn số sát thương bay lên",
    Description = "Tắt bảng nhảy số damage liên tục khi đánh AOE gom nhiều quái, giúp khung hình ổn định hơn trên mobile.",
    Default = _G.HideDamageCounter,
    Callback = function(v)
        _G.HideDamageCounter = v
        if RuntimeEnv.HAOTOOL_PERF then
            RuntimeEnv.HAOTOOL_PERF.SetHideDamageCounter(v)
        end
    end,
})

PerformanceSection:AddToggle("Disable3DRenderToggle", {
    Title = "🖥️ Tắt Render 3D (Treo AFK siêu mát máy)",
    Description = "Tắt vẽ đồ họa 3D và hiện màn hình Terminal thống kê — giảm ~95% GPU/Pin khi treo Auto Farm, bấm 1 nút để bật lại.",
    Default = _G.Disable3DRender,
    Callback = function(v)
        _G.Disable3DRender = v
        if RuntimeEnv.HAOTOOL_PERF then
            RuntimeEnv.HAOTOOL_PERF.Set3DRenderDisabled(v)
        end
    end,
})

PerformanceSection:AddDropdown("TargetFPSCapDrop", {
    Title = "🎚️ Giới hạn FPS (setfpscap)",
    Description = "Chọn 30 FPS để mát máy khi treo lâu, hoặc 60–120 FPS để mượt tối đa.",
    Values = fpsCapLabels,
    Default = fpsCapValueToLabel[tonumber(_G.TargetFPSCap)] or fpsCapLabels[2],
    Callback = function(v)
        local cap = fpsCapLabelToValue[v]
        if cap ~= nil then
            _G.TargetFPSCap = cap
            if RuntimeEnv.HAOTOOL_PERF then
                RuntimeEnv.HAOTOOL_PERF.ApplyFPSCap(cap)
            end
        end
    end,
})

PerformanceSection:AddButton({
    Title = "⚡ Quét tối ưu sâu ngay (1 lần — Không đứng hình)",
    Description = "Tắt bóng, sóng nước, hậu kỳ ánh sáng, hiệu ứng hạt và đơn giản hóa toàn bộ map theo từng đợt nhẹ.",
    Callback = function()
        if RuntimeEnv.HAOTOOL_PERF then
            RuntimeEnv.HAOTOOL_PERF.RunBoost(true, false)
        end
    end
})

PerformanceSection:AddButton({
    Title = "Chế độ nền trắng",
    Description = "Xóa bầu trời và đổi nền thành màu trắng (giữ nguyên hiệu ứng Haki Quan Sát)",
    Callback = function()
        pcall(function()
            Lighting.Ambient = Color3.new(1, 1, 1)
            Lighting.Brightness = 2
            Lighting.FogEnd = 100000
            Lighting.GlobalShadows = false
            for _, obj in pairs(Lighting:GetChildren()) do
                if obj:IsA("Sky") or obj:IsA("Atmosphere") or obj:IsA("Clouds")
                    or obj:IsA("BloomEffect") or obj:IsA("BlurEffect")
                    or obj:IsA("SunRaysEffect") then
                    obj:Destroy()
                elseif obj:IsA("ColorCorrectionEffect") then
                    local low = string.lower(obj.Name)
                    if not (low:find("ken", 1, true) or low:find("instinct", 1, true) or low:find("obs", 1, true)) then
                        obj:Destroy()
                    end
                end
            end
            notify("⬜", "White Screen đã bật", 2)
        end)
    end
})

PerformanceSection:AddButton({
    Title = "Chế độ nền đen",
    Description = "Xóa bầu trời và đổi nền thành màu đen (giữ nguyên hiệu ứng Haki Quan Sát)",
    Callback = function()
        pcall(function()
            Lighting.Ambient = Color3.new(0, 0, 0)
            Lighting.Brightness = 0
            Lighting.FogEnd = 100000
            Lighting.GlobalShadows = false
            Lighting.OutdoorAmbient = Color3.new(0, 0, 0)
            for _, obj in pairs(Lighting:GetChildren()) do
                if obj:IsA("Sky") or obj:IsA("Atmosphere") or obj:IsA("Clouds")
                    or obj:IsA("BloomEffect") or obj:IsA("BlurEffect")
                    or obj:IsA("SunRaysEffect") then
                    obj:Destroy()
                elseif obj:IsA("ColorCorrectionEffect") then
                    local low = string.lower(obj.Name)
                    if not (low:find("ken", 1, true) or low:find("instinct", 1, true) or low:find("obs", 1, true)) then
                        obj:Destroy()
                    end
                end
            end
            notify("⬛", "Black Screen đã bật", 2)
        end)
    end
})

local MovementSection = MiscTab:AddSection("Di chuyển nhân vật")

-- Speed & Jump
MovementSection:AddToggle("WalkSpeedToggle", {
    Title = "Điều chỉnh tốc độ chạy",
    Default = _G.WalkSpeedHack,
    Callback = function(v) _G.WalkSpeedHack = v; if not v then restoreMovementStats("WalkSpeed") end end,
})

MovementSection:AddSlider("WalkSpeedSlider", {
    Title = "Tốc Độ Chạy",
    Min = 16,
    Max = 300,
    Default = _G.WalkSpeedVal,
    Rounding = 0,
    Callback = function(v) _G.WalkSpeedVal = v end,
})

MovementSection:AddToggle("JumpPowerToggle", {
    Title = "Điều chỉnh sức nhảy",
    Default = _G.JumpPowerHack,
    Callback = function(v) _G.JumpPowerHack = v; if not v then restoreMovementStats("JumpPower") end end,
})

MovementSection:AddSlider("JumpPowerSlider", {
    Title = "Sức Nhảy",
    Min = 50,
    Max = 500,
    Default = _G.JumpPowerVal,
    Rounding = 0,
    Callback = function(v) _G.JumpPowerVal = v end,
})

MovementSection:AddToggle("InfiniteJumpToggle", {
    Title = "Nhảy vô hạn",
    Description = "Nhảy không giới hạn trên không",
    Default = _G.InfiniteJump,
    Callback = function(v) _G.InfiniteJump = v end,
})

MovementSection:AddToggle("InfiniteEnergyToggle", {
    Title = "Năng lượng vô hạn",
    Description = "Năng lượng không giới hạn",
    Default = _G.InfiniteEnergy,
    Callback = function(v) _G.InfiniteEnergy = v end,
})

-- Stats
local StatsSection = MiscTab:AddSection("Chỉ số tự động")

StatsSection:AddToggle("AutoStatsToggle", {
    Title = "Tự động cộng điểm chỉ số",
    Default = _G.AutoStats,
    Callback = function(v) _G.AutoStats = v end,
})

StatsSection:AddDropdown("StatDropdown", {
    Title = "Chọn chỉ số",
    Values = statLabels,
    Default = statValueToLabel[_G.StatToUpgrade] or statLabels[1],
    Callback = function(v) _G.StatToUpgrade = statLabelToValue[v] or _G.StatToUpgrade end,
})

-- Mã quà tặng
local RewardCodeSection = MiscTab:AddSection("Mã x2 EXP & đặt lại chỉ số")

RewardCodeSection:AddParagraph({
    Title = "Danh sách mã đang hoạt động",
    Content = "Đã đối chiếu ngày 31/07/2026 • 18 mã x2 EXP • 3 mã đặt lại chỉ số."
})

RewardCodeSection:AddToggle("AutoRedeemExpCodesToggle", {
    Title = "Tự nhập mã x2 EXP",
    Description = "Mặc định tắt; bật để tự nhập toàn bộ mã x2 EXP (thời gian hợp lệ sẽ cộng dồn).",
    Default = _G.AutoRedeemExpCodes,
    Callback = function(v)
        _G.AutoRedeemExpCodes = v
        if v then RewardCodes.SetPending("exp") end
    end,
})

RewardCodeSection:AddToggle("AutoRedeemResetCodesToggle", {
    Title = "Tự nhập mã đặt lại chỉ số",
    Description = "Cảnh báo: mã hợp lệ sẽ đặt lại toàn bộ điểm đã cộng. Mặc định tắt.",
    Default = _G.AutoRedeemResetCodes,
    Callback = function(v)
        _G.AutoRedeemResetCodes = v
        if v then RewardCodes.SetPending("reset") end
    end,
})

RewardCodeSection:AddButton({
    Title = "Nhập lại toàn bộ mã x2 EXP",
    Description = "Thử lại cả mã mới lẫn mã đã thử trong phiên hiện tại.",
    Callback = function()
        task.spawn(function() RewardCodes.RedeemExp(true) end)
    end,
})

RewardCodeSection:AddButton({
    Title = "Nhập mã đặt lại chỉ số ngay",
    Description = "Chỉ dùng khi bạn thực sự muốn xóa cách cộng điểm hiện tại.",
    Callback = function()
        task.spawn(function() RewardCodes.RedeemReset(true) end)
    end,
})

-- Anti-AFK
local ProtectionSection = MiscTab:AddSection("Bảo vệ phiên chơi")

ProtectionSection:AddToggle("AntiAFKToggle", {
    Title = "Chống mất kết nối khi đứng yên",
    Description = "Ngăn game ngắt kết nối do đứng yên quá lâu",
    Default = _G.AntiAFK,
    Callback = function(v) _G.AntiAFK = v end,
})

-- Server Hop
local MiscServerSection = MiscTab:AddSection("Tự động đổi máy chủ")

MiscServerSection:AddButton({
    Title = "Đổi máy chủ ngay",
    Description = "Chuyển sang máy chủ công khai khác (tự thử lại nếu đầy)",
    Callback = function()
        task.spawn(function()
            notify("Đổi máy chủ", "Đang tìm máy chủ công khai khác...", 3)
            local ok, res = serverHop(false)
            if ok and type(res) == "table" then
                if res.fallbackAuto then
                    notify("Đổi máy chủ", "Đang ghép tự động vào máy chủ mới...", 5)
                else
                    notify("Đổi máy chủ", string.format("Đang chuyển sang máy chủ (%d/%d người)...", tonumber(res.playing) or 0, tonumber(res.maxPlayers) or 12), 5)
                end
            elseif not ok then
                notify("Không thể đổi máy chủ", tostring(res), 6)
            end
        end)
    end
})

MiscServerSection:AddToggle("ServerHopNoFruitToggle", {
    Title = "Tự đổi máy chủ khi không có Trái",
    Description = "Tự động chuyển sang máy chủ ít người nếu không tìm thấy Trái",
    Default = _G.ServerHopNoFruit,
    Callback = function(v) _G.ServerHopNoFruit = v end,
})

end)

-- ==================== TAB 9: SETTINGS ====================
local SettingsTab = UITabs.Settings
runFeature("Giao diện Cài đặt", function()

SettingsTab:AddParagraph({
    Title = "Cá nhân hóa HAOTOOL",
    Content = "Đổi giao diện, phím tắt và lưu cấu hình của bạn."
})

local UtilitySection = SettingsTab:AddSection("Thông tin & dữ liệu")

UtilitySection:AddButton({
    Title = "Xem thông tin nhân vật",
    Description = "Xem thông tin nhân vật hiện tại",
    Callback = function()
        pcall(function()
            local lvl = getPlayerLevel()
            local beli = getPlayerBeli()
            local frag = getPlayerValue("Fragments", 0)

            notify("📋 Thông Tin", string.format(
                "Cấp: %s\nTiền: %s\nMảnh: %s\nBiển: %d\nMáy chủ: %s",
                tostring(lvl), tostring(beli), tostring(frag), WorldSea, game.JobId:sub(1,12)
            ), 6)
        end)
    end
})

UtilitySection:AddButton({
    Title = "Kiểm tra hệ thống",
    Description = "Kiểm tra dịch vụ lõi, khả năng executor và lỗi gần nhất của từng vòng chạy.",
    Callback = function()
        local report = buildSystemDiagnostic()
        print("[HAOTOOL DIAGNOSTIC]\n" .. report)
        notify("🩺 Kiểm tra hệ thống", report, 10)
    end
})
UtilitySection:AddButton({
    Title = "Làm mới danh sách quái",
    Description = "Cập nhật danh sách quái hiện có",
    Callback = function()
        local enemies = getEnemyList()
        pcall(function()
            local option = Fluent.Options and Fluent.Options.SelectedMobDrop
            if option then
                option:SetValues(enemies)
                if not table.find(enemies, _G.SelectedMob) and enemies[1] ~= "(Không có quái)" then
                    _G.SelectedMob = enemies[1]
                    if option.SetValue then option:SetValue(enemies[1]) end
                end
            end
        end)
        notify("🔄", "Đã cập nhật danh sách quái: " .. #enemies .. " loại", 2)
    end
})

local GitUpdateSection = SettingsTab:AddSection("Cập nhật tự động từ GitHub")

GitUpdateSection:AddInput("GitUrlInput", {
    Title = "Đường dẫn GitHub Raw Script",
    Description = "Đường dẫn Raw file main.lua/dist trên GitHub.",
    Default = _G.HAOTOOL_GIT_URL,
    Placeholder = "https://raw.githubusercontent.com/...",
    Callback = function(v)
        if type(v) == "string" and v ~= "" then
            _G.HAOTOOL_GIT_URL = v
        end
    end,
})

GitUpdateSection:AddToggle("AutoUpdateFromGit", {
    Title = "Tự động kiểm tra bản mới từ GitHub khi mở script",
    Description = "Tự động kết nối Git để kiểm tra và nạp bản mới nếu có.",
    Default = _G.AutoUpdateFromGit,
    Callback = function(v)
        _G.AutoUpdateFromGit = v
    end,
})

GitUpdateSection:AddButton({
    Title = "Kiểm tra & Cập nhật ngay từ GitHub",
    Description = "Tải trực tiếp mã nguồn mới nhất từ Git và tự động nạp lại giao diện.",
    Callback = function()
        task.spawn(function()
            GitUpdateModule.Check(true)
        end)
    end,
})

-- Lưu/Tải cấu hình: gắn ngay nếu đã có cache, hoặc tải nền không chặn mở UI
local managersAttached = false
local function attachManagersToSettings()
    if managersAttached then return end
    if not (SaveManager and InterfaceManager) then return end
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    managersAttached = true
    pcall(function()
        SaveManager:SetLibrary(Fluent)
        InterfaceManager:SetLibrary(Fluent)

        if InterfaceManager.Settings then
            InterfaceManager.Settings.Theme = "Hacker"
            InterfaceManager.Settings.MenuKeybind = "RightControl"
            InterfaceManager.Settings.Acrylic = false
        end

        SaveManager:IgnoreThemeSettings()
        InterfaceManager:SetFolder("HaoToolHub")
        SaveManager:SetFolder("HaoToolHub/BloxFruits")
        InterfaceManager:BuildInterfaceSection(SettingsTab)
        SaveManager:BuildConfigSection(SettingsTab)
        SaveManager:LoadAutoloadConfig()
    end)
end

if SaveManager and InterfaceManager then
    attachManagersToSettings()
else
    task.spawn(function()
        if not SaveManager then
            SaveManager = loadAddonFromCacheOrRemote(
                "HaoToolHub/SaveManager.lua",
                "https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"
            )
        end
        if not InterfaceManager then
            InterfaceManager = loadAddonFromCacheOrRemote(
                "HaoToolHub/InterfaceManager.lua",
                "https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua"
            )
        end
        attachManagersToSettings()
    end)
end

end)

------------------------------------------------------------
-- PHẦN 8: HOÀN TẤT
------------------------------------------------------------

-- Chọn tab đầu tiên
pcall(function() Window:SelectTab(1) end)

-- Tự cập nhật trạng thái Trùm chỉ khi menu đang mở (tiết kiệm CPU/layout khi ẩn menu).
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(4)
        if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and refreshBossInterface then
            pcall(refreshBossInterface, false)
        end
    end
end)

-- Đồng bộ lại giao diện theo đúng trạng thái trước khi chuyển server.
if type(teleportState) == "table" and Fluent and Fluent.Options then
    local teleportOptionMap = {
        AutoFarmLevel = "AutoFarmLevel",
        AutoFarmBossQuestToggle = "AutoFarmBossQuest",
        AutoFarmMastery = "AutoFarmMastery",
        MasteryWeaponDrop = "MasteryWeapon",
        AutoFarmFruitMasteryToggle = "AutoFarmFruitMastery",
        FruitFinisherUniversalToggle = "FruitFinisherUniversal",
        FruitMasteryHpPctSlider = "FruitMasteryHpPct",
        FruitMasteryPrepWeaponDrop = "FruitMasteryPrepWeapon",
        FruitMasteryModeDrop = "FruitMasteryMode",
        FruitMasterySkillZToggle = "FruitMasterySkillZ",
        FruitMasterySkillXToggle = "FruitMasterySkillX",
        FruitMasterySkillCToggle = "FruitMasterySkillC",
        FruitMasterySkillVToggle = "FruitMasterySkillV",
        FruitMasterySkillFToggle = "FruitMasterySkillF",
        FruitMasteryAllowM1Toggle = "FruitMasteryAllowM1",
        SelectWeaponDrop = "SelectWeapon",
        FarmMethodDrop = "FarmMethod",
        SelectedMobDrop = "SelectedMob",
        FarmHeightSlider = "FarmHeight",
        FarmDistanceSlider = "FarmDistance",
        HoldFarmPositionToggle = "HoldFarmPosition",
        FreezeTargetToggle = "FreezeTarget",
        SafetyModeToggle = "SafetyMode",
        BackgroundAttackToggle = "BackgroundAttack",
        NoAttackAnimationToggle = "NoAttackAnimation",
        AttackDelaySlider = "AttackDelay",
        HitboxSizeSlider = "HitboxSize",
        BringMobToggle = "BringMob",
        BringRadiusSlider = "BringRadius",
        AutoSkillToggle = "AutoSkill",
        SkillCDSlider = "SkillCooldown",
        AutoFarmBoss = "AutoFarmBoss",
        SelectedBossDrop = "SelectedBoss",
        AutoFarmSeaBeast = "AutoFarmSeaBeast",
        AutoSailSeaEventToggle = "AutoSailSeaEvent",
        SeaDangerLevelDrop = "SeaDangerLevel",
        SelectedBoatNameDrop = "SelectedBoatName",
        SeaBoatSpeedSlider = "SeaBoatSpeed",
        AutoHuntSeaBeastToggle = "AutoHuntSeaBeast",
        AutoHuntTerrorsharkToggle = "AutoHuntTerrorshark",
        AutoHuntSeaMobsToggle = "AutoHuntSeaMobs",
        AutoHuntShipRaidToggle = "AutoHuntShipRaid",
        AutoMirageIslandToggle = "AutoMirageIsland",
        AutoMirageChestToggle = "AutoMirageChest",
        AutoKitsuneIslandToggle = "AutoKitsuneIsland",
        AutoPrehistoricIslandToggle = "AutoPrehistoricIsland",
        AutoFrozenDimensionToggle = "AutoFrozenDimension",
        AutoFactory = "AutoFactory",
        EventNotifierToggle = "EventNotifier",
        AutoMagnetEventToggle = "AutoMagnetEvent",
        AutoAwakenedBossToggle = "AutoAwakenedBoss",
        AutoHolidayEventToggle = "AutoHolidayEvent",
        AutoEventBossToggle = "AutoEventBoss",
        AutoDarkbeardToggle = "AutoDarkbeard",
        AutoCursedCaptainToggle = "AutoCursedCaptain",
        AutoPirateRaidToggle = "AutoPirateRaid",
        AutoCakePrinceToggle = "AutoCakePrince",
        AutoEliteHunterToggle = "AutoEliteHunter",
        AutoHopAdminToggle = "AutoHopAdmin",
        AutoAntiCrashToggle = "AutoAntiCrash",
        AutoReconnectToggle = "AutoReconnect",
        AutoFPSBoostToggle = "AutoFPSBoost",
        AutoClearVFXToggle = "AutoClearVFX",
        HideDamageCounterToggle = "HideDamageCounter",
        Disable3DRenderToggle = "Disable3DRender",
        TargetFPSCapDrop = "TargetFPSCap",
        AutoUpdateFromGit = "AutoUpdateFromGit",
        GitUrlInput = "HAOTOOL_GIT_URL",
        AutoFarmObs = "AutoFarmObs",
        AutoFarmBone = "AutoFarmBone",
        AutoRandomBoneToggle = "AutoRandomBone",
        AutoSummonBossItemsToggle = "AutoSummonBossItems",
        AutoUnlockMeleeItemsToggle = "AutoUnlockMeleeItems",
        AutoFarmFragment = "AutoFarmFragment",
        AutoFarmChest = "AutoFarmChest",
        AutoRaidToggle = "AutoRaid",
        AutoRaidFarmToggle = "AutoRaidFarm",
        RaidChipDrop = "RaidChip",
        UseCheapFruitForRaidToggle = "UseCheapFruitForRaid",
        RaidMaxFruitPriceDrop = "RaidMaxFruitPrice",
        AutoLawRaidToggle = "AutoLawRaid",
        AutoAwakeningToggle = "AutoAwakening",
        AutoFindFruitToggle = "AutoFruitFinder",
        AutoCollectFruitToggle = "AutoCollectFruit",
        AutoStoreFruitToggle = "AutoStoreFruit",
        FruitESPToggle = "FruitESP",
        AutoGachaToggle = "AutoGachaFruit",
        ESPPlayerToggle = "ESPPlayer",
        ESPTeamCheckToggle = "ESPTeamCheck",
        ESPMobToggle = "ESPMob",
        ESPBossToggle = "ESPBoss",
        ESPChestToggle = "ESPChest",
        ESPFlowerToggle = "ESPFlower",
        ESPIslandToggle = "ESPIsland",
        ESPDistSlider = "ESPDistance",
        IslandDrop = "SelectedIsland",
        NPCDrop = "SelectedNPC",
        BossTPDrop = "SelectedBossTP",
        AutoBusoToggle = "AutoHaki",
        AutoKenToggle = "AutoKen",
        AutoObsV2Toggle = "AutoObsV2",
        AutoDodgeToggle = "AutoDodge",
        AutoSaberQuestToggle = "AutoSaberQuest",
        AutoElectricV1QuestToggle = "AutoElectricV1Quest",
        AutoFightingStyleQuestToggle = "AutoFightingStyleQuest",
        SelectedFightingStyleAutoDrop = "SelectedFightingStyleAuto",
        AutoFSHopBossToggle = "AutoFSHopBoss",
        AutoSwordQuestToggle = "AutoSwordQuest",
        SelectedSwordAutoDrop = "SelectedSwordAuto",
        AutoSwordHopBossToggle = "AutoSwordHopBoss",
        AutoSecret3000Toggle = "AutoSecret3000",
        AutoSecret3000DoNowToggle = "AutoSecret3000DoNow",
        AutoSecret3000ByMapToggle = "AutoSecret3000ByMap",
        AutoSecret3000PatrolToggle = "AutoSecret3000Patrol",
        AutoSecret3000HopToggle = "AutoSecret3000Hop",
        Secret3000StrategyDrop = "Secret3000Strategy",
        Secret3000IslandDrop = "SelectedSecretIsland",
        Secret3000ESPToggle = "Secret3000ESP",
        AutoSea2QuestToggle = "AutoSea2Quest",
        AutoSea3QuestToggle = "AutoSea3Quest",
        AutoRaceV2Toggle = "AutoRaceV2",
        AutoRaceV3Toggle = "AutoRaceV3",
        AutoMirageGearToggle = "AutoMirageGear",
        AutoRaceTrialToggle = "AutoRaceTrial",
        AutoRaceV3SkillToggle = "AutoRaceV3Skill",
        FightingStyleShopDrop = "SelectedFightingStyleShop",
        WalkSpeedToggle = "WalkSpeedHack",
        WalkSpeedSlider = "WalkSpeedVal",
        JumpPowerToggle = "JumpPowerHack",
        JumpPowerSlider = "JumpPowerVal",
        InfiniteJumpToggle = "InfiniteJump",
        InfiniteEnergyToggle = "InfiniteEnergy",
        AutoStatsToggle = "AutoStats",
        StatDropdown = "StatToUpgrade",
        AntiAFKToggle = "AntiAFK",
        ServerHopNoFruitToggle = "ServerHopNoFruit",
        LowServerMaxPlayersSlider = "LowServerMaxPlayers",
        AutoRedeemExpCodesToggle = "AutoRedeemExpCodes",
        AutoRedeemResetCodesToggle = "AutoRedeemResetCodes",
        AutoChooseTeamToggle = "AutoChooseTeam",
        PreferredTeamDrop = "PreferredTeam",
        ESPPlayerColor = "ESPPlayerColor",
        ESPMobColorPick = "ESPMobColor",
        ESPBossColorPick = "ESPBossColor",
        ESPFruitColorPick = "ESPFruitColor",
    }

    for optionId, stateKey in pairs(teleportOptionMap) do
        local option = Fluent.Options[optionId]
        local value = teleportState[stateKey]
        if option and value ~= nil and option.SetValue then
            local displayValue = value
            if optionId == "MasteryWeaponDrop" or optionId == "SelectWeaponDrop" then
                displayValue = weaponValueToLabel[value] or value
            elseif optionId == "FarmMethodDrop" then
                displayValue = farmMethodValueToLabel[value] or value
            elseif optionId == "StatDropdown" then
                displayValue = statValueToLabel[value] or value
            elseif optionId == "PreferredTeamDrop" then
                displayValue = teamValueToLabel[value] or value
            elseif optionId == "RaidMaxFruitPriceDrop" then
                displayValue = raidPriceValueToLabel[tonumber(value)] or raidPriceLabels[3]
            elseif optionId == "TargetFPSCapDrop" then
                displayValue = fpsCapValueToLabel[tonumber(value)] or fpsCapLabels[2]
            elseif optionId == "FightingStyleShopDrop" then
                displayValue = CombatShop.GetStyleLabel(value)
            elseif optionId == "SelectedFightingStyleAutoDrop" then
                displayValue = (RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStyleLabel and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStyleLabel(value)) or value
            elseif optionId == "SelectedBossDrop" or optionId == "BossTPDrop" then
                displayValue = bossNameToStatusLabel[value] or value
            end
            pcall(function() option:SetValue(displayValue) end)
        end
    end
end


if Window and Window.SelectTab then
    pcall(function() Window:SelectTab(1) end)
end

RuntimeEnv.HAOTOOL_UI_READY = createdTabCount == 9
RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = nil

-- Thông báo load thành công
notify(
    ">_ HAOTOOL v" .. RequestedScriptVersion .. " // READY",
    "SEA-" .. WorldSea
        .. "  |  " .. #(WorldSea == 1 and QuestsSea1 or WorldSea == 2 and QuestsSea2 or QuestsSea3) .. " nhiệm vụ"
        .. "  |  " .. #islandNames .. " đảo"
        .. "\nModules: " .. createdTabCount .. "/9  |  Theme: Hacker Terminal"
        .. "\nRightControl hoặc nút [>_] để ẩn / hiện Terminal"
        .. (teleportReloadReady and "  |  Auto-Reload: ON" or "  |  Auto-Reload: OFF"),
    6
)

print("=====================================")
print(">_ HAOTOOL v" .. RequestedScriptVersion .. " // CYBER TERMINAL ONLINE")
print("SEA: " .. WorldSea .. "  |  RightControl hoặc nút [>_] để ẩn / hiện")
print("=====================================")

end

buildMainInterface()