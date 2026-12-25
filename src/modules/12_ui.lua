------------------------------------------------------------
-- PHẦN 7: GIAO DIỆN FLUENT — BỐ CỤC SLATE HIỆN ĐẠI (14 TAB)
------------------------------------------------------------

-- Tách toàn bộ UI khỏi chunk chính để tránh chạm giới hạn local/register của Luau.
local function buildMainInterface()
RuntimeEnv.HAOTOOL_MENU_VISIBLE = true
local uiInitializing = true
local suppressUserAutoMark = false
local actionAutoOptionToKey = {}
Fluent.FastInit = true
local origFluentSafeCallback = Fluent.SafeCallback
Fluent.SafeCallback = function(lib, fn, ...)
    if uiInitializing then return end
    return origFluentSafeCallback(lib, fn, ...)
end

local viewport = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
local isMobileUI = UserInputService.TouchEnabled and (not UserInputService.KeyboardEnabled or viewport.X < 900)
local winWidth = math.clamp(math.floor(viewport.X - 36), 460, 740)
local winHeight = math.clamp(math.floor(viewport.Y - 36), 320, 550)
local tabWidth = isMobileUI and 138 or 164

local Window = Fluent:CreateWindow({
    Title    = "HAOTOOL",
    SubTitle = "v" .. RequestedScriptVersion .. " · Biển " .. WorldSea,
    TabWidth = tabWidth,
    Size     = UDim2.fromOffset(winWidth, winHeight),
    Acrylic  = false,
    Theme    = "Slate",
    MinimizeKey = Enum.KeyCode.RightControl,
})
RuntimeEnv.HAOTOOL_WINDOW = Window

-- Giảm xuyên thấu nền để chữ game phía sau không đè lên nội dung menu
pcall(function()
    if Fluent.ToggleTransparency then
        Fluent:ToggleTransparency(false)
    end
end)

-- ====== NÚT NỔI GỌN GÀNG ĐỂ MỞ / ẨN MENU & NÚT KHẨN CẤP [⏹ TẮT AUTO] GIỮA MÀN HÌNH ======
local launcherStatusDot = nil
local stopAutoButton = nil
local stopAutoStroke = nil
local stopAutoFlashUntil = 0
local launcherConnections = {}

local function hasAnyRunningAutoNow()
    local actionKeys = RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS
    if type(actionKeys) == "table" then
        for _, k in ipairs(actionKeys) do
            if _G[k] == true then
                return true
            end
        end
    end
    if RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true then
        return true
    end
    if RuntimeEnv.HAOTOOL_SPECIAL_ITEMS and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetPriorityMode
        and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetPriorityMode() ~= nil then
        return true
    end
    return false
end

local function refreshStopAutoButtonVisibility()
    if not stopAutoButton or not stopAutoButton.Parent then return end
    local now = os.clock()
    if now < stopAutoFlashUntil then
        stopAutoButton.Visible = true
        return
    end
    local shouldShow = (_G.ShowCenterStopButton ~= false) and hasAnyRunningAutoNow()
    if shouldShow then
        pcall(function()
            stopAutoButton.Text = "⏹  TẮT AUTO"
            stopAutoButton.BackgroundColor3 = Color3.fromRGB(36, 14, 18)
            stopAutoButton.TextColor3 = Color3.fromRGB(255, 241, 242)
            if stopAutoStroke then
                stopAutoStroke.Color = Color3.fromRGB(239, 68, 68)
            end
        end)
    end
    stopAutoButton.Visible = shouldShow
end

local function clearStackedToasts()
    pcall(function()
        if not (Fluent and Fluent.GUI and typeof(Fluent.GUI) == "Instance") then return end
        for _, child in ipairs(Fluent.GUI:GetChildren()) do
            if child:IsA("Frame") and child.AnchorPoint.X > 0.9 and child.AnchorPoint.Y > 0.9 then
                for _, item in ipairs(child:GetChildren()) do
                    if item:IsA("Frame") then
                        pcall(function() item:Destroy() end)
                    end
                end
            end
        end
    end)
end

local function stopAllAutosEmergency()
    RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL = os.clock() + 8.0
    RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL = 0

    suppressUserAutoMark = true
    local prevFast = Fluent.FastInit
    local prevSafeCb = Fluent.SafeCallback
    Fluent.FastInit = true
    Fluent.SafeCallback = function() end

    local actionKeys = RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS
    if type(actionKeys) == "table" then
        for _, autoKey in ipairs(actionKeys) do
            _G[autoKey] = false
        end
    end
    if Fluent and Fluent.Options then
        for optId, stateKey in pairs(actionAutoOptionToKey) do
            _G[stateKey] = false
            local opt = Fluent.Options[optId]
            if opt and opt.Value == true and opt.SetValue then
                pcall(function() opt:SetValue(false) end)
            end
        end
    end

    Fluent.FastInit = prevFast
    Fluent.SafeCallback = prevSafeCb
    suppressUserAutoMark = false

    RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO = false
    RuntimeEnv.HAOTOOL_SERVER_HOP_CACHE = nil
    RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = false
    RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
    RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = false
    RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = false
    RuntimeEnv.HAOTOOL_HOP_POST_REWARD_UNTIL = 0
    RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "Đã tắt Hop Server Nhặt Trái."
    activeFruitTarget = nil
    RuntimeEnv._modeCacheAt = 0

    pcall(function()
        if RuntimeEnv.HAOTOOL_SPECIAL_ITEMS then
            if RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.PauseCurrentItems then
                RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.PauseCurrentItems()
            elseif RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.StopOneShot then
                RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.StopOneShot()
            end
        end
        if RuntimeEnv.HAOTOOL_SECRET3000 then
            if RuntimeEnv.HAOTOOL_SECRET3000.ResetModeState then
                RuntimeEnv.HAOTOOL_SECRET3000.ResetModeState("stop_all")
            end
            if RuntimeEnv.HAOTOOL_SECRET3000.CleanupHUD then
                RuntimeEnv.HAOTOOL_SECRET3000.CleanupHUD()
            end
        end
    end)

    pcall(function()
        for _, kc in ipairs({Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.F}) do
            VirtualInputManager:SendKeyEvent(false, kc, false, game)
        end
    end)

    pcall(clearFarmTarget)
    pcall(stopFarmMovement)
    pcall(function() setNoclip(false) end)
    pcall(saveTeleportState, false)
    clearStackedToasts()

    if stopAutoButton and stopAutoButton.Parent then
        stopAutoFlashUntil = os.clock() + 0.95
        pcall(function()
            stopAutoButton.Text = "✓  ĐÃ TẮT AUTO"
            stopAutoButton.BackgroundColor3 = Color3.fromRGB(16, 42, 29)
            stopAutoButton.TextColor3 = Color3.fromRGB(220, 252, 231)
            if stopAutoStroke then
                stopAutoStroke.Color = Color3.fromRGB(34, 197, 94)
            end
            stopAutoButton.Visible = true
        end)
        task.delay(0.98, function()
            if RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken then
                refreshStopAutoButtonVisibility()
            end
        end)
    end

    notify("⏹ Đã tắt toàn bộ Auto", "Đã dừng mọi chức năng tự động và hủy chuyển máy chủ.", 3)
end

local function updateLauncherStatusDot(visible)
    if launcherStatusDot then
        pcall(function()
            launcherStatusDot.BackgroundColor3 = visible
                and Color3.fromRGB(59, 130, 246)
                or Color3.fromRGB(100, 116, 139)
        end)
    end
end

local function setMainWindowVisible(visible)
    local isVis = visible == true
    RuntimeEnv.HAOTOOL_MENU_VISIBLE = isVis
    if not isVis then
        RuntimeEnv.HAOTOOL_MENU_CLOSED_AT = os.clock()
        -- Đóng sạch mọi khung Dropdown mở lơ lửng trong Fluent.GUI để không che cảm ứng nút Vật Phẩm / Cửa Hàng của game
        if Fluent and type(Fluent.OpenFrames) == "table" then
            for _, frame in ipairs(Fluent.OpenFrames) do
                pcall(function()
                    if frame and typeof(frame) == "Instance" then
                        frame.Visible = false
                    end
                end)
            end
        end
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
        local keepSession = (RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO == true)
        saveTeleportState(keepSession, true)
        pcall(function()
            if keepSession then
                local st = HttpService:JSONDecode(readfile(TELEPORT_STATE_FILE))
                if type(st) == "table" then
                    st.PendingHopResume = true
                    st.UserActivatedSession = true
                    st.ForceManualReload = true
                    RuntimeEnv.HAOTOOL_TELEPORT_STATE = st
                end
            else
                RuntimeEnv.HAOTOOL_TELEPORT_STATE = nil
            end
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

    local btnSize = isMobileUI and 44 or 48
    local button = Instance.new("TextButton")
    button.Name = "LogoButton"
    button.Size = UDim2.fromOffset(btnSize, btnSize)
    button.Position = isMobileUI
        and UDim2.new(1, -(btnSize + 72), 0, 10)
        or UDim2.new(1, -(btnSize + 20), 0, 14)
    button.BackgroundColor3 = Color3.fromRGB(20, 24, 33)
    button.BackgroundTransparency = 0.06
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Text = "H"
    button.TextColor3 = Color3.fromRGB(238, 242, 248)
    button.TextSize = isMobileUI and 19 or 21
    button.Font = Enum.Font.GothamBold
    button.Active = true
    button.ZIndex = 100000
    button.Parent = launcherGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = button

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(50, 59, 76)
    stroke.Thickness = 1.2
    stroke.Transparency = 0.1
    stroke.Parent = button

    local statusDot = Instance.new("Frame")
    statusDot.Name = "StatusDot"
    statusDot.Size = UDim2.fromOffset(8, 8)
    statusDot.Position = UDim2.new(1, -11, 1, -11)
    statusDot.BackgroundColor3 = Color3.fromRGB(59, 130, 246)
    statusDot.BorderSizePixel = 0
    statusDot.ZIndex = 100002
    statusDot.Parent = button
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = statusDot
    local dotStroke = Instance.new("UIStroke")
    dotStroke.Color = Color3.fromRGB(20, 24, 33)
    dotStroke.Thickness = 1.5
    dotStroke.Parent = statusDot
    launcherStatusDot = statusDot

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

    -- Nút khẩn cấp [⏹ TẮT AUTO] nổi giữa màn hình (chỉ hiện khi có Auto đang chạy, khóa cứng click ảo ngay khi chạm vào!)
    local stopBtn = Instance.new("TextButton")
    stopBtn.Name = "CenterStopAutoButton"
    stopBtn.AnchorPoint = Vector2.new(0.5, 0.5)
    stopBtn.Size = isMobileUI and UDim2.fromOffset(142, 36) or UDim2.fromOffset(154, 38)
    stopBtn.Position = UDim2.new(0.5, 0, isMobileUI and 0.14 or 0.11, 0)
    stopBtn.BackgroundColor3 = Color3.fromRGB(36, 14, 18)
    stopBtn.BackgroundTransparency = 0.06
    stopBtn.BorderSizePixel = 0
    stopBtn.AutoButtonColor = false
    stopBtn.Text = "⏹  TẮT AUTO"
    stopBtn.TextColor3 = Color3.fromRGB(255, 241, 242)
    stopBtn.TextSize = isMobileUI and 13 or 14
    stopBtn.Font = Enum.Font.GothamBold
    stopBtn.Active = true
    stopBtn.Visible = false
    stopBtn.ZIndex = 100050
    stopBtn.Parent = launcherGui

    local stopCorner = Instance.new("UICorner")
    stopCorner.CornerRadius = UDim.new(0, 10)
    stopCorner.Parent = stopBtn

    local sStroke = Instance.new("UIStroke")
    sStroke.Color = Color3.fromRGB(239, 68, 68)
    sStroke.Thickness = 1.6
    sStroke.Transparency = 0.05
    sStroke.Parent = stopBtn

    stopAutoButton = stopBtn
    stopAutoStroke = sStroke

    local stopDragging = false
    local stopDragDistance = 0
    local stopDragStart, stopStartPos = nil, nil
    local lastEmergencyTapAt = 0

    local function triggerEmergencyStopTap()
        if sendingVirtualAttack or RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT == true then return end
        local now = os.clock()
        if now - lastEmergencyTapAt < 0.25 then return end
        lastEmergencyTapAt = now
        stopAllAutosEmergency()
    end

    table.insert(launcherConnections, stopBtn.InputBegan:Connect(function(input)
        if sendingVirtualAttack or RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT == true then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL = os.clock() + 1.2
            stopDragging = true
            stopDragDistance = 0
            stopDragStart = input.Position
            stopStartPos = stopBtn.Position
        end
    end))

    table.insert(launcherConnections, UserInputService.InputChanged:Connect(function(input)
        if stopDragging and stopDragStart
            and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - stopDragStart
            stopDragDistance = math.max(stopDragDistance, delta.Magnitude)
            if stopDragDistance >= 14 then
                stopBtn.Position = UDim2.new(
                    stopStartPos.X.Scale, stopStartPos.X.Offset + delta.X,
                    stopStartPos.Y.Scale, stopStartPos.Y.Offset + delta.Y
                )
            end
        end
    end))

    table.insert(launcherConnections, UserInputService.InputEnded:Connect(function(input)
        if stopDragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            local moved = stopDragDistance
            stopDragging = false
            stopDragDistance = 0
            if moved < 14 then
                triggerEmergencyStopTap()
            end
        end
    end))

    table.insert(launcherConnections, stopBtn.Activated:Connect(function()
        if stopDragDistance >= 14 then
            stopDragDistance = 0
            return
        end
        triggerEmergencyStopTap()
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
    stopAutoButton = nil
    stopAutoStroke = nil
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

-- Nút đóng an toàn: ẩn menu thay vì hủy script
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
    safeClose.Size = UDim2.fromOffset(28, 24)
    safeClose.AnchorPoint = Vector2.new(1, 0)
    safeClose.Position = UDim2.new(1, -8, 0, 9)
    safeClose.BackgroundColor3 = Color3.fromRGB(30, 36, 48)
    safeClose.BackgroundTransparency = 0.15
    safeClose.BorderSizePixel = 0
    safeClose.Text = "×"
    safeClose.TextColor3 = Color3.fromRGB(203, 213, 225)
    safeClose.TextSize = 16
    safeClose.Font = Enum.Font.GothamMedium
    safeClose.Active = true
    safeClose.ZIndex = 10000
    safeClose.Parent = Window.Root
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = safeClose
    local closeStroke = Instance.new("UIStroke")
    closeStroke.Color = Color3.fromRGB(50, 59, 76)
    closeStroke.Thickness = 1
    closeStroke.Transparency = 0.25
    closeStroke.Parent = safeClose
    trackConnection(safeClose.Activated:Connect(function()
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        setMainWindowVisible(false)
    end))
end)

-- ====== TINH CHỈNH KHUNG CỬA SỔ & THANH TRẠNG THÁI HIỆN ĐẠI ======
local function applyModernChrome()
    if not Window or not Window.Root then return end
    local root = Window.Root
    pcall(function()
        -- Làm nền cửa sổ sắc nét, không bị chữ game đè xuyên qua
        if Window.AcrylicPaint and Window.AcrylicPaint.Frame then
            local bg = Window.AcrylicPaint.Frame:FindFirstChild("Background")
            if bg and bg:IsA("Frame") then
                bg.BackgroundTransparency = 0.04
            end
        end

        -- Điều chỉnh khoảng trống cho tiêu đề tab gọn và chừa đúng 26px cho thanh trạng thái đáy
        if Window.TabDisplay then
            Window.TabDisplay.TextSize = isMobileUI and 19 or 22
            Window.TabDisplay.Position = UDim2.fromOffset(tabWidth + 26, 50)
        end
        if Window.ContainerHolder then
            Window.ContainerHolder.Position = UDim2.fromOffset(tabWidth + 26, 82)
            Window.ContainerHolder.Size = UDim2.new(1, -tabWidth - 32, 1, -114)
        end
        if Window.TabHolder and Window.TabHolder.Parent then
            Window.TabHolder.Parent.Position = UDim2.new(0, 12, 0, 52)
            Window.TabHolder.Parent.Size = UDim2.new(0, tabWidth, 1, -86)
        end

        -- Viền mảnh sắc nét quanh cửa sổ
        local oldStroke = root:FindFirstChild("HAOTOOL_ModernStroke")
        if oldStroke then oldStroke:Destroy() end
        local outerStroke = Instance.new("UIStroke")
        outerStroke.Name = "HAOTOOL_ModernStroke"
        outerStroke.Color = Color3.fromRGB(45, 53, 69)
        outerStroke.Thickness = 1
        outerStroke.Transparency = 0.1
        outerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        outerStroke.Parent = root

        -- Thanh trạng thái tinh gọn ở đáy cửa sổ (không che nội dung)
        local footer = Instance.new("Frame")
        footer.Name = "HAOTOOL_StatusBar"
        footer.Size = UDim2.new(1, -16, 0, 24)
        footer.AnchorPoint = Vector2.new(0.5, 1)
        footer.Position = UDim2.new(0.5, 0, 1, -5)
        footer.BackgroundColor3 = Color3.fromRGB(18, 21, 29)
        footer.BackgroundTransparency = 0.04
        footer.BorderSizePixel = 0
        footer.ZIndex = 9992
        footer.Parent = root
        local fCorner = Instance.new("UICorner")
        fCorner.CornerRadius = UDim.new(0, 6)
        fCorner.Parent = footer
        local fStroke = Instance.new("UIStroke")
        fStroke.Color = Color3.fromRGB(36, 43, 57)
        fStroke.Thickness = 1
        fStroke.Transparency = 0.2
        fStroke.Parent = footer

        local fDot = Instance.new("Frame")
        fDot.Name = "ActivityDot"
        fDot.Size = UDim2.fromOffset(6, 6)
        fDot.AnchorPoint = Vector2.new(0, 0.5)
        fDot.Position = UDim2.new(0, 8, 0.5, 0)
        fDot.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
        fDot.BorderSizePixel = 0
        fDot.ZIndex = 9993
        fDot.Parent = footer
        local fdCorner = Instance.new("UICorner")
        fdCorner.CornerRadius = UDim.new(1, 0)
        fdCorner.Parent = fDot

        local fLeft = Instance.new("TextLabel")
        fLeft.Name = "FooterActivity"
        fLeft.Size = UDim2.new(0.56, -20, 1, 0)
        fLeft.Position = UDim2.new(0, 20, 0, 0)
        fLeft.BackgroundTransparency = 1
        fLeft.TextXAlignment = Enum.TextXAlignment.Left
        fLeft.TextColor3 = Color3.fromRGB(226, 232, 240)
        fLeft.TextSize = isMobileUI and 10 or 11
        fLeft.Font = Enum.Font.GothamMedium
        fLeft.TextTruncate = Enum.TextTruncate.AtEnd
        fLeft.ZIndex = 9993
        fLeft.Text = "Sẵn sàng"
        fLeft.Parent = footer

        local fRight = Instance.new("TextLabel")
        fRight.Name = "FooterTelemetry"
        fRight.Size = UDim2.new(0.44, -10, 1, 0)
        fRight.Position = UDim2.new(0.56, 0, 0, 0)
        fRight.BackgroundTransparency = 1
        fRight.TextXAlignment = Enum.TextXAlignment.Right
        fRight.TextColor3 = Color3.fromRGB(148, 163, 184)
        fRight.TextSize = isMobileUI and 10 or 11
        fRight.Font = Enum.Font.Gotham
        fRight.TextTruncate = Enum.TextTruncate.AtEnd
        fRight.ZIndex = 9993
        fRight.Text = string.format("Sea %d · Lv.%d", WorldSea, getPlayerLevel())
        fRight.Parent = footer

        task.spawn(function()
            while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and (_G.MultiAccMode and 3.0 or 1.5) or 8.0)
                if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and fLeft.Parent then
                    local perf = RuntimeEnv.HAOTOOL_PERF
                    local fpsNow = perf and perf.GetFPS and perf.GetFPS() or 60
                    local pingNow = perf and perf.GetPingMs and perf.GetPingMs() or 0
                    local memNow = perf and perf.GetMemoryMb and perf.GetMemoryMb() or 0
                    local statusTitle, statusDetail = nil, nil
                    if perf and perf.GetActivityInfo then
                        statusTitle, statusDetail = perf.GetActivityInfo()
                    end
                    statusTitle = statusTitle or tostring(getActiveMovementMode() or "Đang chờ")
                    local isBusy = statusTitle ~= "Đang chờ" and statusTitle ~= "Sẵn sàng" and statusTitle ~= "idle"
                    fDot.BackgroundColor3 = isBusy
                        and Color3.fromRGB(34, 197, 94)
                        or Color3.fromRGB(100, 116, 139)
                    local statusDisplay = (type(statusDetail) == "string" and statusDetail ~= "" and statusDetail ~= statusTitle)
                        and (statusTitle .. " · " .. statusDetail)
                        or statusTitle
                    fLeft.Text = statusDisplay
                    fRight.Text = memNow > 0
                        and string.format("Sea %d · Lv.%d · %d FPS · %dms · %dMB", WorldSea, getPlayerLevel(), fpsNow, pingNow, memNow)
                        or string.format("Sea %d · Lv.%d · %d FPS · %dms", WorldSea, getPlayerLevel(), fpsNow, pingNow)
                end
            end
        end)
    end)
end
applyModernChrome()

-- ==================== KHỞI TẠO 14 TAB CHUYÊN BIỆT ====================
local EXPECTED_TAB_COUNT = 14
local createdTabCount = 0
local function addTabSafe(name, title, icon)
    local ok, tabOrError = pcall(function()
        return Window:AddTab({ Title = title, Icon = icon or "" })
    end)
    if ok and tabOrError then
        createdTabCount = createdTabCount + 1
        return tabOrError
    end
    local okFallback, tabFallback = pcall(function()
        return Window:AddTab({ Title = title })
    end)
    if okFallback and tabFallback then
        createdTabCount = createdTabCount + 1
        return tabFallback
    end
    featureErrors["Tab " .. name] = tostring(tabOrError)
    return nil
end

local UITabs = {}
UITabs.Main         = addTabSafe("Tổng quan",      "Tổng quan",      "home")
UITabs.Farm         = addTabSafe("Farm cấp",       "Farm cấp",       "swords")
UITabs.FruitMastery = addTabSafe("Cày Trái",       "Cày Trái",       "flame")
UITabs.Resource     = addTabSafe("Xương & Đồ",     "Xương & Đồ",     "package")
UITabs.BossEvent    = addTabSafe("Boss & Sự kiện", "Boss & Sự kiện", "crown")
UITabs.SeaHunt      = addTabSafe("Săn biển",       "Săn biển",       "waves")
UITabs.Raid         = addTabSafe("Đột kích",       "Đột kích",       "zap")
UITabs.Fruit        = addTabSafe("Trái ác quỷ",    "Trái ác quỷ",    "apple")
UITabs.Weapons      = addTabSafe("Võ & Kiếm",      "Võ & Kiếm",      "shield")
UITabs.Quests       = addTabSafe("Nhiệm vụ & Tộc", "Nhiệm vụ & Tộc", "scroll")
UITabs.Combat       = addTabSafe("Chiến đấu",      "Chiến đấu",      "crosshair")
UITabs.Teleport     = addTabSafe("Dịch chuyển",    "Dịch chuyển",    "map-pin")
UITabs.ESP          = addTabSafe("Hiển thị ESP",   "Hiển thị ESP",   "eye")
UITabs.Settings     = addTabSafe("Hệ thống",       "Hệ thống",       "settings")
RuntimeEnv.HAOTOOL_TAB_COUNT = createdTabCount

local currentBossNames = {}
local bossStatusLabels = {}
local bossStatusLabelToName = {}
local bossNameToStatusLabel = {}
local bossStatusSummary = ""
local bossStatusSignature = ""
local bossStatusParagraph = nil
local refreshBossInterface = nil
local islandNames = {}

local changingCoreFarmMode = false
local function disableOtherCoreFarm(optionId, globalKey)
    _G[globalKey] = false
    local option = Fluent.Options and Fluent.Options[optionId]
    if option and option.SetValue then
        pcall(function() option:SetValue(false) end)
    end
end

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
    "≤ 960k (Rocket → Magma)",
}
local raidPriceLabelToValue = {
    ["≤ 100k (Rocket → Smoke)"] = 100000,
    ["≤ 350k (Rocket → Ice)"] = 350000,
    ["≤ 600k (Rocket → Diamond)"] = 600000,
    ["≤ 960k (Rocket → Magma)"] = 960000,
}
local raidPriceValueToLabel = {
    [100000] = "≤ 100k (Rocket → Smoke)",
    [350000] = "≤ 350k (Rocket → Ice)",
    [600000] = "≤ 600k (Rocket → Diamond)",
    [960000] = "≤ 960k (Rocket → Magma)",
}
local fpsCapLabels = {
    "10 FPS (Treo 6–10 Acc / MuMu)",
    "15 FPS (Treo 3–5 Acc / MuMu)",
    "20 FPS (Cân bằng nhẹ)",
    "30 FPS (Tiết kiệm pin)",
    "60 FPS (Mượt chuẩn)",
    "90 FPS",
    "120 FPS",
    "Không giới hạn",
}
local fpsCapLabelToValue = {
    ["10 FPS (Treo 6–10 Acc / MuMu)"] = 10,
    ["15 FPS (Treo 3–5 Acc / MuMu)"] = 15,
    ["20 FPS (Cân bằng nhẹ)"] = 20,
    ["30 FPS (Tiết kiệm pin)"] = 30,
    ["60 FPS (Mượt chuẩn)"] = 60,
    ["90 FPS"] = 90,
    ["120 FPS"] = 120,
    ["Không giới hạn"] = 0,
}
local fpsCapValueToLabel = {
    [10] = "10 FPS (Treo 6–10 Acc / MuMu)",
    [15] = "15 FPS (Treo 3–5 Acc / MuMu)",
    [20] = "20 FPS (Cân bằng nhẹ)",
    [30] = "30 FPS (Tiết kiệm pin)",
    [60] = "60 FPS (Mượt chuẩn)",
    [90] = "90 FPS",
    [120] = "120 FPS",
    [0] = "Không giới hạn",
}

local function refreshBossCache()
    currentBossNames = getBossList()
    bossStatusLabels, bossStatusLabelToName, bossNameToStatusLabel,
        bossStatusSummary, bossStatusSignature = getBossStatusList(currentBossNames)
end

-- ==================== TAB 1: TỔNG QUAN ====================
local MainTab = UITabs.Main
runFeature("Giao diện Tổng quan", function()
    local function buildOverviewContent()
        local lvl = getPlayerLevel()
        local beli = getPlayerBeli()
        local frag = getPlayerValue("Fragments", 0)
        local perf = RuntimeEnv.HAOTOOL_PERF
        local fpsNow = perf and perf.GetFPS and perf.GetFPS() or 60
        local pingNow = perf and perf.GetPingMs and perf.GetPingMs() or 0
        local memNow = perf and perf.GetMemoryMb and perf.GetMemoryMb() or 0
        local actTitle, actDetail = nil, nil
        if perf and perf.GetActivityInfo then
            actTitle, actDetail = perf.GetActivityInfo()
        end
        actTitle = actTitle or "Sẵn sàng"
        local actLine = (type(actDetail) == "string" and actDetail ~= "" and actDetail ~= actTitle)
            and (actTitle .. " — " .. actDetail)
            or actTitle
        return string.format(
            "Biển %d  ·  Cấp %s  ·  Beli %s  ·  Mảnh %s\nHoạt động: %s\nHiệu năng: %d FPS  ·  %dms  ·  %d MB RAM  ·  %d người trong phòng",
            WorldSea, tostring(lvl), tostring(beli), tostring(frag),
            actLine, fpsNow, pingNow, memNow, #Players:GetPlayers()
        )
    end

    local overviewParagraph = MainTab:AddParagraph({
        Title = Player.DisplayName .. "  ·  HAOTOOL v" .. RequestedScriptVersion,
        Content = buildOverviewContent(),
    })

    local lastOverviewRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 2.5 or 6.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and overviewParagraph and overviewParagraph.SetDesc then
                local nextTxt = buildOverviewContent()
                if nextTxt ~= lastOverviewRendered then
                    lastOverviewRendered = nextTxt
                    pcall(function() overviewParagraph:SetDesc(nextTxt) end)
                end
            end
        end
    end)

    local QuickActionSection = MainTab:AddSection("Điều khiển nhanh")

    QuickActionSection:AddButton({
        Title = "Dừng toàn bộ Auto đang chạy",
        Description = "Tắt nhanh toàn bộ farm, boss, sự kiện, săn biển, đột kích, hủy Hop Server và dừng di chuyển.",
        Callback = function()
            stopAllAutosEmergency()
        end,
    })

    QuickActionSection:AddToggle("ShowCenterStopButtonToggle", {
        Title = "Hiện nút [⏹ TẮT AUTO] nổi giữa màn hình khi chạy Auto",
        Description = "Mặc định BẬT — tự nổi giữa màn hình khi có bất kỳ Auto nào chạy để chạm tắt 1 phát (kéo thả được, tự ẩn khi tắt hết Auto).",
        Default = _G.ShowCenterStopButton,
        Callback = function(v)
            _G.ShowCenterStopButton = v
            refreshStopAutoButtonVisibility()
        end,
    })

    QuickActionSection:AddButton({
        Title = "Tối ưu treo đa chức năng (1 chạm)",
        Description = "Thiết lập 30 FPS, tắt VFX/Damage/Hoạt ảnh, bật dọn RAM & tự kết nối lại.",
        Callback = function()
            if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.ApplyMultiFeaturePreset then
                RuntimeEnv.HAOTOOL_PERF.ApplyMultiFeaturePreset()
            end
        end,
    })

    local ServerSection = MainTab:AddSection("Máy chủ & Phe phái")

    ServerSection:AddParagraph({
        Title = "Phòng hiện tại",
        Content = string.format(
            "ID: %s...  ·  %d người  ·  Phe: %s",
            game.JobId:sub(1, 10),
            #Players:GetPlayers(),
            tostring(RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS or "Chưa chạy")
        ),
    })

    ServerSection:AddToggle("AutoChooseTeamToggle", {
        Title = "Tự chọn phe khi vào game",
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
        Values = teamLabels,
        Default = teamValueToLabel[_G.PreferredTeam] or teamLabels[1],
        Callback = function(v)
            _G.PreferredTeam = teamLabelToValue[v] or _G.PreferredTeam
        end,
    })

    ServerSection:AddButton({
        Title = "Chọn phe ngay",
        Callback = function()
            task.spawn(function()
                local ok, message = choosePreferredTeam(true)
                local label = teamValueToLabel[normalizedPreferredTeam()] or normalizedPreferredTeam()
                notify(ok and "Đã chọn phe" or "Chưa chọn được phe", ok and label or tostring(message), 4)
            end)
        end,
    })

    ServerSection:AddToggle("AutoHopAdminToggle", {
        Title = "Tự đổi máy chủ khi có Admin/Mod",
        Description = "Phát hiện Admin/Staff vào phòng và tự chuyển sang máy chủ khác.",
        Default = _G.AutoHopAdmin,
        Callback = function(v) _G.AutoHopAdmin = v end,
    })

    ServerSection:AddSlider("LowServerMaxPlayersSlider", {
        Title = "Số người tối đa khi tìm phòng vắng",
        Min = 1,
        Max = 12,
        Default = _G.LowServerMaxPlayers,
        Rounding = 0,
        Callback = function(v) _G.LowServerMaxPlayers = v end,
    })

    ServerSection:AddButton({
        Title = "Chuyển sang máy chủ ít người",
        Callback = function()
            task.spawn(function()
                notify("Đổi máy chủ", "Đang quét máy chủ ít người...", 3)
                local ok, res = serverHop(true, _G.LowServerMaxPlayers)
                if ok and type(res) == "table" then
                    notify("Đổi máy chủ", string.format("Đang kết nối phòng (%d/%d người)...", tonumber(res.playing) or 0, tonumber(res.maxPlayers) or 12), 5)
                elseif not ok then
                    notify("Không thể đổi máy chủ", tostring(res), 6)
                end
            end)
        end,
    })

    ServerSection:AddButton({
        Title = "Chuyển máy chủ ngẫu nhiên",
        Callback = function()
            task.spawn(function()
                notify("Đổi máy chủ", "Đang tìm máy chủ công khai khác...", 3)
                local ok, res = serverHop(false)
                if ok and type(res) == "table" then
                    if res.fallbackAuto then
                        notify("Đổi máy chủ", "Đang ghép tự động vào máy chủ mới...", 5)
                    else
                        notify("Đổi máy chủ", string.format("Đang chuyển sang phòng (%d/%d người)...", tonumber(res.playing) or 0, tonumber(res.maxPlayers) or 12), 5)
                    end
                elseif not ok then
                    notify("Không thể đổi máy chủ", tostring(res), 6)
                end
            end)
        end,
    })

    ServerSection:AddButton({
        Title = "Vào lại máy chủ hiện tại",
        Callback = function()
            task.spawn(function()
                notify("Vào lại máy chủ", "Đang lưu cấu hình và kết nối lại...", 3)
                if type(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT) == "function" then
                    pcall(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT, false, true)
                else
                    saveTeleportState(true, true)
                end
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
        end,
    })

    ServerSection:AddButton({
        Title = "Nạp lại giao diện",
        Description = "Tải lại cửa sổ menu từ bản lưu sẵn khi gặp lỗi hiển thị.",
        Callback = function()
            RuntimeEnv.HAOTOOL_UI_READY = false
            rebuildMainInterface()
        end,
    })
end)

-- Hiển thị ngay Tab 1 (Tổng quan) ở khung hình đầu tiên để KHÔNG BAO GIỜ bị đứng màn hình "Tab" trống!
pcall(function() Window:SelectTab(1) end)
RunService.Heartbeat:Wait()

-- ==================== TAB 2: FARM CẤP ====================
local FarmTab = UITabs.Farm
runFeature("Giao diện Farm cấp", function()
    local FarmCoreSection = FarmTab:AddSection("Luyện cấp & Thông thạo vũ khí")

    local autoFarmLevelDesc = WorldSea == 1
        and "Nhận nhiệm vụ theo cấp tại Biển 1; tự qua Biển 2 khi đạt cấp 700."
        or (WorldSea == 2
            and "Nhận nhiệm vụ theo cấp tại Biển 2; tự qua Biển 3 khi đạt cấp 1500."
            or "Nhận nhiệm vụ và đánh quái theo cấp tại Biển 3.")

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
        Title = "Ưu tiên đánh Boss theo cấp khi làm nhiệm vụ",
        Description = "Nếu cấp hiện tại có Boss đang sống, tự nhận nhiệm vụ hạ Boss trước.",
        Default = _G.AutoFarmBossQuest,
        Callback = function(v) _G.AutoFarmBossQuest = v end,
    })

    FarmCoreSection:AddToggle("AutoFarmMastery", {
        Title = "Tự động luyện thông thạo vũ khí",
        Description = "Cày điểm thông thạo cho vũ khí chọn ở mục dưới.",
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

    local FarmConfigSection = FarmTab:AddSection("Cấu hình vũ khí & bãi quái")

    FarmConfigSection:AddDropdown("SelectWeaponDrop", {
        Title = "Vũ khí sử dụng khi farm",
        Values = weaponLabels,
        Default = weaponValueToLabel[_G.SelectWeapon] or weaponLabels[1],
        Callback = function(v) _G.SelectWeapon = weaponLabelToValue[v] or _G.SelectWeapon end,
    })

    FarmConfigSection:AddDropdown("FarmMethodDrop", {
        Title = "Phương thức chọn mục tiêu",
        Values = farmMethodLabels,
        Default = farmMethodValueToLabel[_G.FarmMethod] or farmMethodLabels[1],
        Callback = function(v) _G.FarmMethod = farmMethodLabelToValue[v] or _G.FarmMethod end,
    })

    local currentEnemyNames = getEnemyList()
    if _G.SelectedMob == "" and currentEnemyNames[1] ~= "(Không có quái)" then
        _G.SelectedMob = currentEnemyNames[1]
    end
    FarmConfigSection:AddDropdown("SelectedMobDrop", {
        Title = "Quái mục tiêu (khi dùng Quái đã chọn)",
        Values = currentEnemyNames,
        Default = (_G.SelectedMob ~= "" and _G.SelectedMob or 1),
        Callback = function(v) _G.SelectedMob = v end,
    })

    FarmConfigSection:AddButton({
        Title = "Làm mới danh sách quái",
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
            notify("Danh sách quái", "Đã cập nhật " .. #enemies .. " loại quái.", 2)
        end,
    })
end)

-- ==================== TAB 3: CÀY TRÁI ====================
local FruitMasteryTab = UITabs.FruitMastery
runFeature("Giao diện Cày Trái", function()
    local FruitMasterySection = FruitMasteryTab:AddSection("Rút máu & kết liễu bằng Trái Ác Quỷ")

    local fmStatusParagraph = FruitMasterySection:AddParagraph({
        Title = "Trạng thái hiện tại",
        Content = tostring(RuntimeEnv.HAOTOOL_FRUIT_MASTERY_STATUS or "Chưa bật chế độ cày thông thạo Trái."),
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
        Title = "Tự động cày Thông thạo Trái",
        Description = "Rút máu quái bằng Melee/Kiếm tới ngưỡng tử rồi đổi sang Trái kết liễu.",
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
                notify("Cày Thông Thạo Trái", string.format("Rút máu tới ≤ %d%% bằng %s rồi dùng chiêu Trái kết liễu.", tonumber(_G.FruitMasteryHpPct) or 25, tostring(_G.FruitMasteryPrepWeapon or "Melee")), 5)
            else
                RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
                if not _G.AutoFarmLevel and not _G.AutoFarmMastery and not _G.AutoFarmBoss and not _G.AutoFarmSeaBeast then
                    stopFarmMovement()
                end
            end
        end,
    })

    FruitMasterySection:AddToggle("FruitFinisherUniversalToggle", {
        Title = "Kết liễu bằng Trái cho mọi chế độ Farm",
        Description = "Kết hợp khi đang Farm Xương, Farm Cấp, Săn Boss hoặc Cake Prince.",
        Default = _G.FruitFinisherUniversal,
        Callback = function(v)
            _G.FruitFinisherUniversal = v
            if not v then
                RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
            else
                notify("Kết liễu Trái toàn cục", string.format("Đã bật ở ngưỡng ≤ %d%% máu cho các chế độ farm khác.", tonumber(_G.FruitMasteryHpPct) or 25), 5)
            end
        end,
    })

    FruitMasterySection:AddSlider("FruitMasteryHpPctSlider", {
        Title = "Ngưỡng máu đổi sang Trái (%)",
        Description = "Tự tránh đánh lố bằng Melee; kéo 100% để dùng chiêu Trái ngay từ đầu.",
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
        Title = "Vũ khí rút máu ban đầu",
        Values = prepLabels,
        Default = valToPrep[_G.FruitMasteryPrepWeapon] or prepLabels[1],
        Callback = function(v) _G.FruitMasteryPrepWeapon = prepToVal[v] or "Melee" end,
    })

    local fmModeLabels = {
        "Theo nhiệm vụ theo cấp",
        "Lâu đài ma — Vừa cày Xương vừa cày Trái (Biển 3)",
        "Quái gần nhân vật",
    }
    local fmModeToVal = {
        ["Theo nhiệm vụ theo cấp"] = "Quest",
        ["Lâu đài ma — Vừa cày Xương vừa cày Trái (Biển 3)"] = "Bone",
        ["Quái gần nhân vật"] = "Nearest",
    }
    local valToFmMode = { Quest = fmModeLabels[1], Bone = fmModeLabels[2], Nearest = fmModeLabels[3] }
    FruitMasterySection:AddDropdown("FruitMasteryModeDrop", {
        Title = "Bãi quái mục tiêu",
        Values = fmModeLabels,
        Default = valToFmMode[_G.FruitMasteryMode] or fmModeLabels[1],
        Callback = function(v) _G.FruitMasteryMode = fmModeToVal[v] or "Quest" end,
    })

    local FruitSkillsSection = FruitMasteryTab:AddSection("Chiêu thức kết liễu")

    FruitSkillsSection:AddToggle("FruitMasterySkillZToggle", {
        Title = "Dùng chiêu Z",
        Default = _G.FruitMasterySkillZ,
        Callback = function(v) _G.FruitMasterySkillZ = v end,
    })
    FruitSkillsSection:AddToggle("FruitMasterySkillXToggle", {
        Title = "Dùng chiêu X",
        Default = _G.FruitMasterySkillX,
        Callback = function(v) _G.FruitMasterySkillX = v end,
    })
    FruitSkillsSection:AddToggle("FruitMasterySkillCToggle", {
        Title = "Dùng chiêu C",
        Default = _G.FruitMasterySkillC,
        Callback = function(v) _G.FruitMasterySkillC = v end,
    })
    FruitSkillsSection:AddToggle("FruitMasterySkillVToggle", {
        Title = "Dùng chiêu V",
        Default = _G.FruitMasterySkillV,
        Callback = function(v) _G.FruitMasterySkillV = v end,
    })
    FruitSkillsSection:AddToggle("FruitMasterySkillFToggle", {
        Title = "Dùng chiêu F",
        Description = "Mặc định tắt để tránh bay lệch bãi quái.",
        Default = _G.FruitMasterySkillF,
        Callback = function(v) _G.FruitMasterySkillF = v end,
    })
    FruitSkillsSection:AddToggle("FruitMasteryAllowM1Toggle", {
        Title = "Đánh thường M1 của Trái khi chờ hồi chiêu",
        Description = "Nên bật với các trái có M1 như Ice, Light, Kitsune, T-Rex, Buddha.",
        Default = _G.FruitMasteryAllowM1,
        Callback = function(v) _G.FruitMasteryAllowM1 = v end,
    })
end)
RunService.Heartbeat:Wait()

-- ==================== TAB 4: XƯƠNG & ĐỒ ====================
local ResourceTab = UITabs.Resource
runFeature("Giao diện Xương & Đồ", function()
    local BoneSection = ResourceTab:AddSection("Xương & Quay Death King (Biển 3)")

    local boneStatusParagraph = BoneSection:AddParagraph({
        Title = "Xương & lượt quay hiện tại",
        Content = tostring(RuntimeEnv.HAOTOOL_BONE_STATUS or "Sẵn sàng kiểm tra số Xương và lượt quay Death King."),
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

    BoneSection:AddToggle("AutoFarmBone", {
        Title = "Tự động farm Xương (Lâu đài ma)",
        Description = "Đánh quái tại Haunted Castle để tích Xương.",
        Default = _G.AutoFarmBone,
        Callback = function(v) _G.AutoFarmBone = v end,
    })

    BoneSection:AddToggle("AutoRandomBoneToggle", {
        Title = "Tự động quay Xương (Death King)",
        Description = "Tự quay Random Surprise (50 Xương/lượt, tối đa 10 lượt mỗi 2 giờ).",
        Default = _G.AutoRandomBone,
        Callback = function(v)
            _G.AutoRandomBone = v
            local br = RuntimeEnv.HAOTOOL_BONE_RANDOMIZER
            if v then
                if br and br.ResetCooldown then br.ResetCooldown() end
                task.spawn(function()
                    if br and br.CheckStatus then br.CheckStatus(true) end
                end)
            else
                notify("Quay Xương", "Đã tắt tự động quay Xương.", 3)
            end
        end,
    })

    BoneSection:AddButton({
        Title = "Quay 1 lượt (50 Xương)",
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

    BoneSection:AddButton({
        Title = "Xả hết Xương đang có",
        Description = "Quay liên tiếp cho tới khi hết Xương hoặc hết 10/10 lượt.",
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

    BoneSection:AddButton({
        Title = "Kiểm tra số Xương & lượt quay",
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

    local SpecialItemSection = ResourceTab:AddSection("Vật phẩm mở Boss & mở Võ")

    local specialItemParagraph = SpecialItemSection:AddParagraph({
        Title = "Vật phẩm đặc biệt trong túi",
        Content = (RuntimeEnv.HAOTOOL_SPECIAL_ITEMS and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetStatus and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetStatus())
            or "Đang kiểm tra Hallow/Fire Essence, Fist, Chalice, Keys...",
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

    SpecialItemSection:AddToggle("AutoSummonBossItemsToggle", {
        Title = "Tự dùng vật phẩm triệu hồi & đánh Boss",
        Description = "Mặc định BẬT — Hallow Essence (Soul Reaper), Fist of Darkness (nạp máy Cyborg / mở Darkbeard), Sweet & God's Chalice (Dough King / rip_indra).",
        Default = _G.AutoSummonBossItems,
        Callback = function(v)
            _G.AutoSummonBossItems = v
            local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
            if v then
                if sp and sp.ClearBackoff then sp.ClearBackoff() end
                RuntimeEnv._modeCacheAt = 0
                notify("Vật phẩm mở Boss", "Đã bật tự triệu hồi và đánh Boss khi có vật phẩm.", 5)
            else
                if sp and sp.StopOneShot then sp.StopOneShot() end
                stopFarmMovement()
            end
        end,
    })

    SpecialItemSection:AddToggle("PreferFistForCyborgToggle", {
        Title = "🤖 Ưu tiên nạp Fist of Darkness mở máy Cyborg trước (nếu chưa mở)",
        Description = "Mặc định BẬT — nhặt được Fist of Darkness sẽ tự kiểm tra & nạp máy Order (Hot & Cold) lưu vĩnh viễn cho Tộc Cyborg trước; nếu máy đã nạp sẵn sẽ mang đi triệu hồi Darkbeard.",
        Default = _G.PreferFistForCyborg,
        Callback = function(v)
            _G.PreferFistForCyborg = v
            if RuntimeEnv.HAOTOOL_SPECIAL_ITEMS and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.ClearBackoff then
                RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.ClearBackoff()
            end
            RuntimeEnv._modeCacheAt = 0
        end,
    })

    SpecialItemSection:AddToggle("AutoUnlockMeleeItemsToggle", {
        Title = "🗝️ Tự dùng Chìa khóa & Vật phẩm rơi ra (Mở Võ V2 / Kiếm / Tộc / Raid)",
        Description = "Mặc định BẬT — tự dùng ngay Library Key (Võ Chân V2), Water Key (Võ Cá V2), Hidden Key (Kiếm Rengoku), Fire Essence (Dragon Talon), Core Brain (Tộc Cyborg), Red Key (Raid Dough), Holy Torch (5 đuốc Tushita), Relic (Saber).",
        Default = _G.AutoUnlockMeleeItems,
        Callback = function(v)
            _G.AutoUnlockMeleeItems = v
            local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
            if v then
                if sp and sp.ClearBackoff then sp.ClearBackoff() end
                RuntimeEnv._modeCacheAt = 0
                notify("Chìa khóa & Vật phẩm rơi", "Đã bật tự dùng ngay mọi chìa khóa mở Võ V2 / Kiếm / Tộc / Raid khi rơi vào túi.", 5)
            else
                if sp and sp.StopOneShot then sp.StopOneShot() end
                stopFarmMovement()
            end
        end,
    })

    SpecialItemSection:AddButton({
        Title = "Triệu hồi & đánh Soul Reaper (Hallow Essence)",
        Callback = function()
            task.spawn(function()
                local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
                if sp and sp.RunOneShot then sp.RunOneShot("hallow") end
            end)
        end,
    })

    SpecialItemSection:AddButton({
        Title = "Nộp Fire Essence cho Uzoth (Dragon Talon)",
        Callback = function()
            task.spawn(function()
                local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
                if sp and sp.RunOneShot then sp.RunOneShot("fire") end
            end)
        end,
    })

    SpecialItemSection:AddButton({
        Title = "Kích hoạt ngay vật phẩm đang có trong túi",
        Callback = function()
            task.spawn(function()
                local sp = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
                if sp and sp.RunOneShot then sp.RunOneShot("any") end
            end)
        end,
    })

    local ChestObsSection = ResourceTab:AddSection("Rương & Haki Quan Sát")

    ChestObsSection:AddToggle("AutoFarmChest", {
        Title = "Tự động nhặt Rương",
        Default = _G.AutoFarmChest,
        Callback = function(v) _G.AutoFarmChest = v end,
    })

    ChestObsSection:AddToggle("AutoFarmObs", {
        Title = "Tự động luyện Haki Quan Sát",
        Description = "Bay tới bãi quái phá Logia để cày né, hết né tự bay lên hồi.",
        Default = _G.AutoFarmObs,
        Callback = function(v)
            _G.AutoFarmObs = v
            ObsTrainer.Reset()
            stopFarmMovement()
            if v then
                activateObservation(true)
                notify("Luyện Haki Quan Sát", "Đã bắt đầu cày né Haki Quan Sát.", 4)
            else
                notify("Luyện Haki Quan Sát", "Đã dừng luyện Haki Quan Sát.", 3)
            end
        end,
    })

    ChestObsSection:AddButton({
        Title = "Kiểm tra điểm kinh nghiệm Haki Quan Sát",
        Callback = function()
            task.spawn(function()
                notify("Haki Quan Sát", ObsTrainer.CheckExp(), 7)
            end)
        end,
    })
end)

-- ==================== TAB 5: BOSS & SỰ KIỆN ====================
local BossEventTab = UITabs.BossEvent
runFeature("Giao diện Boss & Sự kiện", function()
    local FarmBossSection = BossEventTab:AddSection("Săn Boss & Nhà máy")

    refreshBossCache()
    if #currentBossNames > 0 and (_G.SelectedBoss == "" or not table.find(currentBossNames, _G.SelectedBoss)) then
        _G.SelectedBoss = currentBossNames[1]
    end

    bossStatusParagraph = FarmBossSection:AddParagraph({
        Title = "Trạng thái Boss trong phòng",
        Content = bossStatusSummary,
    })

    FarmBossSection:AddToggle("AutoFarmBoss", {
        Title = "Tự động đánh Boss đã chọn",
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
        Title = "Chọn Boss mục tiêu",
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
            notify("Danh sách Boss", "Đã cập nhật trạng thái " .. #currentBossNames .. " Boss.", 3)
        end
    end

    FarmBossSection:AddButton({
        Title = "Làm mới danh sách Boss",
        Callback = function() refreshBossInterface(true) end,
    })

    FarmBossSection:AddToggle("AutoFactory", {
        Title = "Tự động đánh Nhà Máy (Biển 2)",
        Description = "Tự bay tới phá Lõi (Core) khi sự kiện Nhà Máy mở.",
        Default = _G.AutoFactory,
        Callback = function(v)
            _G.AutoFactory = v
            if not v and not _G.AutoFarmLevel and not _G.AutoFarmMastery
                and not _G.AutoFarmBoss and not _G.AutoFarmSeaBeast then
                stopFarmMovement()
            end
        end,
    })

    local FarmEventSection = BossEventTab:AddSection("Sự kiện thế giới")

    local eventStatusParagraph = FarmEventSection:AddParagraph({
        Title = "Trạng thái sự kiện máy chủ",
        Content = EventModule.GetSummary and EventModule.GetSummary() or "Đang quét...",
    })

    local lastEventSummaryRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and (_G.MultiAccMode and 6.0 or 4.0) or 10.0)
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
        Title = "Thông báo khi có sự kiện",
        Description = "Báo Magnet, Boss Thức Tỉnh, Full Moon, Mirage, Kitsune, Sea Dungeon U31, Quà :00 / Krampus, Boss hiếm.",
        Default = _G.EventNotifier,
        Callback = function(v) _G.EventNotifier = v end,
    })

    FarmEventSection:AddToggle("AutoEventBossToggle", {
        Title = "Tự săn tất cả Boss sự kiện hiếm",
        Description = "Darkbeard, Cursed Captain, Order, rip_indra, Dough King, Cake Prince, Soul Reaper, Tyrant, Krampus, Sea Boss U31.",
        Default = _G.AutoEventBoss,
        Callback = function(v)
            _G.AutoEventBoss = v
            if not v then stopFarmMovement() end
        end,
    })

    FarmEventSection:AddToggle("AutoDarkbeardToggle", {
        Title = "Tự săn Râu Đen (Darkbeard — Biển 2)",
        Default = _G.AutoDarkbeard,
        Callback = function(v)
            _G.AutoDarkbeard = v
            if not v then stopFarmMovement() end
        end,
    })

    local FistDarknessSection = BossEventTab:AddSection("Săn Key Râu Đen (Fist of Darkness · Biển 2)")

    FistDarknessSection:AddToggle("AutoFistOfDarknessToggle", {
        Title = "Tự kiếm Key Râu Đen (Fist of Darkness — Biển 2)",
        Description = "Tự sang Biển 2 (nếu cần), quét rương 12 đảo và lái thuyền săn Sea Beast Biển 2 tới khi rơi Fist of Darkness.",
        Default = _G.AutoFistOfDarkness,
        Callback = function(v)
            _G.AutoFistOfDarkness = v
            RuntimeEnv._modeCacheAt = 0
            if RaceModule.ResetProbe then RaceModule.ResetProbe() end
            if v then
                notify("Key Râu Đen", "Đã bật tự kiếm Fist of Darkness (" .. tostring(_G.FistHuntMethod) .. ").", 5)
            else
                stopFarmMovement()
            end
        end,
    })

    FistDarknessSection:AddDropdown("FistHuntMethodDrop", {
        Title = "Phương pháp săn Key Râu Đen",
        Values = {
            "Hybrid (Quét Rương 1 vòng → Săn Sea Beast Biển 2)",
            "Săn Sea Beast Biển 2 (nhanh nhất)",
            "Quét Rương Biển 2 + Đổi server (Server Hop)",
        },
        Default = _G.FistHuntMethod,
        Callback = function(v)
            _G.FistHuntMethod = v
            if RaceModule.ResetProbe then RaceModule.ResetProbe() end
        end,
    })

    FistDarknessSection:AddToggle("AutoSummonDarkbeardWithFistToggle", {
        Title = "Có Key tự triệu hồi & đánh Râu Đen (Darkbeard)",
        Description = "Tắt để giữ an toàn Key trong Balo; bật để tự mang ra Dark Arena gọi và đánh Darkbeard.",
        Default = _G.AutoSummonDarkbeardWithFist,
        Callback = function(v) _G.AutoSummonDarkbeardWithFist = v end,
    })

    FistDarknessSection:AddButton({
        Title = "Kiểm tra trạng thái Key Râu Đen & Cyborg",
        Callback = function()
            task.spawn(function()
                if RaceModule.CheckCyborgFistStatus then
                    notify("Key Râu Đen & Cyborg", RaceModule.CheckCyborgFistStatus(), 9)
                end
            end)
        end,
    })

    local DoughKingSection = BossEventTab:AddSection("Săn Boss Dough King / Vua Bột (Mirror Fractal · Biển 3)")

    local doughKingStatusParagraph = DoughKingSection:AddParagraph({
        Title = "Tiến độ & Trạng thái Dough King",
        Content = "Bật Auto Dough King hoặc bấm nút 'Kiểm tra tiến độ Dough King' bên dưới để xem Ca Cao & 500 quái.",
    })

    local lastDkStatusRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local vis = RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
            task.wait(vis and (_G.AutoDoughKing and 3.5 or 12.0) or 10.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and doughKingStatusParagraph and doughKingStatusParagraph.SetDesc
                and EventModule.GetDoughKingStatus then
                local st = EventModule.GetDoughKingStatus(false)
                if st ~= lastDkStatusRendered then
                    lastDkStatusRendered = st
                    pcall(function() doughKingStatusParagraph:SetDesc(st) end)
                end
            end
        end
    end)

    DoughKingSection:AddToggle("AutoDoughKingToggle", {
        Title = "👑 Tự động săn & triệu hồi Boss Dough King (Vua Bột — Biển 3)",
        Description = "Tự sang Biển 3 (Lv ≥ 1500) → cày 10 Ca Cao → Săn Elite/Cầu mộ lấy God's Chalice → Ghép Sweet Chalice → Dọn 500 quái Cake → Mở cổng Gương & hạ Dough King.",
        Default = _G.AutoDoughKing,
        Callback = function(v)
            _G.AutoDoughKing = v
            RuntimeEnv._modeCacheAt = 0
            if v then
                notify("👑 Auto Dough King", "Đã bật tự động săn & triệu hồi Boss Dough King (Vua Bột)!", 5)
            else
                stopFarmMovement()
            end
        end,
    })

    DoughKingSection:AddDropdown("DoughKingModeDrop", {
        Title = "Chế độ săn Dough King",
        Values = (EventModule.GetDoughKingModes and EventModule.GetDoughKingModes()) or {
            "Tự động toàn trình (10 Cocoa → Săn Elite/Cầu mộ → Ghép Chén → 500 Quái → Mở Dough King)",
            "Săn God's Chalice nhanh (10 Cocoa → Elite + Quét Rương + Hop Server)",
            "Chỉ Dọn 500 Quái Cake Land & Mở Dough King khi có sẵn Chén",
        },
        Default = _G.DoughKingMode,
        Callback = function(v)
            _G.DoughKingMode = v
            RuntimeEnv._modeCacheAt = 0
        end,
    })

    DoughKingSection:AddToggle("DoughKingSafeBufferToggle", {
        Title = "Chốt an toàn 485/500 quái khi chưa có Sweet Chalice",
        Description = "Mặc định BẬT để người lạ không mở nhầm Cake Prince làm mất 500 quái. Tắt nếu đi cùng đồng đội đang cầm sẵn Sweet Chalice.",
        Default = _G.DoughKingSafeBuffer,
        Callback = function(v)
            _G.DoughKingSafeBuffer = v
        end,
    })

    DoughKingSection:AddButton({
        Title = "Kiểm tra tiến độ Dough King (Ca Cao · Chén · Đếm 500 quái)",
        Callback = function()
            task.spawn(function()
                if EventModule.GetDoughKingStatus then
                    local st = EventModule.GetDoughKingStatus(true)
                    if doughKingStatusParagraph and doughKingStatusParagraph.SetDesc then
                        pcall(function() doughKingStatusParagraph:SetDesc(st) end)
                    end
                    notify("👑 Tiến độ Dough King", st, 9)
                end
            end)
        end,
    })

    FarmEventSection:AddToggle("AutoCursedCaptainToggle", {
        Title = "Tự săn Boss Tộc Quỷ (Cursed Captain — Biển 2)",
        Default = _G.AutoCursedCaptain,
        Callback = function(v)
            _G.AutoCursedCaptain = v
            if not v then stopFarmMovement() end
        end,
    })

    FarmEventSection:AddToggle("AutoPirateRaidToggle", {
        Title = "Tự đánh Hải tặc Lâu Đài (Pirate Raid — Biển 3)",
        Default = _G.AutoPirateRaid,
        Callback = function(v)
            _G.AutoPirateRaid = v
            if not v then stopFarmMovement() end
        end,
    })

    FarmEventSection:AddToggle("AutoCakePrinceToggle", {
        Title = "Tự farm Cake Prince thường (500 quái Cake Land — Biển 3)",
        Default = _G.AutoCakePrince,
        Callback = function(v)
            _G.AutoCakePrince = v
            if not v then stopFarmMovement() end
        end,
    })

    FarmEventSection:AddToggle("AutoEliteHunterToggle", {
        Title = "Tự săn Elite Hunter (Biển 3)",
        Description = "Nhận nhiệm vụ tại Mèo và hạ Diablo, Deandre, Urban.",
        Default = _G.AutoEliteHunter,
        Callback = function(v)
            _G.AutoEliteHunter = v
            if not v then stopFarmMovement() end
        end,
    })

    FarmEventSection:AddToggle("AutoMagnetEventToggle", {
        Title = "Tự săn Magnet Event (Update 30)",
        Description = "Săn quái Magnetized vào phút :00–:10 mỗi giờ.",
        Default = _G.AutoMagnetEvent,
        Callback = function(v)
            _G.AutoMagnetEvent = v
            if not v then stopFarmMovement() end
        end,
    })

    FarmEventSection:AddToggle("AutoAwakenedBossToggle", {
        Title = "Tự săn Boss Thức Tỉnh (Biển 1)",
        Default = _G.AutoAwakenedBoss,
        Callback = function(v)
            _G.AutoAwakenedBoss = v
            if not v then stopFarmMovement() end
        end,
    })

    FarmEventSection:AddToggle("AutoHolidayEventToggle", {
        Title = "Tự săn sự kiện theo mùa",
        Description = "Nhặt hộp quà/kẹo/trứng và đánh boss sự kiện mùa.",
        Default = _G.AutoHolidayEvent,
        Callback = function(v)
            _G.AutoHolidayEvent = v
            if not v then stopFarmMovement() end
        end,
    })

    local Christmas2026Section = BossEventTab:AddSection("Sự kiện Giáng Sinh 2026 (Update 31 · North Pole · Krampus)")

    local christmasStatusParagraph = Christmas2026Section:AddParagraph({
        Title = "Trạng thái Giáng Sinh 2026 & Update 31",
        Content = (EventModule and EventModule.GetChristmasStatus and EventModule.GetChristmasStatus(false))
            or "Đang quét North Pole, Quà mỗi giờ (:00), Krampus & Candy...",
    })

    local lastXmasRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 2.0 or 8.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and christmasStatusParagraph and christmasStatusParagraph.SetDesc
                and EventModule and EventModule.GetChristmasStatus then
                local txt = EventModule.GetChristmasStatus(false)
                if txt ~= lastXmasRendered then
                    lastXmasRendered = txt
                    pcall(function() christmasStatusParagraph:SetDesc(txt) end)
                end
            end
        end
    end)

    Christmas2026Section:AddToggle("AutoChristmasEventToggle", {
        Title = "Bật Auto Sự Kiện Giáng Sinh 2026 (Update 31)",
        Description = "Tự đi North Pole (cả 3 Sea), gom Quà :00, giao quà Santa -> 8 ống khói, farm Box/Elf & Krampus.",
        Default = _G.AutoChristmasEvent,
        Callback = function(v)
            _G.AutoChristmasEvent = v
            RuntimeEnv._modeCacheAt = 0
            if not v then
                stopFarmMovement()
            else
                notify("Giáng Sinh 2026", "Đã bật Auto North Pole & Sự Kiện Update 31.", 5)
            end
        end,
    })

    Christmas2026Section:AddToggle("AutoFarmCandyToggle", {
        Title = "Tự động Farm Kẹo (Candy — Đánh quái cùng cấp + Yêu tinh)",
        Description = "Tự gom quái +/- 100 cấp farm Kẹo liên tục ở mọi Sea và hạ Yêu tinh / Hộp quà Giáng Sinh.",
        Default = _G.AutoFarmCandy,
        Callback = function(v)
            _G.AutoFarmCandy = v
            RuntimeEnv._modeCacheAt = 0
            if not v then
                stopFarmMovement()
            else
                notify("🍬 Auto Farm Kẹo", "Đã bật Auto Farm Kẹo (Candy).", 5)
            end
        end,
    })

    Christmas2026Section:AddToggle("CandyIncludeNorthPoleToggle", {
        Title = "Kết hợp giao quà Santa 8 ống khói & Gift Box khi farm Kẹo",
        Description = "Tự ghé North Pole nhận quà Santa & giao 8 ống khói mỗi 30 phút để nhận thêm Kẹo.",
        Default = _G.CandyIncludeNorthPole,
        Callback = function(v) _G.CandyIncludeNorthPole = v end,
    })

    Christmas2026Section:AddToggle("ChristmasHourlyPresentsToggle", {
        Title = "Ưu tiên nhặt Quà Trái Ác Quỷ mỗi giờ (:00)",
        Description = "Tự bay về North Pole quanh mốc :00 (25–27/12/2026), nhặt Quà / Trái rơi và cất rương an toàn.",
        Default = _G.ChristmasHourlyPresents,
        Callback = function(v) _G.ChristmasHourlyPresents = v end,
    })

    Christmas2026Section:AddToggle("ChristmasDeliveriesToggle", {
        Title = "Tự nhận Santa & giao Kẹo tới 8 Ống Khói",
        Description = "Nhận Candy Bag từ Santa Claus và tự bay giao đủ 8 ống khói tại North Pole.",
        Default = _G.ChristmasDeliveries,
        Callback = function(v) _G.ChristmasDeliveries = v end,
    })

    Christmas2026Section:AddToggle("ChristmasFarmGiftBoxesToggle", {
        Title = "Tự đập Gift Box & farm Elf kiếm Stockings / Ornaments",
        Description = "Phá hộp quà sự kiện và hạ Yêu tinh / Cướp quà tại North Pole.",
        Default = _G.ChristmasFarmGiftBoxes,
        Callback = function(v) _G.ChristmasFarmGiftBoxes = v end,
    })

    Christmas2026Section:AddToggle("ChristmasAutoKrampusToggle", {
        Title = "Tự triệu hồi & săn Boss Krampus (10 Stockings + 30 Ornaments)",
        Description = "Nộp đủ nguyên liệu cho Tree Elf / vào cổng Krampus Lair và hạ Krampus.",
        Default = _G.ChristmasAutoKrampus,
        Callback = function(v)
            _G.ChristmasAutoKrampus = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    Christmas2026Section:AddToggle("ChristmasAutoGachaToggle", {
        Title = "Tự động Random Kẹo khi đủ 250 Kẹo (Festive Gacha)",
        Description = "Khi đủ 250 Kẹo tự bay tới Zioles -> chọn Festive Gacha -> quay Vòng Quay Lễ Hội Mùa Đông -> tự cất Trái (chạy cả ngoài North Pole).",
        Default = _G.ChristmasAutoGacha,
        Callback = function(v)
            _G.ChristmasAutoGacha = v
            if v and EventModule and EventModule.ResetWinterGachaTimer then
                EventModule.ResetWinterGachaTimer()
            end
        end,
    })

    Christmas2026Section:AddButton({
        Title = "🎄 Bay tới Đảo North Pole (Cả 3 Sea)",
        Callback = function()
            task.spawn(function()
                if EventModule and EventModule.TeleportToNorthPole then
                    EventModule.TeleportToNorthPole()
                end
            end)
        end,
    })

    Christmas2026Section:AddButton({
        Title = "🎰 Quay Festive Winter Gacha ngay (250 Candy)",
        Callback = function()
            task.spawn(function()
                if EventModule and EventModule.RollWinterGachaNow then
                    EventModule.RollWinterGachaNow()
                end
            end)
        end,
    })

    Christmas2026Section:AddButton({
        Title = "🔬 Bay tới Mysterious Scientist (Skill Tree · Biển 3)",
        Callback = function()
            task.spawn(function()
                if EventModule and EventModule.TeleportToScientistU31 then
                    EventModule.TeleportToScientistU31()
                end
            end)
        end,
    })
end)
RunService.Heartbeat:Wait()

-- ==================== TAB 6: SĂN BIỂN ====================
local SeaHuntTab = UITabs.SeaHunt
runFeature("Giao diện Săn biển", function()
    local sh = RuntimeEnv.HAOTOOL_SEA_HUNT
    local dangerLabels = (sh and sh.GetDangerLabels and sh.GetDangerLabels()) or {
        "Danger 6 (??? — Mirage / Kitsune / Tiền Sử / Leviathan)",
    }
    local boatLabels = (sh and sh.GetBoatOptions and sh.GetBoatOptions()) or { "Guardian", "Miracle", "Dinghy" }

    local SeaBoatSection = SeaHuntTab:AddSection("Radar & Lái thuyền Săn biển")

    local seaRadarParagraph = SeaBoatSection:AddParagraph({
        Title = "Radar biển & đảo đặc biệt",
        Content = (sh and sh.GetLiveRadarSummary and sh.GetLiveRadarSummary()) or "Đang quét Mirage / Kitsune / Tiền Sử / Sea Beast...",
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

    SeaBoatSection:AddToggle("AutoSailSeaEventToggle", {
        Title = "Tự mua thuyền & lái ra vùng Săn biển",
        Description = "Tự lấy thuyền tại bến, tiến ra đúng vùng Danger đã chọn và xử lý sự kiện biển.",
        Default = _G.AutoSailSeaEvent,
        Callback = function(v)
            _G.AutoSailSeaEvent = v
            RuntimeEnv._modeCacheAt = 0
            if not v then
                stopFarmMovement()
            else
                notify("Săn biển", "Đã bật tự lái thuyền ra " .. tostring(_G.SeaDangerLevel) .. ".", 5)
            end
        end,
    })

    SeaBoatSection:AddDropdown("SeaDangerLevelDrop", {
        Title = "Vùng Sea Danger (Biển 3)",
        Values = dangerLabels,
        Default = _G.SeaDangerLevel,
        Callback = function(v) _G.SeaDangerLevel = v end,
    })

    SeaBoatSection:AddDropdown("SelectedBoatNameDrop", {
        Title = "Loại thuyền tự mua",
        Description = "Tự lùi xuống Guardian / Dinghy nếu chưa mở khóa thuyền đã chọn.",
        Values = boatLabels,
        Default = _G.SelectedBoatName,
        Callback = function(v) _G.SelectedBoatName = v end,
    })

    SeaBoatSection:AddSlider("SeaBoatSpeedSlider", {
        Title = "Tốc độ lướt thuyền",
        Min = 100,
        Max = 350,
        Default = _G.SeaBoatSpeed,
        Rounding = 0,
        Callback = function(v) _G.SeaBoatSpeed = v end,
    })

    SeaBoatSection:AddButton({
        Title = "Mua & triệu hồi thuyền ngay tại bến",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.SpawnBoatNow then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.SpawnBoatNow()
                end
            end)
        end,
    })

    local SeaCombatSection = SeaHuntTab:AddSection("Quái biển & Tàu hải tặc")

    SeaCombatSection:AddToggle("AutoHuntSeaBeastToggle", {
        Title = "Tự săn Sea Beast & Rumbling Waters",
        Description = "Bay vòng né tia nước và tự đổi Trái · Võ · Kiếm · Súng xả toàn bộ chiêu Z/X/C/V/F.",
        Default = _G.AutoHuntSeaBeast,
        Callback = function(v) _G.AutoHuntSeaBeast = v end,
    })

    SeaCombatSection:AddToggle("AutoHuntTerrorsharkToggle", {
        Title = "Tự săn Terrorshark",
        Default = _G.AutoHuntTerrorshark,
        Callback = function(v) _G.AutoHuntTerrorshark = v end,
    })

    SeaCombatSection:AddToggle("AutoHuntSeaMobsToggle", {
        Title = "Tự diệt Piranha / Shark / Fish Crew",
        Default = _G.AutoHuntSeaMobs,
        Callback = function(v) _G.AutoHuntSeaMobs = v end,
    })

    SeaCombatSection:AddToggle("AutoHuntShipRaidToggle", {
        Title = "Tự đánh Tàu Hải Tặc & Tàu Ma",
        Default = _G.AutoHuntShipRaid,
        Callback = function(v) _G.AutoHuntShipRaid = v end,
    })

    SeaCombatSection:AddToggle("AutoFarmSeaBeast", {
        Title = "Săn Sea Beast & Tàu quanh vị trí hiện tại (không lái thuyền)",
        Description = "Tự xả full chiêu đa vũ khí khi Sea Beast hoặc Tàu xuất hiện gần bạn.",
        Default = _G.AutoFarmSeaBeast,
        Callback = function(v)
            _G.AutoFarmSeaBeast = v
            if not v and not _G.AutoFarmLevel and not _G.AutoFarmMastery
                and not _G.AutoFarmBoss and not _G.AutoFactory then
                stopFarmMovement()
            end
        end,
    })

    local SeaSkillSection = SeaHuntTab:AddSection("Cài đặt Vũ khí & Chiêu khi Săn biển")

    SeaSkillSection:AddToggle("SeaUseMeleeToggle", {
        Title = "Dùng Võ (Melee) khi săn biển",
        Default = _G.SeaUseMelee,
        Callback = function(v) _G.SeaUseMelee = v end,
    })

    SeaSkillSection:AddToggle("SeaMeleeZToggle", {
        Title = "Võ (Melee) — Chiêu [Z]",
        Default = _G.SeaMeleeZ,
        Callback = function(v) _G.SeaMeleeZ = v end,
    })

    SeaSkillSection:AddToggle("SeaMeleeXToggle", {
        Title = "Võ (Melee) — Chiêu [X]",
        Default = _G.SeaMeleeX,
        Callback = function(v) _G.SeaMeleeX = v end,
    })

    SeaSkillSection:AddToggle("SeaMeleeCToggle", {
        Title = "Võ (Melee) — Chiêu [C]",
        Default = _G.SeaMeleeC,
        Callback = function(v) _G.SeaMeleeC = v end,
    })

    SeaSkillSection:AddToggle("SeaUseFruitToggle", {
        Title = "Dùng Trái Ác Quỷ (Blox Fruit) khi săn biển",
        Default = _G.SeaUseFruit,
        Callback = function(v) _G.SeaUseFruit = v end,
    })

    SeaSkillSection:AddToggle("SeaFruitZToggle", {
        Title = "Trái Ác Quỷ — Chiêu [Z]",
        Default = _G.SeaFruitZ,
        Callback = function(v) _G.SeaFruitZ = v end,
    })

    SeaSkillSection:AddToggle("SeaFruitXToggle", {
        Title = "Trái Ác Quỷ — Chiêu [X]",
        Default = _G.SeaFruitX,
        Callback = function(v) _G.SeaFruitX = v end,
    })

    SeaSkillSection:AddToggle("SeaFruitCToggle", {
        Title = "Trái Ác Quỷ — Chiêu [C]",
        Default = _G.SeaFruitC,
        Callback = function(v) _G.SeaFruitC = v end,
    })

    SeaSkillSection:AddToggle("SeaFruitVToggle", {
        Title = "Trái Ác Quỷ — Chiêu [V]",
        Default = _G.SeaFruitV,
        Callback = function(v) _G.SeaFruitV = v end,
    })

    SeaSkillSection:AddToggle("SeaFruitFToggle", {
        Title = "Trái Ác Quỷ — Chiêu [F]",
        Description = "Mặc định TẮT để tránh chiêu bay làm lệch vị trí; bật nếu dùng trái có F gây sát thương.",
        Default = _G.SeaFruitF,
        Callback = function(v) _G.SeaFruitF = v end,
    })

    SeaSkillSection:AddToggle("SeaUseSwordToggle", {
        Title = "Dùng Kiếm (Sword) khi săn biển",
        Default = _G.SeaUseSword,
        Callback = function(v) _G.SeaUseSword = v end,
    })

    SeaSkillSection:AddToggle("SeaSwordZToggle", {
        Title = "Kiếm (Sword) — Chiêu [Z]",
        Default = _G.SeaSwordZ,
        Callback = function(v) _G.SeaSwordZ = v end,
    })

    SeaSkillSection:AddToggle("SeaSwordXToggle", {
        Title = "Kiếm (Sword) — Chiêu [X]",
        Default = _G.SeaSwordX,
        Callback = function(v) _G.SeaSwordX = v end,
    })

    SeaSkillSection:AddToggle("SeaUseGunToggle", {
        Title = "Dùng Súng (Gun) khi săn biển",
        Default = _G.SeaUseGun,
        Callback = function(v) _G.SeaUseGun = v end,
    })

    SeaSkillSection:AddToggle("SeaGunZToggle", {
        Title = "Súng (Gun) — Chiêu [Z]",
        Default = _G.SeaGunZ,
        Callback = function(v) _G.SeaGunZ = v end,
    })

    SeaSkillSection:AddToggle("SeaGunXToggle", {
        Title = "Súng (Gun) — Chiêu [X]",
        Default = _G.SeaGunX,
        Callback = function(v) _G.SeaGunX = v end,
    })

    local SeaIslandSection = SeaHuntTab:AddSection("Đảo đặc biệt & Hầm ngục (Mirage · Kitsune · Tiền Sử · Băng · Dungeon U31)")

    SeaIslandSection:AddToggle("AutoMirageIslandToggle", {
        Title = "Tự săn Đảo Bí Ẩn (Mirage Island)",
        Description = "Tự bay tới đảo, dọn Rương và tìm Advanced Fruit Dealer.",
        Default = _G.AutoMirageIsland,
        Callback = function(v)
            _G.AutoMirageIsland = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    SeaIslandSection:AddToggle("AutoMirageChestToggle", {
        Title = "Tự nhặt Rương trên Đảo Bí Ẩn",
        Default = _G.AutoMirageChest,
        Callback = function(v) _G.AutoMirageChest = v end,
    })

    SeaIslandSection:AddToggle("AutoKitsuneIslandToggle", {
        Title = "Tự săn Đảo Kitsune (gom Azure Embers)",
        Default = _G.AutoKitsuneIsland,
        Callback = function(v)
            _G.AutoKitsuneIsland = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    SeaIslandSection:AddToggle("AutoPrehistoricIslandToggle", {
        Title = "Tự săn Đảo Tiền Sử (Volcano & Trứng Rồng)",
        Description = "Kích hoạt Volcano Skull, bịt khe Lava, diệt Lava Golem và nhặt Dragon Egg.",
        Default = _G.AutoPrehistoricIsland,
        Callback = function(v)
            _G.AutoPrehistoricIsland = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    SeaIslandSection:AddToggle("AutoFrozenDimensionToggle", {
        Title = "Tự dừng & hỗ trợ Đảo Băng Leviathan",
        Default = _G.AutoFrozenDimension,
        Callback = function(v)
            _G.AutoFrozenDimension = v
            RuntimeEnv._modeCacheAt = 0
            if not v then stopFarmMovement() end
        end,
    })

    SeaIslandSection:AddToggle("AutoSeaDungeonToggle", {
        Title = "Tự săn Sea Dungeon / Lair & Fruit Shards (Update 31)",
        Description = "Phát hiện Sea Dungeon Biển 3, phá Shrine/Gas Conduit, hạ Boss (Ancient Beast, Kitsune Lord, Gas Knight, Zero, Lucien) & nhặt Shard/Relic.",
        Default = _G.AutoSeaDungeon,
        Callback = function(v)
            _G.AutoSeaDungeon = v
            RuntimeEnv._modeCacheAt = 0
            if not v then
                stopFarmMovement()
            else
                notify("Sea Dungeon U31", "Đã bật Auto Sea Dungeon / Fruit Shards (Update 31).", 5)
            end
        end,
    })

    SeaIslandSection:AddToggle("DungeonUnequipForMirrorToggle", {
        Title = "Tự cất Kiếm / Súng trước khi vào cổng Mirror (Update 31)",
        Description = "Chống bản sao Mirror dùng Kiếm/Súng khi kích hoạt cổng Hầm ngục.",
        Default = _G.DungeonUnequipForMirror,
        Callback = function(v) _G.DungeonUnequipForMirror = v end,
    })

    SeaIslandSection:AddButton({
        Title = "Bay tới Đảo Bí Ẩn (Mirage)",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland("mirage")
                end
            end)
        end,
    })

    SeaIslandSection:AddButton({
        Title = "Bay tới Đảo Kitsune",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland("kitsune")
                end
            end)
        end,
    })

    SeaIslandSection:AddButton({
        Title = "Bay tới Đảo Tiền Sử (Prehistoric)",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland("prehistoric")
                end
            end)
        end,
    })

    SeaIslandSection:AddButton({
        Title = "🏰 Bay tới Sea Dungeon / Lair (Update 31)",
        Callback = function()
            task.spawn(function()
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.TeleportToSpecialIsland("dungeon")
                end
            end)
        end,
    })

    SeaIslandSection:AddButton({
        Title = "🔬 Bay tới Mysterious Scientist (Skill Tree · Biển 3)",
        Callback = function()
            task.spawn(function()
                if EventModule and EventModule.TeleportToScientistU31 then
                    EventModule.TeleportToScientistU31()
                end
            end)
        end,
    })
end)

-- ==================== TAB 7: ĐỘT KÍCH ====================
local RaidTab = UITabs.Raid
runFeature("Giao diện Đột kích", function()
    local RaidMainSection = RaidTab:AddSection("Đột kích Trái & Thức tỉnh")

    RaidMainSection:AddToggle("AutoRaidToggle", {
        Title = "Tự động mua Chip & bắt đầu Đột kích",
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
        Title = "Tự động đánh quái trong Đột kích",
        Description = "Tự đánh sạch quái và chuyển đảo 1 → 5.",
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

    RaidMainSection:AddToggle("AutoFarmFragment", {
        Title = "Tự động cày Mảnh (Fragment)",
        Description = "Tự mua chip, bắt đầu đột kích và đánh quái liên tục để cày Mảnh.",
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

    RaidMainSection:AddDropdown("RaidChipDrop", {
        Title = "Loại Chip đột kích",
        Values = RaidChips,
        Default = _G.RaidChip,
        Callback = function(v) _G.RaidChip = v end,
    })

    RaidMainSection:AddToggle("UseCheapFruitForRaidToggle", {
        Title = "Ưu tiên dùng Trái rẻ để đổi Chip",
        Description = "Lấy trái rẻ nhất trong túi đổi Chip (không bao giờ dùng trái ≥ 1M Beli).",
        Default = _G.UseCheapFruitForRaid,
        Callback = function(v) _G.UseCheapFruitForRaid = v end,
    })

    RaidMainSection:AddDropdown("RaidMaxFruitPriceDrop", {
        Title = "Giá Trái tối đa dùng để đổi Chip",
        Values = raidPriceLabels,
        Default = raidPriceValueToLabel[tonumber(_G.RaidMaxFruitPrice)] or raidPriceLabels[3],
        Callback = function(v)
            _G.RaidMaxFruitPrice = raidPriceLabelToValue[v] or 600000
        end,
    })

    RaidMainSection:AddToggle("AutoAwakeningToggle", {
        Title = "Tự động thức tỉnh kỹ năng",
        Default = _G.AutoAwakening,
        Callback = function(v) _G.AutoAwakening = v end,
    })

    RaidMainSection:AddButton({
        Title = "Bắt đầu Đột kích ngay",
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
                    notify("Đột kích", "Đã bắt đầu đột kích " .. tostring(_G.RaidChip) .. ".", 3)
                end
            end)
        end,
    })

    local LawRaidSection = RaidTab:AddSection("Raid Law (Order — Biển 2)")

    LawRaidSection:AddToggle("AutoLawRaidToggle", {
        Title = "Tự động Raid Law (1.000 Mảnh/lượt)",
        Description = "Tự mua Law Microchip, triệu hồi và hạ boss Order tại Hot & Cold.",
        Default = _G.AutoLawRaid,
        Callback = function(v)
            _G.AutoLawRaid = v
            if v then
                if type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
                    RuntimeEnv.HAOTOOL_RESET_RAID_FN()
                end
                if WorldSea ~= 2 then
                    notify("Raid Law", "Raid Law chỉ mở tại Biển 2 (Hot & Cold Lab).", 4)
                end
            else
                stopFarmMovement()
            end
        end,
    })

    LawRaidSection:AddButton({
        Title = "Chạy 1 lượt Raid Law ngay",
        Callback = function()
            task.spawn(function()
                if stepLawRaid then stepLawRaid(true) end
            end)
        end,
    })
end)
RunService.Heartbeat:Wait()

-- ==================== TAB 8: TRÁI ÁC QUỶ ====================
local FruitTab = UITabs.Fruit
runFeature("Giao diện Trái ác quỷ", function()
    local FruitHopSection = FruitTab:AddSection("Hop Server Nhặt Trái Tự Động (Săn Trái Liên Tục)")

    local fruitHopStatusParagraph = FruitHopSection:AddParagraph({
        Title = "Trạng thái Săn & Hop Trái",
        Content = tostring(RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS or "Bật công tắc bên dưới để tự quét bản đồ, nhặt & cất Trái rồi đổi Server liên tục."),
    })

    local lastFruitHopRendered = nil
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 1.2 or 5.0)
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                and fruitHopStatusParagraph and fruitHopStatusParagraph.SetDesc then
                local txt = tostring(RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS or lastFruitStatus or "")
                if txt ~= "" and txt ~= lastFruitHopRendered then
                    lastFruitHopRendered = txt
                    pcall(function() fruitHopStatusParagraph:SetDesc(txt) end)
                end
            end
        end
    end)

    FruitHopSection:AddToggle("ServerHopNoFruitToggle", {
        Title = "Tự động Hop Server Nhặt & Cất Trái liên tục",
        Description = "Quét Trái toàn bản đồ + tự dọn Nhà Máy / Boss Tộc Quỷ / Boss Server / Pirate Raid (nếu bật bên dưới) xong mới Hop sang phòng mới.",
        Default = _G.ServerHopNoFruit,
        Callback = function(v)
            local prevMode = getActiveMovementMode(true)
            local wasFruitMode = (prevMode == "fruit" or prevMode == "hop_hunt" or (prevMode == "factory" and not _G.AutoFactory))
            _G.ServerHopNoFruit = v
            RuntimeEnv._modeCacheAt = 0
            if uiInitializing then return end
            if v then
                RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO = true
                _G.AutoCollectFruit = true
                _G.AutoStoreFruit = true
                local optCol = Fluent and Fluent.Options and Fluent.Options.AutoCollectFruitToggle
                if optCol and optCol.Value ~= true and optCol.SetValue then
                    pcall(function() optCol:SetValue(true) end)
                end
                local optStore = Fluent and Fluent.Options and Fluent.Options.AutoStoreFruitToggle
                if optStore and optStore.Value ~= true and optStore.SetValue then
                    pcall(function() optStore:SetValue(true) end)
                end
                if type(RuntimeEnv.HAOTOOL_RESET_FRUIT_HOP_TIMER) == "function" then
                    RuntimeEnv.HAOTOOL_RESET_FRUIT_HOP_TIMER()
                end
                if RuntimeEnv.HAOTOOL_HOP_HUNT and RuntimeEnv.HAOTOOL_HOP_HUNT.Reset then
                    RuntimeEnv.HAOTOOL_HOP_HUNT.Reset()
                end
                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🔍 Đang quét Trái Ác Quỷ, Nhà Máy & Boss Server..."
                notify("🍎 Hop Server Săn Đa Mục Tiêu", "Đã bật tự nhặt Trái, săn Boss/Nhà Máy & tự Hop Server liên tục!", 5)
            else
                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "Đã tắt Hop Server Nhặt Trái."
                if not _G.AutoCollectFruit then
                    activeFruitTarget = nil
                    if wasFruitMode then stopFarmMovement() end
                end
            end
        end,
    })

    FruitHopSection:AddToggle("FruitHopGhoulBossToggle", {
        Title = "👻 Săn Boss Tộc Quỷ (Cursed Captain — Biển 2) nếu có",
        Description = "Mặc định BẬT — gặp Cursed Captain trên Thuyền Ma sẽ tự dịch chuyển vào hạ lấy Hellfire Torch & Ectoplasm xong mới Hop.",
        Default = _G.FruitHopGhoulBoss,
        Callback = function(v)
            _G.FruitHopGhoulBoss = v
            RuntimeEnv._modeCacheAt = 0
        end,
    })

    FruitHopSection:AddToggle("FruitHopAutoBuyGhoulToggle", {
        Title = "🧬 Tự cày đủ 100 Ectoplasm & đổi Tộc Quỷ (Ghoul) khi có Torch",
        Description = "Tắt mặc định để không đè Tộc hiện tại — bật lên để khi rơi Hellfire Torch sẽ khóa Hop, tự cày đủ 100 Ectoplasm và đổi Tộc Ghoul tại Experimic.",
        Default = _G.FruitHopAutoBuyGhoul,
        Callback = function(v)
            _G.FruitHopAutoBuyGhoul = v
            RuntimeEnv._modeCacheAt = 0
        end,
    })

    FruitHopSection:AddToggle("FruitHopFactoryToggle", {
        Title = "🏭 Đánh Nhà Máy (Factory Biển 2 — thưởng Trái) nếu đang mở",
        Description = "Mặc định BẬT — phát hiện Nhà Máy mở Lõi Core sẽ tự bay đánh Top sát thương, chờ nhận & cất Trái thưởng vào Kho xong mới Hop.",
        Default = _G.FruitHopFactory,
        Callback = function(v)
            _G.FruitHopFactory = v
            RuntimeEnv._modeCacheAt = 0
        end,
    })

    FruitHopSection:AddToggle("FruitHopServerBossToggle", {
        Title = "👑 Đánh Boss Server / Boss Raid & Elite nếu có",
        Description = "Mặc định BẬT — tự hạ Darkbeard, Greybeard, rip_indra, Dough King, Cake Prince, Soul Reaper, Boss Thức Tỉnh, Elite Boss đang sống trong phòng rồi mới Hop.",
        Default = _G.FruitHopServerBoss,
        Callback = function(v)
            _G.FruitHopServerBoss = v
            RuntimeEnv._modeCacheAt = 0
        end,
    })

    FruitHopSection:AddToggle("FruitHopPirateRaidToggle", {
        Title = "🏴‍☠️ Đánh Hải Tặc Lâu Đài (Pirate Raid Biển 3 — thưởng Trái) nếu có",
        Description = "Mặc định BẬT — phát hiện đợt Hải tặc tấn công Castle on the Sea sẽ dọn sạch nhận Trái thưởng & cất Kho xong mới Hop.",
        Default = _G.FruitHopPirateRaid,
        Callback = function(v)
            _G.FruitHopPirateRaid = v
            RuntimeEnv._modeCacheAt = 0
        end,
    })

    FruitHopSection:AddToggle("FruitHopAllMapBossToggle", {
        Title = "⚔️ Quét đánh cả Boss Đảo thường đang sống trước khi Hop",
        Description = "Tùy chọn — dọn luôn các Boss đảo thường đang xuất hiện (Ice Admiral, Tide Keeper, Smoke Admiral, Longma, Cake Queen...) trước khi đổi phòng.",
        Default = _G.FruitHopAllMapBoss,
        Callback = function(v)
            _G.FruitHopAllMapBoss = v
            RuntimeEnv._modeCacheAt = 0
        end,
    })

    FruitHopSection:AddSlider("FruitHopDelaySlider", {
        Title = "Thời gian quét bản đồ trước khi Hop (giây)",
        Description = "Mặc định 4 giây để map tải đủ Trái ở xa rồi nhảy phòng ngay nếu không có Trái.",
        Min = 2,
        Max = 15,
        Default = _G.FruitHopDelay,
        Rounding = 0,
        Callback = function(v) _G.FruitHopDelay = v end,
    })

    FruitHopSection:AddToggle("FruitHopPreferLowToggle", {
        Title = "Ưu tiên nhảy vào phòng ít người khi săn Trái",
        Description = "Tắt (mặc định): vào phòng ngẫu nhiên/lâu năm dễ có sẵn Trái · Bật: vào phòng vắng tránh bị tranh.",
        Default = _G.FruitHopPreferLow,
        Callback = function(v) _G.FruitHopPreferLow = v end,
    })

    FruitHopSection:AddButton({
        Title = "Hop Server tìm Trái ngay lập tức",
        Description = "Cất sạch Trái đang giữ vào Kho rồi đổi sang máy chủ mới ngay.",
        Callback = function()
            task.spawn(function()
                if FruitStorage and FruitStorage.FlushBeforeHop then
                    FruitStorage.FlushBeforeHop()
                end
                local preferLow = (_G.FruitHopPreferLow == true)
                notify("🍎 Hop Server Săn Trái", preferLow and "Đang tìm phòng ít người..." or "Đang tìm phòng mới...", 3)
                local ok, res = serverHop(preferLow, _G.LowServerMaxPlayers)
                if not ok then
                    notify("Không thể đổi máy chủ", tostring(res), 6)
                end
            end)
        end,
    })

    local FruitAutoSection = FruitTab:AddSection("Săn Trái & Cất kho tự động")

    FruitAutoSection:AddToggle("AutoFindFruitToggle", {
        Title = "Thông báo khi có Trái xuất hiện",
        Default = _G.AutoFruitFinder,
        Callback = function(v) _G.AutoFruitFinder = v end,
    })

    FruitAutoSection:AddToggle("AutoCollectFruitToggle", {
        Title = "Tự động bay đi nhặt Trái",
        Default = _G.AutoCollectFruit,
        Callback = function(v)
            local wasFruitMode = getActiveMovementMode(true) == "fruit"
            _G.AutoCollectFruit = v
            RuntimeEnv._modeCacheAt = 0
            if not v and not _G.ServerHopNoFruit then
                activeFruitTarget = nil
                if wasFruitMode then stopFarmMovement() end
            end
        end,
    })

    FruitAutoSection:AddToggle("AutoStoreFruitToggle", {
        Title = "Tự động cất Trái vào kho",
        Default = _G.AutoStoreFruit,
        Callback = function(v)
            _G.AutoStoreFruit = v
            if v and FruitStorage and FruitStorage.StoreNow then
                task.spawn(function() FruitStorage.StoreNow(false) end)
            end
        end,
    })

    FruitAutoSection:AddToggle("AutoBuyChipOnDupFruitToggle", {
        Title = "Tự đổi Trái bị trùng (đã có trong Kho) lấy Chip Raid",
        Description = "Mặc định TẮT — bật lên để tại Biển 2/3 (Cấp ≥ 1100), khi nhặt hoặc random trúng Trái đã đầy Kho (< 1M Beli) sẽ tự đổi lấy Special Microchip theo loại Chip ở tab Đột kích.",
        Default = _G.AutoBuyChipOnDupFruit,
        Callback = function(v)
            _G.AutoBuyChipOnDupFruit = v
            if v and FruitStorage and FruitStorage.ExchangeHeldDuplicatesNow then
                task.spawn(function() FruitStorage.ExchangeHeldDuplicatesNow(true) end)
            end
        end,
    })

    FruitAutoSection:AddToggle("AutoRaidOnDupFruitToggle", {
        Title = "⚡ Tự động đi Raid luôn (Đảo 1 → 5) khi đổi Trái trùng ra Chip",
        Description = "Mặc định BẬT — vừa đổi Trái trùng ra Special Microchip (hoặc đang cầm sẵn Chip khi Hop) sẽ tạm dừng Hop, tự vào Phòng Lab chạy xong Raid 5 đảo nhận 1.000 Fragments rồi mới đi tiếp.",
        Default = _G.AutoRaidOnDupFruit,
        Callback = function(v)
            _G.AutoRaidOnDupFruit = v
            if v and (WorldSea == 2 or WorldSea == 3) and getPlayerLevel() >= 1100
                and type(RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN) == "function"
                and RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN() then
                RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = true
                RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ARMED_AT = os.clock()
                RuntimeEnv._modeCacheAt = 0
                notify("⚡ Tự chạy Raid từ Chip đang giữ", "Phát hiện Special Microchip trong túi — đang tự bay vào Phòng Lab chạy Raid (Đảo 1 → 5)!", 5)
            elseif not v then
                RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = false
                RuntimeEnv._modeCacheAt = 0
            end
        end,
    })

    FruitAutoSection:AddToggle("FruitESPToggle", {
        Title = "Đánh dấu vị trí Trái (Toàn bản đồ)",
        Default = _G.FruitESP,
        Callback = function(v)
            _G.FruitESP = v
            if not v then clearESPKind("fruit") end
        end,
    })

    FruitAutoSection:AddToggle("AutoGachaToggle", {
        Title = "Tự động Random Trái (mỗi 2 giờ · Trái Ngẫu Nhiên)",
        Description = "Mỗi 2 giờ tự tới Zioles chọn đúng 'Trái Ngẫu Nhiên' (tránh bấm nhầm Festive Gacha) và tự cất Trái vào Kho.",
        Default = _G.AutoGachaFruit,
        Callback = function(v)
            _G.AutoGachaFruit = v
            if v and FruitStorage and FruitStorage.ResetGachaTimer then
                FruitStorage.ResetGachaTimer()
            end
        end,
    })

    local FruitActionSection = FruitTab:AddSection("Thao tác nhanh")

    FruitActionSection:AddButton({
        Title = "Cất Trái đang cầm vào kho",
        Callback = function()
            task.spawn(function()
                local stored, duplicates, failed = FruitStorage.StoreNow(true)
                notify(
                    "Kho Trái ác quỷ",
                    string.format("Đã cất %d · Trùng %d · Lỗi %d\n%s",
                        stored, duplicates, failed, FruitStorage.GetStatus()),
                    6
                )
            end)
        end,
    })

    FruitActionSection:AddButton({
        Title = "Random Trái ngay (Gacha)",
        Callback = function()
            task.spawn(function()
                if FruitStorage and FruitStorage.RollGacha then
                    FruitStorage.RollGacha(true)
                end
            end)
        end,
    })

    FruitActionSection:AddButton({
        Title = "🎄 Random Kẹo ngay (Festive Gacha — 250 Kẹo)",
        Callback = function()
            task.spawn(function()
                if EventModule and EventModule.RollWinterGachaNow then
                    EventModule.RollWinterGachaNow()
                end
            end)
        end,
    })

    FruitActionSection:AddButton({
        Title = "Bay tới NPC Zioles (Gacha)",
        Callback = function()
            if FruitStorage and FruitStorage.TeleportToGacha then
                FruitStorage.TeleportToGacha()
            end
        end,
    })

    FruitActionSection:AddButton({
        Title = "Quét Trái đang nằm trên bản đồ",
        Callback = function()
            local fruits = getSpawnedFruits(true)
            if #fruits == 0 then
                notify("Quét Trái", "Không có Trái nào trên bản đồ.", 3)
                return
            end
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            for index, fruit in ipairs(fruits) do
                local handle = getFruitHandle(fruit)
                local fPos = (handle and handle.Position)
                    or (type(RuntimeEnv.HAOTOOL_GET_FRUIT_POS) == "function" and (RuntimeEnv.HAOTOOL_GET_FRUIT_POS(fruit)))
                local distStr = (hrp and fPos) and (" [" .. math.floor((fPos - hrp.Position).Magnitude) .. "m" .. (handle == nil and " · đảo xa]" or "]")) or ""
                notify("Trái #" .. index, fruit.Name .. distStr, 5)
            end
        end,
    })

    local FruitShopSection = FruitTab:AddSection("Cửa hàng Trái (Stock trực tiếp)")

    local selectedStockFruitLabel = ""
    local stockLabelToEntry = {}
    local pendingStockBuyLabel = nil
    local pendingStockBuyUntil = 0
    local fruitStockParagraph = FruitShopSection:AddParagraph({
        Title = "Danh sách Trái đang bán bằng Beli",
        Content = "Bấm Làm mới Stock để tải danh sách Trái đang mở bán.",
    })

    local stockFruitDropdown = FruitShopSection:AddDropdown("StockFruitDrop", {
        Title = "Chọn Trái muốn mua",
        Values = {"(Bấm Làm mới Stock trước)"},
        Default = "(Bấm Làm mới Stock trước)",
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
                    local nextLabel = (prevLabel and stockLabelToEntry[prevLabel]) and prevLabel or stock.Labels[1]
                    if stockFruitDropdown.SetValue and nextLabel then
                        pcall(function() stockFruitDropdown:SetValue(nextLabel) end)
                        if stockFruitDropdown.Display then
                            pcall(function() stockFruitDropdown:Display() end)
                        end
                        selectedStockFruitLabel = stockLabelToEntry[nextLabel] and nextLabel or ""
                    end
                end
                if not silent then
                    notify(
                        "Cửa hàng Trái (" .. tostring(stock.Count) .. " trái)",
                        stock.Count > 0 and stock.Summary or (opened and "Đã mở bảng cửa hàng game." or stock.Summary),
                        8
                    )
                end
            end
        end)
    end

    task.delay(3, function()
        if RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken then
            refreshFruitStockUI(false, true)
        end
    end)

    FruitShopSection:AddButton({
        Title = "Làm mới Stock Trái đang bán",
        Callback = function() refreshFruitStockUI(false, false) end,
    })

    FruitShopSection:AddButton({
        Title = "Mở bảng Cửa hàng gốc của game",
        Callback = function() refreshFruitStockUI(true, false) end,
    })

    FruitShopSection:AddButton({
        Title = "Mua Trái đang chọn (bấm 2 lần để xác nhận)",
        Description = "Xác nhận 2 bước trong 8 giây để tránh mua nhầm thay thế Trái đang ăn.",
        Callback = function()
            local liveLabel = (stockFruitDropdown and type(stockFruitDropdown.Value) == "string" and stockFruitDropdown.Value) or selectedStockFruitLabel
            local entry = liveLabel and stockLabelToEntry[liveLabel] or nil
            if not entry then
                notify("Cửa hàng Trái", "Hãy bấm Làm mới Stock rồi chọn 1 Trái trong danh sách trước.", 5)
                return
            end
            local now = os.clock()
            if pendingStockBuyLabel ~= liveLabel or now > pendingStockBuyUntil then
                pendingStockBuyLabel = liveLabel
                pendingStockBuyUntil = now + 8
                notify(
                    "Xác nhận mua Trái",
                    "Đang chọn: " .. liveLabel .. "\nBấm lại trong 8 giây để mua (sẽ thay thế Trái đang ăn).",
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
        Title = "Bay tới NPC Blox Fruit Dealer",
        Callback = function()
            if FruitStorage and FruitStorage.TeleportToDealer then
                FruitStorage.TeleportToDealer()
            end
        end,
    })
end)

-- ==================== TAB 9: VÕ & KIẾM ====================
local WeaponsTab = UITabs.Weapons
runFeature("Giao diện Võ & Kiếm", function()
    do
        local FightingStyleQuestSection = WeaponsTab:AddSection("Auto lấy Võ V1 & V2")
        local fsController = RuntimeEnv.HAOTOOL_FIGHTING_STYLES
        local fsOptionLabels = (fsController and fsController.GetOptionLabels and fsController.GetOptionLabels()) or {
            "Tự động lấy TẤT CẢ Võ V1 -> V2 (Trọn gói A-Z)",
        }

        local fsLiveParagraph = FightingStyleQuestSection:AddParagraph({
            Title = "Tiến độ Võ V1 / V2 & Thông thạo",
            Content = (fsController and fsController.GetLiveSummaryText and fsController.GetLiveSummaryText())
                or "Chọn Võ V1 / V2 bên dưới rồi bật Auto để cày Mastery và mở khóa.",
        })

        local lastFsRendered = nil
        task.spawn(function()
            while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and (_G.AutoFightingStyleQuest and 2.2 or 6.0) or 9.0)
                if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                    and fsLiveParagraph and fsLiveParagraph.SetDesc
                    and RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetLiveSummaryText then
                    local txt = RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetLiveSummaryText()
                    if txt ~= lastFsRendered then
                        lastFsRendered = txt
                        pcall(function() fsLiveParagraph:SetDesc(txt) end)
                    end
                end
            end
        end)

        FightingStyleQuestSection:AddDropdown("SelectedFightingStyleAutoDrop", {
            Title = "Chọn Võ mục tiêu",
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
            Title = "Tự động cày Mastery & lấy Võ đã chọn",
            Description = "Tự mở Võ V1 điều kiện, cày 300/400 Mastery, săn chìa khóa Boss và mua võ.",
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
                    notify("Auto Võ V1 & V2", "Mục tiêu: " .. targetLbl, 5)
                else
                    local st = (RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStatus and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStatus()) or "Đã dừng"
                    notify("Auto Võ V1 & V2", "Đã tắt: " .. st, 4)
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
            Title = "Tự đổi phòng khi thiếu Boss chìa khóa",
            Description = "Đổi máy chủ Biển 2 nếu Ice Admiral hoặc Tide Keeper chưa xuất hiện.",
            Default = _G.AutoFSHopBoss,
            Callback = function(v) _G.AutoFSHopBoss = v end,
        })

        FightingStyleQuestSection:AddButton({
            Title = "Xem chi tiết tiến độ Võ V1 / V2",
            Callback = function()
                local txt = (RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetLiveSummaryText and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetLiveSummaryText()) or "Chưa khởi tạo"
                notify("Tiến độ Võ V1 & V2", txt, 9)
            end,
        })

        FightingStyleQuestSection:AddButton({
            Title = "Đặt lại sổ nhớ Võ V1 / V2",
            Description = "Kiểm tra lại toàn bộ danh sách võ đã sở hữu từ đầu.",
            Callback = function()
                if RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.ResetLedger then
                    RuntimeEnv.HAOTOOL_FIGHTING_STYLES.ResetLedger()
                end
            end,
        })
    end

    do
        local ElectricV1Section = WeaponsTab:AddSection("Electric V1 (Update 30)")

        ElectricV1Section:AddToggle("AutoElectricV1QuestToggle", {
            Title = "Tự làm nhiệm vụ & mua Electric V1 (500k Beli)",
            Description = "Thử mua nhanh hoặc về Biển 1 săn mây bão lấy Lightning Bolt cho Mad Scientist.",
            Default = _G.AutoElectricV1Quest,
            Callback = function(v)
                _G.AutoElectricV1Quest = v
                RuntimeEnv._modeCacheAt = 0
                if uiInitializing then return end
                stopFarmMovement()
                if v then
                    if RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.PrepareStart then
                        RuntimeEnv.HAOTOOL_ELECTRIC_V1.PrepareStart()
                    end
                    notify("Electric V1", "Đã bật tự làm nhiệm vụ và mua Electric V1.", 5)
                else
                    local st = (RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus()) or "Đã tắt"
                    notify("Electric V1", "Đã dừng: " .. st, 4)
                end
            end,
        })

        ElectricV1Section:AddButton({
            Title = "Xem tiến độ Electric V1",
            Callback = function()
                local st = (RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus()) or "Chưa khởi chạy"
                notify("Tiến độ Electric V1", st, 7)
            end,
        })
    end

    do
        local SwordQuestSection = WeaponsTab:AddSection("Auto lấy Kiếm & Song Kiếm (CDK · TTK · Rengoku)")
        local swController = RuntimeEnv.HAOTOOL_SWORD_QUESTS
        local swLabels = (swController and swController.GetOptionLabels and swController.GetOptionLabels()) or {
            "Song Kiếm CDK Trọn Gói (Yama + Tushita + 350 Mas + 6 Ải)",
        }

        local swStatusParagraph = SwordQuestSection:AddParagraph({
            Title = "Tiến độ Kiếm & Song Kiếm",
            Content = (swController and swController.GetCachedSummaryText and swController.GetCachedSummaryText())
                or "Chọn Kiếm hoặc Song Kiếm bên dưới rồi bật Auto để chạy nhiệm vụ.",
        })

        local lastSwRendered = nil
        task.spawn(function()
            while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and (_G.AutoSwordQuest and 2.5 or 6.0) or 9.0)
                if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                    and swStatusParagraph and swStatusParagraph.SetDesc
                    and RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetLiveSummaryText then
                    local txt = RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetLiveSummaryText()
                    if txt ~= lastSwRendered then
                        lastSwRendered = txt
                        pcall(function() swStatusParagraph:SetDesc(txt) end)
                    end
                end
            end
        end)

        SwordQuestSection:AddDropdown("SelectedSwordAutoDrop", {
            Title = "Chọn Kiếm / Song Kiếm mục tiêu",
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
            Title = "Tự làm nhiệm vụ lấy Kiếm đã chọn",
            Description = "Hỗ trợ CDK trọn gói (Yama + Tushita + 350 Mas + 6 Ải), TTK, Rengoku, Saber và kiếm Boss.",
            Default = _G.AutoSwordQuest,
            Callback = function(v)
                _G.AutoSwordQuest = v
                RuntimeEnv._modeCacheAt = 0
                if syncingSwToggle or uiInitializing then return end
                stopFarmMovement()
                if v then
                    if RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.PrepareStart then
                        RuntimeEnv.HAOTOOL_SWORD_QUESTS.PrepareStart()
                    end
                    local lbl = (swController and swController.GetOptionLabel and swController.GetOptionLabel(_G.SelectedSwordAuto)) or tostring(_G.SelectedSwordAuto)
                    notify("Auto Kiếm & Song Kiếm", "Mục tiêu: " .. lbl, 5)
                else
                    local st = (RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetStatus and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetStatus()) or "Đã dừng"
                    notify("Auto Kiếm & Song Kiếm", "Đã tắt: " .. st, 4)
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
            Title = "Tự đổi phòng khi thiếu Boss / Dealer",
            Description = "Áp dụng cho Elite, rip_indra, Cake Queen và Legendary Sword Dealer.",
            Default = _G.AutoSwordHopBoss,
            Callback = function(v) _G.AutoSwordHopBoss = v end,
        })

        SwordQuestSection:AddButton({
            Title = "Xem chi tiết tiến độ Kiếm & CDK",
            Callback = function()
                task.spawn(function()
                    local txt = (RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetLiveSummaryText and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetLiveSummaryText()) or "Chưa khởi tạo"
                    notify("Tiến độ Kiếm & Song Kiếm", txt, 9)
                end)
            end,
        })

        SwordQuestSection:AddToggle("AutoSaberQuestToggle", {
            Title = "Tự làm nhiệm vụ lấy kiếm Saber (Biển 1, Lv 200+)",
            Default = _G.AutoSaberQuest,
            Callback = function(v)
                _G.AutoSaberQuest = v
                RuntimeEnv._modeCacheAt = 0
                if uiInitializing then return end
                stopFarmMovement()
                if v then
                    SaberQuest.PrepareStart()
                    notify("Saber Puzzle", "Đã bắt đầu làm nhiệm vụ Saber.", 5)
                else
                    notify("Saber Puzzle", "Đã dừng: " .. SaberQuest.GetStatus(), 4)
                end
            end,
        })

        SwordQuestSection:AddButton({
            Title = "Xem tiến độ Saber Puzzle",
            Callback = function()
                notify("Saber Puzzle", SaberQuest.GetStatus(), 7)
            end,
        })
    end

    do
        local SoulGuitarSection = WeaponsTab:AddSection("Auto lấy Súng Huyền Thoại Soul Guitar / Skull Guitar (Biển 3)")
        local sgController = RuntimeEnv.HAOTOOL_SOUL_GUITAR

        local sgStatusParagraph = SoulGuitarSection:AddParagraph({
            Title = "Tiến độ 6 Ải Puzzle & Nguyên liệu Soul Guitar",
            Content = "Yêu cầu Cấp ≥ 2300 tại Biển 3 (Haunted Castle) — bật Auto hoặc bấm 'Kiểm tra tiến độ' bên dưới.",
        })

        local lastSgRendered = nil
        task.spawn(function()
            while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                local vis = RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                task.wait(vis and (_G.AutoSoulGuitar and 3.0 or 12.0) or 10.0)
                if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                    and sgStatusParagraph and sgStatusParagraph.SetDesc
                    and RuntimeEnv.HAOTOOL_SOUL_GUITAR and RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetLiveSummaryText then
                    local txt = RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetLiveSummaryText(false)
                    if txt ~= lastSgRendered then
                        lastSgRendered = txt
                        pcall(function() sgStatusParagraph:SetDesc(txt) end)
                    end
                end
            end
        end)

        local syncingSgToggle = false
        local autoSgToggle = SoulGuitarSection:AddToggle("AutoSoulGuitarToggle", {
            Title = "🎸 Tự động giải 6 Ải Puzzle & Chế tạo Soul Guitar (Biển 3)",
            Description = "Tự giải đủ 6 ải Haunted Castle (Cầu Mộ Full Moon → 6 Living Zombie → 7 Bảng Mộ → Hồn Ma → Cúp → Ống Màu) + chế tạo tại Cỗ Máy Tầng Hầm.",
            Default = _G.AutoSoulGuitar,
            Callback = function(v)
                _G.AutoSoulGuitar = v
                RuntimeEnv._modeCacheAt = 0
                if syncingSgToggle or uiInitializing then return end
                stopFarmMovement()
                if v then
                    if RuntimeEnv.HAOTOOL_SOUL_GUITAR and RuntimeEnv.HAOTOOL_SOUL_GUITAR.PrepareStart then
                        RuntimeEnv.HAOTOOL_SOUL_GUITAR.PrepareStart()
                    end
                    notify("🎸 Auto Soul Guitar", "Đã bật tự động giải 6 ải & chế tạo Soul Guitar (Skull Guitar)!", 5)
                else
                    local st = (RuntimeEnv.HAOTOOL_SOUL_GUITAR and RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetStatus and RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetStatus()) or "Đã dừng"
                    notify("🎸 Auto Soul Guitar", "Đã tắt: " .. st, 4)
                end
            end,
        })

        if sgController then
            sgController._onUiSync = function()
                syncingSgToggle = true
                pcall(function()
                    if autoSgToggle and autoSgToggle.SetValue then
                        autoSgToggle:SetValue(_G.AutoSoulGuitar == true)
                    end
                end)
                syncingSgToggle = false
            end
        end

        SoulGuitarSection:AddToggle("SoulGuitarAutoHopFullMoonToggle", {
            Title = "🌕 Tự Hop Server tìm Trăng Tròn (Full Moon) cho Ải 1",
            Description = "Tắt: tranh thủ cày Xương tại Haunted Castle chờ Full Moon. Bật: tự nhảy phòng tìm server đang có Full Moon để Cầu Mộ ngay.",
            Default = _G.SoulGuitarAutoHopFullMoon,
            Callback = function(v) _G.SoulGuitarAutoHopFullMoon = v end,
        })

        SoulGuitarSection:AddToggle("SoulGuitarAutoMaterialsToggle", {
            Title = "🦴 Tự cày đủ Nguyên Liệu sau khi xong 6 Ải Puzzle",
            Description = "Mặc định BẬT — tự cày 500 Xương (Biển 3), 5.000 Fragments (Raid), 250 Ectoplasm (Thuyền Ma Biển 2) và 1 Dark Fragment (Râu Đen Biển 2) rồi tự về Biển 3 chế tạo.",
            Default = _G.SoulGuitarAutoMaterials,
            Callback = function(v) _G.SoulGuitarAutoMaterials = v end,
        })

        SoulGuitarSection:AddButton({
            Title = "Kiểm tra tiến độ 6 Ải & Nguyên liệu Soul Guitar",
            Callback = function()
                task.spawn(function()
                    if RuntimeEnv.HAOTOOL_SOUL_GUITAR and RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetLiveSummaryText then
                        local txt = RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetLiveSummaryText(true)
                        if sgStatusParagraph and sgStatusParagraph.SetDesc then
                            pcall(function() sgStatusParagraph:SetDesc(txt) end)
                        end
                        notify("🎸 Tiến độ Soul Guitar", txt, 9)
                    end
                end)
            end,
        })

        SoulGuitarSection:AddButton({
            Title = "📖 Xem hướng dẫn chi tiết cách lấy Soul Guitar ở Biển 3",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SOUL_GUITAR and RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetGuideText then
                    notify("📖 Cách lấy Soul Guitar (Biển 3)", RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetGuideText(), 14)
                end
            end,
        })
    end

    do
        local CombatShopSection = WeaponsTab:AddSection("Cửa hàng Võ & Kỹ năng cơ bản")

        CombatShopSection:AddDropdown("FightingStyleShopDrop", {
            Title = "Chọn phong cách võ muốn mua",
            Values = CombatShop.StyleLabels,
            Default = CombatShop.GetStyleLabel(_G.SelectedFightingStyleShop),
            Callback = function(v)
                _G.SelectedFightingStyleShop = CombatShop.GetStyleId(v)
            end,
        })

        CombatShopSection:AddButton({
            Title = "Mua / Trang bị phong cách đã chọn",
            Callback = function()
                task.spawn(function() CombatShop.BuyStyle(_G.SelectedFightingStyleShop) end)
            end,
        })

        CombatShopSection:AddButton({
            Title = "Bay tới thầy dạy võ đã chọn",
            Callback = function()
                CombatShop.TeleportToTeacher(_G.SelectedFightingStyleShop)
            end,
        })

        CombatShopSection:AddButton({
            Title = "Xem giá và điều kiện mở khóa",
            Callback = function()
                CombatShop.ShowStyleInfo(_G.SelectedFightingStyleShop)
            end,
        })

        CombatShopSection:AddButton({
            Title = "Mua Nhảy trên không (Geppo) — 10.000 Beli",
            Callback = function() task.spawn(function() CombatShop.BuyAbility("AirJump") end) end,
        })

        CombatShopSection:AddButton({
            Title = "Mua Haki Vũ Trang (Aura) — 25.000 Beli",
            Callback = function() task.spawn(function() CombatShop.BuyAbility("Aura") end) end,
        })

        CombatShopSection:AddButton({
            Title = "Mua Bước nhanh (Flash Step) — 100.000 Beli",
            Callback = function() task.spawn(function() CombatShop.BuyAbility("FlashStep") end) end,
        })

        CombatShopSection:AddButton({
            Title = "Mua Haki Quan Sát (Instinct) — 750.000 Beli",
            Description = "Yêu cầu Lv 300+ và đã xong Saber Puzzle.",
            Callback = function() task.spawn(function() CombatShop.BuyAbility("Instinct") end) end,
        })

        CombatShopSection:AddButton({
            Title = "Mua trọn bộ kỹ năng cơ bản — 885.000 Beli",
            Callback = function() task.spawn(function() CombatShop.BuyAllAbilities() end) end,
        })
    end
end)
RunService.Heartbeat:Wait()

-- ==================== TAB 10: NHIỆM VỤ & TỘC ====================
local QuestsTab = UITabs.Quests
runFeature("Giao diện Nhiệm vụ & Tộc", function()
    do
        local SeaUnlockSection = QuestsTab:AddSection("Nhiệm vụ mở Biển 2 & Biển 3")
        if WorldSea == 1 then
            SeaUnlockSection:AddToggle("AutoSea2QuestToggle", {
                Title = "Tự làm nhiệm vụ qua Biển 2 (Lv 700+)",
                Description = "Gặp Military Detective lấy Key, mở cửa Ice Admiral và tự sang Biển 2.",
                Default = _G.AutoSea2Quest,
                Callback = function(v)
                    _G.AutoSea2Quest = v
                    if v then
                        if getPlayerLevel() < 700 then
                            notify("Mở Biển 2", "Đang ở cấp " .. getPlayerLevel() .. " — sẽ tự chạy khi đạt cấp 700.", 5)
                        else
                            notify("Mở Biển 2", "Đang kiểm tra tiến độ Military Detective và Ice Admiral.", 5)
                        end
                    else
                        stopFarmMovement()
                    end
                end,
            })

            SeaUnlockSection:AddButton({
                Title = "Kiểm tra tiến độ qua Biển 2",
                Callback = function()
                    task.spawn(function()
                        notify("Tiến độ Biển 2", Sea2Quest.GetDiagnostic(), 9)
                    end)
                end,
            })
        elseif WorldSea == 2 then
            SeaUnlockSection:AddToggle("AutoSea3QuestToggle", {
                Title = "Tự làm nhiệm vụ qua Biển 3 (Lv 1500+)",
                Description = "Chạy trọn chuỗi Bartilo → Trevor & Don Swan → rip_indra → Mr. Captain.",
                Default = _G.AutoSea3Quest,
                Callback = function(v)
                    _G.AutoSea3Quest = v
                    if v then
                        if getPlayerLevel() < 1500 then
                            notify("Mở Biển 3", "Đang ở cấp " .. getPlayerLevel() .. " — sẽ tự chạy khi đạt cấp 1500.", 5)
                        else
                            notify("Mở Biển 3", "Đang kiểm tra tiến độ Bartilo, Don Swan và rip_indra.", 5)
                        end
                    else
                        stopFarmMovement()
                    end
                end,
            })

            SeaUnlockSection:AddButton({
                Title = "Kiểm tra tiến độ qua Biển 3",
                Callback = function()
                    task.spawn(function()
                        notify("Tiến độ Biển 3", Sea3Quest.GetDiagnostic(), 9)
                    end)
                end,
            })
        else
            SeaUnlockSection:AddParagraph({
                Title = "Trạng thái vùng biển",
                Content = "Bạn đang ở Biển 3 — đã mở khóa toàn bộ các vùng biển.",
            })
        end
    end

    do
        local RaceUpgradeSection = QuestsTab:AddSection("Nâng Tộc (Race V2 · V3 · V4)")

        local raceStatusParagraph = RaceUpgradeSection:AddParagraph({
            Title = "Trạng thái Tộc hiện tại",
            Content = RaceModule.GetStatus and RaceModule.GetStatus() or "Đang kiểm tra tộc...",
        })

        local lastRaceStatusRendered = nil
        task.spawn(function()
            while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and 3.0 or 9.0)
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
            Title = "Tự nâng Tộc V2 (Biển 2)",
            Description = "Tự sang Biển 2 (nếu cần), nhận quest Alchemist, tìm 3 Hoa và trả nhiệm vụ.",
            Default = _G.AutoRaceV2,
            Callback = function(v)
                _G.AutoRaceV2 = v
                RuntimeEnv._modeCacheAt = 0
                if RaceModule.ResetProbe then RaceModule.ResetProbe() end
                if v then
                    notify("Nâng Tộc V2", "Đã bật Tự nâng Tộc V2 — đang kiểm tra trạng thái Alchemist...", 4)
                else
                    stopFarmMovement()
                end
            end,
        })

        RaceUpgradeSection:AddToggle("AutoRaceV3Toggle", {
            Title = "Tự nâng Tộc V3 (Biển 2)",
            Description = "Tự sang Biển 2 (nếu cần), gặp Arowe nhận NV và tự làm điều kiện theo tộc hiện tại (Mink · Human · Shark · Cyborg · Angel · Ghoul).",
            Default = _G.AutoRaceV3,
            Callback = function(v)
                _G.AutoRaceV3 = v
                RuntimeEnv._modeCacheAt = 0
                if RaceModule.ResetProbe then RaceModule.ResetProbe() end
                if v then
                    notify("Nâng Tộc V3", "Đã bật Tự nâng Tộc V3 (" .. (RaceModule.GetRaceDisplay and RaceModule.GetRaceDisplay() or "?") .. ") — đang kiểm tra Arowe...", 5)
                else
                    stopFarmMovement()
                end
            end,
        })

        RaceUpgradeSection:AddToggle("AutoRaceV4Toggle", {
            Title = "👑 Tự động Nâng Tộc V4 trọn gói (Biển 3 · Full Gear 5)",
            Description = "Tự mở cổng Temple of Time → Săn Mirage + Blue Gear → Gạt Cần (Pull Lever) → Đứng cửa Trial Full Moon + Vượt ải 6 Tộc + PvP Arena → Lắp Đồng Hồ Cổ → Train Awakening & mua nâng cấp Ancient One.",
            Default = _G.AutoRaceV4,
            Callback = function(v)
                _G.AutoRaceV4 = v
                RuntimeEnv._modeCacheAt = 0
                if RaceModule.ResetProbe then RaceModule.ResetProbe() end
                if v then
                    notify("👑 Nâng Tộc V4", "Đã bật chuỗi tự động Nâng Tộc V4 trọn gói (" .. (RaceModule.GetRaceDisplay and RaceModule.GetRaceDisplay() or "?") .. ")!", 6)
                else
                    stopFarmMovement()
                end
            end,
        })

        RaceUpgradeSection:AddToggle("AutoMirageGearToggle", {
            Title = "🏝️ Tự săn Blue Gear — Mirage V4 & Gạt Cần (Biển 3)",
            Description = "Tự gọi Mirage (nếu bật lái thuyền bên dưới), lên đỉnh khóa camera nhìn Trăng + bật V3 kích sáng, nhặt Blue Gear rồi tự về Temple gạt Cần.",
            Default = _G.AutoMirageGear,
            Callback = function(v)
                _G.AutoMirageGear = v
                RuntimeEnv._modeCacheAt = 0
                if RaceModule.ResetProbe then RaceModule.ResetProbe() end
                if not v then stopFarmMovement() end
            end,
        })

        RaceUpgradeSection:AddToggle("AutoRaceV4SailMirageToggle", {
            Title = "⛵ Tự lái thuyền Danger 5–6 gọi Mirage khi chưa có đảo",
            Description = "Mặc định BẬT — khi chạy Auto V4 / Mirage Gear mà server chưa có Mirage sẽ tự mua thuyền ở Tiki Outpost ra biển sâu gọi Mirage.",
            Default = _G.AutoRaceV4SailMirage,
            Callback = function(v) _G.AutoRaceV4SailMirage = v end,
        })

        RaceUpgradeSection:AddToggle("AutoRaceTrialToggle", {
            Title = "⚔️ Tự vào Cửa Trial Full Moon & Vượt ải 6 Tộc (Biển 3)",
            Description = "Tự vào Temple of Time đứng đúng cửa Tộc, tự bật V3 đồng bộ khi Full Moon, tự vượt ải (Mink · Angel · Cyborg · Shark · Human · Ghoul) & tương tác Đồng Hồ Cổ.",
            Default = _G.AutoRaceTrial,
            Callback = function(v)
                _G.AutoRaceTrial = v
                RuntimeEnv._modeCacheAt = 0
                if RaceModule.ResetProbe then RaceModule.ResetProbe() end
                if not v then stopFarmMovement() end
            end,
        })

        RaceUpgradeSection:AddToggle("AutoRaceV4KillTrialPvPToggle", {
            Title = "🥊 Tự đánh PvP hạ đối thủ sau Trial (vào Đồng Hồ Cổ)",
            Description = "Mặc định BẬT — sau khi vượt xong ải cá nhân sẽ tự hạ đối thủ còn lại trong đấu trường Temple of Time để mở lối vào phòng Đồng Hồ Cổ.",
            Default = _G.AutoRaceV4KillTrialPvP,
            Callback = function(v) _G.AutoRaceV4KillTrialPvP = v end,
        })

        RaceUpgradeSection:AddToggle("AutoRaceV4TrainToggle", {
            Title = "🔥 Tự Train Awakening V4 & Mua nâng cấp Ancient One",
            Description = "Đánh quái Haunted Castle sạc thanh RaceEnergy → tự biến hình Awakening (Y) luyện bậc → tự vào Temple of Time gặp Ancient One mua nâng cấp bằng Fragments.",
            Default = _G.AutoRaceV4Train,
            Callback = function(v)
                _G.AutoRaceV4Train = v
                RuntimeEnv._modeCacheAt = 0
                if RaceModule.ResetProbe then RaceModule.ResetProbe() end
                if v then
                    notify("🔥 Train Race V4", "Đã bật tự luyện Awakening V4 & tự mua nâng cấp Ancient One!", 5)
                else
                    stopFarmMovement()
                end
            end,
        })

        RaceUpgradeSection:AddToggle("AutoRaceV4HopFullMoonToggle", {
            Title = "🌕 Tự Hop Server tìm Full Moon (cho Trial V4)",
            Description = "Tắt mặc định — bật lên để tự nhảy phòng tìm server đang có Trăng Tròn khi đứng chờ cửa Trial V4.",
            Default = _G.AutoRaceV4HopFullMoon,
            Callback = function(v) _G.AutoRaceV4HopFullMoon = v end,
        })

        RaceUpgradeSection:AddToggle("AutoRaceV3SkillToggle", {
            Title = "⚡ Tự bật kỹ năng Tộc V3 & Awakening V4",
            Default = _G.AutoRaceV3Skill,
            Callback = function(v) _G.AutoRaceV3Skill = v end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Kiểm tra chi tiết tiến độ Nâng Tộc (V1–V4 · Lever · Ancient One)",
            Callback = function()
                task.spawn(function()
                    if RaceModule.CheckFullStatus then
                        notify("Nâng Tộc V1–V4", RaceModule.CheckFullStatus(), 10)
                    end
                end)
            end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Bay tới Alchemist (V2 · Biển 2)",
            Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("Alchemist") end end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Bay tới Arowe (V3 · Biển 2)",
            Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("Arowe") end end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Tới Temple of Time (V4 · Biển 3)",
            Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("TempleOfTime") end end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Tới Cửa Trial đúng Tộc (V4 · Biển 3)",
            Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("RaceDoor") end end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Tới Cần Gạt — Pull Lever (V4 · Biển 3)",
            Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("Lever") end end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Tới NPC Ancient One — Mua nâng cấp V4 (Biển 3)",
            Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("AncientOne") end end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Bay lên đỉnh Great Tree — Mở cổng Temple (Biển 3)",
            Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("GreatTree") end end,
        })

        RaceUpgradeSection:AddButton({
            Title = "Bay lên đỉnh Mirage Island (Biển 3)",
            Callback = function() if RaceModule.TeleportTo then RaceModule.TeleportTo("MirageTop") end end,
        })
    end

    do
        local CyborgSection = QuestsTab:AddSection("Săn & Mở khóa Tộc Cyborg (Biển 2 · Trọn gói)")

        CyborgSection:AddToggle("AutoCyborgRaceToggle", {
            Title = "Tự động săn & mở khóa Tộc Cyborg trọn gói",
            Description = "Tự sang Biển 2 → Kiếm Fist of Darkness → Nạp máy Order → Raid Law lấy Core Brain → Nạp Core Brain & mua Tộc Cyborg (2.500 Fragments).",
            Default = _G.AutoCyborgRace,
            Callback = function(v)
                _G.AutoCyborgRace = v
                RuntimeEnv._modeCacheAt = 0
                if RaceModule.ResetProbe then RaceModule.ResetProbe() end
                if v then
                    notify("Săn Tộc Cyborg", "Đã bật chuỗi tự động mở khóa Tộc Cyborg!", 5)
                else
                    stopFarmMovement()
                end
            end,
        })

        CyborgSection:AddToggle("CyborgChestHopToggle", {
            Title = "Quét Rương 12 đảo & Tự Hop Server tìm Fist",
            Description = "Mặc định BẬT — quét sạch rương Biển 2 chưa rơi Fist of Darkness sẽ tự đổi server mới quét tiếp (tắt để ở lại săn Sea Beast).",
            Default = _G.CyborgChestHop,
            Callback = function(v)
                _G.CyborgChestHop = v
                if RaceModule.ResetProbe then RaceModule.ResetProbe() end
            end,
        })

        CyborgSection:AddToggle("CyborgCollectFruitToggle", {
            Title = "Tự nhặt & cất Trái Ác Quỷ gặp khi đang săn",
            Description = "Mặc định BẬT — phát hiện Trái Ác Quỷ trên bản đồ sẽ bay nhặt và cất vào Kho trước khi quét rương / đổi server.",
            Default = _G.CyborgCollectFruit,
            Callback = function(v) _G.CyborgCollectFruit = v end,
        })

        CyborgSection:AddToggle("CyborgFistInsertedToggle", {
            Title = "Đã nạp Fist of Darkness vào máy Order",
            Description = "Tự bật sau khi nạp xong; bật sẵn nếu bạn đã nạp Fist từ trước để đi thẳng Raid Law lấy Core Brain.",
            Default = _G.CyborgFistInserted,
            Callback = function(v) _G.CyborgFistInserted = v end,
        })

        CyborgSection:AddButton({
            Title = "Kiểm tra tiến độ mở Tộc Cyborg & Key Râu Đen",
            Callback = function()
                task.spawn(function()
                    if RaceModule.CheckCyborgFistStatus then
                        notify("Tiến độ Tộc Cyborg", RaceModule.CheckCyborgFistStatus(), 9)
                    end
                end)
            end,
        })
    end

    do
        local Secret3000Section = QuestsTab:AddSection("Nhiệm vụ Level 3000 (40 Bí mật Biển 1)")

        local secretLiveTaskParagraph = Secret3000Section:AddParagraph({
            Title = "Nhiệm vụ đang làm & hướng dẫn",
            Content = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetLiveTaskBoxText and RuntimeEnv.HAOTOOL_SECRET3000.GetLiveTaskBoxText())
                or "Bật công tắc bên dưới để bắt đầu làm 40 Bí mật mở cấp 3000.",
        })

        local lastSecretRendered = nil
        task.spawn(function()
            while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and (_G.AutoSecret3000 and 1.8 or 5.0) or 9.0)
                if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                    and secretLiveTaskParagraph and secretLiveTaskParagraph.SetDesc
                    and RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetLiveTaskBoxText then
                    local txt = RuntimeEnv.HAOTOOL_SECRET3000.GetLiveTaskBoxText()
                    if txt ~= lastSecretRendered then
                        lastSecretRendered = txt
                        pcall(function() secretLiveTaskParagraph:SetDesc(txt) end)
                    end
                end
            end
        end)

        local syncingSecret3000Ui = false

        local secretAutoAllToggle = Secret3000Section:AddToggle("AutoSecret3000Toggle", {
            Title = "Tự làm trọn bộ NV Level 3000 (40 Bí mật)",
            Description = "Chạy tổng hợp Boss Thức Tỉnh, Janus (:00/:30), NV Làm Ngay và sự kiện đảo.",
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
                        notify("NV Level 3000", "Hãy bật Tự về Biển 1 hoặc bấm Chuyển về Biển 1 bên dưới.", 5)
                    end
                end
            end,
        })

        local secretDoNowToggle = Secret3000Section:AddToggle("AutoSecret3000DoNowToggle", {
            Title = "Chỉ làm các NV làm được ngay (không chờ sự kiện)",
            Description = "Bỏ qua chờ đêm, tuyết rơi và Boss theo giờ; quét xong 13 đảo tự dừng.",
            Default = _G.AutoSecret3000DoNow,
            Callback = function(v)
                _G.AutoSecret3000DoNow = v
                RuntimeEnv._modeCacheAt = 0
                if syncingSecret3000Ui then return end
                local sec = RuntimeEnv.HAOTOOL_SECRET3000
                if v then
                    if sec and sec.ResetModeState then sec.ResetModeState("donow") end
                    if sec and sec.RefreshHUD then sec.RefreshHUD() end
                    notify("NV Level 3000", _G.AutoSecret3000ByMap
                        and "Đang làm các nhiệm vụ Làm Ngay của đúng Map đang chọn."
                        or "Đang quét toàn bộ nhiệm vụ Làm Ngay trên 13 đảo Biển 1.", 5)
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
            Title = "Chỉ làm nhiệm vụ theo Map đã chọn",
            Description = "Khóa trong đúng 1 đảo đã chọn, không bay lệch sang đảo khác.",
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
                        notify("NV Theo Map", "Bạn đang ở Biển " .. WorldSea .. " — hãy về Biển 1 trước.", 5)
                    else
                        notify("NV Theo Map", "Mục tiêu: " .. tostring(_G.SelectedSecretIsland or selectedSecretIsland), 5)
                    end
                elseif not _G.AutoSecret3000 and not _G.AutoSecret3000DoNow then
                    stopFarmMovement()
                    if sec and sec.ResetModeState then sec.ResetModeState("stop_all") end
                    if sec and sec.CleanupHUD then sec.CleanupHUD() end
                end
            end,
        })

        local secretGuideParagraph = Secret3000Section:AddParagraph({
            Title = "Chi tiết 3 Bí mật của Map đang chọn",
            Content = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide(selectedSecretIsland)) or "",
        })

        local secretIslandDrop = Secret3000Section:AddDropdown("Secret3000IslandDrop", {
            Title = "Chọn Map Biển 1",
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
            Title = "Chạy 1 lượt NV của Map đang chọn",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.RunSelectedMapOnce then
                    RuntimeEnv.HAOTOOL_SECRET3000.RunSelectedMapOnce(selectedSecretIsland)
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Nhận diện Map đang đứng hiện tại",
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
                        notify("Nhận diện Map", "Bạn đang đứng tại: " .. mapName, 5)
                    else
                        notify("Nhận diện Map", tostring(msg or "Hãy về Biển 1 trước."), 5)
                    end
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Bỏ qua Map hiện tại → sang Map kế tiếp",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.SkipCurrentIsland then
                    RuntimeEnv.HAOTOOL_SECRET3000.SkipCurrentIsland()
                end
            end,
        })

        Secret3000Section:AddToggle("AutoSecret3000PatrolToggle", {
            Title = "Tự về Biển 1 & tuần tra đủ 13 đảo",
            Default = _G.AutoSecret3000Patrol,
            Callback = function(v)
                _G.AutoSecret3000Patrol = v
                RuntimeEnv._modeCacheAt = 0
            end,
        })

        Secret3000Section:AddToggle("AutoSecret3000HopToggle", {
            Title = "Tự đổi phòng sau 1 vòng 13 đảo",
            Default = _G.AutoSecret3000Hop,
            Callback = function(v) _G.AutoSecret3000Hop = v end,
        })

        Secret3000Section:AddToggle("Secret3000ESPToggle", {
            Title = "Đánh dấu ESP vật phẩm & NPC Bí mật Lv 3000",
            Default = _G.Secret3000ESP,
            Callback = function(v)
                _G.Secret3000ESP = v
                if not v and RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.ClearESP then
                    RuntimeEnv.HAOTOOL_SECRET3000.ClearESP()
                elseif v and WorldSea ~= 1 then
                    notify("NV Level 3000", "40 Bí mật cấp 3000 nằm tại Biển 1.", 4)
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
            Title = "Lộ trình chạy Auto 13 đảo",
            Values = secretStrategyList,
            Default = selectedSecretStrategy,
            Callback = function(v)
                if type(v) == "string" and v ~= "" then
                    _G.Secret3000Strategy = v
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Xem tiến độ Lv 3000 & mục tiêu quanh đây",
            Callback = function()
                local rep = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetProgressReport and RuntimeEnv.HAOTOOL_SECRET3000.GetProgressReport()) or "Chưa khởi tạo"
                notify("Tiến độ NV Level 3000", rep, 10)
            end,
        })

        Secret3000Section:AddButton({
            Title = "Quét chẩn đoán đảo hiện tại",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.InspectCurrentIsland then
                    RuntimeEnv.HAOTOOL_SECRET3000.InspectCurrentIsland()
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Bay tới Đảo Bí mật đang chọn",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.TeleportToIsland then
                    RuntimeEnv.HAOTOOL_SECRET3000.TeleportToIsland(selectedSecretIsland)
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Tương tác / Phá vật bí mật gần nhất",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.InteractNearestNow then
                    RuntimeEnv.HAOTOOL_SECRET3000.InteractNearestNow()
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Kiểm tra gara JANUS (:00 / :30 UTC)",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.CheckJanusNow then
                    RuntimeEnv.HAOTOOL_SECRET3000.CheckJanusNow()
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Hỏi Secrets Master (Tầng 2 Middle Town)",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.TeleportToSecretsMaster then
                    RuntimeEnv.HAOTOOL_SECRET3000.TeleportToSecretsMaster()
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Xóa sổ nhớ NV đã hoàn thành",
            Description = "Ép quét kiểm tra lại toàn bộ các bí mật từ đầu.",
            Callback = function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.ResetCompletedLedger then
                    RuntimeEnv.HAOTOOL_SECRET3000.ResetCompletedLedger(true)
                end
            end,
        })

        Secret3000Section:AddButton({
            Title = "Chuyển nhanh về Biển 1",
            Callback = function()
                task.spawn(function()
                    if type(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT) == "function" then
                        pcall(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT, false)
                    else
                        saveTeleportState(true)
                    end
                    notify("Chuyển Biển", "Đang dịch chuyển về Biển 1...", 4)
                    safeCommF("TravelMain")
                end)
            end,
        })
    end
end)

-- ==================== TAB 12: DỊCH CHUYỂN ====================
local TeleportTab = UITabs.Teleport
runFeature("Giao diện Dịch chuyển", function()
    local IslandSection = TeleportTab:AddSection("Đảo tại Biển " .. WorldSea)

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

    local function pauseAutoFarmForManualTeleport()
        if _G.AutoFarmLevel and (_G.FarmMethod or "Quest") == "Quest" then
            _G.AutoFarmLevel = false
            local opt = Fluent and Fluent.Options and Fluent.Options.AutoFarmLevel
            if opt and opt.SetValue then pcall(function() opt:SetValue(false) end) end
            notify("Dịch chuyển", "Đã tạm tắt Auto Farm Level để giữ vị trí tại đảo mới.", 4)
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
        Title = "Bay tới Đảo đã chọn",
        Description = "Tự mở cổng dịch chuyển nhanh cho Đảo Trời 2, Đảo Cá, Tàu Ma và Submerged.",
        Callback = function()
            local selected = _G.SelectedIsland
            local targetCF = resolveLiveIslandCFrame(selected, currentIslands[selected])
            if targetCF then
                pauseAutoFarmForManualTeleport()
                notify("Dịch chuyển", "Đang bay tới " .. tostring(selected) .. "...", 3)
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
                        notify("Dịch chuyển", "Đã gửi yêu cầu xuống Submerged Island.", 3)
                        return
                    end
                    local entrance = ISLAND_PORTAL_ENTRANCES[selected]
                    if entrance and rootPart and (rootPart.Position - targetCF.Position).Magnitude > 2500 then
                        safeCommF("requestEntrance", entrance)
                        task.wait(0.8)
                    end
                    local arrived = manualTeleportTo(targetCF)
                    notify(arrived and "Đã đến nơi" or "Di chuyển bị gián đoạn", tostring(selected), 2)
                end)
            else
                notify("Dịch chuyển", "Không tìm thấy tọa độ đảo.", 2)
            end
        end,
    })

    IslandSection:AddButton({
        Title = "Quét thêm Đảo thực tế trên bản đồ",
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
            notify("Quét Đảo", string.format("Tổng %d đảo (thêm mới %d đảo).", #islandNames, added), 4)
        end,
    })

    if #ImportantNPCs > 0 then
        local NPCSection = TeleportTab:AddSection("NPC quan trọng")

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
            Title = "Bay tới NPC đã chọn",
            Callback = function()
                local selectedNpc = _G.SelectedNPC
                local npc = npcByName[selectedNpc]
                if not npc then return end
                pauseAutoFarmForManualTeleport()
                notify("Dịch chuyển", "Đang bay tới " .. npc.Name, 3)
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
                        task.wait(0.5)
                        local liveCF, foundNow = findLiveNpcModelCFrame(npc)
                        if foundNow and liveCF then
                            arrived = manualTeleportTo(liveCF)
                        end
                    end
                    notify(arrived and "Đã đến NPC" or "Di chuyển bị gián đoạn", npc.Name, 2)
                end)
            end,
        })

        NPCSection:AddButton({
            Title = "Quét NPC đang có quanh đây",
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
                notify("Quét NPC", string.format("Đã cập nhật %d NPC (thêm mới %d).", #npcNames, added), 4)
            end,
        })
    end

    local BossTeleportSection = TeleportTab:AddSection("Boss & Trái ác quỷ")

    if _G.SelectedBossTP == "" or not table.find(currentBossNames, _G.SelectedBossTP) then
        _G.SelectedBossTP = currentBossNames[1] or ""
    end

    BossTeleportSection:AddDropdown("BossTPDrop", {
        Title = "Chọn Boss",
        Values = bossStatusLabels,
        Default = bossNameToStatusLabel[_G.SelectedBossTP] or bossStatusLabels[1],
        Callback = function(v)
            _G.SelectedBossTP = bossStatusLabelToName[v] or _G.SelectedBossTP
        end,
    })

    BossTeleportSection:AddButton({
        Title = "Bay tới Boss đã chọn",
        Callback = function()
            local bossData = getBossData(_G.SelectedBossTP)
            local targetName = bossData and bossData.Name or _G.SelectedBossTP
            local livePos = WorldResolver.GetLiveBossPos(targetName, bossData and bossData.Position)
            if livePos then
                pauseAutoFarmForManualTeleport()
                notify("Dịch chuyển", "Đang bay tới " .. tostring(targetName), 3)
                task.spawn(function()
                    local safePos = WorldResolver.EnsureSafeAboveWater(livePos, false, 14)
                    local arrived = manualTeleportTo(CFrame.new(safePos))
                    notify(arrived and "Đã đến Boss" or "Di chuyển bị gián đoạn", tostring(targetName), 2)
                end)
            end
        end,
    })

    BossTeleportSection:AddButton({
        Title = "Bay tới Trái ác quỷ gần nhất",
        Callback = function()
            local closestFruit = findNearestFruit()
            local handle = getFruitHandle(closestFruit)
            local fPos = (handle and handle.Position)
                or (closestFruit and type(RuntimeEnv.HAOTOOL_GET_FRUIT_POS) == "function" and (RuntimeEnv.HAOTOOL_GET_FRUIT_POS(closestFruit)))
            if closestFruit and fPos then
                notify("Dịch chuyển Trái", "Đang bay tới " .. closestFruit.Name, 3)
                task.spawn(function()
                    local arrived = moveToFruitSafely(closestFruit, true)
                    notify(arrived and "Đã đến Trái" or "Di chuyển bị gián đoạn", closestFruit.Name, 2)
                end)
            else
                notify("Dịch chuyển Trái", "Không tìm thấy Trái nào trên bản đồ.", 2)
            end
        end,
    })

    local SeaSection = TeleportTab:AddSection("Chuyển vùng biển")

    local function travelToSea(remoteCmd, seaLabel)
        task.spawn(function()
            if type(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT) == "function" then
                pcall(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT, false)
            else
                saveTeleportState(true)
            end
            notify("Chuyển Biển", "Đang chuyển sang " .. seaLabel .. "...", 4)
            local ok = pcall(function()
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                local commF = remotes and remotes:FindFirstChild("CommF_")
                if commF then return commF:InvokeServer(remoteCmd) end
                return nil
            end)
            if not ok then
                notify("Chuyển Biển", "Không thể chuyển sang " .. seaLabel .. ".", 5)
            end
        end)
    end

    SeaSection:AddButton({
        Title = "Đi Biển 1 (First Sea)",
        Callback = function() travelToSea("TravelMain", "Biển 1") end,
    })

    SeaSection:AddButton({
        Title = "Đi Biển 2 (Second Sea — Lv 700+)",
        Callback = function() travelToSea("TravelDressrosa", "Biển 2") end,
    })

    SeaSection:AddButton({
        Title = "Đi Biển 3 (Third Sea — Lv 1500+)",
        Callback = function() travelToSea("TravelZou", "Biển 3") end,
    })
end)
RunService.Heartbeat:Wait()

-- ==================== TAB 13: HIỂN THỊ ESP ====================
local ESPTab = UITabs.ESP
runFeature("Giao diện ESP", function()
    local ESPTargetSection = ESPTab:AddSection("Đối tượng hiển thị")

    ESPTargetSection:AddToggle("ESPPlayerToggle", {
        Title = "Đánh dấu người chơi",
        Default = _G.ESPPlayer,
        Callback = function(v) _G.ESPPlayer = v; if not v then clearESPKind("player") end end,
    })

    ESPTargetSection:AddToggle("ESPTeamCheckToggle", {
        Title = "Bỏ qua đồng đội cùng phe",
        Default = _G.ESPTeamCheck,
        Callback = function(v) _G.ESPTeamCheck = v end,
    })

    ESPTargetSection:AddToggle("ESPMobToggle", {
        Title = "Đánh dấu quái thường",
        Default = _G.ESPMob,
        Callback = function(v) _G.ESPMob = v; if not v then clearESPKind("mob") end end,
    })

    ESPTargetSection:AddToggle("ESPBossToggle", {
        Title = "Đánh dấu Boss",
        Default = _G.ESPBoss,
        Callback = function(v) _G.ESPBoss = v; if not v then clearESPKind("boss") end end,
    })

    ESPTargetSection:AddToggle("ESPChestToggle", {
        Title = "Đánh dấu Rương",
        Default = _G.ESPChest,
        Callback = function(v) _G.ESPChest = v; if not v then clearESPKind("chest") end end,
    })

    ESPTargetSection:AddToggle("ESPFlowerToggle", {
        Title = "Đánh dấu Hoa (Tộc V2)",
        Default = _G.ESPFlower,
        Callback = function(v) _G.ESPFlower = v; if not v then clearESPKind("flower") end end,
    })

    ESPTargetSection:AddToggle("ESPIslandToggle", {
        Title = "Đánh dấu tên Đảo",
        Default = _G.ESPIsland,
        Callback = function(v)
            _G.ESPIsland = v
            setIslandESP(v)
        end,
    })

    local ESPStyleSection = ESPTab:AddSection("Khoảng cách & màu sắc")

    ESPStyleSection:AddSlider("ESPDistSlider", {
        Title = "Phạm vi hiển thị (studs)",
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
        Title = "Màu Boss",
        Default = _G.ESPBossColor,
        Callback = function(v) _G.ESPBossColor = v end,
    })

    ESPStyleSection:AddColorpicker("ESPFruitColorPick", {
        Title = "Màu Trái ác quỷ",
        Default = _G.ESPFruitColor,
        Callback = function(v) _G.ESPFruitColor = v end,
    })

    ESPStyleSection:AddButton({
        Title = "Tắt và xóa toàn bộ ESP",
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
            notify("ESP", "Đã xóa toàn bộ đánh dấu ESP.", 2)
        end,
    })
end)

-- ==================== TAB 14: HỆ THỐNG ====================
local SettingsTab = UITabs.Settings
runFeature("Giao diện Hệ thống", function()
    do
        local PerformanceSection = SettingsTab:AddSection("Hiệu năng & Chống văng game")

        local ramHealthParagraph = PerformanceSection:AddParagraph({
            Title = "Tình trạng RAM & FPS",
            Content = (RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.GetHealthSummary and RuntimeEnv.HAOTOOL_PERF.GetHealthSummary())
                or "Đang đo RAM, FPS và số tính năng đang chạy...",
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
            Title = "🖥️ Tối ưu Treo Nhiều Acc / MuMu Player (15 FPS · 1 chạm)",
            Description = "15 FPS + tắt âm thanh/VFX/bóng/ESP/hoạt ảnh + khóa getgc(true) + dọn RAM từ 500MB + tự Reconnect đa acc.",
            Callback = function()
                if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.ApplyMuMuMultiAccPreset then
                    RuntimeEnv.HAOTOOL_PERF.ApplyMuMuMultiAccPreset(false)
                end
            end,
        })

        PerformanceSection:AddButton({
            Title = "🖤 Treo Ngầm Nhiều Acc Siêu Nhẹ (10 FPS + Tắt Render 3D)",
            Description = "Giảm tới ~85% CPU & GPU trên MuMu Player — lý tưởng khi mở 4–10 giả lập chạy song song.",
            Callback = function()
                if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.ApplyMuMuMultiAccPreset then
                    RuntimeEnv.HAOTOOL_PERF.ApplyMuMuMultiAccPreset(true)
                end
            end,
        })

        PerformanceSection:AddToggle("MultiAccModeToggle", {
            Title = "Chế độ Treo Nhiều Acc / MuMu Player Siêu Nhẹ",
            Description = "Tắt âm thanh game, ẩn phụ kiện người chơi khác, chặn getgc(true) gây văng RAM, hạ nhịp vòng nền và siết ngưỡng chống OOM xuống 500MB.",
            Default = _G.MultiAccMode,
            Callback = function(v)
                _G.MultiAccMode = v
                if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.SetMultiAccMode then
                    RuntimeEnv.HAOTOOL_PERF.SetMultiAccMode(v, false)
                end
            end,
        })

        PerformanceSection:AddButton({
            Title = "Cấu hình treo đa chức năng chống văng (1 chạm)",
            Description = "Thiết lập 30 FPS, dọn RAM định kỳ, tắt VFX/Damage/Hoạt ảnh và tự kết nối lại.",
            Callback = function()
                if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.ApplyMultiFeaturePreset then
                    RuntimeEnv.HAOTOOL_PERF.ApplyMultiFeaturePreset()
                end
            end,
        })

        PerformanceSection:AddToggle("AutoAntiCrashToggle", {
            Title = "Chống văng game & dọn RAM tự động",
            Description = "Tự giải phóng bộ nhớ đệm, VFX và Lua GC mỗi 15 giây.",
            Default = _G.AutoAntiCrash,
            Callback = function(v)
                _G.AutoAntiCrash = v
                if v and RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.RunRamCleanup then
                    RuntimeEnv.HAOTOOL_PERF.RunRamCleanup(false)
                end
            end,
        })

        PerformanceSection:AddToggle("AutoReconnectToggle", {
            Title = "Tự kết nối lại khi mất mạng",
            Default = _G.AutoReconnect,
            Callback = function(v) _G.AutoReconnect = v end,
        })

        PerformanceSection:AddToggle("AntiAFKToggle", {
            Title = "Chống ngắt kết nối khi treo máy (Anti-AFK)",
            Default = _G.AntiAFK,
            Callback = function(v) _G.AntiAFK = v end,
        })

        PerformanceSection:AddButton({
            Title = "Dọn RAM & xóa hiệu ứng thừa ngay",
            Callback = function()
                if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.RunRamCleanup then
                    RuntimeEnv.HAOTOOL_PERF.RunRamCleanup(true)
                end
            end,
        })

        PerformanceSection:AddToggle("AutoFPSBoostToggle", {
            Title = "Tối ưu đồ họa liên tục (FPS Boost)",
            Description = "Tắt bóng đổ, sóng 3D, vật liệu nặng trên các đảo mới tải vào.",
            Default = _G.AutoFPSBoost,
            Callback = function(v)
                _G.AutoFPSBoost = v
                if v and RuntimeEnv.HAOTOOL_PERF then
                    RuntimeEnv.HAOTOOL_PERF.RunBoost(true, false)
                end
            end,
        })

        PerformanceSection:AddToggle("AutoClearVFXToggle", {
            Title = "Tắt hiệu ứng chiêu thức & hạt chiến đấu",
            Default = _G.AutoClearVFX,
            Callback = function(v)
                _G.AutoClearVFX = v
                if RuntimeEnv.HAOTOOL_PERF then
                    RuntimeEnv.HAOTOOL_PERF.SetClearVFX(v)
                end
            end,
        })

        PerformanceSection:AddToggle("HideDamageCounterToggle", {
            Title = "Ẩn số sát thương bay lên",
            Default = _G.HideDamageCounter,
            Callback = function(v)
                _G.HideDamageCounter = v
                if RuntimeEnv.HAOTOOL_PERF then
                    RuntimeEnv.HAOTOOL_PERF.SetHideDamageCounter(v)
                end
            end,
        })

        PerformanceSection:AddToggle("Disable3DRenderToggle", {
            Title = "Tắt Render 3D (Treo AFK tiết kiệm pin)",
            Default = _G.Disable3DRender,
            Callback = function(v)
                _G.Disable3DRender = v
                if RuntimeEnv.HAOTOOL_PERF then
                    RuntimeEnv.HAOTOOL_PERF.Set3DRenderDisabled(v)
                end
            end,
        })

        PerformanceSection:AddDropdown("TargetFPSCapDrop", {
            Title = "Giới hạn khung hình (FPS Cap)",
            Values = fpsCapLabels,
            Default = fpsCapValueToLabel[tonumber(_G.TargetFPSCap)] or "60 FPS (Mượt chuẩn)",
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

        PerformanceSection:AddParagraph({
            Title = "Mẹo cấu hình giả lập MuMu Player treo nhiều acc không văng",
            Content = "• Mỗi tab MuMu: 2 Core CPU · 2–3 GB RAM · Độ phân giải 720×405 (hoặc 960×540) · DPI 160.\n• Đồ họa MuMu: Vulkan (hoặc DirectX) · Giới hạn 20–30 FPS trong cài đặt MuMu · Tắt âm thanh giả lập.\n• Trong game: bấm nút '🖤 Treo Ngầm Nhiều Acc Siêu Nhẹ' ở trên (10 FPS + Tắt Render 3D) khi đã bật xong Auto.",
        })

        PerformanceSection:AddButton({
            Title = "Quét tối ưu sâu toàn bản đồ (1 lần)",
            Callback = function()
                if RuntimeEnv.HAOTOOL_PERF then
                    RuntimeEnv.HAOTOOL_PERF.RunBoost(true, false)
                end
            end,
        })

        PerformanceSection:AddButton({
            Title = "Chế độ nền trắng",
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
                    notify("Hiển thị", "Đã bật chế độ nền trắng.", 2)
                end)
            end,
        })

        PerformanceSection:AddButton({
            Title = "Chế độ nền đen",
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
                    notify("Hiển thị", "Đã bật chế độ nền đen.", 2)
                end)
            end,
        })
    end

    do
        local RewardCodeSection = SettingsTab:AddSection("Mã x2 EXP & Đặt lại chỉ số")

        RewardCodeSection:AddToggle("AutoRedeemExpCodesToggle", {
            Title = "Tự nhập toàn bộ mã x2 EXP",
            Default = _G.AutoRedeemExpCodes,
            Callback = function(v)
                _G.AutoRedeemExpCodes = v
                if v then RewardCodes.SetPending("exp") end
            end,
        })

        RewardCodeSection:AddToggle("AutoRedeemResetCodesToggle", {
            Title = "Tự nhập mã đặt lại chỉ số",
            Description = "Lưu ý: mã hợp lệ sẽ hoàn lại toàn bộ điểm đã cộng.",
            Default = _G.AutoRedeemResetCodes,
            Callback = function(v)
                _G.AutoRedeemResetCodes = v
                if v then RewardCodes.SetPending("reset") end
            end,
        })

        RewardCodeSection:AddButton({
            Title = "Nhập lại toàn bộ mã x2 EXP ngay",
            Callback = function()
                task.spawn(function() RewardCodes.RedeemExp(true) end)
            end,
        })

        RewardCodeSection:AddButton({
            Title = "Nhập mã đặt lại chỉ số ngay",
            Callback = function()
                task.spawn(function() RewardCodes.RedeemReset(true) end)
            end,
        })
    end

    do
        local UtilitySection = SettingsTab:AddSection("Chẩn đoán & Cập nhật GitHub")

        UtilitySection:AddButton({
            Title = "Xem thông tin nhân vật",
            Callback = function()
                pcall(function()
                    notify("Nhân vật", string.format(
                        "Cấp: %s\nBeli: %s\nMảnh: %s\nBiển: %d\nPhòng: %s",
                        tostring(getPlayerLevel()),
                        tostring(getPlayerBeli()),
                        tostring(getPlayerValue("Fragments", 0)),
                        WorldSea,
                        game.JobId:sub(1, 12)
                    ), 6)
                end)
            end,
        })

        UtilitySection:AddButton({
            Title = "Kiểm tra chẩn đoán hệ thống",
            Callback = function()
                local report = buildSystemDiagnostic()
                print("[HAOTOOL DIAGNOSTIC]\n" .. report)
                notify("Chẩn đoán hệ thống", report, 10)
            end,
        })

        UtilitySection:AddInput("GitUrlInput", {
            Title = "Đường dẫn GitHub Raw",
            Default = _G.HAOTOOL_GIT_URL,
            Placeholder = "https://raw.githubusercontent.com/...",
            Callback = function(v)
                if type(v) == "string" and v ~= "" then
                    _G.HAOTOOL_GIT_URL = v
                end
            end,
        })

        UtilitySection:AddToggle("AutoUpdateFromGit", {
            Title = "Tự kiểm tra bản mới từ GitHub khi mở script",
            Default = _G.AutoUpdateFromGit,
            Callback = function(v) _G.AutoUpdateFromGit = v end,
        })

        UtilitySection:AddButton({
            Title = "Kiểm tra & cập nhật ngay từ GitHub",
            Callback = function()
                task.spawn(function() GitUpdateModule.Check(true) end)
            end,
        })
    end

    local function runSafeSaveManagerAutoload()
        if not SaveManager then return end
        if type(teleportState) == "table" or RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO == true then return end
        local ignoreAutoList = {}
        for optId, _ in pairs(actionAutoOptionToKey) do
            table.insert(ignoreAutoList, optId)
        end
        if #ignoreAutoList > 0 and SaveManager.SetIgnoreIndexes then
            pcall(function() SaveManager:SetIgnoreIndexes(ignoreAutoList) end)
        end
        suppressUserAutoMark = true
        pcall(function() SaveManager:LoadAutoloadConfig() end)
        local actionKeys = RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS
        if type(actionKeys) == "table" then
            for _, autoKey in ipairs(actionKeys) do
                _G[autoKey] = false
            end
        end
        if Fluent and Fluent.Options then
            for optId, _ in pairs(actionAutoOptionToKey) do
                local opt = Fluent.Options[optId]
                if opt and opt.Value == true and opt.SetValue then
                    pcall(function() opt:SetValue(false) end)
                end
            end
        end
        suppressUserAutoMark = false
    end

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
                InterfaceManager.Settings.Theme = "Slate"
                InterfaceManager.Settings.MenuKeybind = "RightControl"
                InterfaceManager.Settings.Acrylic = false
                InterfaceManager.Settings.Transparency = false
            end

            SaveManager:IgnoreThemeSettings()
            InterfaceManager:SetFolder("HaoToolHub")
            SaveManager:SetFolder("HaoToolHub/BloxFruits")
            InterfaceManager:BuildInterfaceSection(SettingsTab)
            SaveManager:BuildConfigSection(SettingsTab)

            -- Nếu file cấu hình cũ lưu theme "Hacker" không còn tồn tại thì chuyển về "Slate"
            if InterfaceManager.Settings and not table.find(Fluent.Themes, InterfaceManager.Settings.Theme) then
                InterfaceManager.Settings.Theme = "Slate"
                Fluent:SetTheme("Slate")
            end
            pcall(function()
                if Fluent.ToggleTransparency then Fluent:ToggleTransparency(false) end
                if Window.AcrylicPaint and Window.AcrylicPaint.Frame then
                    local bg = Window.AcrylicPaint.Frame:FindFirstChild("Background")
                    if bg and bg:IsA("Frame") then bg.BackgroundTransparency = 0.04 end
                end
            end)

            if next(actionAutoOptionToKey) ~= nil then
                runSafeSaveManagerAutoload()
            end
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
RunService.Heartbeat:Wait()

-- ==================== TAB 11: CHIẾN ĐẤU ====================
local CombatTab = UITabs.Combat
runFeature("Giao diện Chiến đấu", function()
    do
        local CombatAutoSection = CombatTab:AddSection("Haki & Phòng thủ tự động")

        CombatAutoSection:AddToggle("AutoBusoToggle", {
            Title = "Tự động bật Haki Vũ Trang (Buso)",
            Default = _G.AutoHaki,
            Callback = function(v) _G.AutoHaki = v end,
        })

        CombatAutoSection:AddToggle("AutoKenToggle", {
            Title = "Tự động bật Haki Quan Sát (Ken)",
            Default = _G.AutoKen,
            Callback = function(v) _G.AutoKen = v; if v then activateObservation(true) end end,
        })

        CombatAutoSection:AddToggle("AutoObsV2Toggle", {
            Title = "Duy trì Haki Quan Sát sau hồi sinh",
            Default = _G.AutoObsV2,
            Callback = function(v) _G.AutoObsV2 = v; if v then activateObservation(true) end end,
        })

        CombatAutoSection:AddToggle("AutoDodgeBossToggle", {
            Title = "Tự động né chiêu Boss & thoát vùng AOE",
            Description = "Mặc định BẬT — lách vòng ngang tầm vừa quanh Boss, bật ngang thoát xoáy nước/vùng nổ AOE và lùi hồi máu khi HP < 24%.",
            Default = _G.AutoDodgeBoss,
            Callback = function(v) _G.AutoDodgeBoss = v end,
        })

        CombatAutoSection:AddToggle("AutoDodgeToggle", {
            Title = "Tự động né đòn khi đi tự do",
            Description = "Né hiệu ứng đòn đánh khi di chuyển thủ công (tự nhường khi bật Auto Farm).",
            Default = _G.AutoDodge,
            Callback = function(v) _G.AutoDodge = v end,
        })

        CombatAutoSection:AddButton({
            Title = "Bật Haki Vũ Trang ngay",
            Callback = function()
                task.spawn(function()
                    safeCommF("Buso")
                    notify("Haki", "Đã bật Haki Vũ Trang.", 2)
                end)
            end,
        })

        CombatAutoSection:AddButton({
            Title = "Bật Haki Quan Sát ngay",
            Callback = function()
                if activateObservation(true) then
                    notify("Haki", "Đã gửi lệnh bật Haki Quan Sát.", 2)
                end
            end,
        })
    end

    do
        local FarmPositionSection = CombatTab:AddSection("Vị trí đánh, Gom quái & Kỹ năng")

        FarmPositionSection:AddSlider("FarmHeightSlider", {
            Title = "Độ cao đứng trên quái (studs)",
            Description = "Mặc định 24 studs; khi gặp Boss tự nâng cao để né đòn.",
            Min = 10,
            Max = 45,
            Default = _G.FarmHeight,
            Rounding = 0,
            Callback = function(v) _G.FarmHeight = v end,
        })

        FarmPositionSection:AddSlider("FarmDistanceSlider", {
            Title = "Khoảng cách lùi trước / sau",
            Min = 0,
            Max = 25,
            Default = _G.FarmDistance,
            Rounding = 0,
            Callback = function(v) _G.FarmDistance = v end,
        })

        FarmPositionSection:AddToggle("HoldFarmPositionToggle", {
            Title = "Giữ cố định vị trí khi đánh",
            Default = _G.HoldFarmPosition,
            Callback = function(v) _G.HoldFarmPosition = v end,
        })

        FarmPositionSection:AddToggle("FreezeTargetToggle", {
            Title = "Giữ quái đứng yên tại bãi",
            Default = _G.FreezeTarget,
            Callback = function(v)
                _G.FreezeTarget = v
                if not v then restoreFrozenMobs() end
            end,
        })

        FarmPositionSection:AddToggle("BringMobToggle", {
            Title = "Gom quái cùng loại về một điểm",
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

        FarmPositionSection:AddToggle("SafetyModeToggle", {
            Title = "Giới hạn an toàn tốc độ & phạm vi",
            Default = _G.SafetyMode,
            Callback = function(v)
                _G.SafetyMode = v
                notify(
                    v and "Đã bật giới hạn an toàn" or "Đã tắt giới hạn an toàn",
                    v and "Độ trễ tối thiểu 0.05s, vùng tiếp xúc ≤ 18, bán kính gom ≤ 350."
                        or "Đã mở giới hạn tối đa theo thanh trượt.",
                    4
                )
            end,
        })

        FarmPositionSection:AddToggle("UseSea3PortalsToggle", {
            Title = "Tự đi qua cổng đã mở ở Biển 3 (Sea 3)",
            Description = "Mặc định BẬT — khi bay xa (> 2.200 studs) tự chọn cổng gần đích nhất (Castle / Mansion / Hydra / Tiki Outpost) nếu đã mở khóa; cổng chưa mở sẽ tự bỏ qua & lùi sang cổng khác.",
            Default = _G.UseSea3Portals,
            Callback = function(v)
                _G.UseSea3Portals = v
                if v and type(RuntimeEnv.HAOTOOL_RESET_SEA3_PORTALS) == "function" then
                    RuntimeEnv.HAOTOOL_RESET_SEA3_PORTALS()
                end
            end,
        })

        FarmPositionSection:AddToggle("BackgroundAttackToggle", {
            Title = "Đánh nền không chiếm chuột",
            Default = _G.BackgroundAttack,
            Callback = function(v) _G.BackgroundAttack = v end,
        })

        FarmPositionSection:AddToggle("NoAttackAnimationToggle", {
            Title = "Ẩn hoạt ảnh đánh thường",
            Default = _G.NoAttackAnimation,
            Callback = function(v)
                _G.NoAttackAnimation = v
                if not v then restoreAttackAnimationWeights() end
            end,
        })

        FarmPositionSection:AddSlider("AttackDelaySlider", {
            Title = "Độ trễ giữa các đòn đánh",
            Min = 0.01,
            Max = 0.50,
            Default = _G.AttackDelay,
            Rounding = 2,
            Callback = function(v) _G.AttackDelay = v end,
        })

        FarmPositionSection:AddSlider("HitboxSizeSlider", {
            Title = "Phạm vi tiếp xúc đòn đánh",
            Min = 2,
            Max = 30,
            Default = _G.HitboxSize,
            Rounding = 0,
            Callback = function(v) _G.HitboxSize = v end,
        })

        FarmPositionSection:AddToggle("AutoSkillToggle", {
            Title = "Tự dùng kỹ năng Z · X · C · V",
            Default = _G.AutoSkill,
            Callback = function(v) _G.AutoSkill = v end,
        })

        FarmPositionSection:AddSlider("SkillCDSlider", {
            Title = "Chu kỳ dùng kỹ năng (giây)",
            Min = 0.5,
            Max = 5,
            Default = _G.SkillCooldown,
            Rounding = 1,
            Callback = function(v) _G.SkillCooldown = v end,
        })
    end

    do
        local StatsSection = CombatTab:AddSection("Chỉ số nhân vật tự động")

        StatsSection:AddToggle("AutoStatsToggle", {
            Title = "Tự động cộng điểm chỉ số",
            Default = _G.AutoStats,
            Callback = function(v) _G.AutoStats = v end,
        })

        StatsSection:AddDropdown("StatDropdown", {
            Title = "Chỉ số ưu tiên cộng điểm",
            Values = statLabels,
            Default = statValueToLabel[_G.StatToUpgrade] or statLabels[1],
            Callback = function(v) _G.StatToUpgrade = statLabelToValue[v] or _G.StatToUpgrade end,
        })
    end

    do
        local MovementSection = CombatTab:AddSection("Di chuyển nhân vật")
        local wsKey = "WalkSpeedHack"
        local jpKey = "JumpPowerHack"

        MovementSection:AddToggle("WalkSpeedToggle", {
            Title = "Tùy chỉnh tốc độ chạy",
            Default = _G[wsKey],
            Callback = function(v) _G[wsKey] = v; if not v then restoreMovementStats("WalkSpeed") end end,
        })

        MovementSection:AddSlider("WalkSpeedSlider", {
            Title = "Tốc độ chạy",
            Min = 16,
            Max = 300,
            Default = _G.WalkSpeedVal,
            Rounding = 0,
            Callback = function(v) _G.WalkSpeedVal = v end,
        })

        MovementSection:AddToggle("JumpPowerToggle", {
            Title = "Tùy chỉnh độ cao nhảy",
            Default = _G[jpKey],
            Callback = function(v) _G[jpKey] = v; if not v then restoreMovementStats("JumpPower") end end,
        })

        MovementSection:AddSlider("JumpPowerSlider", {
            Title = "Độ cao nhảy",
            Min = 50,
            Max = 500,
            Default = _G.JumpPowerVal,
            Rounding = 0,
            Callback = function(v) _G.JumpPowerVal = v end,
        })

        MovementSection:AddToggle("InfiniteJumpToggle", {
            Title = "Nhảy liên tục trên không",
            Default = _G.InfiniteJump,
            Callback = function(v) _G.InfiniteJump = v end,
        })

        MovementSection:AddToggle("InfiniteEnergyToggle", {
            Title = "Giữ đầy thanh năng lượng",
            Default = _G.InfiniteEnergy,
            Callback = function(v) _G.InfiniteEnergy = v end,
        })
    end
end)

------------------------------------------------------------
-- PHẦN 8: ĐỒNG BỘ TRẠNG THÁI & HOÀN TẤT
------------------------------------------------------------

-- Chỉ cập nhật danh sách Boss khi cửa sổ đang mở để tiết kiệm CPU.
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and (_G.MultiAccMode and 8.0 or 4.5) or 12.0)
        if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and refreshBossInterface then
            pcall(refreshBossInterface, false)
        end
    end
end)

-- Bản đồ đồng bộ tùy chọn UI ↔ trạng thái lưu khi chuyển máy chủ.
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
        UseSea3PortalsToggle = "UseSea3Portals",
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
        SeaUseMeleeToggle = "SeaUseMelee",
        SeaMeleeZToggle = "SeaMeleeZ",
        SeaMeleeXToggle = "SeaMeleeX",
        SeaMeleeCToggle = "SeaMeleeC",
        SeaUseFruitToggle = "SeaUseFruit",
        SeaFruitZToggle = "SeaFruitZ",
        SeaFruitXToggle = "SeaFruitX",
        SeaFruitCToggle = "SeaFruitC",
        SeaFruitVToggle = "SeaFruitV",
        SeaFruitFToggle = "SeaFruitF",
        SeaUseSwordToggle = "SeaUseSword",
        SeaSwordZToggle = "SeaSwordZ",
        SeaSwordXToggle = "SeaSwordX",
        SeaUseGunToggle = "SeaUseGun",
        SeaGunZToggle = "SeaGunZ",
        SeaGunXToggle = "SeaGunX",
        AutoMirageIslandToggle = "AutoMirageIsland",
        AutoMirageChestToggle = "AutoMirageChest",
        AutoKitsuneIslandToggle = "AutoKitsuneIsland",
        AutoPrehistoricIslandToggle = "AutoPrehistoricIsland",
        AutoFrozenDimensionToggle = "AutoFrozenDimension",
        AutoSeaDungeonToggle = "AutoSeaDungeon",
        DungeonUnequipForMirrorToggle = "DungeonUnequipForMirror",
        AutoFactory = "AutoFactory",
        EventNotifierToggle = "EventNotifier",
        AutoMagnetEventToggle = "AutoMagnetEvent",
        AutoAwakenedBossToggle = "AutoAwakenedBoss",
        AutoHolidayEventToggle = "AutoHolidayEvent",
        AutoChristmasEventToggle = "AutoChristmasEvent",
        AutoFarmCandyToggle = "AutoFarmCandy",
        CandyIncludeNorthPoleToggle = "CandyIncludeNorthPole",
        ChristmasHourlyPresentsToggle = "ChristmasHourlyPresents",
        ChristmasDeliveriesToggle = "ChristmasDeliveries",
        ChristmasFarmGiftBoxesToggle = "ChristmasFarmGiftBoxes",
        ChristmasAutoKrampusToggle = "ChristmasAutoKrampus",
        ChristmasAutoGachaToggle = "ChristmasAutoGacha",
        AutoEventBossToggle = "AutoEventBoss",
        AutoDarkbeardToggle = "AutoDarkbeard",
        AutoFistOfDarknessToggle = "AutoFistOfDarkness",
        FistHuntMethodDrop = "FistHuntMethod",
        AutoSummonDarkbeardWithFistToggle = "AutoSummonDarkbeardWithFist",
        AutoCursedCaptainToggle = "AutoCursedCaptain",
        AutoPirateRaidToggle = "AutoPirateRaid",
        AutoCakePrinceToggle = "AutoCakePrince",
        AutoDoughKingToggle = "AutoDoughKing",
        DoughKingModeDrop = "DoughKingMode",
        DoughKingSafeBufferToggle = "DoughKingSafeBuffer",
        AutoEliteHunterToggle = "AutoEliteHunter",
        AutoHopAdminToggle = "AutoHopAdmin",
        AutoAntiCrashToggle = "AutoAntiCrash",
        AutoReconnectToggle = "AutoReconnect",
        AutoFPSBoostToggle = "AutoFPSBoost",
        AutoClearVFXToggle = "AutoClearVFX",
        HideDamageCounterToggle = "HideDamageCounter",
        Disable3DRenderToggle = "Disable3DRender",
        TargetFPSCapDrop = "TargetFPSCap",
        MultiAccModeToggle = "MultiAccMode",
        AutoUpdateFromGit = "AutoUpdateFromGit",
        GitUrlInput = "HAOTOOL_GIT_URL",
        AutoFarmObs = "AutoFarmObs",
        AutoFarmBone = "AutoFarmBone",
        AutoRandomBoneToggle = "AutoRandomBone",
        AutoSummonBossItemsToggle = "AutoSummonBossItems",
        PreferFistForCyborgToggle = "PreferFistForCyborg",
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
        AutoBuyChipOnDupFruitToggle = "AutoBuyChipOnDupFruit",
        AutoRaidOnDupFruitToggle = "AutoRaidOnDupFruit",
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
        AutoDodgeBossToggle = "AutoDodgeBoss",
        AutoDodgeToggle = "AutoDodge",
        AutoSaberQuestToggle = "AutoSaberQuest",
        AutoElectricV1QuestToggle = "AutoElectricV1Quest",
        AutoFightingStyleQuestToggle = "AutoFightingStyleQuest",
        SelectedFightingStyleAutoDrop = "SelectedFightingStyleAuto",
        AutoFSHopBossToggle = "AutoFSHopBoss",
        AutoSwordQuestToggle = "AutoSwordQuest",
        SelectedSwordAutoDrop = "SelectedSwordAuto",
        AutoSwordHopBossToggle = "AutoSwordHopBoss",
        AutoSoulGuitarToggle = "AutoSoulGuitar",
        SoulGuitarAutoHopFullMoonToggle = "SoulGuitarAutoHopFullMoon",
        SoulGuitarAutoMaterialsToggle = "SoulGuitarAutoMaterials",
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
        AutoRaceV4Toggle = "AutoRaceV4",
        AutoRaceV4SailMirageToggle = "AutoRaceV4SailMirage",
        AutoRaceV4KillTrialPvPToggle = "AutoRaceV4KillTrialPvP",
        AutoRaceV4TrainToggle = "AutoRaceV4Train",
        AutoRaceV4HopFullMoonToggle = "AutoRaceV4HopFullMoon",
        AutoCyborgRaceToggle = "AutoCyborgRace",
        CyborgFistInsertedToggle = "CyborgFistInserted",
        CyborgChestHopToggle = "CyborgChestHop",
        CyborgCollectFruitToggle = "CyborgCollectFruit",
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
        FruitHopDelaySlider = "FruitHopDelay",
        FruitHopPreferLowToggle = "FruitHopPreferLow",
        FruitHopGhoulBossToggle = "FruitHopGhoulBoss",
        FruitHopAutoBuyGhoulToggle = "FruitHopAutoBuyGhoul",
        FruitHopFactoryToggle = "FruitHopFactory",
        FruitHopServerBossToggle = "FruitHopServerBoss",
        FruitHopPirateRaidToggle = "FruitHopPirateRaid",
        FruitHopAllMapBossToggle = "FruitHopAllMapBoss",
        LowServerMaxPlayersSlider = "LowServerMaxPlayers",
        AutoRedeemExpCodesToggle = "AutoRedeemExpCodes",
        AutoRedeemResetCodesToggle = "AutoRedeemResetCodes",
        AutoChooseTeamToggle = "AutoChooseTeam",
        PreferredTeamDrop = "PreferredTeam",
        ShowCenterStopButtonToggle = "ShowCenterStopButton",
        ESPPlayerColor = "ESPPlayerColor",
        ESPMobColorPick = "ESPMobColor",
        ESPBossColorPick = "ESPBossColor",
        ESPFruitColorPick = "ESPFruitColor",
    }

do
    local actionSet = {}
    if type(RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS) == "table" then
        for _, k in ipairs(RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS) do
            actionSet[k] = true
        end
    end
    for optionId, stateKey in pairs(teleportOptionMap) do
        if actionSet[stateKey] then
            actionAutoOptionToKey[optionId] = stateKey
        end
    end
end

if type(teleportState) ~= "table" and SaveManager then
    pcall(function()
        local ignoreAutoList = {}
        for optId, _ in pairs(actionAutoOptionToKey) do
            table.insert(ignoreAutoList, optId)
        end
        if #ignoreAutoList > 0 and SaveManager.SetIgnoreIndexes then
            SaveManager:SetIgnoreIndexes(ignoreAutoList)
        end
        suppressUserAutoMark = true
        SaveManager:LoadAutoloadConfig()
        local actionKeys = RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS
        if type(actionKeys) == "table" then
            for _, autoKey in ipairs(actionKeys) do
                _G[autoKey] = false
            end
        end
        if Fluent and Fluent.Options then
            for optId, _ in pairs(actionAutoOptionToKey) do
                local opt = Fluent.Options[optId]
                if opt and opt.Value == true and opt.SetValue then
                    pcall(function() opt:SetValue(false) end)
                end
            end
        end
        suppressUserAutoMark = false
    end)
end

if type(teleportState) == "table" and Fluent and Fluent.Options then
    local fmPrepValToLabel = { Melee = "Cận chiến (Melee)", Sword = "Kiếm (Sword)" }
    local fmModeValToLabel = {
        Quest = "Theo nhiệm vụ theo cấp",
        Bone = "Lâu đài ma — Vừa cày Xương vừa cày Trái (Biển 3)",
        Nearest = "Quái gần nhân vật",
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
            elseif optionId == "FruitMasteryPrepWeaponDrop" then
                displayValue = fmPrepValToLabel[value] or value
            elseif optionId == "FruitMasteryModeDrop" then
                displayValue = fmModeValToLabel[value] or value
            elseif optionId == "StatDropdown" then
                displayValue = statValueToLabel[value] or value
            elseif optionId == "PreferredTeamDrop" then
                displayValue = teamValueToLabel[value] or value
            elseif optionId == "RaidMaxFruitPriceDrop" then
                displayValue = raidPriceValueToLabel[tonumber(value)] or raidPriceLabels[3]
            elseif optionId == "TargetFPSCapDrop" then
                displayValue = fpsCapValueToLabel[tonumber(value)] or "60 FPS (Mượt chuẩn)"
            elseif optionId == "FightingStyleShopDrop" then
                displayValue = CombatShop.GetStyleLabel(value)
            elseif optionId == "SelectedFightingStyleAutoDrop" then
                displayValue = (RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStyleLabel and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStyleLabel(value)) or value
            elseif optionId == "SelectedSwordAutoDrop" then
                displayValue = (RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetOptionLabel and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetOptionLabel(value)) or value
            elseif optionId == "SelectedBossDrop" or optionId == "BossTPDrop" then
                displayValue = bossNameToStatusLabel[value] or value
            end
            if option.Value ~= displayValue then
                pcall(function() option:SetValue(displayValue) end)
            end
        end
    end
end

uiInitializing = false
Fluent.FastInit = false
Fluent.SafeCallback = origFluentSafeCallback
RuntimeEnv._modeCacheAt = 0

-- Chỉ đánh dấu "người dùng đã bật Auto trong phiên" khi người dùng thật sự chạm bật công tắc sau khi mở menu!
if Fluent and Fluent.Options then
    for optionId, _ in pairs(actionAutoOptionToKey) do
        local option = Fluent.Options[optionId]
        if option and type(option.Callback) == "function" then
            local origCb = option.Callback
            option.Callback = function(v)
                if (not uiInitializing) and (not suppressUserAutoMark) and v == true then
                    RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO = true
                    RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL = 0
                end
                local res = origCb(v)
                if (not uiInitializing) and (not suppressUserAutoMark) and v == false then
                    local anyStillActive = false
                    local actionKeys = RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS
                    if type(actionKeys) == "table" then
                        for _, k in ipairs(actionKeys) do
                            if _G[k] == true then
                                anyStillActive = true
                                break
                            end
                        end
                    end
                    if not anyStillActive then
                        RuntimeEnv.HAOTOOL_SERVER_HOP_CACHE = nil
                        RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO = false
                        pcall(saveTeleportState, false)
                    end
                end
                if not uiInitializing then
                    refreshStopAutoButtonVisibility()
                end
                return res
            end
        end
    end
end

-- Tiêu hủy ngay vé Hop 1-lần trên đĩa sau khi vào phòng mới (nếu thoát game mở lại lần sau sẽ là lần đầu vào game sạch 100%)
pcall(saveTeleportState, false)

if type(teleportState) == "table" then
    local resumedMode = getActiveMovementMode(true)
    if not resumedMode then
        if _G.ServerHopNoFruit then
            resumedMode = "Hop Server Nhặt Trái"
        elseif type(RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS) == "table" then
            for _, k in ipairs(RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS) do
                if _G[k] == true then
                    resumedMode = k
                    break
                end
            end
        end
    end
    if resumedMode then
        notify("🔄 Đã khôi phục sau Hop Server", "Tiếp tục tự động chạy: " .. tostring(resumedMode) .. ".", 6)
    end
end

RuntimeEnv.HAOTOOL_UI_READY = createdTabCount == EXPECTED_TAB_COUNT
RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = nil
refreshStopAutoButtonVisibility()

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait((_G.Disable3DRender or _G.MultiAccMode) and 1.5 or 0.9)
        refreshStopAutoButtonVisibility()
    end
end)

notify(
    "HAOTOOL v" .. RequestedScriptVersion,
    "Biển " .. WorldSea
        .. " · " .. #(WorldSea == 1 and QuestsSea1 or WorldSea == 2 and QuestsSea2 or QuestsSea3) .. " nhiệm vụ"
        .. " · " .. #islandNames .. " đảo"
        .. "\nĐã nạp " .. createdTabCount .. "/" .. EXPECTED_TAB_COUNT .. " tab · Nhấn RightControl hoặc nút H để ẩn/hiện",
    5
)

print("[HAOTOOL] v" .. RequestedScriptVersion .. " sẵn sàng (Biển " .. WorldSea .. ", " .. createdTabCount .. " tab)")

end

buildMainInterface()
