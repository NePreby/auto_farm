local HAOTOOL_SOURCE = [========[
local RuntimeEnv = getgenv and getgenv() or _G
local RequestedScriptVersion = "4.2.0"
if RuntimeEnv.HAOTOOL_RUNNING then
    -- Khi người dùng bấm EXECUTE lại trong Delta X: Xóa giao diện cũ và dựng lại giao diện mới 100%
    if type(RuntimeEnv.HAOTOOL_DESTROY_UI) == "function" then
        pcall(RuntimeEnv.HAOTOOL_DESTROY_UI)
    end
    RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
    RuntimeEnv.HAOTOOL_RUNNING = nil
    RuntimeEnv.HAOTOOL_TOGGLE_MENU = nil
    RuntimeEnv.HAOTOOL_DESTROY_UI = nil
    RuntimeEnv.HAOTOOL_TELEPORT_QUEUED = nil
    task.wait(0.1)
end
RuntimeEnv.HAOTOOL_RUNNING = true
local CurrentRunToken = {}
RuntimeEnv.HAOTOOL_RUN_TOKEN = CurrentRunToken
RuntimeEnv.HAOTOOL_SCRIPT_VERSION = RequestedScriptVersion
RuntimeEnv.HAOTOOL_UI_READY = false
RuntimeEnv.HAOTOOL_TAB_COUNT = 0

--[[
    ================================================================================
    ⚡ HAOTOOL | BLOX FRUITS V4.2.0 — AUTO NV LV 3000 TỐI ƯU (DEDICATED TASK RUNNERS + REAL PROP HIT + NPC CLAIM)
    --------------------------------------------------------------------------------
    Developer   : HAOTOOL Team
    UI Library  : Fluent (Embedded Fast-Boot + Responsive Mobile/PC)
    Tương thích : Delta, Solara, Wave, Fluxus, Codex, Xeno
    Ẩn/Hiện GUI : Phím RightControl hoặc nút tròn H
    ================================================================================
    LƯU Ý:
    • Không dùng VirtualUser:CaptureController() (gây đơ GUI)
    • Tất cả remote đều bọc pcall để an toàn
    • Mỗi chức năng chạy trong task.spawn riêng, crash 1 cái không ảnh hưởng cái khác
    ================================================================================
--]]

------------------------------------------------------------
-- PHẦN 1: KHỞI TẠO & SERVICES
------------------------------------------------------------

if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(1)

-- Services khởi tạo TRƯỚC hook Anti-Kick để Player luôn hợp lệ (không bị nil).
local Players             = game:GetService("Players")
local Player              = Players.LocalPlayer
local TweenService        = game:GetService("TweenService")
local RunService          = game:GetService("RunService")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local UserInputService    = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser         = game:GetService("VirtualUser")
local TeleportService     = game:GetService("TeleportService")
local HttpService         = game:GetService("HttpService")
local Lighting            = game:GetService("Lighting")
local Workspace           = game:GetService("Workspace")

local function safeCommF(...)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if not commF or not commF:IsA("RemoteFunction") then
        return false, nil
    end
    local args = {...}
    return pcall(function()
        return commF:InvokeServer(table.unpack(args))
    end)
end

-- ====== BẢO VỆ ANTI-KICK CLIENT HOOK (chỉ gắn 1 lần, tránh chồng hook khi chạy lại) ======
if not RuntimeEnv.HAOTOOL_ANTIKICK_HOOKED then
    pcall(function()
        if hookmetamethod and checkcaller and getnamecallmethod then
            local oldNamecall
            oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
                local method = getnamecallmethod()
                if not checkcaller() then
                    if (method == "Kick" or method == "kick") and self == Players.LocalPlayer then
                        warn("[HAOTOOL ANTI-BAN] Đã chặn lệnh Kick từ game client!")
                        return nil
                    end
                end
                return oldNamecall(self, ...)
            end)
            RuntimeEnv.HAOTOOL_ANTIKICK_HOOKED = true
        end
    end)
end

-- Chọn phe phải chạy trước khi chờ Character: Blox Fruits chỉ tạo nhân vật sau khi chọn phe.
RuntimeEnv.HAOTOOL_TEAM_CONTROLLER_READY = false
RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Đang chờ màn hình chọn phe"

do
    local teleportPreference = RuntimeEnv.HAOTOOL_TELEPORT_STATE
    local autoFromTeleport = type(teleportPreference) == "table"
        and teleportPreference.AutoChooseTeam or nil
    local preferredFromTeleport = type(teleportPreference) == "table"
        and teleportPreference.PreferredTeam or nil
    local startupAutoEnabled = autoFromTeleport ~= false and _G.AutoChooseTeam ~= false
    local startupTeamName = (preferredFromTeleport or _G.PreferredTeam) == "Marines"
        and "Marines" or "Pirates"

    local GuiService = game:GetService("GuiService")
    local StarterGui = game:GetService("StarterGui")
    local startupUiClickAttempts = 0

    local function teamAlreadySelected()
        return Player.Team ~= nil and Player.Neutral == false
    end

    -- Ẩn thanh Backpack xám mặc định của Roblox khi Blox Fruits đã vào game (tránh đè lên thanh vũ khí/skill riêng của Blox Fruits!)
    local function hideDefaultRobloxBackpack()
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            if pg and pg:FindFirstChild("Main") and teamAlreadySelected() then
                StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
            end
        end)
    end

    local function getChooseTeamGui()
        local playerGui = Player:FindFirstChildOfClass("PlayerGui")
        if not playerGui then return nil end
        local mainGui = playerGui:FindFirstChild("Main")
        local chooseGui = mainGui and mainGui:FindFirstChild("ChooseTeam")
        if chooseGui then return chooseGui end
        return playerGui:FindFirstChild("ChooseTeam", true)
    end

    local function isChooseTeamVisible(chooseGui)
        if not chooseGui then return false end
        if chooseGui:IsA("GuiObject") then return chooseGui.Visible end
        if chooseGui:IsA("ScreenGui") then return chooseGui.Enabled end
        return true
    end

    local function findStartupTeamButton(teamName)
        local chooseGui = getChooseTeamGui()
        if not chooseGui or not isChooseTeamVisible(chooseGui) then return nil, chooseGui end

        -- 1. Đường dẫn chuẩn của Blox Fruits: ChooseTeam.Container[Pirates/Marines].Frame.ViewportFrame.TextButton
        local container = chooseGui:FindFirstChild("Container")
        local teamNode = container and container:FindFirstChild(teamName)
        if teamNode then
            local frame = teamNode:FindFirstChild("Frame")
            local vp = frame and frame:FindFirstChild("ViewportFrame")
            local vpBtn = vp and vp:FindFirstChild("TextButton")
            if vpBtn and vpBtn:IsA("GuiButton") then return vpBtn, chooseGui end
            local textBtn = frame and frame:FindFirstChild("TextButton")
            if textBtn and textBtn:IsA("GuiButton") then return textBtn, chooseGui end
            local anyBtn = teamNode:FindFirstChildWhichIsA("TextButton", true) or teamNode:FindFirstChildWhichIsA("GuiButton", true)
            if anyBtn then return anyBtn, chooseGui end
        end

        local direct = chooseGui:FindFirstChild(teamName, true)
        if direct then
            if direct:IsA("GuiButton") then return direct, chooseGui end
            local directButton = direct:FindFirstChildWhichIsA("TextButton", true) or direct:FindFirstChildWhichIsA("GuiButton", true)
            if directButton then return directButton, chooseGui end
        end

        local keywords = teamName == "Marines" and {"marine", "hải quân"} or {"pirate", "hải tặc"}
        for _, object in ipairs(chooseGui:GetDescendants()) do
            if object:IsA("GuiButton") then
                local parts = {object.Name}
                if object:IsA("TextButton") then table.insert(parts, object.Text) end
                local ancestor = object.Parent
                for _ = 1, 4 do
                    if not ancestor then break end
                    table.insert(parts, ancestor.Name)
                    ancestor = ancestor.Parent
                end
                local joined = string.lower(table.concat(parts, " "))
                for _, kw in ipairs(keywords) do
                    if string.find(joined, kw, 1, true) then
                        return object, chooseGui
                    end
                end
            end
        end
        return nil, chooseGui
    end

    local function clickStartupTeamButton(button)
        if not button then return false end
        local fired = false

        -- 1. Kích hoạt trực tiếp callback LocalScript của nút ChooseTeam (để Blox Fruits khởi tạo đủ Kho Vật Phẩm, Shop Trái, Kỹ Năng & Hotbar!)
        if type(getconnections) == "function" then
            pcall(function()
                for _, sig in ipairs({button.Activated, (button:IsA("TextButton") or button:IsA("ImageButton")) and button.MouseButton1Click or nil}) do
                    if sig then
                        for _, connection in ipairs(getconnections(sig)) do
                            if connection.Function then
                                task.spawn(connection.Function)
                                fired = true
                            elseif connection.Fire then
                                connection:Fire()
                                fired = true
                            end
                        end
                    end
                end
            end)
        end

        if type(firesignal) == "function" then
            pcall(function()
                firesignal(button.Activated)
                if button:IsA("TextButton") or button:IsA("ImageButton") then
                    firesignal(button.MouseButton1Click)
                end
                fired = true
            end)
        end

        task.wait(0.35)
        if teamAlreadySelected() then return true end

        -- 2. Chạm/Click trực tiếp đúng tâm nút trên màn hình (cộng bù GuiInset cho Mobile/Delta & PC)
        if button.Visible and button.AbsoluteSize.X > 0 and button.AbsoluteSize.Y > 0 then
            local inset = Vector2.zero
            pcall(function() inset = GuiService:GetGuiInset() end)
            local cx = math.floor(button.AbsolutePosition.X + button.AbsoluteSize.X * 0.5 + inset.X)
            local cy = math.floor(button.AbsolutePosition.Y + button.AbsoluteSize.Y * 0.5 + inset.Y)
            pcall(function()
                if UserInputService.TouchEnabled then
                    VirtualInputManager:SendTouchEvent(1, 0, cx, cy)
                    task.wait(0.05)
                    VirtualInputManager:SendTouchEvent(1, 2, cx, cy)
                else
                    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                    task.wait(0.06)
                    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
                end
                fired = true
            end)
        end
        return fired
    end

    local function tryStartupTeam(teamName, _allowRemoteFallback)
        if teamAlreadySelected() then
            hideDefaultRobloxBackpack()
            RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Đã có phe"
            return true, "Nhân vật đã có phe."
        end

        -- TUYỆT ĐỐI KHÔNG tự gọi remote CommF_:InvokeServer("SetTeam") và KHÔNG ép bật CoreGui.Backpack!
        -- Gọi SetTeam vượt mặt màn hình ChooseTeam sẽ khiến Blox Fruits mất Hotbar riêng, mất nút Kỹ Năng, không mở được Kho Vật Phẩm & NPC Bán Trái!
        local button = findStartupTeamButton(teamName)
        if button then
            startupUiClickAttempts = startupUiClickAttempts + 1
            clickStartupTeamButton(button)
            task.wait(0.6)
            if teamAlreadySelected() then
                task.wait(0.3)
                hideDefaultRobloxBackpack()
                RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Đã chọn " .. teamName .. " trên giao diện"
                return true, "Đã chọn phe."
            end
        end

        RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = button
            and ("Đang bấm nút chọn phe (" .. startupUiClickAttempts .. ")...")
            or "Đang chờ màn hình chọn phe Blox Fruits tải xong..."
        return false, RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS
    end

    RuntimeEnv.HAOTOOL_STARTUP_TEAM_PICKER = tryStartupTeam

    task.spawn(function()
        if not startupAutoEnabled then
            RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Tự chọn phe đang tắt"
            return
        end

        -- Chờ game load xong giao diện ChooseTeam (tối đa 10 lần bấm UI; nếu không được giữ nguyên màn hình để bạn chạm tay không bị lỗi HUD)
        local deadline = os.clock() + 45
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken
            and RuntimeEnv.HAOTOOL_TEAM_CONTROLLER_READY ~= true
            and not teamAlreadySelected()
            and startupUiClickAttempts < 10
            and os.clock() < deadline do
            tryStartupTeam(startupTeamName, false)
            task.wait(0.85)
        end
        if teamAlreadySelected() then
            task.wait(0.5)
            hideDefaultRobloxBackpack()
        end
    end)
end

local featureErrors = {}
local function runFeature(featureName, callback)
    local ok, result = pcall(callback)
    if ok then
        featureErrors[featureName] = nil
        return true, result
    end

    local old = featureErrors[featureName]
    local now = os.clock()
    featureErrors[featureName] = {Message = tostring(result), Time = now}
    if not old or now - old.Time >= 8 then
        warn("[HAOTOOL/" .. featureName .. "] " .. tostring(result))
    end
    return false, result
end

local trackConnection, disconnectAllTrackedConnections
;(function()
    local trackedConnections = {}
    function trackConnection(conn)
        if conn then table.insert(trackedConnections, conn) end
        return conn
    end

    function disconnectAllTrackedConnections()
        for i = #trackedConnections, 1, -1 do
            local conn = trackedConnections[i]
            trackedConnections[i] = nil
            pcall(function() conn:Disconnect() end)
        end
    end
end)()

-- Character tracking
local Character = Player.Character
trackConnection(Player.CharacterAdded:Connect(function(char)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    Character = char
    task.wait(0.5) -- Đợi character load xong
end))

-- Truy cập dữ liệu người chơi theo một đường duy nhất, chịu được lúc Data tải chậm.
local function getPlayerData()
    return Player:FindFirstChild("Data")
end

local function getPlayerValue(name, fallback)
    local data = getPlayerData()
    local valueObject = data and data:FindFirstChild(name)
    if not valueObject then return fallback end
    local ok, value = pcall(function() return valueObject.Value end)
    if ok and value ~= nil then return value end
    return fallback
end

local function getPlayerLevel()
    return tonumber(getPlayerValue("Level", 1)) or 1
end

local function getPlayerBeli()
    return tonumber(getPlayerValue("Beli", 0)) or 0
end

-- Nhận diện Sea hiện tại đa tầng: PlaceId (Global + Update 30/VNG) → Version HUD (-Sea1/2/3) → _WorldOrigin.Locations → EnemySpawns → Map/NPCs/Enemies
local cachedAuthoritativeSea = nil
local function detectWorldSea()
    local placeId = game.PlaceId
    -- Tầng 1: PlaceId chính thức (Global & Update 30 / Sub-place / VNG)
    if placeId == 2753915549 or placeId == 85211729168715 then return 1 end
    if placeId == 4442272183 or placeId == 79091703265657 then return 2 end
    if placeId == 7449423635 or placeId == 100117331123089 then return 3 end

    if cachedAuthoritativeSea then
        return cachedAuthoritativeSea
    end

    -- Tầng 2: Đọc trực tiếp nhãn phiên bản game góc dưới trái (VD: "v30.1.7-Sea2 : 77638ba7")
    local pg = Player:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, desc in ipairs(pg:GetDescendants()) do
            if desc:IsA("TextLabel") then
                local txt = desc.Text
                if type(txt) == "string" and #txt >= 4 and #txt <= 64 then
                    local seaNum = string.lower(txt):match("%-sea([123])")
                    if seaNum then
                        cachedAuthoritativeSea = tonumber(seaNum)
                        return cachedAuthoritativeSea
                    end
                end
            end
        end
    end

    -- Tầng 3: _WorldOrigin.Locations (luôn có sẵn trên client dù StreamingEnabled đang bật!)
    local origin = Workspace:FindFirstChild("_WorldOrigin") or Workspace:FindFirstChild("WorldOrigin")
    local locations = origin and origin:FindFirstChild("Locations")
    if locations then
        for _, loc in ipairs(locations:GetChildren()) do
            local n = string.lower(loc.Name)
            if n == "kingdom of rose" or n == "green zone" or n == "hot and cold"
                or n == "cursed ship" or n == "forgotten island" or n == "graveyard"
                or n == "ice castle" or n == "snow mountain" or n == "dark arena" or n == "cafe" then
                cachedAuthoritativeSea = 2
                return 2
            elseif n == "port town" or n == "hydra island" or n == "great tree"
                or n == "floating turtle" or n == "castle on the sea" or n == "haunted castle"
                or n == "sea of treats" or n == "tiki outpost" or n == "cake land" or n == "peanut island" then
                cachedAuthoritativeSea = 3
                return 3
            elseif n == "middle town" or n == "pirate starter" or n == "marine starter"
                or n == "jungle" or n == "pirate village" or n == "frozen village"
                or n == "marine fortress" or n == "magma village" or n == "fountain city" then
                cachedAuthoritativeSea = 1
                return 1
            end
        end
    end

    -- Tầng 4: _WorldOrigin.EnemySpawns (luôn replicate đủ toàn Sea)
    local enemySpawns = origin and origin:FindFirstChild("EnemySpawns")
    if enemySpawns then
        for _, sp in ipairs(enemySpawns:GetChildren()) do
            local n = string.lower(sp.Name)
            if n:find("swan pirate", 1, true) or n:find("water fighter", 1, true)
                or n:find("factory staff", 1, true) or n:find("snow trooper", 1, true)
                or n:find("ship deckhand", 1, true) or n:find("arctic warrior", 1, true) then
                cachedAuthoritativeSea = 2
                return 2
            elseif n:find("pirate millionaire", 1, true) or n:find("dragon crew", 1, true)
                or n:find("marine commodore", 1, true) or n:find("fishman raider", 1, true)
                or n:find("reborn skeleton", 1, true) or n:find("cookie crafter", 1, true) then
                cachedAuthoritativeSea = 3
                return 3
            elseif n:find("galley pirate", 1, true) or n:find("galley captain", 1, true)
                or n:find("desert bandit", 1, true) or n:find("fishman warrior", 1, true) then
                cachedAuthoritativeSea = 1
                return 1
            end
        end
    end

    -- Tầng 5: Map (kể cả tên thư mục nội bộ như Dressrosa / GreenBit / ForgottenIsland) + NPCs + Enemies
    local map = Workspace:FindFirstChild("Map")
    local npcs = Workspace:FindFirstChild("NPCs")
    local enemies = Workspace:FindFirstChild("Enemies")

    if (map and (map:FindFirstChild("Dressrosa") or map:FindFirstChild("Cafe") or map:FindFirstChild("Kingdom of Rose")
            or map:FindFirstChild("GreenBit") or map:FindFirstChild("Green Zone") or map:FindFirstChild("CircleIsland")
            or map:FindFirstChild("IceCastle") or map:FindFirstChild("ForgottenIsland") or map:FindFirstChild("ZombieIsland")
            or map:FindFirstChild("DarkArena") or map:FindFirstChild("CursedShip") or map:FindFirstChild("Cursed Ship")
            or map:FindFirstChild("Ice Side") or map:FindFirstChild("Hot and Cold")))
        or (npcs and (npcs:FindFirstChild("Manager") or npcs:FindFirstChild("Bartilo") or npcs:FindFirstChild("Trevor") or npcs:FindFirstChild("Mr. Captain")))
        or (enemies and (enemies:FindFirstChild("Raider") or enemies:FindFirstChild("Mercenary") or enemies:FindFirstChild("Swan Pirate")
            or enemies:FindFirstChild("Factory Staff") or enemies:FindFirstChild("Water Fighter") or enemies:FindFirstChild("Sea Soldier")
            or enemies:FindFirstChild("Jeremy") or enemies:FindFirstChild("Orbitus") or enemies:FindFirstChild("Don Swan"))) then
        cachedAuthoritativeSea = 2
        return 2
    end

    if (map and (map:FindFirstChild("Tiki Outpost") or map:FindFirstChild("TikiOutpost") or map:FindFirstChild("Turtle")
            or map:FindFirstChild("FloatingTurtle") or map:FindFirstChild("Port Town") or map:FindFirstChild("PortTown")
            or map:FindFirstChild("Haunted Castle") or map:FindFirstChild("HauntedCastle") or map:FindFirstChild("Hydra Island")
            or map:FindFirstChild("GreatTree") or map:FindFirstChild("CakeLoaf")))
        or (npcs and (npcs:FindFirstChild("Horned Man") or npcs:FindFirstChild("Lunarian") or npcs:FindFirstChild("Elite Hunter")))
        or (enemies and (enemies:FindFirstChild("Pirate Millionaire") or enemies:FindFirstChild("Dragon Crew Warrior")
            or enemies:FindFirstChild("Marine Commodore") or enemies:FindFirstChild("Katakuri"))) then
        cachedAuthoritativeSea = 3
        return 3
    end

    if (map and (map:FindFirstChild("Town") or map:FindFirstChild("Jungle") or map:FindFirstChild("Pirate")
            or map:FindFirstChild("Desert") or map:FindFirstChild("Ice") or map:FindFirstChild("Prison")
            or map:FindFirstChild("Fountain") or map:FindFirstChild("Sky")))
        or (npcs and (npcs:FindFirstChild("Experienced Captain") or npcs:FindFirstChild("Military Detective"))) then
        cachedAuthoritativeSea = 1
        return 1
    end

    local lvl = getPlayerLevel()
    if lvl >= 1500 then return 3
    elseif lvl >= 700 then return 2
    else return 1
    end
end

local WorldSea = detectWorldSea()

local function getCurrentSeaPlaceId()
    if type(game.PlaceId) == "number" and game.PlaceId > 0 then
        return game.PlaceId
    end
    local sea = detectWorldSea()
    if sea == 2 then return 4442272183
    elseif sea == 3 then return 7449423635
    else return 2753915549
    end
end

------------------------------------------------------------
-- PHẦN 1.5: LOAD FLUENT UI LIBRARY
------------------------------------------------------------

local Fluent, SaveManager, InterfaceManager

-- Helper chọn container GUI an toàn cho mọi executor (gethui -> CoreGui -> PlayerGui)
local function getSafeGuiContainer()
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then return hui end
    end
    local okCore, core = pcall(function()
        local cg = game:GetService("CoreGui")
        local _ = cg.Name
        return cg
    end)
    if okCore and core then return core end
    return Player:FindFirstChildOfClass("PlayerGui") or Player:WaitForChild("PlayerGui", 15)
end

local function findInGuiContainers(name)
    local containers = {}
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then table.insert(containers, hui) end
    end
    local okCore, cg = pcall(function() return game:GetService("CoreGui") end)
    if okCore and cg then table.insert(containers, cg) end
    local pg = Player:FindFirstChildOfClass("PlayerGui")
    if pg then table.insert(containers, pg) end

    for _, container in ipairs(containers) do
        local ok, found = pcall(function() return container:FindFirstChild(name) end)
        if ok and found then return found end
    end
    return nil
end

local loadAddonFromCacheOrRemote
;(function()
    local function showStartupError(message)
    RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = tostring(message)
    pcall(function()
        local old = findInGuiContainers("HAOTOOL_StartupError")
        if old then old:Destroy() end

        local gui = Instance.new("ScreenGui")
        gui.Name = "HAOTOOL_StartupError"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 2000000

        local frame = Instance.new("Frame")
        frame.Size = UDim2.fromOffset(420, 150)
        frame.Position = UDim2.new(0.5, -210, 0.12, 0)
        frame.BackgroundColor3 = Color3.fromRGB(32, 22, 52)
        frame.Parent = gui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 14)
        corner.Parent = frame

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -28, 1, -28)
        label.Position = UDim2.fromOffset(14, 14)
        label.BackgroundTransparency = 1
        label.TextColor3 = Color3.fromRGB(245, 238, 255)
        label.TextWrapped = true
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Top
        label.Font = Enum.Font.Gotham
        label.TextSize = 15
        label.Text = "HAOTOOL không thể khởi động\n\n" .. tostring(message)
        label.Parent = frame

        local targetParent = getSafeGuiContainer()
        local parentOk = pcall(function() gui.Parent = targetParent end)
        if not parentOk or not gui.Parent then
            local pg = Player:FindFirstChildOfClass("PlayerGui") or Player:WaitForChild("PlayerGui", 10)
            if pg then gui.Parent = pg end
        end
    end)
end
RuntimeEnv.HAOTOOL_SHOW_STARTUP_ERROR = showStartupError

local function executeLibrarySource(source, label)
    if type(source) ~= "string" or source == "" then
        return nil, label .. ": không có mã nguồn"
    end
    local runner, compileError = loadstring(source)
    if not runner then return nil, label .. ": " .. tostring(compileError) end
    local ok, result = pcall(runner)
    if not ok then return nil, label .. ": " .. tostring(result) end
    return result
end

-- Ưu tiên nạp Fluent nhúng sẵn (khởi động tức thì, không bị treo bởi GitHub)
local fluentErrors = {}
do
    local embeddedSource = RuntimeEnv.HAOTOOL_EMBEDDED_FLUENT_SOURCE
    if (type(embeddedSource) ~= "string" or embeddedSource == "") and type(readfile) == "function" then
        pcall(function() embeddedSource = readfile("HaoToolHub/fluent.lua") end)
    end
    if type(embeddedSource) == "string" and embeddedSource ~= "" then
        local embeddedError
        Fluent, embeddedError = executeLibrarySource(embeddedSource, "Fluent nhúng")
        if embeddedError then table.insert(fluentErrors, embeddedError) end
    end
end

if not Fluent then
    local remoteOk, remoteSource = pcall(function()
        return game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/download/1.1.0/main.lua", true)
    end)
    if remoteOk then
        local remoteError
        Fluent, remoteError = executeLibrarySource(remoteSource, "Fluent mạng")
        if remoteError then table.insert(fluentErrors, remoteError) end
    else
        table.insert(fluentErrors, "Mạng: " .. tostring(remoteSource))
    end
end

if not Fluent then
    RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
    RuntimeEnv.HAOTOOL_RUNNING = nil
    local message = "Không nạp được Fluent UI. " .. table.concat(fluentErrors, " | ")
    showStartupError(message)
    warn("[HAOTOOL] " .. message)
    error(message)
end

-- Di chuyển ScreenGui của Fluent sang container an toàn (gethui / CoreGui / PlayerGui)
pcall(function()
    if Fluent and Fluent.GUI then
        local safeParent = getSafeGuiContainer()
        if safeParent and Fluent.GUI.Parent ~= safeParent then
            pcall(function() Fluent.GUI.Parent = safeParent end)
        end
        Fluent.GUI.ResetOnSpawn = false
        Fluent.GUI.DisplayOrder = 999999
    end
end)

pcall(function()
    local oldError = findInGuiContainers("HAOTOOL_StartupError")
    if oldError then oldError:Destroy() end
end)
RuntimeEnv.HAOTOOL_EMBEDDED_FLUENT_SOURCE = nil

-- Nạp SaveManager & InterfaceManager từ cache cục bộ nếu có; tải mạng ở nền để không chặn mở UI
function loadAddonFromCacheOrRemote(cachePath, url)
    if type(readfile) == "function" then
        local okRead, cached = pcall(readfile, cachePath)
        if okRead and type(cached) == "string" and #cached > 100 then
            local mod = executeLibrarySource(cached, cachePath)
            if mod then return mod end
        end
    end
    local okHttp, body = pcall(function() return game:HttpGet(url, true) end)
    if okHttp and type(body) == "string" and #body > 100 then
        if type(writefile) == "function" then
            pcall(writefile, cachePath, body)
        end
        return executeLibrarySource(body, url)
    end
    return nil
end

pcall(function()
    if type(readfile) == "function" then
        local okS, srcS = pcall(readfile, "HaoToolHub/SaveManager.lua")
        if okS and type(srcS) == "string" and #srcS > 100 then
            SaveManager = executeLibrarySource(srcS, "SaveManager cache")
        end
        local okI, srcI = pcall(readfile, "HaoToolHub/InterfaceManager.lua")
        if okI and type(srcI) == "string" and #srcI > 100 then
            InterfaceManager = executeLibrarySource(srcI, "InterfaceManager cache")
        end
    end
end)
end)()

------------------------------------------------------------
-- PHẦN 2: BIẾN CẤU HÌNH TOÀN CỤC
------------------------------------------------------------

;(function()
local function setDefault(key, value)
    if _G[key] == nil then
        _G[key] = value
    end
end

-- Farm & chiến đấu
setDefault("AutoFarmLevel", false)
setDefault("AutoFarmBossQuest", true)
setDefault("AutoFarmMastery", false)
setDefault("MasteryWeapon", "Melee")
setDefault("AutoFarmBoss", false)
setDefault("SelectedBoss", "")
setDefault("AutoFarmSeaBeast", false)
setDefault("AutoFactory", false)
setDefault("AutoPirateRaid", false)
setDefault("AutoCakePrince", false)
setDefault("AutoEliteHunter", false)
setDefault("AutoEventBoss", false)
setDefault("AutoDarkbeard", false)
setDefault("AutoCursedCaptain", false)
setDefault("AutoMagnetEvent", false)
setDefault("AutoAwakenedBoss", false)
setDefault("AutoHolidayEvent", false)
setDefault("EventNotifier", true)
setDefault("AutoFarmObs", false)
setDefault("AutoFarmBone", false)
setDefault("AutoFarmFragment", false)
setDefault("AutoFarmChest", false)
setDefault("SelectWeapon", "Melee")
setDefault("FarmMethod", "Quest")
setDefault("SelectedMob", "")
setDefault("BringMob", true)
setDefault("BringRadius", 420)
setDefault("FarmHeight", 24)
setDefault("FarmDistance", 0)
setDefault("HoldFarmPosition", true)
setDefault("FreezeTarget", true)
setDefault("AttackDelay", 0.03)
setDefault("BackgroundAttack", true)
setDefault("NoAttackAnimation", false)
setDefault("HitboxSize", 12)
setDefault("SafetyMode", true)
setDefault("AutoSkill", false)
setDefault("SkillCooldown", 1.5)

-- Raid
setDefault("AutoRaid", false)
setDefault("AutoRaidFarm", false)
setDefault("AutoAwakening", false)
setDefault("AutoLawRaid", false)
setDefault("RaidChip", "Flame")
setDefault("UseCheapFruitForRaid", true)
setDefault("RaidMaxFruitPrice", 600000)

-- Fruit
setDefault("AutoFruitFinder", false)
setDefault("AutoCollectFruit", false)
setDefault("AutoStoreFruit", true)
setDefault("FruitESP", false)
setDefault("AutoGachaFruit", false)

-- ESP
setDefault("ESPPlayer", false)
setDefault("ESPMob", false)
setDefault("ESPBoss", false)
setDefault("ESPChest", false)
setDefault("ESPFlower", false)
setDefault("ESPIsland", false)
setDefault("ESPDistance", 2000)
setDefault("ESPPlayerColor", Color3.fromRGB(0, 170, 255))
setDefault("ESPMobColor", Color3.fromRGB(255, 85, 85))
setDefault("ESPBossColor", Color3.fromRGB(255, 170, 0))
setDefault("ESPFruitColor", Color3.fromRGB(170, 0, 255))
setDefault("ESPChestColor", Color3.fromRGB(255, 255, 0))
setDefault("ESPFlowerColor", Color3.fromRGB(255, 100, 200))
setDefault("ESPTeamCheck", true)

-- Combat
setDefault("AutoHaki", true)
setDefault("AutoKen", true)
setDefault("AutoObsV2", false)
setDefault("AutoDodge", false)
setDefault("AutoSaberQuest", false)
setDefault("AutoElectricV1Quest", false)
setDefault("AutoSecret3000", false)
setDefault("AutoSecret3000Patrol", true)
setDefault("AutoSecret3000Hop", false)
setDefault("SelectedSecretIsland", "Auto (Tuần tra toàn bộ 13 đảo)")
setDefault("Secret3000ESP", false)
setDefault("AutoSea2Quest", false)
setDefault("AutoSea3Quest", false)
setDefault("SelectedFightingStyleShop", "Dark Step")

-- Nâng Tộc (Race V2 / V3 / V4)
setDefault("AutoRaceV2", false)
setDefault("AutoRaceV3", false)
setDefault("AutoMirageGear", false)
setDefault("AutoRaceTrial", false)
setDefault("AutoRaceV3Skill", false)

-- Misc
setDefault("WalkSpeedHack", false)
setDefault("WalkSpeedVal", 50)
setDefault("JumpPowerHack", false)
setDefault("JumpPowerVal", 100)
setDefault("InfiniteJump", false)
setDefault("InfiniteEnergy", false)
setDefault("AntiAFK", true)
setDefault("AutoStats", false)
setDefault("StatToUpgrade", "Melee")
setDefault("ServerHopNoFruit", false)
setDefault("LowServerMaxPlayers", 5)
setDefault("AutoRedeemExpCodes", false)
setDefault("AutoRedeemResetCodes", false)
setDefault("AutoChooseTeam", true)
setDefault("PreferredTeam", "Pirates")
setDefault("AutoHopAdmin", true)
setDefault("AutoFPSBoost", false)
setDefault("AutoClearVFX", true)
setDefault("HideDamageCounter", false)
setDefault("Disable3DRender", false)
setDefault("TargetFPSCap", 60)
setDefault("AutoUpdateFromGit", false)
setDefault("HAOTOOL_GIT_URL", "https://raw.githubusercontent.com/NePreby/auto_farm/main/main.lua")

-- Teleport
setDefault("SelectedIsland", "")
setDefault("SelectedNPC", "")
setDefault("SelectedBossTP", "")
end)()
-- ====== GIỮ TRẠNG THÁI KHI CHUYỂN SERVER ======
local teleportState = RuntimeEnv.HAOTOOL_TELEPORT_STATE
RuntimeEnv.HAOTOOL_TELEPORT_STATE = nil

if type(teleportState) == "table" then
    for key, value in pairs(teleportState) do
        _G[key] = value
    end
end

-- Level và Mastery dùng chung quyền di chuyển; không cho hai vòng farm tranh nhau.
if _G.AutoFarmLevel and _G.AutoFarmMastery then
    _G.AutoFarmMastery = false
end

local TELEPORT_STATE_FILE = "HaoToolHub/session.json"
local TELEPORT_SCRIPT_FILE = "HaoToolHub/autoload.lua"
local saveTeleportState, teleportReloadReady
;(function()
local TELEPORT_STATE_KEYS = {
    "AutoFarmLevel", "AutoFarmBossQuest", "AutoFarmMastery", "MasteryWeapon",
    "AutoFarmBoss", "SelectedBoss", "AutoFarmSeaBeast", "AutoFactory",
    "AutoPirateRaid", "AutoCakePrince", "AutoEliteHunter", "AutoEventBoss", "AutoDarkbeard", "AutoCursedCaptain", "AutoMagnetEvent", "AutoAwakenedBoss", "AutoHolidayEvent", "EventNotifier",
    "AutoFarmObs", "AutoFarmBone", "AutoFarmFragment", "AutoFarmChest",
    "SelectWeapon", "FarmMethod", "SelectedMob",
    "BringMob", "BringRadius", "FarmHeight", "FarmDistance",
    "HoldFarmPosition", "FreezeTarget", "AttackDelay", "BackgroundAttack", "NoAttackAnimation", "HitboxSize",
    "SafetyMode", "AutoSkill", "SkillCooldown",
    "AutoRaid", "AutoRaidFarm", "AutoAwakening", "AutoLawRaid", "RaidChip", "UseCheapFruitForRaid", "RaidMaxFruitPrice",
    "AutoHaki", "AutoKen", "AutoObsV2", "AutoDodge", "AutoSaberQuest", "AutoElectricV1Quest", "AutoSecret3000", "AutoSecret3000Patrol", "AutoSecret3000Hop", "SelectedSecretIsland", "Secret3000ESP", "AutoSea2Quest", "AutoSea3Quest", "SelectedFightingStyleShop",
    "AutoRaceV2", "AutoRaceV3", "AutoMirageGear", "AutoRaceTrial", "AutoRaceV3Skill",
    "AutoFruitFinder", "AutoCollectFruit", "AutoStoreFruit", "FruitESP", "AutoGachaFruit",
    "ESPPlayer", "ESPMob", "ESPBoss", "ESPChest", "ESPFlower",
    "ESPIsland", "ESPDistance", "ESPTeamCheck",
    "WalkSpeedHack", "WalkSpeedVal", "JumpPowerHack", "JumpPowerVal",
    "InfiniteJump", "InfiniteEnergy", "AntiAFK",
    "AutoStats", "StatToUpgrade", "ServerHopNoFruit", "LowServerMaxPlayers",
    "AutoRedeemExpCodes", "AutoRedeemResetCodes",
    "AutoChooseTeam", "PreferredTeam",
    "AutoHopAdmin", "AutoFPSBoost", "AutoClearVFX", "HideDamageCounter", "Disable3DRender", "TargetFPSCap", "AutoUpdateFromGit", "HAOTOOL_GIT_URL",
    "SelectedIsland", "SelectedNPC", "SelectedBossTP",
}

local TELEPORT_FOLDER = "HaoToolHub"
local lastTeleportStateJson = ""

local function collectTeleportState()
    local state = {}
    for _, key in ipairs(TELEPORT_STATE_KEYS) do
        local value = _G[key]
        local valueType = type(value)
        if valueType == "boolean" or valueType == "number" or valueType == "string" then
            state[key] = value
        end
    end
    return state
end

local function ensureTeleportFolder()
    pcall(function()
        if makefolder and (not isfolder or not isfolder(TELEPORT_FOLDER)) then
            makefolder(TELEPORT_FOLDER)
        end
    end)
end

function saveTeleportState()
    if type(writefile) ~= "function" then return false end
    ensureTeleportFolder()

    local ok, encoded = pcall(function()
        return game:GetService("HttpService"):JSONEncode(collectTeleportState())
    end)
    if not ok or encoded == lastTeleportStateJson then return ok end

    local saved = pcall(function()
        writefile(TELEPORT_STATE_FILE, encoded)
    end)
    if saved then lastTeleportStateJson = encoded end
    return saved
end

local function setupTeleportReload()
    local queueTeleport = queue_on_teleport or queueonteleport
        or (syn and syn.queue_on_teleport)
    if type(queueTeleport) ~= "function" or type(readfile) ~= "function"
        or RuntimeEnv.HAOTOOL_SOURCE_SAVED ~= true then
        return false
    end
    if RuntimeEnv.HAOTOOL_TELEPORT_QUEUED then return true end

    local queuedLoader = [==[
local env = getgenv and getgenv() or _G
env.HAOTOOL_RUNNING = nil
env.HAOTOOL_TOGGLE_MENU = nil
env.HAOTOOL_TELEPORT_QUEUED = nil
env.HAOTOOL_SOURCE_SAVED = true
pcall(function()
    env.HAOTOOL_TELEPORT_STATE = game:GetService("HttpService"):JSONDecode(
        readfile("HaoToolHub/session.json")
    )
end)
local source = readfile("HaoToolHub/autoload.lua")
local runner, compileError = loadstring(source)
if runner then
    local ok, runError = pcall(runner)
    if not ok then
        env.HAOTOOL_RUN_TOKEN = {}
        env.HAOTOOL_RUNNING = nil
        env.HAOTOOL_LAST_FATAL_ERROR = tostring(runError)
        warn("[HAOTOOL] Auto reload lỗi: " .. tostring(runError))
    else
        env.HAOTOOL_LAST_FATAL_ERROR = nil
    end
else
    env.HAOTOOL_RUN_TOKEN = {}
    env.HAOTOOL_RUNNING = nil
    env.HAOTOOL_LAST_FATAL_ERROR = tostring(compileError)
    warn("[HAOTOOL] Không biên dịch được auto reload: " .. tostring(compileError))
end
    ]==]

    local queued = pcall(queueTeleport, queuedLoader)
    RuntimeEnv.HAOTOOL_TELEPORT_QUEUED = queued
    return queued
end

teleportReloadReady = setupTeleportReload()
saveTeleportState()
pcall(function()
    trackConnection(Player.OnTeleport:Connect(function()
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        saveTeleportState()
    end))
end)
end)()

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        -- Lưu định kỳ mỗi 2.0s thay vì 0.25s để giảm 8 lần tải JSONEncode & rác RAM GC (Player.OnTeleport vẫn lưu tức thì)
        task.wait(2.0)
        saveTeleportState()
    end
end)


------------------------------------------------------------
-- PHẦN 3: DATABASE — QUEST, ĐẢO, BOSS (3 SEA)
------------------------------------------------------------

-- ==================== VŨ KHÍ (CẬP NHẬT UPDATE 30) ====================
local MeleeNames = {
    "Combat", "Advanced Combat", "Black Leg", "Dark Step", "Electro", "Electric",
    "Fishman Karate", "Water Kung Fu", "Dragon Claw", "Dragon Breath",
    "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw",
    "Dragon Talon", "Godhuman", "Sanguine Art"
}
local SwordNames = {
    "Katana", "Cutlass", "Dual Katana", "Iron Mace", "Pipe",
    "Shark Saw", "Bisento", "Trident", "Spikey Trident", "Soul Cane", "Saddi",
    "Shisui", "Yama", "Tushita", "Dark Blade", "Triple Dark Blade", "Buddy Sword",
    "Saber", "Gravity Cane", "Gravity Blade", "Pole (1st form)", "Pole (2nd form)",
    "Pole (1st Form)", "Pole (2nd Form)", "Midnight Blade", "Rengoku",
    "True Triple Katana", "Cursed Dual Katana", "Dragon Trident", "Dragonheart",
    "Shark Anchor", "Fox Lamp", "Flail", "Hallow Scythe", "Dark Dagger",
    "Canvander", "Twin Hooks", "Koko", "Wando", "Jitte", "Longsword",
    "Warden's Sword", "Wardens Sword"
}
local GunNames = {
    "Slingshot", "Refined Slingshot", "Musket", "Refined Musket",
    "Flintlock", "Dual Flintlock", "Refined Flintlock",
    "Cannon", "Bazooka", "Kabucha", "Bizarre Rifle", "Acidum Rifle",
    "Soul Guitar", "Skull Guitar", "Serpent Bow", "Venom Bow", "Dragonstorm"
}

-- ==================== ĐẢO - SEA 1 (FIRST SEA REWORK UPDATE 30) ====================
local IslandsSea1 = {
    ["Starter Island"]    = Vector3.new(1059, 24, 1549),
    ["Marine Starter"]    = Vector3.new(-2573, 24, 2046),
    ["Middle Town"]       = Vector3.new(-655, 30, 1550),
    ["Jungle"]            = Vector3.new(-1598, 40, 153),
    ["Pirate Village"]    = Vector3.new(-1182, 24, 3851),
    ["Desert"]            = Vector3.new(944, 24, 4373),
    ["Frozen Village"]    = Vector3.new(1389, 92, -1298),
    ["Marine Fortress"]   = Vector3.new(-5036, 30, 4317),
    ["Skylands"]                    = Vector3.new(-4839, 720, -2620),
    ["Upper Skylands (Tầng 1)"]     = Vector3.new(-4721, 848, -1950),
    ["Upper Skylands (Đảo Trời 2)"] = Vector3.new(-7894, 5552, -380),
    ["Upper Skylands (Đền Royal)"]  = Vector3.new(-7906, 5638, -1412),
    ["Prison"]                      = Vector3.new(4875, 24, 735),
    ["Colosseum"]                   = Vector3.new(-1516, 24, -2994),
    ["Magma Village"]               = Vector3.new(-5241, 24, 8504),
    ["Underwater City"]             = Vector3.new(61163, 24, 1819),
    ["Fountain City"]               = Vector3.new(5121, 35, 4110),
    ["Mob Island"]                  = Vector3.new(-2852, 24, 5367),
}

-- ==================== ĐẢO - SEA 2 ====================
local IslandsSea2 = {
    ["Kingdom of Rose"]    = Vector3.new(-360, 75, 390),
    ["Café"]               = Vector3.new(-379, 75, 254),
    ["Mansion"]            = Vector3.new(-390, 332, 620),
    ["Green Zone"]         = Vector3.new(-2410, 75, -3222),
    ["Graveyard"]          = Vector3.new(-5465, 90, -782),
    ["Snow Mountain"]      = Vector3.new(609, 404, -5372),
    ["Hot and Cold"]       = Vector3.new(-5700, 28, -4900),
    ["Cursed Ship"]        = Vector3.new(916, 128, 33022),
    ["Ice Castle"]         = Vector3.new(6125, 255, -6500),
    ["Forgotten Island"]   = Vector3.new(-3053, 240, -10197),
    ["Dark Arena"]         = Vector3.new(3876, 28, -3820),
    ["Usoap's Island"]     = Vector3.new(4820, 20, 2620),
}

-- ==================== ĐẢO - SEA 3 ====================
local IslandsSea3 = {
    ["Port Town"]          = Vector3.new(-290, 46, 5358),
    ["Hydra Island"]       = Vector3.new(5749, 612, -276),
    ["Great Tree"]         = Vector3.new(2276, 35, -6493),
    ["Floating Turtle"]    = Vector3.new(-12548, 338, -7486),
    ["Castle on the Sea"]  = Vector3.new(-5044, 316, -2812),
    ["Haunted Castle"]     = Vector3.new(-9516, 172, 5765),
    ["Peanut Island"]      = Vector3.new(-2104, 42, -10194),
    ["Ice Cream Island"]   = Vector3.new(-820, 68, -10965),
    ["Cake Land"]          = Vector3.new(-2021, 42, -12028),
    ["Chocolate Land"]     = Vector3.new(233, 35, -12201),
    ["Candy Land"]         = Vector3.new(-1150, 28, -14446),
    ["Sea of Treats"]      = Vector3.new(-2364, 75, -10925),
    ["Tiki Outpost"]       = Vector3.new(-16547, 65, -173),
    ["Submerged Island"]   = Vector3.new(10778, -2087, 9265),
    ["Mirage Island"]      = Vector3.new(15367, 262, 3252),
}

-- Hàm lấy đảo theo Sea hiện tại
local function getSeaIslands()
    if WorldSea == 1 then return IslandsSea1
    elseif WorldSea == 2 then return IslandsSea2
    elseif WorldSea == 3 then return IslandsSea3
    end
    return IslandsSea1
end

-- ==================== QUEST DATA — SEA 1 (Lv 1–700 • UPDATE 30 FIRST SEA REWORK) ====================
local QuestsSea1 = {
    {MinLevel=1, MaxLevel=9, QuestName="BanditQuest1", QuestNumber=1, MobName="Bandit", KillCount=5, MinReward=300, Island="Pirate Starter", NpcName="Bandit Quest Giver", QuestNpc=Vector3.new(1059.372,18.0,1550.423), MobPosition=Vector3.new(1045.963,27.003,1560.820)},
    {MinLevel=10, MaxLevel=14, QuestName="JungleQuest", QuestNumber=1, MobName="Monkey", KillCount=6, MinReward=700, Island="Jungle", NpcName="Adventurer", QuestNpc=Vector3.new(-1598.089,37.0,153.378), MobPosition=Vector3.new(-1448.518,67.853,11.466)},
    {MinLevel=15, MaxLevel=29, QuestName="JungleQuest", QuestNumber=2, MobName="Gorilla", KillCount=8, MinReward=1000, Island="Jungle", NpcName="Adventurer", QuestNpc=Vector3.new(-1598.089,37.0,153.378), MobPosition=Vector3.new(-1129.884,40.464,-525.424)},
    {MinLevel=30, MaxLevel=39, QuestName="BuggyQuest1", QuestNumber=1, MobName="Pirate", KillCount=8, MinReward=2500, Island="Pirate Village", NpcName="Pirate Adventurer", QuestNpc=Vector3.new(-1141.075,18.0,3831.550), MobPosition=Vector3.new(-1201.084,40.629,3857.598)},
    {MinLevel=40, MaxLevel=59, QuestName="BuggyQuest1", QuestNumber=2, MobName="Brute", KillCount=8, MinReward=3000, Island="Pirate Village", NpcName="Pirate Adventurer", QuestNpc=Vector3.new(-1141.075,18.0,3831.550), MobPosition=Vector3.new(-1146.497,96.094,4312.138)},
    {MinLevel=60, MaxLevel=74, QuestName="DesertQuest", QuestNumber=1, MobName="Desert Bandit", KillCount=8, MinReward=3500, Island="Desert", NpcName="Desert Adventurer", QuestNpc=Vector3.new(894.489,18.0,4392.434), MobPosition=Vector3.new(924.800,20.0,4481.586)},
    {MinLevel=75, MaxLevel=89, QuestName="DesertQuest", QuestNumber=2, MobName="Desert Officer", KillCount=6, MinReward=4000, Island="Desert", NpcName="Desert Adventurer", QuestNpc=Vector3.new(894.489,18.0,4392.434), MobPosition=Vector3.new(1547.151,20.0,4381.800)},
    {MinLevel=90, MaxLevel=99, QuestName="SnowQuest", QuestNumber=1, MobName="Snow Bandit", KillCount=7, MinReward=4500, Island="Frozen Village", NpcName="Villager", QuestNpc=Vector3.new(1389.745,88.152,-1298.908), MobPosition=Vector3.new(1354.348,87.273,-1393.947)},
    {MinLevel=100, MaxLevel=119, QuestName="SnowQuest", QuestNumber=2, MobName="Snowman", KillCount=8, MinReward=5000, Island="Frozen Village", NpcName="Villager", QuestNpc=Vector3.new(1389.745,88.152,-1298.908), MobPosition=Vector3.new(1201.641,144.580,-1550.067)},
    {MinLevel=120, MaxLevel=149, QuestName="MarineQuest2", QuestNumber=1, MobName="Chief Petty Officer", KillCount=8, MinReward=5500, Island="Marine Fortress", NpcName="Marine", QuestNpc=Vector3.new(-5039.586,28.0,4324.680), MobPosition=Vector3.new(-4881.231,26.0,4273.752)},
    {MinLevel=150, MaxLevel=174, QuestName="SkyQuest", QuestNumber=1, MobName="Sky Bandit", KillCount=7, MinReward=6000, Island="Skylands", NpcName="Sky Adventurer", QuestNpc=Vector3.new(-4839.530,716.369,-2619.442), MobPosition=Vector3.new(-4955.640,365.460,-2908.180)},
    {MinLevel=175, MaxLevel=189, QuestName="SkyQuest", QuestNumber=2, MobName="Dark Master", KillCount=8, MinReward=6500, Island="Skylands", NpcName="Sky Adventurer", QuestNpc=Vector3.new(-4839.530,716.369,-2619.442), MobPosition=Vector3.new(-5148.160,439.040,-2332.960)},
    {MinLevel=190, MaxLevel=209, QuestName="PrisonerQuest", QuestNumber=1, MobName="Prisoner", KillCount=8, MinReward=6500, Island="Prison", NpcName="Jail Keeper", QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5098.974,20.0,474.237)},
    {MinLevel=210, MaxLevel=249, QuestName="PrisonerQuest", QuestNumber=2, MobName="Dangerous Prisoner", KillCount=8, MinReward=7000, Island="Prison", NpcName="Jail Keeper", QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5654.563,20.0,866.299)},
    {MinLevel=250, MaxLevel=274, QuestName="ColosseumQuest", QuestNumber=1, MobName="Toga Warrior", KillCount=7, MinReward=6500, Island="Colosseum", NpcName="Colosseum Quest Giver", QuestNpc=Vector3.new(-1580.047,18.0,-2986.475), MobPosition=Vector3.new(-1820.215,51.684,-2740.665)},
    {MinLevel=275, MaxLevel=299, QuestName="ColosseumQuest", QuestNumber=2, MobName="Gladiator", KillCount=8, MinReward=7000, Island="Colosseum", NpcName="Colosseum Quest Giver", QuestNpc=Vector3.new(-1580.047,18.0,-2986.475), MobPosition=Vector3.new(-1292.838,56.381,-3339.031)},
    {MinLevel=300, MaxLevel=324, QuestName="MagmaQuest", QuestNumber=1, MobName="Military Soldier", KillCount=7, MinReward=7500, Island="Magma Village", NpcName="The Mayor", QuestNpc=Vector3.new(-5313.370,18.0,8515.294), MobPosition=Vector3.new(-5411.165,20.0,8454.293)},
    {MinLevel=325, MaxLevel=374, QuestName="MagmaQuest", QuestNumber=2, MobName="Military Spy", KillCount=8, MinReward=8000, Island="Magma Village", NpcName="The Mayor", QuestNpc=Vector3.new(-5313.370,18.0,8515.294), MobPosition=Vector3.new(-5802.868,86.262,8828.859)},
    {MinLevel=375, MaxLevel=399, QuestName="FishmanQuest", QuestNumber=1, MobName="Fishman Warrior", KillCount=8, MinReward=7500, Island="Underwater City", NpcName="King Neptune", QuestNpc=Vector3.new(61122.652,18.497,1569.400), MobPosition=Vector3.new(60878.301,18.483,1543.757), Entrance=Vector3.new(61163.852,11.680,1819.785)},
    {MinLevel=400, MaxLevel=449, QuestName="FishmanQuest", QuestNumber=2, MobName="Fishman Commando", KillCount=7, MinReward=8000, Island="Underwater City", NpcName="King Neptune", QuestNpc=Vector3.new(61122.652,18.497,1569.400), MobPosition=Vector3.new(61922.633,18.483,1493.934), Entrance=Vector3.new(61163.852,11.680,1819.785)},
    {MinLevel=450, MaxLevel=474, QuestName="SkyExp1Quest", QuestNumber=1, MobName="God's Guard", KillCount=7, MinReward=8000, Island="Upper Skylands (Tầng 1)", NpcName="Mole", QuestNpc=Vector3.new(-4721.889,843.875,-1949.966), MobPosition=Vector3.new(-4710.043,845.277,-1927.308), Entrance=Vector3.new(-4607.823,872.542,-1667.557)},
    {MinLevel=475, MaxLevel=524, QuestName="SkyExp1Quest", QuestNumber=2, MobName="Shanda", KillCount=9, MinReward=8500, Island="Upper Skylands (Đảo Trời 2)", NpcName="Mole", QuestNpc=Vector3.new(-7859.098,5544.190,-381.476), MobPosition=Vector3.new(-7678.490,5566.404,-497.216), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=525, MaxLevel=549, QuestName="SkyExp2Quest", QuestNumber=1, MobName="Royal Squad", KillCount=8, MinReward=8500, Island="Upper Skylands (Đền Royal)", NpcName="Sky Quest Giver 2", QuestNpc=Vector3.new(-7906.816,5634.663,-1411.992), MobPosition=Vector3.new(-7685.000,5638.000,-1410.000), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=550, MaxLevel=624, QuestName="SkyExp2Quest", QuestNumber=2, MobName="Royal Soldier", KillCount=8, MinReward=9000, Island="Upper Skylands (Đền Royal)", NpcName="Sky Quest Giver 2", QuestNpc=Vector3.new(-7906.816,5634.663,-1411.992), MobPosition=Vector3.new(-7836.753,5645.664,-1790.623), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=625, MaxLevel=649, QuestName="FountainQuest", QuestNumber=1, MobName="Galley Pirate", KillCount=8, MinReward=9000, Island="Fountain City", NpcName="Freezeburg Quest Giver", QuestNpc=Vector3.new(5259.820,37.350,4050.029), MobPosition=Vector3.new(5551.022,78.901,3930.413)},
    {MinLevel=650, MaxLevel=math.huge, QuestName="FountainQuest", QuestNumber=2, MobName="Galley Captain", KillCount=9, MinReward=9500, Island="Fountain City", NpcName="Freezeburg Quest Giver", QuestNpc=Vector3.new(5259.820,37.350,4050.029), MobPosition=Vector3.new(5441.952,42.502,4950.094)},
}

local QuestsSea2 = {
    {MinLevel=700, MaxLevel=724, QuestName="Area1Quest", QuestNumber=1, MobName="Raider", QuestNpc=Vector3.new(-429.544,71.770,1836.182), MobPosition=Vector3.new(-728.327,52.779,2345.771)},
    {MinLevel=725, MaxLevel=774, QuestName="Area1Quest", QuestNumber=2, MobName="Mercenary", QuestNpc=Vector3.new(-429.544,71.770,1836.182), MobPosition=Vector3.new(-1004.324,80.159,1424.619)},
    {MinLevel=775, MaxLevel=799, QuestName="Area2Quest", QuestNumber=1, MobName="Swan Pirate", QuestNpc=Vector3.new(638.438,71.770,918.283), MobPosition=Vector3.new(1065.367,137.640,1324.380)},
    {MinLevel=800, MaxLevel=874, QuestName="Area2Quest", QuestNumber=2, MobName="Factory Staff", QuestNpc=Vector3.new(638.438,71.770,918.283), MobPosition=Vector3.new(296.793,72.995,-57.149)},
    {MinLevel=875, MaxLevel=899, QuestName="MarineQuest3", QuestNumber=1, MobName="Marine Lieutenant", QuestNpc=Vector3.new(-2440.796,71.714,-3216.068), MobPosition=Vector3.new(-2821.372,75.897,-3070.089)},
    {MinLevel=900, MaxLevel=949, QuestName="MarineQuest3", QuestNumber=2, MobName="Marine Captain", QuestNpc=Vector3.new(-2440.796,71.714,-3216.068), MobPosition=Vector3.new(-1861.235,80.172,-3254.669)},
    {MinLevel=950, MaxLevel=974, QuestName="ZombieQuest", QuestNumber=1, MobName="Zombie", QuestNpc=Vector3.new(-5497.062,47.592,-795.237), MobPosition=Vector3.new(-5657.777,78.970,-928.687)},
    {MinLevel=975, MaxLevel=999, QuestName="ZombieQuest", QuestNumber=2, MobName="Vampire", QuestNpc=Vector3.new(-5497.062,47.592,-795.237), MobPosition=Vector3.new(-6037.668,32.185,-1340.660)},
    {MinLevel=1000, MaxLevel=1049, QuestName="SnowMountainQuest", QuestNumber=1, MobName="Snow Trooper", QuestNpc=Vector3.new(609.859,400.120,-5372.259), MobPosition=Vector3.new(549.147,427.387,-5563.699)},
    {MinLevel=1050, MaxLevel=1099, QuestName="SnowMountainQuest", QuestNumber=2, MobName="Winter Warrior", QuestNpc=Vector3.new(609.859,400.120,-5372.259), MobPosition=Vector3.new(1142.745,475.665,-5199.417)},
    {MinLevel=1100, MaxLevel=1124, QuestName="IceSideQuest", QuestNumber=1, MobName="Lab Subordinate", QuestNpc=Vector3.new(-6064.069,15.242,-4902.979), MobPosition=Vector3.new(-5707.472,56.656,-4517.424)},
    {MinLevel=1125, MaxLevel=1174, QuestName="IceSideQuest", QuestNumber=2, MobName="Horned Warrior", QuestNpc=Vector3.new(-6064.069,15.242,-4902.979), MobPosition=Vector3.new(-6298.242,83.999,-5575.932)},
    {MinLevel=1175, MaxLevel=1199, QuestName="FireSideQuest", QuestNumber=1, MobName="Magma Ninja", QuestNpc=Vector3.new(-5428.032,15.062,-5299.435), MobPosition=Vector3.new(-5466.911,75.151,-5856.288)},
    {MinLevel=1200, MaxLevel=1249, QuestName="FireSideQuest", QuestNumber=2, MobName="Lava Pirate", QuestNpc=Vector3.new(-5428.032,15.062,-5299.435), MobPosition=Vector3.new(-5251.189,51.284,-4774.408)},
    {MinLevel=1250, MaxLevel=1274, QuestName="ShipQuest1", QuestNumber=1, MobName="Ship Deckhand", QuestNpc=Vector3.new(1037.801,125.092,32911.602), MobPosition=Vector3.new(1212.011,150.792,33059.246), Entrance=Vector3.new(923.213,126.976,32852.832)},
    {MinLevel=1275, MaxLevel=1299, QuestName="ShipQuest1", QuestNumber=2, MobName="Ship Engineer", QuestNpc=Vector3.new(1037.801,125.092,32911.602), MobPosition=Vector3.new(919.479,43.544,32779.969), Entrance=Vector3.new(923.213,126.976,32852.832)},
    {MinLevel=1300, MaxLevel=1324, QuestName="ShipQuest2", QuestNumber=1, MobName="Ship Steward", QuestNpc=Vector3.new(968.810,125.092,33244.125), MobPosition=Vector3.new(919.439,129.556,33436.035), Entrance=Vector3.new(923.213,126.976,32852.832)},
    {MinLevel=1325, MaxLevel=1349, QuestName="ShipQuest2", QuestNumber=2, MobName="Ship Officer", QuestNpc=Vector3.new(968.810,125.092,33244.125), MobPosition=Vector3.new(1036.018,181.439,33315.727), Entrance=Vector3.new(923.213,126.976,32852.832)},
    {MinLevel=1350, MaxLevel=1374, QuestName="FrostQuest", QuestNumber=1, MobName="Arctic Warrior", QuestNpc=Vector3.new(5667.658,26.800,-6486.090), MobPosition=Vector3.new(5966.246,62.970,-6179.383)},
    {MinLevel=1375, MaxLevel=1424, QuestName="FrostQuest", QuestNumber=2, MobName="Snow Lurker", QuestNpc=Vector3.new(5667.658,26.800,-6486.090), MobPosition=Vector3.new(5407.074,69.194,-6880.880)},
    {MinLevel=1425, MaxLevel=1449, QuestName="ForgottenQuest", QuestNumber=1, MobName="Sea Soldier", QuestNpc=Vector3.new(-3054.445,235.544,-10142.819), MobPosition=Vector3.new(-3185.510,58.789,-9663.635)},
    {MinLevel=1450, MaxLevel=math.huge, QuestName="ForgottenQuest", QuestNumber=2, MobName="Water Fighter", QuestNpc=Vector3.new(-3054.445,235.544,-10142.819), MobPosition=Vector3.new(-3262.930,298.690,-10551.584)},
}

local QuestsSea3 = {
    {MinLevel=1500, MaxLevel=1524, QuestName="PiratePortQuest", QuestNumber=1, MobName="Pirate Millionaire", QuestNpc=Vector3.new(-290.075,42.903,5581.590), MobPosition=Vector3.new(81.165,43.756,5724.702)},
    {MinLevel=1525, MaxLevel=1574, QuestName="PiratePortQuest", QuestNumber=2, MobName="Pistol Billionaire", QuestNpc=Vector3.new(-290.075,42.903,5581.590), MobPosition=Vector3.new(81.165,43.756,5724.702)},
    {MinLevel=1575, MaxLevel=1599, QuestName="DragonCrewQuest", QuestNumber=1, MobName="Dragon Crew Warrior", Island="Hydra Island", NpcName="Dragon Crew Quest Giver", QuestNpc=Vector3.new(6750.493,127.449,-711.031), MobPosition=Vector3.new(6709.764,52.344,-1139.030), AltQuestNames={"AmazonQuest"}},
    {MinLevel=1600, MaxLevel=1624, QuestName="DragonCrewQuest", QuestNumber=2, MobName="Dragon Crew Archer", Island="Hydra Island", NpcName="Dragon Crew Quest Giver", QuestNpc=Vector3.new(6750.493,127.449,-711.031), MobPosition=Vector3.new(6668.762,481.377,329.122), AltQuestNames={"AmazonQuest"}},
    {MinLevel=1625, MaxLevel=1649, QuestName="VenomCrewQuest", QuestNumber=1, MobName="Hydra Enforcer", Island="Hydra Island", NpcName="Hydra Town Quest Giver", QuestNpc=Vector3.new(5206.402,1004.105,748.350), MobPosition=Vector3.new(4547.115,1003.102,334.195), AltQuestNames={"AmazonQuest2"}},
    {MinLevel=1650, MaxLevel=1699, QuestName="VenomCrewQuest", QuestNumber=2, MobName="Venomous Assailant", Island="Hydra Island", NpcName="Hydra Town Quest Giver", QuestNpc=Vector3.new(5206.402,1004.105,748.350), MobPosition=Vector3.new(4674.927,1134.827,996.309), AltQuestNames={"AmazonQuest2"}},
    {MinLevel=1700, MaxLevel=1724, QuestName="MarineTreeIsland", QuestNumber=1, MobName="Marine Commodore", QuestNpc=Vector3.new(2180.541,27.816,-6741.550), MobPosition=Vector3.new(2490.084,190.423,-7160.050)},
    {MinLevel=1725, MaxLevel=1774, QuestName="MarineTreeIsland", QuestNumber=2, MobName="Marine Rear Admiral", QuestNpc=Vector3.new(2180.541,27.816,-6741.550), MobPosition=Vector3.new(3951.393,227.110,-6912.053)},
    {MinLevel=1775, MaxLevel=1799, QuestName="DeepForestIsland3", QuestNumber=1, MobName="Fishman Raider", QuestNpc=Vector3.new(-10581.656,330.873,-8761.187), MobPosition=Vector3.new(-10407.526,331.763,-8368.604)},
    {MinLevel=1800, MaxLevel=1824, QuestName="DeepForestIsland3", QuestNumber=2, MobName="Fishman Captain", QuestNpc=Vector3.new(-10581.656,330.873,-8761.187), MobPosition=Vector3.new(-10994.701,352.381,-9002.110)},
    {MinLevel=1825, MaxLevel=1849, QuestName="DeepForestIsland", QuestNumber=1, MobName="Forest Pirate", QuestNpc=Vector3.new(-13234.040,331.488,-7625.401), MobPosition=Vector3.new(-13225.021,428.194,-7753.467)},
    {MinLevel=1850, MaxLevel=1899, QuestName="DeepForestIsland", QuestNumber=2, MobName="Mythological Pirate", QuestNpc=Vector3.new(-13234.040,331.488,-7625.401), MobPosition=Vector3.new(-13869.173,564.813,-7086.048)},
    {MinLevel=1900, MaxLevel=1924, QuestName="DeepForestIsland2", QuestNumber=1, MobName="Jungle Pirate", QuestNpc=Vector3.new(-12680.382,389.971,-9902.020), MobPosition=Vector3.new(-12262.889,430.273,-10393.493)},
    {MinLevel=1925, MaxLevel=1974, QuestName="DeepForestIsland2", QuestNumber=2, MobName="Musketeer Pirate", QuestNpc=Vector3.new(-12680.382,389.971,-9902.020), MobPosition=Vector3.new(-13283.894,524.385,-9975.609)},
    {MinLevel=1975, MaxLevel=1999, QuestName="HauntedQuest1", QuestNumber=1, MobName="Reborn Skeleton", QuestNpc=Vector3.new(-9479.217,141.215,5566.093), MobPosition=Vector3.new(-8761.315,164.858,6161.160)},
    {MinLevel=2000, MaxLevel=2024, QuestName="HauntedQuest1", QuestNumber=2, MobName="Living Zombie", QuestNpc=Vector3.new(-9479.217,141.215,5566.093), MobPosition=Vector3.new(-10144.132,138.627,6243.350)},
    {MinLevel=2025, MaxLevel=2049, QuestName="HauntedQuest2", QuestNumber=1, MobName="Demonic Soul", QuestNpc=Vector3.new(-9515.750,174.852,6079.406), MobPosition=Vector3.new(-9506.401,176.094,6172.262)},
    {MinLevel=2050, MaxLevel=2074, QuestName="HauntedQuest2", QuestNumber=2, MobName="Posessed Mummy", QuestNpc=Vector3.new(-9515.750,174.852,6079.406), MobPosition=Vector3.new(-9582.151,142.0,6188.422)},
    {MinLevel=2075, MaxLevel=2099, QuestName="NutsIslandQuest", QuestNumber=1, MobName="Peanut Scout", QuestNpc=Vector3.new(-2104.172,38.130,-10194.418), MobPosition=Vector3.new(-2150.406,120.125,-10353.003)},
    {MinLevel=2100, MaxLevel=2124, QuestName="NutsIslandQuest", QuestNumber=2, MobName="Peanut President", QuestNpc=Vector3.new(-2104.172,38.130,-10194.418), MobPosition=Vector3.new(-2150.406,120.125,-10353.003)},
    {MinLevel=2125, MaxLevel=2149, QuestName="IceCreamIslandQuest", QuestNumber=1, MobName="Ice Cream Chef", QuestNpc=Vector3.new(-820.648,65.820,-10965.796), MobPosition=Vector3.new(-857.365,117.309,-11037.851)},
    {MinLevel=2150, MaxLevel=2199, QuestName="IceCreamIslandQuest", QuestNumber=2, MobName="Ice Cream Commander", QuestNpc=Vector3.new(-820.648,65.820,-10965.796), MobPosition=Vector3.new(-857.365,117.309,-11037.851)},
    {MinLevel=2200, MaxLevel=2224, QuestName="CakeQuest1", QuestNumber=1, MobName="Cookie Crafter", QuestNpc=Vector3.new(-2021.320,37.798,-12028.730), MobPosition=Vector3.new(-2322.064,37.798,-12150.913)},
    {MinLevel=2225, MaxLevel=2249, QuestName="CakeQuest1", QuestNumber=2, MobName="Cake Guard", QuestNpc=Vector3.new(-2021.320,37.798,-12028.730), MobPosition=Vector3.new(-1418.110,37.798,-12255.732)},
    {MinLevel=2250, MaxLevel=2274, QuestName="CakeQuest2", QuestNumber=1, MobName="Baking Staff", QuestNpc=Vector3.new(-1927.916,37.798,-12842.539), MobPosition=Vector3.new(-1837.280,77.606,-12896.552)},
    {MinLevel=2275, MaxLevel=2299, QuestName="CakeQuest2", QuestNumber=2, MobName="Head Baker", QuestNpc=Vector3.new(-1927.916,37.798,-12842.539), MobPosition=Vector3.new(-2203.302,70.915,-12903.390)},
    {MinLevel=2300, MaxLevel=2324, QuestName="ChocQuest1", QuestNumber=1, MobName="Cocoa Warrior", QuestNpc=Vector3.new(233.228,29.876,-12201.233), MobPosition=Vector3.new(137.829,82.420,-12396.800)},
    {MinLevel=2325, MaxLevel=2349, QuestName="ChocQuest1", QuestNumber=2, MobName="Chocolate Bar Battler", QuestNpc=Vector3.new(233.228,29.876,-12201.233), MobPosition=Vector3.new(721.716,82.420,-12596.176)},
    {MinLevel=2350, MaxLevel=2374, QuestName="ChocQuest2", QuestNumber=1, MobName="Sweet Thief", QuestNpc=Vector3.new(150.507,30.694,-12774.503), MobPosition=Vector3.new(128.246,82.420,-12860.881)},
    {MinLevel=2375, MaxLevel=2399, QuestName="ChocQuest2", QuestNumber=2, MobName="Candy Rebel", QuestNpc=Vector3.new(150.507,30.694,-12774.503), MobPosition=Vector3.new(128.246,82.420,-12860.881)},
    {MinLevel=2400, MaxLevel=2424, QuestName="CandyQuest1", QuestNumber=1, MobName="Candy Pirate", QuestNpc=Vector3.new(-1150.040,20.379,-14446.335), MobPosition=Vector3.new(-1310.500,26.017,-14562.404), AltQuestNames={"CandyQuest"}},
    {MinLevel=2425, MaxLevel=2449, QuestName="CandyQuest1", QuestNumber=2, MobName="Snow Demon", QuestNpc=Vector3.new(-1150.040,20.379,-14446.335), MobPosition=Vector3.new(-887.181,82.420,-14525.981), AltQuestNames={"CandyQuest"}},
    {MinLevel=2450, MaxLevel=2474, QuestName="TikiQuest1", QuestNumber=1, MobName="Isle Outlaw", QuestNpc=Vector3.new(-16547.746,61.135,-173.414), MobPosition=Vector3.new(-16448.922,116.139,-277.707)},
    {MinLevel=2475, MaxLevel=2499, QuestName="TikiQuest1", QuestNumber=2, MobName="Island Boy", QuestNpc=Vector3.new(-16547.746,61.135,-173.414), MobPosition=Vector3.new(-16901.262,84.068,-192.889)},
    {MinLevel=2500, MaxLevel=2524, QuestName="TikiQuest2", QuestNumber=1, MobName="Sun-kissed Warrior", QuestNpc=Vector3.new(-16539.078,55.686,1051.574), MobPosition=Vector3.new(-16321.292,92.102,1111.195)},
    {MinLevel=2525, MaxLevel=2549, QuestName="TikiQuest2", QuestNumber=2, MobName="Isle Champion", QuestNpc=Vector3.new(-16539.078,55.686,1051.574), MobPosition=Vector3.new(-16641.688,125.975,1065.094)},
    {MinLevel=2550, MaxLevel=2574, QuestName="TikiQuest3", QuestNumber=1, MobName="Serpent Hunter", QuestNpc=Vector3.new(-16667.146,105.340,1573.600), MobPosition=Vector3.new(-16551.104,116.325,1538.730)},
    {MinLevel=2575, MaxLevel=2599, QuestName="TikiQuest3", QuestNumber=2, MobName="Skull Slayer", QuestNpc=Vector3.new(-16667.146,105.340,1573.600), MobPosition=Vector3.new(-16808.527,120.855,1479.563)},
    {MinLevel=2600, MaxLevel=2624, QuestName="SubmergedQuest1", QuestNumber=1, MobName="Reef Bandit", QuestNpc=Vector3.new(10778.875,-2087.724,9265.184), MobPosition=Vector3.new(11019.132,-2146.068,9342.392), Travel="Submerged"},
    {MinLevel=2625, MaxLevel=2649, QuestName="SubmergedQuest1", QuestNumber=2, MobName="Coral Pirate", QuestNpc=Vector3.new(10778.875,-2087.724,9265.184), MobPosition=Vector3.new(10808.601,-2030.361,9364.233), Travel="Submerged"},
    {MinLevel=2650, MaxLevel=2674, QuestName="SubmergedQuest2", QuestNumber=1, MobName="Sea Chanter", QuestNpc=Vector3.new(10880.686,-2086.200,10032.624), MobPosition=Vector3.new(10671.272,-2057.592,10047.259), Travel="Submerged"},
    {MinLevel=2675, MaxLevel=2699, QuestName="SubmergedQuest2", QuestNumber=2, MobName="Ocean Prophet", QuestNpc=Vector3.new(10880.686,-2086.200,10032.624), MobPosition=Vector3.new(11008.520,-2007.728,10223.079), Travel="Submerged"},
    {MinLevel=2700, MaxLevel=2724, QuestName="SubmergedQuest3", QuestNumber=1, MobName="High Disciple", QuestNpc=Vector3.new(9640.088,-1992.445,9613.652), MobPosition=Vector3.new(9750.416,-1966.939,9753.360), Travel="Submerged"},
    {MinLevel=2725, MaxLevel=math.huge, QuestName="SubmergedQuest3", QuestNumber=2, MobName="Grand Devotee", QuestNpc=Vector3.new(9640.088,-1992.445,9613.652), MobPosition=Vector3.new(9611.705,-1993.471,9882.688), Travel="Submerged"},
}

-- ==================== BOSS QUEST DATA (3 SEA — ĐÃ HIỆU CHỈNH TỌA ĐỘ CHUẨN) ====================
local BossQuestsSea1 = {
    {MinLevel=25, MaxLevel=29, QuestName="JungleQuest", QuestNumber=3, MobName="The Gorilla King", KillCount=1, IsBoss=true, MinReward=6000, QuestNpc=Vector3.new(-1598.089,37.0,153.378), MobPosition=Vector3.new(-1243.000,22.0,-493.000)},
    {MinLevel=55, MaxLevel=59, QuestName="BuggyQuest1", QuestNumber=3, MobName="Bobby", KillCount=1, IsBoss=true, MinReward=8000, QuestNpc=Vector3.new(-1141.075,18.0,3831.550), MobPosition=Vector3.new(-1145.000,22.0,4300.000)},
    {MinLevel=110, MaxLevel=119, QuestName="SnowQuest", QuestNumber=3, MobName="Yeti", KillCount=1, IsBoss=true, MinReward=10000, QuestNpc=Vector3.new(1389.745,88.152,-1298.908), MobPosition=Vector3.new(1340.000,106.0,-1385.000)},
    {MinLevel=130, MaxLevel=149, QuestName="MarineQuest2", QuestNumber=2, MobName="Vice Admiral", KillCount=1, IsBoss=true, MinReward=12000, QuestNpc=Vector3.new(-5039.586,28.0,4324.680), MobPosition=Vector3.new(-5036.000,30.0,4317.000)},
    {MinLevel=175, MaxLevel=199, QuestName="PrisonerQuest", QuestNumber=3, MobName="Warden", KillCount=1, IsBoss=true, MinReward=12000, QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5230.000,22.0,740.000)},
    {MinLevel=200, MaxLevel=224, QuestName="ImpelQuest", QuestNumber=1, MobName="Chief Warden", KillCount=1, IsBoss=true, MinReward=13000, QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5230.000,22.0,740.000)},
    {MinLevel=225, MaxLevel=249, QuestName="ImpelQuest", QuestNumber=2, MobName="Swan", KillCount=1, IsBoss=true, MinReward=14000, QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5230.000,22.0,740.000)},
    {MinLevel=350, MaxLevel=374, QuestName="MagmaQuest", QuestNumber=3, MobName="Magma Admiral", KillCount=1, IsBoss=true, MinReward=15000, QuestNpc=Vector3.new(-5313.370,18.0,8515.294), MobPosition=Vector3.new(-5530.000,25.0,8468.000)},
    {MinLevel=425, MaxLevel=449, QuestName="FishmanQuest", QuestNumber=3, MobName="Fishman Lord", KillCount=1, IsBoss=true, MinReward=15000, QuestNpc=Vector3.new(61122.652,18.497,1569.400), MobPosition=Vector3.new(61350.000,31.0,1113.000), Entrance=Vector3.new(61163.852,11.680,1819.785)},
    {MinLevel=500, MaxLevel=524, QuestName="SkyExp1Quest", QuestNumber=3, MobName="Wysper", KillCount=1, IsBoss=true, MinReward=15000, QuestNpc=Vector3.new(-7859.098,5544.190,-381.476), MobPosition=Vector3.new(-7925.000,5550.0,-636.000), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=575, MaxLevel=624, QuestName="SkyExp2Quest", QuestNumber=3, MobName="Thunder God", KillCount=1, IsBoss=true, MinReward=18000, QuestNpc=Vector3.new(-7906.816,5634.663,-1411.992), MobPosition=Vector3.new(-7800.000,5620.0,-1600.000), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=675, MaxLevel=699, QuestName="FountainQuest", QuestNumber=3, MobName="Cyborg", KillCount=1, IsBoss=true, MinReward=20000, QuestNpc=Vector3.new(5259.820,37.350,4050.029), MobPosition=Vector3.new(6041.000,72.0,3875.000)},
}

local BossQuestsSea2 = {
    {MinLevel=750, MaxLevel=774, QuestName="Area1Quest", QuestNumber=3, MobName="Diamond", KillCount=1, IsBoss=true, MinReward=20000, QuestNpc=Vector3.new(-429.544,71.770,1836.182), MobPosition=Vector3.new(-1736.000,198.0,-236.000)},
    {MinLevel=850, MaxLevel=874, QuestName="Area2Quest", QuestNumber=3, MobName="Jeremy", KillCount=1, IsBoss=true, MinReward=20000, QuestNpc=Vector3.new(638.438,71.770,918.283), MobPosition=Vector3.new(2173.000,448.0,853.000)},
    {MinLevel=925, MaxLevel=949, QuestName="MarineQuest3", QuestNumber=3, MobName="Orbitus", KillCount=1, IsBoss=true, MinReward=22000, QuestNpc=Vector3.new(-2440.796,71.714,-3216.068), MobPosition=Vector3.new(-2085.000,75.0,-4208.000)},
    {MinLevel=1000, MaxLevel=1049, QuestName="SnowMountainQuest", QuestNumber=3, MobName="Don Swan", KillCount=1, IsBoss=true, MinReward=25000, RequiresFlamingo=true, QuestNpc=Vector3.new(609.859,400.120,-5372.259), MobPosition=Vector3.new(2288.000,20.0,863.000), MobEntrance=Vector3.new(2284.912,15.152,905.483)},
    {MinLevel=1150, MaxLevel=1174, QuestName="IceSideQuest", QuestNumber=3, MobName="Smoke Admiral", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-6064.069,18.0,-4902.979), MobPosition=Vector3.new(-5078.000,25.0,-5352.000)},
    {MinLevel=1400, MaxLevel=1424, QuestName="FrostQuest", QuestNumber=3, MobName="Awakened Ice Admiral", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(5667.658,28.0,-6486.090), MobPosition=Vector3.new(6400.000,340.0,-6890.000)},
    {MinLevel=1475, MaxLevel=1499, QuestName="ForgottenQuest", QuestNumber=3, MobName="Tide Keeper", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-3054.445,235.544,-10142.819), MobPosition=Vector3.new(-3570.000,123.0,-11556.000)},
}

local BossQuestsSea3 = {
    {MinLevel=1550, MaxLevel=1574, QuestName="PiratePortQuest", QuestNumber=3, MobName="Stone", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-290.075,42.903,5581.590), MobPosition=Vector3.new(-1085.000,40.000,6779.000)},
    {MinLevel=1675, MaxLevel=1699, QuestName="VenomCrewQuest", AltQuestNames={"AmazonQuest2"}, QuestNumber=3, MobName="Hydra Leader", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(5206.402,1004.105,748.350), MobPosition=Vector3.new(5821.898,1019.095,-73.719)},
    {MinLevel=1750, MaxLevel=1774, QuestName="MarineTreeIsland", QuestNumber=3, MobName="Kilo Admiral", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(2180.541,27.816,-6741.550), MobPosition=Vector3.new(2846.000,433.000,-7100.000)},
    {MinLevel=1875, MaxLevel=1899, QuestName="DeepForestIsland", QuestNumber=3, MobName="Captain Elephant", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-13234.040,331.488,-7625.401), MobPosition=Vector3.new(-13221.000,325.000,-8405.000)},
    {MinLevel=1950, MaxLevel=1974, QuestName="DeepForestIsland2", QuestNumber=3, MobName="Beautiful Pirate", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-12680.382,389.971,-9902.020), MobPosition=Vector3.new(5182.000,25.000,-20.000), MobEntrance=Vector3.new(5314.547,22.536,-125.942)},
    {MinLevel=2175, MaxLevel=2199, QuestName="IceCreamIslandQuest", QuestNumber=3, MobName="Cake Queen", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-820.648,65.820,-10965.796), MobPosition=Vector3.new(-821.000,66.000,-10965.000)},
}

local findBoss
local function getAvailableBossQuest(level, includeReplicated, skipMap, canEnterFn)
    local bossTable
    if WorldSea == 1 then bossTable = BossQuestsSea1
    elseif WorldSea == 2 then bossTable = BossQuestsSea2
    elseif WorldSea == 3 then bossTable = BossQuestsSea3
    else bossTable = BossQuestsSea1
    end

    local now = os.clock()
    for _, bossQuest in ipairs(bossTable) do
        if level >= bossQuest.MinLevel and level <= bossQuest.MaxLevel then
            local cooldownUntil = skipMap and skipMap[bossQuest.MobName]
            if (not cooldownUntil or now >= cooldownUntil)
                and (not canEnterFn or canEnterFn(bossQuest)) then
                local bossMob = findBoss(bossQuest.MobName, includeReplicated)
                if bossMob then
                    return bossQuest, bossMob
                end
            end
        end
    end
    return nil, nil
end
-- ==================== BOSS DATA (3 SEA — ĐÃ SỬA TỌA ĐỘ & TÊN MỚI NHẤT) ====================
local BossesSea1 = {
    {Name="The Gorilla King", Level=25,   Position=Vector3.new(-1243,22,-493)},
    {Name="Bobby",            Level=55,   Position=Vector3.new(-1145,22,4300)},
    {Name="Yeti",             Level=110,  Position=Vector3.new(1340,106,-1385)},
    {Name="Vice Admiral",     Level=130,  Position=Vector3.new(-5036,30,4317)},
    {Name="Warden",           Level=175,  Position=Vector3.new(5230,22,740)},
    {Name="Chief Warden",     Level=200,  Position=Vector3.new(5230,22,740)},
    {Name="Swan",             Level=225,  Position=Vector3.new(5230,22,740)},
    {Name="Magma Admiral",    Level=350,  Position=Vector3.new(-5530,25,8468)},
    {Name="Fishman Lord",     Level=425,  Position=Vector3.new(61350,31,1113)},
    {Name="Wysper",           Level=500,  Position=Vector3.new(-7925,5550,-636)},
    {Name="Thunder God",      Level=575,  Position=Vector3.new(-7800,5620,-1600)},
    {Name="Cyborg",           Level=675,  Position=Vector3.new(6041,72,3875)},
}
local BossesSea2 = {
    {Name="Diamond",          Level=750,  Position=Vector3.new(-1736,198,-236)},
    {Name="Jeremy",           Level=850,  Position=Vector3.new(2173,448,853)},
    {Name="Orbitus",          Level=925,  Position=Vector3.new(-2085,75,-4208)},
    {Name="Don Swan",         Level=1000, Position=Vector3.new(2288,20,863)},
    {Name="Smoke Admiral",    Level=1150, Position=Vector3.new(-5078,25,-5352)},
    {Name="Tide Keeper",      Level=1475, Position=Vector3.new(-3570,123,-11556)},
    {Name="Darkbeard",        Level=1000, Position=Vector3.new(3876,28,-3820)},
    {Name="Order",            Level=1250, Position=Vector3.new(-6221,20,-5045)},
    {Name="Cursed Captain",   Level=1325, Position=Vector3.new(917,181,33422)},
    {Name="Awakened Ice Admiral", Level=1400, Position=Vector3.new(6400,340,-6890)},
}
local BossesSea3 = {
    {Name="Stone",            Level=1550, Position=Vector3.new(-1085,40,6779)},
    {Name="Hydra Leader",     Level=1675, Position=Vector3.new(5822,1019,-74)},
    {Name="Kilo Admiral",     Level=1750, Position=Vector3.new(2846,433,-7100)},
    {Name="Captain Elephant", Level=1875, Position=Vector3.new(-13221,325,-8405)},
    {Name="Beautiful Pirate", Level=1950, Position=Vector3.new(5182,25,-20)},
    {Name="Longma",           Level=2000, Position=Vector3.new(-10248,354,-9306)},
    {Name="Soul Reaper",      Level=2100, Position=Vector3.new(-9516,316,6691)},
    {Name="Cake Queen",       Level=2175, Position=Vector3.new(-821,66,-10965)},
    {Name="Cake Prince",      Level=2300, Position=Vector3.new(-2021,45,-12028)},
    {Name="Dough King",       Level=2300, Position=Vector3.new(-2021,45,-12028)},
    {Name="rip_indra True Form", Level=5000, Position=Vector3.new(-5359,424,-2735)},
}

-- ==================== RAID CHIPS ====================
local RaidChips = {
    "Flame", "Ice", "Sand", "Dark", "Light", "Magma",
    "Quake", "Buddha", "Spider", "Rumble", "Phoenix", "Dough"
}

-- ==================== NPC QUAN TRỌNG (ĐẦY ĐỦ 3 SEA — CẬP NHẬT UPDATE 30) ====================
local ImportantNPCs = {}
if WorldSea == 1 then
    ImportantNPCs = {
        {Name="Blox Fruit Gacha (Shady Zioles — Middle Town)", Island="Middle Town", Position=Vector3.new(-655, 30, 1550), SearchNames={"Shady Zioles", "Blox Fruit Gacha", "Zioles"}},
        {Name="Secrets Master (Middle Town — U30)",            Island="Middle Town", Position=Vector3.new(-655, 42, 1550), SearchNames={"Secrets Master", "Secret Master"}},
        {Name="Experienced Captain (Qua Biển 2 — Middle Town)",Island="Middle Town", Position=Vector3.new(-578, 12, 1655), SearchNames={"Experienced Captain"}},
        {Name="Blox Fruit Dealer (Middle Town)",               Island="Middle Town", Position=Vector3.new(-655, 24, 1550), SearchNames={"Blox Fruit Dealer"}},
        {Name="Aura Editor (Màu Haki — Middle Town)",          Island="Middle Town", Position=Vector3.new(-655, 24, 1550), SearchNames={"Aura Editor", "Barista Cousin"}},
        {Name="Military Detective (Quest Sea 2 — Prison)",     Island="Prison",      Position=Vector3.new(4849, 20, 720),  SearchNames={"Military Detective"}},
        {Name="Remove Blox Fruit (Xóa Trái — Prison)",         Island="Prison",      Position=Vector3.new(4875, 20, 735),  SearchNames={"Remove Blox Fruit", "Blox Fruit Remover"}},
        {Name="Ability Teacher (Haki/Geppo/Soru — Frozen)",    Island="Frozen Village", Position=Vector3.new(1347, 40, -1325), SearchNames={"Ability Teacher"}},
        {Name="Instinct Teacher (Haki Quan Sát — Upper Sky)",  Island="Upper Skylands (Đảo Trời 2)", Position=Vector3.new(-7894, 5552, -380), SearchNames={"Instinct Teacher", "Observation"}, Portal=Vector3.new(-7894.618, 5547.142, -380.291)},
        {Name="Mad Scientist (Skylands — Secret U30)",         Island="Skylands",    Position=Vector3.new(-4839, 720, -2620), SearchNames={"Mad Scientist"}},
        {Name="Hasan (Secret Dealer — Desert)",                Island="Desert",      Position=Vector3.new(944, 24, 4373), SearchNames={"Hasan"}},
        {Name="Dark Step Teacher (Pirate Village)",            Island="Pirate Village", Position=Vector3.new(-1182, 24, 3851), SearchNames={"Dark Step Teacher", "Sanji", "Parlus"}},
        {Name="Water Kung Fu Teacher (Underwater City)",       Island="Underwater City", Position=Vector3.new(61163, 24, 1819), SearchNames={"Water Kung-fu Teacher", "Water Kung Fu Teacher", "Daigrock"}, Portal=Vector3.new(61163.852, 11.680, 1819.785)},
        {Name="Sword Dealer (Middle Town / Starter)",          Island="Middle Town", Position=Vector3.new(-655, 24, 1550), SearchNames={"Sword Dealer", "Sword Dealer of the West"}},
        {Name="Boat Dealer (Starter Island)",                  Island="Starter Island", Position=Vector3.new(1071, 20, 1518), SearchNames={"Boat Dealer"}},
        {Name="Luxury Boat Dealer (Jungle)",                   Island="Jungle",      Position=Vector3.new(-1542, 32, 144), SearchNames={"Luxury Boat Dealer"}},
    }
elseif WorldSea == 2 then
    ImportantNPCs = {
        {Name="Blox Fruit Gacha (Zioles — Café)",              Island="Café",        Position=Vector3.new(-379, 75, 254), SearchNames={"Blox Fruit Gacha", "Zioles", "Shady Zioles"}},
        {Name="Blox Fruit Dealer (Café)",                      Island="Café",        Position=Vector3.new(-438, 75, 286), SearchNames={"Blox Fruit Dealer"}},
        {Name="Alchemist (Nâng Tộc V2 — Green Zone)",          Island="Green Zone",  Position=Vector3.new(-2779, 75, -3570), SearchNames={"Alchemist"}},
        {Name="Arowe (Nâng Tộc V3 — Kingdom of Rose)",         Island="Kingdom of Rose", Position=Vector3.new(-1981, 125, -75), SearchNames={"Arowe"}},
        {Name="Bartilo (Nhiệm vụ Sea 3 — Café)",               Island="Café",        Position=Vector3.new(-460, 75, 300), SearchNames={"Bartilo"}},
        {Name="Trevor (Mở cửa Don Swan — Mansion)",            Island="Mansion",     Position=Vector3.new(-390, 332, 620), SearchNames={"Trevor"}},
        {Name="King Red Head (Qua Biển 3)",                    Island="Kingdom of Rose", Position=Vector3.new(-360, 75, 390), SearchNames={"King Red Head", "Mr. Captain"}},
        {Name="Mysterious Man (Law Raid / Raid Chip)",         Island="Hot and Cold", Position=Vector3.new(-5700, 28, -4900), SearchNames={"Mysterious Scientist", "Mysterious Man", "Arlthfae"}},
        {Name="Awakening Expert (Thức tỉnh — Hot & Cold)",     Island="Hot and Cold", Position=Vector3.new(-5700, 28, -4900), SearchNames={"Awakening Expert"}},
        {Name="Plokster (Đổi Chỉ Số — Kingdom of Rose)",       Island="Kingdom of Rose", Position=Vector3.new(-360, 75, 390), SearchNames={"Plokster"}},
        {Name="Nerd (Kiểm tra phụ kiện — Café)",               Island="Café",        Position=Vector3.new(-379, 75, 254), SearchNames={"Nerd"}},
        {Name="Sword Dealer (Kingdom of Rose)",                Island="Kingdom of Rose", Position=Vector3.new(-400, 75, 300), SearchNames={"Sword Dealer"}},
        {Name="Ability Teacher (Kingdom of Rose)",             Island="Kingdom of Rose", Position=Vector3.new(-380, 75, 310), SearchNames={"Ability Teacher"}},
        {Name="Mad Scientist (Electric V1 — Hot & Cold)",      Island="Hot and Cold", Position=Vector3.new(-5700, 28, -4900), SearchNames={"Mad Scientist"}},
    }
elseif WorldSea == 3 then
    ImportantNPCs = {
        {Name="Blox Fruit Gacha (Zioles — Mansion)",           Island="Floating Turtle", Position=Vector3.new(-12548, 338, -7486), SearchNames={"Blox Fruit Gacha", "Zioles", "Shady Zioles"}},
        {Name="Blox Fruit Dealer (Port Town / Mansion)",       Island="Port Town",   Position=Vector3.new(-290, 46, 5370), SearchNames={"Blox Fruit Dealer"}},
        {Name="Elite Hunter (Castle on the Sea)",              Island="Castle on the Sea", Position=Vector3.new(-5418, 316, -2822), SearchNames={"Elite Hunter"}},
        {Name="Remove Blox Fruit (Castle on the Sea)",         Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Remove Blox Fruit", "Blox Fruit Remover"}},
        {Name="Submarine Worker (Đi Submerged — Tiki)",        Island="Tiki Outpost", Position=Vector3.new(-16269, 30, 1373), SearchNames={"Submarine Worker"}},
        {Name="Death King (Đổi Xương — Haunted Castle)",       Island="Haunted Castle", Position=Vector3.new(-9516, 172, 6078), SearchNames={"Death King"}},
        {Name="Dragon Hunter (Dojo — Hydra Island)",           Island="Hydra Island", Position=Vector3.new(5749, 612, -276), SearchNames={"Dragon Hunter", "Dojo Trainer"}},
        {Name="Ancient One / Temple of Time (Great Tree)",     Island="Great Tree",  Position=Vector3.new(28286, 14896, 105), SearchNames={"Ancient One", "Mysterious Force"}},
        {Name="Plokster (Đổi Chỉ Số — Castle on the Sea)",     Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Plokster"}},
        {Name="Barista Cousin (Màu Haki)",                     Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Barista Cousin", "Aura Editor"}},
        {Name="Advanced Weapon Dealer (Port Town)",            Island="Port Town",   Position=Vector3.new(-310, 46, 5380), SearchNames={"Advanced Weapon Dealer"}},
        {Name="Mad Scientist (Electric V1 — Castle on the Sea)", Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Mad Scientist"}},
    }
end

------------------------------------------------------------
-- PHẦN 4: HÀM CỐT LÕI (CORE FUNCTIONS)
------------------------------------------------------------

-- ====== Noclip ======
local setNoclip
;(function()
local noclipConn = nil
local noclipOriginal = setmetatable({}, {__mode = "k"})
local function restoreCharacterCollision()
    for part, canCollide in pairs(noclipOriginal) do
        pcall(function()
            if part and part.Parent then part.CanCollide = canCollide end
        end)
        noclipOriginal[part] = nil
    end
end

local noclipCachedChar = nil
local noclipCachedParts = {}
local noclipLastScan = 0

local function refreshNoclipParts(char)
    table.clear(noclipCachedParts)
    noclipCachedChar = char
    noclipLastScan = os.clock()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            table.insert(noclipCachedParts, part)
        end
    end
end

function setNoclip(state)
    if state then
        if not noclipConn then
            noclipConn = RunService.Stepped:Connect(function()
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then
                    if noclipConn then
                        pcall(function() noclipConn:Disconnect() end)
                        noclipConn = nil
                    end
                    restoreCharacterCollision()
                    return
                end
                local char = Player.Character
                if not char then return end
                local now = os.clock()
                if char ~= noclipCachedChar or (now - noclipLastScan) >= 4.0 then
                    refreshNoclipParts(char)
                end
                for i = 1, #noclipCachedParts do
                    local part = noclipCachedParts[i]
                    if part and part.Parent then
                        if noclipOriginal[part] == nil then
                            noclipOriginal[part] = part.CanCollide
                        end
                        if part.CanCollide then
                            part.CanCollide = false
                        end
                    end
                end
            end)
        end
    else
        if noclipConn then
            noclipConn:Disconnect()
            noclipConn = nil
        end
        noclipCachedChar = nil
        table.clear(noclipCachedParts)
        restoreCharacterCollision()
    end
end
end)()

-- ====== Trạng thái farm: tách di chuyển và chiến đấu ======
local currentTween = nil
local movementSerial = 0
local activeFarmTarget = nil
local activeFruitTarget = nil
local farmState = "idle"
local lastAttackTime = 0
local lastAttackMethod = "Chưa đánh"
local lastCombatMaintenance = 0
local lastEquipCheck = 0
local lastPreparedTarget = nil
local restoreFrozenMobs = function() end
local userPointerActive = false
local sendingVirtualAttack = false
local manualPointerPauseUntil = 0
local equipWeapon
local damageWatchTarget = nil
local damageWatchHealth = nil
local damageWatchStartedAt = 0
local lastConfirmedDamageAt = 0
local lastNetAttackTime = 0
local manualMovementActive = false
local manualMovementPauseUntil = 0
local manualTravelSerial = 0
local skillSequenceBusy = false
local silentAnimator = nil
local silentAnimationConnection = nil
local suppressAttackAnimationUntil = 0

local ACTION_ANIMATION_PRIORITIES = {
    [Enum.AnimationPriority.Action] = true,
    [Enum.AnimationPriority.Action2] = true,
    [Enum.AnimationPriority.Action3] = true,
    [Enum.AnimationPriority.Action4] = true,
}

local function isFactoryCoreActive()
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        local core = enemies:FindFirstChild("Core")
        if core and core:FindFirstChild("Humanoid") and core.Humanoid.Health > 0 then
            return true
        end
    end
    local map = workspace:FindFirstChild("Map")
    local factory = map and map:FindFirstChild("Factory")
    if factory then
        local core = factory:FindFirstChild("Core", true)
        if core and core:FindFirstChild("Humanoid") and core.Humanoid.Health > 0 then
            return true
        end
    end
    for _, child in ipairs(workspace:GetChildren()) do
        if child.Name == "Core" and child:FindFirstChild("Humanoid") and child.Humanoid.Health > 0 then
            return true
        end
    end
    return false
end

local EventModule = {}
local RaceModule = {}

-- Chỉ một chế độ được quyền di chuyển nhân vật tại một thời điểm (có cache 80ms giảm 10x CPU quét đa vòng).
local function getActiveMovementMode(forceRefresh)
    if manualMovementActive or os.clock() < manualMovementPauseUntil then return "manual" end
    local now = os.clock()
    if not forceRefresh and RuntimeEnv._modeCacheAt and (now - RuntimeEnv._modeCacheAt) < 0.08 then
        return RuntimeEnv._modeCacheVal
    end

    local resolved = nil
    local inRaidNow = type(RuntimeEnv.HAOTOOL_IS_IN_RAID_FN) == "function" and RuntimeEnv.HAOTOOL_IS_IN_RAID_FN() or false
    -- Đang ở BÊN TRONG khu Đột kích -> ưu tiên hoàn thành Đột kích trước, KHÔNG để Auto Nhặt Trái / Sự kiện kéo văng khỏi Raid!
    if inRaidNow and _G.AutoFarmFragment then
        resolved = "fragment"
    elseif inRaidNow and _G.AutoRaidFarm then
        resolved = "raid"
    -- Trái đang tồn tại được nhặt trước, sau đó tự trả quyền di chuyển cho sự kiện / nâng tộc / farm.
    elseif _G.AutoCollectFruit and activeFruitTarget and activeFruitTarget.Parent then
        resolved = "fruit"
    elseif _G.AutoFactory and WorldSea == 2 and isFactoryCoreActive() then
        resolved = "factory"
    else
        local eventMode = EventModule.GetPriorityMode and EventModule.GetPriorityMode() or nil
        if eventMode then
            resolved = eventMode
        else
            local raceMode = RaceModule.GetPriorityMode and RaceModule.GetPriorityMode() or nil
            if raceMode then
                resolved = raceMode
            elseif _G.AutoSecret3000 and (WorldSea == 1 or _G.AutoSecret3000Patrol) and getPlayerLevel() < 3000 then
                resolved = "secret3000"
            elseif _G.AutoSea2Quest and WorldSea == 1 and getPlayerLevel() >= 700 then
                resolved = "sea2"
            elseif _G.AutoSea3Quest and WorldSea == 2 and getPlayerLevel() >= 1500 then
                resolved = "sea3"
            elseif _G.AutoSaberQuest and WorldSea == 1 and getPlayerLevel() >= 200 then
                resolved = "saber"
            elseif _G.AutoElectricV1Quest then
                resolved = "electric_v1"
            elseif _G.AutoFarmFragment then
                resolved = "fragment"
            elseif _G.AutoLawRaid and WorldSea == 2 then
                resolved = "law_raid"
            elseif _G.AutoRaid then
                resolved = "raid"
            elseif _G.AutoFarmObs then
                resolved = "obs"
            elseif _G.AutoFarmLevel then
                resolved = "level"
            elseif _G.AutoFarmBoss then
                resolved = "boss"
            elseif _G.AutoFarmMastery then
                resolved = "mastery"
            elseif _G.AutoFarmSeaBeast then
                resolved = "sea_beast"
            elseif _G.AutoFarmBone then
                resolved = "bone"
            elseif _G.AutoRaidFarm then
                resolved = "raid"
            elseif _G.AutoFarmChest then
                resolved = "chest"
            end
        end
    end

    RuntimeEnv._modeCacheVal = resolved
    RuntimeEnv._modeCacheAt = now
    return resolved
end

local function modeCanMove(mode)
    return getActiveMovementMode() == mode
end

local clearFarmTarget, stopFarmMovement, holdFarmTarget, holdWaitHover, toTarget, manualTeleportTo
local safeEvadingLowHP = false
;(function()
local function isPointerInput(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local userPointerActiveAt = 0
trackConnection(UserInputService.InputBegan:Connect(function(input)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if sendingVirtualAttack or not isPointerInput(input) then return end
    userPointerActive = true
    userPointerActiveAt = os.clock()
    -- Tự mở khóa nếu Android/Mobile không bắn InputEnded (tránh kẹt vĩnh viễn khóa đánh!)
    task.delay(1.2, function()
        if userPointerActive and (os.clock() - userPointerActiveAt) >= 1.15 then
            userPointerActive = false
        end
    end)
end))

trackConnection(UserInputService.InputEnded:Connect(function(input)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if sendingVirtualAttack or not isPointerInput(input) then return end
    userPointerActive = false
    manualPointerPauseUntil = os.clock() + 0.15
end))

local waitHoverCFrame = nil
local function removeFlightBV()
    waitHoverCFrame = nil
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if rootPart then
        local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
        if bv then pcall(function() bv:Destroy() end) end
        local wbv = rootPart:FindFirstChild("HAOTOOL_WaitHoverBV")
        if wbv then pcall(function() wbv:Destroy() end) end
    end
end

-- Khóa nhân vật ĐỨNG IM tuyệt đối ngay tại bãi quái đang chờ hồi sinh (không bay đi đâu, không trôi, không rơi biển)
function holdWaitHover(safePos)
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end

    local anchorCF
    if typeof(safePos) == "CFrame" then
        anchorCF = CFrame.new(safePos.Position)
    elseif typeof(safePos) == "Vector3" then
        anchorCF = CFrame.new(safePos)
    else
        anchorCF = CFrame.new(rootPart.Position)
    end

    waitHoverCFrame = anchorCF
    farmState = "waiting"

    local wbv = rootPart:FindFirstChild("HAOTOOL_WaitHoverBV")
    if not wbv then
        wbv = Instance.new("BodyVelocity")
        wbv.Name = "HAOTOOL_WaitHoverBV"
        wbv.Parent = rootPart
    end
    wbv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
    wbv.Velocity = Vector3.zero

    rootPart.CFrame = anchorCF
    rootPart.AssemblyLinearVelocity = Vector3.zero
    rootPart.AssemblyAngularVelocity = Vector3.zero
end

function clearFarmTarget()
    local wasAttacking = farmState == "attacking"
    local hadTarget = activeFarmTarget ~= nil
    activeFarmTarget = nil
    if wasAttacking then
        farmState = "idle"
        setNoclip(false)
        removeFlightBV()
    end
    if wasAttacking or hadTarget then
        restoreFrozenMobs()
        lastPreparedTarget = nil
    end

    local char = Player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.AutoRotate = true
    end
end

function stopFarmMovement()
    movementSerial = movementSerial + 1
    if currentTween then
        pcall(function() currentTween:Cancel() end)
        currentTween = nil
    end
    clearFarmTarget()
    restoreFrozenMobs()
    farmState = "idle"
    setNoclip(false)
    removeFlightBV()
end

local function isBossHoverTarget(targetModel, targetHum)
    if not targetModel then return false end
    local name = tostring(targetModel.Name or "")
    if name:find("[Boss]", 1, true) or name:find("[Raid Boss]", 1, true) then return true end
    -- Quái thường Sea 3 (Lv 2000–2725 như Grand Devotee) có ~16.000–30.000 HP; chỉ tính Boss theo HP khi >= 65.000 HP!
    if targetHum and targetHum.MaxHealth >= 65000 then return true end
    local low = string.lower(name)
    if low:find("indra", 1, true) or low:find("jeremy", 1, true) or low:find("don swan", 1, true)
        or low:find("order", 1, true) or low:find("darkbeard", 1, true) or low:find("cursed captain", 1, true)
        or low:find("hydra leader", 1, true) or low:find("island empress", 1, true) or low:find("cake queen", 1, true)
        or low:find("dough king", 1, true) or low:find("cake prince", 1, true) or low:find("soul reaper", 1, true)
        or low:find("tyrant", 1, true) or low:find("seabeast", 1, true) or low:find("terrorshark", 1, true)
        or low:find("diablo", 1, true) or low:find("deandre", 1, true) or low:find("urban", 1, true) then
        return true
    end
    return false
end

local function getFarmCFrame(targetRoot, humanoid, targetModel, targetHumanoid)
    local height = tonumber(_G.FarmHeight) or 24
    local distance = tonumber(_G.FarmDistance) or 0
    -- Quái thường đứng cao ~24 studs (ngoài tầm vung tay quái, vẫn trong tầm đánh Net);
    -- Boss tự nâng thêm +8 studs (tối thiểu 32, tối đa 42 studs) để né hẳn chiêu cận chiến Boss mà mình vẫn đánh trúng 100%!
    local isBoss = isBossHoverTarget(targetModel, targetHumanoid)
    local effectiveHeight = isBoss and math.clamp(math.max(height + 8, 32), 26, 42) or height
    if _G.SafetyMode and humanoid and humanoid.MaxHealth > 0 then
        local hpRatio = humanoid.Health / humanoid.MaxHealth
        if hpRatio < 0.25 then
            safeEvadingLowHP = true
        elseif hpRatio >= 0.45 then
            safeEvadingLowHP = false
        end
        if safeEvadingLowHP then
            return CFrame.new(targetRoot.Position + Vector3.new(0, math.max(effectiveHeight + 50, 75), 0))
        end
    else
        safeEvadingLowHP = false
    end
    -- Giữ nhân vật đứng thẳng (không nghiêng trục pitch tránh Humanoid giật/lật hitbox)
    local hoverPos = targetRoot.Position + Vector3.new(0, effectiveHeight, distance)
    return CFrame.new(hoverPos)
end

function holdFarmTarget(target)
    if not target or not target.Parent then
        clearFarmTarget()
        return
    end

    movementSerial = movementSerial + 1
    if currentTween then
        pcall(function() currentTween:Cancel() end)
        currentTween = nil
    end

    activeFarmTarget = target
    farmState = "attacking"
    waitHoverCFrame = nil
    setNoclip(true)

    -- Giữ lực nâng chống trọng lực ngay trong lúc đánh để nhân vật KHÔNG bị rơi xuống rồi kéo giật lên lại
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if rootPart then
        local wbv = rootPart:FindFirstChild("HAOTOOL_WaitHoverBV")
        if wbv then pcall(function() wbv:Destroy() end) end
        local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
        if not bv then
            bv = Instance.new("BodyVelocity")
            bv.Name = "HAOTOOL_FlightBV"
            bv.Parent = rootPart
        end
        bv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
        bv.Velocity = Vector3.zero
    end
end

-- Di chuyển tiếp cận mượt theo tốc độ giới hạn an toàn (dt-based), không giật/snap gây rubberband.
local farmHeartbeatConn
farmHeartbeatConn = RunService.Heartbeat:Connect(function(dt)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then
        if farmHeartbeatConn then
            pcall(function() farmHeartbeatConn:Disconnect() end)
            farmHeartbeatConn = nil
        end
        removeFlightBV()
        return
    end
    pcall(function()
        if farmState == "moving" then
            local char = Player.Character
            local rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if rootPart then
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero
            end
            return
        end
        if farmState == "waiting" and waitHoverCFrame then
            if getActiveMovementMode() == nil then
                farmState = "idle"
                removeFlightBV()
                return
            end
            local char = Player.Character
            local rootPart = char and char:FindFirstChild("HumanoidRootPart")
            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
            if rootPart and humanoid and humanoid.Health > 0 then
                rootPart.CFrame = waitHoverCFrame
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero
                humanoid:Move(Vector3.zero, false)
            end
            return
        end
        if farmState ~= "attacking" or not activeFarmTarget then return end
        if not _G.HoldFarmPosition then return end
        if not activeFarmTarget.Parent then
            clearFarmTarget()
            return
        end

        local targetHumanoid = activeFarmTarget:FindFirstChildOfClass("Humanoid")
        local targetRoot = activeFarmTarget:FindFirstChild("HumanoidRootPart")
        local char = Player.Character
        local rootPart = char and char:FindFirstChild("HumanoidRootPart")
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")

        if not targetHumanoid or targetHumanoid.Health <= 0 or not targetRoot
            or not rootPart or not humanoid then
            clearFarmTarget()
            return
        end

        local clampedDt = math.clamp(dt or 0.016, 0.001, 0.08)
        local goalCFrame = getFarmCFrame(targetRoot, humanoid, activeFarmTarget, targetHumanoid)
        local offset = goalCFrame.Position - rootPart.Position
        local dist = offset.Magnitude

        if dist > 20 then
            -- Bay tiếp cận mượt thẳng trục đứng (không nghiêng thân gây lệch/vượt quá quái!)
            local approachSpeed = _G.SafetyMode and 265 or 330
            local step = math.min(dist, approachSpeed * clampedDt)
            local nextPos = rootPart.Position + offset.Unit * step
            rootPart.CFrame = CFrame.new(nextPos)
        else
            -- Lơ lửng chính xác ngay trên đỉnh quái/Boss (bám nhanh khi Boss nhảy lên, không để Boss chạm tới!)
            local alpha = 1 - math.exp(-26 * clampedDt)
            rootPart.CFrame = rootPart.CFrame:Lerp(goalCFrame, alpha)
        end

        local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
        if not bv then
            bv = Instance.new("BodyVelocity")
            bv.Name = "HAOTOOL_FlightBV"
            bv.Parent = rootPart
        end
        bv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
        bv.Velocity = Vector3.zero

        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
        humanoid.AutoRotate = false
        humanoid:Move(Vector3.zero, false)
    end)
end)

-- ====== Bay tới mục tiêu bằng vòng kín Heartbeat (không dùng TweenService → KHÔNG giật tăng dần / KHÔNG rubberband) ======
local LONG_TRAVEL_DISTANCE = 450
local MIN_SAFE_CRUISE_Y = 140
local SAFE_CRUISE_CLEARANCE = 45
local currentTweenTargetPos = nil

-- Tự động xử lý 2 chiều VÀO / RA Thuyền Ma (Cursed Ship — Biển 2):
-- Vào: bay ra ngoài Thuyền Ma (-6508, 89, -132) -> vào cửa xuống khoang trong (Z > 25000)
-- Ra: bay ra cửa khoang trong (923, 127, 32852) -> ra cửa ngoài Thuyền Ma rồi mới bay về đảo!
local CURSED_SHIP_OUTSIDE_POS = Vector3.new(-6508.558, 89.035, -132.839)
local CURSED_SHIP_INSIDE_DOOR_POS = Vector3.new(923.213, 126.976, 32852.832)
local cursedShipTransitioning = false
local SUBMARINE_TIKI_POS = Vector3.new(-16269.704, 25.229, 1373.660)
local submergedTransitioning = false

local function getSubmarineSpeakRemote()
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    return (net and net:FindFirstChild("RF/SubmarineWorkerSpeak"))
        or (remotes and remotes:FindFirstChild("RF/SubmarineWorkerSpeak"))
        or (net and net:FindFirstChild("SubmarineWorkerSpeak"))
end

local function isInsideCursedShipPos(pos)
    return WorldSea == 2 and pos ~= nil and pos.Z > 25000
end

local function touchCursedShipDoor(nearPos)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local map = workspace:FindFirstChild("Map")
    if not hrp or not map then return end
    for _, folderName in ipairs({"GhostShip", "GhostShipInterior", "Cursed Ship", "CursedShip"}) do
        local folder = map:FindFirstChild(folderName)
        if folder then
            for _, obj in ipairs(folder:GetDescendants()) do
                if obj:IsA("BasePart") and (obj.Position - nearPos).Magnitude <= 90 then
                    local tt = obj:FindFirstChildOfClass("TouchTransmitter")
                    if tt then
                        if type(firetouchinterest) == "function" then
                            pcall(function()
                                firetouchinterest(hrp, obj, 0)
                                task.wait(0.1)
                                firetouchinterest(hrp, obj, 1)
                            end)
                        end
                        pcall(function()
                            hrp.CFrame = obj.CFrame * CFrame.new(0, 1.5, 0)
                            hrp.AssemblyLinearVelocity = Vector3.zero
                        end)
                        return
                    end
                end
            end
        end
    end
end

function toTarget(targetCFrame, earlyStopCheck)
    if typeof(targetCFrame) == "Vector3" then targetCFrame = CFrame.new(targetCFrame) end
    if typeof(targetCFrame) ~= "CFrame" then return false end

    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not rootPart then return false end
    if humanoid and humanoid.Sit then
        pcall(function() humanoid.Sit = false end)
    end

    local targetPos = targetCFrame.Position

    -- Xử lý tự động VÀO / RA Thuyền Ma (Biển 2) trước khi bay tiếp
    if WorldSea == 2 and not cursedShipTransitioning then
        local meInside = isInsideCursedShipPos(rootPart.Position)
        local targetInside = isInsideCursedShipPos(targetPos)
        if (not meInside) and targetInside then
            -- Đang ở ngoài biển, cần vào trong khoang Thuyền Ma -> PHẢI bay ra Thuyền Ma ngoài biển trước rồi mới xuống khoang!
            cursedShipTransitioning = true
            local arrivedShip = true
            if (rootPart.Position - CURSED_SHIP_OUTSIDE_POS).Magnitude > 65 then
                arrivedShip = toTarget(CFrame.new(CURSED_SHIP_OUTSIDE_POS), earlyStopCheck)
            end
            if arrivedShip then
                task.wait(0.25)
                safeCommF("requestEntrance", CURSED_SHIP_INSIDE_DOOR_POS)
                touchCursedShipDoor(CURSED_SHIP_OUTSIDE_POS)
                local t0 = os.clock()
                while os.clock() - t0 < 1.6 do
                    local c = Player.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    if r and isInsideCursedShipPos(r.Position) then break end
                    task.wait(0.1)
                end
            end
            cursedShipTransitioning = false
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if not rootPart or not isInsideCursedShipPos(rootPart.Position) then return false end
        elseif meInside and (not targetInside) then
            -- Đang ở trong khoang Thuyền Ma, cần đi ra ngoài biển -> PHẢI ra cửa khoang trong rồi mới bay đi đảo khác!
            cursedShipTransitioning = true
            local arrivedDoor = true
            if (rootPart.Position - CURSED_SHIP_INSIDE_DOOR_POS).Magnitude > 45 then
                arrivedDoor = toTarget(CFrame.new(CURSED_SHIP_INSIDE_DOOR_POS), earlyStopCheck)
            end
            if arrivedDoor then
                task.wait(0.25)
                safeCommF("requestEntrance", CURSED_SHIP_OUTSIDE_POS)
                touchCursedShipDoor(CURSED_SHIP_INSIDE_DOOR_POS)
                local t0 = os.clock()
                while os.clock() - t0 < 1.6 do
                    local c = Player.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    if r and not isInsideCursedShipPos(r.Position) then break end
                    task.wait(0.1)
                end
            end
            cursedShipTransitioning = false
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if not rootPart or isInsideCursedShipPos(rootPart.Position) then return false end
        end
    end

    -- Xử lý tự động 2 chiều XUỐNG / LÊN Đảo Ngầm (Submerged Island — Biển 3, Y ≈ -2000):
    -- Tuyệt đối KHÔNG bay xuyên mặt biển xuống Y=-2000 (chết trong đáy biển) và KHÔNG bay xuyên trần hang lên mặt biển!
    if WorldSea == 3 and not submergedTransitioning then
        local meSubmerged = rootPart.Position.Y < -1000
        local targetSubmerged = targetPos.Y < -1000
        if (not meSubmerged) and targetSubmerged then
            submergedTransitioning = true
            local arrivedSub = true
            if (rootPart.Position - SUBMARINE_TIKI_POS).Magnitude > 50 then
                arrivedSub = toTarget(CFrame.new(SUBMARINE_TIKI_POS), earlyStopCheck)
            end
            if arrivedSub then
                task.wait(0.35)
                local subRem = getSubmarineSpeakRemote()
                if subRem then
                    pcall(function() subRem:InvokeServer("TravelToSubmergedIsland") end)
                end
                local t0 = os.clock()
                while os.clock() - t0 < 7.0 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    local c = Player.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    if r and r.Position.Y < -1000 then break end
                    task.wait(0.2)
                end
            end
            submergedTransitioning = false
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if not rootPart or rootPart.Position.Y >= -1000 then return false end
        elseif meSubmerged and (not targetSubmerged) then
            submergedTransitioning = true
            local subRem = getSubmarineSpeakRemote()
            if subRem then
                pcall(function() subRem:InvokeServer("TravelToTikiOutpost") end)
            end
            local t0 = os.clock()
            while os.clock() - t0 < 2.2 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                local c = Player.Character
                local r = c and c:FindFirstChild("HumanoidRootPart")
                if r and r.Position.Y > -500 then break end
                task.wait(0.15)
            end
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if rootPart and rootPart.Position.Y <= -500 then
                safeCommF("requestEntrance", Vector3.new(-5075.509, 314.515, -3150.022))
                task.wait(0.8)
            end
            submergedTransitioning = false
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if not rootPart then return false end
        end
    end

    local distance = (rootPart.Position - targetPos).Magnitude

    if distance <= 4 then
        rootPart.CFrame = CFrame.new(targetPos)
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
        farmState = "idle"
        setNoclip(false)
        removeFlightBV()
        return true
    end

    -- Nếu đang bay tới cùng điểm đích (< 8 studs), chờ chuyến bay hiện tại hoàn tất
    if farmState == "moving" and currentTweenTargetPos and (currentTweenTargetPos - targetPos).Magnitude < 8 then
        return true
    end

    movementSerial = movementSerial + 1
    local requestId = movementSerial
    clearFarmTarget()
    waitHoverCFrame = nil
    do
        local wbv = rootPart:FindFirstChild("HAOTOOL_WaitHoverBV")
        if wbv then pcall(function() wbv:Destroy() end) end
    end
    farmState = "moving"
    currentTween = nil
    currentTweenTargetPos = targetPos

    -- Tốc độ an toàn 220 studs/s (SafetyMode) / 285 studs/s (tắt SafetyMode) tránh server kéo lùi
    local speed = _G.SafetyMode and 220 or 285

    local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "HAOTOOL_FlightBV"
        bv.Parent = rootPart
    end
    bv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
    bv.Velocity = Vector3.zero

    local earlyStopped = false
    local lastEarlyCheckAt = 0
    local function flyStepTo(goalPos, arriveRadius, timeoutSec)
        local deadline = os.clock() + (timeoutSec or 45)
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken
            and requestId == movementSerial
            and rootPart.Parent do
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return false end
            if os.clock() > deadline then return false end

            local dt = RunService.Heartbeat:Wait()
            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or requestId ~= movementSerial or not rootPart.Parent then
                return false
            end

            -- Nếu đang bay tới bãi chờ mà quái nhiệm vụ ĐÃ xuất hiện -> dừng ngay giữa đường để đánh, KHÔNG bay vượt quá bãi!
            if type(earlyStopCheck) == "function" then
                local now = os.clock()
                if (now - lastEarlyCheckAt) >= 0.12 then
                    lastEarlyCheckAt = now
                    local okStop, shouldStop = pcall(earlyStopCheck)
                    if okStop and shouldStop == true then
                        earlyStopped = true
                        rootPart.AssemblyLinearVelocity = Vector3.zero
                        rootPart.AssemblyAngularVelocity = Vector3.zero
                        return true
                    end
                end
            end

            local curPos = rootPart.Position
            local offset = goalPos - curPos
            local dist = offset.Magnitude
            if dist <= arriveRadius then
                rootPart.CFrame = CFrame.new(goalPos)
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero
                return true
            end

            -- Luôn tiến từ vị trí THỰC TẾ hiện tại với bước tối đa speed*dt và giảm tốc khi gần đích -> DỪNG ĐÚNG TỌA ĐỘ, KHÔNG ĐI QUÁ!
            local clampedDt = math.clamp(dt or 0.016, 0.001, 0.05)
            local step = math.min(dist, speed * clampedDt)
            local nextPos = curPos + offset.Unit * step
            rootPart.CFrame = CFrame.new(nextPos)
            rootPart.AssemblyLinearVelocity = Vector3.zero
            rootPart.AssemblyAngularVelocity = Vector3.zero
        end
        return false
    end

    setNoclip(true)

    local startPos = rootPart.Position
    local horizDist = Vector3.new(targetPos.X - startPos.X, 0, targetPos.Z - startPos.Z).Magnitude
    local arrived = true

    if horizDist >= LONG_TRAVEL_DISTANCE then
        local isUndergroundTravel = (startPos.Y < -500 and targetPos.Y < -500)
        local cruiseY
        if isUndergroundTravel then
            -- Bay nội bộ bên trong Đảo Ngầm (Submerged Island, Y ≈ -2150..-1950):
            -- TUYỆT ĐỐI KHÔNG nâng lên MIN_SAFE_CRUISE_Y (+140 trên mặt biển) gây văng lên mặt nước / chết lặp vô hạn!
            cruiseY = math.min(-1750, math.max(startPos.Y + 35, targetPos.Y + 35))
        else
            cruiseY = math.max(
                MIN_SAFE_CRUISE_Y,
                startPos.Y + SAFE_CRUISE_CLEARANCE,
                targetPos.Y + SAFE_CRUISE_CLEARANCE
            )
        end
        local estTime = math.max(25, (horizDist / speed) * 2.5 + 10)
        -- 1. Nâng độ cao an toàn khỏi mặt nước/chướng ngại (hoặc nâng nhẹ 35 studs trong hang Đảo Ngầm)
        arrived = flyStepTo(Vector3.new(startPos.X, cruiseY, startPos.Z), 8, 12)
        -- 2. Lướt ngang mượt tới đúng trên đầu điểm đích
        if arrived and not earlyStopped then
            arrived = flyStepTo(Vector3.new(targetPos.X, cruiseY, targetPos.Z), 10, estTime)
        end
    end

    -- 3. Hạ cánh chính xác xuống ĐÚNG điểm đích (sai số <= 4 studs, không đi quá, không đi lệch!)
    if arrived and not earlyStopped then
        arrived = flyStepTo(targetPos, 4, 18)
    end

    if requestId ~= movementSerial then
        if bv and bv.Parent then bv:Destroy() end
        return false
    end

    if farmState == "moving" then farmState = "idle" end
    setNoclip(false)
    if bv and bv.Parent then bv:Destroy() end
    currentTweenTargetPos = nil

    if arrived and not earlyStopped and horizDist >= LONG_TRAVEL_DISTANCE then
        task.wait(0.25)
    end

    if earlyStopped then return true end
    return arrived and rootPart.Parent ~= nil and (rootPart.Position - targetPos).Magnitude <= 25
end

-- Dịch chuyển thủ công có quyền ưu tiên, không bị vòng farm hoặc supervisor hủy tween giữa đường.
function manualTeleportTo(targetCFrame)
    if typeof(targetCFrame) == "Vector3" then targetCFrame = CFrame.new(targetCFrame) end
    if typeof(targetCFrame) ~= "CFrame" then return false end

    manualTravelSerial = manualTravelSerial + 1
    local travelId = manualTravelSerial
    manualMovementActive = true
    manualMovementPauseUntil = os.clock() + 2
    stopFarmMovement()

    local arrived = toTarget(targetCFrame)
    if travelId == manualTravelSerial then
        manualMovementActive = false
        manualMovementPauseUntil = os.clock() + 2
    end
    return arrived
end
end)()

-- ====== Haki (Buso & Observation) + Combat Core ======
local isObservationActive, activateObservation, checkHaki, dismissFruitPromptDialog, restoreAttackAnimationWeights, attack, useSkills, normalizeMobName, mobNameMatches, engageTarget
;(function()
local lastBusoAttempt = 0
local lastObservationAttempt = 0

local function isPhysicalFruitTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if tool:FindFirstChild("EatRemote") then return true end
    local low = string.lower(tool.Name or "")
    if string.find(low, "fruit", 1, true) or string.find(low, "trái", 1, true) then
        return true
    end
    return false
end

function dismissFruitPromptDialog()
    local closed = false
    pcall(function()
        local pg = Player:FindFirstChild("PlayerGui")
        local mainGui = pg and pg:FindFirstChild("Main")
        local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
        if not dlg or not dlg.Visible then return end

        -- CHỈ đóng đúng bảng hỏi trái vật lý cầm trên tay ("Bạn muốn làm gì với Trái Blox này?" / Eat+Drop)
        -- TUYỆT ĐỐI KHÔNG đóng hộp thoại NPC như Blox Fruit Dealer / Gacha / Bartilo / Trevor!
        local hasPromptQuestion = false
        local hasEatBtn = false
        local hasDropBtn = false
        local isNpcShopDialogue = false
        for _, obj in ipairs(dlg:GetDescendants()) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                local low = string.lower(obj.Text or "")
                if string.find(low, "dealer", 1, true)
                    or string.find(low, "người bán", 1, true)
                    or string.find(low, "gacha", 1, true)
                    or string.find(low, "cửa hàng", 1, true)
                    or string.find(low, "stock", 1, true)
                    or string.find(low, "shop", 1, true)
                    or string.find(low, "ngẫu nhiên", 1, true)
                    or string.find(low, "random", 1, true) then
                    isNpcShopDialogue = true
                    break
                end
                if string.find(low, "muốn làm gì", 1, true)
                    or string.find(low, "what would you like to do", 1, true) then
                    hasPromptQuestion = true
                elseif low == "ăn" or low == "eat" then
                    hasEatBtn = true
                elseif low == "thả" or low == "drop" then
                    hasDropBtn = true
                end
            end
        end
        if isNpcShopDialogue or not (hasPromptQuestion or (hasEatBtn and hasDropBtn)) then return end

        -- TUYỆT ĐỐI KHÔNG bấm Ăn (Option1) hoặc Thả (Option2) — chỉ đóng bằng Cancel / Bỏ qua!
        local cancelBtn = dlg:FindFirstChild("Cancel", true)
        if not cancelBtn then
            for _, obj in ipairs(dlg:GetDescendants()) do
                if obj:IsA("TextButton") then
                    local low = string.lower(obj.Text or "")
                    if string.find(low, "bỏ qua", 1, true) or string.find(low, "cancel", 1, true) or string.find(low, "nevermind", 1, true) then
                        cancelBtn = obj
                        break
                    end
                end
            end
        end
        if cancelBtn and type(firesignal) == "function" then
            pcall(function() firesignal(cancelBtn.MouseButton1Click) end)
            pcall(function() firesignal(cancelBtn.Activated) end)
        end
        dlg.Visible = false
        closed = true
    end)
    return closed
end

function isObservationActive()
    local active = false
    pcall(function()
        local char = Player.Character
        if char then
            if char:GetAttribute("Observing") == true
                or char:GetAttribute("Instinct") == true
                or char:GetAttribute("Ken") == true
                or char:FindFirstChild("Ken")
                or char:FindFirstChild("Observation")
                or char:FindFirstChild("Instinct") then
                active = true
                return
            end
        end
        local pg = Player:FindFirstChild("PlayerGui")
        if pg then
            local sg = pg:FindFirstChild("ScreenGui")
            local img = sg and sg:FindFirstChild("ImageLabel")
            if img and img:IsA("ImageLabel") and img.Visible and (img.ImageTransparency or 0) < 0.98 then
                active = true
                return
            end
        end
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("ColorCorrectionEffect") and child.Enabled then
                local low = string.lower(child.Name)
                if low:find("ken", 1, true) or low:find("instinct", 1, true) or low:find("obs", 1, true) then
                    active = true
                    return
                end
            end
        end
    end)
    return active
end

function activateObservation(force)
    local now = os.clock()
    local activeNow = isObservationActive()
    local minInterval = activeNow and 4.0 or 1.2
    if not force and now - lastObservationAttempt < minInterval then return false end
    lastObservationAttempt = now

    return runFeature("Observation", function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commE = remotes and remotes:FindFirstChild("CommE")
        local ken = remotes and remotes:FindFirstChild("Ken")
        -- Blox Fruits hiện đại (Update 20–30): CommE:FireServer("Ken", true) bật Haki Quan Sát 1 chiều (không bị tắt nhầm!)
        if commE and commE:IsA("RemoteEvent") then
            commE:FireServer("Ken", true)
            return true
        end
        if ken and ken:IsA("RemoteEvent") then
            ken:FireServer(true)
            return true
        end
        -- Chỉ dùng phím E dự phòng khi không tìm thấy Remote VÀ Haki Quan Sát đang tắt (tránh bấm E tắt ngược!)
        if not isObservationActive() and not userPointerActive and not UserInputService:GetFocusedTextBox() then
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
            task.wait(0.05)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            return true
        end
        return false
    end)
end

function checkHaki()
    local char = Player.Character
    if not char then return end
    local now = os.clock()

    if _G.AutoHaki and not char:FindFirstChild("HasBuso") and now - lastBusoAttempt >= 1 then
        lastBusoAttempt = now
        runFeature("Buso Haki", function()
            safeCommF("Buso")
        end)
    end

    if _G.AutoKen or _G.AutoObsV2 then
        activateObservation(false)
    end
end

-- Hệ thống đánh tự động ngầm 100% (Không click màn hình, trúng 100% sát thương)
local combatControllerCache = nil
local lastCombatControllerResolve = 0

local function findAttackController(value, depth, visited)
    if type(value) ~= "table" then return nil end
    visited = visited or {}
    if visited[value] then return nil end
    visited[value] = true

    local direct = rawget(value, "activeController")
    if type(direct) == "table"
        and (type(rawget(direct, "attack")) == "function"
            or type(rawget(direct, "Attack")) == "function") then
        return direct
    end
    if type(rawget(value, "attack")) == "function"
        or type(rawget(value, "Attack")) == "function" then
        return value
    end
    if depth <= 0 then return nil end

    local found = nil
    pcall(function()
        for _, nested in pairs(value) do
            found = findAttackController(nested, depth - 1, visited)
            if found then break end
        end
    end)
    return found
end

local function findControllerInFunction(fn)
    if type(fn) ~= "function" then return nil end
    local found = nil
    local bulkGetter = getupvalues or (debug and debug.getupvalues)
    if type(bulkGetter) == "function" then
        pcall(function()
            found = findAttackController(bulkGetter(fn), 3, {})
        end)
        if found then return found end
    end

    local singleGetter = getupvalue or (debug and debug.getupvalue)
    if type(singleGetter) == "function" then
        for index = 1, 30 do
            local ok, first, second = pcall(singleGetter, fn, index)
            if not ok then break end
            local value = second ~= nil and second or first
            if value == nil then break end
            found = findAttackController(value, 3, {})
            if found then return found end
        end
    end
    return nil
end

local function findControllerFromGC()
    if type(getgc) ~= "function" then return nil end
    local ok, objects = pcall(getgc, true)
    if not ok or type(objects) ~= "table" then return nil end

    for _, value in ipairs(objects) do
        if type(value) == "table" then
            local direct = rawget(value, "activeController")
            if type(direct) == "table"
                and (type(rawget(direct, "attack")) == "function"
                    or type(rawget(direct, "Attack")) == "function") then
                return direct
            end

            local attackFn = rawget(value, "attack") or rawget(value, "Attack")
            if type(attackFn) == "function"
                and (rawget(value, "timeToNextAttack") ~= nil
                    or rawget(value, "hitboxMagnitude") ~= nil
                    or rawget(value, "attacking") ~= nil) then
                return value
            end
        end
    end
    return nil
end

local cachedRegisterAttack, cachedRegisterHit = nil, nil
local combatControllerExhausted = false
local function resolveCombatController(force)
    if combatControllerCache
        and (type(combatControllerCache.attack) == "function"
            or type(combatControllerCache.Attack) == "function") then
        return combatControllerCache
    end

    -- Blox Fruits Update 24–30 dùng đường Net (RE/RegisterAttack + RE/RegisterHit):
    -- TUYỆT ĐỐI KHÔNG quét getgc(true) mỗi 25s (nguyên nhân chính gây đứng hình 1 giây & tràn RAM văng game trên Android/Delta!)
    if cachedRegisterAttack and cachedRegisterHit then
        return nil
    end
    if combatControllerExhausted and not force then
        return nil
    end
    combatControllerExhausted = true

    local controller = nil
    local playerScripts = Player:FindFirstChild("PlayerScripts")
    local combatModule = playerScripts and playerScripts:FindFirstChild("CombatFramework", true)
    if combatModule and combatModule:IsA("ModuleScript") then
        local ok, framework = pcall(require, combatModule)
        if ok then
            controller = findAttackController(framework, 4, {})
                or findControllerInFunction(framework)
        end
    end
    if controller then combatControllerCache = controller end
    return controller
end

-- Chỉ làm trong suốt animation đánh thường, không Stop track để marker damage vẫn được xử lý.
local function bindSilentAnimationWatcher(humanoid)
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if not animator then return false end
    if animator == silentAnimator and silentAnimationConnection then return true end

    if silentAnimationConnection then
        pcall(function() silentAnimationConnection:Disconnect() end)
        silentAnimationConnection = nil
    end

    silentAnimator = animator
    silentAnimationConnection = animator.AnimationPlayed:Connect(function(track)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        task.defer(function()
            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
            if not _G.NoAttackAnimation or skillSequenceBusy then return end
            if os.clock() > suppressAttackAnimationUntil then return end
            if not ACTION_ANIMATION_PRIORITIES[track.Priority] then return end
            pcall(function() track:AdjustWeight(0, 0) end)
        end)
    end)
    return true
end

local function armSilentAttack(humanoid)
    if not _G.NoAttackAnimation or skillSequenceBusy then return end
    if bindSilentAnimationWatcher(humanoid) then
        suppressAttackAnimationUntil = os.clock() + 0.18
    end
end

function restoreAttackAnimationWeights()
    suppressAttackAnimationUntil = 0
    local animator = silentAnimator
    if not animator or not animator.Parent then return end
    pcall(function()
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            if ACTION_ANIMATION_PRIORITIES[track.Priority] then
                track:AdjustWeight(1, 0.05)
            end
        end
    end)
end

-- Cache RemoteEvent & SendHitsToServer chuẩn Blox Fruits (Update 24–30)
local cachedSendHitsFn = nil
local lastNetResolveTime = 0
local lastSendHitsScanAt = 0
local sendHitsScanCount = 0

local function resolveSendHitsFunction()
    if type(cachedSendHitsFn) == "function" then return cachedSendHitsFn end
    -- Chỉ kiểm tra getrenv()._G.SendHitsToServer (O(1), 0 lag — KHÔNG quét getgc gây đứng hình 1s / tràn RAM!)
    if type(getrenv) == "function" then
        local ok, renv = pcall(getrenv)
        if ok and type(renv) == "table" and type(renv._G) == "table" then
            local fn = rawget(renv._G, "SendHitsToServer")
            if type(fn) == "function" then
                cachedSendHitsFn = fn
                return fn
            end
        end
    end
    return nil
end

-- Chọn tọa độ chạm/click an toàn nằm ngoài khung Menu & ngoài nút di chuyển Mobile
local function getSafeScreenTapPoint(size)
    local candidates = {
        {math.floor(size.X * 0.68), math.floor(size.Y * 0.28)},
        {math.floor(size.X * 0.12), math.floor(size.Y * 0.22)},
        {math.floor(size.X * 0.88), math.floor(size.Y * 0.22)},
        {math.floor(size.X * 0.50), math.floor(size.Y * 0.10)},
        {18, math.floor(size.Y * 0.30)},
    }
    local win = RuntimeEnv.HAOTOOL_WINDOW
    local root = win and win.Root
    local menuVisible = RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and root and root.Visible == true
    if not menuVisible then
        return candidates[1][1], candidates[1][2]
    end
    local okBounds, pos, sz = pcall(function()
        return root.AbsolutePosition, root.AbsoluteSize
    end)
    if not okBounds or not pos or not sz then
        return nil, nil
    end
    for _, pt in ipairs(candidates) do
        local x, y = pt[1], pt[2]
        local insideMenu = x >= (pos.X - 6) and x <= (pos.X + sz.X + 6)
            and y >= (pos.Y - 6) and y <= (pos.Y + sz.Y + 6)
        if not insideMenu then
            return x, y
        end
    end
    return nil, nil
end

local function resolveNetAttackRemotes()
    if cachedRegisterAttack and cachedRegisterAttack.Parent
        and cachedRegisterHit and cachedRegisterHit.Parent then
        return cachedRegisterAttack, cachedRegisterHit
    end
    local now = os.clock()
    if now - lastNetResolveTime < 1.5 then
        return cachedRegisterAttack, cachedRegisterHit
    end
    lastNetResolveTime = now

    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    if net then
        local ra = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
        local rh = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
        if ra and ra:IsA("RemoteEvent") and rh and rh:IsA("RemoteEvent") then
            cachedRegisterAttack = ra
            cachedRegisterHit = rh
        end
    end
    if (not cachedRegisterAttack or not cachedRegisterHit) and modules then
        for _, obj in ipairs(modules:GetDescendants()) do
            if obj:IsA("RemoteEvent") then
                if obj.Name == "RE/RegisterAttack" or obj.Name == "RegisterAttack" then
                    cachedRegisterAttack = obj
                elseif obj.Name == "RE/RegisterHit" or obj.Name == "RegisterHit" then
                    cachedRegisterHit = obj
                end
            end
        end
    end
    return cachedRegisterAttack, cachedRegisterHit
end

local function collectNetHitTargets(primaryTarget, charRoot, maxRange, maxTargets)
    local hitTargets = {}
    local seen = {}
    local primaryPart = nil
    local cap = maxTargets or 8

    local function tryAddEnemy(mob)
        if not mob or seen[mob] or not mob.Parent then return end
        local hum = mob:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local part = mob:FindFirstChild("Head") or mob:FindFirstChild("HumanoidRootPart")
        if not part or not part:IsA("BasePart") then return end
        if charRoot and (part.Position - charRoot.Position).Magnitude > maxRange then return end
        seen[mob] = true
        if not primaryPart then primaryPart = part end
        table.insert(hitTargets, {mob, part})
    end

    tryAddEnemy(primaryTarget)

    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        for _, mob in ipairs(enemiesFolder:GetChildren()) do
            if #hitTargets >= cap then break end
            tryAddEnemy(mob)
        end
    end

    return primaryPart, hitTargets
end

-- Ưu tiên bộ điều khiển chiến đấu thật + Net RE/RegisterHit chuẩn Update 24–30 (không chặn luồng bằng task.wait).
local nextAttackJitter = 0
local virtualTapBusy = false
local lastVirtualTapAt = 0
local bringAnchorTarget = nil
local bringAnchorCFrame = nil
local activeBringName = nil
local lastBringRunAt = 0
RuntimeEnv.HAOTOOL_GHOST_MOBS = setmetatable({}, {__mode = "k"})

local bossEntityCache = setmetatable({}, {__mode = "k"})
local lastDismissPromptAt = 0

local function isBossEntity(mob)
    if not mob or not mob.Parent then return false end
    local cached = bossEntityCache[mob]
    if cached ~= nil then return cached end
    local name = tostring(mob.Name or "")
    local result = false
    if name:find("[Boss]", 1, true) or name:find("[Raid Boss]", 1, true) then
        result = true
    else
        local low = string.lower(name)
        if low:find("indra", 1, true) or low:find("jeremy", 1, true) or low:find("don swan", 1, true)
            or low:find("order", 1, true) or low:find("darkbeard", 1, true) or low:find("cursed captain", 1, true)
            or low:find("ice admiral", 1, true) or low:find("saber expert", 1, true) or low:find("fajita", 1, true) then
            result = true
        else
            local bossTable = WorldSea == 1 and BossesSea1 or (WorldSea == 2 and BossesSea2 or BossesSea3)
            if type(bossTable) == "table" then
                for _, entry in ipairs(bossTable) do
                    local bLow = string.lower(tostring(entry.Name or ""))
                    if bLow ~= "" and (low == bLow or low:find(bLow, 1, true)) then
                        result = true
                        break
                    end
                end
            end
            if not result then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                -- Quái thường Sea 3 (Lv 2000–2725, VD: Grand Devotee ~28.765 HP) KHÔNG phải Boss!
                -- Chỉ nhận diện Boss theo MaxHealth khi >= 65.000 HP để BringMob & FreezeMob hoạt động đầy đủ trên Đảo Ngầm!
                if hum and hum.MaxHealth >= 65000 then
                    result = true
                end
            end
        end
    end
    bossEntityCache[mob] = result
    return result
end

local function isValidAliveMob(mob)
    if not mob or not mob.Parent then return false end
    local isBoss = isBossEntity(mob)
    if not isBoss then
        local ghostUntil = RuntimeEnv.HAOTOOL_GHOST_MOBS[mob]
        if ghostUntil and os.clock() < ghostUntil then return false end
    end
    local hum = mob:FindFirstChildOfClass("Humanoid")
    local root = mob:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root then return false end
    local okState, st = pcall(function() return hum:GetState() end)
    if okState and st == Enum.HumanoidStateType.Dead then return false end
    local head = mob:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        if head.Transparency >= 0.95 then return false end
        local maxHeadGap = isBoss and 36 or 16
        if (head.Position - root.Position).Magnitude >= maxHeadGap then return false end
    end
    local torso = mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Torso")
    if torso and torso:IsA("BasePart") and torso.Transparency >= 0.95 then return false end
    return true
end

function attack()
    local now = os.clock()
    local delay = math.clamp(tonumber(_G.AttackDelay) or 0.03, 0.01, 0.50)
    if _G.SafetyMode then
        delay = math.max(delay, 0.04) + nextAttackJitter
    end
    if now - lastAttackTime < delay then return false end
    lastAttackTime = now
    nextAttackJitter = _G.SafetyMode and (math.random(4, 12) * 0.001) or 0
    checkHaki()

    if safeEvadingLowHP then
        lastAttackMethod = "Đang né (máu thấp)"
        return false
    end

    local target = activeFarmTarget
    local targetHumanoid = target and target:FindFirstChildOfClass("Humanoid")
    local targetRoot = target and target:FindFirstChild("HumanoidRootPart")
    if target ~= damageWatchTarget then
        damageWatchTarget = target
        damageWatchHealth = targetHumanoid and targetHumanoid.Health or nil
        damageWatchStartedAt = now
        lastConfirmedDamageAt = 0
    elseif targetHumanoid and damageWatchHealth and targetHumanoid.Health < damageWatchHealth then
        lastConfirmedDamageAt = now
    end
    if targetHumanoid then damageWatchHealth = targetHumanoid.Health end
    local noDamageFor = lastConfirmedDamageAt > 0
        and (now - lastConfirmedDamageAt) or (now - damageWatchStartedAt)

    local char = Player.Character
    if not char then return false end
    local charRoot = char:FindFirstChild("HumanoidRootPart")
    if targetRoot and charRoot and (targetRoot.Position - charRoot.Position).Magnitude > 75 then
        lastAttackMethod = "Đang bay áp sát mục tiêu"
        return false
    end

    -- Chống kẹt quái ảo / xác chết desync (CHỈ áp dụng cho quái thường; TUYỆT ĐỐI không bỏ qua Boss 25s khi Boss né/nhảy/bật bất tử!)
    local targetIsBoss = target and isBossEntity(target) or false
    if target and (not isValidAliveMob(target) or ((not targetIsBoss) and targetRoot and charRoot and (targetRoot.Position - charRoot.Position).Magnitude <= 55 and noDamageFor >= 4.5)) then
        if target and not targetIsBoss then
            RuntimeEnv.HAOTOOL_GHOST_MOBS[target] = now + 25
        end
        clearFarmTarget()
        bringAnchorTarget = nil
        bringAnchorCFrame = nil
        lastAttackMethod = "Bỏ qua quái ảo / xác chết"
        return false
    end

    local humanoid = char:FindFirstChildOfClass("Humanoid")
    armSilentAttack(humanoid)
    if now - lastDismissPromptAt >= 0.45 then
        lastDismissPromptAt = now
        dismissFruitPromptDialog()
    end
    local tool = char:FindFirstChildOfClass("Tool")
    -- TUYỆT ĐỐI không kích hoạt trái vật lý (tránh bật bảng "Bạn muốn làm gì với Trái Blox này?" gây treo/ăn nhầm!)
    if tool and isPhysicalFruitTool(tool) then
        if humanoid then pcall(function() humanoid:UnequipTools() end) end
        tool = nil
    end
    if not tool and equipWeapon then
        equipWeapon(_G.SelectWeapon or "Melee")
        tool = char:FindFirstChildOfClass("Tool")
    end
    if not tool or isPhysicalFruitTool(tool) then
        lastAttackMethod = "Không tìm thấy vũ khí hợp lệ trong Balo"
        return false
    end

    local methods = {}

    -- 1. Đường Net đánh AOE nhanh chuẩn Blox Fruits v24–v30 (đánh toàn bộ quái đã gom cùng lúc)
    local netCooldown = _G.SafetyMode and math.max(delay, 0.045) or math.max(delay, 0.015)
    if now - lastNetAttackTime >= netCooldown then
        local registerAttack, registerHit = resolveNetAttackRemotes()
        local sendHitsFn = resolveSendHitsFunction()
        if registerAttack and (sendHitsFn or registerHit) then
            local netRange = _G.SafetyMode and 70 or 85
            local netCap = _G.SafetyMode and 12 or 20
            local primaryPart, hitTargets = collectNetHitTargets(target, charRoot, netRange, netCap)
            if primaryPart and #hitTargets > 0 then
                lastNetAttackTime = now
                local firedSendHits = false
                if sendHitsFn then
                    local okSH = pcall(function()
                        registerAttack:FireServer(0)
                        sendHitsFn(primaryPart, hitTargets)
                    end)
                    if okSH then
                        firedSendHits = true
                        table.insert(methods, "SendHits(" .. #hitTargets .. ")")
                    else
                        cachedSendHitsFn = nil
                    end
                end
                if not firedSendHits and registerHit then
                    local netOk = pcall(function()
                        registerAttack:FireServer(0)
                        registerHit:FireServer(primaryPart, hitTargets)
                    end)
                    if netOk then table.insert(methods, "NetHit(" .. #hitTargets .. ")") end
                end
            end
        end
    end

    -- 2. Bộ điều khiển chiến đấu (CombatFramework nếu bản game còn hỗ trợ)
    local controller = resolveCombatController(false)
    if controller then
        local controllerOk = pcall(function()
            controller.attacking = false
            controller.blocking = false
            controller.timeToNextAttack = 0
            controller.timeToNextBlock = 0
            controller.hitboxMagnitude = math.max(tonumber(controller.hitboxMagnitude) or 0, 75)
            local controllerAttack = controller.attack or controller.Attack
            if type(controllerAttack) == "function" then controllerAttack(controller) end
        end)
        if controllerOk then
            table.insert(methods, "Controller")
        else
            combatControllerCache = nil
        end
    end

    -- 3. Kích hoạt Tool trực tiếp + LeftClickRemote (cho vũ khí/trái mới)
    local toolOk = pcall(function() tool:Activate() end)
    if toolOk then table.insert(methods, "Tool") end

    local leftClickRemote = tool:FindFirstChild("LeftClickRemote")
    if leftClickRemote and leftClickRemote:IsA("RemoteEvent") and targetRoot then
        local leftClickOk = pcall(function()
            local direction = targetRoot.Position - char:GetPivot().Position
            if direction.Magnitude > 0 then direction = direction.Unit end
            leftClickRemote:FireServer(direction, 1)
        end)
        if leftClickOk then table.insert(methods, "ToolRemote") end
    end

    -- 4. VirtualUser + VIM Touch/Click: TUYỆT ĐỐI KHÔNG BẮN KHI MENU ĐANG MỞ (kiểm tra cả cờ lẫn Window.Root.Visible!)
    local win = RuntimeEnv.HAOTOOL_WINDOW
    local rootVisible = win and win.Root and win.Root.Visible == true
    local menuIsOpen = (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true) or (rootVisible == true)
    local menuClosedAt = tonumber(RuntimeEnv.HAOTOOL_MENU_CLOSED_AT) or 0
    local menuSafelyHidden = (not menuIsOpen) and ((now - menuClosedAt) >= 0.45)
    local alreadyDamaging = lastConfirmedDamageAt > 0 and (now - lastConfirmedDamageAt) < 0.85
    if menuSafelyHidden and not alreadyDamaging and not virtualTapBusy and (now - lastVirtualTapAt) >= 0.12
        and not userPointerActive and now >= manualPointerPauseUntil
        and not UserInputService:GetFocusedTextBox() then
        virtualTapBusy = true
        lastVirtualTapAt = now
        local needTapFallback = noDamageFor >= 0.35
        task.spawn(function()
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true then
                virtualTapBusy = false
                return
            end
            sendingVirtualAttack = true
            pcall(function()
                local camera = workspace.CurrentCamera
                local cameraCFrame = camera and camera.CFrame or CFrame.new()
                VirtualUser:Button1Down(Vector2.new(0, 0), cameraCFrame)
                task.wait(0.01)
                VirtualUser:Button1Up(Vector2.new(0, 0), cameraCFrame)
            end)
            if needTapFallback and RuntimeEnv.HAOTOOL_MENU_VISIBLE ~= true then
                local camera = workspace.CurrentCamera
                local size = camera and camera.ViewportSize or Vector2.new(800, 600)
                local tx, ty = math.floor(size.X * 0.68), math.floor(size.Y * 0.28)
                pcall(function()
                    if UserInputService.TouchEnabled then
                        VirtualInputManager:SendTouchEvent(1, 0, tx, ty)
                        task.wait(0.015)
                        VirtualInputManager:SendTouchEvent(1, 2, tx, ty)
                    else
                        VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 0)
                        task.wait(0.01)
                        VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 0)
                    end
                end)
            end
            sendingVirtualAttack = false
            virtualTapBusy = false
        end)
        table.insert(methods, needTapFallback and (UserInputService.TouchEnabled and "Touch" or "VIM") or "VU")
    end

    local damageState = lastConfirmedDamageAt > 0 and now - lastConfirmedDamageAt < 1
        and "Damage OK" or string.format("chờ damage %.1fs", noDamageFor)
    lastAttackMethod = damageState .. " • " .. (#methods > 0 and table.concat(methods, "+") or "không có đường đánh")
    return #methods > 0
end-- ====== Auto Skill (dùng Z, X, C, V) ======
local lastSkillTime = 0
function useSkills(_force)
    -- Luôn tôn trọng công tắc "Tự dùng kỹ năng" trong Menu: tắt = chỉ đánh thường M1 kể cả với Boss!
    if not _G.AutoSkill then return end
    if skillSequenceBusy or userPointerActive or os.clock() < manualPointerPauseUntil
        or UserInputService:GetFocusedTextBox() then return end

    local cooldown = math.max(0.5, tonumber(_G.SkillCooldown) or 1.5)
    if os.clock() - lastSkillTime < cooldown then return end
    lastSkillTime = os.clock()
    skillSequenceBusy = true

    task.spawn(function()
        runFeature("Auto Skill", function()
            local keys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V}
            for _, key in ipairs(keys) do
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                if userPointerActive or UserInputService:GetFocusedTextBox() then break end
                VirtualInputManager:SendKeyEvent(true, key, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, key, false, game)
                task.wait(0.12)
            end
        end)
        skillSequenceBusy = false
    end)
end

-- ====== Trang bị vũ khí theo loại ======
equipWeapon = function(weaponType)
    pcall(function()
        local char = Player.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local backpack = Player:FindFirstChild("Backpack")
        if not char or not humanoid then return end

        weaponType = weaponType or _G.SelectWeapon or "Melee"

        -- Nếu nhân vật đã cầm đúng loại vũ khí trên tay (KHÔNG BAO GIỜ chấp nhận trái vật lý!)
        local equipped = char:FindFirstChildOfClass("Tool")
        if equipped and not isPhysicalFruitTool(equipped) then
            local eqName = equipped.Name
            local eqTip = equipped.ToolTip or ""
            local isMatch = false
            if weaponType == "Melee" and (table.find(MeleeNames, eqName) or eqTip == "Melee" or eqName == "Combat" or eqTip:find("Melee") or eqName:lower():find("combat") or eqName:lower():find("style")) then isMatch = true end
            if weaponType == "Sword" and (table.find(SwordNames, eqName) or eqTip == "Sword" or eqTip:find("Sword") or eqName:lower():find("sword")) then isMatch = true end
            if weaponType == "Gun" and (table.find(GunNames, eqName) or eqTip == "Gun" or eqTip:find("Gun") or eqName:lower():find("gun")) then isMatch = true end
            if weaponType == "Blox Fruit" and eqTip == "Blox Fruit" then isMatch = true end
            if isMatch then return end
        elseif equipped and isPhysicalFruitTool(equipped) then
            pcall(function() humanoid:UnequipTools() end)
        end

        -- Tìm trong Backpack vũ khí khớp với loại được chọn (bỏ qua hoàn toàn trái vật lý!)
        if backpack then
            for _, tool in ipairs(backpack:GetChildren()) do
                if tool:IsA("Tool") and not isPhysicalFruitTool(tool) then
                    local tName = tool.Name
                    local tTip = tool.ToolTip or ""
                    local match = false
                    if weaponType == "Melee" and (table.find(MeleeNames, tName) or tTip == "Melee" or tName == "Combat" or tTip:find("Melee") or tName:lower():find("combat") or tName:lower():find("style")) then match = true end
                    if weaponType == "Sword" and (table.find(SwordNames, tName) or tTip == "Sword" or tTip:find("Sword") or tName:lower():find("sword")) then match = true end
                    if weaponType == "Gun" and (table.find(GunNames, tName) or tTip == "Gun" or tTip:find("Gun") or tName:lower():find("gun")) then match = true end
                    if weaponType == "Blox Fruit" and tTip == "Blox Fruit" then match = true end

                    if match then
                        humanoid:EquipTool(tool)
                        if tool.Parent ~= char then tool.Parent = char end
                        return
                    end
                end
            end

            -- Fallback: Cầm Tool đầu tiên KHÔNG PHẢI trái vật lý trong Backpack
            for _, tool in ipairs(backpack:GetChildren()) do
                if tool:IsA("Tool") and not isPhysicalFruitTool(tool) then
                    humanoid:EquipTool(tool)
                    if tool.Parent ~= char then tool.Parent = char end
                    return
                end
            end
        end
    end)
end

-- Chuẩn hóa tên model (có cache O(1), không chạy lại 6 regex mỗi frame gây lag)
local normalizedNameCache = {}
function normalizeMobName(name)
    local key = tostring(name or "")
    local cached = normalizedNameCache[key]
    if cached ~= nil then return cached end
    local normalized = string.lower(key)
    normalized = normalized:gsub("%s*%[lv%.?%s*%d+%]%s*", "")
    normalized = normalized:gsub("%s*%[raid boss%]%s*", "")
    normalized = normalized:gsub("%s*%[boss%]%s*", "")
    normalized = normalized:gsub("^the%s+", "")
    normalized = normalized:gsub("^%s+", ""):gsub("%s+$", "")
    normalized = normalized:gsub("%s+", " ")
    normalizedNameCache[key] = normalized
    return normalized
end

function mobNameMatches(actualName, wantedName)
    if not actualName or not wantedName or wantedName == "" then return false end
    return normalizeMobName(actualName) == normalizeMobName(wantedName)
end


-- ====== Khóa và gom quái có thể hoàn nguyên (tối ưu 0 lag vật lý) ======
local frozenMobStates = setmetatable({}, {__mode = "k"})
local lastSimRadiusAt = 0

local function grantSimulationRadius()
    local now = os.clock()
    if now - lastSimRadiusAt < 0.75 then return end
    lastSimRadiusAt = now
    pcall(function()
        if sethiddenproperty then
            sethiddenproperty(Player, "MaxSimulationRadius", math.huge)
            sethiddenproperty(Player, "SimulationRadius", math.huge)
        elseif setsimulationradius then
            setsimulationradius(math.huge, math.huge)
        end
    end)
end

local function freezeMob(mob)
    if not mob or not mob.Parent then return end
    -- Boss dùng vật lý phía server: tuyệt đối KHÔNG khóa WalkSpeed/ghi đè CFrame của Boss để tránh lệch hitbox thực!
    if isBossEntity(mob) then return end

    local humanoid = mob:FindFirstChildOfClass("Humanoid")
    local rootPart = mob:FindFirstChild("HumanoidRootPart")
    if not humanoid or not rootPart or humanoid.Health <= 0 then return end

    if not frozenMobStates[mob] then
        frozenMobStates[mob] = {
            WalkSpeed = humanoid.WalkSpeed,
            JumpPower = humanoid.JumpPower,
            AutoRotate = humanoid.AutoRotate,
            PlatformStand = humanoid.PlatformStand,
            Anchored = rootPart.Anchored,
            CanCollide = rootPart.CanCollide,
            Size = rootPart.Size,
        }
    end

    if rootPart.CanCollide then rootPart.CanCollide = false end
    rootPart.AssemblyLinearVelocity = Vector3.zero
    rootPart.AssemblyAngularVelocity = Vector3.zero

    -- Chỉ ghi lại Size khi thực sự khác (tránh dựng lại vật lý broadphase mỗi frame gây lag)
    local farmHeight = math.abs(tonumber(_G.FarmHeight) or 24)
    local hitboxLimit = _G.SafetyMode and 22 or 60
    local hitboxSize = math.clamp(tonumber(_G.HitboxSize) or 14, 4, hitboxLimit)
    local verticalSize = math.clamp(farmHeight * 2.5 + 24, hitboxSize, 100)
    local desiredSize = Vector3.new(hitboxSize, verticalSize, hitboxSize)
    if rootPart.Size ~= desiredSize then
        rootPart.Size = desiredSize
    end

    if _G.FreezeTarget then
        if humanoid.WalkSpeed ~= 0 then humanoid.WalkSpeed = 0 end
        if humanoid.JumpPower ~= 0 then humanoid.JumpPower = 0 end
        if humanoid.AutoRotate then humanoid.AutoRotate = false end
        if humanoid.PlatformStand then humanoid.PlatformStand = false end
        if rootPart.Anchored then rootPart.Anchored = false end
    end
end

restoreFrozenMobs = function()
    for mob, state in pairs(frozenMobStates) do
        pcall(function()
            if mob and mob.Parent then
                local humanoid = mob:FindFirstChildOfClass("Humanoid")
                local rootPart = mob:FindFirstChild("HumanoidRootPart")
                if humanoid then
                    humanoid.WalkSpeed = state.WalkSpeed
                    humanoid.JumpPower = state.JumpPower
                    humanoid.AutoRotate = state.AutoRotate
                    humanoid.PlatformStand = state.PlatformStand
                end
                if rootPart then
                    rootPart.CanCollide = state.CanCollide
                    rootPart.Anchored = state.Anchored
                    rootPart.Size = state.Size
                end
            end
        end)
        frozenMobStates[mob] = nil
    end
end

local function bringMobsNear(targetName, centerCFrame, force)
    if not _G.BringMob then return end
    local now = os.clock()
    -- 10 lần/giây đủ giữ quái dính chặt & giảm 60% tải ghi CFrame vật lý trên điện thoại!
    if not force and (now - lastBringRunAt) < 0.10 then return end
    lastBringRunAt = now
    pcall(function()
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return end
        grantSimulationRadius()

        local radiusLimit = _G.SafetyMode and 550 or 1000
        local radius = math.clamp(tonumber(_G.BringRadius) or 420, 50, radiusLimit)
        local primaryName = activeFarmTarget and activeFarmTarget.Name or targetName
        local wantedNorm = normalizeMobName(targetName or primaryName)
        local primaryNorm = normalizeMobName(primaryName)
        local charRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local centerPos = centerCFrame.Position
        local playerPos = charRoot and charRoot.Position or centerPos

        for _, mob in ipairs(enemies:GetChildren()) do
            if isValidAliveMob(mob) and not isBossEntity(mob) then
                local humanoid = mob:FindFirstChildOfClass("Humanoid")
                local rootPart = mob:FindFirstChild("HumanoidRootPart")
                local mobNorm = normalizeMobName(mob.Name)
                local matched = (mob == activeFarmTarget)
                    or (wantedNorm ~= "" and (mobNorm == wantedNorm or mobNorm:find(wantedNorm, 1, true)))
                    or (primaryNorm ~= "" and (mobNorm == primaryNorm or mobNorm:find(primaryNorm, 1, true)))
                if matched and humanoid and rootPart then
                    local distToAnchor = (rootPart.Position - centerPos).Magnitude
                    local distToPlayer = (rootPart.Position - playerPos).Magnitude
                    if distToAnchor <= radius or distToPlayer <= radius or mob == activeFarmTarget then
                        freezeMob(mob)
                        if distToAnchor > 2.5 then
                            rootPart.CFrame = centerCFrame
                            rootPart.AssemblyLinearVelocity = Vector3.zero
                            rootPart.AssemblyAngularVelocity = Vector3.zero
                        end
                    end
                end
            end
        end
    end)
end

function engageTarget(target, targetName, weaponType, forceSkills)
    if not target or not target.Parent then
        clearFarmTarget()
        bringAnchorTarget = nil
        bringAnchorCFrame = nil
        activeBringName = nil
        return false
    end

    checkHaki()

    local humanoid = target:FindFirstChildOfClass("Humanoid")
    local targetRoot = target:FindFirstChild("HumanoidRootPart")
    if not isValidAliveMob(target) or not humanoid or not targetRoot then
        clearFarmTarget()
        bringAnchorTarget = nil
        bringAnchorCFrame = nil
        activeBringName = nil
        return false
    end

    holdFarmTarget(target)

    local isNewTarget = (target ~= bringAnchorTarget or not bringAnchorCFrame)
    if isNewTarget then
        bringAnchorTarget = target
        -- Nếu gom quái đang bật, chọn điểm neo tại vị trí mục tiêu (và luôn đồng bộ nếu quái bị đẩy lệch)
        bringAnchorCFrame = CFrame.new(targetRoot.Position)
    elseif (targetRoot.Position - bringAnchorCFrame.Position).Magnitude > 140 then
        bringAnchorCFrame = CFrame.new(targetRoot.Position)
    end
    activeBringName = targetName or target.Name

    local now = os.clock()
    if isNewTarget or now - lastCombatMaintenance >= 0.12 then
        freezeMob(target)
        bringMobsNear(activeBringName, bringAnchorCFrame, isNewTarget)
        lastPreparedTarget = target
        lastCombatMaintenance = now
    end

    if now - lastEquipCheck >= 0.5 then
        equipWeapon(weaponType or _G.SelectWeapon)
        lastEquipCheck = now
    end

    attack()
    useSkills(forceSkills)
    return true
end

-- Vòng Fast Attack + Gom Quái tối ưu FPS (nhẹ CPU, không spam GC/vật lý)
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if farmState == "attacking" and activeFarmTarget and activeFarmTarget.Parent then
            local targetRoot = activeFarmTarget:FindFirstChild("HumanoidRootPart")
            local targetHum = activeFarmTarget:FindFirstChildOfClass("Humanoid")
            if targetRoot and targetHum and targetHum.Health > 0 then
                if _G.BringMob and bringAnchorCFrame then
                    bringMobsNear(activeBringName or activeFarmTarget.Name, bringAnchorCFrame, false)
                end
                attack()
            end
            task.wait(_G.SafetyMode and 0.06 or 0.045)
        else
            task.wait(0.35)
        end
    end
end)
end)()
-- ====== Lấy quest phù hợp level ======
local function getQuestData(level)
    local questTable
    if WorldSea == 1 then questTable = QuestsSea1
    elseif WorldSea == 2 then questTable = QuestsSea2
    elseif WorldSea == 3 then questTable = QuestsSea3
    else questTable = QuestsSea1
    end

    for _, data in ipairs(questTable) do
        if level >= data.MinLevel and level <= data.MaxLevel then
            return data
        end
    end
    -- Fallback: trả về quest cuối cùng nếu quá level
    return questTable[#questTable]
end

-- ====== Theo dõi trạng thái nhiệm vụ theo thời gian thực (HUD cũ + React HUD Update 30 + Đếm kill / thưởng Beli) ======
local questAcceptedFallbackUntil = 0
local lastAbandonQuestAt = 0

local function getQuestGui()
    local playerGui = Player:FindFirstChild("PlayerGui")
    if not playerGui then return nil end
    local mainGui = playerGui:FindFirstChild("Main")
    return mainGui and mainGui:FindFirstChild("Quest")
end

local function hasClassicQuestGuiVisible()
    local questGui = getQuestGui()
    return questGui ~= nil and questGui.Visible == true
end

local QuestTracker = {}
;(function()
    local activeQuest = nil
    local activeMobNorm = ""
    local requiredKills = 8
    local minRewardBeli = 2500
    local killCount = 0
    local acceptedAt = 0
    local lastSeenBeli = 0
    local completedFlag = false
    local sawReactQuest = false
    local trackedMobs = setmetatable({}, {__mode = "k"})
    local lastReactScanAt = 0
    local cachedReactState = nil -- "active", "done", or nil

    local function isGuiChainVisible(obj)
        local cur = obj
        while cur do
            if cur:IsA("ScreenGui") then
                if not cur.Enabled then return false end
                local ln = string.lower(cur.Name)
                if ln:find("haotool", 1, true) or ln:find("chat", 1, true)
                    or ln:find("topbar", 1, true) or ln:find("touchgui", 1, true)
                    or ln:find("backpack", 1, true) or ln:find("freecam", 1, true) then
                    return false
                end
                return true
            elseif cur:IsA("GuiObject") then
                if not cur.Visible then return false end
            end
            cur = cur.Parent
        end
        return false
    end

    local function scanReactQuestHud(forceRefresh)
        -- Nếu giao diện Quest cổ điển (PlayerGui.Main.Quest) đang tồn tại -> không cần quét GetDescendants toàn bộ PlayerGui (giảm mạnh CPU/RAM!)
        if getQuestGui() ~= nil then
            cachedReactState = nil
            return nil
        end
        local now = os.clock()
        if not forceRefresh and (now - lastReactScanAt) < 1.0 then
            return cachedReactState
        end
        lastReactScanAt = now
        cachedReactState = nil

        local playerGui = Player:FindFirstChild("PlayerGui")
        if not playerGui then return nil end

        local function containerHasQuestHint(container, skipObj)
            if not container then return false end
            for _, sib in ipairs(container:GetChildren()) do
                if sib:IsA("TextLabel") and sib ~= skipObj then
                    local sl = string.lower(tostring(sib.Text or ""))
                    -- Dùng chuỗi không phụ thuộc chữ hoa đầu Unicode ("hiệm vụ", "ục tiêu", "hần thưởng") vì Lua string.lower() không hạ chữ Đ/M/P có dấu!
                    if sl:find("ục tiêu", 1, true) or sl:find("objective", 1, true)
                        or sl:find("quest", 1, true) or sl:find("hiệm vụ", 1, true)
                        or sl:find("hần thưởng", 1, true) or sl:find("reward", 1, true)
                        or (activeMobNorm ~= "" and sl:find(activeMobNorm, 1, true)) then
                        return true
                    end
                end
            end
            return false
        end

        for _, gui in ipairs(playerGui:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled then
                local gLow = string.lower(gui.Name)
                if not gLow:find("haotool", 1, true) and not gLow:find("chat", 1, true)
                    and not gLow:find("topbar", 1, true) and not gLow:find("touchgui", 1, true)
                    and not gLow:find("backpack", 1, true) then
                    for _, desc in ipairs(gui:GetDescendants()) do
                        if desc:IsA("TextLabel") and desc.Visible then
                            local txt = tostring(desc.Text or "")
                            if #txt >= 3 and #txt <= 160 then
                                local low = string.lower(txt)
                                -- Loại bỏ thanh EXP, Cấp độ, Máu, Năng lượng, Beli, Thông thạo
                                local isStatText = low:find("exp", 1, true) or low:find("2x", 1, true)
                                    or low:find("kinh nghiệm", 1, true)
                                    or low:find("cấp ", 1, true) or low:find("level", 1, true)
                                    or low:find("máu", 1, true) or low:find("năng lượng", 1, true)
                                    or low:find("health", 1, true) or low:find("energy", 1, true)
                                    or low:find("mastery", 1, true) or low:find("thông thạo", 1, true)
                                    or low:find("beli", 1, true) or low:find("$", 1, true)
                                if not isStatText then
                                    local curStr, reqStr = txt:match("(%d+)%s*/%s*(%d+)")
                                    local curN = tonumber(curStr)
                                    local reqN = tonumber(reqStr)
                                    if curN and reqN and reqN >= 1 and reqN <= 15 then
                                        -- "ánh bại" khớp cả "Đánh bại" lẫn "đánh bại" (Lua string.lower không đổi Đ -> đ!)
                                        local matchesQuest = (activeMobNorm ~= "" and low:find(activeMobNorm, 1, true) ~= nil)
                                            or low:find("ánh bại", 1, true) ~= nil
                                            or low:find("iêu diệt", 1, true) ~= nil
                                            or low:find("defeat", 1, true) ~= nil
                                            or low:find("kill", 1, true) ~= nil
                                        if not matchesQuest then
                                            matchesQuest = containerHasQuestHint(desc.Parent, desc)
                                                or (desc.Parent and containerHasQuestHint(desc.Parent.Parent, desc))
                                        end
                                        if matchesQuest and isGuiChainVisible(desc) then
                                            sawReactQuest = true
                                            if curN >= reqN then
                                                cachedReactState = "done"
                                            else
                                                cachedReactState = "active"
                                            end
                                            return cachedReactState
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return nil
    end

    function QuestTracker.ScanHudNow()
        return scanReactQuestHud(true)
    end

    function QuestTracker.Reset()
        activeQuest = nil
        activeMobNorm = ""
        killCount = 0
        acceptedAt = 0
        completedFlag = false
        sawReactQuest = false
        cachedReactState = nil
        lastReactScanAt = 0
        table.clear(trackedMobs)
        questAcceptedFallbackUntil = 0
    end

    function QuestTracker.OnAccepted(quest)
        activeQuest = quest
        activeMobNorm = quest and normalizeMobName(quest.MobName) or ""
        requiredKills = (quest and tonumber(quest.KillCount)) or 8
        minRewardBeli = (quest and tonumber(quest.MinReward)) or 3500
        killCount = 0
        acceptedAt = os.clock()
        lastSeenBeli = getPlayerBeli()
        completedFlag = false
        sawReactQuest = false
        cachedReactState = nil
        lastReactScanAt = 0
        table.clear(trackedMobs)
        -- Thời hạn an toàn tối đa 180s (KHÔNG bao giờ ngắt giữa chừng ở 35s!)
        questAcceptedFallbackUntil = acceptedAt + 180
    end

    function QuestTracker.TrackCombatProgress(quest)
        if not activeQuest or completedFlag then return end
        local now = os.clock()

        -- 1. Ghi nhận tất cả quái đúng loại trong vòng đánh AOE gần nhân vật
        local char = Player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local enemies = workspace:FindFirstChild("Enemies")
        if root and enemies and activeMobNorm ~= "" then
            for _, mob in ipairs(enemies:GetChildren()) do
                local nameOk = activeQuest.IsBoss
                    and mobNameMatches(mob.Name, activeQuest.MobName)
                    or (normalizeMobName(mob.Name) == activeMobNorm)
                if not trackedMobs[mob] and nameOk then
                    local mRoot = mob:FindFirstChild("HumanoidRootPart")
                    local mHum = mob:FindFirstChildOfClass("Humanoid")
                    if mRoot and mHum and mHum.Health > 0 and (mRoot.Position - root.Position).Magnitude <= 65 then
                        trackedMobs[mob] = true
                    end
                end
            end
        end

        -- 2. Đếm chính xác từng con vừa chết trong cụm AOE
        for mob in pairs(trackedMobs) do
            local mHum = mob.Parent and mob:FindFirstChildOfClass("Humanoid") or nil
            if (not mob.Parent) or (not mHum) or mHum.Health <= 0 then
                trackedMobs[mob] = nil
                killCount = killCount + 1
            end
        end

        -- Nếu HUD thực tế (cổ điển hoặc React Update 30) đang hiển thị rõ ràng tiến độ (VD: 4/8),
        -- TUYỆT ĐỐI không để bộ đếm fallback kết thúc sớm giữa chừng!
        if hasClassicQuestGuiVisible() or scanReactQuestHud(false) == "active" then
            lastSeenBeli = getPlayerBeli()
            return
        end

        -- 3. Phát hiện thưởng Beli khi trả nhiệm vụ (thưởng quest luôn cao gấp 10–20 lần 1 con quái)
        local curBeli = getPlayerBeli()
        local deltaBeli = curBeli - lastSeenBeli
        lastSeenBeli = curBeli
        if (now - acceptedAt) >= 2.0 and deltaBeli >= minRewardBeli and not _G.AutoFarmChest then
            completedFlag = true
            questAcceptedFallbackUntil = 0
            return
        end

        -- 4. Đủ số quái yêu cầu của nhiệm vụ -> đánh dấu xong ngay để nhận nhiệm vụ kế tiếp!
        if killCount >= requiredKills then
            completedFlag = true
            questAcceptedFallbackUntil = 0
        end
    end

    function QuestTracker.IsActive()
        -- 1. HUD cổ điển (PlayerGui.Main.Quest): chính xác tuyệt đối 100%
        local classicGui = getQuestGui()
        if classicGui then
            if classicGui.Visible then
                return true
            end
            -- Nếu GUI cổ điển tồn tại và đã ẩn đi -> nhiệm vụ vừa xong!
            if activeQuest then
                completedFlag = true
            end
            return false
        end

        -- 2. HUD mới (Update 30 React Quest HUD): kiểm tra trực tiếp nhãn tiến độ (cur/req)
        local reactState = scanReactQuestHud()
        if reactState == "active" then
            return true
        elseif reactState == "done" then
            completedFlag = true
            questAcceptedFallbackUntil = 0
            return false
        elseif sawReactQuest then
            -- Đã từng thấy HUD nhiệm vụ đang chạy, nay vừa biến mất -> vừa hoàn thành nhiệm vụ!
            completedFlag = true
            questAcceptedFallbackUntil = 0
            return false
        end

        -- 3. Fallback khi chưa bắt được nhãn HUD: dựa vào đếm kill AOE + thưởng Beli, KHÔNG cắt ngang giữa chừng!
        if completedFlag or not activeQuest then
            return false
        end
        return os.clock() < questAcceptedFallbackUntil
    end

    function QuestTracker.GetProgressText()
        if not activeQuest then return "" end
        return string.format(" (%d/%d)", math.min(killCount, requiredKills), requiredKills)
    end
end)()

local function hasActiveQuest()
    return QuestTracker.IsActive()
end

local function getActiveQuestText()
    local questGui = getQuestGui()
    if not questGui or not questGui.Visible then return "" end

    local parts = {}
    for _, item in ipairs(questGui:GetDescendants()) do
        if (item:IsA("TextLabel") or item:IsA("TextButton")) and item.Text ~= "" then
            table.insert(parts, string.lower(item.Text))
        end
    end
    return table.concat(parts, " ")
end

local acceptedQuestSignature = nil
local function questSignature(quest)
    if not quest then return "" end
    return tostring(quest.QuestName) .. ":" .. tostring(quest.QuestNumber)
end

local function abandonQuest()
    QuestTracker.Reset()
    runFeature("Bỏ nhiệm vụ cũ", function()
        safeCommF("AbandonQuest")
    end)
end

local lastSubmergedTravel = 0
local lastQuestWarning = 0

local function ensureQuestArea(quest)
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if not rootPart then return false end

    if quest.Travel == "Submerged" then
        if rootPart.Position.Y <= -1000 then
            return true
        end
        if tick() - lastSubmergedTravel < 8 then return false end
        lastSubmergedTravel = tick()

        local arrivedTiki = toTarget(CFrame.new(-16269.704, 25.229, 1373.660))
        if not arrivedTiki then return false end
        task.wait(0.45)

        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local submarineRemote = (net and net:FindFirstChild("RF/SubmarineWorkerSpeak"))
            or (remotes and remotes:FindFirstChild("RF/SubmarineWorkerSpeak"))
            or (net and net:FindFirstChild("SubmarineWorkerSpeak"))
        if submarineRemote then
            pcall(function()
                submarineRemote:InvokeServer("TravelToSubmergedIsland")
            end)
            -- Chờ thực sự xuống tới Đảo Ngầm (Y <= -1000) mới cho phép tiếp tục; nếu chưa xuống được thì trả về false (không bay ngang ra biển!)
            local deadline = os.clock() + 7.5
            while os.clock() < deadline and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                local c = Player.Character
                local r = c and c:FindFirstChild("HumanoidRootPart")
                if r and r.Position.Y <= -1000 then
                    task.wait(0.4)
                    return true
                end
                task.wait(0.25)
            end
            return false
        else
            warn("[HAOTOOL] Không tìm thấy remote đi Submerged Island.")
            return false
        end
    elseif quest.Entrance
        and (rootPart.Position - quest.QuestNpc).Magnitude > 3000 then
        safeCommF("requestEntrance", quest.Entrance)
        task.wait(1)
    end

    return true
end

-- ====== Hệ thống đọc tọa độ bãi quái, NPC, Boss & chống rơi biển theo bản đồ thực tế (Update 30+) ======
local WorldResolver = {}
;(function()
    local spawnCacheByName = {}
    local clusterCacheByName = {}
    local spawnCacheTime = 0
    local cachedCompassPos = nil
    local lastCompassScanAt = -math.huge
    local BOSS_NAME_ALIASES = {
        orbitus = {"orbitus", "fajita"},
        fajita = {"orbitus", "fajita"},
        ["the gorilla king"] = {"the gorilla king", "gorilla king"},
        ["gorilla king"] = {"the gorilla king", "gorilla king"},
        ["hydra leader"] = {"hydra leader", "island empress"},
        ["island empress"] = {"hydra leader", "island empress"},
    }

    function WorldResolver.GetBossAliases(bossName)
        local norm = normalizeMobName(bossName)
        return BOSS_NAME_ALIASES[norm] or {norm}
    end

    function WorldResolver.EnsureSafeAboveWater(pos, isSubmerged, extraY)
        if typeof(pos) ~= "Vector3" then return pos end
        local lift = tonumber(extraY) or 10
        -- Đảo ngầm (Submerged) hoặc đảo cao trên trời/núi (Y >= 40 như Skylands, Upper Yard, Great Tree):
        -- Không cần raycast từ +90 xuống (tránh bắn trúng mây/mái nhà trên Đảo Trời đẩy nhân vật bay lên cao!)
        if isSubmerged or pos.Y >= 40 then
            return Vector3.new(pos.X, pos.Y + lift, pos.Z)
        end
        local minY = math.max(pos.Y + lift, 22)
        local ok, safePos = pcall(function()
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {Player.Character}
            params.IgnoreWater = false
            local origin = Vector3.new(pos.X, pos.Y + 35, pos.Z)
            local hit = Workspace:Raycast(origin, Vector3.new(0, -80, 0), params)
            if hit then
                local isWater = hit.Material == Enum.Material.Water
                if not isWater and hit.Instance then
                    local lname = string.lower(hit.Instance.Name)
                    isWater = (lname == "sea" or lname:find("water", 1, true) ~= nil or lname:find("ocean", 1, true) ~= nil)
                end
                if isWater then
                    return Vector3.new(pos.X, math.max(minY, hit.Position.Y + 24), pos.Z)
                end
                return Vector3.new(pos.X, math.max(pos.Y, hit.Position.Y + lift), pos.Z)
            end
            return Vector3.new(pos.X, minY, pos.Z)
        end)
        return (ok and safePos) or Vector3.new(pos.X, minY, pos.Z)
    end

    function WorldResolver.GetLiveIslandPos(islandName)
        if type(islandName) ~= "string" or islandName == "" then return nil end
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local locations = origin and origin:FindFirstChild("Locations")
        if not locations then return nil end
        local exact = locations:FindFirstChild(islandName)
        if exact and exact:IsA("BasePart") then
            return exact.Position
        end
        local lowWanted = string.lower(islandName)
        for _, loc in ipairs(locations:GetChildren()) do
            if loc:IsA("BasePart") and string.lower(loc.Name):find(lowWanted, 1, true) then
                return loc.Position
            end
        end
        return nil
    end

    local function hasSolidGroundBelow(pos)
        if typeof(pos) ~= "Vector3" then return false, nil end
        local ok, isSolid, hitPos = pcall(function()
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {Player.Character}
            params.IgnoreWater = false
            local origin = Vector3.new(pos.X, pos.Y + 45, pos.Z)
            local hit = Workspace:Raycast(origin, Vector3.new(0, -190, 0), params)
            if not hit then return false, nil end
            if hit.Material == Enum.Material.Water then return false, nil end
            if hit.Instance then
                local lname = string.lower(hit.Instance.Name)
                if lname == "sea" or lname:find("water", 1, true) or lname:find("ocean", 1, true)
                    or lname:find("cloud", 1, true) then
                    return false, nil
                end
            end
            return true, hit.Position
        end)
        return ok and isSolid == true, hitPos
    end

    WorldResolver.HasSolidGroundBelow = hasSolidGroundBelow
    WorldResolver.LastQuestNpcPos = nil

    local function extractSpawnPos(obj)
        if obj:IsA("BasePart") then return obj.Position end
        if obj:IsA("Model") then
            local p = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
            if p then return p.Position end
        end
        return nil
    end

    local function spawnMatchesName(obj, wantedNorm)
        local spNorm = normalizeMobName(obj.Name)
        if spNorm == wantedNorm then return true, true end
        if spNorm ~= "" and spNorm:find(wantedNorm, 1, true) then return true, false end
        for _, attr in ipairs({"Enemy", "MobName", "Monster", "NpcName"}) do
            local ok, v = pcall(function() return obj:GetAttribute(attr) end)
            if ok and type(v) == "string" and v ~= "" then
                local an = normalizeMobName(v)
                if an == wantedNorm then return true, true end
                if an:find(wantedNorm, 1, true) then return true, false end
            end
        end
        return false, false
    end

    local function getLiveSpawnParts(wantedNorm)
        local now = os.clock()
        if (now - spawnCacheTime) > 15 then
            table.clear(spawnCacheByName)
            table.clear(clusterCacheByName)
            spawnCacheTime = now
        end
        local cached = spawnCacheByName[wantedNorm]
        if cached and #cached > 0 then return cached end

        local exactResults, partialResults = {}, {}
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local enemySpawns = origin and origin:FindFirstChild("EnemySpawns")
        if enemySpawns then
            for _, sp in ipairs(enemySpawns:GetChildren()) do
                local pos = extractSpawnPos(sp)
                if pos then
                    local matched, isExact = spawnMatchesName(sp, wantedNorm)
                    if matched then
                        table.insert(isExact and exactResults or partialResults, pos)
                    end
                end
            end
            if #exactResults == 0 and #partialResults == 0 then
                for _, sp in ipairs(enemySpawns:GetDescendants()) do
                    if sp:IsA("BasePart") then
                        local matched, isExact = spawnMatchesName(sp, wantedNorm)
                        if matched then
                            table.insert(isExact and exactResults or partialResults, sp.Position)
                        end
                    end
                end
            end
        end

        local results = #exactResults > 0 and exactResults or partialResults
        if #results > 0 then
            spawnCacheByName[wantedNorm] = results
        end
        return results
    end

    function WorldResolver.GetLiveMobAnchor(mobName, fallbackPos, isSubmerged, islandName, npcRefPos)
        local wantedNorm = normalizeMobName(mobName)
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local myPos = myRoot and myRoot.Position or nil
        local refPos = npcRefPos or WorldResolver.LastQuestNpcPos or myPos or fallbackPos

        -- 1. Ưu tiên cao nhất: quái THẬT đang sống trong workspace.Enemies
        if wantedNorm ~= "" then
            local enemies = workspace:FindFirstChild("Enemies")
            if enemies then
                local bestMobPos, bestMobDist = nil, math.huge
                for _, mob in ipairs(enemies:GetChildren()) do
                    if normalizeMobName(mob.Name) == wantedNorm then
                        local hum = mob:FindFirstChildOfClass("Humanoid")
                        local root = mob:FindFirstChild("HumanoidRootPart")
                        if hum and hum.Health > 0 and root then
                            local d = myPos and (root.Position - myPos).Magnitude or 0
                            if d < bestMobDist then
                                bestMobDist = d
                                bestMobPos = root.Position
                            end
                        end
                    end
                end
                if bestMobPos then return bestMobPos, true end
            end

            -- 2. Đọc điểm spawn thật từ _WorldOrigin.EnemySpawns (chọn TÂM CỤM đông điểm spawn nhất, tránh rìa mây ngoài đảo!)
            local rawSpawns = getLiveSpawnParts(wantedNorm)
            if #rawSpawns > 0 then
                local solidSpawns = {}
                for _, pos in ipairs(rawSpawns) do
                    if isSubmerged or hasSolidGroundBelow(pos) then
                        table.insert(solidSpawns, pos)
                    end
                end
                local pool = #solidSpawns > 0 and solidSpawns or rawSpawns

                -- Lọc cụm nằm gần NPC nhiệm vụ (trong 900 studs) để luôn đúng khu vực đảo hiện tại
                local nearRef = {}
                if refPos then
                    for _, pos in ipairs(pool) do
                        if (pos - refPos).Magnitude <= 900 then
                            table.insert(nearRef, pos)
                        end
                    end
                end
                if #nearRef > 0 then pool = nearRef end

                -- Chọn điểm nằm ở TÂM CỤM (có nhiều điểm spawn cùng loại xung quanh trong 160 studs nhất)
                local bestClusterPos, bestNeighbors, bestRefDist = pool[1], -1, math.huge
                for i = 1, #pool do
                    local p = pool[i]
                    local neighbors = 0
                    for j = 1, #pool do
                        if i ~= j and (pool[j] - p).Magnitude <= 160 then
                            neighbors = neighbors + 1
                        end
                    end
                    local dRef = refPos and (p - refPos).Magnitude or 0
                    if neighbors > bestNeighbors or (neighbors == bestNeighbors and dRef < bestRefDist) then
                        bestNeighbors = neighbors
                        bestRefDist = dRef
                        bestClusterPos = p
                    end
                end
                return bestClusterPos, true
            end
        end

        -- 3. Fallback: chỉ kiểm tra mặt đất khi người chơi ĐÃ ở gần điểm đích (<= 450 studs, map đã stream);
        -- nếu còn ở xa đảo khác (> 450 studs) thì tuyệt đối giữ nguyên fallbackPos để bay đúng tới đảo đích!
        if fallbackPos then
            local nearFallback = myPos and (myPos - fallbackPos).Magnitude <= 450
            if isSubmerged or (not nearFallback) or hasSolidGroundBelow(fallbackPos) then
                return WorldResolver.EnsureSafeAboveWater(fallbackPos, isSubmerged, 10), false
            end
            if refPos and (refPos - fallbackPos).Magnitude > 180 and (refPos - fallbackPos).Magnitude <= 1200 then
                local okRef, groundRef = hasSolidGroundBelow(refPos)
                if okRef and groundRef then
                    return groundRef + Vector3.new(0, 12, 0), false
                end
                return WorldResolver.EnsureSafeAboveWater(refPos, isSubmerged, 12), false
            end
            return WorldResolver.EnsureSafeAboveWater(fallbackPos, isSubmerged, 10), false
        end
        return nil, false
    end

    -- Tách các điểm spawn thật (_WorldOrigin.EnemySpawns) thành từng bãi quái riêng biệt (VD: Port Town có 2 bãi 4 con)
    -- giúp tự chuyển qua bãi 2 ngay khi dọn xong bãi 1 thay vì đứng chờ hồi sinh!
    function WorldResolver.GetMobSpawnClusters(mobName, isSubmerged, refPos)
        local wantedNorm = normalizeMobName(mobName)
        if wantedNorm == "" then return {} end
        local rawSpawns = getLiveSpawnParts(wantedNorm)
        if #rawSpawns == 0 then return {} end
        local cachedClusters = clusterCacheByName[wantedNorm]
        if cachedClusters then return cachedClusters end

        local pool = {}
        for _, pos in ipairs(rawSpawns) do
            local withinIsland = (not refPos) or ((pos - refPos).Magnitude <= 1400)
            if withinIsland then
                table.insert(pool, pos)
            end
        end
        if #pool == 0 then pool = rawSpawns end

        -- Gom nhóm các điểm spawn trong bán kính 150 studs thành 1 tâm bãi (cluster)
        local clusters = {}
        local visited = {}
        for i = 1, #pool do
            if not visited[i] then
                visited[i] = true
                local sumX, sumY, sumZ, count = pool[i].X, pool[i].Y, pool[i].Z, 1
                for j = i + 1, #pool do
                    if not visited[j] and (pool[j] - pool[i]).Magnitude <= 150 then
                        visited[j] = true
                        sumX = sumX + pool[j].X
                        sumY = sumY + pool[j].Y
                        sumZ = sumZ + pool[j].Z
                        count = count + 1
                    end
                end
                local center = Vector3.new(sumX / count, sumY / count, sumZ / count)
                table.insert(clusters, {Pos = center, Count = count})
            end
        end

        -- Gộp 2 cụm nếu tâm quá gần nhau (< 120 studs) và sắp xếp ưu tiên cụm đông quái hơn
        local merged = {}
        for _, c in ipairs(clusters) do
            local dup = false
            for _, m in ipairs(merged) do
                if (c.Pos - m.Pos).Magnitude < 120 then
                    dup = true
                    break
                end
            end
            if not dup then
                table.insert(merged, c)
            end
        end
        table.sort(merged, function(a, b)
            if a.Count ~= b.Count then return a.Count > b.Count end
            if refPos then
                return (a.Pos - refPos).Magnitude < (b.Pos - refPos).Magnitude
            end
            return false
        end)

        local result = {}
        for _, m in ipairs(merged) do
            table.insert(result, m.Pos)
        end
        clusterCacheByName[wantedNorm] = result
        return result
    end

    local NPC_IGNORE_KEYWORDS = {
        "dealer", "shop", "boat", "sword", "fruit", "gacha", "zioles",
        "ability", "remove", "barista", "secret", "set home", "home point",
        "spawn", "luxury", "weapon", "blacksmith", "enhancer", "nerd",
        "tort", "title", "color", "aura", "experienced", "alchemist",
        "arowe", "sick man", "rich man", "mad scientist", "blox fruit",
    }

    local function isIgnoredNonQuestNpc(lowName)
        for _, bad in ipairs(NPC_IGNORE_KEYWORDS) do
            if lowName:find(bad, 1, true) then return true end
        end
        return false
    end

    local function npcHasQuestOverhead(model)
        for _, desc in ipairs(model:GetDescendants()) do
            if desc:IsA("TextLabel") then
                local lt = string.lower(tostring(desc.Text or ""))
                if lt:find("quest", 1, true) or lt:find("hiệm vụ", 1, true)
                    or lt:find("giver", 1, true) or lt == "!" or lt == "?" then
                    return true
                end
            end
        end
        return false
    end

    -- Đọc trực tiếp tọa độ 3D của dấu kim cương xanh (♦ XXXm) la bàn chỉ đường nhiệm vụ của game!
    -- Trong Update 30, dấu ♦ luôn chỉ chính xác 100% vị trí NPC nhiệm vụ thật cho dù đảo có bị dời đi đâu!
    function WorldResolver.GetCompassQuestTargetPos(refY)
        local now = os.clock()
        if (now - lastCompassScanAt) < 3.0 then
            if cachedCompassPos and (not refY or math.abs(cachedCompassPos.Y - refY) <= 1200) then
                return cachedCompassPos
            end
            return nil
        end
        lastCompassScanAt = now

        local function extractPosFromBillboard(gui)
            if not gui or not gui:IsA("BillboardGui") or not gui.Enabled then return nil end
            local hasMeterText = false
            for _, d in ipairs(gui:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible then
                    local t = tostring(d.Text or "")
                    if t:match("^%s*%d+m%s*$") or t:match("%d+m") then
                        hasMeterText = true
                        break
                    end
                end
            end
            if not hasMeterText then return nil end

            local target = gui.Adornee or gui.Parent
            if not target then return nil end
            local pos = nil
            if target:IsA("BasePart") then
                pos = target.Position
            elseif target:IsA("Attachment") then
                pos = target.WorldPosition
            elseif target:IsA("Model") then
                local p = target.PrimaryPart or target:FindFirstChild("HumanoidRootPart") or target:FindFirstChildWhichIsA("BasePart")
                if p then pos = p.Position end
            end
            if not pos then return nil end
            if refY and math.abs(pos.Y - refY) > 1200 then return nil end
            return pos
        end

        local ok, foundPos = pcall(function()
            local playerGui = Player:FindFirstChild("PlayerGui")
            if playerGui then
                for _, desc in ipairs(playerGui:GetDescendants()) do
                    if desc:IsA("BillboardGui") then
                        local p = extractPosFromBillboard(desc)
                        if p then return p end
                    end
                end
            end
            local origin = workspace:FindFirstChild("_WorldOrigin")
            if origin then
                for _, desc in ipairs(origin:GetDescendants()) do
                    if desc:IsA("BillboardGui") then
                        local p = extractPosFromBillboard(desc)
                        if p then return p end
                    end
                end
            end
            for _, child in ipairs(workspace:GetChildren()) do
                if child:IsA("BasePart") then
                    local b = child:FindFirstChildOfClass("BillboardGui")
                    local p = extractPosFromBillboard(b)
                    if p then return p end
                end
            end
            return nil
        end)
        cachedCompassPos = ok and foundPos or nil
        return cachedCompassPos
    end

    local verifiedNpcBySig = {}
    function WorldResolver.RememberVerifiedNpc(sig, model)
        if sig and model and model.Parent then
            verifiedNpcBySig[sig] = model
        end
    end

    function WorldResolver.FindLiveNpcPos(npcName, fallbackPos, isSubmerged, islandName, questSig)
        -- 0. Nếu đã từng nhận quest này thành công ở 1 NPC thật -> dùng lại đúng NPC đó luôn!
        if questSig and verifiedNpcBySig[questSig] and verifiedNpcBySig[questSig].Parent then
            local m = verifiedNpcBySig[questSig]
            local part = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Head") or m.PrimaryPart
            if part then
                return part.Position + Vector3.new(0, 3, 0), true, m
            end
        end

        -- 0.5. ĐỌC TRỰC TIẾP DẤU LA BÀN NHIỆM VỤ (♦ XXXm) CỦA BLOX FRUITS!
        -- Chuẩn 100% vị trí NPC thật trên bản đồ Update 30 (kể cả map cuối Đảo Trời!)
        local compassPos = WorldResolver.GetCompassQuestTargetPos(fallbackPos and fallbackPos.Y or nil)
        if compassPos then
            -- Nếu có model NPC đứng sát dấu la bàn (< 60 studs), trả luôn model đó để cache!
            local npcsF = workspace:FindFirstChild("NPCs")
            local nearModel = nil
            if npcsF then
                local bestD = 60
                for _, obj in ipairs(npcsF:GetChildren()) do
                    if obj:IsA("Model") then
                        local p = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart
                        if p then
                            local d = (p.Position - compassPos).Magnitude
                            if d < bestD then
                                bestD = d
                                nearModel = obj
                            end
                        end
                    end
                end
            end
            return compassPos + Vector3.new(0, 3, 0), true, nearModel
        end

        local wantedLow = type(npcName) == "string" and string.lower(npcName) or ""
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local myPos = myRoot and myRoot.Position or nil
        local refY = fallbackPos and fallbackPos.Y or (myPos and myPos.Y or 0)
        -- Mở rộng bán kính lên 2200 studs (đủ bắt NPC kể cả khi đảo Update 30 bị dời 300m ~ 1050 studs!),
        -- nhưng khóa cùng tầng độ cao (|Y - refY| <= 600) để Đảo Trời không bao giờ nhầm NPC dưới biển!
        local onIsland = myPos and fallbackPos and (myPos - fallbackPos).Magnitude <= 2200 and math.abs(myPos.Y - refY) <= 600
        local anchor = onIsland and myPos or fallbackPos

        local npcsFolder = workspace:FindFirstChild("NPCs")
        local containers = npcsFolder and {npcsFolder, workspace} or {workspace}

        local bestTier1, bestT1Dist, bestT1Model = nil, 2200, nil
        local bestTier2, bestT2Dist, bestT2Model = nil, 2200, nil
        local bestTier3, bestT3Dist, bestT3Model = nil, 1400, nil

        for _, container in ipairs(containers) do
            if container then
                local isNpcFolder = (container == npcsFolder)
                for _, obj in ipairs(container:GetChildren()) do
                    if obj:IsA("Model") and obj ~= char and not Players:GetPlayerFromCharacter(obj) then
                        local part = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart
                        if part and math.abs(part.Position.Y - refY) <= 600 then
                            local low = string.lower(obj.Name)
                            if not isIgnoredNonQuestNpc(low) then
                                local dAnchor = anchor and (part.Position - anchor).Magnitude or 0
                                local dPlayer = myPos and (part.Position - myPos).Magnitude or dAnchor

                                -- Tier 1: Khớp tên NPC nhiệm vụ hoặc từ khóa Quest Giver chuẩn
                                local isNameMatch = (wantedLow ~= "" and (low == wantedLow or low:find(wantedLow, 1, true)))
                                    or low:find("quest", 1, true) or low:find("giver", 1, true)
                                    or low:find("adventurer", 1, true) or low:find("mole", 1, true)
                                    or low:find("sky exp", 1, true) or low:find("royal", 1, true)
                                    or low:find("mayor", 1, true) or low:find("keeper", 1, true)
                                    or low:find("villager", 1, true) or low:find("neptune", 1, true)
                                if isNameMatch and dAnchor < bestT1Dist then
                                    bestT1Dist = dAnchor
                                    bestTier1 = part.Position + Vector3.new(0, 3, 0)
                                    bestT1Model = obj
                                end

                                -- Tier 2: NPC trong workspace.NPCs có chữ Quest / Nhiệm vụ / ! trên đầu
                                if isNpcFolder and dAnchor < bestT2Dist and npcHasQuestOverhead(obj) then
                                    bestT2Dist = dAnchor
                                    bestTier2 = part.Position + Vector3.new(0, 3, 0)
                                    bestT2Model = obj
                                end

                                -- Tier 3: Khi đã ở cùng tầng đảo, lấy NPC gần người chơi nhất trong workspace.NPCs (nằm trên đất liền thật!)
                                if isNpcFolder and onIsland and dPlayer < bestT3Dist
                                    and (isSubmerged or hasSolidGroundBelow(part.Position)) then
                                    bestT3Dist = dPlayer
                                    bestTier3 = part.Position + Vector3.new(0, 3, 0)
                                    bestT3Model = obj
                                end
                            end
                        end
                    end
                end
            end
        end

        if bestTier1 then return bestTier1, true, bestT1Model end
        if bestTier2 then return bestTier2, true, bestT2Model end
        if bestTier3 then return bestTier3, true, bestT3Model end

        -- 4. Fallback: nếu đang ở trên đảo mà tọa độ cũ nằm ngoài khoảng không/rìa mây -> KHÔNG bay ra ngoài!
        if fallbackPos then
            if onIsland and not isSubmerged and not hasSolidGroundBelow(fallbackPos) then
                return myPos, false, nil
            end
            return WorldResolver.EnsureSafeAboveWater(fallbackPos, isSubmerged, 12), false, nil
        end
        if islandName then
            local islandPos = WorldResolver.GetLiveIslandPos(islandName)
            if islandPos then return WorldResolver.EnsureSafeAboveWater(islandPos, isSubmerged, 28), false, nil end
        end
        return nil, false, nil
    end

    -- Tìm CHÍNH XÁC NPC theo tên (hỗ trợ cả string lẫn bảng tên {name1, name2} và giới hạn bán kính maxRange).
    -- TUYỆT ĐỐI không dùng dấu la bàn ♦ hay fallback sang NPC có dấu "?" (tránh nhầm Trevor / King Red Head thành Bartilo ở Café!).
    function WorldResolver.FindExactNamedNpcPos(npcName, fallbackPos, maxRange)
        local wantedList = {}
        if type(npcName) == "string" and npcName ~= "" then
            table.insert(wantedList, string.lower(npcName))
        elseif type(npcName) == "table" then
            for _, n in ipairs(npcName) do
                if type(n) == "string" and n ~= "" then
                    table.insert(wantedList, string.lower(n))
                end
            end
        end
        if #wantedList > 0 then
            local npcsFolder = workspace:FindFirstChild("NPCs")
            local containers = npcsFolder and {npcsFolder, workspace} or {workspace}
            local bestPos, bestDist, bestModel = nil, math.huge, nil
            for _, container in ipairs(containers) do
                if container then
                    for _, obj in ipairs(container:GetChildren()) do
                        if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
                            local low = string.lower(obj.Name)
                            local matched = false
                            for _, wantedLow in ipairs(wantedList) do
                                if low == wantedLow or low:find(wantedLow, 1, true) then
                                    matched = true
                                    break
                                end
                            end
                            if matched then
                                local part = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart
                                if part then
                                    local d = fallbackPos and (part.Position - fallbackPos).Magnitude or 0
                                    if (not maxRange or d <= maxRange) and d < bestDist then
                                        bestDist = d
                                        bestPos = part.Position + Vector3.new(0, 3, 0)
                                        bestModel = obj
                                    end
                                end
                            end
                        end
                    end
                end
            end
            if bestPos then
                return bestPos, true, bestModel
            end
        end
        return fallbackPos, false, nil
    end

    function WorldResolver.GetLiveBossPos(bossName, fallbackPos)
        local aliases = WorldResolver.GetBossAliases(bossName)
        -- 1. Boss đang sống trong workspace.Enemies hoặc đang chờ trong ReplicatedStorage
        for _, container in ipairs({workspace:FindFirstChild("Enemies"), ReplicatedStorage}) do
            if container then
                for _, mob in ipairs(container:GetChildren()) do
                    local mNorm = normalizeMobName(mob.Name)
                    for _, al in ipairs(aliases) do
                        if mNorm == al or mNorm:find(al, 1, true) then
                            local root = mob:FindFirstChild("HumanoidRootPart")
                            if root then return root.Position end
                        end
                    end
                end
            end
        end
        -- 2. Điểm spawn boss trong _WorldOrigin.EnemySpawns
        for _, al in ipairs(aliases) do
            local sp = WorldResolver.GetLiveMobAnchor(al, nil, false, nil)
            if sp then return sp end
        end
        return fallbackPos and WorldResolver.EnsureSafeAboveWater(fallbackPos, false, 14) or nil
    end
end)()

local function startQuest(quest)
    clearFarmTarget()
    if not ensureQuestArea(quest) then return false end

    local isSubmerged = quest.Travel == "Submerged"
    local sig = questSignature(quest)
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")

    local function invokeStartQuestWithFallback()
        safeCommF("StartQuest", quest.QuestName, quest.QuestNumber)
        task.wait(0.45)
        if hasClassicQuestGuiVisible() or QuestTracker.ScanHudNow() == "active" then
            return true
        end
        if type(quest.AltQuestNames) == "table" then
            for _, altName in ipairs(quest.AltQuestNames) do
                if not _G.AutoFarmLevel then return false end
                safeCommF("StartQuest", altName, quest.QuestNumber)
                task.wait(0.4)
                if hasClassicQuestGuiVisible() or QuestTracker.ScanHudNow() == "active" then
                    return true
                end
            end
        end
        -- Dự phòng tự động hậu tố "1" (VD: CandyQuest <-> CandyQuest1) nếu server đổi mã nhiệm vụ
        local qNameStr = tostring(quest.QuestName or "")
        local toggledName = qNameStr:sub(-1) == "1" and qNameStr:sub(1, -2) or (qNameStr .. "1")
        if toggledName ~= "" and toggledName ~= qNameStr then
            safeCommF("StartQuest", toggledName, quest.QuestNumber)
            task.wait(0.4)
            if hasClassicQuestGuiVisible() or QuestTracker.ScanHudNow() == "active" then
                return true
            end
        end
        return false
    end

    -- 1. NHẬN NHIỆM VỤ TỪ XA NGAY TẠI BÃI QUÁI (không cần bay ra khỏi bãi nếu server chấp nhận!)
    local nearIsland = rootPart and (
        (rootPart.Position - quest.QuestNpc).Magnitude <= 1800
        or (rootPart.Position - quest.MobPosition).Magnitude <= 1800
    )
    if nearIsland then
        for _ = 1, 2 do
            if not _G.AutoFarmLevel then return false end
            if hasClassicQuestGuiVisible() or QuestTracker.ScanHudNow() == "active" then
                acceptedQuestSignature = sig
                QuestTracker.OnAccepted(quest)
                return true
            end
            if invokeStartQuestWithFallback() then
                acceptedQuestSignature = sig
                WorldResolver.LastQuestNpcPos = quest.QuestNpc
                QuestTracker.OnAccepted(quest)
                return true
            end
        end
    end

    -- 2. Nếu server yêu cầu đứng gần NPC -> tìm ĐÚNG NPC thật gần nhất trong workspace.NPCs quanh người chơi (KHÔNG bay ra tọa độ cũ ngoài rìa mây!)
    local npcPos, isLiveNpc, npcModel = WorldResolver.FindLiveNpcPos(quest.NpcName, quest.QuestNpc, isSubmerged, quest.Island, sig)
    if not npcPos then return false end

    if not rootPart or (rootPart.Position - npcPos).Magnitude > 18 then
        if not toTarget(CFrame.new(npcPos)) then return false end
    end
    if not _G.AutoFarmLevel then return false end

    if not isLiveNpc then
        local liveNpcAfter, foundAfter, modelAfter = WorldResolver.FindLiveNpcPos(quest.NpcName, quest.QuestNpc, isSubmerged, quest.Island, sig)
        if foundAfter and liveNpcAfter and (liveNpcAfter - npcPos).Magnitude > 25 and (liveNpcAfter - npcPos).Magnitude < 2200 then
            npcPos = liveNpcAfter
            npcModel = modelAfter
            toTarget(CFrame.new(npcPos))
        end
    end
    WorldResolver.LastQuestNpcPos = npcPos

    char = Player.Character
    rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if not rootPart or (rootPart.Position - npcPos).Magnitude > 85 then
        return false
    end

    for _ = 1, 2 do
        if not _G.AutoFarmLevel then return false end
        if hasClassicQuestGuiVisible() or QuestTracker.ScanHudNow() == "active" then
            acceptedQuestSignature = sig
            if npcModel then WorldResolver.RememberVerifiedNpc(sig, npcModel) end
            QuestTracker.OnAccepted(quest)
            return true
        end

        if invokeStartQuestWithFallback() then
            acceptedQuestSignature = sig
            if npcModel then WorldResolver.RememberVerifiedNpc(sig, npcModel) end
            QuestTracker.OnAccepted(quest)
            return true
        end
    end

    acceptedQuestSignature = sig
    QuestTracker.OnAccepted(quest)
    return true
end

-- ====== Tìm quái theo tên (gần nhất) ======
local function getFruitHandle(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj end

    local handle = obj:FindFirstChild("Handle", true)
    if handle and handle:IsA("BasePart") then return handle end
    if obj:IsA("Model") and obj.PrimaryPart then return obj.PrimaryPart end

    local part = obj:FindFirstChildWhichIsA("BasePart", true)
    return part
end

local FRUIT_IGNORE_KEYWORDS = {
    "dealer", "shop", "npc", "tree", "stand", "basket", "barrel", "crate",
    "bush", "table", "sign", "boat", "ship", "statue", "pillar", "rock",
    "island", "building", "house", "wall", "door", "colosseum", "arena",
}

local function hasVisibleFruitPart(obj, handle)
    if handle and handle:IsA("BasePart") and handle.Transparency < 0.98 then
        return true
    end
    for _, d in ipairs(obj:GetDescendants()) do
        if d:IsA("BasePart") and d.Transparency < 0.98 then
            return true
        end
    end
    return false
end

local function isFruitObject(obj)
    if not obj or not obj.Parent or not obj:IsDescendantOf(workspace) then return false end
    if not (obj:IsA("Tool") or obj:IsA("Model")) then return false end
    -- Loại trừ trái đang cầm trên tay người chơi khác hoặc NPC có Humanoid
    if obj:FindFirstChildOfClass("Humanoid") or obj.Parent:FindFirstChildOfClass("Humanoid") then return false end
    -- Loại trừ hoàn toàn các vật trang trí nằm trong workspace.Map
    local mapFolder = workspace:FindFirstChild("Map")
    if mapFolder and obj:IsDescendantOf(mapFolder) then return false end

    local lowerName = string.lower(obj.Name)
    for _, bad in ipairs(FRUIT_IGNORE_KEYWORDS) do
        if lowerName:find(bad, 1, true) then return false end
    end

    local hasEatRemote = obj:FindFirstChild("EatRemote") ~= nil
    local hasFruitName = hasEatRemote
        or string.find(lowerName, "fruit", 1, true) ~= nil
        or string.find(lowerName, "trái", 1, true) ~= nil
    if not hasFruitName then return false end

    local handle = getFruitHandle(obj)
    if not handle or not handle:IsDescendantOf(workspace) then return false end
    if not hasVisibleFruitPart(obj, handle) then return false end

    -- Tool rơi trực tiếp trong workspace (hoặc có EatRemote) là trái thật
    if obj:IsA("Tool") or hasEatRemote then
        return true
    end
    -- Model trái spawn tự nhiên của Blox Fruits (VD: Model tên "Fruit " chứa Handle/Fruit + TouchTransmitter/ProximityPrompt)
    if obj:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
        or obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil then
        return true
    end
    -- Hỗ trợ StreamingEnabled: Model spawn trực tiếp dưới workspace mang tên "Fruit " / "*Fruit" có Handle thật
    local trimmed = lowerName:gsub("^%s+", ""):gsub("%s+$", "")
    if (trimmed == "fruit" or trimmed:sub(-5) == "fruit") and obj:FindFirstChild("Handle") then
        return true
    end
    return false
end

local ignoredFruits = setmetatable({}, {__mode = "k"})
local function getSpawnedFruits(includeIgnored)
    local fruits, seen = {}, {}
    local function addFrom(container, recursive)
        if not container then return end
        local objects = recursive and container:GetDescendants() or container:GetChildren()
        for _, obj in ipairs(objects) do
            if isFruitObject(obj) and not seen[obj] and (includeIgnored or not ignoredFruits[obj]) then
                seen[obj] = true
                table.insert(fruits, obj)
            end
        end
    end

    addFrom(workspace, false)
    for _, folderName in ipairs({"Fruit", "Fruits", "SpawnedFruits"}) do
        addFrom(workspace:FindFirstChild(folderName), true)
    end
    return fruits
end

local function findNearestFruit()
    local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    local closest, closestDistance = nil, math.huge
    for _, fruit in ipairs(getSpawnedFruits(false)) do
        local handle = getFruitHandle(fruit)
        if handle then
            local distance = rootPart and (handle.Position - rootPart.Position).Magnitude or 0
            if distance < closestDistance then
                closest, closestDistance = fruit, distance
            end
        end
    end
    return closest, closestDistance
end

local function touchFruit(fruit)
    local handle = getFruitHandle(fruit)
    local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    if not handle or not rootPart then return false end

    -- Thu thập tất cả BasePart có TouchInterest bên trong trái (hỗ trợ cả Tool lẫn Model rơi)
    local touchParts = {}
    if handle:IsA("BasePart") then table.insert(touchParts, handle) end
    if fruit:IsA("Model") or fruit:IsA("Tool") then
        for _, desc in ipairs(fruit:GetDescendants()) do
            if desc:IsA("BasePart") and desc ~= handle and desc:FindFirstChildOfClass("TouchTransmitter") then
                table.insert(touchParts, desc)
            end
        end
    end

    local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
        or (type(_G.firetouchinterest) == "function" and _G.firetouchinterest)
    local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
        or (type(_G.fireproximityprompt) == "function" and _G.fireproximityprompt)
    local pp = fruit:FindFirstChildWhichIsA("ProximityPrompt", true)

    for attempt = 1, 3 do
        if not fruit.Parent or not getFruitHandle(fruit) then return true end
        local lift = attempt == 2 and 1.2 or 0
        rootPart.CFrame = handle.CFrame * CFrame.new(0, lift, 0)
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
        if pp and pp.Parent and type(promptFn) == "function" then
            pcall(function() promptFn(pp) end)
        end
        if type(touchFn) == "function" then
            runFeature("Nhặt trái", function()
                for _, part in ipairs(touchParts) do
                    if part and part.Parent then
                        touchFn(rootPart, part, 0)
                        task.wait(0.05)
                        touchFn(rootPart, part, 1)
                    end
                end
            end)
        end
        task.wait(0.16)
    end
    return not fruit.Parent or getFruitHandle(fruit) == nil
end

-- Khi đang ở dưới biển, nổi thẳng lên rồi ghé bờ trước khi bay tới trái trên đất.
local moveToFruitSafely
do
local WATER_SAMPLE_OFFSETS = {
    Vector2.new(0, 0),
    Vector2.new(12, 0), Vector2.new(-12, 0),
    Vector2.new(0, 12), Vector2.new(0, -12),
    Vector2.new(28, 0), Vector2.new(-28, 0),
    Vector2.new(0, 28), Vector2.new(0, -28),
}
local SHORE_SEARCH_RADII = {24, 50, 90, 150, 240, 360, 520, 750, 1050, 1400}

local function rayResultIsWater(result)
    if not result then return false end
    if result.Material == Enum.Material.Water then return true end
    local instanceName = result.Instance and string.lower(result.Instance.Name) or ""
    return instanceName == "sea"
        or string.find(instanceName, "water", 1, true) ~= nil
        or string.find(instanceName, "ocean", 1, true) ~= nil
end

local function detectWaterSurfaceY(position, fruit)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {Player.Character, fruit}
    params.IgnoreWater = false
    local originY = math.max(position.Y + 500, 4000)

    for _, offset in ipairs(WATER_SAMPLE_OFFSETS) do
        local origin = Vector3.new(position.X + offset.X, originY, position.Z + offset.Y)
        local result = Workspace:Raycast(origin, Vector3.new(0, -8000, 0), params)
        if rayResultIsWater(result) then
            return result.Position.Y
        end
    end
    return nil
end

local function characterIsUnderwater(rootPart, humanoid, fruit)
    if not rootPart or not humanoid then return false, nil end
    local swimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming
    local surfaceY = detectWaterSurfaceY(rootPart.Position, fruit)
    if surfaceY then
        return swimming or rootPart.Position.Y < surfaceY - 2, surfaceY
    end
    if swimming then
        -- Blox Fruits thường đặt mặt biển gần Y=0; cộng thêm độ cao để hỗ trợ hồ ở vị trí cao.
        return true, math.max(0, rootPart.Position.Y + 35)
    end
    return false, nil
end

local function validShoreHit(result, surfaceY)
    if not result or rayResultIsWater(result) then return false end
    if result.Position.Y < surfaceY + 1 or result.Normal.Y < 0.35 then return false end
    local instance = result.Instance
    return instance and (instance:IsA("Terrain") or instance.CanCollide == true)
end

local function findNearestShoreCFrame(position, surfaceY)
    local params = RaycastParams.new()
    local map = Workspace:FindFirstChild("Map")
    local terrain = Workspace:FindFirstChildOfClass("Terrain")
    local include = {}
    if map then table.insert(include, map) end
    if terrain then table.insert(include, terrain) end
    if #include == 0 then return nil end
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = include
    params.IgnoreWater = true

    local bestPosition, bestScore = nil, math.huge
    local originY = surfaceY + 2500
    for ringIndex, radius in ipairs(SHORE_SEARCH_RADII) do
        local angleOffset = ringIndex % 2 == 0 and math.pi / 16 or 0
        for step = 0, 15 do
            local angle = angleOffset + step * math.pi / 8
            local x = position.X + math.cos(angle) * radius
            local z = position.Z + math.sin(angle) * radius
            local origin = Vector3.new(x, originY, z)
            local result = Workspace:Raycast(origin, Vector3.new(0, -5000, 0), params)
            if validShoreHit(result, surfaceY) then
                local score = radius + math.abs(result.Position.Y - surfaceY) * 0.05
                if score < bestScore then
                    bestScore = score
                    bestPosition = result.Position + Vector3.new(0, 6, 0)
                end
            end
        end
        if bestPosition then break end
    end
    return bestPosition and CFrame.new(bestPosition) or nil
end

local function fruitTravelIsActive(fruit, manual)
    if not fruit or not fruit.Parent or not getFruitHandle(fruit) then return false end
    if manual then return true end
    return _G.AutoCollectFruit and activeFruitTarget == fruit and modeCanMove("fruit")
end

moveToFruitSafely = function(fruit, manual, statusCallback)
    local handle = getFruitHandle(fruit)
    local character = Player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not handle or not rootPart or not humanoid then return false end

    local function report(message)
        if type(statusCallback) == "function" then
            pcall(statusCallback, message)
        end
    end
    local function travel(targetCFrame)
        if not fruitTravelIsActive(fruit, manual) then return false end
        if manual then return manualTeleportTo(targetCFrame) end
        return toTarget(targetCFrame)
    end

    -- Nếu đang ở trong Đảo Ngầm (Submerged Island, Y < -1000) -> KHÔNG bơi thẳng lên xuyên trần hang!
    -- Để toTarget() tự thoát Đảo Ngầm an toàn qua TravelToTikiOutpost / cổng Castle on the Sea rồi bay tới trái.
    if rootPart.Position.Y >= -1000 then
        local underwater, surfaceY = characterIsUnderwater(rootPart, humanoid, fruit)
        local fruitIsAboveWater = surfaceY and handle.Position.Y > surfaceY + 2
        if underwater and fruitIsAboveWater then
            report("Đang nổi thẳng lên mặt nước trước khi tới " .. fruit.Name)
            local surfacePoint = CFrame.new(rootPart.Position.X, surfaceY + 12, rootPart.Position.Z)
            if not travel(surfacePoint) then return false end
            task.wait(0.15)
            if not fruitTravelIsActive(fruit, manual) then return false end

            rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not rootPart then return false end
            local shorePoint = findNearestShoreCFrame(rootPart.Position, surfaceY)
            if shorePoint then
                report("Đang lên bờ trước khi tới " .. fruit.Name)
                if not travel(shorePoint) then return false end
                task.wait(0.12)
            else
                report("Đã lên mặt nước; không tìm thấy bờ gần nên tiếp tục trên mặt nước")
            end
        end
    end

    if not fruitTravelIsActive(fruit, manual) then return false end
    handle = getFruitHandle(fruit)
    if not handle then return false end
    report("Đang di chuyển tới " .. fruit.Name)
    return travel(handle.CFrame * CFrame.new(0, 2, 0))
end
end

local function findMob(mobName, useNearest, anchorPos)
    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if not enemiesFolder then return nil end
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    local refPos = rootPart and rootPart.Position or anchorPos
    local wantedNorm = normalizeMobName(mobName)

    local exactBest, exactDist = nil, math.huge
    local partialBest, partialDist = nil, math.huge

    local ghostTable = RuntimeEnv.HAOTOOL_GHOST_MOBS
    local now = os.clock()
    for _, mob in ipairs(enemiesFolder:GetChildren()) do
        local ghostUntil = ghostTable and ghostTable[mob]
        local hum = mob:FindFirstChildOfClass("Humanoid")
        local mobRoot = mob:FindFirstChild("HumanoidRootPart")
        local okState, st = false, nil
        if hum then okState, st = pcall(function() return hum:GetState() end) end
        local head = mob:FindFirstChild("Head")
        local torso = mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Torso")
        local corpseBroken = (okState and st == Enum.HumanoidStateType.Dead)
            or (head and head:IsA("BasePart") and (head.Transparency >= 0.95 or (mobRoot and (head.Position - mobRoot.Position).Magnitude >= 16)))
            or (torso and torso:IsA("BasePart") and torso.Transparency >= 0.95)
        if (not ghostUntil or now >= ghostUntil) and hum and hum.Health > 0 and mobRoot and not corpseBroken then
            local dist = refPos and (mobRoot.Position - refPos).Magnitude or 0
            if useNearest or wantedNorm == "" then
                if dist < exactDist then
                    exactDist = dist
                    exactBest = mob
                end
            else
                -- Luôn khớp ĐÚNG tên quái nhiệm vụ (KHÔNG dùng ngược wantedNorm:find(mobNorm) kẻo "Snow Bandit" khớp nhầm "Bandit" ở Đảo Khởi Đầu!)
                local mobNorm = normalizeMobName(mob.Name)
                local dAnchor = anchorPos and (mobRoot.Position - anchorPos).Magnitude or 0
                if mobNorm == wantedNorm then
                    local score = dist + dAnchor * 0.25
                    if score < exactDist then
                        exactDist = score
                        exactBest = mob
                    end
                elseif mobNorm:find(wantedNorm, 1, true) and (not anchorPos or dAnchor <= 1400) then
                    if dist < partialDist then
                        partialDist = dist
                        partialBest = mob
                    end
                end
            end
        end
    end
    return exactBest or partialBest
end

-- ====== Tìm boss (hỗ trợ cả alias tên mới/cũ như Orbitus <-> Fajita và quét ReplicatedStorage khi StreamingEnabled) ======
findBoss = function(bossName, includeReplicated)
    local aliases = WorldResolver.GetBossAliases(bossName)
    local ghostTable = RuntimeEnv.HAOTOOL_GHOST_MOBS
    local now = os.clock()

    local function matchesAlias(mob)
        if mobNameMatches(mob.Name, bossName) then
            return true
        end
        local mNorm = normalizeMobName(mob.Name)
        for _, al in ipairs(aliases) do
            if mNorm == al or mNorm:find(al, 1, true) then
                return true
            end
        end
        return false
    end

    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in pairs(enemies:GetChildren()) do
            local ghostUntil = ghostTable and ghostTable[mob]
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local root = mob:FindFirstChild("HumanoidRootPart")
            local okState, st = false, nil
            if hum then okState, st = pcall(function() return hum:GetState() end) end
            if (not ghostUntil or now >= ghostUntil) and hum and hum.Health > 0 and root and not (okState and st == Enum.HumanoidStateType.Dead) then
                if matchesAlias(mob) then
                    return mob
                end
            end
        end
    end

    if includeReplicated then
        for _, mob in ipairs(ReplicatedStorage:GetChildren()) do
            if mob:IsA("Model") then
                local ghostUntil = ghostTable and ghostTable[mob]
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local root = mob:FindFirstChild("HumanoidRootPart")
                if (not ghostUntil or now >= ghostUntil) and root and (not hum or hum.Health > 0) then
                    if matchesAlias(mob) then
                        return mob
                    end
                end
            end
        end
    end
    return nil
end

-- ====== Lấy danh sách quái hiện có ======
local function getEnemyList()
    local enemies = {}
    pcall(function()
        if workspace:FindFirstChild("Enemies") then
            for _, mob in pairs(workspace.Enemies:GetChildren()) do
                if mob:FindFirstChild("Humanoid") and not table.find(enemies, mob.Name) then
                    table.insert(enemies, mob.Name)
                end
            end
        end
    end)
    if #enemies == 0 then
        return {"(Không có quái)"}
    end
    table.sort(enemies)
    return enemies
end

-- ====== Lấy danh sách boss theo Sea ======
local function getBossList()
    local bosses, known = {}, {}
    local bossTable = WorldSea == 1 and BossesSea1
        or WorldSea == 2 and BossesSea2 or BossesSea3

    local function addBoss(name)
        local clean = normalizeMobName(name)
        if clean ~= "" and not known[clean] then
            known[clean] = true
            -- gsub trả về 2 giá trị; ngoặc ép còn 1 giá trị cho table.insert.
            table.insert(bosses, (clean:gsub("(%a)([%w']*)", function(a, b)
                return string.upper(a) .. b
            end)))
        end
    end

    for _, boss in ipairs(bossTable) do addBoss(boss.Name) end
    local containers = {workspace:FindFirstChild("Enemies"), ReplicatedStorage:FindFirstChild("Enemies"), ReplicatedStorage}
    for _, container in ipairs(containers) do
        if container then
            for _, mob in ipairs(container:GetChildren()) do
                local lowerName = string.lower(mob.Name)
                if string.find(lowerName, "[boss]", 1, true)
                    or string.find(lowerName, "[raid boss]", 1, true) then
                    addBoss(mob.Name)
                end
            end
        end
    end
    table.sort(bosses)
    return bosses
end

-- ====== Tìm boss data theo tên ======
local function getBossData(bossName)
    local tables = {BossesSea1, BossesSea2, BossesSea3}
    local idx = math.clamp(WorldSea, 1, 3)
    for _, b in ipairs(tables[idx]) do
        if mobNameMatches(b.Name, bossName) then return b end
    end
    return nil
end

local function getBossStatusList(bossNames)
    local labels, labelToName, nameToLabel = {}, {}, {}
    local aliveNames = {}

    for _, bossName in ipairs(bossNames or getBossList()) do
        local boss = findBoss(bossName)
        local label
        if boss then
            label = "🟢 " .. bossName .. " — Đang xuất hiện"
            table.insert(aliveNames, bossName)
        else
            label = "⚫ " .. bossName .. " — Chưa xuất hiện"
        end
        table.insert(labels, label)
        labelToName[label] = bossName
        nameToLabel[bossName] = label
    end

    local summary = "Đang xuất hiện: " .. #aliveNames .. "/" .. #labels
    if #aliveNames > 0 then
        summary = summary .. "\n🟢 " .. table.concat(aliveNames, ", ")
    else
        summary = summary .. "\nHiện chưa có Trùm nào trong máy chủ."
    end
    return labels, labelToName, nameToLabel, summary, table.concat(labels, "\n")
end

-- ====== Chuyển máy chủ ổn định (ưu tiên __ServerBrowser nội bộ Blox Fruits -> dự phòng API Roblox + tự thử lại nếu đầy) ======
local serverHopBusy = false
local function serverHop(preferLowPopulation, wantedMaximum)
    if serverHopBusy then return false, "Hệ thống đang tìm máy chủ, vui lòng chờ giây lát..." end
    serverHopBusy = true

    local targetPlaceId = getCurrentSeaPlaceId()

    local function fetchUrlSafe(url)
        local okGet, body = pcall(function() return game:HttpGet(url, true) end)
        if okGet and type(body) == "string" and #body > 2 then
            return true, body
        end
        local reqFn = (type(http_request) == "function" and http_request)
            or (type(request) == "function" and request)
            or (getgenv and (type(getgenv().http_request) == "function" and getgenv().http_request or type(getgenv().request) == "function" and getgenv().request))
            or (syn and type(syn.request) == "function" and syn.request)
        if type(reqFn) == "function" then
            local okReq, resp = pcall(function()
                return reqFn({Url = url, Method = "GET"})
            end)
            if okReq and type(resp) == "table" and type(resp.Body) == "string" and #resp.Body > 2 then
                local code = tonumber(resp.StatusCode) or 200
                if code >= 200 and code < 300 then
                    return true, resp.Body
                end
                return false, "HTTP " .. tostring(code)
            end
        end
        return false, tostring(body or "Không tải được danh sách máy chủ")
    end

    local ok, result = pcall(function()
        local available, visitedFallback = {}, {}
        local seenIds = {}
        local visited = RuntimeEnv.HAOTOOL_VISITED_SERVERS or {}
        RuntimeEnv.HAOTOOL_VISITED_SERVERS = visited

        local function addServerCandidate(jobId, playing, maxPlayers, ping)
            if type(jobId) ~= "string" or jobId == "" or jobId == game.JobId or seenIds[jobId] then return end
            local p = tonumber(playing)
            local m = tonumber(maxPlayers) or 12
            if not p or p < 1 or p >= m then return end
            seenIds[jobId] = true
            local entry = {id = jobId, playing = p, maxPlayers = m, ping = tonumber(ping) or 9999}
            table.insert(visited[jobId] and visitedFallback or available, entry)
        end

        -- TẦNG 1: Dùng __ServerBrowser gốc của Blox Fruits (0 lỗi HTTP 429, tương thích 100% Roblox VNG & Sea 2/3!)
        local serverBrowser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
        if serverBrowser and serverBrowser:IsA("RemoteFunction") then
            for page = 1, 6 do
                local okPage, pageData = pcall(function()
                    return serverBrowser:InvokeServer(page)
                end)
                if okPage and type(pageData) == "table" then
                    local pageCount = 0
                    for jobId, info in pairs(pageData) do
                        pageCount = pageCount + 1
                        if type(info) == "table" then
                            local resolvedId = type(jobId) == "string" and jobId or (info.Job or info.JobId or info.id)
                            addServerCandidate(
                                resolvedId,
                                info.Count or info.Players or info.playing,
                                info.MaxPlayers or info.maxPlayers or 12,
                                info.Ping or info.ping
                            )
                        end
                    end
                    if pageCount == 0 or #available >= 18 then break end
                else
                    break
                end
                task.wait(0.1)
            end
        end

        -- TẦNG 2 (Dự phòng): API công khai của Roblox với excludeFullGames=true & chống crash HTTP 429 / nil playing
        local lastHttpErr = nil
        if #available == 0 and #visitedFallback == 0 then
            local cursor = nil
            local sortOrder = preferLowPopulation and "Asc" or "Desc"
            for page = 1, 2 do
                local url = "https://games.roblox.com/v1/games/" .. tostring(targetPlaceId)
                    .. "/servers/Public?sortOrder=" .. sortOrder .. "&limit=100&excludeFullGames=true"
                if cursor and cursor ~= "" then
                    url = url .. "&cursor=" .. HttpService:UrlEncode(cursor)
                end

                local okHttp, bodyOrErr = fetchUrlSafe(url)
                if not okHttp then
                    lastHttpErr = bodyOrErr
                    break
                end
                local okJson, data = pcall(function() return HttpService:JSONDecode(bodyOrErr) end)
                if okJson and type(data) == "table" then
                    if type(data.errors) == "table" and data.errors[1] then
                        lastHttpErr = tostring(data.errors[1].message or data.errors[1].code or "API Error")
                        break
                    end
                    if type(data.data) == "table" then
                        for _, server in ipairs(data.data) do
                            if type(server) == "table" then
                                addServerCandidate(server.id, server.playing, server.maxPlayers, server.ping)
                            end
                        end
                        cursor = data.nextPageCursor
                        if not cursor or cursor == "" or #available >= 12 then break end
                    else
                        break
                    end
                else
                    lastHttpErr = "Phản hồi JSON danh sách server không hợp lệ"
                    break
                end
                if page < 2 then task.wait(0.35) end
            end
        end

        local candidates = #available > 0 and available or visitedFallback
        if #candidates == 0 then
            -- TẦNG 3 (Dự phòng cuối cho Đổi máy chủ ngẫu nhiên): để Roblox tự ghép server khác khi bị giới hạn API
            if not preferLowPopulation then
                saveTeleportState()
                local fallbackFailed, fallbackErr = false, nil
                local fbConn = nil
                pcall(function()
                    fbConn = trackConnection(TeleportService.TeleportInitFailed:Connect(function(plr, tpResult, errMsg)
                        if plr == Player and tpResult ~= Enum.TeleportResult.IsTeleporting then
                            fallbackFailed = true
                            fallbackErr = tostring((errMsg and errMsg ~= "" and errMsg) or tpResult or "TeleportInitFailed")
                        end
                    end))
                end)
                local okFb, callErr = pcall(function()
                    TeleportService:Teleport(targetPlaceId, Player)
                end)
                if not okFb then
                    fallbackFailed = true
                    fallbackErr = tostring(callErr)
                else
                    local fbEnd = os.clock() + 2.5
                    while os.clock() < fbEnd and not fallbackFailed and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                        task.wait(0.2)
                    end
                end
                if fbConn then pcall(function() fbConn:Disconnect() end) end
                if not fallbackFailed then
                    return { id = "auto", playing = 0, maxPlayers = 12, fallbackAuto = true }
                end
                error("Không lấy được danh sách server & ghép ngẫu nhiên thất bại (" .. tostring(fallbackErr or lastHttpErr or "Lỗi kết nối") .. ").")
            end
            error("Không lấy được máy chủ ít người tại Biển " .. tostring(WorldSea) .. (lastHttpErr and (" (" .. tostring(lastHttpErr) .. ")") or "."))
        end

        table.sort(candidates, function(a, b)
            -- Ưu tiên máy chủ còn ít nhất 2 chỗ trống để tránh vừa nhảy qua thì bị đầy (Lỗi 772)
            local aRoomy = (a.maxPlayers - a.playing) >= 2
            local bRoomy = (b.maxPlayers - b.playing) >= 2
            if aRoomy ~= bRoomy then return aRoomy end
            if a.playing == b.playing then
                return a.ping < b.ping
            end
            return a.playing < b.playing
        end)

        -- Lập danh sách tối đa 3 máy chủ ứng viên để tự động thử tiếp nếu máy đầu tiên bị đầy/từ chối!
        local pickQueue = {}
        local pickedSet = {}
        local function enqueueServer(s)
            if s and not pickedSet[s.id] then
                pickedSet[s.id] = true
                table.insert(pickQueue, s)
            end
        end

        if preferLowPopulation then
            local maximum = math.clamp(tonumber(wantedMaximum) or 5, 1, 12)
            for _, server in ipairs(candidates) do
                if server.playing <= maximum then
                    enqueueServer(server)
                    if #pickQueue >= 3 then break end
                end
            end
            for _, server in ipairs(candidates) do
                enqueueServer(server)
                if #pickQueue >= 3 then break end
            end
        else
            local poolSize = math.min(#candidates, 25)
            for _ = 1, 6 do
                if #pickQueue >= 3 then break end
                enqueueServer(candidates[math.random(1, poolSize)])
            end
            for _, server in ipairs(candidates) do
                enqueueServer(server)
                if #pickQueue >= 3 then break end
            end
        end

        -- Thực thi dịch chuyển (ưu tiên __ServerBrowser("teleport", id) -> dự phòng TeleportToPlaceInstance chỉ khi chưa bắt đầu dịch chuyển)
        saveTeleportState()
        local lastFailReason = nil
        for attempt, chosen in ipairs(pickQueue) do
            visited[chosen.id] = true
            local failedThisTry = false
            local tpStarted = false
            local failConn, stateConn = nil, nil
            pcall(function()
                stateConn = trackConnection(Player.OnTeleport:Connect(function(tpState)
                    if tpState == Enum.TeleportState.Started
                        or tpState == Enum.TeleportState.InProgress
                        or tpState == Enum.TeleportState.WaitingForServer then
                        tpStarted = true
                    elseif tpState == Enum.TeleportState.Failed then
                        failedThisTry = true
                        lastFailReason = lastFailReason or "TeleportState.Failed"
                    end
                end))
            end)
            pcall(function()
                failConn = trackConnection(TeleportService.TeleportInitFailed:Connect(function(plr, tpResult, errMsg)
                    if plr ~= Player then return end
                    if tpResult == Enum.TeleportResult.IsTeleporting then
                        tpStarted = true
                        return
                    end
                    failedThisTry = true
                    lastFailReason = tostring((errMsg and errMsg ~= "" and errMsg) or tpResult or "TeleportInitFailed")
                end))
            end)

            local sentNative = false
            if serverBrowser and serverBrowser:IsA("RemoteFunction") then
                local nativeDone = false
                task.spawn(function()
                    local okNative, nativeRes = pcall(function()
                        return serverBrowser:InvokeServer("teleport", chosen.id)
                    end)
                    if okNative and nativeRes ~= false then
                        sentNative = true
                    end
                    nativeDone = true
                end)
                local nativeWaitEnd = os.clock() + 1.8
                while os.clock() < nativeWaitEnd and not tpStarted and not failedThisTry and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    if nativeDone and not sentNative then break end
                    task.wait(0.15)
                end
            end

            -- Chỉ gọi TeleportToPlaceInstance nếu __ServerBrowser chưa kích hoạt dịch chuyển & chưa lỗi (tránh đụng lỗi 770 IsTeleporting!)
            local okTpCall = false
            if not tpStarted and not failedThisTry then
                local okCall, tpErr = pcall(function()
                    TeleportService:TeleportToPlaceInstance(targetPlaceId, chosen.id, Player)
                end)
                okTpCall = okCall
                if not okCall then
                    failedThisTry = true
                    lastFailReason = tostring(tpErr or "TeleportToPlaceInstance lỗi")
                end
            end

            local waitEnd = os.clock() + (tpStarted and 3.5 or 2.8)
            while os.clock() < waitEnd and not failedThisTry and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                task.wait(0.2)
            end

            if failConn then pcall(function() failConn:Disconnect() end) end
            if stateConn then pcall(function() stateConn:Disconnect() end) end

            if not failedThisTry and (tpStarted or sentNative or okTpCall) then
                return chosen
            end
            if attempt < #pickQueue then
                task.wait(0.6)
            end
        end

        error("Không thể vào máy chủ mới (" .. tostring(lastFailReason or "Máy chủ vừa đầy hoặc từ chối kết nối") .. ").")
    end)

    serverHopBusy = false
    if not ok then return false, tostring(result) end
    return true, result
end

-- ====== Notify helper ======
local function notify(title, content, duration)
    pcall(function()
        Fluent:Notify({
            Title = title or "HAOTOOL",
            Content = content or "",
            Duration = duration or 4,
        })
    end)
end

-- ====== Cửa hàng cận chiến & kỹ năng ======
local CombatShop = {}
do
local styleEntries = {
    {
        Id = "Dark Step",
        Label = "Dark Step — 150.000 Beli",
        Price = "150.000 Beli",
        Requirement = "Không yêu cầu.",
        Command = "BuyBlackLeg",
    },
    {
        Id = "Electric",
        Label = "Electric — 500.000 Beli",
        Price = "500.000 Beli",
        Requirement = "Không yêu cầu.",
        Command = "BuyElectro",
    },
    {
        Id = "Water Kung Fu",
        Label = "Water Kung Fu — 750.000 Beli",
        Price = "750.000 Beli",
        Requirement = "Không yêu cầu.",
        Command = "BuyFishmanKarate",
    },
    {
        Id = "Dragon Breath",
        Label = "Dragon Breath — 1.500 Mảnh",
        Price = "1.500 Mảnh",
        Requirement = "Từ Biển 2.",
        Special = "DragonBreath",
    },
    {
        Id = "Superhuman",
        Label = "Superhuman — 3.000.000 Beli",
        Price = "3.000.000 Beli",
        Requirement = "300 thông thạo Dark Step, Electric, Water Kung Fu và Dragon Breath.",
        Command = "BuySuperhuman",
    },
    {
        Id = "Death Step",
        Label = "Death Step — 2.500.000 Beli + 5.000 Mảnh",
        Price = "2.500.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo Dark Step và đã mở phòng bằng Library Key.",
        Command = "BuyDeathStep",
    },
    {
        Id = "Sharkman Karate",
        Label = "Sharkman Karate — 2.500.000 Beli + 5.000 Mảnh",
        Price = "2.500.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo Water Kung Fu và Water Key.",
        Command = "BuySharkmanKarate",
    },
    {
        Id = "Electric Claw",
        Label = "Electric Claw — 3.000.000 Beli + 5.000 Mảnh",
        Price = "3.000.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo Electric và hoàn thành nhiệm vụ Previous Hero.",
        Command = "BuyElectricClaw",
    },
    {
        Id = "Dragon Talon",
        Label = "Dragon Talon — 3.000.000 Beli + 5.000 Mảnh",
        Price = "3.000.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo Dragon Breath và Fire Essence.",
        Command = "BuyDragonTalon",
    },
    {
        Id = "Godhuman",
        Label = "Godhuman — 5.000.000 Beli + 5.000 Mảnh",
        Price = "5.000.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo 5 phong cách nâng cao; 20 Fish Tail, 20 Magma Ore, 10 Dragon Scale, 10 Mystic Droplet.",
        Command = "BuyGodhuman",
    },
    {
        Id = "Sanguine Art",
        Label = "Sanguine Art — 5.000.000 Beli + 5.000 Mảnh",
        Price = "5.000.000 Beli + 5.000 Mảnh",
        Requirement = "Leviathan Heart; 2 Dark Fragment, 20 Vampire Fang và 20 Demonic Wisp.",
        Command = "BuySanguineArt",
    },
}

local abilityEntries = {
    {
        Id = "AirJump",
        Name = "Nhảy trên không",
        Price = "10.000 Beli",
        Requirement = "Không yêu cầu.",
        Args = {"BuyHaki", "Geppo"},
    },
    {
        Id = "Aura",
        Name = "Haki Vũ Trang / Aura",
        Price = "25.000 Beli",
        Requirement = "Không yêu cầu.",
        Args = {"BuyHaki", "Buso"},
    },
    {
        Id = "FlashStep",
        Name = "Bước nhanh / Flash Step",
        Price = "100.000 Beli",
        Requirement = "Không yêu cầu.",
        Args = {"BuyHaki", "Soru"},
    },
    {
        Id = "Instinct",
        Name = "Haki Quan Sát / Instinct",
        Price = "750.000 Beli",
        Requirement = "Cấp 300 trở lên và đã hoàn thành Saber Puzzle.",
        Args = {"KenTalk", "Buy"},
    },
}

local styleById, styleIdByLabel, abilityById = {}, {}, {}
CombatShop.StyleLabels = {}
for _, entry in ipairs(styleEntries) do
    styleById[entry.Id] = entry
    styleIdByLabel[entry.Label] = entry.Id
    table.insert(CombatShop.StyleLabels, entry.Label)
end
for _, entry in ipairs(abilityEntries) do
    abilityById[entry.Id] = entry
end

local function invokeCombatShop(...)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if not commF or not commF:IsA("RemoteFunction") then
        return false, "Không tìm thấy hệ thống cửa hàng của game."
    end

    local args = table.pack(...)
    local ok, result = pcall(function()
        return commF:InvokeServer(table.unpack(args, 1, args.n))
    end)
    return ok, result
end

local styleToolNames = {
    ["Dark Step"] = {"Black Leg", "Dark Step"},
    ["Electric"] = {"Electro", "Electric"},
    ["Water Kung Fu"] = {"Fishman Karate", "Water Kung Fu"},
    ["Dragon Breath"] = {"Dragon Claw", "Dragon Breath"},
    ["Superhuman"] = {"Superhuman"},
    ["Death Step"] = {"Death Step"},
    ["Sharkman Karate"] = {"Sharkman Karate"},
    ["Electric Claw"] = {"Electric Claw"},
    ["Dragon Talon"] = {"Dragon Talon"},
    ["Godhuman"] = {"Godhuman"},
    ["Sanguine Art"] = {"Sanguine Art"},
}

local styleTeacherLocations = {
    ["Dark Step"]       = {Sea = 1, Island = "Pirate Village",   Position = Vector3.new(-1182, 24, 3851),   SearchNames = {"Dark Step Teacher", "Parlus", "Sanji"}},
    ["Electric"]        = {Sea = 1, Island = "Skylands",         Position = Vector3.new(-4839, 720, -2620), SearchNames = {"Mad Scientist", "Electric Teacher", "Electro Teacher"}},
    ["Water Kung Fu"]   = {Sea = 1, Island = "Underwater City",  Position = Vector3.new(61163, 24, 1819),   SearchNames = {"Water Kung-fu Teacher", "Water Kung Fu Teacher", "Daigrock"}, Portal = Vector3.new(61163.852, 11.680, 1819.785)},
    ["Dragon Breath"]   = {Sea = 2, Island = "Kingdom of Rose",  Position = Vector3.new(-360, 75, 390),     SearchNames = {"Sabi"}},
    ["Superhuman"]      = {Sea = 2, Island = "Snow Mountain",    Position = Vector3.new(1375, 250, -4900),  SearchNames = {"Martial Arts Master"}},
    ["Death Step"]      = {Sea = 2, Island = "Ice Castle",       Position = Vector3.new(6371, 297, -6839),  SearchNames = {"Phoeyu, the Reformed", "Phoeyu"}},
    ["Sharkman Karate"] = {Sea = 2, Island = "Forgotten Island", Position = Vector3.new(-2604, 240, -10315),SearchNames = {"Daigrock, the Sharkman", "Daigrock"}},
    ["Electric Claw"]   = {Sea = 3, Island = "Floating Turtle",  Position = Vector3.new(-10371, 332, -10131),SearchNames = {"Previous Hero"}},
    ["Dragon Talon"]    = {Sea = 3, Island = "Haunted Castle",   Position = Vector3.new(-9516, 172, 5765),  SearchNames = {"Uzoth"}},
    ["Godhuman"]        = {Sea = 3, Island = "Floating Turtle",  Position = Vector3.new(-13776, 334, -9876),SearchNames = {"Ancient Monk"}},
    ["Sanguine Art"]    = {Sea = 3, Island = "Tiki Outpost",     Position = Vector3.new(-16547, 65, -173),  SearchNames = {"Shafi"}},
}

local shopCosts = {
    ["Dark Step"] = {Beli = 150000},
    ["Electric"] = {Beli = 500000},
    ["Water Kung Fu"] = {Beli = 750000},
    ["Dragon Breath"] = {Fragments = 1500},
    ["Superhuman"] = {Beli = 3000000},
    ["Death Step"] = {Beli = 2500000, Fragments = 5000},
    ["Sharkman Karate"] = {Beli = 2500000, Fragments = 5000},
    ["Electric Claw"] = {Beli = 3000000, Fragments = 5000},
    ["Dragon Talon"] = {Beli = 3000000, Fragments = 5000},
    ["Godhuman"] = {Beli = 5000000, Fragments = 5000},
    ["Sanguine Art"] = {Beli = 5000000, Fragments = 5000},
    ["AirJump"] = {Beli = 10000},
    ["Aura"] = {Beli = 25000},
    ["FlashStep"] = {Beli = 100000},
    ["Instinct"] = {Beli = 750000},
}

local function formatShopAmount(value)
    local text = tostring(math.floor(tonumber(value) or 0))
    local replacements
    repeat
        text, replacements = text:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
    until replacements == 0
    return text
end

local function findStyleTool(entry)
    if not entry then return nil end
    local aliases = styleToolNames[entry.Id] or {entry.Id}
    local character = Player.Character
    local backpack = Player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({character, backpack}) do
        if container then
            for _, wanted in ipairs(aliases) do
                local exact = container:FindFirstChild(wanted)
                if exact and exact:IsA("Tool") then return exact end
            end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    for _, wanted in ipairs(aliases) do
                        if low == string.lower(wanted) then
                            return item
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function waitForStyleTool(entry, timeout)
    local deadline = os.clock() + (timeout or 2.5)
    repeat
        local tool = findStyleTool(entry)
        if tool then return tool end
        task.wait(0.1)
    until os.clock() >= deadline
    return findStyleTool(entry)
end

local function missingCurrencyText(entry)
    local cost = entry and shopCosts[entry.Id]
    if not cost then return nil end
    local missing = {}
    local beli = getPlayerBeli()
    local fragments = tonumber(getPlayerValue("Fragments", 0)) or 0
    if cost.Beli and beli < cost.Beli then
        table.insert(missing, string.format(
            "Beli: có %s, cần %s (thiếu %s)",
            formatShopAmount(beli),
            formatShopAmount(cost.Beli),
            formatShopAmount(cost.Beli - beli)
        ))
    end
    if cost.Fragments and fragments < cost.Fragments then
        table.insert(missing, string.format(
            "Mảnh: có %s, cần %s (thiếu %s)",
            formatShopAmount(fragments),
            formatShopAmount(cost.Fragments),
            formatShopAmount(cost.Fragments - fragments)
        ))
    end
    return #missing > 0 and ("Không đủ tiền:\n" .. table.concat(missing, "\n")) or nil
end

local function resultText(ok, result, entry, verifiedTool)
    if not ok then return "Lỗi kết nối cửa hàng: " .. tostring(result) end
    if verifiedTool then
        return "Thành công: đã mua / trang bị " .. entry.Id .. "."
    end
    local missingCurrency = missingCurrencyText(entry)
    if result == 0 or tostring(result) == "0" then
        return missingCurrency
            or "Game từ chối giao dịch. Hãy kiểm tra điều kiện, nhiệm vụ và nguyên liệu."
    end
    if result == nil or tostring(result) == "" then return "Game đã nhận yêu cầu mua." end
    return "Phản hồi game: " .. tostring(result)
end

CombatShop.GetStyleId = function(label)
    return styleIdByLabel[label] or label
end

CombatShop.GetStyleLabel = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    local entry = styleById[realId] or styleById[styleId]
    return entry and entry.Label or CombatShop.StyleLabels[1]
end

CombatShop.GetStyleInfo = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    return styleById[realId] or styleById[styleId]
end

CombatShop.BuyStyle = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    local entry = styleById[realId] or styleById[styleId]
    if not entry then
        notify("Cửa hàng cận chiến", "Chưa chọn phong cách hợp lệ.", 4)
        return false
    end

    -- Nếu đang sở hữu/trang bị sẵn võ này rồi -> báo ngay
    local alreadyOwned = findStyleTool(entry)
    if alreadyOwned then
        notify("Mua " .. entry.Id, "Bạn đang trang bị sẵn " .. entry.Id .. " (" .. alreadyOwned.Name .. ").", 5)
        return true, "AlreadyEquipped"
    end

    local ok, result
    local verifiedTool = nil

    if entry.Special == "DragonBreath" then
        invokeCombatShop("BlackbeardReward", "DragonClaw", "1")
        task.wait(0.2)
        ok, result = invokeCombatShop("BlackbeardReward", "DragonClaw", "2")
        verifiedTool = waitForStyleTool(entry, 1.2)
    else
        -- Bước 1: Gọi ĐÚNG lệnh mua/trang bị chính của Blox Fruits (KHÔNG truyền tham số true — vì true chỉ là lệnh hỏi trạng thái!)
        ok, result = invokeCombatShop(entry.Command)
        verifiedTool = waitForStyleTool(entry, 0.8)

        -- Bước 2: Một số võ nâng cao (Sharkman Karate, Dragon Talon, Godhuman, Sanguine Art) cần hỏi thoại (true) rồi mới mua
        if not verifiedTool then
            invokeCombatShop(entry.Command, true)
            task.wait(0.2)
            local ok2, res2 = invokeCombatShop(entry.Command)
            if ok2 and res2 ~= nil then ok, result = ok2, res2 end
            verifiedTool = waitForStyleTool(entry, 0.8)
        end

        -- Bước 3: Fallback thử cặp "1"/"2" nếu game đổi định dạng thoại
        if not verifiedTool then
            invokeCombatShop(entry.Command, "1")
            task.wait(0.15)
            local ok3, res3 = invokeCombatShop(entry.Command, "2")
            if ok3 and res3 ~= nil and res3 ~= 0 then ok, result = ok3, res3 end
            verifiedTool = waitForStyleTool(entry, 0.8)
        end
    end

    local msg = resultText(ok, result, entry, verifiedTool)
    if not verifiedTool then
        local teacher = styleTeacherLocations[entry.Id]
        if teacher and teacher.Sea and teacher.Sea ~= WorldSea then
            msg = msg .. "\n(NPC dạy võ này nằm ở Biển " .. teacher.Sea .. " — " .. tostring(teacher.Island) .. ".)"
        else
            msg = msg .. "\nMẹo: Nếu game yêu cầu đứng gần NPC, bấm 'Bay tới NPC dạy võ' rồi bấm Mua lại."
        end
    end

    notify(
        "Mua " .. entry.Id,
        "Giá: " .. entry.Price .. "\nĐiều kiện: " .. entry.Requirement .. "\n" .. msg,
        8
    )
    return verifiedTool ~= nil, result
end

CombatShop.TeleportToTeacher = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    local entry = styleById[realId] or styleById[styleId]
    local teacher = entry and styleTeacherLocations[entry.Id]
    if not entry or not teacher then
        notify("NPC Dạy Võ", "Không tìm thấy vị trí NPC cho phong cách đã chọn.", 4)
        return false
    end
    if teacher.Sea and teacher.Sea ~= WorldSea then
        notify("Sai Biển", entry.Id .. " nằm tại Biển " .. teacher.Sea .. " (" .. tostring(teacher.Island) .. "). Hãy chuyển sang Biển " .. teacher.Sea .. " trước.", 6)
        return false
    end
    notify("✈️ Bay tới NPC dạy võ", "Đang bay tới thầy dạy " .. entry.Id .. " (" .. tostring(teacher.Island) .. ")...", 4)
    task.spawn(function()
        local function findTeacherCF()
            local npcs = workspace:FindFirstChild("NPCs")
            for _, container in ipairs(npcs and {npcs, workspace} or {workspace}) do
                for _, wanted in ipairs(teacher.SearchNames or {}) do
                    local lowW = string.lower(wanted)
                    for _, obj in ipairs(container:GetChildren()) do
                        if obj:IsA("Model") and string.lower(obj.Name):find(lowW, 1, true) then
                            local part = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart
                            if part then return part.CFrame * CFrame.new(0, 2, -4), true end
                        end
                    end
                end
            end
            return nil, false
        end

        local liveCF, found = findTeacherCF()
        local targetCF = liveCF or CFrame.new(teacher.Position)
        local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if not found and teacher.Portal and rootPart and (rootPart.Position - targetCF.Position).Magnitude > 2500 then
            safeCommF("requestEntrance", teacher.Portal)
            task.wait(0.8)
        end
        local arrived = manualTeleportTo(targetCF)
        if arrived and not found then
            task.wait(0.5)
            local streamedCF, foundNow = findTeacherCF()
            if foundNow and streamedCF then
                arrived = manualTeleportTo(streamedCF)
            end
        end
        notify(arrived and "✅ Đã tới NPC dạy võ" or "⚠️ Di chuyển bị gián đoạn", entry.Id .. " — hãy bấm Mua ngay bây giờ.", 5)
    end)
    return true
end

CombatShop.ShowStyleInfo = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    local entry = styleById[realId] or styleById[styleId]
    if not entry then return end
    notify(
        entry.Id,
        "Giá: " .. entry.Price .. "\nĐiều kiện: " .. entry.Requirement,
        8
    )
end

CombatShop.BuyAbility = function(abilityId)
    local entry = abilityById[abilityId]
    if not entry then return false end
    if abilityId == "Instinct" then
        invokeCombatShop("KenTalk", "Start")
        task.wait(0.15)
    end
    local ok, result = invokeCombatShop(table.unpack(entry.Args))
    notify(
        "Mua " .. entry.Name,
        "Giá: " .. entry.Price .. "\nĐiều kiện: " .. entry.Requirement
            .. "\n" .. resultText(ok, result, entry),
        6
    )
    return ok, result
end

CombatShop.BuyAllAbilities = function()
    local summary = {}
    for _, entry in ipairs(abilityEntries) do
        local ok, result = invokeCombatShop(table.unpack(entry.Args))
        table.insert(summary, entry.Name .. ": " .. resultText(ok, result, entry))
        task.wait(0.2)
    end
    notify(
        "Mua toàn bộ kỹ năng cơ bản",
        "Tổng giá khi chưa sở hữu: 885.000 Beli\n" .. table.concat(summary, "\n"),
        10
    )
end
end

-- ====== Tự động mở Sea 2 khi đạt cấp 700 (chạy tự động trong AutoFarmLevel HOẶC bật riêng AutoSea2Quest) ======
local Sea2Quest = {}
do
local lastSea2QuestStatus = "Chờ đạt cấp 700 tại Biển 1"
local lastDetectiveAttempt = -math.huge
local lastUseKeyAttempt = -math.huge
local lastTravelAttempt = -math.huge
local lastProgressCheck = -math.huge
local cachedProgressTable = nil
local cachedRawProgress = nil
local cachedDressrosaRaw = nil
local iceAdmiralEngaged = false
local iceAdmiralKilledThisRun = false
local detectiveNoKeyChecked = false
local lastStageNotified = ""
local lastSea2AbandonAt = -math.huge
local reportedBossKillToDetective = false

local SEA2_POINTS = {
    Detective = CFrame.new(4849.299, 20.0, 719.612),
    FrozenVillage = CFrame.new(1347.712, 42.0, -1325.649),
    IceDoor = CFrame.new(1347.712, 37.375, -1325.649),
    IceAdmiral = CFrame.new(1347.712, 37.375, -1342.0),
    ExperiencedCaptain = CFrame.new(-578.0, 12.0, 1655.0),
}

local function setSea2QuestStatus(message, stageKey)
    lastSea2QuestStatus = tostring(message or "Đang kiểm tra nhiệm vụ mở Biển 2")
    if stageKey and stageKey ~= lastStageNotified then
        lastStageNotified = stageKey
        notify("🌊 Tự động qua Biển 2", lastSea2QuestStatus, 5)
    end
end

local function getSea2CommF()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if commF and commF:IsA("RemoteFunction") then return commF end
    return nil
end

local function invokeSea2Remote(...)
    local commF = getSea2CommF()
    if not commF then return false, "Không tìm thấy RemoteFunction CommF_." end
    local args = table.pack(...)
    return pcall(function()
        return commF:InvokeServer(table.unpack(args, 1, args.n))
    end)
end

local function getDressrosaState(force)
    if not force and os.clock() - lastProgressCheck < 1.5 then
        return cachedProgressTable, cachedDressrosaRaw
    end
    lastProgressCheck = os.clock()
    local okT, resT = invokeSea2Remote("DressrosaQuestProgress")
    cachedRawProgress = okT and resT or nil
    cachedProgressTable = (okT and type(resT) == "table") and resT or nil
    local okN, resN = invokeSea2Remote("DressrosaQuestProgress", "Dressrosa")
    cachedDressrosaRaw = okN and resN or nil
    return cachedProgressTable, cachedDressrosaRaw
end

local function findSea2Tool(toolName)
    local character = Player.Character
    local backpack = Player:FindFirstChildOfClass("Backpack")
    local lowWanted = string.lower(toolName)
    for _, container in ipairs({character, backpack}) do
        if container then
            local exact = container:FindFirstChild(toolName)
            if exact and exact:IsA("Tool") then return exact end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and string.lower(item.Name):find(lowWanted, 1, true) then
                    return item
                end
            end
        end
    end
    return nil
end

local function equipSea2Tool(toolName)
    local tool = findSea2Tool(toolName)
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not tool or not humanoid then return nil end
    if tool.Parent ~= character then
        pcall(function() humanoid:EquipTool(tool) end)
        task.wait(0.2)
    end
    return findSea2Tool(toolName) or tool
end

local function getIceDoor()
    local map = Workspace:FindFirstChild("Map")
    if not map then return nil end
    local bestDoor, bestDist = nil, 350
    local refPos = SEA2_POINTS.IceDoor.Position
    -- Hỗ trợ cả tên map cũ ("Ice") lẫn map Update 30 ("Frozen Village" / "Snow"), chỉ chọn cửa gần hang Ice Admiral nhất
    for _, folderName in ipairs({"Ice", "Frozen Village", "Snow", "IceIsland"}) do
        local folder = map:FindFirstChild(folderName)
        if folder then
            local direct = folder:FindFirstChild("Door") or folder:FindFirstChild("IceDoor")
            if direct then
                local p = direct:IsA("BasePart") and direct or (direct:IsA("Model") and (direct.PrimaryPart or direct:FindFirstChildWhichIsA("BasePart")))
                if p and (p.Position - refPos).Magnitude < bestDist then
                    bestDoor = p
                    bestDist = (p.Position - refPos).Magnitude
                end
            end
            for _, obj in ipairs(folder:GetDescendants()) do
                if obj.Name == "Door" or obj.Name == "IceDoor" then
                    local p = obj:IsA("BasePart") and obj or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")))
                    if p then
                        local d = (p.Position - refPos).Magnitude
                        if d < bestDist then
                            bestDoor = p
                            bestDist = d
                        end
                    end
                end
            end
        end
    end
    return bestDoor
end

local function getIceAdmiralRoomPos(door)
    -- Ưu tiên đọc tọa độ live từ ReplicatedStorage["Ice Admiral"] (không dùng EnsureSafeAboveWater để tránh bị đẩy lên nóc núi!)
    local rsBoss = ReplicatedStorage:FindFirstChild("Ice Admiral")
    if rsBoss then
        local hrp = rsBoss:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then
            return Vector3.new(hrp.Position.X, math.max(hrp.Position.Y, 18), hrp.Position.Z)
        end
    end
    local livePos = WorldResolver.GetLiveBossPos("Ice Admiral", nil)
    if livePos then
        return Vector3.new(livePos.X, math.max(livePos.Y, 18), livePos.Z)
    end
    if door and door:IsA("BasePart") then
        return Vector3.new(door.Position.X, math.max(door.Position.Y, 20), door.Position.Z - 14)
    end
    return SEA2_POINTS.IceAdmiral.Position
end

local function iceDoorIsOpen(door)
    return door ~= nil and (door.CanCollide == false or door.Transparency >= 0.85)
end

local function sea2QuestCanContinue()
    if WorldSea ~= 1 then return false end
    if getPlayerLevel() < 700 then return false end
    return (_G.AutoSea2Quest and modeCanMove("sea2"))
        or (_G.AutoFarmLevel and modeCanMove("level"))
end

local function travelSea2Quest(label, targetCFrame)
    if not sea2QuestCanContinue() then return false end
    clearFarmTarget()
    setSea2QuestStatus("Mở Biển 2: đang đến " .. label)
    return toTarget(targetCFrame)
end

local function touchKeyToDoor(key, door)
    if not key or not door then return end
    local handle = key:FindFirstChild("Handle") or key:FindFirstChildWhichIsA("BasePart")
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if handle and type(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(handle, door, 0)
            task.wait(0.1)
            firetouchinterest(handle, door, 1)
        end)
    end
    if rootPart then
        pcall(function()
            rootPart.CFrame = door.CFrame * CFrame.new(0, 1, 0)
            rootPart.AssemblyLinearVelocity = Vector3.zero
        end)
    end
end

local function tryTravelDressrosa()
    if os.clock() - lastTravelAttempt < 4 then return end
    lastTravelAttempt = os.clock()
    clearFarmTarget()
    saveTeleportState()

    -- Bước 3/4 bắt buộc của Blox Fruits: sau khi hạ Ice Admiral, báo lại Military Detective rồi mới gọi TravelDressrosa!
    setSea2QuestStatus("Mở Biển 2 (Bước 3/4): báo cáo Military Detective & mở cổng Biển 2...", "report_detective")
    invokeSea2Remote("DressrosaQuestProgress", "Detective")
    invokeSea2Remote("DressrosaQuestProgress", "Dressrosa")
    task.wait(0.45)

    setSea2QuestStatus("Mở Biển 2 (Bước 4/4): đã mở khóa! Đang chuyển sang Biển 2...", "travel")
    invokeSea2Remote("TravelDressrosa")
    task.wait(2.2)

    -- Nếu server yêu cầu đứng gần Military Detective trước khi mở khóa Experienced Captain
    if WorldSea == 1 and sea2QuestCanContinue() and not reportedBossKillToDetective then
        reportedBossKillToDetective = true
        local detPos = WorldResolver.FindLiveNpcPos("Military Detective", SEA2_POINTS.Detective.Position, false, "Prison")
        local detCF = detPos and CFrame.new(detPos) or SEA2_POINTS.Detective
        if travelSea2Quest("Military Detective (Prison — xác nhận xong Boss)", detCF) then
            invokeSea2Remote("DressrosaQuestProgress", "Detective")
            invokeSea2Remote("DressrosaQuestProgress", "Dressrosa")
            task.wait(0.6)
        end
    end

    -- Nếu server yêu cầu đứng gần Experienced Captain (Middle Town — ngoài bến tàu, KHÔNG phải nhà robloxmecha), bay tới rồi dò lại NPC thật!
    if WorldSea == 1 and sea2QuestCanContinue() then
        local capPos = WorldResolver.FindLiveNpcPos("Experienced Captain", SEA2_POINTS.ExperiencedCaptain.Position, false, "Middle Town")
        local capCF = capPos and CFrame.new(capPos) or SEA2_POINTS.ExperiencedCaptain
        if travelSea2Quest("Experienced Captain (bến tàu Middle Town)", capCF) then
            task.wait(0.45)
            local liveCap = WorldResolver.FindLiveNpcPos("Experienced Captain", SEA2_POINTS.ExperiencedCaptain.Position, false, "Middle Town")
            if liveCap and (liveCap - capCF.Position).Magnitude > 15 then
                toTarget(CFrame.new(liveCap))
            end
            saveTeleportState()
            invokeSea2Remote("DressrosaQuestProgress", "Dressrosa")
            invokeSea2Remote("TravelDressrosa")
            task.wait(3)
        end
    end
end

Sea2Quest.ShouldRun = function(level)
    return WorldSea == 1 and (tonumber(level) or getPlayerLevel()) >= 700
end

Sea2Quest.Step = function()
    if not sea2QuestCanContinue() then return false end

    -- 0. Đọc trực tiếp tiến độ từ server — TUYỆT ĐỐI KHÔNG suy đoán progNum == 0 là đã xong boss!
    local progTable = getDressrosaState(false)
    local usedKey = progTable ~= nil and progTable.UsedKey == true
    local killedIceBoss = (progTable ~= nil and progTable.KilledIceBoss == true) or iceAdmiralKilledThisRun

    if killedIceBoss then
        tryTravelDressrosa()
        return true
    end

    -- Bỏ quest farm thường nếu còn tồn tại (có cooldown 4s tránh vòng lặp kẹt)
    if hasClassicQuestGuiVisible() and (os.clock() - lastSea2AbandonAt) >= 4 then
        lastSea2AbandonAt = os.clock()
        setSea2QuestStatus("Mở Biển 2: đang bỏ nhiệm vụ luyện cấp cũ")
        abandonQuest()
        acceptedQuestSignature = nil
        task.wait(0.45)
        return true
    end

    -- Kiểm tra nếu Ice Admiral đang có mặt ngay trước mắt -> đánh luôn!
    local iceAdmiral = findBoss("Ice Admiral")
    if iceAdmiral and (usedKey or iceDoorIsOpen(getIceDoor()) or detectiveNoKeyChecked) then
        iceAdmiralEngaged = true
        setSea2QuestStatus("Mở Biển 2 (Bước 3/4): đang đánh Ice Admiral!", "fight_boss")
        equipWeapon(_G.SelectWeapon)
        engageTarget(iceAdmiral, iceAdmiral.Name, _G.SelectWeapon, true)
        return true
    end

    -- Bước 1: Chưa mở cửa băng và chưa có Key -> gặp Military Detective (Prison) lấy Key!
    local key = findSea2Tool("Key")
    local door = getIceDoor()
    local doorOpened = usedKey or iceDoorIsOpen(door)

    if not doorOpened and not key and not detectiveNoKeyChecked then
        -- Thử gọi từ xa trước; nếu chưa nhận được Key thì bay thẳng sang Prison gặp Military Detective!
        if os.clock() - lastDetectiveAttempt >= 2.5 then
            lastDetectiveAttempt = os.clock()
            setSea2QuestStatus("Mở Biển 2 (Bước 1/4): đang nhận Chìa Khóa từ Military Detective (Prison)", "detective")
            invokeSea2Remote("DressrosaQuestProgress", "Detective")
            task.wait(0.6)
            key = findSea2Tool("Key")
            if key then
                lastProgressCheck = -math.huge
                return true
            end
        end

        local detPos = WorldResolver.FindLiveNpcPos("Military Detective", SEA2_POINTS.Detective.Position, false, "Prison")
        local detCF = detPos and CFrame.new(detPos) or SEA2_POINTS.Detective
        if travelSea2Quest("Military Detective (Prison)", detCF) then
            task.wait(0.4)
            local liveDet = WorldResolver.FindLiveNpcPos("Military Detective", SEA2_POINTS.Detective.Position, false, "Prison")
            if liveDet and (liveDet - detCF.Position).Magnitude > 20 then
                toTarget(CFrame.new(liveDet))
            end
            invokeSea2Remote("DressrosaQuestProgress", "Detective")
            lastProgressCheck = -math.huge
            task.wait(0.8)
            -- Nếu đã gặp Detective tại Prison mà không nhận Key -> kiểm tra bảng tiến độ (có thể cửa băng đã mở từ trước!)
            if not findSea2Tool("Key") then
                local ptCheck = getDressrosaState(true)
                if ptCheck == nil or ptCheck.UsedKey == true or ptCheck.TalkedDetective == true then
                    detectiveNoKeyChecked = true
                end
            end
        end
        return true
    end

    -- Bước 2: Đã có Key nhưng cửa Ice Admiral chưa mở -> bay sang Frozen Village để map tải vào rồi mở cửa!
    if not doorOpened and key then
        setSea2QuestStatus("Mở Biển 2 (Bước 2/3): đang mang Chìa Khóa tới cửa Ice Admiral (Frozen Village)", "open_door")
        if os.clock() - lastUseKeyAttempt >= 2 then
            lastUseKeyAttempt = os.clock()
            equipSea2Tool("Key")
            invokeSea2Remote("DressrosaQuestProgress", "UseKey")
        end

        local targetDoorCF
        if door and door:IsA("BasePart") then
            targetDoorCF = door.CFrame + Vector3.new(0, 2, 0)
        else
            local frozenPos = WorldResolver.GetLiveIslandPos("Frozen Village")
            targetDoorCF = frozenPos and CFrame.new(frozenPos + Vector3.new(0, 12, 0)) or SEA2_POINTS.FrozenVillage
        end

        if travelSea2Quest("cửa Ice Admiral (Frozen Village)", targetDoorCF) then
            task.wait(0.45)
            door = getIceDoor()
            key = equipSea2Tool("Key") or key
            invokeSea2Remote("DressrosaQuestProgress", "UseKey")
            if door then
                local hrpDoor = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if hrpDoor and (hrpDoor.Position - door.Position).Magnitude > 18 then
                    toTarget(door.CFrame + Vector3.new(0, 2, 0))
                end
                touchKeyToDoor(key, door)
            end
            lastProgressCheck = -math.huge
            task.wait(0.8)
        end
        return true
    end

    -- Bước 3: Cửa đã mở -> bay tới phòng Ice Admiral và đánh hạ Ice Admiral!
    iceAdmiral = findBoss("Ice Admiral")
    if iceAdmiral then
        iceAdmiralEngaged = true
        setSea2QuestStatus("Mở Biển 2 (Bước 3/3): đang đánh Ice Admiral!", "fight_boss")
        equipWeapon(_G.SelectWeapon)
        engageTarget(iceAdmiral, iceAdmiral.Name, _G.SelectWeapon, true)
        return true
    end

    if iceAdmiralEngaged then
        iceAdmiralKilledThisRun = true
        lastProgressCheck = -math.huge
        getDressrosaState(true)
        tryTravelDressrosa()
        return true
    end

    clearFarmTarget()
    local roomPos = getIceAdmiralRoomPos(door)
    local roomCF = CFrame.new(roomPos)
    local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    if not rootPart or (rootPart.Position - roomPos).Magnitude > 35 then
        travelSea2Quest("phòng Ice Admiral (Frozen Village)", roomCF)
    else
        holdWaitHover(roomPos)
    end
    setSea2QuestStatus("Mở Biển 2 (Bước 3/4): đang chờ Ice Admiral xuất hiện trong hang...", "wait_boss")
    task.wait(0.8)
    return true
end

Sea2Quest.GetStatus = function()
    return lastSea2QuestStatus
end

Sea2Quest.GetDiagnostic = function()
    local pt, rawD = getDressrosaState(true)
    local hasKey = findSea2Tool("Key") ~= nil
    local door = getIceDoor()
    local bossAlive = findBoss("Ice Admiral") ~= nil
    return string.format(
        "Sea %d | Cấp %d\nRawProg(%s): %s | Dressrosa(%s): %s\nTalkedDetective: %s | UsedKey: %s | KilledIceBoss: %s\nCó Key: %s | Cửa mở: %s | Boss có mặt: %s\nTrạng thái: %s",
        WorldSea,
        getPlayerLevel(),
        type(cachedRawProgress),
        tostring(cachedRawProgress),
        type(rawD),
        tostring(rawD),
        tostring(pt and pt.TalkedDetective),
        tostring(pt and pt.UsedKey),
        tostring(pt and pt.KilledIceBoss),
        tostring(hasKey),
        tostring(iceDoorIsOpen(door)),
        tostring(bossAlive),
        tostring(lastSea2QuestStatus)
    )
end
end

-- ====== Tự động mở Sea 3 khi đạt cấp 1500 tại Biển 2 (Bartilo → Trevor/Don Swan → King Red Head/rip_indra → TravelZou) ======
local Sea3Quest = {}
;(function()
local lastSea3QuestStatus = "Chờ đạt cấp 1500 tại Biển 2"
local lastStageNotified = ""
local lastStateCheckAt = -math.huge
local cachedBartilo = nil
local cachedZCheck = nil
local cachedFlamingoAccess = false
local lastTravelZouAt = -math.huge
local lastBeginAttemptAt = -math.huge
local lastTrevorAttemptAt = -math.huge
local lastTrevorWarnAt = -math.huge
local lastBartiloStartAt = -math.huge
local lastBartiloAbandonAt = -math.huge
local bartiloStage1Accepted = false
local lastBartiloCafeVisitAt = -math.huge
local jeremyEngaged = false
local lastDonSwanEntranceAt = -math.huge
local swanPatrolIdx = 1
local lastSwanPatrolStepAt = 0
local donSwanEngaged = false
local donSwanKilledThisRun = false
local kingRedHeadFailCount = 0
local ripIndraEngaged = false

-- Danh sách trái 1M–1.5M phổ thông có thể tự lấy từ kho để đưa Trevor (KHÔNG BAO GIỜ tự lấy trái hiếm/Mythical/Buddha/Portal!)
local CHEAP_1M_FRUITS = {
    "Quake-Quake", "Love-Love", "Spider-Spider", "Sound-Sound", "Pain-Pain", "Creation-Creation",
    "Quake", "Love", "Spider", "Sound", "Pain", "Creation",
}

local ANY_1M_FRUIT_KEYWORDS = {
    "quake", "love", "spider", "sound", "pain", "creation", "phoenix", "portal", "rumble",
    "blizzard", "buddha", "gravity", "mammoth", "t-rex", "dough", "shadow", "venom",
    "control", "spirit", "dragon", "leopard", "kitsune", "gas", "yeti", "lightning", "magnet",
}

local SEA3_POINTS = {
    Bartilo = CFrame.new(-456.289, 73.020, 299.895),
    SwanPirates = CFrame.new(878.0, 122.0, 1235.0),
    SwanPiratesRef = Vector3.new(638.438, 71.770, 918.283),
    Jeremy = CFrame.new(2173.0, 448.0, 853.0),
    ColosseumRoom = CFrame.new(-1836.0, 12.0, 1715.0),
    Trevor = CFrame.new(-288.0, 306.0, 597.0),
    DonSwanEntrance = Vector3.new(2284.912, 15.152, 905.483),
    DonSwanRoom = CFrame.new(2288.0, 20.0, 863.0),
    KingRedHead = CFrame.new(-1836.0, 12.0, 1715.0),
    MrCaptain = CFrame.new(-2410.0, 75.0, -2800.0),
}

local SWAN_PIRATE_PATROL = {
    Vector3.new(878.0, 122.0, 1235.0),
    Vector3.new(985.0, 125.0, 1275.0),
    Vector3.new(775.0, 122.0, 1135.0),
    Vector3.new(1065.367, 137.640, 1324.380),
    Vector3.new(638.438, 75.0, 918.283),
}

local function setSea3Status(message, stageKey)
    lastSea3QuestStatus = tostring(message or "Đang kiểm tra nhiệm vụ mở Biển 3")
    if stageKey and stageKey ~= lastStageNotified then
        lastStageNotified = stageKey
        notify("🌊 Tự động qua Biển 3", lastSea3QuestStatus, 5)
    end
end

local function getSea3CommF()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if commF and commF:IsA("RemoteFunction") then return commF end
    return nil
end

local function invokeSea3Remote(...)
    local commF = getSea3CommF()
    if not commF then return false, "Không tìm thấy RemoteFunction CommF_." end
    local args = table.pack(...)
    return pcall(function()
        return commF:InvokeServer(table.unpack(args, 1, args.n))
    end)
end

local function sea3CanContinue()
    if WorldSea ~= 2 then return false end
    if getPlayerLevel() < 1500 then return false end
    return (_G.AutoSea3Quest and modeCanMove("sea3"))
        or (_G.AutoFarmLevel and modeCanMove("level"))
end

local function travelSea3(label, targetCFrame, earlyStopCheck)
    if not sea3CanContinue() then return false end
    clearFarmTarget()
    setSea3Status("Mở Biển 3: đang đến " .. label)
    return toTarget(targetCFrame, earlyStopCheck)
end

local function isBartiloSwanQuestActive()
    if not hasClassicQuestGuiVisible() then return false end
    if bartiloStage1Accepted then return true end
    local qText = getActiveQuestText()
    if qText == "" then return true end
    if qText:find("swan", 1, true)
        or qText:find("50", 1, true)
        or qText:find("bartilo", 1, true)
        or qText:find("thiên nga", 1, true)
        or qText:find("nga", 1, true) then
        bartiloStage1Accepted = true
        return true
    end
    return false
end

local function ensureBartiloStage1Quest()
    -- Đã có nhiệm vụ Bartilo (50 Swan Pirates) trên HUD -> TUYỆT ĐỐI không bỏ NV, không bay về Café!
    if isBartiloSwanQuestActive() then
        return true
    end

    -- Nếu trên HUD đang dính nhiệm vụ cũ không phải Bartilo (VD: Water Fighter / Triệu Phú Cướp Biển) -> hủy 1 lần rồi nhận lại
    if hasClassicQuestGuiVisible() and (os.clock() - lastBartiloAbandonAt) >= 4 then
        lastBartiloAbandonAt = os.clock()
        bartiloStage1Accepted = false
        setSea3Status("Mở Biển 3: đang hủy nhiệm vụ cũ để nhận Bartilo (50 Swan Pirates)")
        abandonQuest()
        acceptedQuestSignature = nil
        task.wait(0.35)
    end

    if isBartiloSwanQuestActive() then
        return true
    end

    if (os.clock() - lastBartiloStartAt) < 4.0 then
        return false
    end
    lastBartiloStartAt = os.clock()

    -- 1. Thử nhận BartiloQuest #1 từ xa trước (không làm gián đoạn vị trí bãi farm!)
    invokeSea3Remote("BartiloQuestProgress", "Bartilo")
    invokeSea3Remote("StartQuest", "BartiloQuest", 1)
    task.wait(0.45)
    if hasClassicQuestGuiVisible() then
        bartiloStage1Accepted = true
        return true
    end

    -- 2. Chỉ bay về Café gặp Bartilo nếu nhận từ xa thất bại và đã qua 60s kể từ lần ghé Café trước
    if (os.clock() - lastBartiloCafeVisitAt) >= 60 then
        local bartPos = WorldResolver.FindExactNamedNpcPos("Bartilo", SEA3_POINTS.Bartilo.Position)
        local bartCF = bartPos and CFrame.new(bartPos) or SEA3_POINTS.Bartilo
        if travelSea3("NPC Bartilo trong Café (nhận NV 50 Swan Pirates)", bartCF) then
            task.wait(0.35)
            local liveBart = WorldResolver.FindExactNamedNpcPos("Bartilo", SEA3_POINTS.Bartilo.Position)
            if liveBart and (liveBart - bartCF.Position).Magnitude > 18 then
                toTarget(CFrame.new(liveBart))
                task.wait(0.25)
            end
            for _ = 1, 2 do
                if not sea3CanContinue() then return false end
                invokeSea3Remote("BartiloQuestProgress", "Bartilo")
                invokeSea3Remote("StartQuest", "BartiloQuest", 1)
                task.wait(0.45)
                if hasClassicQuestGuiVisible() then
                    bartiloStage1Accepted = true
                    lastBartiloCafeVisitAt = os.clock()
                    return true
                end
            end
            lastBartiloCafeVisitAt = os.clock()
            lastStateCheckAt = -math.huge
        end
    end
    return isBartiloSwanQuestActive()
end

local function refreshSea3State(force)
    if not force and (os.clock() - lastStateCheckAt) < 3.0 then
        return cachedZCheck, cachedBartilo, cachedFlamingoAccess
    end
    lastStateCheckAt = os.clock()

    local okZ, resZ = invokeSea3Remote("ZQuestProgress", "Check")
    cachedZCheck = okZ and resZ or nil

    local okB, resB = invokeSea3Remote("BartiloQuestProgress", "Bartilo")
    cachedBartilo = okB and tonumber(resB) or nil

    local okU, resU = invokeSea3Remote("GetUnlockables")
    if okU and type(resU) == "table" then
        cachedFlamingoAccess = (resU.FlamingoAccess == true)
    end
    return cachedZCheck, cachedBartilo, cachedFlamingoAccess
end

local function findHeld1MFruit()
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({char, bp}) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    if low:find("fruit", 1, true) then
                        for _, kw in ipairs(ANY_1M_FRUIT_KEYWORDS) do
                            if low:find(kw, 1, true) then
                                return item
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function tryLoadCheap1MFruitFromInventory()
    local ok, inv = invokeSea3Remote("getInventory")
    if not ok or type(inv) ~= "table" then return nil end
    for _, wanted in ipairs(CHEAP_1M_FRUITS) do
        local lowWanted = string.lower(wanted)
        for _, entry in pairs(inv) do
            if type(entry) == "table" and entry.Type == "Blox Fruit" then
                local eName = tostring(entry.Name or "")
                local lowE = string.lower(eName)
                if lowE == lowWanted or lowE:find(lowWanted, 1, true) then
                    -- Tạm khóa Auto Cất Trái để FruitStorage không cất ngược lại trước khi kịp đưa cho Trevor!
                    RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 25
                    invokeSea3Remote("LoadFruit", eName)
                    task.wait(0.6)
                    local loaded = findHeld1MFruit()
                    if loaded then return loaded end
                end
            end
        end
    end
    return nil
end

local function solveColosseumPlates()
    setSea3Status("Mở Biển 3 (Bước 3/5): đang giải mật mã 8 phiến đá Colosseum (Bartilo)", "colosseum_plates")
    -- Thử gửi hoàn thành trực tiếp trước
    invokeSea3Remote("BartiloQuestProgress", "DidPlates")
    task.wait(0.5)
    local _, bNow = refreshSea3State(true)
    if bNow == 3 then return true end

    if not travelSea3("hầm Colosseum (giải mã Bartilo)", SEA3_POINTS.ColosseumRoom) then return false end
    task.wait(0.5)

    local map = Workspace:FindFirstChild("Map")
    local dressrosa = map and map:FindFirstChild("Dressrosa")
    local plates = (dressrosa and (dressrosa:FindFirstChild("QuestPlates") or dressrosa:FindFirstChild("BartiloPlates")))
        or (map and map:FindFirstChild("QuestPlates", true))
    if plates then
        local clickFn = (getgenv and getgenv().fireclickdetector) or _G.fireclickdetector
        -- Thứ tự chuẩn 8 ký tự trên bàn Mansion: Y -> M -> ∞ -> C -> S -> M -> F -> N (Plate1..Plate8)
        for idx = 1, 8 do
            if not sea3CanContinue() then return false end
            local plate = plates:FindFirstChild("Plate" .. idx)
            if plate then
                local part = plate:IsA("BasePart") and plate or plate:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    -- Dùng Vector3 world-up (KHÔNG nhân part.CFrame xoay ngang tường!) để đứng đúng ngay trước phiến đá tường
                    toTarget(CFrame.new(part.Position + Vector3.new(0, 1.5, 0)))
                    local cd = plate:FindFirstChildWhichIsA("ClickDetector", true)
                    if cd and type(clickFn) == "function" then
                        pcall(function() clickFn(cd) end)
                    end
                    local char = Player.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if hrp and type(firetouchinterest) == "function" then
                        pcall(function()
                            firetouchinterest(hrp, part, 0)
                            task.wait(0.08)
                            firetouchinterest(hrp, part, 1)
                        end)
                    end
                    task.wait(0.35)
                end
            end
        end
    end

    invokeSea3Remote("BartiloQuestProgress", "DidPlates")
    lastStateCheckAt = -math.huge
    task.wait(0.6)
    return true
end

local function tryTravelZou()
    if (os.clock() - lastTravelZouAt) < 4 then return end
    lastTravelZouAt = os.clock()
    clearFarmTarget()
    saveTeleportState()
    setSea3Status("Mở Biển 3 (Bước 5/5): đã hoàn thành rip_indra! Đang chuyển sang Biển 3...", "travel_sea3")
    invokeSea3Remote("TravelZou")
    task.wait(2.4)

    if WorldSea == 2 and sea3CanContinue() then
        local capPos = WorldResolver.FindExactNamedNpcPos("Mr. Captain", SEA3_POINTS.MrCaptain.Position)
        local capCF = capPos and CFrame.new(capPos) or SEA3_POINTS.MrCaptain
        if travelSea3("Mr. Captain (bến tàu Green Zone)", capCF) then
            task.wait(0.45)
            local liveCap = WorldResolver.FindExactNamedNpcPos("Mr. Captain", SEA3_POINTS.MrCaptain.Position)
            if liveCap and (liveCap - capCF.Position).Magnitude > 15 then
                toTarget(CFrame.new(liveCap))
            end
            saveTeleportState()
            invokeSea3Remote("TravelZou")
            task.wait(3)
        end
    end
end

Sea3Quest.ShouldRun = function(level)
    return WorldSea == 2 and (tonumber(level) or getPlayerLevel()) >= 1500
end

Sea3Quest.Step = function()
    if not sea3CanContinue() then return false end

    -- 0. Kiểm tra trực tiếp tiến độ từ server (ZQuestProgress, Bartilo, FlamingoAccess)
    local zCheck, bartiloStep, hasFlamingo = refreshSea3State(false)

    -- Đã hoàn thành rip_indra -> chuyển thẳng sang Biển 3!
    if zCheck == 1 or tostring(zCheck) == "1" then
        tryTravelZou()
        return true
    end

    -- Nếu đang ở trong đấu trường và boss rip_indra đang có mặt -> đánh hạ rip_indra ngay lập tức!
    local ripIndra = findBoss("rip_indra", false)
    if ripIndra then
        ripIndraEngaged = true
        setSea3Status("Mở Biển 3 (Bước 5/5): đang đánh boss rip_indra!", "fight_indra")
        equipWeapon(_G.SelectWeapon)
        engageTarget(ripIndra, ripIndra.Name, _G.SelectWeapon, true)
        return true
    elseif ripIndraEngaged then
        ripIndraEngaged = false
        task.wait(1.5) -- Chờ cutscene rip_indra (50% máu) hoàn tất & dịch chuyển về Biển 2
        lastStateCheckAt = -math.huge
        local zNow = refreshSea3State(true)
        if zNow == 1 or tostring(zNow) == "1" then
            tryTravelZou()
            return true
        end
    end

    -- Bước 1–3: Hoàn thành chuỗi Bartilo Quest nếu chưa xong (bartiloStep < 3)
    if bartiloStep ~= nil and bartiloStep < 3 then
        if bartiloStep == 0 then
            setSea3Status("Mở Biển 3 (Bước 1/5): nhiệm vụ Bartilo — đánh 50 Swan Pirates", "bartilo_swans")
            -- Nếu vừa xong 50/50 Swan Pirates (HUD vừa tắt) -> kiểm tra ngay tiến độ từ server trước khi nhận lại!
            if bartiloStage1Accepted and not hasClassicQuestGuiVisible() then
                bartiloStage1Accepted = false
                local _, bFresh = refreshSea3State(true)
                if bFresh and bFresh >= 1 then
                    return true
                end
            end
            -- Chỉ kiểm tra/nhận NV khi chưa nhận trên HUD; khi đã nhận rồi thì ở nguyên bãi farm Swan Pirate!
            if not isBartiloSwanQuestActive() then
                ensureBartiloStage1Quest()
                if not sea3CanContinue() then return false end
            end

            local anchor, isLiveAnchor = WorldResolver.GetLiveMobAnchor(
                "Swan Pirate",
                SEA3_POINTS.SwanPirates.Position,
                false,
                "Kingdom of Rose",
                SEA3_POINTS.SwanPiratesRef
            )
            anchor = anchor or SEA3_POINTS.SwanPirates.Position

            local swanMob = findMob("Swan Pirate", false, anchor) or findMob("Swan Pirate", false)
            if swanMob then
                swanPatrolIdx = 1
                engageTarget(swanMob, swanMob.Name, _G.SelectWeapon)
            else
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local destPos = anchor
                if not isLiveAnchor or (hrp and (hrp.Position - anchor).Magnitude <= 65) then
                    destPos = SWAN_PIRATE_PATROL[swanPatrolIdx] or SEA3_POINTS.SwanPirates.Position
                    if hrp and (hrp.Position - destPos).Magnitude <= 50 and (os.clock() - lastSwanPatrolStepAt) >= 2.0 then
                        lastSwanPatrolStepAt = os.clock()
                        swanPatrolIdx = (swanPatrolIdx % #SWAN_PIRATE_PATROL) + 1
                        destPos = SWAN_PIRATE_PATROL[swanPatrolIdx]
                    end
                end
                local safePos = WorldResolver.EnsureSafeAboveWater(destPos, false, 16)
                travelSea3("bãi Swan Pirate (Bartilo)", CFrame.new(safePos), function()
                    return (not sea3CanContinue()) or (findMob("Swan Pirate", false) ~= nil)
                end)
                task.wait(0.25)
            end
            return true
        elseif bartiloStep == 1 then
            bartiloStage1Accepted = false
            -- Bước 2 Bartilo (Jeremy) KHÔNG có khung BartiloQuest #2 trên HUD -> tuyệt đối KHÔNG bay về Café giữa lúc đánh Boss!
            local jeremy = findBoss("Jeremy", false)
            if jeremy then
                jeremyEngaged = true
                setSea3Status("Mở Biển 3 (Bước 2/5): đang đánh boss Jeremy (Bartilo)", "bartilo_jeremy")
                equipWeapon(_G.SelectWeapon)
                engageTarget(jeremy, jeremy.Name, _G.SelectWeapon, true)
                return true
            elseif jeremyEngaged then
                jeremyEngaged = false
                lastStateCheckAt = -math.huge
                refreshSea3State(true)
                return true
            end

            setSea3Status("Mở Biển 3 (Bước 2/5): nhiệm vụ Bartilo — tìm boss Jeremy", "bartilo_jeremy")
            local jeremySpawned = findBoss("Jeremy", true) ~= nil
            local jPos = WorldResolver.GetLiveBossPos("Jeremy", SEA3_POINTS.Jeremy.Position) or SEA3_POINTS.Jeremy.Position
            local safeJ = WorldResolver.EnsureSafeAboveWater(jPos, false, 18)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if jeremySpawned or not hrp or (hrp.Position - safeJ).Magnitude > 45 then
                travelSea3("đồi boss Jeremy (Bartilo)", CFrame.new(safeJ), function()
                    return (not sea3CanContinue()) or (findBoss("Jeremy", false) ~= nil)
                end)
            else
                setSea3Status("Mở Biển 3 (Bước 2/5): đang chờ boss Jeremy hồi sinh (có thể đổi server cho nhanh)...", "wait_jeremy")
                holdWaitHover(safeJ)
            end
            task.wait(0.6)
            return true
        elseif bartiloStep == 2 then
            jeremyEngaged = false
            solveColosseumPlates()
            return true
        end
    end

    -- Bước 4A: Mở phòng Don Swan bằng Trevor (cần đưa 1 trái ≥ 1.000.000 Beli)
    if not hasFlamingo then
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 20
        local fruit = findHeld1MFruit() or tryLoadCheap1MFruitFromInventory()
        if not fruit then
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
            if (os.clock() - lastTrevorWarnAt) >= 15 then
                lastTrevorWarnAt = os.clock()
                notify(
                    "🌊 Cần trái ≥ 1M Beli cho Trevor",
                    "Hãy cầm sẵn 1 Trái Ác Quỷ giá từ 1.000.000 Beli (VD: Quake / Love / Spider) trên tay hoặc trong kho để tự đưa Trevor mở phòng Don Swan!",
                    8
                )
            end
            setSea3Status("Mở Biển 3 (Bước 4/5): chờ trái ≥ 1.000.000 Beli trên tay/kho để đưa Trevor (Mansion)")
            task.wait(1.5)
            return true
        end

        setSea3Status("Mở Biển 3 (Bước 4/5): mang " .. fruit.Name .. " cho Trevor mở phòng Don Swan", "trevor_fruit")
        local trevorPos = WorldResolver.FindExactNamedNpcPos("Trevor", SEA3_POINTS.Trevor.Position)
        local trevorCF = trevorPos and CFrame.new(trevorPos) or SEA3_POINTS.Trevor
        if travelSea3("Trevor (Mansion)", trevorCF) then
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 15
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and fruit.Parent ~= char then
                pcall(function() hum:EquipTool(fruit) end)
                task.wait(0.25)
            end
            if (os.clock() - lastTrevorAttemptAt) >= 2 then
                lastTrevorAttemptAt = os.clock()
                invokeSea3Remote("TalkTrevor", "1")
                invokeSea3Remote("TalkTrevor", "2")
                invokeSea3Remote("TalkTrevor", "3")
                lastStateCheckAt = -math.huge
            end
            task.wait(0.8)
        end
        return true
    end

    -- Bước 4B / 5: Chỉ sang gặp King Red Head sau khi THẬT SỰ đã hạ Don Swan (KHÔNG dùng zCheck == 0 vì zCheck == 0 là chưa xong rip_indra!)
    if donSwanKilledThisRun then
        -- Thử gọi vào đấu trường rip_indra qua King Red Head
        if (os.clock() - lastBeginAttemptAt) >= 4.0 then
            lastBeginAttemptAt = os.clock()
            setSea3Status("Mở Biển 3 (Bước 5/5): nói chuyện với King Red Head vào đấu trường rip_indra", "king_red_head")
            invokeSea3Remote("ZQuestProgress", "Begin")
            task.wait(1.8)
            if findBoss("rip_indra", false) then
                kingRedHeadFailCount = 0
                return true
            end
        end
        local krhPos = WorldResolver.FindExactNamedNpcPos("King Red Head", SEA3_POINTS.KingRedHead.Position)
        local krhCF = krhPos and CFrame.new(krhPos) or SEA3_POINTS.KingRedHead
        if travelSea3("King Red Head (hầm Colosseum)", krhCF) then
            invokeSea3Remote("ZQuestProgress", "Begin")
            lastStateCheckAt = -math.huge
            task.wait(1.8)
            if findBoss("rip_indra", false) then
                kingRedHeadFailCount = 0
                return true
            end
            kingRedHeadFailCount = kingRedHeadFailCount + 1
            -- Nếu gọi King Red Head 3 lần mà vẫn chưa vào đấu trường rip_indra -> quay lại kiểm tra/đánh Don Swan!
            if kingRedHeadFailCount >= 3 then
                kingRedHeadFailCount = 0
                donSwanKilledThisRun = false
                setSea3Status("Chưa vào được đấu trường rip_indra → quay lại phòng đánh Don Swan!", "retry_donswan")
            end
        end
        return true
    end

    -- Đang đánh boss Don Swan -> đánh liên tục tới khi hạ xong, KHÔNG gọi remote cắt ngang giữa trận!
    local donSwan = findBoss("Don Swan", false)
    if donSwan then
        donSwanEngaged = true
        setSea3Status("Mở Biển 3 (Bước 4/5): đang đánh boss Don Swan!", "fight_donswan")
        equipWeapon(_G.SelectWeapon)
        engageTarget(donSwan, donSwan.Name, _G.SelectWeapon)
        return true
    elseif donSwanEngaged then
        donSwanEngaged = false
        donSwanKilledThisRun = true
        kingRedHeadFailCount = 0
        lastBeginAttemptAt = -math.huge
        setSea3Status("Đã hạ Don Swan! Chuyển sang gặp King Red Head đánh rip_indra...", "donswan_done")
        return true
    end

    -- Thử kiểm tra 1 lần mỗi 15s xem có thể vào thẳng rip_indra không (chỉ xác nhận khi rip_indra THẬT sự xuất hiện trong workspace.Enemies!)
    if (os.clock() - lastBeginAttemptAt) >= 15 then
        lastBeginAttemptAt = os.clock()
        invokeSea3Remote("ZQuestProgress", "Begin")
        task.wait(1.0)
        if findBoss("rip_indra", false) then
            donSwanKilledThisRun = true
            return true
        end
    end

    -- Bay / dịch chuyển vào phòng Don Swan qua cổng Mansion để đánh Boss Don Swan!
    clearFarmTarget()
    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp or (hrp.Position - SEA3_POINTS.DonSwanRoom.Position).Magnitude > 180 then
        if (os.clock() - lastDonSwanEntranceAt) >= 4 then
            lastDonSwanEntranceAt = os.clock()
            invokeSea3Remote("requestEntrance", SEA3_POINTS.DonSwanEntrance)
            task.wait(0.8)
        end
        hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp or (hrp.Position - SEA3_POINTS.DonSwanRoom.Position).Magnitude > 120 then
            travelSea3("phòng Don Swan (Mansion)", SEA3_POINTS.DonSwanRoom, function()
                return (not sea3CanContinue()) or (findBoss("Don Swan", false) ~= nil)
            end)
        end
    else
        holdWaitHover(SEA3_POINTS.DonSwanRoom.Position)
    end
    setSea3Status("Mở Biển 3 (Bước 4/5): đang chờ boss Don Swan xuất hiện (có thể đổi server cho nhanh)...", "wait_donswan")
    task.wait(0.8)
    return true
end

Sea3Quest.GetStatus = function()
    return lastSea3QuestStatus
end

Sea3Quest.GetDiagnostic = function()
    local zCheck, bartiloStep, hasFlamingo = refreshSea3State(true)
    local swanNearby = findMob("Swan Pirate", false) ~= nil
    local jeremyAlive = findBoss("Jeremy", true) ~= nil
    local donSwanAlive = findBoss("Don Swan", true) ~= nil
    local indraAlive = findBoss("rip_indra", true) ~= nil
    local questHud = hasClassicQuestGuiVisible() and "Đang nhận" or "Chưa nhận"
    return string.format(
        "Sea %d | Cấp %d | NV HUD: %s\nBartilo: %s/3 | Swan Pirate gần: %s | Jeremy: %s\nMở phòng Don Swan (Trevor): %s | Don Swan: %s\nZQuestProgress(Check): %s | rip_indra: %s\nTrạng thái: %s",
        WorldSea,
        getPlayerLevel(),
        questHud,
        tostring(bartiloStep),
        tostring(swanNearby),
        tostring(jeremyAlive),
        tostring(hasFlamingo),
        tostring(donSwanAlive),
        tostring(zCheck),
        tostring(indraAlive),
        tostring(lastSea3QuestStatus)
    )
end
end)()
-- ====== Tự động làm Saber Puzzle để mở khóa điều kiện Haki Quan Sát (tương thích StreamingEnabled + Update 30) ======
local SaberQuest = {}
do
local lastSaberQuestStatus = "Chờ bật Tự động làm Saber Puzzle"
local saberCompletionNotified = false
local lastSaberInventoryCheck = -math.huge
local cachedSaberOwned = false
local lastSaberProgressCheck = -math.huge
local cachedSaberProg = nil
local lastSaberStageNotified = ""
local platesDoneLocal = false

local SABER_POINTS = {
    JungleStart = CFrame.new(-1612.559, 38.0, 148.720),
    Torch = CFrame.new(-1610.008, 14.0, 164.002),
    BurnWall = CFrame.new(1114.615, 16.0, 4350.228),
    Water = CFrame.new(1397.229, 39.0, -1320.852),
    SickMan = CFrame.new(1458.543, 90.0, -1390.349),
    RichMan = CFrame.new(-910.980, 18.0, 4078.146),
    MobLeader = CFrame.new(-2852.902, 18.0, 5367.724),
    RelicSlot = CFrame.new(-1405.420, 32.0, 5.624),
    SaberExpert = CFrame.new(-1458.895, 32.0, -50.634),
}

local function setSaberQuestStatus(message, stageKey)
    lastSaberQuestStatus = tostring(message or "Đang kiểm tra tiến độ Saber Puzzle")
    if stageKey and stageKey ~= lastSaberStageNotified then
        lastSaberStageNotified = stageKey
        notify("⚔️ Saber Puzzle", lastSaberQuestStatus, 5)
    end
end

local function getSaberCommF()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if commF and commF:IsA("RemoteFunction") then return commF end
    return nil
end

local function invokeSaberProgress(action, ...)
    local commF = getSaberCommF()
    if not commF then return false, "Không tìm thấy RemoteFunction CommF_." end
    if action == nil then
        return pcall(function() return commF:InvokeServer("ProQuestProgress") end)
    end
    local args = table.pack(...)
    return pcall(function()
        return commF:InvokeServer("ProQuestProgress", action, table.unpack(args, 1, args.n))
    end)
end

local function getServerSaberProgress(force)
    if not force and os.clock() - lastSaberProgressCheck < 1.5 then
        return cachedSaberProg
    end
    lastSaberProgressCheck = os.clock()
    local ok, res = invokeSaberProgress()
    cachedSaberProg = (ok and type(res) == "table") and res or nil
    return cachedSaberProg
end

local function findQuestTool(toolName)
    local character = Player.Character
    local backpack = Player:FindFirstChildOfClass("Backpack")
    local lowW = string.lower(toolName)
    for _, container in ipairs({character, backpack}) do
        if container then
            local exact = container:FindFirstChild(toolName)
            if exact and exact:IsA("Tool") then return exact end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and string.lower(item.Name):find(lowW, 1, true) then
                    return item
                end
            end
        end
    end
    return nil
end

local function equipQuestTool(toolName)
    local tool = findQuestTool(toolName)
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not tool or not humanoid then return nil end
    if tool.Parent ~= character then
        pcall(function() humanoid:EquipTool(tool) end)
        task.wait(0.18)
    end
    return findQuestTool(toolName) or tool
end

local function inventoryContainsSaber(inventory)
    if type(inventory) ~= "table" then return false end
    for _, entry in pairs(inventory) do
        if type(entry) == "table" then
            local name = entry.Name or entry.name
            if name == "Saber" then return true end
        elseif tostring(entry) == "Saber" then
            return true
        end
    end
    return false
end

local function playerOwnsSaber()
    if findQuestTool("Saber") then
        cachedSaberOwned = true
        return true
    end
    if cachedSaberOwned then return true end
    if os.clock() - lastSaberInventoryCheck < 5 then return false end
    lastSaberInventoryCheck = os.clock()
    local commF = getSaberCommF()
    if not commF then return false end
    local ok, inventory = pcall(function()
        return commF:InvokeServer("getInventoryWeapons")
    end)
    cachedSaberOwned = ok and inventoryContainsSaber(inventory) or false
    return cachedSaberOwned
end

local function resolveQuestPart(object)
    if not object then return nil end
    if object:IsA("BasePart") then return object end
    if object:IsA("Model") and object.PrimaryPart then return object.PrimaryPart end
    return object:FindFirstChildWhichIsA("BasePart", true)
end

local function questPartIsOpen(part)
    return part ~= nil and (part.CanCollide == false or part.Transparency >= 0.9)
end

local function getIslandMapFolder(names)
    local map = workspace:FindFirstChild("Map")
    if not map then return nil end
    for _, n in ipairs(names) do
        local f = map:FindFirstChild(n)
        if f then return f end
    end
    return nil
end

local function touchQuestPart(part, tool)
    if not part then return false end
    local character = Player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return false end
    local toolHandle = tool and (tool:FindFirstChild("Handle") or resolveQuestPart(tool))
    local toucher = toolHandle or rootPart
    if type(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(toucher, part, 0)
            task.wait(0.1)
            firetouchinterest(toucher, part, 1)
        end)
    end
    pcall(function()
        rootPart.CFrame = part.CFrame * CFrame.new(0, 2, 0)
        rootPart.AssemblyLinearVelocity = Vector3.zero
    end)
    return true
end

local function travelSaberQuest(label, targetCFrame)
    if not _G.AutoSaberQuest or not modeCanMove("saber") then return false end
    clearFarmTarget()
    setSaberQuestStatus("Đang đến " .. label)
    return toTarget(targetCFrame)
end

local function finishSaberQuest()
    _G.AutoSaberQuest = false
    stopFarmMovement()
    setSaberQuestStatus("Hoàn thành: đã sở hữu Saber; có thể mua Haki Quan Sát khi đủ cấp 300 và 750.000 Beli.")
    if not saberCompletionNotified then
        saberCompletionNotified = true
        notify(
            "Saber Puzzle hoàn thành",
            "Đã nhận Saber. Khi đạt cấp 300 và có 750.000 Beli, hãy bấm Mua Haki Quan Sát.",
            8
        )
    end
end

local function pressJunglePlates()
    -- Bay tới Jungle trước để Map.Jungle tải xong (không bao giờ chờ cả Desert!)
    local junglePos = WorldResolver.GetLiveIslandPos("Jungle")
    local startCF = junglePos and CFrame.new(junglePos + Vector3.new(0, 20, 0)) or SABER_POINTS.JungleStart
    local jungle = getIslandMapFolder({"Jungle"})
    if not jungle then
        if not travelSaberQuest("Jungle (5 nút Saber)", startCF) then return false end
        task.wait(0.5)
        jungle = getIslandMapFolder({"Jungle"})
    end
    local plates = jungle and jungle:FindFirstChild("QuestPlates")
    if not plates then
        -- Thử gọi GetTorch luôn phòng trường hợp cửa đã mở sẵn hoặc cấu trúc Update 30 khác
        invokeSaberProgress("GetTorch")
        platesDoneLocal = true
        task.wait(0.5)
        return true
    end
    local plateDoor = resolveQuestPart(plates:FindFirstChild("Door"))
    if questPartIsOpen(plateDoor) then
        platesDoneLocal = true
        return true
    end

    setSaberQuestStatus("Bước 1/6: Đang kích hoạt 5 nút tại Jungle", "plates")
    for index = 1, 5 do
        if not _G.AutoSaberQuest or not modeCanMove("saber") then return false end
        local plate = plates:FindFirstChild("Plate" .. index)
        local button = plate and resolveQuestPart(plate:FindFirstChild("Button") or plate)
        if button then
            if not toTarget(button.CFrame * CFrame.new(0, 2, 0)) then return false end
            touchQuestPart(button)
            task.wait(0.35)
        end
    end
    platesDoneLocal = true
    lastSaberProgressCheck = -math.huge
    setSaberQuestStatus("Đã bấm 5 nút Jungle; tiếp tục lấy Đuốc (Torch)", "plates_done")
    task.wait(0.6)
    return true
end

local function handleTorchStage()
    local torch = findQuestTool("Torch")
    if not torch then
        setSaberQuestStatus("Bước 2/6: Đang lấy Đuốc (Torch) tại Jungle", "get_torch")
        invokeSaberProgress("GetTorch")
        task.wait(0.45)
        torch = findQuestTool("Torch")
        if not torch then
            local jungle = getIslandMapFolder({"Jungle"})
            local torchPart = jungle and resolveQuestPart(jungle:FindFirstChild("Torch", true))
            local target = torchPart and (torchPart.CFrame * CFrame.new(0, 2, 0)) or SABER_POINTS.Torch
            if travelSaberQuest("phòng Torch ở Jungle", target) then
                task.wait(0.35)
                jungle = getIslandMapFolder({"Jungle"})
                torchPart = jungle and resolveQuestPart(jungle:FindFirstChild("Torch", true))
                touchQuestPart(torchPart)
                invokeSaberProgress("GetTorch")
                task.wait(0.6)
            end
            return
        end
    end

    -- Có Torch -> bay sang Desert (giờ mới cần tải Desert!), đốt bức tường Burn!
    setSaberQuestStatus("Bước 3/6: Mang Đuốc sang Sa Mạc đốt tường lấy Cup", "burn_wall")
    torch = equipQuestTool("Torch")
    invokeSaberProgress("DestroyTorch")
    local desert = getIslandMapFolder({"Desert"})
    local burnFolder = desert and desert:FindFirstChild("Burn")
    local burnPart = burnFolder and resolveQuestPart(burnFolder:FindFirstChild("Part") or burnFolder)
    local desertIslandPos = WorldResolver.GetLiveIslandPos("Desert")
    local target = (burnPart and (burnPart.CFrame * CFrame.new(0, 2, 0)))
        or (desertIslandPos and CFrame.new(desertIslandPos + Vector3.new(0, 12, 0)))
        or SABER_POINTS.BurnWall
    if travelSaberQuest("bức tường cháy tại Desert", target) then
        task.wait(0.45)
        desert = getIslandMapFolder({"Desert"})
        burnFolder = desert and desert:FindFirstChild("Burn")
        burnPart = burnFolder and resolveQuestPart(burnFolder:FindFirstChild("Part") or burnFolder)
        torch = equipQuestTool("Torch") or torch
        if burnPart then
            toTarget(burnPart.CFrame * CFrame.new(0, 2, 0))
            touchQuestPart(burnPart, torch)
        end
        invokeSaberProgress("DestroyTorch")
        lastSaberProgressCheck = -math.huge
        task.wait(0.8)
    end
end

local function handleSickManStage()
    local cup = findQuestTool("Cup")
    if not cup then
        setSaberQuestStatus("Bước 4/6: Đang lấy Cốc (Cup) tại Sa Mạc", "get_cup")
        invokeSaberProgress("GetCup")
        task.wait(0.5)
        cup = findQuestTool("Cup")
        if not cup then
            local desert = getIslandMapFolder({"Desert"})
            local cupPart = desert and resolveQuestPart(desert:FindFirstChild("Cup", true))
            local target = cupPart and (cupPart.CFrame * CFrame.new(0, 2, 0)) or SABER_POINTS.BurnWall
            if travelSaberQuest("Cup trong căn nhà Desert", target) then
                task.wait(0.4)
                desert = getIslandMapFolder({"Desert"})
                cupPart = desert and resolveQuestPart(desert:FindFirstChild("Cup", true))
                touchQuestPart(cupPart)
                invokeSaberProgress("GetCup")
                task.wait(0.6)
            end
            return
        end
    end

    cup = equipQuestTool("Cup")
    local isFull = cup and (cup:FindFirstChild("Water", true) or cup:FindFirstChild("Liquid", true) or cup:FindFirstChild("Full", true)) ~= nil

    if not isFull then
        setSaberQuestStatus("Bước 4/6: Hứng nước tại Đảo Băng (Frozen Village)", "fill_cup")
        invokeSaberProgress("FillCup", cup)
        task.wait(0.35)
        isFull = cup and (cup:FindFirstChild("Water", true) or cup:FindFirstChild("Liquid", true) or cup:FindFirstChild("Full", true)) ~= nil
        if not isFull then
            if travelSaberQuest("nguồn nước tại Frozen Village", SABER_POINTS.Water) then
                local equippedCup = equipQuestTool("Cup") or cup
                local frozen = getIslandMapFolder({"Frozen Village", "Ice", "Snow"})
                local waterDrop = frozen and frozen:FindFirstChild("Water", true)
                if waterDrop then
                    touchQuestPart(resolveQuestPart(waterDrop), equippedCup)
                end
                invokeSaberProgress("FillCup", equippedCup)
                task.wait(0.8)
            end
            return
        end
    end

    setSaberQuestStatus("Bước 4/6: Đưa nước cho Sick Man (Frozen Village)", "sick_man")
    local sickPos = WorldResolver.FindLiveNpcPos("Sick Man", SABER_POINTS.SickMan.Position, false, "Frozen Village")
    local sickCF = sickPos and CFrame.new(sickPos) or SABER_POINTS.SickMan
    if travelSaberQuest("Sick Man tại Frozen Village", sickCF) then
        local equippedCup = equipQuestTool("Cup") or cup
        invokeSaberProgress("SickMan", equippedCup)
        invokeSaberProgress("SickMan")
        lastSaberProgressCheck = -math.huge
        task.wait(0.7)
    end
end

local function handleRichSonStage(richStatus)
    if richStatus == 0 or tostring(richStatus) == "0" then
        setSaberQuestStatus("Bước 5/6: Đánh Mob Leader tại Mob Island", "mob_leader")
        local mobLeader = findBoss("Mob Leader")
        if mobLeader then
            engageTarget(mobLeader, mobLeader.Name, _G.SelectWeapon, true)
        else
            clearFarmTarget()
            local mlPos = WorldResolver.GetLiveBossPos("Mob Leader", SABER_POINTS.MobLeader.Position)
            travelSaberQuest("Mob Island (Mob Leader)", mlPos and CFrame.new(mlPos) or SABER_POINTS.MobLeader)
            task.wait(0.6)
        end
        return
    end

    setSaberQuestStatus("Bước 5/6: Nói chuyện với Rich Man (Pirate Village) nhận Relic", "rich_man")
    invokeSaberProgress("RichSon")
    task.wait(0.35)
    if findQuestTool("Relic") then
        lastSaberProgressCheck = -math.huge
        return
    end
    local richPos = WorldResolver.FindLiveNpcPos("Rich Man", SABER_POINTS.RichMan.Position, false, "Pirate Village")
    local richCF = richPos and CFrame.new(richPos) or SABER_POINTS.RichMan
    if travelSaberQuest("Rich Man tại Pirate Village", richCF) then
        invokeSaberProgress("RichSon")
        lastSaberProgressCheck = -math.huge
        task.wait(0.7)
    end
end

SaberQuest.Step = function()
    if not _G.AutoSaberQuest then return end
    if WorldSea ~= 1 then
        setSaberQuestStatus("Saber Puzzle chỉ thực hiện tại Biển 1.")
        clearFarmTarget()
        return
    end
    local level = getPlayerLevel()
    if level < 200 then
        setSaberQuestStatus("Cần đạt cấp 200 để làm Saber Puzzle; hiện tại cấp " .. level .. ".")
        clearFarmTarget()
        return
    end
    if playerOwnsSaber() then
        finishSaberQuest()
        return
    end

    -- ĐỌC TRỰC TIẾP TIẾN ĐỘ TỪ SERVER (KHÔNG BAO GIỜ CHỜ CẢ JUNGLE + DESERT CÙNG TẢI!)
    local prog = getServerSaberProgress(false)
    local usedRelic = prog and prog.UsedRelic == true
    local usedTorch = prog and prog.UsedTorch == true

    -- Bước 6: Đã đặt Relic (hoặc phòng Saber Expert đã mở) -> Bay tới Jungle đánh Saber Expert!
    local jungleNow = getIslandMapFolder({"Jungle"})
    local finalFolder = jungleNow and jungleNow:FindFirstChild("Final")
    local finalPart = finalFolder and resolveQuestPart(finalFolder:FindFirstChild("Part") or finalFolder)
    if usedRelic or questPartIsOpen(finalPart) then
        setSaberQuestStatus("Bước 6/6: Đánh trùm Saber Expert tại Jungle!", "saber_expert")
        local saberExpert = findBoss("Saber Expert")
        if saberExpert then
            engageTarget(saberExpert, saberExpert.Name, _G.SelectWeapon, true)
        else
            clearFarmTarget()
            local sePos = WorldResolver.GetLiveBossPos("Saber Expert", SABER_POINTS.SaberExpert.Position)
            travelSaberQuest("phòng Saber Expert (Jungle)", sePos and CFrame.new(sePos) or SABER_POINTS.SaberExpert)
            task.wait(0.6)
        end
        return
    end

    -- Đang cầm Relic -> bay tới Jungle đặt Relic mở phòng Saber Expert
    local relic = findQuestTool("Relic")
    if relic then
        setSaberQuestStatus("Bước 6/6: Mang Relic tới Jungle mở phòng Saber Expert", "place_relic")
        relic = equipQuestTool("Relic")
        if travelSaberQuest("khe đặt Relic tại Jungle", SABER_POINTS.RelicSlot) then
            task.wait(0.35)
            jungleNow = getIslandMapFolder({"Jungle"})
            finalFolder = jungleNow and jungleNow:FindFirstChild("Final")
            finalPart = finalFolder and resolveQuestPart(finalFolder:FindFirstChild("Part") or finalFolder)
            relic = equipQuestTool("Relic") or relic
            touchQuestPart(finalPart, relic)
            invokeSaberProgress("PlaceRelic")
            lastSaberProgressCheck = -math.huge
            task.wait(0.8)
        end
        return
    end

    -- Kiểm tra tiến độ Rich Man / Mob Leader (nếu đã qua bước Sick Man)
    local sickOk, sickStatus = invokeSaberProgress("SickMan")
    local sickDone = sickOk and (sickStatus == 0 or tostring(sickStatus) == "0")
    if sickDone then
        local richOk, richStatus = invokeSaberProgress("RichSon")
        if richOk then
            handleRichSonStage(richStatus)
            return
        end
    end

    -- Nếu đã đốt tường Desert (hoặc đã có Cup trên người) -> làm bước Sick Man
    if usedTorch or findQuestTool("Cup") then
        handleSickManStage()
        return
    end

    -- Nếu đã bấm xong 5 nút Jungle (hoặc đã có Torch trên người) -> lấy Torch & đốt tường Desert
    local platesOpen = platesDoneLocal
    if not platesOpen and jungleNow then
        local plates = jungleNow:FindFirstChild("QuestPlates")
        local plateDoor = plates and resolveQuestPart(plates:FindFirstChild("Door"))
        if questPartIsOpen(plateDoor) then platesOpen = true end
    end
    if platesOpen or findQuestTool("Torch") then
        handleTorchStage()
        return
    end

    -- Bước 1: Bay tới Jungle bấm 5 nút QuestPlates
    pressJunglePlates()
end

SaberQuest.GetStatus = function()
    return lastSaberQuestStatus
end

SaberQuest.PrepareStart = function()
    saberCompletionNotified = false
    cachedSaberOwned = false
    platesDoneLocal = false
    lastSaberStageNotified = ""
    lastSaberInventoryCheck = -math.huge
    lastSaberProgressCheck = -math.huge
    setSaberQuestStatus("Đang kiểm tra tiến độ Saber Puzzle từ server...")
end
end

-- ====== Tự động làm nhiệm vụ & mua Electric V1 (Update 30 — Skylands / Mad Scientist / Lightning Bolt) ======
;(function()
local ElectricV1Quest = {}
local lastElecStatus = "Chờ bật Tự động NV Electric V1"
local lastElecStageNotified = ""
local elecRemoteProbed = false
local talkedToScientist = false
local lightningTurnedIn = false
local lastTravelSea1At = -math.huge
local lastCloudScanAt = 0
local cachedCloudTarget = nil
local cachedCloudPos = nil
local cachedCloudKind = nil
local patrolIndex = 1
local lastPatrolSwitchAt = 0
local lastBeliWarnAt = -math.huge
local scientistAnchorIndex = 1
local anchorWaitStartAt = 0
local anchorFullSweepDone = false

local function getLiveSkylandsCenter()
    if WorldResolver and WorldResolver.GetLiveIslandPos then
        local liveSky = WorldResolver.GetLiveIslandPos("Skylands")
            or WorldResolver.GetLiveIslandPos("Lower Skylands")
            or WorldResolver.GetLiveIslandPos("Sky Island")
        if liveSky then
            return Vector3.new(liveSky.X, math.max(liveSky.Y, 130), liveSky.Z)
        end
    end
    return Vector3.new(-4839, 725, -2620)
end

local function hasSolidGroundAt(pos)
    if not pos then return false, nil end
    local ok, hit = pcall(function()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = Player.Character and { Player.Character } or {}
        return workspace:Raycast(pos + Vector3.new(0, 12, 0), Vector3.new(0, -65, 0), params)
    end)
    if ok and hit and hit.Instance then
        if hit.Material ~= Enum.Material.Water and hit.Position.Y >= 6 then
            return true, hit.Position
        end
    end
    return false, nil
end

-- Luôn giữ độ cao an toàn trên mặt biển (Y >= 120) cho mọi điểm quét chưa xác nhận đất liền -> KHÔNG BAO GIỜ rơi xuống biển!
local function getLiveScientistAnchors()
    local skyCenter = getLiveSkylandsCenter()
    return {
        Vector3.new(skyCenter.X, math.max(skyCenter.Y + 25, 135), skyCenter.Z), -- Tâm đảo Skylands thực tế (từ Locations U30)
        Vector3.new(-4839, 735, -2620), -- Tầng trung tâm Lower Skylands
        Vector3.new(-4955, 415, -2908), -- Tầng thấp Lower Skylands (khu bến/đảo dưới)
        Vector3.new(-5148, 470, -2332), -- Tầng giữa Lower Skylands
        Vector3.new(-4721, 865, -1950), -- Cầu mây phía trên Lower Skylands
        Vector3.new(-5360, 140, -2165), -- Quét tầng gốc đá Skylands ở độ cao an toàn Y=140 (không chạm nước!)
    }
end

local function getLiveCloudPatrol()
    local skyCenter = getLiveSkylandsCenter()
    return {
        Vector3.new(skyCenter.X, math.max(skyCenter.Y + 35, 160), skyCenter.Z),
        Vector3.new(-4860, 740, -2610),
        Vector3.new(-5080, 765, -2420),
        Vector3.new(-4620, 775, -2460),
        Vector3.new(-4820, 820, -2180),
        Vector3.new(-4721, 870, -1950),
        Vector3.new(-5160, 685, -2790),
    }
end

local function rescueFromWaterIfNeeded()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return false end
    local okSt, st = pcall(function() return hum:GetState() end)
    local isSwimming = (okSt and st == Enum.HumanoidStateType.Swimming)
    if isSwimming or (hrp.Position.Y < 16 and not hasSolidGroundAt(hrp.Position)) then
        local safePos = Vector3.new(hrp.Position.X, 135, hrp.Position.Z)
        pcall(function()
            hrp.CFrame = CFrame.new(safePos)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        holdWaitHover(safePos)
        return true
    end
    return false
end

local function flyAndHoldSafe(destPos, allowLand, earlyStopFn)
    if not destPos then return false end
    local targetVec = destPos
    if not allowLand then
        targetVec = Vector3.new(destPos.X, math.max(destPos.Y, 120), destPos.Z)
    else
        local okG, groundPos = hasSolidGroundAt(destPos)
        if okG and groundPos then
            targetVec = Vector3.new(destPos.X, math.max(destPos.Y, groundPos.Y + 3.5), destPos.Z)
        else
            -- Không có đất liền bên dưới (hoặc map đang stream) -> bay cao & treo trên không, TUYỆT ĐỐI không rơi xuống biển!
            targetVec = Vector3.new(destPos.X, math.max(destPos.Y, 45), destPos.Z)
        end
    end

    local arrived = toTarget(CFrame.new(targetVec), earlyStopFn)
    -- Sau khi toTarget() nhả FlightBV, lập tức khóa holdWaitHover nếu không có mặt đất vững phía dưới!
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        if (not allowLand) or (not hasSolidGroundAt(hrp.Position)) then
            holdWaitHover(Vector3.new(hrp.Position.X, math.max(hrp.Position.Y, targetVec.Y), hrp.Position.Z))
        end
    end
    return arrived
end

local function setElecStatus(msg, stageKey)
    lastElecStatus = tostring(msg or "Đang xử lý NV Electric V1")
    if stageKey and stageKey ~= lastElecStageNotified then
        lastElecStageNotified = stageKey
        notify("⚡ NV Electric V1", lastElecStatus, 5)
    end
end

local function hasElectricV1()
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({char, bp}) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    if low == "electro" or low == "electric" then
                        return true, item
                    end
                end
            end
        end
    end
    return false, nil
end

local function findLightningBoltTool()
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({char, bp}) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    local tip = string.lower(tostring(item.ToolTip or ""))
                    if tip ~= "blox fruit" and not item:FindFirstChild("EatRemote") then
                        if string.find(low, "lightning", 1, true)
                            or string.find(low, "bolt", 1, true)
                            or string.find(low, "tia sét", 1, true)
                            or string.find(low, "thunder", 1, true) then
                            if low ~= "electric" and low ~= "electro" and low ~= "electric claw" then
                                return item
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function tryBuyElectroRemote()
    local ok = false
    runFeature("Mua Electric V1", function()
        safeCommF("BuyElectro")
        task.wait(0.45)
        if not hasElectricV1() then
            safeCommF("BuyElectro", true)
            task.wait(0.2)
            safeCommF("BuyElectro")
            task.wait(0.45)
        end
        if not hasElectricV1() then
            safeCommF("BuyElectro", "1")
            task.wait(0.15)
            safeCommF("BuyElectro", "2")
            task.wait(0.45)
        end
        ok = hasElectricV1()
    end)
    return ok
end

local function getObjectPos(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
        local hrp = obj:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then return hrp.Position end
        local p = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
        if p then return p.Position end
    end
    return nil
end

local function findMadScientistNpc()
    local candidates = {"mad scientist", "electric teacher", "electro teacher", "scientist", "nhà khoa học"}
    local function matchesName(name)
        local low = string.lower(tostring(name or ""))
        for _, wanted in ipairs(candidates) do
            if string.find(low, wanted, 1, true) then return true end
        end
        return false
    end

    -- 1. Quét workspace.NPCs (chuẩn nhất khi đảo đã stream)
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, child in ipairs(npcs:GetChildren()) do
            if matchesName(child.Name) then
                local pos = getObjectPos(child)
                if pos then return child, pos end
            end
        end
    end

    -- 2. Quét trong các thư mục Skylands của workspace.Map (phòng Update 30 đặt NPC bên trong Map)
    local map = workspace:FindFirstChild("Map")
    if map then
        for _, folder in ipairs(map:GetChildren()) do
            local fl = string.lower(folder.Name)
            if fl:find("sky", 1, true) then
                for _, desc in ipairs(folder:GetDescendants()) do
                    if desc:IsA("Model") and matchesName(desc.Name) then
                        local pos = getObjectPos(desc)
                        if pos then return desc, pos end
                    end
                end
            end
        end
    end

    -- 3. Dùng WorldResolver (CHỈ chấp nhận khi found == true, TUYỆT ĐỐI không nhận fallback giả!)
    if WorldResolver and WorldResolver.FindExactNamedNpcPos then
        local exactPos, found, exactModel = WorldResolver.FindExactNamedNpcPos(
            {"Mad Scientist", "Electric Teacher", "Electro Teacher"},
            getLiveSkylandsCenter(),
            4500
        )
        if found and exactPos then
            return exactModel, exactPos
        end
    end
    return nil, nil
end

local function clickDialogueOption1()
    pcall(function()
        local pGui = Player:FindFirstChild("PlayerGui")
        local mainGui = pGui and pGui:FindFirstChild("Main")
        local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
        if not dlg or not dlg.Visible then return end
        local opt1 = dlg:FindFirstChild("Option1") or dlg:FindFirstChild("Option1", true)
        if opt1 and opt1:IsA("GuiButton") and opt1.Visible then
            local gc = getconnections or (getgenv and getgenv().getconnections)
            if type(gc) == "function" then
                for _, sigName in ipairs({"Activated", "MouseButton1Click"}) do
                    local sig = opt1[sigName]
                    if sig then
                        for _, conn in ipairs(gc(sig)) do
                            if conn and type(conn.Fire) == "function" then
                                pcall(function() conn:Fire() end)
                            end
                        end
                    end
                end
            end
            if type(firesignal) == "function" then
                pcall(function() firesignal(opt1.MouseButton1Click) end)
                pcall(function() firesignal(opt1.Activated) end)
            end
        end
    end)
end

local function interactTarget(obj)
    if not obj or not obj.Parent then return end
    local firePrompt = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
    local fireClick = (type(fireclickdetector) == "function" and fireclickdetector)
        or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
    local fireTouch = (type(firetouchinterest) == "function" and firetouchinterest)
        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)

    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    local prompt = obj:IsA("ProximityPrompt") and obj or obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt and firePrompt then
        pcall(function() firePrompt(prompt) end)
    end
    local cd = obj:IsA("ClickDetector") and obj or obj:FindFirstChildWhichIsA("ClickDetector", true)
    if cd and fireClick then
        pcall(function() fireClick(cd) end)
    end
    if hrp and fireTouch then
        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
        if part and part:FindFirstChildOfClass("TouchTransmitter") then
            pcall(function()
                fireTouch(hrp, part, 0)
                task.wait(0.05)
                fireTouch(hrp, part, 1)
            end)
        end
    end
    task.wait(0.25)
    clickDialogueOption1()
    task.wait(0.2)
    clickDialogueOption1()
end

local function findDroppedLightningBolt()
    local skyCenter = getLiveSkylandsCenter()
    for _, obj in ipairs(workspace:GetChildren()) do
        local low = string.lower(obj.Name)
        if (string.find(low, "lightning", 1, true) or string.find(low, "bolt", 1, true))
            and not string.find(low, "fruit", 1, true) then
            local pos = getObjectPos(obj)
            if pos and (pos - skyCenter).Magnitude <= 3500 then
                return obj, pos
            end
        end
    end
    return nil, nil
end

local function isDarkStormCloudPart(part)
    if not part or not part:IsA("BasePart") then return false end
    if part.Transparency >= 0.95 then return false end
    local c = part.Color
    -- Mây bình thường ở Skylands màu trắng sáng (> 0.78); mây bão nhấp nháy màu xám tối / xanh xám (< 0.62)
    local isDarkGray = (c.R < 0.62 and c.G < 0.62 and c.B < 0.68)
        and (math.abs(c.R - c.G) < 0.16)
    return isDarkGray
end

local function hasLightningEffect(inst)
    for _, d in ipairs(inst:GetDescendants()) do
        if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Sparkles") or d:IsA("PointLight") or d:IsA("Trail") then
            return true
        end
        if d:IsA("Sound") then
            local low = string.lower(d.Name)
            if string.find(low, "thunder", 1, true) or string.find(low, "lightning", 1, true) or string.find(low, "zap", 1, true) then
                return true
            end
        end
    end
    return false
end

local function findStormCloudTarget()
    local now = os.clock()
    if cachedCloudTarget and cachedCloudTarget.Parent and (now - lastCloudScanAt) < 0.8 then
        local p = getObjectPos(cachedCloudTarget)
        if p then return cachedCloudTarget, p, cachedCloudKind end
    end
    lastCloudScanAt = now
    cachedCloudTarget, cachedCloudPos, cachedCloudKind = nil, nil, nil

    local skyCenter = getLiveSkylandsCenter()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local refPos = hrp and hrp.Position or skyCenter

    -- 1. Kiểm tra workspace.Enemies quanh Skylands (nếu đám mây bão được game tạo dạng mục tiêu có Humanoid)
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            local low = string.lower(mob.Name)
            if string.find(low, "cloud", 1, true) or string.find(low, "storm", 1, true)
                or string.find(low, "lightning", 1, true) or string.find(low, "thunder", 1, true) then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local pos = getObjectPos(mob)
                if pos and (not hum or hum.Health > 0) and (pos - skyCenter).Magnitude <= 3500 then
                    cachedCloudTarget, cachedCloudPos, cachedCloudKind = mob, pos, "enemy"
                    return mob, pos, "enemy"
                end
            end
        end
    end

    -- 2. Quét trong Map (ưu tiên thư mục Skylands / Sky) & _WorldOrigin / Effects để tìm mây bão tối màu hoặc có chớp điện
    local scanRoots = {}
    local map = workspace:FindFirstChild("Map")
    if map then
        for _, child in ipairs(map:GetChildren()) do
            local low = string.lower(child.Name)
            if string.find(low, "sky", 1, true) or string.find(low, "cloud", 1, true) or string.find(low, "storm", 1, true) then
                table.insert(scanRoots, child)
            end
        end
    end
    local origin = workspace:FindFirstChild("_WorldOrigin")
    if origin then table.insert(scanRoots, origin) end
    local effects = workspace:FindFirstChild("Effects")
    if effects then table.insert(scanRoots, effects) end

    local bestObj, bestPos, bestKind, bestScore = nil, nil, nil, math.huge
    for _, root in ipairs(scanRoots) do
        for _, desc in ipairs(root:GetDescendants()) do
            if desc:IsA("BasePart") or desc:IsA("Model") then
                local low = string.lower(desc.Name)
                local isNamedStorm = string.find(low, "storm", 1, true)
                    or string.find(low, "thunder", 1, true)
                    or string.find(low, "lightning", 1, true)
                    or string.find(low, "darkcloud", 1, true)
                    or string.find(low, "dark_cloud", 1, true)
                    or string.find(low, "electriccloud", 1, true)
                    or string.find(low, "bolt", 1, true)
                local isCloud = string.find(low, "cloud", 1, true)
                if isNamedStorm or isCloud then
                    local pos = getObjectPos(desc)
                    if pos and pos.Y >= 50 and pos.Y <= 2200 and (pos - skyCenter).Magnitude <= 3000 then
                        local part = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
                        local hasPrompt = desc:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
                            or desc:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
                            or (part and part:FindFirstChildOfClass("TouchTransmitter") ~= nil)
                        local hasHum = desc:FindFirstChildOfClass("Humanoid") ~= nil
                        local darkColor = part and isDarkStormCloudPart(part)
                        local hasFx = (isNamedStorm or darkColor or hasPrompt) and hasLightningEffect(desc)

                        if isNamedStorm or hasPrompt or hasHum or darkColor or hasFx then
                            local kind = hasHum and "enemy" or (hasPrompt and "interactive" or "breakable")
                            local bonus = (isNamedStorm and -1500 or 0) + (hasFx and -800 or 0) + (hasPrompt and -600 or 0) + (darkColor and -400 or 0)
                            local score = (pos - refPos).Magnitude + bonus
                            if score < bestScore then
                                bestScore = score
                                bestObj, bestPos, bestKind = desc, pos, kind
                            end
                        end
                    end
                end
            end
        end
    end

    cachedCloudTarget, cachedCloudPos, cachedCloudKind = bestObj, bestPos, bestKind
    return bestObj, bestPos, bestKind
end

local function finishElectricV1Quest()
    _G.AutoElectricV1Quest = false
    clearFarmTarget()
    stopFarmMovement()
    setElecStatus("Hoàn thành: đã sở hữu & trang bị Electric V1!", "done")
end

ElectricV1Quest.Step = function()
    if not _G.AutoElectricV1Quest or not modeCanMove("electric_v1") then return end

    -- Bước 0: Đã có Electric V1 -> hoàn thành ngay
    if hasElectricV1() then
        finishElectricV1Quest()
        return
    end

    -- Bước 1: Thử mua thẳng qua remote 1 lần (nếu tài khoản đã mở khóa trước Update 30 -> nhận luôn ở mọi Biển!)
    if not elecRemoteProbed then
        elecRemoteProbed = true
        if getPlayerBeli() >= 500000 then
            setElecStatus("Bước 1/4: Kiểm tra mua nhanh Electric V1 (500.000 Beli)...")
            if tryBuyElectroRemote() then
                finishElectricV1Quest()
                return
            end
        end
    end

    -- Bước 2: Nếu đang ở Biển 2 / Biển 3 -> tự động chuyển về Biển 1 (Skylands) làm NV Lightning Bolt
    if WorldSea ~= 1 then
        setElecStatus("Bước 2/4: Đang chuyển về Biển 1 (Skylands) để làm NV Lightning Bolt với Mad Scientist...", "travel_sea1")
        if (os.clock() - lastTravelSea1At) >= 6 then
            lastTravelSea1At = os.clock()
            saveTeleportState()
            safeCommF("TravelMain")
        end
        return
    end

    -- Chống rơi xuống biển / chết đuối ngay đầu mỗi tick!
    if rescueFromWaterIfNeeded() then
        setElecStatus("Đang nâng lên độ cao an toàn trên Skylands (chống rơi biển)...")
        task.wait(0.15)
        return
    end

    local liveAnchors = getLiveScientistAnchors()
    local livePatrol = getLiveCloudPatrol()

    -- Bước 3: Kiểm tra xem đã cầm Lightning Bolt chưa -> mang nộp cho Mad Scientist & mua Electric V1
    local boltTool = findLightningBoltTool()
    if boltTool then
        setElecStatus("Bước 3/4: Đã có Lightning Bolt! Đang bay về nộp cho Mad Scientist...", "hand_in_bolt")
        local npc, npcPos = findMadScientistNpc()
        local anchor = liveAnchors[((scientistAnchorIndex - 1) % #liveAnchors) + 1]
        local targetPos = npcPos or anchor
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local arriveRange = npcPos and 14 or 42
        if hrp and (hrp.Position - targetPos).Magnitude > arriveRange then
            flyAndHoldSafe(targetPos + Vector3.new(0, 3, 0), npcPos ~= nil)
            anchorWaitStartAt = os.clock()
            return
        end
        if not npc then
            holdWaitHover(Vector3.new(targetPos.X, math.max(targetPos.Y, 120), targetPos.Z))
            if (os.clock() - anchorWaitStartAt) >= 1.2 then
                scientistAnchorIndex = (scientistAnchorIndex % #liveAnchors) + 1
                anchorWaitStartAt = os.clock()
            end
            return
        end
        if hasSolidGroundAt(npcPos) then
            stopFarmMovement()
        else
            holdWaitHover(npcPos + Vector3.new(0, 3.5, 0))
        end
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and boltTool.Parent ~= char then
            pcall(function() hum:EquipTool(boltTool) end)
            task.wait(0.25)
        end
        interactTarget(npc)
        task.wait(0.5)
        if not findLightningBoltTool() then
            lightningTurnedIn = true
            setElecStatus("Đã nộp Lightning Bolt cho Mad Scientist! Đang mua Electric V1...", "turned_in")
        end
        if getPlayerBeli() >= 500000 and tryBuyElectroRemote() then
            finishElectricV1Quest()
        end
        return
    end

    -- Bước 3B: Nếu đã nộp xong Lightning Bolt -> mua Electric V1 (500.000 Beli)
    if lightningTurnedIn then
        local beli = getPlayerBeli()
        if beli < 500000 then
            local msg = "Đã xong NV Lightning Bolt! Cần 500.000 Beli để mua Electric V1 (hiện có " .. tostring(beli) .. " Beli)."
            setElecStatus(msg, "need_beli")
            if (os.clock() - lastBeliWarnAt) >= 15 then
                lastBeliWarnAt = os.clock()
                notify("⚡ NV Electric V1 — Thiếu Beli", msg, 7)
            end
            stopFarmMovement()
            return
        end
        setElecStatus("Bước 4/4: Đang mua Electric V1 (500.000 Beli) tại Mad Scientist...", "buy_final")
        local npc, npcPos = findMadScientistNpc()
        if npcPos then
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - npcPos).Magnitude > 14 then
                flyAndHoldSafe(npcPos + Vector3.new(0, 3, 0), true)
                return
            end
            if npc then interactTarget(npc) end
        end
        if tryBuyElectroRemote() then
            finishElectricV1Quest()
        end
        return
    end

    -- Bước 2B: Gặp Mad Scientist tại Lower Skylands trước để nhận yêu cầu Lightning Bolt
    if not talkedToScientist and not anchorFullSweepDone then
        setElecStatus("Bước 2/4: Đang tìm & nói chuyện với Mad Scientist trên Skylands (" .. scientistAnchorIndex .. "/" .. #liveAnchors .. ")...", "talk_scientist")
        local npc, npcPos = findMadScientistNpc()
        local anchor = liveAnchors[((scientistAnchorIndex - 1) % #liveAnchors) + 1]
        local targetPos = npcPos or anchor
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local arriveRange = npcPos and 14 or 42
        if hrp and (hrp.Position - targetPos).Magnitude > arriveRange then
            flyAndHoldSafe(targetPos + Vector3.new(0, 3, 0), npcPos ~= nil, function()
                return (not _G.AutoElectricV1Quest) or (not npcPos and findMadScientistNpc() ~= nil)
            end)
            anchorWaitStartAt = os.clock()
            return
        end
        if not npc then
            holdWaitHover(Vector3.new(targetPos.X, math.max(targetPos.Y, 120), targetPos.Z))
            if (os.clock() - anchorWaitStartAt) >= 1.2 then
                if scientistAnchorIndex >= #liveAnchors then
                    anchorFullSweepDone = true
                    scientistAnchorIndex = 1
                    setElecStatus("Bước 3/4: Chuyển sang tuần tra mây bão Skylands tìm Lightning Bolt (tự nhận Mad Scientist ngay khi thấy)...", "hunt_cloud")
                else
                    scientistAnchorIndex = scientistAnchorIndex + 1
                end
                anchorWaitStartAt = os.clock()
            end
            return
        end
        if hasSolidGroundAt(npcPos) then
            stopFarmMovement()
        else
            holdWaitHover(npcPos + Vector3.new(0, 3.5, 0))
        end
        interactTarget(npc)
        task.wait(0.4)
        if getPlayerBeli() >= 500000 and tryBuyElectroRemote() then
            finishElectricV1Quest()
            return
        end
        talkedToScientist = true
        setElecStatus("Bước 3/4: Đang tìm đám mây bão xám chớp điện trên Skylands để lấy Lightning Bolt...", "hunt_cloud")
        return
    end

    -- Nếu vừa đi tuần tra mây bão mà tình cờ thấy Mad Scientist và chưa nói chuyện -> nói chuyện luôn!
    if not talkedToScientist then
        local npc, npcPos = findMadScientistNpc()
        if npc and npcPos then
            setElecStatus("Bước 2/4: Đã phát hiện Mad Scientist! Đang bay tới nói chuyện...", "talk_scientist")
            flyAndHoldSafe(npcPos + Vector3.new(0, 3, 0), true)
            interactTarget(npc)
            task.wait(0.4)
            if getPlayerBeli() >= 500000 and tryBuyElectroRemote() then
                finishElectricV1Quest()
                return
            end
            talkedToScientist = true
            return
        end
    end

    -- Bước 3A: Kiểm tra xem Lightning Bolt có rơi gần đó không -> bay tới nhặt ngay!
    local droppedObj, droppedPos = findDroppedLightningBolt()
    if droppedObj and droppedPos then
        setElecStatus("Bước 3/4: Phát hiện Lightning Bolt — đang bay tới nhặt!", "pickup_bolt")
        flyAndHoldSafe(droppedPos + Vector3.new(0, 2, 0), false)
        interactTarget(droppedObj)
        return
    end

    -- Bước 3B: Quét & phá đám mây bão xám chớp điện tại Skylands
    local cloudObj, cloudPos, cloudKind = findStormCloudTarget()
    if cloudObj and cloudPos then
        setElecStatus("Bước 3/4: Đã thấy đám mây bão (" .. tostring(cloudObj.Name) .. ") — đang tấn công phá mây!", "break_cloud")
        if cloudKind == "enemy" then
            engageTarget(cloudObj, cloudObj.Name, _G.SelectWeapon, _G.AutoSkill)
        else
            local safeCloudPos = Vector3.new(cloudPos.X, math.max(cloudPos.Y + 3, 60), cloudPos.Z)
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - safeCloudPos).Magnitude > 14 then
                flyAndHoldSafe(safeCloudPos, false)
            else
                holdWaitHover(safeCloudPos)
            end
            equipWeapon(_G.SelectWeapon)
            interactTarget(cloudObj)
            attack()
            if _G.AutoSkill then useSkills(false) end
        end
        return
    end

    -- Bước 3C: Tuần tra các điểm tầng mây Lower Skylands ở độ cao an toàn (KHÔNG BAO GIỜ chạm nước)
    local now = os.clock()
    local wp = livePatrol[((patrolIndex - 1) % #livePatrol) + 1] or livePatrol[1]
    setElecStatus("Bước 3/4: Đang tuần tra tầng mây Skylands tìm mây bão (" .. patrolIndex .. "/" .. #livePatrol .. ")...")
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and (hrp.Position - wp).Magnitude > 40 then
        flyAndHoldSafe(wp, false, function()
            return (not _G.AutoElectricV1Quest)
                or (findLightningBoltTool() ~= nil)
                or (findStormCloudTarget() ~= nil)
        end)
        lastPatrolSwitchAt = os.clock()
    elseif (now - lastPatrolSwitchAt) >= 1.6 then
        patrolIndex = (patrolIndex % #livePatrol) + 1
        lastPatrolSwitchAt = now
    else
        holdWaitHover(wp)
    end
end

ElectricV1Quest.GetStatus = function()
    return lastElecStatus
end

ElectricV1Quest.PrepareStart = function()
    lastElecStageNotified = ""
    elecRemoteProbed = false
    talkedToScientist = false
    lightningTurnedIn = false
    anchorFullSweepDone = false
    anchorWaitStartAt = 0
    lastTravelSea1At = -math.huge
    lastCloudScanAt = 0
    cachedCloudTarget, cachedCloudPos, cachedCloudKind = nil, nil, nil
    patrolIndex = 1
    scientistAnchorIndex = 1
    setElecStatus("Đang khởi động quy trình NV & mua Electric V1 (Update 30)...")
end

RuntimeEnv.HAOTOOL_ELECTRIC_V1 = ElectricV1Quest
end)()

-- ====== AUTO NV LEVEL 3000 (40 BÍ MẬT BIỂN 1 — UPDATE 30.1.7: TUẦN TRA 13 ĐẢO + BOSS THỨC TỈNH + RADAR ESP) ======
;(function()
local Secret3000 = {}
local lastSecretStatus = "Chờ bật Auto NV Level 3000 (Biển 1)"
local interactedCooldowns = setmetatable({}, {__mode = "k"})
local AUTO_PATROL_LABEL = "Auto (Tuần tra toàn bộ 13 đảo)"

local SECRET_ISLANDS = {
    {
        Id = "MiddleTown",
        LocationName = "Middle Town",
        Name = "01. Middle Town (Trung tâm & The Finale)",
        Pos = Vector3.new(-655, 36, 1550),
        SubPoints = {
            Vector3.new(-655, 42, 1550),
            Vector3.new(-688, 22, 1588),
            Vector3.new(-790, 28, 1615),
        },
        NpcNames = {"Secrets Master", "Secret Master", "Janus"},
        BossKeywords = {"middle town"},
        Guide = "• Secrets Master (tầng 2 nhà trung tâm): chọn 'Which boss stirs next?' (30 phút cuối giờ) để xem Boss Thức Tỉnh sắp mở.\n• Bí mật 1 (Tester Room / Early Access): Phá kính trên xe hỏng cạnh Experienced Captain -> chờ Janus (xuất hiện 1 lần/ngày/server trong 30p) -> lấy Rear Door Key cạnh Aura Editor tại Robotmega -> mở cửa sau xem máy tính -> về Janus.\n• Bí mật 2 (Lookout Duty): Gặp Experienced Captain chọn mục 2 ('Keep lookout') -> nhớ màu cờ 4 đợt tàu chạy qua và trả lời đúng.\n• Bí mật 3 (Hidden Treasure) & Bí mật 40 (The Finale): Sau khi đủ 39 bí mật kia, mở cổng dịch chuyển trung tâm Middle Town và bấm chọn đúng thứ tự 13 đảo (Starter -> Jungle -> Pirate -> Desert -> Frozen -> Marine Fortress -> Lower Sky -> Prison -> Colosseum -> Magma -> Underwater -> Upper Sky -> Fountain) không dịch chuyển để chốt Max 3000!",
    },
    {
        Id = "Jungle",
        LocationName = "Jungle",
        Name = "02. Jungle (Đảo Khỉ — 3 Sao)",
        Pos = Vector3.new(-1598, 42, 153),
        SubPoints = {
            Vector3.new(-1598, 42, 153),
            Vector3.new(-1448, 68, 11),
            Vector3.new(-1243, 45, -493),
        },
        NpcNames = {"Adventurer"},
        BossKeywords = {"gorilla", "jungle"},
        Guide = "• Bí mật 1 (Zipline Repair): Sửa hệ thống cáp trượt nối 2 đảo Khỉ.\n• Bí mật 2 (The Thieving Monkey): Tìm cây có 5 dấu chân khỉ quanh gốc rồi đánh vào cây.\n• Bí mật 3 (Awakened Gorilla King): Kích hoạt & hạ Gorilla King Thức Tỉnh (xoay vòng theo giờ).",
    },
    {
        Id = "PirateVillage",
        LocationName = "Pirate Village",
        Name = "03. Pirate Village (Làng Hải Tặc — 3 Sao)",
        Pos = Vector3.new(-1141, 28, 3831),
        SubPoints = {
            Vector3.new(-1141, 48, 3831),
            Vector3.new(-1201, 25, 3858),
            Vector3.new(-1146, 75, 4220),
        },
        NpcNames = {"Pirate Adventurer"},
        BossKeywords = {"chef", "tavern", "pirate village"},
        Guide = "• Bí mật 1 (Windmill Maintenance): Chém đứt 5 dây giữ cánh quạt cối xay gió giữa làng.\n• Bí mật 2 (Tavern Brawl): Khi chat báo 'The wind is breezing through tavern', dọn 3 Tavern Pirates trong quán rượu và nhặt đồ.\n• Bí mật 3 (Chef's Kiss): Điền nguyên liệu nồi trên ban công tầng cao & hạ Awakened Chef rồi báo Pirate Adventurer.",
    },
    {
        Id = "Desert",
        LocationName = "Desert",
        Name = "04. Desert (Sa Mạc — 3 Sao)",
        Pos = Vector3.new(944, 28, 4373),
        SubPoints = {
            Vector3.new(895, 22, 4392),
            Vector3.new(1150, 24, 4370),
            Vector3.new(1480, 24, 4380),
        },
        NpcNames = {"Desert Merchant", "Hasan", "Desert Adventurer"},
        BossKeywords = {"desert", "hasan", "skeleton"},
        Guide = "• Bí mật 1 (Save Hasan): Rơi xuống ô cát lún cạnh Kim Tự Tháp -> dọn 4 Desert Skeletons -> nói chuyện Hasan -> báo Desert Merchant.\n• Bí mật 2 (Clean the Runes): Đánh sạch cát ở vòng tròn 8 bia đá cạnh Kim Tự Tháp cho phát sáng xanh -> báo Desert Merchant.\n• Bí mật 3 (Prickly Harvest): Nhận từ Desert Merchant -> phá 10 cây xương rồng thu Cactus Petals -> trả cho Desert Merchant.",
    },
    {
        Id = "FrozenVillage",
        LocationName = "Frozen Village",
        Name = "05. Frozen Village (Làng Tuyết — 3 Sao)",
        Pos = Vector3.new(1389, 95, -1298),
        SubPoints = {
            Vector3.new(1389, 95, -1298),
            Vector3.new(1347, 42, -1325),
            Vector3.new(1202, 145, -1550),
        },
        NpcNames = {"Villager", "Ability Teacher"},
        BossKeywords = {"yeti", "frozen", "snowfall"},
        Guide = "• Bí mật 1 (Breaking The Ice): Vào hang sau phá tảng băng lớn giải thoát Ability Teacher rồi nói chuyện.\n• Bí mật 2 (Build A Snowman): Khi trời đổ tuyết, lăn & xếp 3 quả cầu tuyết thành người tuyết rồi báo Villager.\n• Bí mật 3 (Frozen Defense): Bật Haki đập 3 khối băng xanh bị nguyền & hạ Awakened Yeti.",
    },
    {
        Id = "MarineFortress",
        LocationName = "Marine Fortress",
        Name = "06. Marine Fortress (Pháo Đài Hải Quân — 3 Sao)",
        Pos = Vector3.new(-5036, 36, 4317),
        SubPoints = {
            Vector3.new(-4920, 65, 4325),
            Vector3.new(-4820, 24, 4270),
            Vector3.new(-5036, 45, 4317),
        },
        NpcNames = {"Parlus", "Marine"},
        BossKeywords = {"vice admiral", "marine fortress", "invasion", "parlus"},
        Guide = "• Bí mật 1 (Fortress Flagpole): Nói chuyện Parlus trên tháp canh, lấy dây gần quầy và giữ vòng bến tàu để kéo cờ.\n• Bí mật 2 (Battle Plans): Khi tàu địch xuất hiện, chọn thoại Parlus và dùng pháo bờ bắn chìm tàu.\n• Bí mật 3 (The Tyrant Awakens): Phá phần trên pháo đài & hạ Awakened Vice Admiral.",
    },
    {
        Id = "Prison",
        LocationName = "Prison",
        Name = "07. Prison (Nhà Tù Impel — 3 Sao)",
        Pos = Vector3.new(5308, 28, 475),
        SubPoints = {
            Vector3.new(5308, 28, 475),
            Vector3.new(5230, 28, 740),
            Vector3.new(5040, 22, 580),
        },
        NpcNames = {"Jail Keeper"},
        BossKeywords = {"warden", "prison", "escaped"},
        Guide = "• Bí mật 1 (Prison Break): Chặn & hạ 3 tù nhân vượt ngục (tường ngoài, bãi cỏ đào hầm, bờ biển đóng bè).\n• Bí mật 2 (Warden's Vault): Gạt các cần màu theo đúng thứ tự màu cổng (Đỏ -> Xanh dương -> Xanh lá -> Xanh dương).\n• Bí mật 3 (Awakened Warden): Kích hoạt cơ chế chìa khóa & hạ Awakened Warden.",
    },
    {
        Id = "Colosseum",
        LocationName = "Colosseum",
        Name = "08. Colosseum (Đấu Trường La Mã — 3 Sao)",
        Pos = Vector3.new(-1580, 28, -2986),
        SubPoints = {
            Vector3.new(-1580, 28, -2986),
            Vector3.new(-1485, 65, -3010),
            Vector3.new(-1425, 22, -3100),
        },
        NpcNames = {"Colosseum Emperor", "Colosseum Quest Giver"},
        BossKeywords = {"colosseum", "gladiator", "emperor"},
        Guide = "• Bí mật 1 (King's Apprentice): Nói chuyện Colosseum Emperor trên ban công cao & dọn 3 đợt đấu sĩ.\n• Bí mật 2 (Legendary Creator Statues): Đánh 4 bức tượng phía trước bằng đúng 4 loại vũ khí (Cận chiến, Kiếm, Súng, Trái).\n• Bí mật 3 (Crowd Favorite): Thắng trận solo với nhà vô địch đấu trường.",
    },
    {
        Id = "MagmaVillage",
        LocationName = "Magma Village",
        Name = "09. Magma Village (Làng Dung Nham — 3 Sao)",
        Pos = Vector3.new(-5313, 28, 8515),
        SubPoints = {
            Vector3.new(-5241, 24, 8504),
            Vector3.new(-5530, 35, 8468),
            Vector3.new(-5780, 86, 8820),
        },
        NpcNames = {"The Mayor"},
        BossKeywords = {"magma", "volcano", "slime"},
        Guide = "• Bí mật 1 (Evil Slimes): Dọn đám Evil Slimes / Mini Lava Elementals ở hồ dung nham gần bến tàu.\n• Bí mật 2 (Magma Ore Extraction): Khai thác quặng lõi trong các hầm mỏ núi lửa.\n• Bí mật 3 (Awakened Magma General): Phá các miệng phun dung nham & hạ Awakened Magma General / Admiral.",
    },
    {
        Id = "LowerSkylands",
        LocationName = "Skylands",
        Name = "10. Lower Skylands (Đảo Trời Thấp — 3 Sao)",
        Pos = Vector3.new(-4839, 725, -2620),
        SubPoints = {
            Vector3.new(-4839, 725, -2620),
            Vector3.new(-4955, 385, -2908),
            Vector3.new(-5148, 450, -2332),
        },
        NpcNames = {"Mad Scientist", "Sky Adventurer"},
        BossKeywords = {"lower skylands", "lightning bolt", "unexpected guest"},
        Guide = "• Bí mật 1 (Missing Lightning Bolt): Thu Lightning Bolt giao cho Mad Scientist (dùng kèm Auto Electric V1!).\n• Bí mật 2 (Unexpected Guest): Dọn nhóm địch bất ngờ tại kho lâu đài mây.\n• Bí mật 3 (X Marks The Spot): Giải gợi ý lá thư nhàu & mở kho báu trên đảo.",
    },
    {
        Id = "UpperSkylands",
        LocationName = nil,
        Name = "11. Upper Skylands (Đảo Trời Cao — 3 Sao)",
        Pos = Vector3.new(-7894, 5556, -380),
        Entrance = Vector3.new(-7894.618, 5547.142, -380.291),
        SubPoints = {
            Vector3.new(-7859, 5556, -381),
            Vector3.new(-7906, 5640, -1412),
            Vector3.new(-7800, 5635, -1620),
        },
        NpcNames = {"Mole", "Sky Quest Giver 2"},
        BossKeywords = {"sky warlord", "lightning god", "upper skylands", "temple"},
        Guide = "• Bí mật 1 (Temple Intel): Giải bảng ký tự cổ trong đền mây.\n• Bí mật 2 (Awakened Sky Warlord): Phá các đám mây bão tím trên đền & hạ Awakened Sky Warlord.\n• Bí mật 3 (Echoes Through the Clouds): Đánh chuông vàng đúng tổ hợp vũ khí & hạ Awakened Lightning God.",
    },
    {
        Id = "UnderwaterCity",
        LocationName = nil,
        Name = "12. Underwater City (Thành Phố Dưới Nước — 3 Sao)",
        Pos = Vector3.new(61163, 28, 1819),
        Entrance = Vector3.new(61163.852, 11.680, 1819.785),
        SubPoints = {
            Vector3.new(61122, 24, 1569),
            Vector3.new(60878, 24, 1543),
            Vector3.new(61350, 34, 1113),
        },
        NpcNames = {"King Neptune"},
        BossKeywords = {"fishman lord", "underwater", "bubble", "wraith"},
        Guide = "• Bí mật 1 (Beyond The Bubble): Cưỡi bong bóng san hô cao vào hang ẩn -> mở rương -> dọn đợt Wraiths.\n• Bí mật 2 (Scattered Light): Căn chỉnh tia sáng pha lê gần NPC Water Kung-Fu.\n• Bí mật 3 (Pearl of the Deep): Kiểm tra vỏ sò khổng lồ tìm ngọc trai & hạ Awakened Fishman Lord.",
    },
    {
        Id = "FountainCity",
        LocationName = "Fountain City",
        Name = "13. Fountain City (Đài Phun Nước — 3 Sao)",
        Pos = Vector3.new(5259, 42, 4050),
        SubPoints = {
            Vector3.new(5259, 42, 4050),
            Vector3.new(5551, 50, 3930),
            Vector3.new(6041, 75, 3875),
        },
        NpcNames = {"Freezeburg Quest Giver"},
        BossKeywords = {"cyborg", "fountain", "megalo", "sewer"},
        Guide = "• Bí mật 1 (Pipe Repairs): Vá các đường ống nước vỡ quanh quảng trường.\n• Bí mật 2 (Sewer Gang): Giữ tương tác cần cẩu cống ngầm & hạ Boss Megalo Brute bên trong.\n• Bí mật 3 (Fountain Wire Repairs): Nối lại các dây điện phát sáng (Xanh dương/Xanh lá/Đỏ) ban đêm & hạ Awakened Cyborg.",
    },
}

local ISLAND_BY_NAME = {}
local ISLAND_BY_ID = {}
local ISLAND_NAMES = { AUTO_PATROL_LABEL }
for _, isl in ipairs(SECRET_ISLANDS) do
    ISLAND_BY_NAME[isl.Name] = isl
    ISLAND_BY_ID[isl.Id] = isl
    table.insert(ISLAND_NAMES, isl.Name)
end

-- Thứ tự tuần tra TỐI ƯU NHẤT (ưu tiên các đảo có bí mật tĩnh / sóng quái / vật đập phá ăn chắc +5 đến +15 Lv trước!)
local OPTIMAL_PATROL_IDS = {
    "FrozenVillage",
    "PirateVillage",
    "Desert",
    "Colosseum",
    "Prison",
    "MagmaVillage",
    "FountainCity",
    "LowerSkylands",
    "UnderwaterCity",
    "Jungle",
    "MarineFortress",
    "UpperSkylands",
    "MiddleTown",
}

-- Loại trừ quái & Boss thường của Biển 1 để không đánh nhầm quái thường
local STANDARD_SEA1_MOBS = {
    ["bandit"] = true, ["monkey"] = true, ["gorilla"] = true, ["the gorilla king"] = true,
    ["pirate"] = true, ["brute"] = true, ["bobby"] = true,
    ["desert bandit"] = true, ["desert officer"] = true,
    ["snow bandit"] = true, ["snowman"] = true, ["yeti"] = true,
    ["chief petty officer"] = true, ["vice admiral"] = true,
    ["sky bandit"] = true, ["dark master"] = true,
    ["prisoner"] = true, ["dangerous prisoner"] = true, ["warden"] = true, ["chief warden"] = true, ["swan"] = true,
    ["toga warrior"] = true, ["gladiator"] = true,
    ["military soldier"] = true, ["military spy"] = true, ["magma admiral"] = true,
    ["fishman warrior"] = true, ["fishman commando"] = true, ["fishman lord"] = true,
    ["god's guard"] = true, ["shanda"] = true, ["wysper"] = true,
    ["royal squad"] = true, ["royal soldier"] = true, ["thunder god"] = true,
    ["galley pirate"] = true, ["galley captain"] = true, ["cyborg"] = true,
    ["saber expert"] = true, ["greybeard"] = true, ["saw"] = true, ["the saw"] = true,
}

local IGNORED_PROMPT_KEYWORDS = {
    "boat dealer", "luxury boat", "set home", "blox fruit dealer", "fruit gacha",
    "shady zioles", "zioles", "sword dealer", "aura editor", "barista",
    "remove blox fruit", "fruit remover", "experienced captain",
    "military detective", "dark step", "water kung", "home point",
}

local SECRET_NPC_KEYWORDS = {
    "secrets master", "secret master", "janus", "desert merchant", "desert adventurer", "hasan",
    "pirate adventurer", "tavern owner", "tavern", "parlus", "colosseum emperor", "colosseum quest",
    "mad scientist", "villager", "ability teacher", "jail keeper", "the mayor", "king neptune",
    "adventurer", "rumor", "chef",
}

local SECRET_MOB_KEYWORDS = {
    "evil slime", "slime", "lava elemental", "mini lava", "tavern", "brawl", "drunk",
    "desert skeleton", "skeleton", "escaped", "inmate", "riot",
    "supreme gladiator", "arena champion", "challenger", "apprentice",
    "wraith", "megalo", "sewer", "thieving", "rogue", "prospector",
    "sky warlord", "warlord", "lightning god", "storm", "chef",
    "[secret]", "[event]",
}

local BREAKABLE_SECRET_KEYWORDS = {
    "windmill", "rope", "sail", "monolith", "pillar", "rune", "tablet", "obelisk", "cactus",
    "cursed ice", "ice block", "icewall", "ice wall", "frozen", "geyser", "vent", "magma ore", "ore",
    "storm cloud", "dark cloud", "purple cloud", "breakable", "window",
    "statue", "bell", "barrier", "seal", "boulder",
}

local TOUCH_SECRET_KEYWORDS = {
    "key", "petal", "cactus", "pearl", "brew", "rope", "snowball",
    "wire", "bubble", "secret", "map", "letter", "intel", "orb", "coat", "pink",
    "footprint", "flag", "gem", "shell", "crystal", "ore", "pipe", "lever",
    "token", "loot", "treasure", "gear", "bolt", "lightning", "crane", "chest",
}

-- Trạng thái tuần tra tự động tối ưu + theo dõi tăng cấp thực tế (+2 -> +5 bug fix)
local patrolIslandIdx = 1
local patrolSubIdx = 1
local patrolIslandEnteredAt = 0
local lastTravelSea1At = 0
local lastSecretsMasterCheckAt = 0
local lastEntranceCallAt = 0
local priorityIslandId = nil
local priorityReason = nil
local priorityUntil = 0
local lastHopCycleAt = 0
local lastObservedLevel = getPlayerLevel()
local sessionLevelsGained = 0
local islandDoneUntil = {}
local lastTaskSummary = "Chưa chạy nhiệm vụ nào"

local function matchKeywordList(lowText, kwList)
    for _, kw in ipairs(kwList) do
        if lowText:find(kw, 1, true) then return true end
    end
    return false
end

local function isIgnoredPromptOwner(name)
    return matchKeywordList(string.lower(tostring(name or "")), IGNORED_PROMPT_KEYWORDS)
end

local function isSecretNpcName(name)
    return matchKeywordList(string.lower(tostring(name or "")), SECRET_NPC_KEYWORDS)
end

local function isFirstSeaAwakenedBoss(mob)
    if not mob or not mob.Parent then return false end
    local low = string.lower(tostring(mob.Name or ""))
    if low:find("awakened", 1, true) then
        if WorldSea == 2 and low:find("ice admiral", 1, true) then return false end
        return true
    end
    local okA, val = pcall(function()
        return mob:GetAttribute("Awakened") or mob:GetAttribute("IsAwakened") or mob:GetAttribute("AwakenedBoss")
    end)
    if okA and val == true then return true end
    return false
end

local function isSecretCombatMob(mob)
    if not mob or not mob.Parent then return false, false end
    local hum = mob:FindFirstChildOfClass("Humanoid")
    local root = mob:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root then return false, false end
    local okSt, st = pcall(function() return hum:GetState() end)
    if okSt and st == Enum.HumanoidStateType.Dead then return false, false end

    if isFirstSeaAwakenedBoss(mob) then
        return true, true
    end

    local okAttr, attrs = pcall(function() return mob:GetAttributes() end)
    if okAttr and type(attrs) == "table" then
        if attrs.Secret or attrs.IslandSecret or attrs.SecretQuest or attrs.EventMob then
            return true, false
        end
    end

    local rawLow = string.lower(tostring(mob.Name or ""))
    local cleanLow = string.lower(normalizeMobName(mob.Name))
    if STANDARD_SEA1_MOBS[cleanLow] and not rawLow:find("[secret]", 1, true) and not rawLow:find("[event]", 1, true) then
        return false, false
    end
    if matchKeywordList(rawLow, SECRET_MOB_KEYWORDS) or matchKeywordList(cleanLow, SECRET_MOB_KEYWORDS) then
        return true, false
    end
    return false, false
end

local function getPartForInstance(inst)
    if not inst or not inst.Parent then return nil end
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Attachment") and inst.Parent and inst.Parent:IsA("BasePart") then
        return inst.Parent
    end
    if inst:IsA("Model") then
        return inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
    end
    if inst.Parent then
        if inst.Parent:IsA("BasePart") then return inst.Parent end
        if inst.Parent:IsA("Model") then
            return inst.Parent:FindFirstChild("HumanoidRootPart") or inst.Parent.PrimaryPart or inst.Parent:FindFirstChildWhichIsA("BasePart", true)
        end
    end
    return nil
end

local function pinIslandFromText(rawText, sourceTag)
    if WorldSea ~= 1 or type(rawText) ~= "string" or #rawText < 5 then return nil end
    local low = string.lower(rawText)
    for _, isl in ipairs(SECRET_ISLANDS) do
        if isl.BossKeywords then
            for _, kw in ipairs(isl.BossKeywords) do
                if low:find(kw, 1, true) then
                    local isAlert = low:find("awakened", 1, true)
                        or low:find("tavern", 1, true)
                        or low:find("breezing", 1, true)
                        or low:find("stirs", 1, true)
                        or low:find("spawn", 1, true)
                        or low:find("snowfall", 1, true)
                        or low:find("invasion", 1, true)
                        or sourceTag == "SecretsMaster"
                    if isAlert then
                        priorityIslandId = isl.Id
                        priorityReason = tostring(sourceTag or "Sự kiện") .. ": " .. isl.Name
                        priorityUntil = os.clock() + 300
                        return isl
                    end
                end
            end
        end
    end
    return nil
end

-- Lắng nghe thông báo sự kiện Biển 1 (Tavern Brawl, Awakened Boss, Snowfall, Invasion...) theo thời gian thực
task.spawn(function()
    task.wait(1.5)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    pcall(function()
        local pg = Player:FindFirstChildOfClass("PlayerGui")
        local notifGui = pg and pg:FindFirstChild("Notifications")
        if notifGui then
            trackConnection(notifGui.DescendantAdded:Connect(function(desc)
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or WorldSea ~= 1 then return end
                if desc:IsA("TextLabel") then
                    task.defer(function()
                        if desc and desc.Parent then
                            pinIslandFromText(desc.Text, "Thông báo")
                        end
                    end)
                end
            end))
        end
    end)
    pcall(function()
        local tcs = game:GetService("TextChatService")
        if tcs and tcs.MessageReceived then
            trackConnection(tcs.MessageReceived:Connect(function(msg)
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or WorldSea ~= 1 then return end
                if msg and msg.Text then
                    pinIslandFromText(msg.Text, "Chat")
                end
            end))
        end
    end)
end)

local function findGlobalAwakenedBossSea1()
    if WorldSea ~= 1 then return nil end
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            local okC, isAwk = isSecretCombatMob(mob)
            if okC and isAwk then return mob end
        end
    end
    for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
        if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") and isFirstSeaAwakenedBoss(obj) then
            return obj
        end
    end
    return nil
end

local EXPLICIT_PUZZLE_PROP_WORDS = {
    "rope", "monolith", "rune", "tablet", "obelisk", "cursed", "iceblock",
    "ice block", "statue", "bell", "magma ore", "geyser", "storm", "cactus",
}

local function hasLiveBreakableMarker(obj)
    if not obj or not obj.Parent then return false end
    local hum = obj:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health > 0 end

    for _, child in ipairs(obj:GetChildren()) do
        if child:IsA("NumberValue") or child:IsA("IntValue") then
            local cn = string.lower(child.Name)
            if (cn == "health" or cn == "hp" or cn == "hits" or cn == "dust" or cn == "durability") then
                return child.Value > 0
            end
        elseif child:IsA("BoolValue") then
            local cn = string.lower(child.Name)
            if (cn == "broken" or cn == "cleaned" or cn == "cut" or cn == "completed") then
                return child.Value == false
            end
        end
    end

    local okAttr, attrs = pcall(function() return obj:GetAttributes() end)
    if okAttr and type(attrs) == "table" then
        if attrs.Broken == true or attrs.Cleaned == true or attrs.Cut == true or attrs.Completed == true then
            return false
        end
        if (type(attrs.Health) == "number" and attrs.Health > 0)
            or (type(attrs.HP) == "number" and attrs.HP > 0)
            or attrs.Breakable == true or attrs.Secret == true or attrs.IslandSecret == true then
            return true
        end
    end

    -- Chấp nhận các vật giải đố đặc thù của Update 30 (Dây cối xay gió, Bia đá, Xương rồng nở, Băng, Tượng, Chuông) có kích thước vừa phải
    local low = string.lower(obj.Name)
    if matchKeywordList(low, EXPLICIT_PUZZLE_PROP_WORDS) then
        local p = getPartForInstance(obj)
        if p and p.Transparency < 0.9 and p.Size.Magnitude <= 68 then
            if low:find("cactus", 1, true) then
                -- Ưu tiên cây xương rồng đang nở hoa / có hiệu ứng / hạt / gai đen
                if obj:FindFirstChildWhichIsA("ParticleEmitter", true)
                    or obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                    or obj:FindFirstChildWhichIsA("ClickDetector", true)
                    or low:find("bloom", 1, true) or low:find("flower", 1, true) or low:find("fruit", 1, true)
                    or (obj:IsA("Model") and #obj:GetChildren() >= 2) then
                    return true
                end
                return false
            end
            return true
        end
    end
    return false
end

-- Quét nhẹ 5 nhóm mục tiêu Bí mật quanh nhân vật (CHỈ quét đảo gần <= 1400 studs, không gây lag)
local function scanNearbySecretObjects(maxRadius)
    local results = {}
    if WorldSea ~= 1 then return results end
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return results end
    local myPos = hrp.Position
    local rad = maxRadius or 900
    local seen = {}

    local function considerPromptOrClick(inst, kind)
        local owner = inst.Parent
        if owner and owner:IsA("Attachment") then owner = owner.Parent end
        local model = owner and owner:FindFirstAncestorOfClass("Model")
        local labelObj = (model and model ~= workspace and model.Name ~= "Map") and model or owner
        if not labelObj or seen[labelObj] then return end
        if isIgnoredPromptOwner(labelObj.Name) then return end
        if inst:IsA("ProximityPrompt") and not inst.Enabled then return end
        local part = getPartForInstance(owner) or getPartForInstance(labelObj)
        if not part then return end
        local d = (part.Position - myPos).Magnitude
        if d <= rad then
            seen[labelObj] = true
            local actionTxt = inst:IsA("ProximityPrompt") and tostring(inst.ActionText or inst.ObjectText or "") or ""
            local title = labelObj.Name .. (actionTxt ~= "" and (" (" .. actionTxt .. ")") or "")
            table.insert(results, {
                Obj = inst,
                Owner = labelObj,
                Part = part,
                Kind = kind,
                Title = title,
                Dist = d,
            })
        end
    end

    -- 1. Quái / Boss Bí mật & Boss Thức Tỉnh trong Enemies
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            local isSec, isAwk = isSecretCombatMob(mob)
            if isSec and not seen[mob] then
                local part = mob:FindFirstChild("HumanoidRootPart")
                local d = part and (part.Position - myPos).Magnitude or math.huge
                if d <= rad or isAwk then
                    seen[mob] = true
                    table.insert(results, {
                        Obj = mob,
                        Owner = mob,
                        Part = part,
                        Kind = isAwk and "awakened" or "combat",
                        Title = mob.Name,
                        Dist = d,
                    })
                end
            end
        end
    end

    -- 2. NPCs Bí mật
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, npc in ipairs(npcs:GetChildren()) do
            local part = getPartForInstance(npc)
            if part then
                local d = (part.Position - myPos).Magnitude
                if d <= rad and isSecretNpcName(npc.Name) and not seen[npc] then
                    seen[npc] = true
                    table.insert(results, {
                        Obj = npc:FindFirstChildWhichIsA("ProximityPrompt", true) or npc:FindFirstChildWhichIsA("ClickDetector", true) or npc,
                        Owner = npc,
                        Part = part,
                        Kind = "npc",
                        Title = npc.Name,
                        Dist = d,
                    })
                end
            end
        end
    end

    -- 3. Quét vật thể tương tác / chạm nhặt / đập phá CHỈ trong thư mục đảo nằm gần (<= 1400 studs)
    local function scanContainer(container)
        if not container then return end
        for _, desc in ipairs(container:GetDescendants()) do
            if desc:IsA("ProximityPrompt") then
                considerPromptOrClick(desc, "prompt")
            elseif desc:IsA("ClickDetector") then
                considerPromptOrClick(desc, "click")
            elseif desc:IsA("TouchTransmitter") then
                local part = desc.Parent
                if part and part:IsA("BasePart") and part.Transparency < 0.98 then
                    local model = part:FindFirstAncestorOfClass("Model")
                    local labelObj = (model and model ~= workspace and model.Name ~= "Map") and model or part
                    if labelObj and not seen[labelObj] and not isIgnoredPromptOwner(labelObj.Name) then
                        local low = string.lower(labelObj.Name .. " " .. part.Name)
                        if matchKeywordList(low, TOUCH_SECRET_KEYWORDS) then
                            local d = (part.Position - myPos).Magnitude
                            if d <= rad then
                                seen[labelObj] = true
                                table.insert(results, {
                                    Obj = part,
                                    Owner = labelObj,
                                    Part = part,
                                    Kind = "touch",
                                    Title = labelObj.Name,
                                    Dist = d,
                                })
                            end
                        end
                    end
                end
            elseif desc:IsA("Model") or desc:IsA("BasePart") then
                local low = string.lower(desc.Name)
                if not seen[desc] and matchKeywordList(low, BREAKABLE_SECRET_KEYWORDS) and hasLiveBreakableMarker(desc) then
                    local part = getPartForInstance(desc)
                    if part and part.Transparency < 0.95 then
                        local d = (part.Position - myPos).Magnitude
                        if d <= rad then
                            seen[desc] = true
                            table.insert(results, {
                                Obj = desc,
                                Owner = desc,
                                Part = part,
                                Kind = "breakable",
                                Title = desc.Name,
                                Dist = d,
                            })
                        end
                    end
                end
            end
        end
    end

    local map = workspace:FindFirstChild("Map")
    if map then
        for _, islandFolder in ipairs(map:GetChildren()) do
            local refPart = getPartForInstance(islandFolder)
            if (not refPart) or (refPart.Position - myPos).Magnitude <= 1450 then
                scanContainer(islandFolder)
            end
        end
    end

    -- Quét thêm các vật thể sự kiện đặt trực tiếp dưới workspace (VD: StormCloud, Snowball, Pearl, DroppedKey)
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj ~= map and obj ~= enemies and obj ~= npcs and obj ~= Player.Character
            and (obj:IsA("Model") or obj:IsA("BasePart")) and not seen[obj] then
            local low = string.lower(obj.Name)
            if not low:find("fruit", 1, true) then
                local part = getPartForInstance(obj)
                if part and (part.Position - myPos).Magnitude <= rad then
                    if matchKeywordList(low, BREAKABLE_SECRET_KEYWORDS) and hasLiveBreakableMarker(obj) then
                        seen[obj] = true
                        table.insert(results, {
                            Obj = obj, Owner = obj, Part = part, Kind = "breakable",
                            Title = obj.Name, Dist = (part.Position - myPos).Magnitude,
                        })
                    elseif matchKeywordList(low, TOUCH_SECRET_KEYWORDS) and obj:FindFirstChildWhichIsA("TouchTransmitter", true) then
                        seen[obj] = true
                        table.insert(results, {
                            Obj = part, Owner = obj, Part = part, Kind = "touch",
                            Title = obj.Name, Dist = (part.Position - myPos).Magnitude,
                        })
                    end
                end
            end
        end
    end

    table.sort(results, function(a, b) return a.Dist < b.Dist end)
    return results
end

-- Quản lý Secret Radar ESP (5 màu phân loại rõ ràng)
local secretEspFolder = nil
local secretEspEntries = {}

local function clearSecretESP()
    for part, gui in pairs(secretEspEntries) do
        if gui and gui.Parent then pcall(function() gui:Destroy() end) end
        secretEspEntries[part] = nil
    end
    if secretEspFolder and secretEspFolder.Parent then
        pcall(function() secretEspFolder:Destroy() end)
    end
    secretEspFolder = nil
end

local function ensureSecretEspFolder()
    if secretEspFolder and secretEspFolder.Parent then return secretEspFolder end
    local ok, parent = pcall(function() return game:GetService("CoreGui") end)
    if not ok or not parent then
        parent = Player:FindFirstChildOfClass("PlayerGui")
    end
    if not parent then return nil end
    local old = parent:FindFirstChild("HAOTOOL_Secret3000_ESP")
    if old then pcall(function() old:Destroy() end) end
    local f = Instance.new("Folder")
    f.Name = "HAOTOOL_Secret3000_ESP"
    f.Parent = parent
    secretEspFolder = f
    return f
end

local function updateSecretESP()
    if not _G.Secret3000ESP or WorldSea ~= 1 then
        if next(secretEspEntries) ~= nil or secretEspFolder then
            clearSecretESP()
        end
        return
    end
    local folder = ensureSecretEspFolder()
    if not folder then return end

    local items = scanNearbySecretObjects(950)
    local activeParts = {}
    local cap = math.min(#items, 26)
    for i = 1, cap do
        local item = items[i]
        local part = item.Part
        if part and part.Parent then
            activeParts[part] = true
            local prefix = item.Kind == "awakened" and "👑 "
                or (item.Kind == "combat" and "⚔️ "
                or (item.Kind == "breakable" and "💥 "
                or (item.Kind == "touch" and "✨ "
                or (item.Kind == "npc" and "⭐ " or "🔑 "))))
            local color = item.Kind == "awakened" and Color3.fromRGB(255, 70, 210)
                or (item.Kind == "combat" and Color3.fromRGB(255, 95, 95)
                or (item.Kind == "breakable" and Color3.fromRGB(255, 165, 65)
                or (item.Kind == "touch" and Color3.fromRGB(90, 235, 255)
                or (item.Kind == "npc" and Color3.fromRGB(80, 255, 160) or Color3.fromRGB(255, 225, 90)))))
            local labelText = string.format("%s%s [%dm]", prefix, item.Title, math.floor(item.Dist))

            local bb = secretEspEntries[part]
            if not bb or not bb.Parent then
                bb = Instance.new("BillboardGui")
                bb.Name = "SecretTag"
                bb.Adornee = part
                bb.Size = UDim2.fromOffset(230, 26)
                bb.StudsOffset = Vector3.new(0, 3.5, 0)
                bb.AlwaysOnTop = true
                bb.MaxDistance = 1000
                bb.Parent = folder

                local lbl = Instance.new("TextLabel")
                lbl.Name = "Txt"
                lbl.Size = UDim2.fromScale(1, 1)
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.Code
                lbl.TextSize = 13
                lbl.TextStrokeTransparency = 0.25
                lbl.TextColor3 = color
                lbl.Text = labelText
                lbl.Parent = bb

                secretEspEntries[part] = bb
            else
                local lbl = bb:FindFirstChild("Txt")
                if lbl and lbl:IsA("TextLabel") then
                    lbl.TextColor3 = color
                    lbl.Text = labelText
                end
            end
        end
    end

    for part, bb in pairs(secretEspEntries) do
        if not activeParts[part] or not part.Parent then
            if bb and bb.Parent then pcall(function() bb:Destroy() end) end
            secretEspEntries[part] = nil
        end
    end
end

-- Vòng Radar ESP Bí mật (0% CPU khi tắt hoặc ở Biển 2/3)
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if _G.Secret3000ESP and WorldSea == 1 then
            runFeature("Radar Bí mật Lv 3000", updateSecretESP)
            task.wait(1.6)
        else
            if next(secretEspEntries) ~= nil or secretEspFolder then
                clearSecretESP()
            end
            task.wait(2.5)
        end
    end
    clearSecretESP()
end)

local function fireGuiButton(btn)
    if not btn or not btn:IsA("GuiButton") then return false end
    local fired = false
    local gc = getconnections or (getgenv and getgenv().getconnections)
    if type(gc) == "function" then
        for _, sigName in ipairs({"Activated", "MouseButton1Click"}) do
            local sig = btn[sigName]
            if sig then
                for _, conn in ipairs(gc(sig)) do
                    if conn and type(conn.Fire) == "function" then
                        pcall(function() conn:Fire() end)
                        fired = true
                    end
                end
            end
        end
    end
    if type(firesignal) == "function" then
        pcall(function() firesignal(btn.MouseButton1Click) end)
        pcall(function() firesignal(btn.Activated) end)
        fired = true
    end
    return fired
end

local DIALOGUE_AVOID_WORDS = {
    "cancel", "nevermind", "bỏ qua", "thôi", "không", "no thanks", "second sea", "sea 2", "bye",
}

local function isDialogueVisible()
    local pg = Player:FindFirstChild("PlayerGui")
    local mainGui = pg and pg:FindFirstChild("Main")
    local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
    return dlg ~= nil and dlg.Visible == true
end

local function readAndAdvanceDialogue(preferredKeywords)
    local capturedText = ""
    local clicked = false
    pcall(function()
        local pg = Player:FindFirstChild("PlayerGui")
        local mainGui = pg and pg:FindFirstChild("Main")
        local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
        if not dlg or not dlg.Visible then return end

        for _, d in ipairs(dlg:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and type(d.Text) == "string" and #d.Text > 3 then
                capturedText = capturedText .. " " .. d.Text
            end
        end

        local buttons = {}
        for _, optName in ipairs({"Option1", "Option2", "Option3"}) do
            local opt = dlg:FindFirstChild(optName) or dlg:FindFirstChild(optName, true)
            if opt and opt:IsA("GuiButton") and opt.Visible then
                local bt = string.lower(tostring(opt.Text or ""))
                for _, d in ipairs(opt:GetDescendants()) do
                    if d:IsA("TextLabel") and type(d.Text) == "string" then
                        bt = bt .. " " .. string.lower(d.Text)
                    end
                end
                if not matchKeywordList(bt, DIALOGUE_AVOID_WORDS) then
                    table.insert(buttons, {Btn = opt, Text = bt})
                end
            end
        end
        if #buttons == 0 then return end

        local chosenBtn = nil
        if type(preferredKeywords) == "table" and #preferredKeywords > 0 then
            for _, entry in ipairs(buttons) do
                if matchKeywordList(entry.Text, preferredKeywords) then
                    chosenBtn = entry.Btn
                    break
                end
            end
        end
        if not chosenBtn then
            chosenBtn = buttons[1].Btn
        end
        clicked = fireGuiButton(chosenBtn)
    end)
    return capturedText, clicked
end

local function tapWorldPartOnScreen(part)
    if not part or not part.Parent then return false end
    local ok, tapped = pcall(function()
        local cam = workspace.CurrentCamera
        if not cam then return false end
        local vp, onScreen = cam:WorldToViewportPoint(part.Position)
        if not onScreen then return false end
        local win = RuntimeEnv.HAOTOOL_WINDOW
        local root = win and win.Root
        if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and root and root.Visible == true then
            local p, s = root.AbsolutePosition, root.AbsoluteSize
            if vp.X >= p.X and vp.X <= (p.X + s.X) and vp.Y >= p.Y and vp.Y <= (p.Y + s.Y) then
                return false
            end
        end
        VirtualInputManager:SendMouseButtonEvent(math.floor(vp.X), math.floor(vp.Y), 0, true, game, 0)
        task.wait(0.05)
        VirtualInputManager:SendMouseButtonEvent(math.floor(vp.X), math.floor(vp.Y), 0, false, game, 0)
        return true
    end)
    return ok and tapped == true
end

local checkSecretLevelGain

local function triggerSecretObject(item, preferredDialogueKw, skipReclaim)
    if not item or not item.Part or not item.Part.Parent then return false, "" end
    local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
        or (type(_G.fireproximityprompt) == "function" and _G.fireproximityprompt)
    local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
        or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
        or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)
    local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
        or (type(_G.firetouchinterest) == "function" and _G.firetouchinterest)

    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and (hrp.Position - item.Part.Position).Magnitude > 7 then
        toTarget(CFrame.new(item.Part.Position + Vector3.new(0, 3, 2)))
    end
    char = Player.Character
    hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        pcall(function()
            local cam = workspace.CurrentCamera
            if cam and item.Kind == "npc" then
                cam.CFrame = CFrame.lookAt(item.Part.Position + Vector3.new(0, 6, 10), item.Part.Position)
            end
        end)
    end
    stopFarmMovement()
    task.wait(0.15)

    local triggered = false
    if item.Kind == "touch" then
        if hrp and item.Part and item.Part.Parent then
            if type(touchFn) == "function" then
                pcall(function()
                    touchFn(hrp, item.Part, 0)
                    task.wait(0.1)
                    touchFn(hrp, item.Part, 1)
                end)
            end
            pcall(function() hrp.CFrame = item.Part.CFrame end)
            triggered = true
        end
    elseif item.Obj and item.Obj:IsA("ProximityPrompt") and type(promptFn) == "function" then
        pcall(function() promptFn(item.Obj) end)
        triggered = true
    elseif item.Obj and item.Obj:IsA("ClickDetector") and type(clickFn) == "function" then
        pcall(function() clickFn(item.Obj) end)
        triggered = true
    elseif item.Kind == "npc" and item.Owner then
        local pr = item.Owner:FindFirstChildWhichIsA("ProximityPrompt", true)
        local cd = item.Owner:FindFirstChildWhichIsA("ClickDetector", true)
        if pr and type(promptFn) == "function" then
            pcall(function() promptFn(pr) end)
            triggered = true
        end
        if cd and type(clickFn) == "function" then
            pcall(function() clickFn(cd) end)
            triggered = true
        end
        task.wait(0.18)
        if not isDialogueVisible() then
            local head = item.Owner:FindFirstChild("Head") or item.Part
            if tapWorldPartOnScreen(head) then
                triggered = true
            end
        end
    end

    local fullReply = ""
    local kw = preferredDialogueKw or {
        "rumor", "tin đồn", "boss", "stirs", "accept", "chấp nhận",
        "yes", "có", "sure", "help", "giúp", "ok", "next", "tiếp",
        "complete", "claim", "nhận", "ready", "start", "thanks",
    }
    for step = 1, 5 do
        task.wait(0.28)
        if not isDialogueVisible() and step > 1 then break end
        local txt = readAndAdvanceDialogue(kw)
        if txt ~= "" then fullReply = fullReply .. " " .. txt end
    end

    if not skipReclaim and checkSecretLevelGain then
        checkSecretLevelGain(item.Kind == "npc" and item or nil)
    end
    return triggered, fullReply
end

checkSecretLevelGain = function(npcItem)
    local curLvl = getPlayerLevel()
    if curLvl > lastObservedLevel then
        local delta = curLvl - lastObservedLevel
        lastObservedLevel = curLvl
        sessionLevelsGained = sessionLevelsGained + delta
        lastTaskSummary = string.format("Vừa tăng +%d cấp -> Lv %d/3000", delta, curLvl)
        notify("🎉 HOÀN THÀNH BÍ MẬT LV 3000!", string.format("Nhận +%d cấp (Tổng phiên: +%d) -> Cấp %d / 3000!", delta, sessionLevelsGained, curLvl), 7)
        -- Khắc phục lỗi game chỉ trả +2 thay vì +5 cấp khi trả NPC: nói chuyện lại ngay!
        if delta > 0 and delta < 5 and npcItem and npcItem.Owner and npcItem.Owner.Parent then
            for _ = 1, 2 do
                task.wait(0.35)
                triggerSecretObject(npcItem, nil, true)
                local afterReclaim = getPlayerLevel()
                if afterReclaim > lastObservedLevel then
                    local extra = afterReclaim - lastObservedLevel
                    lastObservedLevel = afterReclaim
                    sessionLevelsGained = sessionLevelsGained + extra
                    notify("🎉 Đã nhận bù đủ +5 cấp!", string.format("Nhận thêm +%d cấp -> Cấp %d / 3000!", extra, afterReclaim), 6)
                end
            end
        end
        return true
    end
    return false
end

local function activatePropWithTool(part, owner, weaponMode, durationSec, useBuso, useSkillTap)
    if not part or not part.Parent then return false end
    local char = Player.Character
    if useBuso == false then
        if char and char:FindFirstChild("HasBuso") then
            safeCommF("Buso")
        end
    else
        checkHaki()
        if char and not char:FindFirstChild("HasBuso") then
            safeCommF("Buso")
        end
    end

    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    if (hrp.Position - part.Position).Magnitude > 12 then
        toTarget(CFrame.new(part.Position + Vector3.new(0, 3.5, 4)))
    end

    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    local regAtk = net and (net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack"))
    local regHit = net and (net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit"))

    local weaponCycle
    if weaponMode == "Cycle4" then
        weaponCycle = {"Melee", "Sword", "Gun", "Blox Fruit"}
    elseif type(weaponMode) == "string" and weaponMode ~= "" then
        weaponCycle = {weaponMode}
    else
        weaponCycle = {_G.SelectWeapon or "Melee"}
    end

    local tEnd = os.clock() + (durationSec or 2.8)
    local wIdx = 1
    local sentSkill = false
    while os.clock() < tEnd and _G.AutoSecret3000 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if not part or not part.Parent or part.Transparency >= 0.95 then
            checkSecretLevelGain(nil)
            return true
        end
        equipWeapon(weaponCycle[wIdx])
        wIdx = (wIdx % #weaponCycle) + 1
        char = Player.Character
        hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            local stand = part.Position + Vector3.new(0, 3, 4.5)
            hrp.CFrame = CFrame.lookAt(stand, part.Position)
            holdWaitHover(stand)
        end
        if regAtk and regHit then
            pcall(function()
                regAtk:FireServer(0)
                regHit:FireServer(part, {{owner or part, part}})
            end)
        end
        pcall(attack)
        local tool = char and char:FindFirstChildOfClass("Tool")
        if tool then pcall(function() tool:Activate() end) end
        tapWorldPartOnScreen(part)
        if useSkillTap and not sentSkill then
            sentSkill = true
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Z, false, game)
                task.wait(0.06)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Z, false, game)
            end)
        end
        task.wait(0.2)
    end
    checkSecretLevelGain(nil)
    return true
end

local function strikeBreakableObject(item)
    if not item or not item.Part or not item.Part.Parent then return false end
    local lowTitle = string.lower(tostring(item.Title or ""))
    local wMode = nil
    local useBuso = true
    local useSkill = false
    if lowTitle:find("statue", 1, true) or lowTitle:find("bell", 1, true) then
        wMode = "Cycle4"
    elseif lowTitle:find("rope", 1, true) or lowTitle:find("windmill", 1, true) or lowTitle:find("sail", 1, true) then
        wMode = "Sword"
    elseif lowTitle:find("cactus", 1, true) then
        wMode = "Sword"
        useBuso = false
    elseif lowTitle:find("monolith", 1, true) or lowTitle:find("pillar", 1, true) or lowTitle:find("rune", 1, true) or lowTitle:find("tablet", 1, true) then
        wMode = "Melee"
    elseif lowTitle:find("ice", 1, true) or lowTitle:find("cloud", 1, true) then
        wMode = "Melee"
        useSkill = true
    end
    return activatePropWithTool(item.Part, item.Owner, wMode, wMode == "Cycle4" and 3.4 or 2.6, useBuso, useSkill)
end

local function secretHasSolidGround(pos)
    if not pos then return false, nil end
    local ok, hit = pcall(function()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = Player.Character and { Player.Character } or {}
        return workspace:Raycast(pos + Vector3.new(0, 12, 0), Vector3.new(0, -65, 0), params)
    end)
    if ok and hit and hit.Instance and hit.Material ~= Enum.Material.Water and hit.Position.Y >= 6 then
        return true, hit.Position
    end
    return false, nil
end

local function rescueSecretFromWater()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return false end
    local okSt, st = pcall(function() return hum:GetState() end)
    if (okSt and st == Enum.HumanoidStateType.Swimming) or (hrp.Position.Y < 14 and not secretHasSolidGround(hrp.Position)) then
        local safePos = Vector3.new(hrp.Position.X, 110, hrp.Position.Z)
        pcall(function()
            hrp.CFrame = CFrame.new(safePos)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        holdWaitHover(safePos)
        return true
    end
    return false
end

local function getLiveSecretPoint(isl, subIdx)
    if not isl then return nil end
    local pts = (type(isl.SubPoints) == "table" and #isl.SubPoints > 0) and isl.SubPoints or { isl.Pos }
    local rawPt = pts[math.clamp(subIdx or 1, 1, #pts)] or isl.Pos
    if isl.LocationName and WorldResolver and WorldResolver.GetLiveIslandPos then
        local liveBase = WorldResolver.GetLiveIslandPos(isl.LocationName)
        if liveBase then
            if (subIdx or 1) == 1 then
                return Vector3.new(liveBase.X, math.max(liveBase.Y + 25, rawPt.Y, 65), liveBase.Z)
            end
            local shift = Vector3.new(liveBase.X - isl.Pos.X, 0, liveBase.Z - isl.Pos.Z)
            if shift.Magnitude > 80 and shift.Magnitude < 2500 then
                return Vector3.new(rawPt.X + shift.X, math.max(rawPt.Y, 65), rawPt.Z + shift.Z)
            end
        end
    end
    return Vector3.new(rawPt.X, math.max(rawPt.Y, 65), rawPt.Z)
end

local function moveToSecretIsland(isl, subIdx)
    if not isl then return false end
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local targetVec = getLiveSecretPoint(isl, subIdx) or isl.Pos

    if isl.Entrance and (hrp.Position - targetVec).Magnitude > 2500 and (os.clock() - lastEntranceCallAt) >= 4 then
        lastEntranceCallAt = os.clock()
        safeCommF("requestEntrance", isl.Entrance)
        task.wait(0.6)
    end

    if (hrp.Position - targetVec).Magnitude > 45 then
        toTarget(CFrame.new(targetVec + Vector3.new(0, 8, 0)))
        local c2 = Player.Character
        local r2 = c2 and c2:FindFirstChild("HumanoidRootPart")
        if r2 and not secretHasSolidGround(r2.Position) then
            holdWaitHover(Vector3.new(r2.Position.X, math.max(r2.Position.Y, 85), r2.Position.Z))
        end
        return false
    end
    return true
end

Secret3000.AskSecretsMaster = function(silent)
    if WorldSea ~= 1 then
        if not silent then
            notify("⭐ Secrets Master", "Secrets Master ở Middle Town (Biển 1) — hãy về Biển 1 trước!", 5)
        end
        return nil
    end
    lastSecretsMasterCheckAt = os.clock()
    local fallback = Vector3.new(-655, 42, 1550)
    local livePos = (WorldResolver and WorldResolver.FindExactNamedNpcPos and WorldResolver.FindExactNamedNpcPos({"Secrets Master", "Secret Master"}, fallback, 3500)) or fallback
    toTarget(CFrame.new(livePos + Vector3.new(0, 3, 0)))
    stopFarmMovement()
    task.wait(0.25)

    local npcObj = nil
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, npc in ipairs(npcs:GetChildren()) do
            local ln = string.lower(npc.Name)
            if ln:find("secrets master", 1, true) or ln:find("secret master", 1, true) then
                npcObj = npc
                break
            end
        end
    end

    local reply = ""
    if npcObj then
        local part = getPartForInstance(npcObj)
        if part then
            local _, dlgText = triggerSecretObject({
                Obj = npcObj:FindFirstChildWhichIsA("ProximityPrompt", true) or npcObj:FindFirstChildWhichIsA("ClickDetector", true) or npcObj,
                Owner = npcObj,
                Part = part,
                Kind = "npc",
                Title = npcObj.Name,
                Dist = 0,
            }, {"boss", "stirs", "which", "next", "trùm", "thức tỉnh"})
            reply = tostring(dlgText or "")
        end
    end

    local pinned = pinIslandFromText(reply, "SecretsMaster")
    if not silent then
        if pinned then
            notify("⭐ Secrets Master", "Phát hiện Boss/Sự kiện giờ này tại: " .. pinned.Name .. "\nĐã tự khóa làm ưu tiên #1!", 7)
        else
            notify("⭐ Secrets Master", "Đã tới Middle Town & hỏi Secrets Master. Hãy xem khung thoại trên màn hình hoặc bật Auto NV Lv 3000 để tự tuần tra 13 đảo!", 6)
        end
    end
    return pinned, reply
end

local lastWaveCombatAt = 0

local function findLiveNpcByKeywords(kwList, maxDist)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local myPos = hrp and hrp.Position or nil
    local npcs = workspace:FindFirstChild("NPCs")
    if not npcs then return nil, nil end
    local bestNpc, bestPart, bestD = nil, nil, maxDist or 950
    for _, npc in ipairs(npcs:GetChildren()) do
        local ln = string.lower(npc.Name)
        if matchKeywordList(ln, kwList) then
            local p = getPartForInstance(npc)
            if p then
                local d = myPos and (p.Position - myPos).Magnitude or 0
                if d <= bestD then
                    bestD = d
                    bestNpc = npc
                    bestPart = p
                end
            end
        end
    end
    return bestNpc, bestPart
end

-- Bộ giải chuyên biệt cho các nhiệm vụ tối ưu nhất (Frozen Ice -> Colosseum 3 đợt -> Desert Hasan -> Fountain Sewer)
local function runDedicatedIslandSolver(isl, tagPrefix)
    if not isl then return false end
    local now = os.clock()

    -- 1. Frozen Village: phá băng giải cứu Ability Teacher ngay trong hang băng + nói chuyện nhận +5 cấp
    if isl.Id == "FrozenVillage" then
        local teacher, tPart = findLiveNpcByKeywords({"ability teacher"}, 850)
        if teacher and tPart then
            local map = workspace:FindFirstChild("Map")
            if map then
                for _, folder in ipairs(map:GetChildren()) do
                    local ref = getPartForInstance(folder)
                    if (not ref) or (ref.Position - tPart.Position).Magnitude <= 1200 then
                        for _, desc in ipairs(folder:GetDescendants()) do
                            if (desc:IsA("BasePart") or desc:IsA("Model")) and not interactedCooldowns[desc] then
                                local dl = string.lower(desc.Name)
                                if dl:find("ice", 1, true) or dl:find("block", 1, true) or dl:find("frozen", 1, true) or dl:find("crystal", 1, true) then
                                    local p = getPartForInstance(desc)
                                    if p and p.Transparency < 0.92 and p.Size.Magnitude <= 65 and (p.Position - tPart.Position).Magnitude <= 55 then
                                        interactedCooldowns[desc] = now + 45
                                        lastSecretStatus = tagPrefix .. "[Frozen] Đang phá băng giải cứu Ability Teacher..."
                                        activatePropWithTool(p, desc, "Melee", 3.2, true, true)
                                        triggerSecretObject({Obj = teacher, Owner = teacher, Part = tPart, Kind = "npc", Title = teacher.Name, Dist = 0})
                                        return true
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2. Colosseum: tự gặp Colosseum Emperor mở 3 đợt đấu trường trước rồi trụ lại chờ đủ cả 3 đợt quái
    if isl.Id == "Colosseum" then
        local emp, ePart = findLiveNpcByKeywords({"colosseum emperor", "emperor"}, 850)
        if emp and ePart then
            local cdUntil = interactedCooldowns[emp]
            if not cdUntil or now >= cdUntil then
                interactedCooldowns[emp] = now + 55
                lastSecretStatus = tagPrefix .. "[Colosseum] Đang gặp Colosseum Emperor mở/trả thử thách 3 đợt..."
                triggerSecretObject({Obj = emp, Owner = emp, Part = ePart, Kind = "npc", Title = emp.Name, Dist = 0})
                lastWaveCombatAt = now
                return true
            end
        end
    end

    -- 3. Desert: ưu tiên nói chuyện Desert Merchant -> cứu Hasan -> trả Desert Merchant
    if isl.Id == "Desert" then
        local hasan, hPart = findLiveNpcByKeywords({"hasan"}, 900)
        if hasan and hPart then
            local cdH = interactedCooldowns[hasan]
            if not cdH or now >= cdH then
                -- Kiểm tra xem quanh Hasan còn Skeleton không trước khi nói chuyện
                local nearItems = scanNearbySecretObjects(650)
                for _, it in ipairs(nearItems) do
                    if it.Kind == "combat" and it.Obj and it.Obj.Parent then
                        lastWaveCombatAt = now
                        lastSecretStatus = tagPrefix .. "[Desert] Đang dọn Skeleton giải cứu Hasan: " .. it.Title
                        engageTarget(it.Obj, it.Obj.Name, _G.SelectWeapon, false)
                        return true
                    end
                end
                interactedCooldowns[hasan] = now + 60
                lastSecretStatus = tagPrefix .. "[Desert] Đang nói chuyện giải cứu Hasan..."
                triggerSecretObject({Obj = hasan, Owner = hasan, Part = hPart, Kind = "npc", Title = hasan.Name, Dist = 0})
                local merch, mPart = findLiveNpcByKeywords({"desert merchant", "desert adventurer"}, 950)
                if merch and mPart then
                    interactedCooldowns[merch] = 0
                end
                return true
            end
        end
    end

    return false
end

local function getCurrentOptimalIsland()
    local now = os.clock()
    for offset = 0, #OPTIMAL_PATROL_IDS - 1 do
        local idx = ((patrolIslandIdx - 1 + offset) % #OPTIMAL_PATROL_IDS) + 1
        local id = OPTIMAL_PATROL_IDS[idx]
        local doneUntil = islandDoneUntil[id]
        if not doneUntil or now >= doneUntil then
            patrolIslandIdx = idx
            return ISLAND_BY_ID[id] or SECRET_ISLANDS[1]
        end
    end
    table.clear(islandDoneUntil)
    patrolIslandIdx = 1
    return ISLAND_BY_ID[OPTIMAL_PATROL_IDS[1]] or SECRET_ISLANDS[1]
end

Secret3000.GetProgressReport = function()
    local lvl = getPlayerLevel()
    local secretLv = lvl >= 2800 and math.clamp(lvl - 2800, 0, 200) or 0
    local starsEst = math.floor(secretLv / 5)
    local remain = math.max(0, 40 - starsEst)
    local nearbyCount = WorldSea == 1 and #scanNearbySecretObjects(900) or 0
    local curId = OPTIMAL_PATROL_IDS[patrolIslandIdx] or "FrozenVillage"
    local curIsl = ISLAND_BY_ID[curId] or SECRET_ISLANDS[1]
    local lines = {
        string.format("Cấp hiện tại: %d / 3000 (Biển %d • Phiên này: +%d cấp)", lvl, WorldSea, sessionLevelsGained),
        string.format("Tiến độ Bí mật: %d / 40 (+%d/200 cấp • còn ~%d bí mật)", starsEst, secretLv, remain),
        "Đảo tối ưu hiện tại: " .. (curIsl and curIsl.Name or "Frozen Village"),
        "Ưu tiên sự kiện: " .. ((priorityIslandId and os.clock() < priorityUntil) and tostring(priorityReason) or "Đang chạy hàng đợi tối ưu"),
        "Mục tiêu bí mật quanh đây: " .. tostring(nearbyCount) .. " | Kết quả gần nhất: " .. lastTaskSummary,
        "Trạng thái: " .. tostring(lastSecretStatus),
    }
    return table.concat(lines, "\n")
end

Secret3000.InspectCurrentIsland = function()
    if WorldSea ~= 1 then
        notify("🔬 Quét chẩn đoán", "Bạn đang ở Biển " .. WorldSea .. " — hãy về Biển 1 để quét vật thể Bí mật!", 5)
        return
    end
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local myPos = hrp.Position

    local npcList, mobList, objList = {}, {}, {}
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, n in ipairs(npcs:GetChildren()) do
            local p = getPartForInstance(n)
            if p and (p.Position - myPos).Magnitude <= 750 then
                table.insert(npcList, string.format("%s (%dm)", n.Name, math.floor((p.Position - myPos).Magnitude)))
            end
        end
    end
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, m in ipairs(enemies:GetChildren()) do
            local p = m:FindFirstChild("HumanoidRootPart")
            if p and (p.Position - myPos).Magnitude <= 750 then
                table.insert(mobList, string.format("%s (%dm)", m.Name, math.floor((p.Position - myPos).Magnitude)))
            end
        end
    end
    local items = scanNearbySecretObjects(750)
    for i = 1, math.min(#items, 12) do
        local it = items[i]
        table.insert(objList, string.format("[%s] %s (%dm)", it.Kind, it.Title, math.floor(it.Dist)))
    end

    local summary = table.concat({
        "NPCs gần (" .. #npcList .. "): " .. (#npcList > 0 and table.concat(npcList, ", ") or "Không"),
        "Enemies gần (" .. #mobList .. "): " .. (#mobList > 0 and table.concat(mobList, ", ") or "Không"),
        "Mục tiêu Bí mật (" .. #items .. "): " .. (#objList > 0 and table.concat(objList, " | ") or "Không thấy"),
    }, "\n")
    print("[HAOTOOL SECRET3000 INSPECT]\n" .. summary)
    notify("🔬 Chẩn đoán Đảo Bí mật (750m)", summary, 11)
end

Secret3000.Step = function()
    checkSecretLevelGain(nil)
    local lvl = getPlayerLevel()
    if lvl >= 3000 then
        clearFarmTarget()
        stopFarmMovement()
        lastSecretStatus = "🎉 Đã đạt MAX LEVEL 3000 (40/40 Bí mật hoàn tất)!"
        return
    end

    -- Nếu đang ở Biển 2/3 & bật Tuần tra -> tự lưu trạng thái và chuyển về Biển 1!
    if WorldSea ~= 1 then
        if _G.AutoSecret3000Patrol then
            if (os.clock() - lastTravelSea1At) >= 15 then
                lastTravelSea1At = os.clock()
                lastSecretStatus = "Đang tự chuyển từ Biển " .. WorldSea .. " về Biển 1 để làm 40 Bí mật Lv 3000..."
                saveTeleportState()
                notify("🌊 Auto NV Level 3000", "Đang tự động quay về Biển 1 để cày 40 Bí mật lên 3000...", 5)
                safeCommF("TravelMain")
            end
        else
            lastSecretStatus = "Auto NV Lv 3000 chỉ chạy tại Biển 1 (hãy bấm 'Về Biển 1' hoặc bật Tự về Biển 1)."
        end
        return
    end

    if not _G.AutoSecret3000 or not modeCanMove("secret3000") then return end

    if rescueSecretFromWater() then
        lastSecretStatus = "Đang nâng lên độ cao an toàn (chống rơi biển)..."
        task.wait(0.15)
        return
    end

    local now = os.clock()
    local starsDone = lvl >= 2800 and math.clamp(math.floor((lvl - 2800) / 5), 0, 40) or 0
    local tagPrefix = string.format("[%d/40★] ", starsDone)

    -- ƯU TIÊN 1: Boss Thức Tỉnh đang xuất hiện trực tiếp ở Biển 1 -> bay tới hạ ngay!
    local globalAwk = findGlobalAwakenedBossSea1()
    if globalAwk and globalAwk.Parent then
        local bRoot = globalAwk:FindFirstChild("HumanoidRootPart")
        if bRoot then
            lastSecretStatus = tagPrefix .. "Đang hạ Boss Thức Tỉnh: " .. globalAwk.Name
            if globalAwk.Parent == ReplicatedStorage then
                if bRoot.Position.Y > 4500 and (os.clock() - lastEntranceCallAt) >= 4 then
                    lastEntranceCallAt = os.clock()
                    safeCommF("requestEntrance", Vector3.new(-7894.618, 5547.142, -380.291))
                    task.wait(0.5)
                elseif bRoot.Position.X > 50000 and (os.clock() - lastEntranceCallAt) >= 4 then
                    lastEntranceCallAt = os.clock()
                    safeCommF("requestEntrance", Vector3.new(61163.852, 11.680, 1819.785))
                    task.wait(0.5)
                end
                toTarget(CFrame.new(bRoot.Position + Vector3.new(0, 16, 0)))
                return
            end
            engageTarget(globalAwk, globalAwk.Name, _G.SelectWeapon, false)
            checkSecretLevelGain(nil)
            return
        end
    end

    -- ƯU TIÊN 2: Chọn đảo mục tiêu theo THỨ TỰ TỐI ƯU NHẤT (Frozen -> Pirate -> Desert -> Colosseum -> Prison -> Magma -> Fountain...)
    local targetIsland = nil
    local isFullPatrol = (_G.SelectedSecretIsland == nil or _G.SelectedSecretIsland == "" or _G.SelectedSecretIsland == AUTO_PATROL_LABEL)

    if priorityIslandId and now < priorityUntil and ISLAND_BY_ID[priorityIslandId] then
        targetIsland = ISLAND_BY_ID[priorityIslandId]
    elseif not isFullPatrol and ISLAND_BY_NAME[_G.SelectedSecretIsland] then
        targetIsland = ISLAND_BY_NAME[_G.SelectedSecretIsland]
    elseif _G.AutoSecret3000Patrol then
        -- Ghé Secrets Master mỗi 10 phút trong nửa cuối giờ để lấy lịch Boss Thức Tỉnh
        if lastSecretsMasterCheckAt > 0 and (now - lastSecretsMasterCheckAt) >= 600 then
            lastSecretStatus = tagPrefix .. "Đang ghé Secrets Master kiểm tra Boss Thức Tỉnh giờ này..."
            Secret3000.AskSecretsMaster(true)
            return
        elseif lastSecretsMasterCheckAt == 0 then
            lastSecretsMasterCheckAt = now
        end
        targetIsland = getCurrentOptimalIsland()
    end

    -- Bay tới điểm quét hiện tại của đảo mục tiêu và chờ 0.55s cho StreamingEnabled tải đủ NPC & vật giải đố!
    if targetIsland then
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local pts = (type(targetIsland.SubPoints) == "table" and #targetIsland.SubPoints > 0) and targetIsland.SubPoints or { targetIsland.Pos }
        local activePt = getLiveSecretPoint(targetIsland, patrolSubIdx) or targetIsland.Pos
        if hrp and (hrp.Position - activePt).Magnitude > 260 then
            lastSecretStatus = tagPrefix .. "Đang tới " .. targetIsland.Name .. string.format(" (Điểm %d/%d)", patrolSubIdx, #pts)
            moveToSecretIsland(targetIsland, patrolSubIdx)
            patrolIslandEnteredAt = os.clock()
            task.wait(0.55)
            return
        end
    end

    -- ƯU TIÊN 3A: Chạy bộ giải nhiệm vụ chuyên biệt cho đảo đang đứng (Frozen Ice / Colosseum 3 đợt / Desert Hasan)
    if targetIsland and runDedicatedIslandSolver(targetIsland, tagPrefix) then
        patrolIslandEnteredAt = os.clock()
        return
    end

    -- ƯU TIÊN 3B: Quét & xử lý triệt để 5 nhóm mục tiêu Bí mật quanh nhân vật
    local items = scanNearbySecretObjects(850)

    -- 1. Quái Bí mật / Boss sóng (Tavern Pirates, Desert Skeletons, Evil Slimes, Escaped, Wraiths, Megalo Brute...)
    for _, item in ipairs(items) do
        if (item.Kind == "awakened" or item.Kind == "combat") and item.Obj and item.Obj.Parent then
            patrolIslandEnteredAt = now
            lastWaveCombatAt = now
            lastSecretStatus = tagPrefix .. "Đang hạ mục tiêu Bí mật: " .. item.Title
            engageTarget(item.Obj, item.Obj.Name, _G.SelectWeapon, false)
            checkSecretLevelGain(nil)
            return
        end
    end

    -- Nếu vừa đánh xong 1 đợt quái (VD: Colosseum đợt 1->2->3, Hasan 4 Skeletons, Sewer Crane -> Megalo Brute), trụ lại 4s chờ đợt tiếp theo!
    if (now - lastWaveCombatAt) < 4.0 then
        lastSecretStatus = tagPrefix .. "Đang chờ đợt quái Bí mật kế tiếp xuất hiện..."
        return
    end

    -- 2. Vật nhặt chạm & Nút giải đố (sắp xếp ưu tiên cần gạt màu Prison nếu có)
    for _, item in ipairs(items) do
        if (item.Kind == "touch" or item.Kind == "prompt" or item.Kind == "click") and item.Dist <= 460 then
            local cdUntil = interactedCooldowns[item.Owner]
            if not cdUntil or now >= cdUntil then
                interactedCooldowns[item.Owner] = now + 25
                patrolIslandEnteredAt = now
                lastSecretStatus = tagPrefix .. "Đang kích hoạt vật Bí mật: " .. item.Title
                local lowT = string.lower(item.Title)
                triggerSecretObject(item)
                if lowT:find("crane", 1, true) or lowT:find("sewer", 1, true) or lowT:find("chest", 1, true) then
                    lastWaveCombatAt = os.clock()
                end
                return
            end
        end
    end

    -- 3. Vật giải đố cần dùng vũ khí (5 Dây cối xay gió, 8 Bia đá, 10 Xương rồng nở, Băng, Mây bão, 4 Tượng, Chuông...)
    for _, item in ipairs(items) do
        if item.Kind == "breakable" and item.Dist <= 460 then
            local cdUntil = interactedCooldowns[item.Owner]
            if not cdUntil or now >= cdUntil then
                interactedCooldowns[item.Owner] = now + 24
                patrolIslandEnteredAt = now
                lastSecretStatus = tagPrefix .. "Đang giải vật Bí mật bằng vũ khí: " .. item.Title
                strikeBreakableObject(item)
                return
            end
        end
    end

    -- 4. NPC Bí mật (nhận gợi ý Rumor / nhận nhiệm vụ / trả nhiệm vụ nhận +5 cấp)
    for _, item in ipairs(items) do
        if item.Kind == "npc" and item.Dist <= 420 then
            local ln = string.lower(item.Title)
            if not ln:find("secrets master", 1, true) and not ln:find("secret master", 1, true) then
                local cdUntil = interactedCooldowns[item.Owner]
                if not cdUntil or now >= cdUntil then
                    interactedCooldowns[item.Owner] = now + 45
                    lastSecretStatus = tagPrefix .. "Đang nói chuyện / trả NV NPC: " .. item.Title
                    triggerSecretObject(item)
                    return
                end
            end
        end
    end

    -- ƯU TIÊN 4: Đã sạch mục tiêu tại SubPoint hiện tại -> đi hết các SubPoints trên đảo rồi mới chuyển đảo tối ưu kế tiếp!
    clearFarmTarget()
    if targetIsland then
        local pts = (type(targetIsland.SubPoints) == "table" and #targetIsland.SubPoints > 0) and targetIsland.SubPoints or { targetIsland.Pos }
        if patrolSubIdx < #pts then
            patrolSubIdx = patrolSubIdx + 1
            lastSecretStatus = tagPrefix .. "Quét điểm " .. patrolSubIdx .. "/" .. #pts .. " tại " .. targetIsland.Name
            moveToSecretIsland(targetIsland, patrolSubIdx)
            task.wait(0.55)
            return
        end

        if priorityIslandId and targetIsland.Id == priorityIslandId and (now - patrolIslandEnteredAt) >= 10 then
            priorityIslandId = nil
            priorityReason = nil
            priorityUntil = 0
        end

        if isFullPatrol and _G.AutoSecret3000Patrol then
            islandDoneUntil[targetIsland.Id] = now + 120
            patrolSubIdx = 1
            local allCooling = true
            for _, id in ipairs(OPTIMAL_PATROL_IDS) do
                if not islandDoneUntil[id] or now >= islandDoneUntil[id] then
                    allCooling = false
                    break
                end
            end
            if allCooling then
                table.clear(islandDoneUntil)
                patrolIslandIdx = 1
                if _G.AutoSecret3000Hop and (now - lastHopCycleAt) >= 90 then
                    lastHopCycleAt = now
                    lastSecretStatus = tagPrefix .. "Đã quét hết 13 đảo tối ưu -> đang đổi server tìm sự kiện/Boss mới..."
                    notify("🔄 Auto NV Level 3000", "Đã quét hết hàng đợi 13 đảo — đang đổi server tìm sự kiện/Boss mới!", 5)
                    serverHop(true, _G.LowServerMaxPlayers)
                    return
                end
                lastSecretStatus = tagPrefix .. "Hoàn tất 1 vòng 13 đảo tối ưu — kiểm tra Secrets Master & quét vòng mới..."
                Secret3000.AskSecretsMaster(true)
                return
            end
            local nextIsl = getCurrentOptimalIsland()
            lastSecretStatus = tagPrefix .. "Xong đảo -> chuyển sang đảo tối ưu kế: " .. (nextIsl and nextIsl.Name or "")
            return
        else
            patrolSubIdx = 1
            lastSecretStatus = tagPrefix .. "Đang trực tại " .. targetIsland.Name .. " (chờ quái/vật bí mật mới hoặc chuyển sang chế độ Auto 13 đảo)."
            task.wait(0.8)
            return
        end
    end

    lastSecretStatus = tagPrefix .. "Đang trực trên Biển 1 (chọn đảo hoặc bật Tuần tra 13 đảo)."
end

Secret3000.InteractNearestNow = function()
    if WorldSea ~= 1 then
        notify("🌟 Bí mật Lv 3000", "Tính năng này chỉ hoạt động tại Biển 1 (First Sea).", 4)
        return
    end
    task.spawn(function()
        local items = scanNearbySecretObjects(500)
        for _, item in ipairs(items) do
            if item.Kind == "touch" or item.Kind == "prompt" or item.Kind == "click" or item.Kind == "npc" then
                interactedCooldowns[item.Owner] = os.clock() + 6
                triggerSecretObject(item)
                notify("🔑 Đã tương tác Bí mật", item.Title .. " [" .. math.floor(item.Dist) .. "m]", 5)
                return
            elseif item.Kind == "breakable" then
                interactedCooldowns[item.Owner] = os.clock() + 6
                strikeBreakableObject(item)
                notify("💥 Đã đánh vật Bí mật", item.Title .. " [" .. math.floor(item.Dist) .. "m]", 5)
                return
            end
        end
        notify("🔑 Quét Bí mật", "Không thấy vật thể tương tác bí mật nào trong bán kính 500 studs quanh bạn.", 5)
    end)
end

Secret3000.TeleportToIsland = function(islandName)
    if WorldSea ~= 1 then
        notify("🌟 Bí mật Lv 3000", "Bạn đang ở Biển " .. WorldSea .. " — hãy bấm nút 'Về Biển 1' trước!", 5)
        return
    end
    local isl = ISLAND_BY_NAME[islandName]
    if not isl then
        isl = SECRET_ISLANDS[patrolIslandIdx] or SECRET_ISLANDS[1]
    end
    task.spawn(function()
        notify("✈️ Đảo Bí mật Lv 3000", "Đang bay tới " .. isl.Name .. "...", 4)
        if isl.Entrance then
            safeCommF("requestEntrance", isl.Entrance)
            task.wait(0.6)
        end
        local dest = getLiveSecretPoint(isl, 1) or isl.Pos
        manualTeleportTo(CFrame.new(dest))
        notify("✅ Đã tới Đảo", isl.Name .. "\nMẹo: Bật Auto NV Lv 3000 + Radar ESP để tự dọn quái & vật giải đố!", 5)
    end)
end

Secret3000.TeleportToSecretsMaster = function()
    task.spawn(function()
        Secret3000.AskSecretsMaster(false)
    end)
end

Secret3000.GetIslandNames = function() return ISLAND_NAMES end
Secret3000.GetGuide = function(name)
    if name == AUTO_PATROL_LABEL then
        return "• CHẾ ĐỘ TỰ ĐỘNG TOÀN PHẦN (13 ĐẢO • 40 BÍ MẬT • LV 2800 → 3000):\n• Nếu đang ở Biển 2/3 sẽ tự động về Biển 1.\n• Tự ghé Secrets Master nắm lịch Boss Thức Tỉnh, lắng nghe thông báo Tavern Brawl / Snowfall / Invasion theo thời gian thực.\n• Tự tuần tra 13 đảo (bỏ qua 2 đảo khởi đầu không có bí mật), tự hạ Boss Thức Tỉnh & Quái sóng, tự phá vật giải đố, tự tương tác nút/vật nhặt & trả NPC.\n• Mẹo: Bật thêm 'Tự đổi server sau 1 vòng 13 đảo' để săn liên tục các Boss xoay vòng theo giờ!"
    end
    local isl = ISLAND_BY_NAME[name]
    return isl and isl.Guide or "Chọn 1 trong 13 đảo Biển 1 để xem hướng dẫn chi tiết 3 bí mật của đảo đó."
end
Secret3000.GetStatus = function() return lastSecretStatus end
Secret3000.ClearESP = clearSecretESP

RuntimeEnv.HAOTOOL_SECRET3000 = Secret3000
end)()

-- ====== Tự cất trái: bỏ qua trái trùng và giữ trái trùng trên tay ======
local FruitStorage = {}
do
local fruitStoreState = setmetatable({}, {__mode = "k"})
local lastFruitStoreStatus = "Chưa kiểm tra trái đang giữ"

local FruitIdentityAliases = {
    kilo = "rocket", rocket = "rocket",
    chop = "blade", blade = "blade",
    falcon = "eagle", eagle = "eagle",
    barrier = "creation", creation = "creation",
    door = "portal", portal = "portal",
    paw = "pain", pain = "pain",
    soul = "spirit", spirit = "spirit",
    revive = "ghost", ghost = "ghost",
    string = "spider", spider = "spider",
    rumble = "lightning", lightning = "lightning",
    dragon = "dragon", dragoneast = "dragon", dragonwest = "dragon",
    magnet = "magnet", yeti = "yeti", gas = "gas",
}

local LegacyFruitInternalNames = {
    buddha = "Human-Human: Buddha",
    phoenix = "Bird-Bird: Phoenix",
    falcon = "Bird-Bird: Falcon",
}

local function fruitBaseName(value)
    if type(value) ~= "string" then return "" end
    local text = string.lower(value)
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    text = text:gsub("%s+fruit%s*$", "")

    local afterColon = text:match(":%s*(.+)$")
    if afterColon and afterColon ~= "" then
        text = afterColon
    elseif string.find(text, "-", 1, true) then
        text = text:match("^([^%-]+)") or text
    end

    text = text:gsub("[^%w]", "")
    return FruitIdentityAliases[text] or text
end

local function fruitToolIdentityValues(tool)
    local values, seen = {}, {}
    local function add(value)
        if type(value) == "string" and value ~= "" and not seen[value] then
            seen[value] = true
            table.insert(values, value)
        end
    end

    add(tool and tool.Name)
    if tool then
        for _, attributeName in ipairs({"FruitName", "OriginalName", "InternalName", "ItemName"}) do
            local ok, value = pcall(function() return tool:GetAttribute(attributeName) end)
            if ok then add(value) end
        end
        for _, child in ipairs(tool:GetDescendants()) do
            if child:IsA("StringValue") then
                local lowerName = string.lower(child.Name)
                if string.find(lowerName, "fruit", 1, true)
                    or string.find(lowerName, "original", 1, true)
                    or string.find(lowerName, "item", 1, true) then
                    add(child.Value)
                end
            end
        end
    end
    return values
end

local function getFruitRemote()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    return commF and commF:IsA("RemoteFunction") and commF or nil
end

local function buildFruitNameSet(data)
    local names = {}
    if type(data) ~= "table" then return names end

    for key, entry in pairs(data) do
        local rawName = nil
        if type(entry) == "string" then
            rawName = entry
        elseif type(entry) == "table" then
            rawName = entry.Name or entry.name or entry.FruitName or entry.ItemName
        elseif type(key) == "string" then
            rawName = key
        end

        local base = fruitBaseName(rawName)
        if base ~= "" then names[base] = rawName end
    end
    return names
end

local function fetchStoredFruitNames()
    local commF = getFruitRemote()
    if not commF then return nil, "Không tìm thấy kho trái của game." end

    local ok, inventory = pcall(function()
        return commF:InvokeServer("getInventoryFruits")
    end)
    if not ok or type(inventory) ~= "table" then
        return nil, "Chưa đọc được danh sách trái trong kho."
    end
    return buildFruitNameSet(inventory), inventory
end

local function resolveFruitInternalName(tool)
    local identityValues = fruitToolIdentityValues(tool)
    local wantedBases = {}
    local directInternalName = nil
    for _, value in ipairs(identityValues) do
        local base = fruitBaseName(value)
        if base ~= "" then wantedBases[base] = true end
        local lowerValue = string.lower(value)
        if string.find(value, "-", 1, true)
            and not string.find(lowerValue, " fruit", 1, true) then
            directInternalName = directInternalName or value
        end
    end

    local commF = getFruitRemote()
    if commF then
        local ok, catalog = pcall(function() return commF:InvokeServer("GetFruits") end)
        if ok and type(catalog) == "table" then
            for _, entry in pairs(catalog) do
                local name = type(entry) == "table" and (entry.Name or entry.name) or nil
                if name and wantedBases[fruitBaseName(name)] then
                    return name
                end
            end
        end
    end

    if directInternalName then return directInternalName end

    for base in pairs(wantedBases) do
        if LegacyFruitInternalNames[base] then
            return LegacyFruitInternalNames[base]
        end
    end

    local displayName = tool and tool.Name or ""
    displayName = displayName:gsub("%s+[Ff][Rr][Uu][Ii][Tt]%s*$", "")
    displayName = displayName:gsub("^%s+", ""):gsub("%s+$", "")
    if displayName == "" then return nil end
    if string.find(displayName, "-", 1, true) then return displayName end
    return displayName .. "-" .. displayName
end

local function isOwnedPhysicalFruitTool(tool)
    if not tool or not tool.Parent or not tool:IsA("Tool") then return false end
    -- Trái vật lý (nhặt / random) luôn có "Fruit" / "Trái" trong tên HOẶC có EatRemote (tách biệt hoàn toàn với trái đã ăn trên thanh kỹ năng như "Flame-Flame"!)
    if tool:FindFirstChild("EatRemote") then return true end
    local low = string.lower(tool.Name)
    if string.find(low, "fruit", 1, true) or string.find(low, "trái", 1, true) then
        return true
    end
    return false
end

local function getOwnedFruitTools()
    local tools, seen = {}, {}
    local function scan(container)
        if not container then return end
        for _, object in ipairs(container:GetChildren()) do
            if isOwnedPhysicalFruitTool(object) and not seen[object] then
                seen[object] = true
                table.insert(tools, object)
            end
        end
    end
    scan(Player.Character)
    scan(Player:FindFirstChildOfClass("Backpack"))
    return tools
end

local function unequipPhysicalFruitAndRestoreWeapon(tool)
    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if char and tool and tool.Parent == char then
        if hum then pcall(function() hum:UnequipTools() end) end
        local bp = Player:FindFirstChildOfClass("Backpack")
        if bp and tool.Parent == char then
            pcall(function() tool.Parent = bp end)
        end
        if equipWeapon then
            pcall(function() equipWeapon(_G.SelectWeapon or "Melee") end)
        end
    end
    if dismissFruitPromptDialog then
        dismissFruitPromptDialog()
    end
end

local function lockToolAsDuplicate(tool, state)
    state.lockedDuplicate = true
    state.nextAttempt = math.huge
    unequipPhysicalFruitAndRestoreWeapon(tool)
    lastFruitStoreStatus = tool.Name .. " đã có trong túi — đã cất xuống balo & bỏ qua (không spam)"
    if not state.duplicateNotified then
        state.duplicateNotified = true
        notify(
            "📦 Trái đã có trong túi",
            tool.Name .. " đã có sẵn trong túi đồ. Đã bỏ cầm tay, chuyển lại vũ khí và ngừng spam cất lại.",
            5
        )
    end
end

local function storeOwnedFruitTool(tool, force)
    if not isOwnedPhysicalFruitTool(tool) then return "ignored" end
    local state = fruitStoreState[tool]
    if not state then
        state = {nextAttempt = 0, duplicateNotified = false, lockedDuplicate = false, lockedFailed = false, failCount = 0}
        fruitStoreState[tool] = state
    end

    -- Nếu trái này đã xác nhận trùng (hoặc vượt quá số lần thử lỗi) và không bấm ép cất thủ công -> bỏ qua hoàn toàn, KHÔNG gọi remote nữa!
    if not force then
        if state.lockedDuplicate then return "duplicate" end
        if state.lockedFailed then return "failed" end
        if os.clock() < state.nextAttempt then return "waiting" end
    else
        state.lockedDuplicate = false
        state.lockedFailed = false
        state.failCount = 0
        state.duplicateNotified = false
    end

    state.nextAttempt = os.clock() + 6

    local storedNames, inventoryError = fetchStoredFruitNames()
    local toolBase = ""
    for _, value in ipairs(fruitToolIdentityValues(tool)) do
        toolBase = fruitBaseName(value)
        if toolBase ~= "" then break end
    end
    if toolBase == "" then
        state.failCount = (state.failCount or 0) + 1
        if state.failCount >= 3 then state.lockedFailed = true end
        lastFruitStoreStatus = "Không nhận diện được " .. tostring(tool.Name)
        return "failed"
    end

    local alreadyInBag = storedNames ~= nil and storedNames[toolBase] ~= nil

    local internalName = resolveFruitInternalName(tool)
    local commF = getFruitRemote()
    if not internalName or not commF then
        if alreadyInBag then
            lockToolAsDuplicate(tool, state)
            return "duplicate"
        end
        state.failCount = (state.failCount or 0) + 1
        if state.failCount >= 3 then state.lockedFailed = true end
        lastFruitStoreStatus = inventoryError or ("Chưa xác định được tên kho của " .. tool.Name)
        return "failed"
    end

    -- Thử cất ĐÚNG 1 LẦN qua server (hỗ trợ cả người chơi có Gamepass +1 Fruit Storage; nếu đã đầy/trùng thì khóa vĩnh viễn không spam!)
    local ok, result = pcall(function()
        return commF:InvokeServer("StoreFruit", internalName, tool)
    end)
    if not ok then
        if alreadyInBag then
            lockToolAsDuplicate(tool, state)
            return "duplicate"
        end
        state.failCount = (state.failCount or 0) + 1
        if state.failCount >= 3 then state.lockedFailed = true end
        lastFruitStoreStatus = "Cất " .. tool.Name .. " thất bại"
        return "failed"
    end

    task.wait(0.35)
    local stored = (not tool.Parent) or (tool.Parent ~= Player.Character and tool.Parent ~= Player:FindFirstChildOfClass("Backpack"))
    if stored then
        lastFruitStoreStatus = "Đã cất " .. tool.Name .. " vào túi"
        notify("📦 Đã cất trái vào túi", tool.Name .. " đã được cất an toàn vào túi đồ.", 4)
        return "stored"
    end

    local resultText = string.lower(tostring(result or ""))
    if alreadyInBag
        or string.find(resultText, "already", 1, true)
        or string.find(resultText, "đã có", 1, true)
        or string.find(resultText, "max", 1, true)
        or string.find(resultText, "full", 1, true)
        or string.find(resultText, "storage", 1, true)
        or string.find(resultText, "limit", 1, true) then
        lockToolAsDuplicate(tool, state)
        return "duplicate"
    end

    state.failCount = (state.failCount or 0) + 1
    unequipPhysicalFruitAndRestoreWeapon(tool)
    if state.failCount >= 3 then
        state.lockedFailed = true
        lastFruitStoreStatus = "Không thể cất " .. tool.Name .. " (có thể đang trong PvP hoặc túi đã đầy) — đã dừng thử lại"
        notify("⚠️ Dừng cất trái", lastFruitStoreStatus, 5)
    else
        lastFruitStoreStatus = "Game chưa xác nhận cất " .. tool.Name .. " (" .. state.failCount .. "/3)"
    end
    return "failed"
end

local function storeOwnedFruitsNow(force)
    local stored, duplicates, failed = 0, 0, 0
    for _, tool in ipairs(getOwnedFruitTools()) do
        local result = storeOwnedFruitTool(tool, force)
        if result == "stored" then
            stored = stored + 1
        elseif result == "duplicate" then
            duplicates = duplicates + 1
        elseif result == "failed" then
            failed = failed + 1
        end
        if result == "stored" or result == "failed" then
            task.wait(0.15)
        end
    end
    return stored, duplicates, failed
end

task.spawn(function()
    task.wait(2)
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        -- Nếu đang Auto Farm/Auto Nhặt mà bảng hỏi "Trái Blox" bị bật lên hoặc trái vật lý lỡ cầm trên tay -> tự bỏ cầm & đóng bảng ngay!
        -- (Tôn trọng HAOTOOL_PAUSE_FRUIT_STORE_UNTIL để KHÔNG giật trái ra khỏi tay khi đang nộp trái cho Trevor / đổi Chip Raid!)
        if getActiveMovementMode() ~= nil and os.clock() >= (RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL or 0) then
            if dismissFruitPromptDialog then dismissFruitPromptDialog() end
            local char = Player.Character
            local equipped = char and char:FindFirstChildOfClass("Tool")
            if equipped and isOwnedPhysicalFruitTool(equipped) then
                unequipPhysicalFruitAndRestoreWeapon(equipped)
            end
        end
        if _G.AutoStoreFruit and os.clock() >= (RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL or 0) then
            -- Chỉ gọi kiểm tra khi thật sự có trái vật lý chưa bị khóa trùng trong Backpack/Character (0 spam remote!)
            local hasPending = false
            for _, tool in ipairs(getOwnedFruitTools()) do
                local st = fruitStoreState[tool]
                if not st or (not st.lockedDuplicate and not st.lockedFailed and os.clock() >= st.nextAttempt) then
                    hasPending = true
                    break
                end
            end
            if hasPending then
                runFeature("Tự cất trái", function() storeOwnedFruitsNow(false) end)
            end
            task.wait(0.8)
        else
            task.wait(1.2)
        end
    end
end)

FruitStorage.StoreNow = storeOwnedFruitsNow
FruitStorage.GetStatus = function() return lastFruitStoreStatus end
end

-- ====== HỆ THỐNG RANDOM TRÁI ÁC QUỶ (GACHA 2 GIỜ/LẦN — KIỂM TRA CẤP, BELI, TÚI ĐỒ & ZIOLES) ======
;(function()
    local GACHA_COOLDOWN_SECONDS = 7205 -- 2 giờ + 5 giây đệm
    -- Tọa độ dự phòng trên cao theo Update 30 (Sea 1 chuyển từ Đảo Khỉ sang Middle Town!)
    local ZIOLES_POS_BY_SEA = {
        [1] = Vector3.new(-655, 45, 1550),      -- Middle Town (Sea 1 — Update 30)
        [2] = Vector3.new(-385, 76, 297),       -- Cafe (Sea 2)
        [3] = Vector3.new(-12550, 340, -7476),  -- Mansion (Sea 3)
    }

    local function isGachaNpcModel(obj)
        if not obj or not obj:IsA("Model") then return false end
        local low = string.lower(obj.Name)
        -- TUYỆT ĐỐI loại trừ "Barista Cousin" (NPC đổi màu Haki tại Castle on the Sea) & Dealer thường!
        if low:find("barista", 1, true) or low:find("aura", 1, true) or low:find("color", 1, true) or low:find("haki", 1, true) then
            return false
        end
        return low:find("zioles", 1, true) ~= nil
            or low:find("gacha", 1, true) ~= nil
            or low == "blox fruit cousin"
            or low == "cousin"
    end

    local function findLiveGachaNpcCFrame()
        -- Ưu tiên tìm thẳng "Shady Zioles" / "Blox Fruit Gacha" / "Zioles" (Update 30)
        local directShady = workspace:FindFirstChild("Shady Zioles")
        if directShady then
            local root = directShady:FindFirstChild("HumanoidRootPart") or directShady.PrimaryPart or directShady:FindFirstChildWhichIsA("BasePart", true)
            if root then return root.CFrame + Vector3.new(0, 5, 4) end
        end

        local containers = {
            workspace:FindFirstChild("NPCs"),
            ReplicatedStorage:FindFirstChild("NPCs"),
            workspace,
        }
        for _, container in ipairs(containers) do
            if container then
                for _, obj in ipairs(container:GetChildren()) do
                    if isGachaNpcModel(obj) then
                        local root = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                        if root then
                            return root.CFrame + Vector3.new(0, 5, 4)
                        end
                    end
                end
            end
        end
        return nil
    end

    local function findGachaFallbackCFrame()
        if WorldSea == 1 then
            local origin = workspace:FindFirstChild("_WorldOrigin")
            local locs = origin and origin:FindFirstChild("Locations")
            local midTown = locs and locs:FindFirstChild("Middle Town")
            if midTown and midTown:IsA("BasePart") then
                return CFrame.new(midTown.Position + Vector3.new(0, 45, 0))
            end
        end
        return CFrame.new(ZIOLES_POS_BY_SEA[WorldSea] or ZIOLES_POS_BY_SEA[1])
    end

    local nextGachaAllowedAt = 0
    local lastGachaStatus = "Sẵn sàng kiểm tra Gacha (mỗi 2 giờ 1 lần, yêu cầu Lv 50+)"

    local function formatDuration(sec)
        sec = math.max(0, math.floor(tonumber(sec) or 0))
        local h = math.floor(sec / 3600)
        local m = math.floor((sec % 3600) / 60)
        local s = sec % 60
        if h > 0 then return string.format("%d giờ %d phút", h, m) end
        if m > 0 then return string.format("%d phút %d giây", m, s) end
        return string.format("%d giây", s)
    end

    local function snapshotOwnedFruitTools()
        local counts = {}
        local function scan(container)
            if not container then return end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    local tip = string.lower(tostring(item.ToolTip or ""))
                    if item:FindFirstChild("EatRemote") ~= nil
                        or low:find("fruit", 1, true)
                        or low:find("trái", 1, true)
                        or tip:find("fruit", 1, true) then
                        counts[item.Name] = (counts[item.Name] or 0) + 1
                    end
                end
            end
        end
        scan(Player:FindFirstChild("Backpack"))
        scan(Player.Character)
        return counts
    end

    local function findNewFruitTool(beforeCounts)
        local afterCounts = snapshotOwnedFruitTools()
        for name, cnt in pairs(afterCounts) do
            if cnt > (beforeCounts[name] or 0) then
                return name
            end
        end
        return nil
    end

    FruitStorage.TeleportToGacha = function()
        -- Tạm tắt Auto Farm Level để không bị tranh quyền bay gây giật và kéo ngược
        if _G.AutoFarmLevel then
            _G.AutoFarmLevel = false
            local opt = Fluent and Fluent.Options and Fluent.Options.AutoFarmLevel
            if opt and opt.SetValue then pcall(function() opt:SetValue(false) end) end
        end
        notify("🎰 Zioles Gacha", "Đang dò vị trí NPC Zioles (Biển " .. WorldSea .. ")...", 3)
        task.spawn(function()
            local liveCF = findLiveGachaNpcCFrame()
            local targetCF = liveCF or findGachaFallbackCFrame()
            local arrived = manualTeleportTo(targetCF)
            -- Nếu bay bằng tọa độ dự phòng (Middle Town / Cafe / Mansion), khi tới đảo sẽ dò lại NPC Zioles thật vừa stream vào để đáp sát cạnh
            if arrived and not liveCF then
                task.wait(0.5)
                local streamedCF = findLiveGachaNpcCFrame()
                if streamedCF then
                    arrived = manualTeleportTo(streamedCF)
                end
            end
            notify(arrived and "✅ Đã tới Zioles" or "⚠️ Di chuyển bị gián đoạn", "Bạn có thể bấm Random Trái ngay bây giờ.", 4)
        end)
    end

    FruitStorage.GetGachaStatus = function()
        local remain = nextGachaAllowedAt - os.clock()
        if remain > 0 then
            return lastGachaStatus .. " (còn " .. formatDuration(remain) .. ")"
        end
        return lastGachaStatus
    end

    FruitStorage.GetNextGachaWait = function()
        return math.max(0, nextGachaAllowedAt - os.clock())
    end

    local function formatBeliAmount(num)
        local n = math.floor(tonumber(num) or 0)
        local s = tostring(n)
        local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
        return out:gsub("^,", "")
    end

    local function parseGachaCooldownSeconds(raw)
        if type(raw) ~= "string" or raw == "" then return nil end
        local low = string.lower(raw)
        local looksCooldown = low:find("wait", 1, true) or low:find("come back", 1, true)
            or low:find("cooldown", 1, true) or low:find("recent", 1, true)
            or low:find("hồi", 1, true) or low:find("chờ", 1, true)
            or low:find("hour", 1, true) or low:find("minute", 1, true)
            or low:find("giờ", 1, true) or low:find("phút", 1, true)
        if not looksCooldown then return nil end

        local h1, m1, s1 = low:match("(%d+):(%d+):(%d+)")
        if h1 and m1 and s1 then
            local total = (tonumber(h1) or 0) * 3600 + (tonumber(m1) or 0) * 60 + (tonumber(s1) or 0)
            if total > 0 then return total end
        end
        local hrs = tonumber(low:match("(%d+)%s*h") or low:match("(%d+)%s*giờ")) or 0
        local mins = tonumber(low:match("(%d+)%s*m") or low:match("(%d+)%s*phút")) or 0
        local secs = tonumber(low:match("(%d+)%s*s") or low:match("(%d+)%s*giây")) or 0
        local total = hrs * 3600 + mins * 60 + secs
        if total > 0 then return total end
        return 600
    end

    local function isMeaningfulGachaResponse(res)
        return res ~= nil and res ~= false and res ~= 0 and res ~= "0" and res ~= ""
    end

    local function tryInvokeGachaRemotes()
        local okBuy, resBuy = safeCommF("Cousin", "Buy")
        if okBuy and isMeaningfulGachaResponse(resBuy) then
            return true, resBuy, "CommF_/Cousin"
        end
        -- Quét thêm RemoteFunction Gacha mới trong ReplicatedStorage.Modules.Net (Update 27–30)
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if net then
            for _, obj in ipairs(net:GetChildren()) do
                if obj:IsA("RemoteFunction") then
                    local low = string.lower(obj.Name)
                    if low:find("gacha", 1, true) or low:find("cousin", 1, true)
                        or low:find("zioles", 1, true) or low:find("rollfruit", 1, true)
                        or (low:find("fruit", 1, true) and (low:find("roll", 1, true) or low:find("spin", 1, true) or low:find("random", 1, true))) then
                        for _, arg in ipairs({"Buy", "Roll", "Spin", "Random"}) do
                            local okN, resN = pcall(function() return obj:InvokeServer(arg) end)
                            if okN and isMeaningfulGachaResponse(resN) then
                                return true, resN, obj.Name .. "(" .. arg .. ")"
                            end
                        end
                        local okN2, resN2 = pcall(function() return obj:InvokeServer() end)
                        if okN2 and isMeaningfulGachaResponse(resN2) then
                            return true, resN2, obj.Name .. "()"
                        end
                    end
                end
            end
        end
        return okBuy, resBuy, "CommF_/Cousin"
    end

    local function fireGuiButtonClicks(btn)
        if not btn or not btn:IsA("GuiButton") or not btn.Visible then return false end
        local fired = false
        local gc = getconnections or (getgenv and getgenv().getconnections)
        if type(gc) == "function" then
            for _, sigName in ipairs({"Activated", "MouseButton1Click"}) do
                local sig = btn[sigName]
                if sig then
                    for _, conn in ipairs(gc(sig)) do
                        if conn and type(conn.Fire) == "function" then
                            pcall(function() conn:Fire() end)
                            fired = true
                        end
                    end
                end
            end
        end
        if type(firesignal) == "function" then
            pcall(function() firesignal(btn.MouseButton1Click) end)
            pcall(function() firesignal(btn.Activated) end)
            fired = true
        end
        return fired
    end

    local function clickZiolesDialogueConfirm()
        pcall(function()
            local pg = Player:FindFirstChild("PlayerGui")
            local mainGui = pg and pg:FindFirstChild("Main")
            local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
            if dlg and dlg.Visible then
                local opt1 = dlg:FindFirstChild("Option1") or dlg:FindFirstChild("Option1", true)
                if opt1 and opt1:IsA("GuiButton") and opt1.Visible then
                    fireGuiButtonClicks(opt1)
                    return
                end
            end
            -- Dự phòng giao diện Gacha mới (nếu mở bảng Gacha riêng thay vì hộp thoại Dialogue cổ điển)
            if pg then
                for _, gui in ipairs(pg:GetChildren()) do
                    local gLow = string.lower(gui.Name)
                    if gLow:find("gacha", 1, true) or gLow:find("zioles", 1, true) then
                        for _, desc in ipairs(gui:GetDescendants()) do
                            if desc:IsA("TextButton") and desc.Visible then
                                local tLow = string.lower(desc.Text or "")
                                if tLow:find("buy", 1, true) or tLow:find("roll", 1, true) or tLow:find("spin", 1, true)
                                    or tLow:find("random", 1, true) or tLow:find("mua", 1, true) or tLow:find("quay", 1, true) then
                                    fireGuiButtonClicks(desc)
                                    return
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    local function triggerNearbyZiolesPrompt()
        local npcs = workspace:FindFirstChild("NPCs")
        local containers = npcs and {npcs, workspace} or {workspace}
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end

        local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
            or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
            or (type(_G.fireproximityprompt) == "function" and _G.fireproximityprompt)
        local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
            or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
            or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)

        for _, container in ipairs(containers) do
            for _, obj in ipairs(container:GetChildren()) do
                if isGachaNpcModel(obj) then
                    local root = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                    if root and (root.Position - hrp.Position).Magnitude <= 35 then
                        -- Áp sát trong bán kính ProximityPrompt (<= 8 studs) để server không từ chối tương tác!
                        if (root.Position - hrp.Position).Magnitude > 10 then
                            pcall(function()
                                hrp.CFrame = root.CFrame * CFrame.new(0, 1.5, 4)
                                hrp.AssemblyLinearVelocity = Vector3.zero
                            end)
                            task.wait(0.15)
                        end
                        local triggered = false
                        local pp = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if pp and type(promptFn) == "function" then
                            pcall(function() promptFn(pp) end)
                            triggered = true
                        end
                        if not triggered then
                            local cd = obj:FindFirstChildWhichIsA("ClickDetector", true)
                            if cd and type(clickFn) == "function" then
                                pcall(function() clickFn(cd) end)
                                triggered = true
                            end
                        end
                        if triggered then
                            task.wait(0.4)
                            clickZiolesDialogueConfirm()
                            task.wait(0.45)
                            clickZiolesDialogueConfirm()
                            task.wait(0.45)
                            clickZiolesDialogueConfirm()
                            return true
                        end
                    end
                end
            end
        end
        return false
    end

    FruitStorage.RollGacha = function(isManual)
        local now = os.clock()
        if not isManual and now < nextGachaAllowedAt then
            return false, FruitStorage.GetGachaStatus()
        end

        -- 1. Kiểm tra cấp độ tối thiểu (Blox Fruits yêu cầu cấp 50+)
        local level = getPlayerLevel()
        if level < 50 then
            lastGachaStatus = "Chưa đủ cấp 50 để random Trái (hiện tại: Lv " .. level .. ")"
            if not isManual then nextGachaAllowedAt = now + 300 end
            if isManual then notify("🎰 Chưa đủ cấp", lastGachaStatus, 5) end
            return false, lastGachaStatus
        end

        -- 2. Kiểm tra Beli ước tính (25.000 + (Lv - 50) * 150)
        local beli = getPlayerBeli()
        local estCost = 25000 + math.max(0, level - 50) * 150
        if beli < estCost then
            lastGachaStatus = string.format("Chưa đủ Beli (hiện có %s, cần khoảng %s Beli)", formatBeliAmount(beli), formatBeliAmount(estCost))
            if not isManual then nextGachaAllowedAt = now + 180 end
            if isManual then notify("🎰 Thiếu Beli", lastGachaStatus, 5) end
            return false, lastGachaStatus
        end

        -- 2B. Kiểm tra nhanh hồi chiêu 2 giờ từ server trước khi tốn công bay sang Zioles
        local _, preCheck = safeCommF("Cousin", "Check")
        local preCooldown = parseGachaCooldownSeconds(preCheck)
        if preCooldown then
            nextGachaAllowedAt = os.clock() + preCooldown + 5
            lastGachaStatus = "Đang hồi chiêu Gacha (" .. tostring(preCheck) .. ")"
            if isManual then
                notify("⏳ Đang hồi chiêu Gacha", "Còn khoảng " .. formatDuration(preCooldown) .. "\n(" .. tostring(preCheck) .. ")", 7)
            end
            return false, lastGachaStatus
        end

        -- Tạm khóa Auto Cất Trái 6 giây để kịp đọc tên trái vừa quay ra
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 6

        -- 3. Thử quay từ xa trước (CommF_ Cousin/Buy + Modules.Net Gacha)
        local beforeFruits = snapshotOwnedFruitTools()
        local beforeBeli = beli
        local _, resBuy, usedRemote = tryInvokeGachaRemotes()
        task.wait(0.75)

        local newFruit = findNewFruitTool(beforeFruits)
        local afterBeli = getPlayerBeli()
        local beliSpent = afterBeli < beforeBeli

        -- Nếu server trả về thông báo hồi chiêu ngay sau lệnh Buy -> dừng luôn, KHÔNG bay tới Zioles vô ích!
        local buyCooldown = (not newFruit and not beliSpent) and parseGachaCooldownSeconds(resBuy) or nil
        if buyCooldown then
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
            nextGachaAllowedAt = os.clock() + buyCooldown + 5
            lastGachaStatus = "Đang hồi chiêu Gacha (" .. tostring(resBuy) .. ")"
            if isManual then
                notify("⏳ Đang hồi chiêu Gacha", "Còn khoảng " .. formatDuration(buyCooldown) .. "\n(" .. tostring(resBuy) .. ")", 7)
            end
            return false, lastGachaStatus
        end

        -- 4. Blox Fruits Update 27–30 chặn random từ xa -> tự bay sát lại NPC Zioles (≤ 12 studs, áp dụng cho CẢ Thủ công lẫn Tự động 2h!) rồi thử quay + mở thoại tự động!
        if not (newFruit or beliSpent) then
            local targetCF = findLiveGachaNpcCFrame() or findGachaFallbackCFrame()
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if targetCF and (not hrp or (hrp.Position - targetCF.Position).Magnitude > 14) then
                if isManual then
                    notify("🎰 Đang bay tới Zioles", "Bản game Update 30 yêu cầu đứng sát Zioles → đang tự bay tới để quay...", 4)
                end
                local arrived = manualTeleportTo(targetCF)
                if arrived then
                    task.wait(0.5)
                    local liveCF = findLiveGachaNpcCFrame()
                    if liveCF and (liveCF.Position - targetCF.Position).Magnitude > 10 then
                        manualTeleportTo(liveCF)
                        task.wait(0.35)
                    end
                    RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 6
                    beforeFruits = snapshotOwnedFruitTools()
                    beforeBeli = getPlayerBeli()
                    _, resBuy, usedRemote = tryInvokeGachaRemotes()
                    task.wait(0.75)
                    newFruit = findNewFruitTool(beforeFruits)
                    afterBeli = getPlayerBeli()
                    beliSpent = afterBeli < beforeBeli
                    if not (newFruit or beliSpent) then
                        if triggerNearbyZiolesPrompt() then
                            task.wait(0.9)
                            newFruit = findNewFruitTool(beforeFruits)
                            afterBeli = getPlayerBeli()
                            beliSpent = afterBeli < beforeBeli
                        end
                    end
                end
            else
                if triggerNearbyZiolesPrompt() then
                    task.wait(0.9)
                    newFruit = findNewFruitTool(beforeFruits)
                    afterBeli = getPlayerBeli()
                    beliSpent = afterBeli < beforeBeli
                end
            end
        end

        if newFruit or beliSpent then
            nextGachaAllowedAt = os.clock() + GACHA_COOLDOWN_SECONDS
            local fruitLabel = newFruit or "Trái mới trong Balo"
            lastGachaStatus = "Đã random: " .. fruitLabel .. " (hồi chiêu 2 giờ)"
            notify("🎉 Random Trái Thành Công!", "Nhận được: " .. fruitLabel .. "\nLần random kế tiếp sau 2 giờ.", 8)
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
            if _G.AutoStoreFruit and FruitStorage.StoreNow then
                task.delay(0.8, function() FruitStorage.StoreNow(false) end)
            end
            return true, lastGachaStatus
        end

        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
        -- 5. Đọc phản hồi thực từ server & phân tích thời gian hồi chiêu thật (nếu có)
        local _, resChk = safeCommF("Cousin", "Check")
        local msg = nil
        if type(resBuy) == "string" and resBuy ~= "" then
            msg = resBuy
        elseif type(resChk) == "string" and resChk ~= "" then
            msg = resChk
        else
            msg = string.format(
                "Server Update 30 chặn quay remote (%s: Buy=%s, Check=%s). Đã tự đưa tới cạnh Zioles — hãy chạm mở thoại Zioles nếu cần (hoặc đang hồi chiêu 2h).",
                tostring(usedRemote), tostring(resBuy), tostring(resChk)
            )
        end
        lastGachaStatus = msg
        local postCooldown = parseGachaCooldownSeconds(msg)
        if postCooldown then
            nextGachaAllowedAt = os.clock() + postCooldown + 5
        elseif not isManual then
            nextGachaAllowedAt = os.clock() + 300
        end
        if isManual then
            notify("🎰 Kết quả Gacha", msg, 8)
        end
        return false, msg
    end

    -- ====== CỬA HÀNG TRÁI ÁC QUỶ TRỰC TIẾP TRONG MENU (XEM STOCK THƯỜNG + MIRAGE + MUA BELI + MỞ SHOP GAME) ======
    local DEALER_POS_BY_SEA = {
        [1] = Vector3.new(-655, 24, 1550),     -- Middle Town (Sea 1)
        [2] = Vector3.new(-438, 75, 286),      -- Café (Sea 2)
        [3] = Vector3.new(-290, 46, 5370),     -- Port Town (Sea 3)
    }

    local function parseFruitCatalogTable(catalog, targetList, seenNames, tagPrefix)
        if type(catalog) ~= "table" then return 0, nil end
        local totalEntries = 0
        local sampleKeys = nil
        for key, entry in pairs(catalog) do
            if type(entry) == "table" then
                totalEntries = totalEntries + 1
                if not sampleKeys then
                    local ks = {}
                    for ek, ev in pairs(entry) do
                        table.insert(ks, tostring(ek) .. "=" .. tostring(ev))
                        if #ks >= 5 then break end
                    end
                    sampleKeys = tostring(key) .. "{" .. table.concat(ks, ",") .. "}"
                end
                local isOnSale = (entry.OnSale == true)
                    or (entry.OnSale == 1)
                    or (entry.onSale == true)
                    or (entry.InStock == true)
                    or ((tonumber(entry.Stock) or 0) > 0)
                if isOnSale then
                    local rawKey = tostring(entry.Name or entry.name or entry.FruitName or (type(key) == "string" and key or ""))
                    local price = tonumber(entry.Price or entry.BeliPrice or entry.price or entry.Cost) or 0
                    if rawKey ~= "" and not seenNames[rawKey .. (tagPrefix or "")] then
                        seenNames[rawKey .. (tagPrefix or "")] = true
                        local displayName = rawKey:gsub("%-.*$", "")
                        if displayName == "" then displayName = rawKey end
                        table.insert(targetList, {
                            Key = rawKey,
                            Name = displayName,
                            Price = price,
                            Tag = tagPrefix or "",
                            IsMirage = (tagPrefix ~= nil and tagPrefix ~= ""),
                        })
                    end
                end
            end
        end
        return totalEntries, sampleKeys
    end

    FruitStorage.FetchStock = function()
        local onSale = {}
        local seenNames = {}
        local totalCatalog = 0
        local sampleDebug = nil

        -- 1. Thử lấy Stock thường: CommF_("GetFruits") và fallback CommF_("GetFruits", false)
        local ok1, cat1 = safeCommF("GetFruits")
        local n1, dbg1 = parseFruitCatalogTable(cat1, onSale, seenNames, "")
        totalCatalog = totalCatalog + n1
        sampleDebug = sampleDebug or dbg1

        if #onSale == 0 then
            local ok2, cat2 = safeCommF("GetFruits", false)
            local n2, dbg2 = parseFruitCatalogTable(cat2, onSale, seenNames, "")
            totalCatalog = totalCatalog + n2
            sampleDebug = sampleDebug or dbg2
        end

        -- 2. Quét thêm RemoteFunction GetFruits / FruitStock trong ReplicatedStorage.Modules.Net (Update 27–30) nếu CommF_ trả rỗng
        if #onSale == 0 then
            local modules = ReplicatedStorage:FindFirstChild("Modules")
            local net = modules and modules:FindFirstChild("Net")
            if net then
                for _, obj in ipairs(net:GetChildren()) do
                    if obj:IsA("RemoteFunction") then
                        local low = string.lower(obj.Name)
                        if low:find("fruit", 1, true) and (low:find("stock", 1, true) or low:find("shop", 1, true) or low:find("get", 1, true) or low:find("dealer", 1, true)) then
                            local okN, catN = pcall(function() return obj:InvokeServer() end)
                            if okN and type(catN) == "table" then
                                local nn, dbgn = parseFruitCatalogTable(catN, onSale, seenNames, "")
                                totalCatalog = totalCatalog + nn
                                sampleDebug = sampleDebug or dbgn
                                if #onSale > 0 then break end
                            end
                        end
                    end
                end
            end
        end

        -- 3. Thử lấy thêm Mirage Stock (Advanced Blox Fruit Dealer) nếu đang có Mirage trong server
        local okM, catM = safeCommF("GetFruits", true)
        if okM and type(catM) == "table" then
            local mirageList = {}
            parseFruitCatalogTable(catM, mirageList, {}, "[Mirage] ")
            for _, mItem in ipairs(mirageList) do
                if not seenNames[mItem.Key] then
                    seenNames[mItem.Key .. "[Mirage] "] = true
                    table.insert(onSale, mItem)
                end
            end
        end

        -- 4. Dự phòng cuối: đọc trực tiếp các khung trái đang mở bán trong PlayerGui.Main.FruitShopAndDealer nếu game đã nạp sẵn UI
        if #onSale == 0 then
            pcall(function()
                local pg = Player:FindFirstChildOfClass("PlayerGui")
                local mainGui = pg and pg:FindFirstChild("Main")
                local fsd = mainGui and mainGui:FindFirstChild("FruitShopAndDealer")
                local scroll = fsd and fsd:FindFirstChild("ScrollingFrame", true)
                if scroll then
                    for _, itemFrame in ipairs(scroll:GetChildren()) do
                        if itemFrame:IsA("GuiObject") and itemFrame.Name ~= "UIListLayout" and itemFrame.Name ~= "UIGridLayout" then
                            local inStock = false
                            local priceNum = 0
                            for _, desc in ipairs(itemFrame:GetDescendants()) do
                                if desc:IsA("TextLabel") or desc:IsA("TextButton") then
                                    local txt = tostring(desc.Text or "")
                                    local low = string.lower(txt)
                                    if low:find("in stock", 1, true) or low:find("còn hàng", 1, true) or low:find("đang bán", 1, true) then
                                        inStock = true
                                    end
                                    local digits = txt:gsub("[^%d]", "")
                                    if txt:find("%$") and #digits >= 4 then
                                        priceNum = tonumber(digits) or priceNum
                                    end
                                end
                            end
                            if inStock and not seenNames[itemFrame.Name] then
                                seenNames[itemFrame.Name] = true
                                table.insert(onSale, {Key = itemFrame.Name, Name = itemFrame.Name, Price = priceNum, Tag = ""})
                            end
                        end
                    end
                end
            end)
        end

        table.sort(onSale, function(a, b)
            if a.Tag ~= b.Tag then return a.Tag < b.Tag end
            if a.Price ~= b.Price then return a.Price < b.Price end
            return a.Name < b.Name
        end)

        local labels, labelToName, labelToEntry, lines = {}, {}, {}, {}
        for _, item in ipairs(onSale) do
            local priceText = item.Price > 0 and (formatBeliAmount(item.Price) .. " Beli") or "Đang bán"
            local label = string.format("%s%s — %s", item.Tag, item.Name, priceText)
            table.insert(labels, label)
            labelToName[label] = item.Key
            labelToEntry[label] = item
            table.insert(lines, "• " .. label)
        end

        local summary
        if #lines > 0 then
            summary = "Đang bán " .. #lines .. " trái bằng Beli (trái [Mirage] chỉ mua được khi server có Đảo Mirage):\n" .. table.concat(lines, "\n")
        elseif totalCatalog > 0 then
            summary = "Server trả về " .. totalCatalog .. " trái nhưng không thấy cờ OnSale (mẫu: " .. tostring(sampleDebug) .. ")."
        else
            summary = "Server chưa trả về danh sách Stock (CommF_ GetFruits=" .. tostring(cat1) .. "). Hãy bấm 'Bay tới NPC Blox Fruit Dealer' để mở trực tiếp!"
        end
        if #labels == 0 then
            labels = {"(Chưa có trái đang bán — bấm Làm mới)"}
        end
        return {
            Count = #onSale,
            Summary = summary,
            Labels = labels,
            LabelToName = labelToName,
            LabelToEntry = labelToEntry,
            Items = onSale,
        }
    end

    FruitStorage.BuyStockFruit = function(fruitOrEntry)
        local fruitKey, displayName, isMirage = nil, nil, false
        if type(fruitOrEntry) == "table" then
            fruitKey = fruitOrEntry.Key
            displayName = fruitOrEntry.Name or fruitOrEntry.Key
            isMirage = fruitOrEntry.IsMirage == true
        elseif type(fruitOrEntry) == "string" then
            fruitKey = fruitOrEntry
            displayName = fruitOrEntry
        end

        if type(fruitKey) ~= "string" or fruitKey == "" or fruitKey:find("Chưa có trái", 1, true) then
            notify("🛒 Cửa hàng trái", "Hãy bấm 'Xem / Làm mới Stock' rồi chọn đúng 1 trái đang bán trước.", 4)
            return false
        end

        if isMirage then
            local map = workspace:FindFirstChild("Map")
            local origin = workspace:FindFirstChild("_WorldOrigin")
            local locs = origin and origin:FindFirstChild("Locations")
            local hasMirage = (map and (map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island")))
                or (locs and (locs:FindFirstChild("Mirage Island") or locs:FindFirstChild("MysticIsland")))
            if not hasMirage then
                notify("⚠️ Chưa có Đảo Mirage", "Trái [Mirage] " .. tostring(displayName) .. " chỉ mua được khi server đang có Đảo Mirage (Advanced Fruit Dealer)!", 7)
                return false
            end
        end

        local beforeBeli = getPlayerBeli()
        local ok, res = safeCommF("PurchaseRawFruit", fruitKey, isMirage)
        task.wait(0.6)
        local afterBeli = getPlayerBeli()
        if afterBeli < beforeBeli then
            notify("✅ Mua Trái Thành Công!", "Đã mua & trang bị " .. tostring(displayName) .. " (" .. fruitKey .. ") (-" .. formatBeliAmount(beforeBeli - afterBeli) .. " Beli).", 7)
            return true
        end

        local msg = (type(res) == "string" and res ~= "" and res)
            or ("Không mua được " .. tostring(displayName) .. " (" .. tostring(res) .. ") — có thể hết stock, không đủ Beli, đang ăn đúng trái đó hoặc server yêu cầu đứng cạnh Dealer.")
        notify("🛒 Kết quả mua " .. tostring(displayName), tostring(msg), 7)
        return false
    end

    FruitStorage.OpenNativeShop = function()
        local opened = false
        local stock = FruitStorage.FetchStock()
        -- 1. Thử mở bằng Controller UI chính chủ của Blox Fruits (để game tự nạp danh sách Stock thật!)
        pcall(function()
            local controllers = ReplicatedStorage:FindFirstChild("Controllers")
            local uiCtrl = controllers and controllers:FindFirstChild("UI")
            local shopMod = (uiCtrl and (uiCtrl:FindFirstChild("FruitShop") or uiCtrl:FindFirstChild("FruitShopAndDealer")))
                or (controllers and controllers:FindFirstChild("FruitShop", true))
            if shopMod and shopMod:IsA("ModuleScript") then
                local okReq, ctrl = pcall(require, shopMod)
                if okReq and type(ctrl) == "table" then
                    for _, fnName in ipairs({"Open", "OpenShop", "Show", "Toggle"}) do
                        if type(ctrl[fnName]) == "function" then
                            local okOpen = pcall(function() ctrl[fnName](ctrl, false) end)
                            if okOpen then
                                opened = true
                                break
                            end
                        end
                    end
                end
            end
        end)
        -- 2. Dự phòng mở trực tiếp GuiObject FruitShopAndDealer trong PlayerGui
        if not opened then
            pcall(function()
                local pGui = Player:FindFirstChildOfClass("PlayerGui")
                local mainGui = pGui and pGui:FindFirstChild("Main")
                if mainGui then
                    local fsd = mainGui:FindFirstChild("FruitShopAndDealer")
                    if fsd then
                        if fsd:IsA("GuiObject") then
                            fsd.Visible = true
                            opened = true
                        end
                        local innerShop = fsd:FindFirstChild("Shop")
                        if innerShop and innerShop:IsA("GuiObject") then
                            innerShop.Visible = true
                            opened = true
                        end
                    end
                end
            end)
        end
        return opened, stock
    end

    FruitStorage.TeleportToDealer = function()
        if _G.AutoFarmLevel then
            _G.AutoFarmLevel = false
            local opt = Fluent and Fluent.Options and Fluent.Options.AutoFarmLevel
            if opt and opt.SetValue then pcall(function() opt:SetValue(false) end) end
        end
        notify("🛒 Blox Fruit Dealer", "Đang bay tới NPC bán Trái Ác Quỷ (Biển " .. WorldSea .. ")...", 3)
        task.spawn(function()
            local fallback = DEALER_POS_BY_SEA[WorldSea] or DEALER_POS_BY_SEA[1]
            local livePos = WorldResolver.FindExactNamedNpcPos("Blox Fruit Dealer", fallback)
            local arrived = manualTeleportTo(CFrame.new((livePos or fallback) + Vector3.new(0, 4, 4)))
            if arrived then
                task.wait(0.45)
                local streamed = WorldResolver.FindExactNamedNpcPos("Blox Fruit Dealer", fallback)
                if streamed and (streamed - (livePos or fallback)).Magnitude > 18 then
                    manualTeleportTo(CFrame.new(streamed + Vector3.new(0, 4, 4)))
                end
            end
            notify(arrived and "✅ Đã tới Blox Fruit Dealer" or "⚠️ Di chuyển bị gián đoạn", "Bạn có thể nói chuyện trực tiếp hoặc mua ngay trong menu.", 4)
        end)
    end
end)()

-- ====== Tự nhập mã x2 EXP / đặt lại chỉ số ======
local RewardCodes = {}
do
-- Danh sách đối chiếu ngày 31/07/2026; game tự bỏ qua mã đã dùng hoặc hết hạn.
local ActiveExpCodes = {
    "EASTEREXP", "LIGHTNINGABUSE", "KITTGAMING", "SUB2FER999",
    "ENYU_IS_PRO", "MAGICBUS", "JCWK", "STARCODEHEO", "BLUXXY",
    "SUB2GAMERROBOT_EXP1", "SUB2NOOBMASTER123", "SUB2DAIGROCK",
    "AXIORE", "TANTAIGAMING", "STRAWHATMAINE", "SUB2OFFICIALNOOBIE",
    "THEGREATACE", "SUB2CAPTAINMAUI",
}
local ActiveResetCodes = {
    "KITT_RESET", "SUB2GAMERROBOT_RESET1", "SUB2UNCLEKIZARU",
}

local redeemAttemptedByCode = {}
local codeCategoryAttempted = {exp = false, reset = false}
local redeemBatchBusy = false
local lastCodeStatus = "Chưa nhập mã"

local function redeemRewardCode(code)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local redeem = remotes and remotes:FindFirstChild("Redeem")
    if not redeem then return false, "Không tìm thấy hệ thống nhập mã." end

    if redeem:IsA("RemoteFunction") then
        local ok, result = pcall(function() return redeem:InvokeServer(code) end)
        return ok, result
    end
    if redeem:IsA("RemoteEvent") then
        local ok, result = pcall(function()
            redeem:FireServer(code)
            return "Đã gửi"
        end)
        return ok, result
    end
    return false, "Remote nhập mã không hợp lệ."
end

local function redeemCodeBatch(codes, label, force)
    if redeemBatchBusy then return false, "Hệ thống đang nhập nhóm mã khác." end
    redeemBatchBusy = true

    local submitted, accepted, rejected, failed = 0, 0, 0, 0
    for _, code in ipairs(codes) do
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
        if force or not redeemAttemptedByCode[code] then
            redeemAttemptedByCode[code] = true
            submitted = submitted + 1
            local ok, result = redeemRewardCode(code)
            if ok then
                local resultText = string.lower(tostring(result or ""))
                if string.find(resultText, "already", 1, true)
                    or string.find(resultText, "invalid", 1, true)
                    or string.find(resultText, "expired", 1, true) then
                    rejected = rejected + 1
                else
                    accepted = accepted + 1
                end
            else
                failed = failed + 1
            end
            task.wait(0.18)
        end
    end

    redeemBatchBusy = false
    lastCodeStatus = string.format(
        "%s: gửi %d • nhận %d • đã dùng/hết hạn %d • lỗi %d",
        label, submitted, accepted, rejected, failed
    )
    notify("Nhập mã " .. label, lastCodeStatus, 6)
    return true, lastCodeStatus
end

task.spawn(function()
    local teamWaitStarted = os.clock()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken
        and Player.Team == nil and os.clock() - teamWaitStarted < 20 do
        task.wait(0.5)
    end
    task.wait(1)

    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if _G.AutoRedeemExpCodes and not codeCategoryAttempted.exp then
            codeCategoryAttempted.exp = true
            redeemCodeBatch(ActiveExpCodes, "x2 EXP", false)
        elseif _G.AutoRedeemResetCodes and not codeCategoryAttempted.reset then
            codeCategoryAttempted.reset = true
            redeemCodeBatch(ActiveResetCodes, "đặt lại chỉ số", false)
        end
        task.wait(1)
    end
end)

RewardCodes.SetPending = function(category)
    if category == "exp" or category == "reset" then
        codeCategoryAttempted[category] = false
    end
end
RewardCodes.RedeemExp = function(force)
    return redeemCodeBatch(ActiveExpCodes, "x2 EXP", force == true)
end
RewardCodes.RedeemReset = function(force)
    return redeemCodeBatch(ActiveResetCodes, "đặt lại chỉ số", force == true)
end
end

-- ====== Tự chọn phe khi vào game / đổi máy chủ ======
local normalizedPreferredTeam, teamIsSelected, choosePreferredTeam
;(function()
local lastTeamAttempt = 0

function normalizedPreferredTeam()
    return _G.PreferredTeam == "Marines" and "Marines" or "Pirates"
end

function teamIsSelected()
    return Player.Team ~= nil and Player.Neutral == false
end

function choosePreferredTeam(force)
    if not force and not _G.AutoChooseTeam then
        return false, "Tự chọn phe đang tắt."
    end
    if teamIsSelected() and not force then
        return true, "Nhân vật đã có phe."
    end

    local now = os.clock()
    if not force and now - lastTeamAttempt < 1 then
        return false, "Đang chờ lần thử kế tiếp."
    end
    lastTeamAttempt = now

    local picker = RuntimeEnv.HAOTOOL_STARTUP_TEAM_PICKER
    if type(picker) == "function" then
        local ok, selected, message = pcall(picker, normalizedPreferredTeam(), false)
        if ok then return selected == true, tostring(message or "") end
    end

    return false, "Đang chờ màn hình chọn phe Blox Fruits tải xong..."
end

RuntimeEnv.HAOTOOL_TEAM_CONTROLLER_READY = true
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if _G.AutoChooseTeam and not teamIsSelected() then
            choosePreferredTeam(false)
            task.wait(0.7)
        else
            task.wait(2)
        end
    end
end)
end)()
-- ====== Raid helpers: Fruit Raid (RaidSummon2 + trái rẻ) & Law Raid / Order (RaidSummon) ======
local isInRaid, startSelectedRaid, getNextRaidIslandCFrame, stepLawRaid
;(function()
local lastRaidStartAttempt = 0
local lastRaidCapabilityWarning = 0

-- Bảng giá trái rẻ tiền sắp xếp tăng dần (tuyệt đối < 1.000.000 Beli — KHÔNG BAO GIỜ đụng trái hiếm / Mythical / ≥ 1M!)
local CHEAP_RAID_FRUITS = {
    {Key = "rocket",  Names = {"rocket", "kilo"},          Price = 5000,   Label = "Rocket (5k)"},
    {Key = "spin",    Names = {"spin"},                    Price = 7500,   Label = "Spin (7.5k)"},
    {Key = "blade",   Names = {"blade", "chop"},           Price = 30000,  Label = "Blade/Chop (30k)"},
    {Key = "spring",  Names = {"spring"},                  Price = 60000,  Label = "Spring (60k)"},
    {Key = "bomb",    Names = {"bomb"},                    Price = 80000,  Label = "Bomb (80k)"},
    {Key = "smoke",   Names = {"smoke"},                   Price = 100000, Label = "Smoke (100k)"},
    {Key = "spike",   Names = {"spike"},                   Price = 180000, Label = "Spike (180k)"},
    {Key = "flame",   Names = {"flame"},                   Price = 250000, Label = "Flame (250k)"},
    {Key = "eagle",   Names = {"eagle", "falcon"},         Price = 300000, Label = "Eagle/Falcon (300k)"},
    {Key = "ice",     Names = {"ice"},                     Price = 350000, Label = "Ice (350k)"},
    {Key = "sand",    Names = {"sand"},                    Price = 420000, Label = "Sand (420k)"},
    {Key = "dark",    Names = {"dark"},                    Price = 500000, Label = "Dark (500k)"},
    {Key = "diamond", Names = {"diamond"},                 Price = 600000, Label = "Diamond (600k)"},
    {Key = "light",   Names = {"light"},                   Price = 650000, Label = "Light (650k)"},
    {Key = "rubber",  Names = {"rubber"},                  Price = 750000, Label = "Rubber (750k)"},
    {Key = "ghost",   Names = {"ghost", "revive"},         Price = 940000, Label = "Ghost (940k)"},
    {Key = "magma",   Names = {"magma"},                   Price = 960000, Label = "Magma (960k)"},
}

local RAID_LAB_CFRAMES = {
    [2] = CFrame.new(-6438.735, 250.645, -4501.506), -- Hot & Cold Raid Lab (Sea 2)
    [3] = CFrame.new(-5057.146, 314.541, -2934.799), -- Castle on the Sea Raid Lab (Sea 3)
}

local function matchCheapFruitTier(rawName, maxPrice)
    if type(rawName) ~= "string" or rawName == "" then return nil end
    local low = string.lower(rawName)
    for _, tier in ipairs(CHEAP_RAID_FRUITS) do
        if tier.Price <= maxPrice then
            for _, alias in ipairs(tier.Names) do
                if string.find(low, alias, 1, true) then
                    return tier
                end
            end
        end
    end
    return nil
end

local function isRaidPhysicalFruitTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if tool:FindFirstChild("EatRemote") then return true end
    local low = string.lower(tool.Name or "")
    return string.find(low, "fruit", 1, true) ~= nil or string.find(low, "trái", 1, true) ~= nil
end

local function findCheapestHeldFruit(maxPrice)
    local bestTool, bestTier = nil, nil
    local containers = {Player:FindFirstChildOfClass("Backpack"), Player.Character}
    for _, container in ipairs(containers) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if isRaidPhysicalFruitTool(item) then
                    local tier = matchCheapFruitTier(item.Name, maxPrice)
                    if tier and (not bestTier or tier.Price < bestTier.Price) then
                        bestTool = item
                        bestTier = tier
                    end
                end
            end
        end
    end
    return bestTool, bestTier
end

local function prepareCheapestFruitForRaid()
    -- Khóa cứng trần giá ≤ 960.000 Beli (tuyệt đối không dùng trái ≥ 1M Beli)
    local maxPrice = math.min(tonumber(_G.RaidMaxFruitPrice) or 600000, 960000)

    -- 1. Ưu tiên dùng trái rẻ nhất đang có sẵn trên người / balo
    local heldTool, heldTier = findCheapestHeldFruit(maxPrice)
    if heldTool and heldTier then
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
        return heldTool, heldTier, false
    end

    -- 2. Rút trái rẻ tiền nhất trong túi đồ (getInventory / getInventoryFruits) theo thứ tự giá tăng dần
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if not commF or not commF:IsA("RemoteFunction") then return nil, nil, false end

    local bestInvName, bestTier = nil, nil
    local function scanInventoryTable(tbl)
        if type(tbl) ~= "table" then return end
        for key, entry in pairs(tbl) do
            local eName = nil
            local isFruitEntry = true
            if type(entry) == "table" then
                eName = entry.Name or entry.name or entry.FruitName
                if entry.Type and entry.Type ~= "Blox Fruit" then
                    isFruitEntry = false
                end
                local cnt = tonumber(entry.Count)
                if cnt and cnt <= 0 then
                    isFruitEntry = false
                end
            elseif type(entry) == "string" then
                eName = entry
            elseif type(key) == "string" then
                eName = key
            end
            if isFruitEntry and eName then
                local tier = matchCheapFruitTier(eName, maxPrice)
                if tier and (not bestTier or tier.Price < bestTier.Price) then
                    bestInvName = eName
                    bestTier = tier
                end
            end
        end
    end

    local ok1, inv1 = pcall(function() return commF:InvokeServer("getInventory") end)
    if ok1 then scanInventoryTable(inv1) end
    if not bestInvName then
        local ok2, inv2 = pcall(function() return commF:InvokeServer("getInventoryFruits") end)
        if ok2 then scanInventoryTable(inv2) end
    end

    if bestInvName and bestTier then
        -- Tạm dừng Auto Store Fruit 18 giây để trái vừa rút không bị cất ngược lại kho trước khi đổi Chip Raid!
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
        pcall(function() commF:InvokeServer("LoadFruit", bestInvName) end)
        task.wait(0.6)
        local loadedTool, loadedTier = findCheapestHeldFruit(maxPrice)
        if not loadedTool then
            local shortName = bestInvName:gsub("%-.*$", "")
            if shortName ~= bestInvName and shortName ~= "" then
                pcall(function() commF:InvokeServer("LoadFruit", shortName) end)
                task.wait(0.55)
                loadedTool, loadedTier = findCheapestHeldFruit(maxPrice)
            end
        end
        if loadedTool then
            return loadedTool, loadedTier or bestTier, true
        end
    end

    return nil, nil, false
end

local function isGuiActuallyVisible(guiObj)
    if not guiObj then return false end
    local curr = guiObj
    while curr and curr ~= Player and curr.ClassName ~= "PlayerGui" do
        if curr:IsA("LayerCollector") then
            if not curr.Enabled then return false end
        elseif curr:IsA("GuiObject") then
            if not curr.Visible then return false end
        end
        curr = curr.Parent
    end
    return true
end

local function extractRaidTimerText(obj)
    if not obj then return "" end
    if (obj:IsA("TextLabel") or obj:IsA("TextBox") or obj:IsA("TextButton"))
        and type(obj.Text) == "string" and string.find(obj.Text, "%d+:%d+") then
        return obj.Text
    end
    for _, desc in ipairs(obj:GetDescendants()) do
        if (desc:IsA("TextLabel") or desc:IsA("TextBox")) and isGuiActuallyVisible(desc)
            and type(desc.Text) == "string" and string.find(desc.Text, "%d+:%d+") then
            return desc.Text
        end
    end
    return ""
end

local function getLocationPartPos(loc)
    if not loc then return nil end
    if loc:IsA("BasePart") then return loc.Position, loc.CFrame end
    if loc:IsA("Model") then
        local p = loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)
        if p then return p.Position, p.CFrame end
    end
    return nil, nil
end

local function isInAwakeningRoom()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local npcs = workspace:FindFirstChild("NPCs")
    local entity = npcs and npcs:FindFirstChild("Mysterious Entity")
    if entity then
        local ePos = getLocationPartPos(entity)
        if ePos and (hrp.Position - ePos).Magnitude <= 260 then
            return true
        end
    end
    return false
end

-- Thu thập ĐÚNG cụm Đảo Raid 1..5 gần nhân vật nhất từ CẢ _WorldOrigin.Locations lẫn Map.RaidMap.
-- Khắc phục hoàn toàn lỗi FindFirstChild("Island N") lấy nhầm marker của Raid cũ / người chơi khác cách > 5000 studs!
local function collectMyRaidIslands(playerPos, maxDist)
    local byIdx = {}
    local bestDistByIdx = {}
    local limit = maxDist or 5500

    local function scanContainer(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            local idxStr = tostring(child.Name):match("^Island%s*(%d+)$")
            local idx = idxStr and tonumber(idxStr)
            if idx and idx >= 1 and idx <= 5 then
                local pos, cf = getLocationPartPos(child)
                if pos and cf then
                    local d = playerPos and (playerPos - pos).Magnitude or 0
                    if d <= limit and (not bestDistByIdx[idx] or d < bestDistByIdx[idx]) then
                        bestDistByIdx[idx] = d
                        byIdx[idx] = {Index = idx, Pos = pos, CFrame = cf, Dist = d}
                    end
                end
            end
        end
    end

    local origin = workspace:FindFirstChild("_WorldOrigin")
    scanContainer(origin and origin:FindFirstChild("Locations"))
    local map = workspace:FindFirstChild("Map")
    scanContainer(map and map:FindFirstChild("RaidMap"))

    return byIdx
end

local lastVisitedRaidIslandIdx = 0
local lastRaidSweepIdx = 0

function isInRaid()
    -- Nếu vừa xong Đảo 5 và bị dịch chuyển sang Phòng Thức Tỉnh -> KHÔNG còn trong khu Đột kích!
    if isInAwakeningRoom() then return false end

    -- 1. Kiểm tra đồng hồ RaidTimer phải THỰC SỰ hiển thị trên màn hình & còn thời gian (> 00:00)
    local pGui = Player:FindFirstChild("PlayerGui")
    local mainGui = pGui and pGui:FindFirstChild("Main")
    local raidTimer = mainGui and mainGui:FindFirstChild("RaidTimer", true)
    if raidTimer and isGuiActuallyVisible(raidTimer) then
        local txt = extractRaidTimerText(raidTimer)
        local mins, secs = txt:match("(%d+):(%d+)")
        if mins and secs and ((tonumber(mins) or 0) * 60 + (tonumber(secs) or 0)) > 0 then
            return true
        end
    end

    -- 2. Kiểm tra vị trí vật lý gần các đảo Raid của CHÍNH MÌNH (Island 1..5 trong Locations hoặc Map.RaidMap):
    -- Loại trừ khu vực Phòng Lab / bản đồ chính (≤ 1200 studs quanh Raid Lab).
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local labCF = RAID_LAB_CFRAMES[WorldSea]
    if labCF and (hrp.Position - labCF.Position).Magnitude <= 1200 then
        return false
    end

    local myIslands = collectMyRaidIslands(hrp.Position, 2600)
    for idx = 1, 5 do
        if myIslands[idx] then
            return true
        end
    end
    return false
end
RuntimeEnv.HAOTOOL_IS_IN_RAID_FN = isInRaid

function getNextRaidIslandCFrame(emptySeconds)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local playerPos = hrp and hrp.Position
    if not playerPos then return nil, nil end

    -- Quét toàn bộ Island 1..5 thuộc cụm Raid của mình (tới 6500 studs vì 5 đảo nối tiếp dài ~5000–6000 studs!)
    local myIslands = collectMyRaidIslands(playerPos, 6500)
    if not next(myIslands) then return nil, nil end

    -- Xác định đảo hiện tại nhân vật đang đứng gần nhất (≤ 450 studs)
    local curIdx, curDist = nil, math.huge
    local highestIdx = 0
    for idx = 1, 5 do
        local info = myIslands[idx]
        if info then
            if idx > highestIdx then highestIdx = idx end
            if info.Dist < curDist then
                curDist = info.Dist
                curIdx = idx
            end
        end
    end
    local onIslandIdx = (curIdx and curDist <= 450) and curIdx or nil
    if onIslandIdx and onIslandIdx > lastVisitedRaidIslandIdx then
        lastVisitedRaidIslandIdx = onIslandIdx
    end

    local baseIdx = onIslandIdx or lastVisitedRaidIslandIdx

    -- Chờ nhẹ 1.2s trên đảo hiện tại (tránh vừa đáp xuống Đảo 1/2/3/4 đã bay đi trước khi đợt quái kịp xuất hiện!)
    if onIslandIdx and (tonumber(emptySeconds) or 0) < 1.2 then
        return myIslands[onIslandIdx].CFrame, onIslandIdx
    end

    -- 1. Ưu tiên đi tuần tự sang Đảo kế tiếp (baseIdx + 1 → 5):
    -- Nếu 5 đảo cùng tồn tại sẵn: đi đúng thứ tự 1 → 2 → 3 → 4 → 5 (không nhảy cóc sang Đảo 5 trống!).
    -- Nếu đảo mở dần từng cái: khi xong Đảo 1 thì Đảo 2 vừa spawn cũng chính là baseIdx + 1!
    for nextIdx = math.max(1, baseIdx + 1), 5 do
        if myIslands[nextIdx] then
            return myIslands[nextIdx].CFrame, nextIdx
        end
    end

    -- 2. Nếu đã đứng ở đảo cao nhất hiện có (hoặc chưa tới đảo nào):
    -- Nếu trống quái quá 5s và còn đảo khác trong cụm (phòng trường hợp sót 1 quái ở đảo trước) -> đảo vòng kiểm tra lại!
    if (tonumber(emptySeconds) or 0) >= 5.0 then
        for step = 1, 5 do
            lastRaidSweepIdx = (lastRaidSweepIdx % 5) + 1
            if myIslands[lastRaidSweepIdx] and lastRaidSweepIdx ~= onIslandIdx then
                return myIslands[lastRaidSweepIdx].CFrame, lastRaidSweepIdx
            end
        end
    end

    if highestIdx > 0 and myIslands[highestIdx] then
        return myIslands[highestIdx].CFrame, highestIdx
    end
    return nil, nil
end

local function findRaidMob()
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return nil end
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local playerPos = hrp and hrp.Position
    if not playerPos then return nil end

    -- Thu thập vị trí cụm đảo Raid của chính mình (≤ 6500 studs) để lọc CHỈ quái trong Raid, KHÔNG bao giờ khóa nhầm quái ở bản đồ chính!
    local myIslands = collectMyRaidIslands(playerPos, 6500)
    local raidIslandPositions = {}
    for idx = 1, 5 do
        if myIslands[idx] then
            table.insert(raidIslandPositions, myIslands[idx].Pos)
        end
    end

    local ghostTable = RuntimeEnv.HAOTOOL_GHOST_MOBS
    local now = os.clock()
    local bestMob, bestDist = nil, math.huge
    for _, mob in ipairs(enemies:GetChildren()) do
        local ghostUntil = ghostTable and ghostTable[mob]
        local hum = mob:FindFirstChildOfClass("Humanoid")
        local mobRoot = mob:FindFirstChild("HumanoidRootPart")
        if (not ghostUntil or now >= ghostUntil) and hum and hum.Health > 0 and mobRoot then
            local head = mob:FindFirstChild("Head")
            local torso = mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Torso")
            local okState, st = pcall(function() return hum:GetState() end)
            local corpseBroken = (okState and st == Enum.HumanoidStateType.Dead)
                or (head and head:IsA("BasePart") and (head.Transparency >= 0.95 or (head.Position - mobRoot.Position).Magnitude >= 16))
                or (torso and torso:IsA("BasePart") and torso.Transparency >= 0.95)
            if not corpseBroken then
                local distPlayer = (mobRoot.Position - playerPos).Magnitude
                local inRaidZone = distPlayer <= 1500
                if not inRaidZone and #raidIslandPositions > 0 then
                    for _, islPos in ipairs(raidIslandPositions) do
                        if (mobRoot.Position - islPos).Magnitude <= 950 then
                            inRaidZone = true
                            break
                        end
                    end
                end
                if inRaidZone and distPlayer < bestDist then
                    bestDist = distPlayer
                    bestMob = mob
                end
            end
        end
    end
    return bestMob
end
RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN = findRaidMob

local function findRaidChipTool()
    for _, container in ipairs({Player.Character, Player:FindFirstChild("Backpack")}) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    -- Fruit Raid dùng "Special Microchip" (phân biệt rõ với "Microchip" của Law Raid!)
                    if string.find(low, "special", 1, true) and string.find(low, "microchip", 1, true) then
                        return item
                    end
                end
            end
        end
    end
    return nil
end

local function hasRaidChip()
    return findRaidChipTool() ~= nil
end

local function findLawMicrochipTool()
    for _, container in ipairs({Player.Character, Player:FindFirstChild("Backpack")}) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    if string.find(low, "microchip", 1, true) and not string.find(low, "special", 1, true) then
                        return item
                    end
                end
            end
        end
    end
    return nil
end

local function hasLawMicrochip()
    return findLawMicrochipTool() ~= nil
end

local function getClickDetectorFn()
    if type(fireclickdetector) == "function" then return fireclickdetector end
    if getgenv and type(getgenv().fireclickdetector) == "function" then return getgenv().fireclickdetector end
    if type(_G.fireclickdetector) == "function" then return _G.fireclickdetector end
    return nil
end

local raidPodIndex = 0
local raidStartBusy = false
local raidLaunchingUntil = 0

local function findFruitRaidObjects()
    local map = workspace:FindFirstChild("Map")
    local raidSummon2 = nil
    if map then
        if WorldSea == 2 then
            local ci = map:FindFirstChild("CircleIsland")
            raidSummon2 = ci and ci:FindFirstChild("RaidSummon2")
        elseif WorldSea == 3 then
            local bc = map:FindFirstChild("Boat Castle")
            raidSummon2 = bc and bc:FindFirstChild("RaidSummon2")
        end
    end
    -- Fallback chỉ tìm đúng RaidSummon2 (Fruit Raid) — TUYỆT ĐỐI KHÔNG lấy RaidSummon (Law / Order Raid)!
    if not raidSummon2 and map then
        raidSummon2 = map:FindFirstChild("RaidSummon2", true)
    end
    if not raidSummon2 then
        for _, item in ipairs(workspace:GetDescendants()) do
            if item:IsA("ClickDetector") then
                local fullName = string.lower(item:GetFullName())
                if string.find(fullName, "raidsummon2", 1, true) then
                    local bp = item.Parent and item.Parent:IsA("BasePart") and item.Parent or nil
                    return item, {}, bp
                end
            end
        end
        return nil, {}, nil
    end

    local btnFolder = raidSummon2:FindFirstChild("Button")
    local btnMain = btnFolder and (btnFolder:FindFirstChild("Main") or btnFolder)
    local detector = (btnMain and btnMain:FindFirstChildWhichIsA("ClickDetector", true))
        or raidSummon2:FindFirstChildWhichIsA("ClickDetector", true)
    local btnPart = (detector and detector.Parent and detector.Parent:IsA("BasePart") and detector.Parent)
        or (btnMain and btnMain:IsA("BasePart") and btnMain)
        or (btnMain and btnMain:FindFirstChildWhichIsA("BasePart", true))

    -- Thu thập các sàn buồng kính (Pod floor) thuộc RaidSummon2 (nằm ngang tầm nút bấm, loại trừ nóc trần)
    local podParts = {}
    local refY = btnPart and btnPart.Position.Y or nil
    local function collectPods(namedOnly)
        for _, obj in ipairs(raidSummon2:GetDescendants()) do
            if obj:IsA("BasePart") and (not btnFolder or not obj:IsDescendantOf(btnFolder)) then
                local yOk = (not refY) or (obj.Position.Y <= refY + 3.5 and obj.Position.Y >= refY - 14)
                local sizeOk = obj.Size.X >= 3 and obj.Size.Z >= 3 and obj.Size.Y <= 5
                if yOk and sizeOk then
                    local low = string.lower(obj.Name)
                    local isNamed = string.find(low, "circle", 1, true)
                        or string.find(low, "pad", 1, true)
                        or string.find(low, "platform", 1, true)
                        or string.find(low, "pod", 1, true)
                        or string.find(low, "floor", 1, true)
                        or string.find(low, "entrance", 1, true)
                    if (not namedOnly) or isNamed then
                        local dup = false
                        for _, existing in ipairs(podParts) do
                            if (existing.Position - obj.Position).Magnitude < 3.5 then
                                dup = true
                                break
                            end
                        end
                        if not dup then
                            table.insert(podParts, obj)
                        end
                    end
                end
            end
        end
    end
    collectPods(true)
    if #podParts == 0 then collectPods(false) end

    if btnPart and #podParts > 1 then
        table.sort(podParts, function(a, b)
            return (a.Position - btnPart.Position).Magnitude < (b.Position - btnPart.Position).Magnitude
        end)
    end
    return detector, podParts, btnPart
end

local function purchaseRaidChip(manualTrigger)
    if hasRaidChip() then return true end

    local usedTier = nil
    local cheapTool = nil
    local loadedFromInv = false
    if _G.UseCheapFruitForRaid then
        cheapTool, usedTier, loadedFromInv = prepareCheapestFruitForRaid()
    end

    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    -- QUAN TRỌNG: Trong Blox Fruits, đổi trái vật lý lấy Chip Raid (bỏ qua hồi chiêu 2h Beli) yêu cầu CẦM TRÁI TRÊN TAY trước khi gọi RaidsNpc!
    if cheapTool and cheapTool.Parent and hum and hum.Health > 0 then
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
        pcall(function() hum:EquipTool(cheapTool) end)
        task.wait(0.25)
    end

    local serverMsg = nil
    local ok = runFeature("Mua chip raid", function()
        safeCommF("RaidsNpc", "Check")
        local _, res = safeCommF("RaidsNpc", "Select", _G.RaidChip)
        if type(res) == "string" and res ~= "" then
            serverMsg = res
        end
    end)
    if ok then task.wait(0.75) end

    -- Fallback: nếu server kiểm tra trái trong Backpack thay vì trên tay, bỏ cầm rồi gọi lại 1 lần nữa
    if not hasRaidChip() and cheapTool and cheapTool.Parent == char and hum then
        pcall(function() hum:UnequipTools() end)
        task.wait(0.2)
        runFeature("Mua chip raid (lần 2)", function()
            local _, res2 = safeCommF("RaidsNpc", "Select", _G.RaidChip)
            if type(res2) == "string" and res2 ~= "" then
                serverMsg = res2
            end
        end)
        task.wait(0.6)
    end

    if hasRaidChip() then
        -- Nếu còn trái vật lý chưa tiêu thụ trên tay (trường hợp mua bằng 100k Beli), bỏ cầm & mở khóa AutoStoreFruit ngay
        if hum and cheapTool and cheapTool.Parent == char then
            pcall(function() hum:UnequipTools() end)
        end
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
        if usedTier and (not cheapTool or not cheapTool.Parent) then
            notify("⚡ Đột kích (Trái rẻ)", "Đã đổi " .. usedTier.Label .. " lấy Chip " .. tostring(_G.RaidChip) .. " (không hồi chiêu 2h).", 5)
        else
            notify("⚡ Đột kích (Beli)", "Đã mua Chip " .. tostring(_G.RaidChip) .. " bằng 100.000 Beli.", 4)
        end
        return true
    end

    -- Nếu không mua được mà lúc nãy vừa rút trái từ kho -> cất trả lại an toàn ngay (tránh mất trái nếu bị đánh chết!)
    if loadedFromInv and cheapTool and cheapTool.Parent then
        if hum and cheapTool.Parent == char then
            pcall(function() hum:UnequipTools() end)
        end
    end
    RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0

    -- Không mua được (hết trái rẻ trong giới hạn giá và 100k Beli đang hồi 2h)
    local capK = math.floor((math.min(tonumber(_G.RaidMaxFruitPrice) or 600000, 960000)) / 1000)
    local reasonText = (serverMsg and ("Game báo: " .. serverMsg .. " | ") or "")
        .. "Không còn trái rẻ ≤ " .. capK .. "k trong túi/balo và lượt mua bằng 100k Beli đang hồi 2 giờ."
    RuntimeEnv.HAOTOOL_RAID_STATUS = "Chờ chip: hết trái ≤ " .. capK .. "k / hồi 2h Beli"
    if manualTrigger or (os.clock() - lastRaidCapabilityWarning >= 15) then
        lastRaidCapabilityWarning = os.clock()
        notify("⚠️ Chưa mua được Chip Raid", reasonText, 6)
    end
    return false
end

function startSelectedRaid(manualTrigger)
    local now = os.clock()
    if isInRaid() then
        raidLaunchingUntil = 0
        if manualTrigger then
            notify("⚡ Đột kích", "Nhân vật đang ở bên trong khu Đột kích rồi!", 4)
        end
        return false
    end

    -- Chống mua trùng Chip lần 2 khi Chip vừa bị tiêu thụ & game đang tải bản đồ Đột kích (thường mất 5–15 giây)!
    if raidStartBusy then
        if manualTrigger then
            notify("⚡ Đột kích", "Đang xử lý vào Đột kích, vui lòng chờ giây lát...", 3)
        end
        return false
    end
    if not manualTrigger and now < raidLaunchingUntil then
        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang tải bản đồ Đột kích — chờ dịch chuyển (" .. math.ceil(raidLaunchingUntil - now) .. "s)..."
        return false
    end

    local level = getPlayerLevel()
    if WorldSea == 1 or level < 1100 then
        if manualTrigger or (now - lastRaidCapabilityWarning >= 15) then
            lastRaidCapabilityWarning = now
            notify("Đột kích chưa mở khóa", "Cần đạt cấp 1100 và ở Biển 2 hoặc Biển 3 để tự mua chip.", 6)
        end
        return false
    end
    if not manualTrigger and (now - lastRaidStartAttempt < 8) then return false end

    raidStartBusy = true
    lastRaidStartAttempt = now
    local resultOk = false

    local okCall, err = pcall(function()
        if not purchaseRaidChip(manualTrigger) then return end

        local detector, podParts, btnPart = findFruitRaidObjects()
        -- Nếu phòng Raid chưa tải do StreamingEnabled -> tự bay tới Phòng Lab Đột Kích để tải RaidSummon2!
        if not detector then
            local labCF = RAID_LAB_CFRAMES[WorldSea]
            if labCF then
                RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang bay tới Phòng Lab Đột kích..."
                toTarget(labCF)
                task.wait(0.8)
                detector, podParts, btnPart = findFruitRaidObjects()
            end
        end

        local clickFn = getClickDetectorFn()
        if detector and type(clickFn) == "function" then
            -- Chọn luân phiên buồng kính xanh (Pod 1..4) thuộc RaidSummon2 để đứng hẳn BÊN TRONG buồng rồi mới bấm nút!
            local standPart = nil
            if podParts and #podParts > 0 then
                raidPodIndex = (raidPodIndex % #podParts) + 1
                standPart = podParts[raidPodIndex]
            else
                standPart = btnPart or (detector.Parent and detector.Parent:IsA("BasePart") and detector.Parent)
            end

            if standPart then
                local standPos = Vector3.new(
                    standPart.Position.X,
                    standPart.Position.Y + (standPart.Size.Y * 0.5) + 2.8,
                    standPart.Position.Z
                )
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - standPos).Magnitude > 3.5 then
                    RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang di chuyển vào buồng Raid..."
                    toTarget(CFrame.new(standPos))
                    task.wait(0.15)
                end
                -- Tắt lực bay lơ lửng để chân nhân vật đặt chắc chắn trên sàn buồng kính Raid!
                stopFarmMovement()
                char = Player.Character
                hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    hrp.CFrame = CFrame.new(standPos)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
                task.wait(0.2)
            end

            -- Cầm Special Microchip trên tay trước khi bấm nút xanh RaidSummon2
            local chipTool = findRaidChipTool()
            local hadChipBeforeClick = chipTool ~= nil
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if chipTool and hum and chipTool.Parent ~= char then
                pcall(function() hum:EquipTool(chipTool) end)
                task.wait(0.25)
            end

            RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang bấm nút kích hoạt Raid " .. tostring(_G.RaidChip or "") .. "..."
            local ok = runFeature("Bắt đầu raid", function()
                clickFn(detector)
            end)
            if ok then
                -- Sau khi bấm nút, chờ tối đa 20 giây để game tiêu thụ chip -> tải bản đồ -> dịch chuyển vào Đảo 1!
                -- TUYỆT ĐỐI KHÔNG mua thêm chip mới trong lúc chip vừa bị tiêu thụ & bản đồ đang tải!
                local clickAt = os.clock()
                local chipConsumed = false
                for _ = 1, 80 do
                    task.wait(0.25)
                    if isInRaid() then
                        raidLaunchingUntil = 0
                        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đã vào Đột kích " .. tostring(_G.RaidChip or "")
                        resultOk = true
                        return
                    end
                    if hadChipBeforeClick and not chipConsumed and not hasRaidChip() then
                        chipConsumed = true
                        raidLaunchingUntil = os.clock() + 22
                        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đã nạp Chip — đang tải bản đồ Đột kích..."
                    end
                    if not manualTrigger and not _G.AutoRaid and not _G.AutoFarmFragment then
                        break
                    end
                    -- Nếu sau 4 giây kể từ lúc bấm nút mà chip vẫn nguyên vẹn chưa bị nạp -> thoát sớm để thử buồng khác
                    if not chipConsumed and (os.clock() - clickAt) >= 4.0 and hasRaidChip() then
                        break
                    end
                end
                if chipConsumed then
                    raidLaunchingUntil = math.max(raidLaunchingUntil, os.clock() + 10)
                    resultOk = true
                end
            end
            return
        end

        if manualTrigger or (os.clock() - lastRaidCapabilityWarning >= 15) then
            lastRaidCapabilityWarning = os.clock()
            notify("Đột kích cần thao tác", "Đã có chip nhưng không tìm thấy nút bấm RaidSummon2 hoặc trình thực thi không hỗ trợ click; hãy đứng trong buồng Raid và bấm nút xanh.", 6)
        end
    end)

    lastRaidStartAttempt = os.clock()
    raidStartBusy = false
    if not okCall then
        warn("[HAOTOOL] Lỗi startSelectedRaid: " .. tostring(err))
    end
    return resultOk
end

-- ====== AUTO RAID LAW (ORDER BOSS — SEA 2 HOT & COLD — 1.000 FRAGMENTS/LƯỢT) ======
local ORDER_ARENA_POS = Vector3.new(-6221, 28, -5045)
local lastLawStartAttempt = 0
local lastLawWarnAt = 0
local lawCoreBrainNotified = false

local function getPlayerFragments()
    local data = Player:FindFirstChild("Data")
    local frags = data and data:FindFirstChild("Fragments")
    return frags and tonumber(frags.Value) or 0
end

local function findLawRaidDetector()
    local map = workspace:FindFirstChild("Map")
    local ci = map and map:FindFirstChild("CircleIsland")
    local raidSummon = ci and ci:FindFirstChild("RaidSummon")
    if not raidSummon then return nil end
    local btnFolder = raidSummon:FindFirstChild("Button")
    local btnMain = btnFolder and (btnFolder:FindFirstChild("Main") or btnFolder)
    return (btnMain and btnMain:FindFirstChildWhichIsA("ClickDetector", true))
        or raidSummon:FindFirstChildWhichIsA("ClickDetector", true)
end

local function findOrderBoss()
    local live = findBoss("Order")
    if live then return live end
    for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
        if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") and mobNameMatches(obj.Name, "Order") then
            return obj
        end
    end
    return nil
end

local function checkCoreBrainDrop()
    if lawCoreBrainNotified then return end
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({char, bp}) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") and string.lower(item.Name):find("core brain", 1, true) then
                    lawCoreBrainNotified = true
                    notify("🧠 ĐÃ RƠI CORE BRAIN!", "Bạn vừa nhận được Core Brain từ boss Order (Law Raid)! Dùng để mở khóa Tộc Người Máy (Cyborg).", 10)
                    return
                end
            end
        end
    end
end

function stepLawRaid(manualTrigger)
    if WorldSea ~= 2 then
        if manualTrigger or (os.clock() - lastLawWarnAt >= 15) then
            lastLawWarnAt = os.clock()
            notify("⚡ Raid Law (Order)", "Raid Law chỉ hoạt động tại Biển 2 (Hot & Cold Lab).", 5)
        end
        return false
    end

    checkCoreBrainDrop()

    -- 1. Nếu boss Order (Law) đang có mặt -> đánh hạ Order ngay!
    local orderBoss = findOrderBoss()
    if orderBoss then
        if orderBoss.Parent == ReplicatedStorage then
            local bRoot = orderBoss:FindFirstChild("HumanoidRootPart")
            local pos = (bRoot and bRoot.Position) or ORDER_ARENA_POS
            toTarget(CFrame.new(pos + Vector3.new(0, 14, 0)))
        else
            equipWeapon(_G.SelectWeapon)
            engageTarget(orderBoss, orderBoss.Name, _G.SelectWeapon, true)
        end
        return true
    end

    local now = os.clock()
    if not manualTrigger and (now - lastLawStartAttempt) < 5 then
        return false
    end
    lastLawStartAttempt = now

    -- 2. Chưa có Law Microchip -> kiểm tra đủ 1.000 Fragments rồi mua Microchip (BlackbeardReward / Microchip / 2)
    if not hasLawMicrochip() then
        local frags = getPlayerFragments()
        if frags < 1000 then
            if manualTrigger or (now - lastLawWarnAt >= 15) then
                lastLawWarnAt = now
                notify("⚠️ Thiếu Mảnh (Fragments)", "Cần ít nhất 1.000 Fragments để mua Chip Law Raid (hiện có " .. tostring(frags) .. " Fragments).", 6)
            end
            return false
        end
        runFeature("Mua Chip Raid Law", function()
            safeCommF("BlackbeardReward", "Microchip", "1")
            safeCommF("BlackbeardReward", "Microchip", "2")
        end)
        task.wait(0.7)
        if not hasLawMicrochip() then
            if manualTrigger or (now - lastLawWarnAt >= 15) then
                lastLawWarnAt = now
                notify("⚠️ Chưa mua được Chip Law", "Game chưa trả về Microchip (kiểm tra lại số Fragments ≥ 1.000).", 5)
            end
            return false
        end
        notify("⚡ Raid Law", "Đã mua Law Microchip (1.000 Fragments) — đang tới nút triệu hồi Order!", 4)
    end

    -- 3. Tìm nút Map.CircleIsland.RaidSummon (đúng nút Raid Law, KHÔNG đụng RaidSummon2!)
    local detector = findLawRaidDetector()
    if not detector then
        toTarget(RAID_LAB_CFRAMES[2])
        task.wait(0.65)
        detector = findLawRaidDetector()
    end

    local clickFn = getClickDetectorFn()
    if detector and type(clickFn) == "function" then
        local btnPart = detector.Parent
        if btnPart and btnPart:IsA("BasePart") then
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - btnPart.Position).Magnitude > 14 then
                toTarget(btnPart.CFrame * CFrame.new(0, 2, 0))
                task.wait(0.2)
            end
        end
        local lawChip = findLawMicrochipTool()
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if lawChip and hum and lawChip.Parent ~= char then
            pcall(function() hum:EquipTool(lawChip) end)
            task.wait(0.2)
        end
        local ok = runFeature("Triệu hồi Order (Law Raid)", function()
            clickFn(detector)
        end)
        if ok then
            notify("⚡ Raid Law", "Đã bấm nút triệu hồi boss Order! Đang bay ra đấu trường...", 4)
            task.wait(1.2)
            if not findOrderBoss() then
                toTarget(CFrame.new(ORDER_ARENA_POS))
            end
        end
        return ok
    end

    if manualTrigger or (now - lastLawWarnAt >= 15) then
        lastLawWarnAt = now
        notify("⚡ Raid Law", "Đã có Law Microchip nhưng chưa tìm thấy nút bấm RaidSummon; hãy đứng tại phòng Lab Hot & Cold.", 6)
    end
    return false
end

RuntimeEnv.HAOTOOL_RESET_RAID_FN = function()
    lastRaidStartAttempt = 0
    lastRaidCapabilityWarning = 0
    lastLawStartAttempt = 0
    lastLawWarnAt = 0
    raidPodIndex = 0
    raidLaunchingUntil = 0
    lastVisitedRaidIslandIdx = 0
    lastRaidSweepIdx = 0
end
end)()

-- ====== Tự động đánh Nhà Máy (Sea 2) — Đứng trên nóc An Toàn Anti-Ban ======
local FactoryModule = {}
do
local lastFactoryStatus = "Chờ Nhà Máy xuất hiện"
local FACTORY_ROOF_POS = Vector3.new(424.387, 275.000, -429.620) -- Đứng trên nóc Nhà Máy an toàn

local function findFactoryCore()
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        local core = enemies:FindFirstChild("Core")
        if core and core:FindFirstChild("Humanoid") and core.Humanoid.Health > 0 then
            return core
        end
    end
    local map = workspace:FindFirstChild("Map")
    local factory = map and map:FindFirstChild("Factory")
    if factory then
        local core = factory:FindFirstChild("Core", true)
        if core and core:FindFirstChild("Humanoid") and core.Humanoid.Health > 0 then
            return core
        end
    end
    for _, child in ipairs(workspace:GetChildren()) do
        if child.Name == "Core" and child:FindFirstChild("Humanoid") and child.Humanoid.Health > 0 then
            return child
        end
    end
    return nil
end

FactoryModule.ShouldRun = function()
    return _G.AutoFactory and WorldSea == 2 and findFactoryCore() ~= nil
end

FactoryModule.Step = function()
    if not _G.AutoFactory then return end
    if WorldSea ~= 2 then
        lastFactoryStatus = "Auto Factory chỉ hoạt động tại Biển 2."
        return
    end

    local core = findFactoryCore()
    if core then
        if modeCanMove("factory") then
            lastFactoryStatus = "Đã phát hiện Lõi! Đang đánh Lõi Nhà Máy từ trên nóc (Anti-Ban)"
            equipWeapon(_G.SelectWeapon)
            toTarget(CFrame.new(FACTORY_ROOF_POS))

            local primaryPart = core.PrimaryPart or core:FindFirstChildWhichIsA("BasePart")
            if primaryPart then
                pcall(function()
                    local sz = math.max(_G.HitboxSize or 15, 60)
                    primaryPart.Size = Vector3.new(sz, sz, sz)
                    primaryPart.CanCollide = false
                end)
            end

            activeFarmTarget = core
            attack()
            if _G.AutoSkill then
                useSkills(true)
            end
        end
    else
        lastFactoryStatus = "Đang chờ Nhà Máy mở cửa (Vẫn farm level/nhiệm vụ bình thường)"
    end
end

FactoryModule.GetStatus = function()
    return lastFactoryStatus
end
end

-- ====== Tự động Đổi Máy Chủ Khi Phát Hiện Admin / Staff ======
local AdminDetectorModule = {}
do
local BLOX_FRUITS_GROUP_ID = 4372130
local KNOWN_ADMIN_IDS = {
    [15302636] = "mygame43",
    [115264609] = "rip_indra",
    [65691062] = "Zioles",
    [174780521] = "Uzoth",
}
local isHoppingForAdmin = false

local function isPlayerAdmin(plr)
    if not plr or plr == Player then return false end
    if KNOWN_ADMIN_IDS[plr.UserId] then return true, KNOWN_ADMIN_IDS[plr.UserId] end

    local okRank, rank = pcall(function() return plr:GetRankInGroup(BLOX_FRUITS_GROUP_ID) end)
    if okRank and rank and rank >= 2 then
        local okRole, role = pcall(function() return plr:GetRoleInGroup(BLOX_FRUITS_GROUP_ID) end)
        return true, okRole and role or ("Blox Fruits Staff (Rank " .. tostring(rank) .. ")")
    end

    local okRole2, role2 = pcall(function() return plr:GetRoleInGroup(BLOX_FRUITS_GROUP_ID) end)
    if okRole2 and type(role2) == "string" then
        local l = role2:lower()
        if l:find("admin") or l:find("mod") or l:find("staff") or l:find("owner")
            or l:find("developer") or l:find("tester") then
            return true, role2
        end
    end

    return false
end

AdminDetectorModule.Check = function()
    if not _G.AutoHopAdmin or isHoppingForAdmin then return false end
    for _, plr in ipairs(Players:GetPlayers()) do
        local isAdmin, adminRole = isPlayerAdmin(plr)
        if isAdmin then
            isHoppingForAdmin = true
            notify("⚠️ CẢNH BÁO ADMIN", string.format("Phát hiện Quản trị viên '%s' (%s)! Đang tự động chuyển máy chủ...", plr.Name, tostring(adminRole)), 10)
            task.wait(0.5)
            serverHop(true, _G.LowServerMaxPlayers or 5)
            return true
        end
    end
    return false
end

trackConnection(Players.PlayerAdded:Connect(function(plr)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if _G.AutoHopAdmin and not isHoppingForAdmin then
        task.wait(1)
        local isAdmin, adminRole = isPlayerAdmin(plr)
        if isAdmin then
            isHoppingForAdmin = true
            notify("⚠️ CẢNH BÁO ADMIN", string.format("Quản trị viên '%s' (%s) vừa vào server! Đang tự động chuyển máy chủ...", plr.Name, tostring(adminRole)), 10)
            task.wait(0.5)
            serverHop(true, _G.LowServerMaxPlayers or 5)
        end
    end
end))
end

-- ====== Tự động kiểm tra và Cập nhật Script từ GitHub ======
local GitUpdateModule = {}
do
local isUpdating = false

GitUpdateModule.Check = function(isManual)
    if isUpdating then return false end
    isUpdating = true

    local url = _G.HAOTOOL_GIT_URL
    if type(url) ~= "string" or url == "" then
        url = "https://raw.githubusercontent.com/NePreby/auto_farm/main/main.lua"
    end

    if not game or type(game.HttpGet) ~= "function" then
        isUpdating = false
        if isManual then
            notify("Tự Động Cập Nhật", "Trình thực thi không hỗ trợ game:HttpGet.", 5)
        end
        return false
    end

    if isManual then
        notify("Tự Động Cập Nhật", "Đang kết nối GitHub để tải phiên bản mới nhất...", 4)
    end

    local fetchOk, remoteSource = pcall(function()
        return game:HttpGet(url .. "?t=" .. os.time())
    end)

    if not fetchOk or type(remoteSource) ~= "string" or #remoteSource < 200 then
        isUpdating = false
        if isManual then
            notify("Cập Nhật Thất Bại", "Không tải được mã nguồn từ GitHub. Hãy kiểm tra kết nối mạng hoặc URL.", 6)
        end
        return false
    end

    local runner, compileError = loadstring(remoteSource, "@HAOTOOL_GitAutoUpdate")
    if not runner then
        isUpdating = false
        if isManual then
            notify("Lỗi Biên Dịch Git", "Mã nguồn trên GitHub bị lỗi: " .. tostring(compileError), 6)
        end
        return false
    end

    local remoteVersion = string.match(remoteSource, 'RequestedScriptVersion = "([^"]+)"') or "Mới"
    local currentVersion = RequestedScriptVersion or "3.7.3"

    if isManual or remoteVersion ~= currentVersion then
        if type(writefile) == "function" then
            pcall(function()
                writefile(TELEPORT_SCRIPT_FILE, remoteSource)
            end)
        end

        notify("Cập Nhật Thành Công!", "Đã nạp phiên bản v" .. remoteVersion .. " từ GitHub. Đang khởi động lại giao diện...", 5)
        task.wait(0.8)

        local destroyOldUI = RuntimeEnv.HAOTOOL_DESTROY_UI
        RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
        RuntimeEnv.HAOTOOL_RUNNING = nil
        RuntimeEnv.HAOTOOL_TOGGLE_MENU = nil
        RuntimeEnv.HAOTOOL_DESTROY_UI = nil
        if type(destroyOldUI) == "function" then pcall(destroyOldUI) end
        task.wait(0.2)

        local runOk, runError = pcall(runner)
        isUpdating = false
        if not runOk then
            notify("Lỗi Khởi Chạy", "Không thể khởi chạy bản mới: " .. tostring(runError), 6)
            return false
        end
        return true
    else
        isUpdating = false
        if isManual then
            notify("Đã Mới Nhất", "Bạn đang sử dụng phiên bản mới nhất từ Git (v" .. currentVersion .. ").", 4)
        end
        return false
    end
end
end

-- ====== HỆ THỐNG TỐI ƯU GAME / SIÊU MƯỢT (CHUNKED FPS BOOST + VFX SUPPRESSOR + 3D AFK MODE) ======
do
    local Perf = {}
    local liveFPS = 60
    local frameCounter = 0
    local lastFpsSampleAt = os.clock()
    local chunkBoostBusy = false
    local vfxHookedContainers = setmetatable({}, {__mode = "k"})
    local optimizedContainers = setmetatable({}, {__mode = "k"})
    local mapHooked = false
    local afkOverlayGui = nil
    local afkStatusLabel = nil
    local afkDetailLabel = nil
    local afkStatsLabel = nil

    trackConnection(RunService.RenderStepped:Connect(function()
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        frameCounter = frameCounter + 1
        local now = os.clock()
        local dt = now - lastFpsSampleAt
        if dt >= 1.0 then
            liveFPS = math.max(1, math.floor((frameCounter / dt) + 0.5))
            frameCounter = 0
            lastFpsSampleAt = now
        end
    end))

    local function suppressVfxObject(obj)
        if not obj or not obj.Parent then return false end
        if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
            or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles")
            or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
            if obj.Enabled then
                pcall(function() obj.Enabled = false end)
                return true
            end
        elseif obj:IsA("Explosion") then
            pcall(function() obj.Visible = false end)
            return true
        end
        return false
    end

    local function hookVfxContainer(container)
        if not container or vfxHookedContainers[container] then return end
        vfxHookedContainers[container] = true
        trackConnection(container.DescendantAdded:Connect(function(desc)
            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
            if _G.AutoClearVFX or _G.AutoFPSBoost then
                suppressVfxObject(desc)
            end
        end))
        if _G.AutoClearVFX or _G.AutoFPSBoost then
            task.spawn(function()
                local list = container:GetDescendants()
                for i, desc in ipairs(list) do
                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                    suppressVfxObject(desc)
                    if i % 200 == 0 then task.wait() end
                end
            end)
        end
    end

    local function ensureVfxHooks()
        hookVfxContainer(Workspace:FindFirstChild("_WorldOrigin"))
        hookVfxContainer(Workspace:FindFirstChild("Effects"))
    end

    local function optimizeLightingAndTerrain()
        pcall(function()
            Lighting.GlobalShadows = false
            Lighting.FogEnd = 9e9
            Lighting.ShadowSoftness = 0
            pcall(function() Lighting.EnvironmentDiffuseScale = 0 end)
            pcall(function() Lighting.EnvironmentSpecularScale = 0 end)
            for _, obj in ipairs(Lighting:GetChildren()) do
                if obj:IsA("BloomEffect") or obj:IsA("BlurEffect")
                    or obj:IsA("SunRaysEffect") or obj:IsA("DepthOfFieldEffect")
                    or obj:IsA("Atmosphere") or obj:IsA("Clouds") then
                    pcall(function() obj.Enabled = false end)
                elseif obj:IsA("ColorCorrectionEffect") then
                    -- Giữ nguyên hiệu ứng Haki Quan Sát (KenColor / Instinct) để không làm lỗi nhận diện Ken!
                    local low = string.lower(obj.Name)
                    if not (low:find("ken", 1, true) or low:find("instinct", 1, true) or low:find("obs", 1, true)) then
                        pcall(function() obj.Enabled = false end)
                    end
                end
            end
        end)
        pcall(function()
            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 0
                pcall(function() terrain.Decoration = false end)
            end
        end)
        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
    end

    local function optimizeContainerChunked(rootContainer, deepPotato, onDone)
        if not rootContainer or optimizedContainers[rootContainer] then
            if onDone then onDone(0) end
            return
        end
        optimizedContainers[rootContainer] = true
        task.spawn(function()
            local count = 0
            local myChar = Player.Character
            local list = rootContainer:GetDescendants()
            for i, obj in ipairs(list) do
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                if not myChar or not obj:IsDescendantOf(myChar) then
                    if suppressVfxObject(obj) then
                        count = count + 1
                    elseif obj:IsA("BasePart") then
                        if obj.CastShadow then
                            pcall(function() obj.CastShadow = false end)
                            count = count + 1
                        end
                        if obj.Reflectance ~= 0 then
                            pcall(function() obj.Reflectance = 0 end)
                        end
                        if deepPotato and obj.Material ~= Enum.Material.SmoothPlastic then
                            pcall(function() obj.Material = Enum.Material.SmoothPlastic end)
                        end
                    elseif deepPotato and (obj:IsA("Decal") or obj:IsA("Texture")) then
                        if obj.Transparency < 1 then
                            pcall(function() obj.Transparency = 1 end)
                            count = count + 1
                        end
                    end
                end
                -- Chia nhỏ từng 120 đối tượng mỗi frame -> tránh tăng RAM đột ngột / đứng hình trên Android!
                if i % 120 == 0 then task.wait() end
            end
            if onDone then onDone(count) end
        end)
    end

    Perf.ApplyFPSCap = function(capVal)
        local fps = tonumber(capVal) or 60
        local capFn = (type(setfpscap) == "function" and setfpscap)
            or (getgenv and type(getgenv().setfpscap) == "function" and getgenv().setfpscap)
            or (type(_G.setfpscap) == "function" and _G.setfpscap)
        if type(capFn) == "function" then
            pcall(function()
                capFn(fps <= 0 and 999 or fps)
            end)
            return true
        end
        return false
    end

    Perf.SetHideDamageCounter = function(enabled)
        pcall(function()
            local assets = ReplicatedStorage:FindFirstChild("Assets")
            local guiFolder = assets and assets:FindFirstChild("GUI")
            local dmg = guiFolder and guiFolder:FindFirstChild("DamageCounter")
            if dmg then
                if dmg:IsA("BillboardGui") or dmg:IsA("ScreenGui") then
                    dmg.Enabled = not enabled
                end
            end
        end)
    end

    Perf.RunBoost = function(deepPotato, silent)
        if chunkBoostBusy then return end
        chunkBoostBusy = true
        optimizeLightingAndTerrain()
        ensureVfxHooks()
        Perf.SetHideDamageCounter(_G.HideDamageCounter == true)
        Perf.ApplyFPSCap(_G.TargetFPSCap)

        local mapFolder = Workspace:FindFirstChild("Map")
        if mapFolder and not mapHooked then
            mapHooked = true
            trackConnection(mapFolder.ChildAdded:Connect(function(newIsland)
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
                if _G.AutoFPSBoost and not chunkBoostBusy and not optimizedContainers[newIsland] then
                    task.delay(1.2, function()
                        if _G.AutoFPSBoost and not chunkBoostBusy and newIsland and newIsland.Parent and not optimizedContainers[newIsland] then
                            chunkBoostBusy = true
                            optimizeContainerChunked(newIsland, true, function()
                                chunkBoostBusy = false
                            end)
                        end
                    end)
                end
            end))
        end

        optimizeContainerChunked(mapFolder or Workspace, deepPotato, function(count)
            chunkBoostBusy = false
            if not silent then
                notify(
                    "🚀 Tối ưu mượt hoàn tất",
                    "Đã tối ưu " .. tostring(count) .. " chi tiết bản đồ + tắt bóng/nước 3D/hiệu ứng (không treo frame).",
                    5
                )
            end
        end)
    end

    Perf.SetClearVFX = function(enabled)
        _G.AutoClearVFX = enabled == true
        if enabled then
            ensureVfxHooks()
        end
    end

    local function destroyAfkOverlay()
        if afkOverlayGui and afkOverlayGui.Parent then
            pcall(function() afkOverlayGui:Destroy() end)
        end
        afkOverlayGui = nil
        afkStatusLabel = nil
        afkDetailLabel = nil
        afkStatsLabel = nil
    end

    Perf.GetActivityInfo = function()
        local mode = getActiveMovementMode()
        local lv = getPlayerLevel()
        local statusTitle = "💤 Đang chờ (Chưa bật Auto)"
        local detail = ""

        if mode == "manual" then
            statusTitle = "🕹️ Đang bay / dịch chuyển thủ công"
        elseif mode == "fruit" then
            statusTitle = "🍎 Đang nhặt Trái ác quỷ"
            detail = tostring(RuntimeEnv.HAOTOOL_FRUIT_STATUS or "")
        elseif mode == "factory" then
            statusTitle = "🏭 Đang đánh Nhà Máy (Factory)"
        elseif mode == "event_darkbeard" then
            statusTitle = "☠️ Đang săn Boss Râu Đen"
        elseif mode == "event_cursed_captain" then
            statusTitle = "👻 Đang săn Boss Tộc Quỷ (Cursed Ship)"
        elseif mode == "event_awakened_boss" then
            statusTitle = "⚡ Đang săn Boss Thức Tỉnh (U30)"
        elseif mode == "event_magnet" then
            statusTitle = "🧲 Đang đánh sự kiện Magnet"
        elseif mode == "event_holiday" then
            statusTitle = "🎁 Đang làm sự kiện mùa"
        elseif mode == "event_boss" then
            statusTitle = "👑 Đang săn Boss sự kiện hiếm"
        elseif mode == "pirate_raid" then
            statusTitle = "🏴‍☠️ Đang đánh Pirate Raid"
        elseif mode == "elite_hunter" then
            statusTitle = "⚔️ Đang săn Elite Hunter"
        elseif mode == "cake_prince" then
            statusTitle = "🍰 Đang farm Cake Prince / Dough King"
        elseif mode == "race_mirage" then
            statusTitle = "🌙 Đang tìm Bánh Răng (Mirage)"
        elseif mode == "race_trial" then
            statusTitle = "✨ Đang làm Trial Tộc V4"
        elseif mode == "race_v2" then
            statusTitle = "🧬 Đang làm NV nâng Tộc V2"
        elseif mode == "race_v3" then
            statusTitle = "🧬 Đang làm NV nâng Tộc V3"
        elseif mode == "sea2" then
            statusTitle = "🌊 Đang làm NV qua Biển 2"
            detail = Sea2Quest and Sea2Quest.GetStatus and Sea2Quest.GetStatus() or ""
        elseif mode == "sea3" then
            statusTitle = "🌊 Đang làm NV qua Biển 3"
            detail = Sea3Quest and Sea3Quest.GetStatus and Sea3Quest.GetStatus() or ""
        elseif mode == "saber" then
            statusTitle = "⚔️ Đang làm NV lấy Saber"
            detail = SaberQuest and SaberQuest.GetStatus and SaberQuest.GetStatus() or ""
        elseif mode == "electric_v1" then
            statusTitle = "⚡ Đang làm NV Electric V1"
            detail = (RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus()) or ""
        elseif mode == "secret3000" then
            statusTitle = "🌟 Đang Auto NV Lv 3000"
            detail = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetStatus and RuntimeEnv.HAOTOOL_SECRET3000.GetStatus()) or ""
        elseif mode == "obs" then
            statusTitle = "👁️ Đang luyện Haki Quan Sát"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "level" then
            if WorldSea == 1 and lv >= 700 then
                statusTitle = "🌊 Đang làm NV qua Biển 2"
                detail = Sea2Quest and Sea2Quest.GetStatus and Sea2Quest.GetStatus() or ""
            elseif WorldSea == 2 and lv >= 1500 then
                statusTitle = "🌊 Đang làm NV qua Biển 3"
                detail = Sea3Quest and Sea3Quest.GetStatus and Sea3Quest.GetStatus() or ""
            else
                detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
                if detail:find("Boss", 1, true) then
                    statusTitle = "👑 Đang đánh Boss theo cấp"
                else
                    statusTitle = "⚔️ Đang Farm Lv"
                end
            end
        elseif mode == "boss" then
            statusTitle = "👑 Đang săn Boss (" .. tostring(_G.SelectedBoss ~= "" and _G.SelectedBoss or "Đã chọn") .. ")"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "mastery" then
            statusTitle = "🔥 Đang cày Thông Thạo (" .. tostring(_G.MasteryWeapon or "Melee") .. ")"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "sea_beast" then
            statusTitle = "🐉 Đang săn Sea Beast"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "bone" then
            statusTitle = "🦴 Đang kiếm Xương"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "fragment" then
            statusTitle = "💎 Đang Raid kiếm Mảnh"
            detail = tostring(RuntimeEnv.HAOTOOL_RAID_STATUS or "")
        elseif mode == "law_raid" then
            statusTitle = "⚡ Đang Raid Law (Order Boss)"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "raid" then
            statusTitle = "⚡ Đang Raid (" .. tostring(_G.RaidChip or "Flame") .. ")"
            detail = tostring(RuntimeEnv.HAOTOOL_RAID_STATUS or "")
        elseif mode == "chest" then
            statusTitle = "💰 Đang nhặt Rương"
        elseif isInRaid and isInRaid() then
            statusTitle = "⚡ Đang trong khu Đột kích"
            detail = tostring(RuntimeEnv.HAOTOOL_RAID_STATUS or "")
        end

        return statusTitle, detail
    end

    local function updateAfkOverlayText()
        if not afkStatsLabel or not afkStatsLabel.Parent then return end
        local statusTitle, detail = Perf.GetActivityInfo()
        if afkStatusLabel and afkStatusLabel.Parent then
            afkStatusLabel.Text = "TRẠNG THÁI: " .. statusTitle
        end
        if afkDetailLabel and afkDetailLabel.Parent then
            afkDetailLabel.Text = (detail ~= "" and detail ~= statusTitle)
                and ("Chi tiết: " .. detail)
                or "Đang chạy ngầm siêu tiết kiệm GPU & Pin..."
        end
        local data = Player:FindFirstChild("Data")
        local frags = data and data:FindFirstChild("Fragments")
        afkStatsLabel.Text = string.format(
            "SEA-%d  |  LV.%d  |  BELI: %s  |  FRAGS: %s\nFPS: %d  |  PING: %dms",
            WorldSea,
            getPlayerLevel(),
            tostring(getPlayerBeli()),
            tostring(frags and frags.Value or 0),
            liveFPS,
            Perf.GetPingMs()
        )
    end

    Perf.Set3DRenderDisabled = function(disabled)
        local off = disabled == true
        _G.Disable3DRender = off
        pcall(function()
            RunService:Set3dRenderingEnabled(not off)
        end)
        if not off then
            destroyAfkOverlay()
            return
        end

        destroyAfkOverlay()
        pcall(function()
            local sg = Instance.new("ScreenGui")
            sg.Name = "HAOTOOL_AFK_Overlay"
            sg.ResetOnSpawn = false
            sg.IgnoreGuiInset = true
            sg.DisplayOrder = 999900
            sg.Parent = getSafeGuiContainer()

            local bg = Instance.new("Frame")
            bg.Size = UDim2.new(1, 0, 1, 0)
            bg.BackgroundColor3 = Color3.fromRGB(5, 10, 8)
            bg.BorderSizePixel = 0
            bg.Parent = sg

            local title = Instance.new("TextLabel")
            title.Size = UDim2.new(1, -40, 0, 38)
            title.Position = UDim2.new(0, 20, 0.18, 0)
            title.BackgroundTransparency = 1
            title.Text = ">_ HAOTOOL // CHẾ ĐỘ AFK SIÊU MƯỢT (3D RENDER OFF)"
            title.TextColor3 = Color3.fromRGB(0, 255, 136)
            title.TextSize = 19
            title.Font = Enum.Font.GothamBold
            title.Parent = bg

            local card = Instance.new("Frame")
            card.Size = UDim2.new(0.86, 0, 0, 148)
            card.AnchorPoint = Vector2.new(0.5, 0)
            card.Position = UDim2.new(0.5, 0, 0.30, 0)
            card.BackgroundColor3 = Color3.fromRGB(8, 22, 17)
            card.BorderSizePixel = 0
            card.Parent = bg
            local cc = Instance.new("UICorner")
            cc.CornerRadius = UDim.new(0, 12)
            cc.Parent = card
            local cs = Instance.new("UIStroke")
            cs.Color = Color3.fromRGB(0, 195, 115)
            cs.Thickness = 1.4
            cs.Transparency = 0.25
            cs.Parent = card

            local statusLbl = Instance.new("TextLabel")
            statusLbl.Size = UDim2.new(1, -24, 0, 34)
            statusLbl.Position = UDim2.new(0, 12, 0, 12)
            statusLbl.BackgroundTransparency = 1
            statusLbl.TextColor3 = Color3.fromRGB(0, 255, 136)
            statusLbl.TextSize = 18
            statusLbl.Font = Enum.Font.GothamBold
            statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
            statusLbl.Parent = card
            afkStatusLabel = statusLbl

            local detailLbl = Instance.new("TextLabel")
            detailLbl.Size = UDim2.new(1, -24, 0, 38)
            detailLbl.Position = UDim2.new(0, 12, 0, 46)
            detailLbl.BackgroundTransparency = 1
            detailLbl.TextColor3 = Color3.fromRGB(125, 238, 255)
            detailLbl.TextSize = 14
            detailLbl.Font = Enum.Font.Gotham
            detailLbl.TextWrapped = true
            detailLbl.TextTruncate = Enum.TextTruncate.AtEnd
            detailLbl.Parent = card
            afkDetailLabel = detailLbl

            local info = Instance.new("TextLabel")
            info.Size = UDim2.new(1, -24, 0, 48)
            info.Position = UDim2.new(0, 12, 0, 90)
            info.BackgroundTransparency = 1
            info.TextColor3 = Color3.fromRGB(200, 255, 230)
            info.TextSize = 14
            info.Font = Enum.Font.RobotoMono
            info.TextWrapped = true
            info.Parent = card
            afkStatsLabel = info

            local wakeBtn = Instance.new("TextButton")
            wakeBtn.Size = UDim2.fromOffset(260, 46)
            wakeBtn.AnchorPoint = Vector2.new(0.5, 0)
            wakeBtn.Position = UDim2.new(0.5, 0, 0.70, 0)
            wakeBtn.BackgroundColor3 = Color3.fromRGB(10, 42, 30)
            wakeBtn.BorderSizePixel = 0
            wakeBtn.Text = "BẬT LẠI MÀN HÌNH 3D"
            wakeBtn.TextColor3 = Color3.fromRGB(0, 255, 136)
            wakeBtn.TextSize = 15
            wakeBtn.Font = Enum.Font.GothamBold
            wakeBtn.Parent = bg
            local wc = Instance.new("UICorner")
            wc.CornerRadius = UDim.new(0, 10)
            wc.Parent = wakeBtn
            local ws = Instance.new("UIStroke")
            ws.Color = Color3.fromRGB(0, 255, 136)
            ws.Thickness = 1.6
            ws.Parent = wakeBtn

            trackConnection(wakeBtn.Activated:Connect(function()
                Perf.Set3DRenderDisabled(false)
                local opt = Fluent and Fluent.Options and Fluent.Options.Disable3DRenderToggle
                if opt and opt.SetValue then pcall(function() opt:SetValue(false) end) end
            end))

            afkOverlayGui = sg
            updateAfkOverlayText()
        end)
    end

    Perf.GetFPS = function()
        return liveFPS
    end

    Perf.GetPingMs = function()
        local ping = 0
        pcall(function()
            local stats = game:GetService("Stats")
            local net = stats and stats:FindFirstChild("Network")
            local ssi = net and net:FindFirstChild("ServerStatsItem")
            local dataPing = ssi and ssi:FindFirstChild("Data Ping")
            if dataPing and dataPing.GetValue then
                ping = math.floor(tonumber(dataPing:GetValue()) or 0)
            end
        end)
        return ping
    end

    Perf.Cleanup = function()
        pcall(function() RunService:Set3dRenderingEnabled(true) end)
        destroyAfkOverlay()
    end

    RuntimeEnv.HAOTOOL_PERF = Perf

    -- Khởi tạo tự động theo cấu hình người dùng ngay khi script chạy
    task.spawn(function()
        task.wait(1.5)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        if _G.AutoClearVFX then ensureVfxHooks() end
        if _G.HideDamageCounter then Perf.SetHideDamageCounter(true) end
        if _G.TargetFPSCap then Perf.ApplyFPSCap(_G.TargetFPSCap) end
        if _G.AutoFPSBoost then Perf.RunBoost(true, true) end
        if _G.Disable3DRender then Perf.Set3DRenderDisabled(true) end
    end)

    -- Cập nhật thông số + trạng thái live trên màn hình AFK mỗi 1.5s khi đang tắt 3D
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(1.5)
            updateAfkOverlayText()
        end
    end)
end

------------------------------------------------------------
-- PHẦN 5: HỆ THỐNG ESP
------------------------------------------------------------

local playerGui = Player:FindFirstChildOfClass("PlayerGui") or Player:WaitForChild("PlayerGui", 15)
local islandParts = {}
local createESP, clearESPKind, clearIslandESP, setIslandESP, clearAllESP, pruneESP
;(function()
local oldESPFolder = findInGuiContainers("HAOTOOL_ESP")
if oldESPFolder then pcall(function() oldESPFolder:Destroy() end) end
for _, obj in ipairs(workspace:GetChildren()) do
    if string.sub(obj.Name, 1, 15) == "HAOTOOL_ISLAND_" then obj:Destroy() end
end

local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "HAOTOOL_ESP"
ESPFolder.Parent = playerGui or getSafeGuiContainer()

-- Dùng strong table (không dùng __mode="k") để Lua GC không bao giờ làm rớt khóa trước khi kịp hủy BillboardGui/Highlight!
local espRegistry = {}
local espSerial = 0

local function destroyESPEntry(target)
    local entry = espRegistry[target]
    if not entry then return end
    if entry.Billboard and entry.Billboard.Parent then pcall(function() entry.Billboard:Destroy() end) end
    if entry.Highlight and entry.Highlight.Parent then pcall(function() entry.Highlight:Destroy() end) end
    espRegistry[target] = nil
end

-- Xóa ESP ngay lập tức (0ms) khi trái hoặc đối tượng bị gỡ khỏi workspace
trackConnection(workspace.ChildRemoved:Connect(function(child)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if espRegistry[child] then
        destroyESPEntry(child)
    end
end))

function createESP(target, kind, color, baseText)
    if not target or not target.Parent then return nil end
    local adornee = target:FindFirstChild("HumanoidRootPart")
        or target:FindFirstChild("Handle")
        or (target:IsA("BasePart") and target)
    if not adornee or not adornee:IsA("BasePart") then return nil end

    local entry = espRegistry[target]
    if not entry then
        espSerial = espSerial + 1
        local highlight = Instance.new("Highlight")
        highlight.Name = "HAOTOOL_HL_" .. espSerial
        highlight.FillTransparency = 0.50
        highlight.OutlineColor = Color3.new(1, 1, 1)
        highlight.OutlineTransparency = 0.10
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Adornee = target
        highlight.Parent = ESPFolder

        local billboard = Instance.new("BillboardGui")
        billboard.Name = "HAOTOOL_BB_" .. espSerial
        billboard.Size = UDim2.new(0, 230, 0, 52)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Adornee = adornee
        billboard.Parent = ESPFolder

        local label = Instance.new("TextLabel")
        label.Name = "Label"
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.AutoLocalize = false
        label.TextStrokeTransparency = 0
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 14
        label.Parent = billboard

        entry = {
            Billboard = billboard,
            Highlight = highlight,
            Adornee = adornee,
            Kind = kind,
        }
        espRegistry[target] = entry
    end

    entry.Kind = kind
    entry.Adornee = adornee
    entry.Billboard.Adornee = adornee
    entry.Highlight.Adornee = target
    entry.Highlight.FillColor = color
    local label = entry.Billboard:FindFirstChild("Label")
    if label then
        local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local distance = rootPart and math.floor((rootPart.Position - adornee.Position).Magnitude) or 0
        label.TextColor3 = color
        label.Text = tostring(baseText) .. "  [" .. distance .. "m]"
    end
    return entry
end

function clearESPKind(kind)
    local targets = {}
    for target, entry in pairs(espRegistry) do
        if entry.Kind == kind then table.insert(targets, target) end
    end
    for _, target in ipairs(targets) do destroyESPEntry(target) end
end

function clearIslandESP()
    for _, part in ipairs(islandParts) do
        if part and part.Parent then part:Destroy() end
    end
    islandParts = {}
    for _, child in ipairs(ESPFolder:GetChildren()) do
        if child:GetAttribute("HAOTOOL_KIND") == "island" then child:Destroy() end
    end
    for _, obj in ipairs(workspace:GetChildren()) do
        if string.sub(obj.Name, 1, 15) == "HAOTOOL_ISLAND_" then obj:Destroy() end
    end
end

function setIslandESP(enabled)
    clearIslandESP()
    if not enabled then return end

    for name, position in pairs(getSeaIslands()) do
        local part = Instance.new("Part")
        part.Name = "HAOTOOL_ISLAND_" .. name
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.Transparency = 1
        part.Position = position
        part.Size = Vector3.new(1, 1, 1)
        part.Parent = workspace
        table.insert(islandParts, part)

        local billboard = Instance.new("BillboardGui")
        billboard.Name = "HAOTOOL_ISLAND_BB"
        billboard:SetAttribute("HAOTOOL_KIND", "island")
        billboard.Size = UDim2.new(0, 220, 0, 36)
        billboard.StudsOffset = Vector3.new(0, 50, 0)
        billboard.AlwaysOnTop = true
        billboard.Adornee = part
        billboard.Parent = ESPFolder

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = "🏝️ " .. name
        label.TextColor3 = Color3.fromRGB(100, 255, 100)
        label.TextStrokeTransparency = 0
        label.Font = Enum.Font.GothamBold
        label.TextSize = 16
        label.Parent = billboard
    end
end

function clearAllESP()
    local targets = {}
    for target in pairs(espRegistry) do table.insert(targets, target) end
    for _, target in ipairs(targets) do destroyESPEntry(target) end
    clearIslandESP()
end

function pruneESP(seen)
    local targets = {}
    local activeGuiSet = {}
    for target, entry in pairs(espRegistry) do
        local targetValid = target ~= nil and target.Parent ~= nil and target:IsDescendantOf(workspace)
        local adorneeValid = entry.Adornee ~= nil and entry.Adornee.Parent ~= nil and entry.Adornee:IsDescendantOf(workspace)
        if not targetValid or not adorneeValid or not seen[target] then
            table.insert(targets, target)
        else
            if entry.Billboard then activeGuiSet[entry.Billboard] = true end
            if entry.Highlight then activeGuiSet[entry.Highlight] = true end
        end
    end
    for _, target in ipairs(targets) do destroyESPEntry(target) end

    -- Dọn sạch mọi BillboardGui / Highlight mồ côi còn sót trong ESPFolder (không bao giờ lưu lại nhãn trái đã biến mất!)
    for _, child in ipairs(ESPFolder:GetChildren()) do
        if child:GetAttribute("HAOTOOL_KIND") ~= "island" and not activeGuiSet[child] then
            pcall(function() child:Destroy() end)
        end
    end
end
end)()
------------------------------------------------------------
-- PHẦN 6: VÒNG LẶP NỀN (BACKGROUND LOOPS)
------------------------------------------------------------

-- ====== LOOP 0: Tự động làm Saber Puzzle ======
local lastFarmStatus = "Chờ bật Auto Farm Level"
local lastFruitStatus = "Chờ bật Auto Nhặt Trái"
local ObsTrainer = {}
;(function()
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local anyQuestOn = _G.AutoSea2Quest or _G.AutoSea3Quest or _G.AutoSaberQuest or _G.AutoElectricV1Quest or _G.AutoSecret3000
        task.wait(anyQuestOn and 0.2 or 0.8)
        if not anyQuestOn then
            -- Ngủ tiết kiệm CPU khi không bật NV tự động nào
        elseif _G.AutoSea2Quest and modeCanMove("sea2") then
            runFeature("Nhiệm vụ qua Biển 2", function()
                if WorldSea ~= 1 then
                    _G.AutoSea2Quest = false
                    stopFarmMovement()
                    return
                end
                if getPlayerLevel() < 700 then
                    lastFarmStatus = "Cần đạt cấp 700 để mở Biển 2 (hiện cấp " .. getPlayerLevel() .. ")"
                    return
                end
                Sea2Quest.Step()
                lastFarmStatus = Sea2Quest.GetStatus()
            end)
        elseif _G.AutoSea3Quest and modeCanMove("sea3") then
            runFeature("Nhiệm vụ qua Biển 3", function()
                if WorldSea ~= 2 then
                    _G.AutoSea3Quest = false
                    stopFarmMovement()
                    return
                end
                if getPlayerLevel() < 1500 then
                    lastFarmStatus = "Cần đạt cấp 1500 để mở Biển 3 (hiện cấp " .. getPlayerLevel() .. ")"
                    return
                end
                Sea3Quest.Step()
                lastFarmStatus = Sea3Quest.GetStatus()
            end)
        elseif _G.AutoSaberQuest and modeCanMove("saber") then
            runFeature("Saber Puzzle", SaberQuest.Step)
        elseif _G.AutoElectricV1Quest and modeCanMove("electric_v1") then
            runFeature("NV Electric V1", function()
                if RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.Step then
                    RuntimeEnv.HAOTOOL_ELECTRIC_V1.Step()
                end
            end)
        elseif _G.AutoSecret3000 and modeCanMove("secret3000") then
            runFeature("Auto NV Level 3000", function()
                if RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.Step then
                    RuntimeEnv.HAOTOOL_SECRET3000.Step()
                    if RuntimeEnv.HAOTOOL_SECRET3000.GetStatus then
                        lastFarmStatus = RuntimeEnv.HAOTOOL_SECRET3000.GetStatus()
                    end
                end
            end)
        end
    end
end)

-- ====== LOOP 1: Auto Farm Level ======
local lastFarmSpotPos = nil
local lastFarmSpotSig = nil
local campRotateIdx = 1
local lastCampSwitchAt = 0
local campEmptySince = 0
local activeBossQuestRef = nil
local bossCooldownUntil = {}
local bossMissingSince = 0
local lastMobEntranceAt = 0
local cachedFlamingoUnlock = nil
local lastFlamingoCheckAt = -math.huge

local function canAttemptBossQuest(bossQuest)
    if not bossQuest then return false end
    if bossQuest.RequiresFlamingo then
        if os.clock() - lastFlamingoCheckAt >= 30 then
            lastFlamingoCheckAt = os.clock()
            local ok, res = safeCommF("GetUnlockables")
            if ok and type(res) == "table" then
                cachedFlamingoUnlock = (res.FlamingoAccess == true)
            end
        end
        if cachedFlamingoUnlock ~= true then
            return false
        end
    end
    return true
end

local function findBossQuestInText(qText)
    if type(qText) ~= "string" or qText == "" then return nil end
    local bossTable = WorldSea == 1 and BossQuestsSea1
        or (WorldSea == 2 and BossQuestsSea2 or BossQuestsSea3)
    for _, bq in ipairs(bossTable) do
        for _, al in ipairs(WorldResolver.GetBossAliases(bq.MobName)) do
            if al ~= "" and qText:find(al, 1, true) then
                return bq
            end
        end
    end
    return nil
end

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeLevel = _G.AutoFarmLevel and modeCanMove("level")
        task.wait(activeLevel and 0.05 or 0.6)

        if activeLevel then
            runFeature("Auto Farm Level", function()
                local level = getPlayerLevel()
                if level >= 2800 and level < 3000 and not RuntimeEnv._notifiedCap2800 then
                    RuntimeEnv._notifiedCap2800 = true
                    notify("🌟 Đã chạm trần Lv 2800!", "Farm thường đã khóa EXP tại 2800. Bật 'Auto NV Level 3000' ở Tab 06 // Nâng Tộc & NV để tự về Biển 1 làm 40 Bí mật lên 3000!", 9)
                end
                if Sea2Quest.ShouldRun(level) then
                    Sea2Quest.Step()
                    lastFarmStatus = Sea2Quest.GetStatus()
                    return
                end
                if Sea3Quest.ShouldRun(level) then
                    Sea3Quest.Step()
                    lastFarmStatus = Sea3Quest.GetStatus()
                    return
                end

                local normalQuest = getQuestData(level)
                local method = _G.FarmMethod or "Quest"
                if not normalQuest then
                    lastFarmStatus = "Không có dữ liệu quest cho cấp " .. level
                    return
                end

                local quest = normalQuest
                if method == "Quest" then
                    -- Cập nhật tiến độ giết quái / thưởng Beli mỗi tick để nhận nhiệm vụ mới NGAY LẬP TỨC khi xong
                    QuestTracker.TrackCombatProgress(activeBossQuestRef or normalQuest)

                    -- Nếu vừa mở script mà người chơi ĐANG có sẵn đúng nhiệm vụ Boss hoặc quái thường trên HUD:
                    if acceptedQuestSignature == nil and hasClassicQuestGuiVisible() then
                        local qText = getActiveQuestText()
                        local matchedBossQ = findBossQuestInText(qText)
                        if matchedBossQ then
                            activeBossQuestRef = matchedBossQ
                            acceptedQuestSignature = questSignature(matchedBossQ)
                            QuestTracker.OnAccepted(matchedBossQ)
                        else
                            local expectedNormalSig = questSignature(normalQuest)
                            local mobNorm = normalizeMobName(normalQuest.MobName)
                            local charR = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                            local nearQuestIsland = charR and (
                                (normalQuest.Travel == "Submerged" and charR.Position.Y < -1000)
                                or (charR.Position - normalQuest.QuestNpc).Magnitude <= 900
                                or (charR.Position - normalQuest.MobPosition).Magnitude <= 900
                            )
                            -- Nếu HUD đang hiển thị Tiếng Việt (VD: "Đánh bại 8 Tín đồ vĩ đạis (0/8)") không chứa tên tiếng Anh của quái khác -> giữ nguyên quest hiện tại, KHÔNG hủy nhầm!
                            local matchesOtherEnglishQuest = false
                            if qText ~= "" and not (mobNorm ~= "" and qText:find(mobNorm, 1, true)) then
                                local qTbl = WorldSea == 1 and QuestsSea1 or (WorldSea == 2 and QuestsSea2 or QuestsSea3)
                                for _, otherQ in ipairs(qTbl) do
                                    local otherNorm = normalizeMobName(otherQ.MobName)
                                    if otherNorm ~= "" and otherNorm ~= mobNorm and qText:find(otherNorm, 1, true) then
                                        matchesOtherEnglishQuest = true
                                        break
                                    end
                                end
                            end
                            if (mobNorm ~= "" and qText:find(mobNorm, 1, true)) or nearQuestIsland or (not matchesOtherEnglishQuest) then
                                acceptedQuestSignature = expectedNormalSig
                                QuestTracker.OnAccepted(normalQuest)
                            end
                        end
                    end

                    local hasQuestNow = hasActiveQuest()
                    if activeBossQuestRef and hasQuestNow and acceptedQuestSignature == questSignature(activeBossQuestRef) then
                        -- Tiếp tục đánh Boss cho xong nhiệm vụ Boss hiện tại
                        quest = activeBossQuestRef
                    elseif hasQuestNow then
                        -- Tiếp tục hoàn thành nhiệm vụ quái thường đang làm dở rồi mới kiểm tra Boss
                        activeBossQuestRef = nil
                        bossMissingSince = 0
                        quest = normalQuest
                    else
                        -- Chưa có / vừa xong nhiệm vụ: nếu vừa xong nhiệm vụ Boss thì chuyển ngay sang nhiệm vụ thường!
                        if activeBossQuestRef then
                            bossCooldownUntil[activeBossQuestRef.MobName] = os.clock() + 25
                            activeBossQuestRef = nil
                        end
                        bossMissingSince = 0

                        -- Nếu có Boss đang xuất hiện ở khoảng cấp hiện tại -> ưu tiên nhận nhiệm vụ Boss để đánh!
                        if _G.AutoFarmBossQuest then
                            local bossQ = getAvailableBossQuest(level, true, bossCooldownUntil, canAttemptBossQuest)
                            if bossQ then
                                quest = bossQ
                                activeBossQuestRef = bossQ
                            end
                        end
                    end

                    local expectedSignature = questSignature(quest)
                    -- Chỉ hủy quest cũ khi thật sự vừa lên cấp sang nhiệm vụ đảo mới (KHÔNG hủy nhiệm vụ Boss đang làm)
                    local needSwitchQuest = (acceptedQuestSignature ~= nil and acceptedQuestSignature ~= expectedSignature)
                        or (hasClassicQuestGuiVisible() and acceptedQuestSignature ~= expectedSignature)
                    if needSwitchQuest and (os.clock() - lastAbandonQuestAt) >= 8 then
                        lastAbandonQuestAt = os.clock()
                        lastFarmStatus = "Đang đổi sang quest mới: "
                            .. tostring(quest.MobName) .. " (" .. expectedSignature .. ")"
                        clearFarmTarget()
                        abandonQuest()
                        acceptedQuestSignature = nil
                        lastFarmSpotPos = nil
                        lastFarmSpotSig = nil
                        task.wait(0.35)
                        return
                    end

                    if not hasActiveQuest() then
                        lastFarmStatus = (quest.IsBoss and "Phát hiện Boss " or "Vừa xong/chưa có nhiệm vụ → đang nhận ")
                            .. tostring(quest.MobName)
                        if not startQuest(quest) then
                            if quest.IsBoss then
                                bossCooldownUntil[quest.MobName] = os.clock() + 20
                                activeBossQuestRef = nil
                            end
                            return
                        end
                    end
                else
                    activeBossQuestRef = nil
                    bossMissingSince = 0
                end

                local currentSig = questSignature(quest)

                if quest.IsBoss and method == "Quest" then
                    local char = Player.Character
                    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
                    -- Với Boss nằm trong phòng riêng (Don Swan / Beautiful Pirate), dùng cổng vào sau khi đã nhận quest
                    if quest.MobEntrance and rootPart and (rootPart.Position - quest.MobPosition).Magnitude > 1200 then
                        if os.clock() - lastMobEntranceAt >= 4 then
                            lastMobEntranceAt = os.clock()
                            safeCommF("requestEntrance", quest.MobEntrance)
                            task.wait(0.8)
                        end
                    end

                    local bossTarget = findBoss(quest.MobName, false)
                    if bossTarget then
                        bossMissingSince = 0
                        lastFarmStatus = "Đang đánh Boss nhiệm vụ: " .. tostring(bossTarget.Name)
                        engageTarget(bossTarget, bossTarget.Name, _G.SelectWeapon)
                        return
                    end

                    -- Boss chưa stream vào Enemies hoặc vừa bị người khác hạ -> bay tới bãi Boss kiểm tra (tối đa 4s)
                    clearFarmTarget()
                    local liveBossPos = WorldResolver.GetLiveBossPos(quest.MobName, quest.MobPosition) or quest.MobPosition
                    local waitLift = math.max(8, tonumber(_G.FarmHeight) or 15)
                    local safeBossWait = quest.MobEntrance
                        and Vector3.new(liveBossPos.X, liveBossPos.Y + waitLift, liveBossPos.Z)
                        or WorldResolver.EnsureSafeAboveWater(liveBossPos, quest.Travel == "Submerged", waitLift)

                    local horizDist = rootPart
                        and Vector3.new(rootPart.Position.X - safeBossWait.X, 0, rootPart.Position.Z - safeBossWait.Z).Magnitude
                        or math.huge
                    local vertDist = rootPart and math.abs(rootPart.Position.Y - safeBossWait.Y) or math.huge

                    if horizDist > 90 or vertDist > 60 then
                        lastFarmStatus = "Đang bay tới Boss " .. tostring(quest.MobName) .. "..."
                        toTarget(CFrame.new(safeBossWait), function()
                            return (not _G.AutoFarmLevel) or (findBoss(quest.MobName, false) ~= nil)
                        end)
                        bossMissingSince = 0
                        return
                    end

                    if bossMissingSince == 0 then
                        bossMissingSince = os.clock()
                    end

                    -- Chờ tối đa 4 giây để Roblox stream Boss vào; nếu vẫn không có Boss -> hủy Boss quest, quay về farm quái thường ngay!
                    if (os.clock() - bossMissingSince) >= 4.0 then
                        bossCooldownUntil[quest.MobName] = os.clock() + 60
                        activeBossQuestRef = nil
                        bossMissingSince = 0
                        lastFarmStatus = "Boss " .. tostring(quest.MobName) .. " chưa xuất hiện → chuyển sang farm quái thường"
                        abandonQuest()
                        acceptedQuestSignature = nil
                        task.wait(0.35)
                        return
                    end

                    holdWaitHover(safeBossWait)
                    lastFarmStatus = "Đang kiểm tra Boss " .. tostring(quest.MobName) .. "..."
                    task.wait(0.2)
                    return
                end

                local isSubmerged = quest.Travel == "Submerged"
                if isSubmerged and method == "Quest" then
                    local charCheck = Player.Character
                    local hrpCheck = charCheck and charCheck:FindFirstChild("HumanoidRootPart")
                    if hrpCheck and hrpCheck.Position.Y > -1000 then
                        lastFarmStatus = "Đang dùng tàu ngầm xuống Submerged Island..."
                        if not ensureQuestArea(quest) then return end
                    end
                end
                local liveNpcAnchor = WorldResolver.LastQuestNpcPos or WorldResolver.GetCompassQuestTargetPos(quest.QuestNpc.Y)
                local liveMobPos, isLiveVerified = WorldResolver.GetLiveMobAnchor(quest.MobName, quest.MobPosition, isSubmerged, quest.Island, liveNpcAnchor)
                liveMobPos = liveMobPos or quest.MobPosition

                local targetMob
                if method == "Nearest" then
                    targetMob = findMob("", true)
                elseif method == "Selected Mob" then
                    targetMob = findMob(_G.SelectedMob, false)
                else
                    targetMob = findMob(quest.MobName, false, liveMobPos) or findMob(quest.MobName, false)
                end

                if not targetMob then
                    if activeFarmTarget ~= nil or farmState == "attacking" then
                        clearFarmTarget()
                    end
                    if method == "Quest" then
                        lastFarmStatus = "Đang kiểm tra bãi quái " .. tostring(quest.MobName) .. "..."
                        if ensureQuestArea(quest) then
                            local char = Player.Character
                            local rootPart = char and char:FindFirstChild("HumanoidRootPart")
                            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                            if not rootPart then return end

                            local waitLift = math.max(8, tonumber(_G.FarmHeight) or 15)
                            -- Nếu khu vực nhiệm vụ có TỪ 2 BÃI QUÁI TRỞ LÊN (VD: Port Town có 2 bãi 4 con) -> tự xoay sang bãi kế tiếp ngay khi dọn sạch bãi hiện tại!
                            local campClusters = WorldResolver.GetMobSpawnClusters(quest.MobName, isSubmerged, liveNpcAnchor or quest.QuestNpc)
                            if #campClusters >= 2 then
                                local now = os.clock()
                                if campEmptySince == 0 then campEmptySince = now end
                                if (now - campEmptySince) >= 0.45 and (now - lastCampSwitchAt) >= 1.4 then
                                    -- Chọn bãi kế tiếp cách vị trí hiện tại >= 95 studs (tránh quay lại đúng bãi vừa dọn xong)
                                    local nextCampPos = nil
                                    for step = 1, #campClusters do
                                        local idx = ((campRotateIdx + step - 1) % #campClusters) + 1
                                        local cand = campClusters[idx]
                                        if Vector3.new(rootPart.Position.X - cand.X, 0, rootPart.Position.Z - cand.Z).Magnitude >= 95 then
                                            campRotateIdx = idx
                                            nextCampPos = cand
                                            break
                                        end
                                    end
                                    if nextCampPos then
                                        lastCampSwitchAt = now
                                        campEmptySince = 0
                                        local safeCamp = WorldResolver.EnsureSafeAboveWater(nextCampPos, isSubmerged, waitLift)
                                        lastFarmStatus = string.format("Chuyển sang bãi %d/%d (%s)...", campRotateIdx, #campClusters, tostring(quest.MobName))
                                        toTarget(CFrame.new(safeCamp), function()
                                            return (not _G.AutoFarmLevel) or (findMob(quest.MobName, false) ~= nil)
                                        end)
                                        return
                                    end
                                end
                            end

                            -- Kiểm tra cả khoảng cách ngang (<= 220) VÀ độ cao (<= 85) để phân biệt tầng NPC (Y=716) với tầng bãi quái (Y=295) trên Đảo Trời!
                            local atLiveFarmSpot = lastFarmSpotPos ~= nil
                                and lastFarmSpotSig == currentSig
                                and Vector3.new(rootPart.Position.X - lastFarmSpotPos.X, 0, rootPart.Position.Z - lastFarmSpotPos.Z).Magnitude <= 220
                                and math.abs(rootPart.Position.Y - lastFarmSpotPos.Y) <= 85

                            if atLiveFarmSpot then
                                lastFarmStatus = "Đứng chờ quái " .. tostring(quest.MobName) .. " hồi sinh..."
                                local isSwimming = humanoid and humanoid:GetState() == Enum.HumanoidStateType.Swimming
                                if farmState ~= "waiting" or isSwimming then
                                    local curPos = rootPart.Position
                                    local holdY = curPos.Y
                                    if (not isSubmerged) and (isSwimming or holdY < 4) then
                                        holdY = math.max(lastFarmSpotPos.Y + waitLift, 18)
                                    end
                                    holdWaitHover(Vector3.new(curPos.X, holdY, curPos.Z))
                                end
                                task.wait(0.15)
                            else
                                -- Nếu chưa có lastFarmSpotPos VÀ chưa đọc được EnemySpawns thật, mà người chơi ĐANG đứng trên đảo nhiệm vụ (trên đất liền) -> đứng chờ tại chỗ cho quái hồi sinh, TUYỆT ĐỐI không bay ra rìa ngoài đảo (<Đại Dương>)!
                                local alreadyOnQuestIsland = (lastFarmSpotPos == nil or lastFarmSpotSig ~= currentSig)
                                    and not isLiveVerified
                                    and Vector3.new(rootPart.Position.X - quest.QuestNpc.X, 0, rootPart.Position.Z - quest.QuestNpc.Z).Magnitude <= 450
                                    and math.abs(rootPart.Position.Y - quest.MobPosition.Y) <= 100
                                    and (not (humanoid and humanoid:GetState() == Enum.HumanoidStateType.Swimming))
                                    and (isSubmerged or WorldResolver.HasSolidGroundBelow(rootPart.Position))

                                if alreadyOnQuestIsland then
                                    if farmState ~= "waiting" then
                                        holdWaitHover(Vector3.new(rootPart.Position.X, rootPart.Position.Y, rootPart.Position.Z))
                                    end
                                    task.wait(0.15)
                                else
                                    -- Ưu tiên bãi quái thật đã từng đánh (lastFarmSpotPos); nếu chưa từng thấy quái thì dùng liveMobPos (tâm cụm EnemySpawns thật!)
                                    local targetSpot = (lastFarmSpotPos and lastFarmSpotSig == currentSig) and lastFarmSpotPos or liveMobPos
                                    local safeWaitPos = WorldResolver.EnsureSafeAboveWater(targetSpot, isSubmerged, waitLift)
                                    local horizDist = Vector3.new(rootPart.Position.X - safeWaitPos.X, 0, rootPart.Position.Z - safeWaitPos.Z).Magnitude
                                    local vertDist = math.abs(rootPart.Position.Y - safeWaitPos.Y)
                                    if horizDist > 25 or vertDist > 30 then
                                        -- Nếu trên đường bay ra bãi mà quái ĐÃ xuất hiện -> dừng ngay giữa đường đánh luôn, không bay vượt quá bãi!
                                        toTarget(CFrame.new(safeWaitPos), function()
                                            return (not _G.AutoFarmLevel) or (findMob(quest.MobName, false, liveMobPos) ~= nil)
                                        end)
                                        if _G.AutoFarmLevel and not findMob(quest.MobName, false, liveMobPos) then
                                            local curR = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                                            holdWaitHover(curR and curR.Position or safeWaitPos)
                                        end
                                    elseif farmState ~= "waiting" then
                                        holdWaitHover(Vector3.new(rootPart.Position.X, math.max(rootPart.Position.Y, safeWaitPos.Y), rootPart.Position.Z))
                                    end
                                    task.wait(0.15)
                                end
                            end
                        end
                    elseif method == "Selected Mob" then
                        lastFarmStatus = "Chưa thấy quái " .. tostring(_G.SelectedMob)
                    else
                        lastFarmStatus = "Chưa thấy quái gần nhân vật"
                    end
                    return
                end

                campEmptySince = 0
                local targetRoot = targetMob:FindFirstChild("HumanoidRootPart")
                if targetRoot and method == "Quest" then
                    -- Chỉ lưu vị trí bãi quái khi quái không bị rơi khỏi rìa Đảo Trời (vận tốc rơi Y ổn định & trên mặt biển)
                    local velY = targetRoot.AssemblyLinearVelocity.Y
                    if math.abs(velY) < 12 and (isSubmerged or targetRoot.Position.Y > 4) then
                        lastFarmSpotPos = targetRoot.Position
                        lastFarmSpotSig = currentSig
                    end
                end

                local bringName = targetMob.Name
                lastFarmStatus = "Đang đánh " .. tostring(targetMob.Name)
                    .. (method == "Quest" and QuestTracker.GetProgressText() or "")
                    .. " • " .. tostring(lastAttackMethod)
                RuntimeEnv.HAOTOOL_FARM_STATUS = lastFarmStatus
                engageTarget(targetMob, bringName, _G.SelectWeapon)
            end)
        else
            if not _G.AutoFarmLevel then
                lastFarmStatus = "Chờ bật Auto Farm Level"
                lastFarmSpotPos = nil
                lastFarmSpotSig = nil
            end
        end
        RuntimeEnv.HAOTOOL_FARM_STATUS = lastFarmStatus
        RuntimeEnv.HAOTOOL_FRUIT_STATUS = lastFruitStatus
    end
end)

-- ====== LOOP 2: Auto Farm Mastery ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeMastery = _G.AutoFarmMastery and modeCanMove("mastery")
        task.wait(activeMastery and 0.05 or 0.7)

        if activeMastery then
            runFeature("Auto Farm Mastery", function()
                local targetMob = findMob("", true)
                if targetMob then
                    engageTarget(targetMob, targetMob.Name, _G.MasteryWeapon)
                else
                    clearFarmTarget()
                end
            end)
        end
    end
end)
-- ====== LOOP 3: Auto Farm Boss ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeBoss = _G.AutoFarmBoss and modeCanMove("boss")
        task.wait(activeBoss and 0.06 or 0.7)

        if activeBoss then
            runFeature("Auto Farm Boss", function()
                local boss = findBoss(_G.SelectedBoss)
                if boss then
                    engageTarget(boss, boss.Name, _G.SelectWeapon)
                    return
                end

                local bossData = getBossData(_G.SelectedBoss)
                clearFarmTarget()
                local liveBossPos = WorldResolver.GetLiveBossPos(_G.SelectedBoss, bossData and bossData.Position)
                if liveBossPos then
                    local safeBossWait = WorldResolver.EnsureSafeAboveWater(liveBossPos, false, 18)
                    local char = Player.Character
                    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
                    local horizDist = rootPart
                        and Vector3.new(rootPart.Position.X - safeBossWait.X, 0, rootPart.Position.Z - safeBossWait.Z).Magnitude
                        or math.huge
                    if horizDist > 65 or (rootPart and rootPart.Position.Y < 12) then
                        toTarget(CFrame.new(safeBossWait))
                    else
                        holdWaitHover(Vector3.new(rootPart.Position.X, math.max(rootPart.Position.Y, safeBossWait.Y), rootPart.Position.Z))
                    end
                    task.wait(0.35)
                end
            end)
        end
    end
end)
-- ====== LOOP 4: Auto Farm Quái Biển & Hải Tặc Biển (Sea Beast / Terrorshark / Shark / Piranha / Pirate Brigade) ======
local lastSeaBeastWarning = 0
local lastSeaBeastSkillHint = 0
task.spawn(function()
    local SEA_ENEMY_KEYWORDS = {
        "terrorshark", "terror shark", "piranha", "shark", "fish crew",
        "haunted crew", "piratebrigade", "pirate brigade", "pirategrandbrigade",
        "ghost ship", "ghostship", "leviathan",
    }
    local function findSeaEventTarget()
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local myPos = myRoot and myRoot.Position or nil

        -- 1. Quét Sea Beast trong workspace.SeaBeasts & workspace
        local sbFolder = workspace:FindFirstChild("SeaBeasts")
        local sbSources = sbFolder and {sbFolder, workspace} or {workspace}
        for _, container in ipairs(sbSources) do
            for _, obj in ipairs(container:GetChildren()) do
                if obj:IsA("Model") then
                    local lowerName = string.lower(obj.Name)
                    if lowerName:find("seabeast", 1, true) or lowerName:find("sea beast", 1, true) then
                        local hum = obj:FindFirstChildOfClass("Humanoid")
                        local healthVal = obj:FindFirstChild("Health")
                        local alive = (hum and hum.Health > 0) or (healthVal and healthVal:IsA("NumberValue") and healthVal.Value > 0)
                        local rootPart = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                        if alive and rootPart then
                            return obj, rootPart, true
                        end
                    end
                end
            end
        end

        -- 2. Quét Terrorshark / Shark / Piranha / Hải tặc tàu biển trong workspace.Enemies & workspace.Boats
        local bestMob, bestRoot, bestDist = nil, nil, math.huge
        local enemiesF = workspace:FindFirstChild("Enemies")
        local boatsF = workspace:FindFirstChild("Boats")
        for _, container in ipairs({enemiesF, boatsF}) do
            if container then
                for _, obj in ipairs(container:GetChildren()) do
                    if obj:IsA("Model") then
                        local lowerName = string.lower(obj.Name)
                        local matched = false
                        for _, kw in ipairs(SEA_ENEMY_KEYWORDS) do
                            if lowerName:find(kw, 1, true) then
                                matched = true
                                break
                            end
                        end
                        if matched then
                            local hum = obj:FindFirstChildOfClass("Humanoid")
                            local rootPart = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                            if hum and hum.Health > 0 and rootPart then
                                local d = myPos and (rootPart.Position - myPos).Magnitude or 0
                                if d < bestDist then
                                    bestDist = d
                                    bestMob = obj
                                    bestRoot = rootPart
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestMob, bestRoot, false
    end

    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeSB = _G.AutoFarmSeaBeast and modeCanMove("sea_beast")
        task.wait(activeSB and 0.08 or 0.7)

        if activeSB then
            runFeature("Auto Sea Beast", function()
                if WorldSea == 1 then
                    if os.clock() - lastSeaBeastWarning >= 15 then
                        lastSeaBeastWarning = os.clock()
                        notify("Quái biển", "Quái biển & Hải tặc biển chỉ xuất hiện tại Biển 2 và Biển 3.", 5)
                    end
                    return
                end
                local target, targetRoot, isSeaBeast = findSeaEventTarget()
                if target and targetRoot then
                    if isSeaBeast and not _G.AutoSkill and (os.clock() - lastSeaBeastSkillHint) >= 20 then
                        lastSeaBeastSkillHint = os.clock()
                        notify("🐉 Gặp Sea Beast", "Sea Beast chỉ nhận sát thương từ Kỹ năng (Z/X/C/V) — hãy bật 'Tự dùng kỹ năng' trong tab Chiến đấu!", 6)
                    end
                    engageTarget(target, target.Name, _G.SelectWeapon, false)
                    return
                end
                clearFarmTarget()
            end)
        end
    end
end)

-- ====== LOOP 6: Auto Farm Factory Sea 2 ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeFactory = _G.AutoFactory and modeCanMove("factory")
        task.wait(activeFactory and 0.08 or 0.8)
        if activeFactory then
            runFeature("Auto Factory", function()
                if WorldSea ~= 2 then
                    notify("Auto Factory", "Chỉ hoạt động tại Biển 2 (Kingdom of Rose).", 4)
                    _G.AutoFactory = false
                    stopFarmMovement()
                    return
                end
                FactoryModule.Step()
            end)
        end
    end
end)

-- Chống xung đột giữa các Auto: hủy sạch chuyến bay / khóa mục tiêu cũ ngay lập tức khi đổi chế độ (kể cả đang bay `moving`!).
local supervisedMovementMode = nil
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(0.15)
        local mode = getActiveMovementMode(true)
        if mode ~= supervisedMovementMode then
            if supervisedMovementMode ~= nil and mode ~= "manual"
                and (farmState == "attacking" or farmState == "waiting" or farmState == "moving" or activeFarmTarget) then
                stopFarmMovement()
            end
            supervisedMovementMode = mode
        elseif mode == nil and (farmState ~= "idle" or activeFarmTarget or currentTween) then
            stopFarmMovement()
        end
    end
end)
-- ====== LOOP 0: Tự động cập nhật WorldSea khi chuyển vùng / load map (15s/lần, tránh quét thừa mỗi giây) ======
task.spawn(function()
    task.wait(3)
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local detectedSea = detectWorldSea()
        if detectedSea and detectedSea ~= WorldSea then
            WorldSea = detectedSea
            pcall(function()
                local win = RuntimeEnv.HAOTOOL_WINDOW
                if win and type(win.SetSubTitle) == "function" then
                    win:SetSubTitle("v" .. RequestedScriptVersion .. "  •  SEA-" .. WorldSea .. "  •  [BLOX FRUITS TERMINAL]")
                end
            end)
        end
        task.wait(15)
    end
end)

-- ====== Tự động kiểm tra bản cập nhật từ Git khi khởi động ======
task.spawn(function()
    task.wait(3)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken and _G.AutoUpdateFromGit then
        pcall(function()
            GitUpdateModule.Check(false)
        end)
    end
end)

-- ====== Tự động quét Admin / Staff trong server định kỳ ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(2)
        if _G.AutoHopAdmin then
            pcall(function()
                AdminDetectorModule.Check()
            end)
        end
    end
end)

-- ====== LOOP 5: Duy trì Haki / Observation ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(1.8)
        if _G.AutoHaki or _G.AutoKen or _G.AutoObsV2 then
            checkHaki()
        end
    end
end)

-- ====== LOOP 5B: Tự động luyện Haki Quan Sát (Auto Train Observation — Bait + Recharge an toàn) ======
do
    local obsStatus = "Chờ bật Tự động luyện Haki Quan Sát"
    local obsPhase = "approach"
    local rechargeUntil = 0
    local rechargeAnchor = nil
    local baitStartAt = 0
    local lastObsHp = 0
    local sawObsActive = false
    local lastKenRefreshAt = 0
    local lastPortalAt = 0
    local obsCycles = 0
    local ignoredObsMobs = setmetatable({}, {__mode = "k"})
    local lastStageNotify = ""

    local function setObsStatus(msg, stageKey)
        obsStatus = tostring(msg or obsStatus)
        lastFarmStatus = obsStatus
        if stageKey and stageKey ~= lastStageNotify then
            lastStageNotify = stageKey
            notify("👁️ Luyện Haki Quan Sát", obsStatus, 5)
        end
    end

    local function pickObsTrainingSpot()
        local level = getPlayerLevel()
        if WorldSea == 1 then
            -- Shanda (Upper Skylands, Lv 475) có Buso Haki (đánh xuyên Logia) & sát thương thấp — bãi luyện Haki Quan Sát chuẩn nhất Biển 1!
            if level >= 425 then
                return {
                    MobName = "Shanda",
                    Island = "Upper Skylands (Đảo Trời 2)",
                    MobPosition = Vector3.new(-7678.490, 5566.404, -497.216),
                    Entrance = Vector3.new(-7894.618, 5547.142, -380.291),
                }
            end
            local q = getQuestData(level)
            if q then return q end
            return {
                MobName = "Military Soldier",
                Island = "Magma Village",
                MobPosition = Vector3.new(-5411.165, 20.0, 8454.293),
            }
        elseif WorldSea == 2 then
            if level >= 1400 then
                return {
                    MobName = "Sea Soldier",
                    Island = "Forgotten Island",
                    MobPosition = Vector3.new(-3185.510, 58.789, -9663.635),
                }
            elseif level <= 850 then
                return {
                    MobName = "Swan Pirate",
                    Island = "Kingdom of Rose",
                    MobPosition = Vector3.new(1065.367, 137.640, 1324.380),
                }
            end
            local q = getQuestData(level)
            if q then return q end
            return {
                MobName = "Swan Pirate",
                Island = "Kingdom of Rose",
                MobPosition = Vector3.new(1065.367, 137.640, 1324.380),
            }
        else
            if level >= 1800 then
                return {
                    MobName = "Forest Pirate",
                    Island = "Floating Turtle",
                    MobPosition = Vector3.new(-13225.021, 428.194, -7753.467),
                }
            end
            local q = getQuestData(level)
            if q then return q end
            return {
                MobName = "Forest Pirate",
                Island = "Floating Turtle",
                MobPosition = Vector3.new(-13225.021, 428.194, -7753.467),
            }
        end
    end

    local function findObsTrainingMob(mobName, anchorPos)
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return nil end
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local refPos = myRoot and myRoot.Position or anchorPos
        local now = os.clock()
        local bestMob, bestScore = nil, math.huge
        local wantedNorm = normalizeMobName(mobName)

        for _, mob in ipairs(enemies:GetChildren()) do
            if mob:IsA("Model") and not getBossData(mob.Name) then
                local ignoreUntil = ignoredObsMobs[mob]
                if not ignoreUntil or now >= ignoreUntil then
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    local hrp = mob:FindFirstChild("HumanoidRootPart")
                    if hum and hum.Health > 0 and hrp and mobNameMatches(mob.Name, wantedNorm) then
                        local dist = refPos and (hrp.Position - refPos).Magnitude or 0
                        -- Ưu tiên quái có Buso Haki để xuyên Logia
                        local busoBonus = mob:FindFirstChild("HasBuso") and -120 or 0
                        local score = dist + busoBonus
                        if score < bestScore then
                            bestScore = score
                            bestMob = mob
                        end
                    end
                end
            end
        end
        return bestMob
    end

    ObsTrainer.Reset = function()
        obsPhase = "approach"
        rechargeUntil = 0
        rechargeAnchor = nil
        baitStartAt = 0
        lastObsHp = 0
        sawObsActive = false
        lastKenRefreshAt = 0
        lastStageNotify = ""
        obsStatus = _G.AutoFarmObs and "Đang chuẩn bị bay tới bãi luyện Haki Quan Sát..." or "Đã dừng luyện Haki Quan Sát"
    end

    ObsTrainer.GetStatus = function()
        return obsStatus
    end

    ObsTrainer.CheckExp = function()
        local ok, res = safeCommF("KenTalk", "Start")
        local serverText = (ok and res ~= nil) and tostring(res) or "Không đọc được phản hồi từ KenTalk"
        return obsStatus .. "\n[KenTalk]: " .. serverText
    end

    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local activeObs = _G.AutoFarmObs and modeCanMove("obs")
            task.wait(activeObs and 0.15 or 0.8)
            if not _G.AutoFarmObs then
                if obsPhase ~= "approach" then
                    obsPhase = "approach"
                    rechargeAnchor = nil
                end
            elseif activeObs then
                runFeature("Luyện Haki Quan Sát", function()
                    local char = Player.Character
                    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
                    if not humanoid or humanoid.Health <= 0 or not rootPart then
                        obsPhase = "approach"
                        lastObsHp = 0
                        sawObsActive = false
                        return
                    end

                    local now = os.clock()
                    local curHp = humanoid.Health
                    local maxHp = math.max(1, humanoid.MaxHealth)
                    local hpRatio = curHp / maxHp

                    -- PHA 2: Đang bay cao hồi né & hồi máu an toàn
                    if obsPhase == "recharge" then
                        if rechargeAnchor then
                            local safeSky = WorldResolver.EnsureSafeAboveWater(rechargeAnchor, false, 65)
                            local dist = (rootPart.Position - safeSky).Magnitude
                            if dist > 25 then
                                toTarget(CFrame.new(safeSky), function() return not _G.AutoFarmObs end)
                            else
                                holdWaitHover(safeSky)
                            end
                        end
                        local rem = math.max(0, math.ceil(rechargeUntil - now))
                        obsStatus = "Đang hồi né trên cao (" .. rem .. "s | HP " .. math.floor(hpRatio * 100) .. "% | Xong " .. obsCycles .. " lượt)"
                        lastFarmStatus = obsStatus
                        if now >= rechargeUntil and hpRatio >= 0.85 then
                            activateObservation(true)
                            obsPhase = "bait"
                            baitStartAt = now
                            lastObsHp = humanoid.Health
                            sawObsActive = isObservationActive()
                            lastKenRefreshAt = now
                        end
                        return
                    end

                    -- PHA 1: Chọn bãi quái chuẩn & tiếp cận quái
                    local spot = pickObsTrainingSpot()
                    local isSub = spot.Travel == "Submerged"
                    local liveAnchor = WorldResolver.GetLiveMobAnchor(spot.MobName, spot.MobPosition, isSub, spot.Island) or spot.MobPosition
                    local mob = findObsTrainingMob(spot.MobName, liveAnchor)

                    if not mob then
                        -- Dùng cổng dịch chuyển Upper Skylands nếu ở xa
                        if spot.Entrance and (rootPart.Position - liveAnchor).Magnitude > 1100 and (now - lastPortalAt) >= 4 then
                            lastPortalAt = now
                            safeCommF("requestEntrance", spot.Entrance)
                            task.wait(0.8)
                        end
                        local safeWait = WorldResolver.EnsureSafeAboveWater(liveAnchor, isSub, 18)
                        local dist = (rootPart.Position - safeWait).Magnitude
                        setObsStatus("Đang bay tới bãi " .. tostring(spot.MobName) .. " (" .. tostring(spot.Island or "Sea " .. WorldSea) .. ")", "travel_" .. tostring(spot.MobName))
                        if dist > 30 then
                            toTarget(CFrame.new(safeWait), function()
                                return (not _G.AutoFarmObs) or (findObsTrainingMob(spot.MobName, liveAnchor) ~= nil)
                            end)
                        else
                            holdWaitHover(safeWait)
                        end
                        return
                    end

                    local mobHRP = mob:FindFirstChild("HumanoidRootPart")
                    if not mobHRP then return end

                    -- Đảm bảo Haki Quan Sát đã bật khi vào tầm đánh
                    if obsPhase ~= "bait" then
                        obsPhase = "bait"
                        baitStartAt = now
                        lastObsHp = curHp
                        activateObservation(true)
                        task.wait(0.15)
                        sawObsActive = isObservationActive()
                        lastKenRefreshAt = now
                    else
                        if isObservationActive() then
                            sawObsActive = true
                        elseif (not sawObsActive) and (now - lastKenRefreshAt >= 3.0) then
                            activateObservation(true)
                            lastKenRefreshAt = now
                        end
                    end

                    -- Phát hiện hết lượt né (mất máu thật / tụt HP < 72% / Ken bị vỡ) -> Bay lên cao hồi né ngay lập tức!
                    local tookDamage = (lastObsHp > 0 and curHp < lastObsHp - 1.5)
                    local kenBroke = sawObsActive and (not isObservationActive()) and (now - baitStartAt >= 1.8)
                    if tookDamage or hpRatio < 0.72 or kenBroke then
                        obsCycles = obsCycles + 1
                        obsPhase = "recharge"
                        rechargeUntil = now + 16
                        rechargeAnchor = Vector3.new(mobHRP.Position.X, math.max(mobHRP.Position.Y + 65, 85), mobHRP.Position.Z)
                        clearFarmTarget()
                        local safeSky = WorldResolver.EnsureSafeAboveWater(rechargeAnchor, false, 65)
                        setObsStatus("Hết né (Lượt #" .. obsCycles .. ") → bay cao hồi 16s", "recharge_" .. tostring(obsCycles))
                        toTarget(CFrame.new(safeSky), function() return not _G.AutoFarmObs end)
                        if _G.AutoFarmObs then holdWaitHover(safeSky) end
                        return
                    end

                    if curHp > lastObsHp then lastObsHp = curHp end

                    -- Đứng ngay trước mặt quái (cự ly cận chiến 3.5 studs, KHÔNG đánh) để quái chém liên tục vào Haki Quan Sát
                    local flatDelta = Vector3.new(rootPart.Position.X - mobHRP.Position.X, 0, rootPart.Position.Z - mobHRP.Position.Z)
                    local dir = flatDelta.Magnitude > 0.5 and flatDelta.Unit or Vector3.new(0, 0, 1)
                    local baitPos = mobHRP.Position + dir * 3.5 + Vector3.new(0, 0.5, 0)
                    local distToMob = (rootPart.Position - mobHRP.Position).Magnitude

                    if distToMob > 40 then
                        toTarget(CFrame.new(baitPos), function()
                            return (not _G.AutoFarmObs) or ((rootPart.Position - mobHRP.Position).Magnitude <= 14)
                        end)
                        lastObsHp = humanoid.Health
                        baitStartAt = os.clock()
                    else
                        holdWaitHover(baitPos)
                    end

                    -- Chống kẹt: nếu đứng quá 22 giây mà quái không hề đánh vỡ Ken (VD: bị kẹt địa hình hoặc Logia chặn), đổi sang con quái khác
                    if now - baitStartAt >= 22 then
                        ignoredObsMobs[mob] = now + 20
                        baitStartAt = now
                        lastObsHp = curHp
                        activateObservation(true)
                        return
                    end

                    setObsStatus("Đang dụ đòn luyện Haki Quan Sát: " .. mob.Name .. " (Lượt #" .. (obsCycles + 1) .. ")", "bait_" .. mob.Name)
                end)
            end
        end
    end)
end

-- ====== LOOP 6: Auto Farm Bone ======
local BoneMobNames = {
    ["reborn skeleton"] = true,
    ["living zombie"] = true,
    ["demonic soul"] = true,
    ["posessed mummy"] = true,
    ["evil wraith"] = true,
}
local lastBoneWarning = 0

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeBone = _G.AutoFarmBone and modeCanMove("bone")
        task.wait(activeBone and 0.08 or 0.7)
        if activeBone then
            runFeature("Auto Farm Bone", function()
                if WorldSea ~= 3 then
                    if os.clock() - lastBoneWarning >= 12 then
                        lastBoneWarning = os.clock()
                        notify("Kiếm Xương", "Chỉ kiếm Xương ổn định tại Lâu đài ma ở Biển 3.", 5)
                    end
                    return
                end

                local target = nil
                local nearest = math.huge
                local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                local enemies = workspace:FindFirstChild("Enemies")
                if enemies then
                    for _, mob in ipairs(enemies:GetChildren()) do
                        local humanoid = mob:FindFirstChildOfClass("Humanoid")
                        local mobRoot = mob:FindFirstChild("HumanoidRootPart")
                        if BoneMobNames[normalizeMobName(mob.Name)] and humanoid
                            and humanoid.Health > 0 and mobRoot then
                            local distance = rootPart and (mobRoot.Position - rootPart.Position).Magnitude or 0
                            if distance < nearest then
                                nearest = distance
                                target = mob
                            end
                        end
                    end
                end

                if target then
                    engageTarget(target, target.Name, _G.SelectWeapon)
                else
                    clearFarmTarget()
                    toTarget(CFrame.new(IslandsSea3["Haunted Castle"]))
                end
            end)
        end
    end
end)

-- ====== LOOP 7: Auto Fruit Finder & Collector ======
local announcedFruits = setmetatable({}, {__mode = "k"})
local fruitFailCounts = setmetatable({}, {__mode = "k"})
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local fruitActive = _G.AutoFruitFinder or _G.AutoCollectFruit
        task.wait(fruitActive and 0.55 or 1.5)

        if not _G.AutoCollectFruit then activeFruitTarget = nil end
        if fruitActive then
            runFeature("Theo dõi trái", function()
                local fruits = getSpawnedFruits(false)
                local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                lastFruitStatus = #fruits > 0 and ("Tìm thấy " .. #fruits .. " trái") or "Không có trái trên bản đồ"

                if _G.AutoFruitFinder then
                    for _, fruit in ipairs(fruits) do
                        if not announcedFruits[fruit] then
                            announcedFruits[fruit] = true
                            local handle = getFruitHandle(fruit)
                            local distance = rootPart and handle
                                and math.floor((handle.Position - rootPart.Position).Magnitude) or 0
                            notify("🍎 Phát hiện trái", fruit.Name .. " [" .. distance .. "m]", 6)
                        end
                    end
                end

                if _G.AutoCollectFruit then
                    local fruit = findNearestFruit()
                    if activeFruitTarget ~= fruit then
                        activeFruitTarget = fruit
                        RuntimeEnv._modeCacheAt = 0
                    end
                    local handle = getFruitHandle(fruit)
                    if fruit and handle and modeCanMove("fruit") then
                        lastFruitStatus = "Đang nhặt " .. fruit.Name
                        local arrived = moveToFruitSafely(fruit, false, function(status)
                            lastFruitStatus = status
                        end)
                        local pickedUp = false
                        if arrived then
                            task.wait(0.1)
                            pickedUp = touchFruit(fruit)
                        end
                        if pickedUp or not fruit.Parent or not getFruitHandle(fruit) then
                            activeFruitTarget = nil
                            RuntimeEnv._modeCacheAt = 0
                            lastFruitStatus = "Đã nhặt " .. fruit.Name
                            notify("🍎 Đã nhặt trái", fruit.Name, 5)
                            if dismissFruitPromptDialog then dismissFruitPromptDialog() end
                            if (_G.AutoStoreFruit or _G.AutoCollectFruit) and FruitStorage and FruitStorage.StoreNow then
                                task.delay(0.25, function()
                                    if dismissFruitPromptDialog then dismissFruitPromptDialog() end
                                    FruitStorage.StoreNow(false)
                                end)
                                task.delay(1.1, function()
                                    if dismissFruitPromptDialog then dismissFruitPromptDialog() end
                                    FruitStorage.StoreNow(false)
                                end)
                            end
                        else
                            local fails = (fruitFailCounts[fruit] or 0) + 1
                            fruitFailCounts[fruit] = fails
                            if fails >= 3 then
                                ignoredFruits[fruit] = true
                                activeFruitTarget = nil
                                RuntimeEnv._modeCacheAt = 0
                                lastFruitStatus = "Bỏ qua trái không nhặt được: " .. fruit.Name
                            else
                                lastFruitStatus = "Đang thử nhặt lại " .. fruit.Name .. " (" .. fails .. "/3)"
                            end
                        end
                    elseif not fruit then
                        if activeFruitTarget ~= nil then
                            activeFruitTarget = nil
                            RuntimeEnv._modeCacheAt = 0
                        end
                    end
                end
            end)
        end
    end
end)
-- ====== LOOP 8: Auto Raid / Farm Fragment ======
task.spawn(function()
    local wasInRaid = false
    local raidEmptySince = 0
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local movementMode = getActiveMovementMode()
        local wantsStart = (_G.AutoFarmFragment and movementMode == "fragment")
            or (_G.AutoRaid and (movementMode == nil or movementMode == "raid"))
        local wantsCombat = (_G.AutoRaidFarm and (movementMode == "raid" or movementMode == nil))
            or (_G.AutoFarmFragment and movementMode == "fragment")
        local activeNow = wantsStart or wantsCombat
        task.wait((activeNow and wantsCombat) and 0.05 or 0.5)

        if activeNow then
            runFeature("Auto Raid", function()
                local inRaidNow = isInRaid()
                if wasInRaid and not inRaidNow then
                    -- Vừa kết thúc lượt Đột kích trước (xong Đảo 5 hoặc hồi sinh về đảo chính): dọn sạch trạng thái bay/khóa mục tiêu để bắt đầu lượt mới mượt mà!
                    wasInRaid = false
                    raidEmptySince = 0
                    clearFarmTarget()
                    stopFarmMovement()
                    RuntimeEnv.HAOTOOL_RAID_STATUS = "Hoàn thành Đột kích — đang chuẩn bị lượt kế tiếp..."
                    if _G.AutoAwakening then
                        pcall(function()
                            safeCommF("Awakener", "Check")
                            safeCommF("Awakener", "Awaken")
                        end)
                    end
                    task.wait(2.2)
                    if type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
                        RuntimeEnv.HAOTOOL_RESET_RAID_FN()
                    end
                    return
                end

                if not inRaidNow then
                    raidEmptySince = 0
                    if wantsStart then
                        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang chuẩn bị chip & vào Raid " .. tostring(_G.RaidChip or "")
                        startSelectedRaid(false)
                    else
                        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang chờ Raid bắt đầu..."
                    end
                    return
                end

                wasInRaid = true
                if wantsCombat then
                    local targetMob = (type(RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN) == "function" and RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN())
                        or nil
                    if targetMob then
                        raidEmptySince = 0
                        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang đánh " .. tostring(targetMob.Name)
                        engageTarget(targetMob, targetMob.Name, _G.SelectWeapon)
                    else
                        clearFarmTarget()
                        local now = os.clock()
                        if raidEmptySince == 0 then raidEmptySince = now end
                        local emptySec = now - raidEmptySince
                        local nextIslandCF, nextIdx = nil, nil
                        if getNextRaidIslandCFrame then
                            nextIslandCF, nextIdx = getNextRaidIslandCFrame(emptySec)
                        end
                        if nextIslandCF then
                            RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang bay tới Đảo " .. tostring(nextIdx or "?") .. " trong Raid..."
                            local safeRaidPos = nextIslandCF.Position + Vector3.new(0, 48, 0)
                            local char = Player.Character
                            local hrp = char and char:FindFirstChild("HumanoidRootPart")
                            if not hrp or (hrp.Position - safeRaidPos).Magnitude > 55 then
                                toTarget(CFrame.new(safeRaidPos), function()
                                    local mobFound = type(RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN) == "function" and RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN() ~= nil
                                    return (not isInRaid()) or mobFound
                                end)
                                raidEmptySince = os.clock()
                            else
                                holdWaitHover(safeRaidPos)
                            end
                        end
                    end
                end
            end)
        else
            wasInRaid = false
            raidEmptySince = 0
        end
    end
end)

-- ====== LOOP 8B: Auto Raid Law (Order Boss — Sea 2 Hot & Cold) ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if _G.AutoLawRaid and modeCanMove("law_raid") then
            runFeature("Auto Raid Law (Order)", function()
                if stepLawRaid then stepLawRaid(false) end
            end)
            task.wait(0.08)
        else
            task.wait(0.6)
        end
    end
end)

-- ====== LOOP 9: Auto Awakening ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(5)
        if _G.AutoAwakening then
            runFeature("Auto Awakening", function()
                safeCommF("Awakener", "Check")
                safeCommF("Awakener", "Awaken")
            end)
        end
    end
end)
end)()

-- ====== HỆ THỐNG AUTO SỰ KIỆN (WORLD EVENTS + SEASONAL/HOLIDAY EVENTS) ======
;(function()
    local CASTLE_SEA_POS = Vector3.new(-5540, 314, -2800)
    local CAKE_LAND_POS = Vector3.new(-2020, 70, -12100)
    local DARKBEARD_POS = Vector3.new(3876, 28, -3820)
    local CURSED_SHIP_ENTRANCE = Vector3.new(923.212, 126.976, 32852.832)
    local CURSED_CAPTAIN_POS = Vector3.new(917, 181, 33422)
    local ELITE_NAMES = {"Diablo", "Deandre", "Urban"}
    local CAKE_MOB_NAMES = {"Cookie Crafter", "Cake Guard", "Baking Staff", "Head Baker"}
    local EVENT_BOSS_NAMES = {
        "rip_indra True Form", "rip_indra", "Dough King", "Cake Prince",
        "Darkbeard", "Cursed Captain", "Order", "Soul Reaper",
        "Tyrant of the Skies", "The Great Pumpkin", "Hellfire", "Unbound Werewolf"
    }
    local HOLIDAY_ITEM_KEYWORDS = {
        "gift", "present", "christmas", "holiday", "candy", "easter", "egg", "pumpkin"
    }
    local HOLIDAY_MOB_KEYWORDS = {
        "elf", "snowman", "santa", "grinch", "pumpkin", "reindeer", "krampus", "holiday"
    }

    local lastEventScanAt = 0
    local cachedEventSummary = "Đang quét sự kiện trong máy chủ..."
    local notifiedEvents = {}
    local activeHolidayTarget = nil
    local activeMagnetMob = nil
    local activeAwakenedBoss = nil
    local activeDarkbeard = nil
    local activeCursedCaptain = nil
    local activeEventBoss = nil
    local activePirateMob = nil
    local activeEliteBoss = nil
    local pirateRaidActiveUntil = 0
    local pirateCastleArrivedAt = 0
    local lastPirateMobSeenAt = 0
    local lastEliteQuestAt = 0
    local lastEliteAbandonAt = 0
    local lastCursedShipEntranceAt = 0
    local torchDropNotified = false

    local function checkPirateRaidAnnouncementText(rawText)
        if WorldSea ~= 3 or type(rawText) ~= "string" or #rawText < 6 then return end
        local low = string.lower(rawText)
        local isStart = (low:find("pirates have been spotted", 1, true) ~= nil)
            or (low:find("approaching the castle", 1, true) ~= nil)
            or (low:find("pirate raid", 1, true) ~= nil and not low:find("defeat", 1, true))
            or ((low:find("hải tặc", 1, true) or low:find("cướp biển", 1, true))
                and (low:find("lâu đài", 1, true) or low:find("castle", 1, true) or low:find("tiến tới", 1, true) or low:find("tấn công", 1, true)))
        if isStart then
            pirateRaidActiveUntil = os.clock() + 300
            lastPirateMobSeenAt = os.clock()
            pirateCastleArrivedAt = 0
            if _G.EventNotifier then
                notify("🏴‍☠️ Pirate Raid bắt đầu!", "Hải tặc đang tấn công Castle on the Sea! Đang tự bay về dọn đợt...", 6)
            end
            return
        end
        local isEnd = (low:find("good job", 1, true) ~= nil and low:find("castle", 1, true) ~= nil)
            or (low:find("pirates have been defeated", 1, true) ~= nil)
            or (low:find("đã bị đánh bại", 1, true) ~= nil and (low:find("hải tặc", 1, true) or low:find("lâu đài", 1, true)))
        if isEnd and pirateRaidActiveUntil > os.clock() then
            pirateRaidActiveUntil = os.clock() + 6
        end
    end

    -- Lắng nghe thông báo Pirate Raid từ mọi đảo tại Sea 3 (khắc phục StreamingEnabled không thấy quái ở xa!)
    task.spawn(function()
        task.wait(1)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            local notifGui = pg and pg:FindFirstChild("Notifications")
            if notifGui then
                trackConnection(notifGui.DescendantAdded:Connect(function(desc)
                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
                    if desc:IsA("TextLabel") then
                        task.defer(function()
                            if desc and desc.Parent then
                                checkPirateRaidAnnouncementText(desc.Text)
                            end
                        end)
                    end
                end))
            end
        end)
        pcall(function()
            local tcs = game:GetService("TextChatService")
            if tcs and tcs.MessageReceived then
                trackConnection(tcs.MessageReceived:Connect(function(msg)
                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
                    if msg and msg.Text then
                        checkPirateRaidAnnouncementText(msg.Text)
                    end
                end))
            end
        end)
    end)

    local function isAliveMob(mob)
        if not mob or not mob.Parent then return false end
        local hum = mob:FindFirstChildOfClass("Humanoid")
        local root = mob:FindFirstChild("HumanoidRootPart")
        if not hum or hum.Health <= 0 or not root then return false end
        local okSt, st = pcall(function() return hum:GetState() end)
        if okSt and st == Enum.HumanoidStateType.Dead then return false end
        return true
    end

    local function formatClockShort(seconds)
        local s = math.max(0, math.floor(tonumber(seconds) or 0))
        local m = math.floor(s / 60)
        local r = s % 60
        return string.format("%02d:%02d", m, r)
    end

    -- Magnet Event (Update 30): diễn ra đầu mỗi giờ (XX:00 -> XX:10)
    local function getMagnetEventClock()
        local ok, t = pcall(os.date, "!*t")
        if not ok or type(t) ~= "table" then return false, 0 end
        local min = tonumber(t.min) or 0
        local sec = tonumber(t.sec) or 0
        if min < 10 then
            return true, (10 - min) * 60 - sec
        end
        return false, (60 - min) * 60 - sec
    end

    local function isMagnetizedMob(mob)
        if not mob or not mob.Parent then return false, false end
        local lowName = string.lower(tostring(mob.Name or ""))
        if string.find(lowName, "overcharged", 1, true) then
            return true, true
        end
        if string.find(lowName, "magnet", 1, true) then
            return true, false
        end
        local okAttr, attrs = pcall(function() return mob:GetAttributes() end)
        if okAttr and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                local lk = string.lower(tostring(k))
                local lv = string.lower(tostring(v))
                if (string.find(lk, "magnet", 1, true) or string.find(lk, "overcharg", 1, true)) and v ~= false and v ~= 0 and v ~= "" then
                    return true, string.find(lk, "overcharg", 1, true) ~= nil or string.find(lv, "overcharg", 1, true) ~= nil
                end
                if string.find(lv, "magnet", 1, true) or string.find(lv, "overcharg", 1, true) then
                    return true, string.find(lv, "overcharg", 1, true) ~= nil
                end
            end
        end
        for _, child in ipairs(mob:GetChildren()) do
            local lc = string.lower(child.Name)
            if string.find(lc, "magnet", 1, true) or string.find(lc, "overcharg", 1, true) then
                return true, string.find(lc, "overcharg", 1, true) ~= nil
            end
        end
        return false, false
    end

    local function findMagnetizedMob()
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return nil, 0 end
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local best, bestScore, count = nil, math.huge, 0
        for _, mob in ipairs(enemies:GetChildren()) do
            if isAliveMob(mob) then
                local isMag, isOver = isMagnetizedMob(mob)
                if isMag then
                    count = count + 1
                    local root = mob:FindFirstChild("HumanoidRootPart")
                    local dist = (myRoot and root) and (root.Position - myRoot.Position).Magnitude or 1000
                    -- Ưu tiên Overcharged Magnetized một chút nhưng vẫn ưu tiên quái gần
                    local score = dist - (isOver and 150 or 0)
                    if score < bestScore then
                        bestScore = score
                        best = mob
                    end
                end
            end
        end
        return best, count
    end

    -- Boss Thức Tỉnh theo giờ (First Sea Rework Update 30)
    local function findAwakenedBoss()
        local function isAwakenedCandidate(mob)
            if not mob or not mob.Parent then return false end
            local low = string.lower(tostring(mob.Name or ""))
            -- Tránh nhầm Boss thường Sea 2 "Awakened Ice Admiral"
            if WorldSea == 2 and string.find(low, "ice admiral", 1, true) then
                return false
            end
            if string.find(low, "awakened", 1, true) then
                return true
            end
            local okAttr, val = pcall(function()
                return mob:GetAttribute("Awakened") or mob:GetAttribute("IsAwakened") or mob:GetAttribute("AwakenedBoss")
            end)
            if okAttr and val == true then
                return true
            end
            return false
        end

        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) and isAwakenedCandidate(mob) then
                    return mob
                end
            end
        end
        for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
            if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") and isAwakenedCandidate(obj) then
                return obj
            end
        end
        return nil
    end

    local function isFullMoon()
        local ok, result = pcall(function()
            local sky = Lighting:FindFirstChildOfClass("Sky")
            if not sky then return false end
            local id = tostring(sky.MoonTextureId or "")
            return id:find("9709149431") ~= nil
        end)
        return ok and result == true
    end

    local function findSpecialIsland(keyword)
        local map = workspace:FindFirstChild("Map")
        local locations = workspace:FindFirstChild("_WorldOrigin")
            and workspace._WorldOrigin:FindFirstChild("Locations")
        local kw = string.lower(keyword)
        for _, container in ipairs({map, locations}) do
            if container then
                for _, obj in ipairs(container:GetChildren()) do
                    if string.lower(obj.Name):find(kw, 1, true) then
                        return obj
                    end
                end
            end
        end
        return nil
    end

    local function findHolidayDropOrMob()
        -- 1. Quét hộp quà / vật phẩm sự kiện rơi trên bản đồ
        for _, obj in ipairs(workspace:GetChildren()) do
            if obj:IsA("Model") or obj:IsA("Tool") or obj:IsA("BasePart") then
                local low = string.lower(obj.Name)
                if not low:find("fruit", 1, true) then
                    for _, kw in ipairs(HOLIDAY_ITEM_KEYWORDS) do
                        if low:find(kw, 1, true) then
                            local part = obj:IsA("BasePart") and obj
                                or obj:FindFirstChild("Handle")
                                or obj:FindFirstChildWhichIsA("BasePart", true)
                            if part then return "drop", obj, part end
                        end
                    end
                end
            end
        end
        -- 2. Quét quái / boss sự kiện theo mùa
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) then
                    local low = string.lower(mob.Name)
                    for _, kw in ipairs(HOLIDAY_MOB_KEYWORDS) do
                        if low:find(kw, 1, true) then
                            return "mob", mob, mob:FindFirstChild("HumanoidRootPart")
                        end
                    end
                end
            end
        end
        return nil, nil, nil
    end

    local function findNamedSpawnBoss(nameList)
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) then
                    for _, bName in ipairs(nameList) do
                        if mobNameMatches(mob.Name, bName) then
                            return mob
                        end
                    end
                end
            end
        end
        for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
            if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") then
                for _, bName in ipairs(nameList) do
                    if mobNameMatches(obj.Name, bName) then
                        return obj
                    end
                end
            end
        end
        return nil
    end

    local function findDarkbeardBoss()
        if WorldSea ~= 2 then return nil end
        return findNamedSpawnBoss({"Darkbeard"})
    end

    local function findCursedCaptainBoss()
        if WorldSea ~= 2 then return nil end
        return findNamedSpawnBoss({"Cursed Captain"})
    end

    local function findEventBoss()
        return findNamedSpawnBoss(EVENT_BOSS_NAMES)
    end

    local function hasHellfireTorch()
        local char = Player.Character
        local bp = Player:FindFirstChildOfClass("Backpack")
        for _, cont in ipairs({char, bp}) do
            if cont then
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") and string.lower(item.Name):find("hellfire", 1, true) then
                        return true
                    end
                end
            end
        end
        return false
    end

    local function engageSpawnedBoss(boss, isCursedShip, fallbackPos)
        if not boss then return end
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")

        -- Cursed Captain ở trong khoang Thuyền Ma (Z > 25000): bắt buộc đi qua toTarget() để bay ra Thuyền Ma ngoài biển rồi xuống khoang!
        if isCursedShip and myRoot and myRoot.Position.Z <= 25000 then
            local bRoot = boss:FindFirstChild("HumanoidRootPart")
            local destPos = (bRoot and bRoot.Position.Z > 25000 and bRoot.Position) or CURSED_CAPTAIN_POS
            toTarget(CFrame.new(destPos + Vector3.new(0, 12, 0)))
            return
        end

        if boss.Parent == ReplicatedStorage then
            local bRoot = boss:FindFirstChild("HumanoidRootPart")
            local targetPos = (bRoot and bRoot.Position) or fallbackPos
            if targetPos then
                toTarget(CFrame.new(targetPos + Vector3.new(0, 12, 0)))
            end
        else
            engageTarget(boss, boss.Name, _G.SelectWeapon, true)
        end
    end

    local function findPirateRaidMob()
        if WorldSea ~= 3 then return nil end
        local best, bestDist = nil, 1350
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) then
                    local root = mob:FindFirstChild("HumanoidRootPart")
                    local d = (root.Position - CASTLE_SEA_POS).Magnitude
                    if d <= bestDist then
                        bestDist = d
                        best = mob
                    end
                end
            end
        end
        if best then
            lastPirateMobSeenAt = os.clock()
            return best
        end
        -- Quét cả ReplicatedStorage để bắt Pirate Raid ngay cả khi đang farm ở đảo khác (StreamingEnabled)!
        for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
            if obj:IsA("Model") then
                local root = obj:FindFirstChild("HumanoidRootPart")
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if root and (not hum or hum.Health > 0) then
                    local d = (root.Position - CASTLE_SEA_POS).Magnitude
                    if d <= 1350 then
                        lastPirateMobSeenAt = os.clock()
                        return obj
                    end
                end
            end
        end
        return nil
    end

    local function findEliteBoss()
        if WorldSea ~= 3 then return nil end
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) then
                    for _, eName in ipairs(ELITE_NAMES) do
                        if mobNameMatches(mob.Name, eName) then
                            return mob
                        end
                    end
                end
            end
        end
        -- Quét toàn bộ ReplicatedStorage theo mobNameMatches (hỗ trợ hậu tố "Diablo [Lv. 1750]" / "Deandre [Lv. 1750]" / "Urban [Lv. 1750]")
        for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
            if obj:IsA("Model") then
                local root = obj:FindFirstChild("HumanoidRootPart")
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if root and (not hum or hum.Health > 0) then
                    for _, eName in ipairs(ELITE_NAMES) do
                        if mobNameMatches(obj.Name, eName) then
                            return obj
                        end
                    end
                end
            end
        end
        return nil
    end

    local function findCakeTarget()
        if WorldSea ~= 3 then return nil, false end
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) and (mobNameMatches(mob.Name, "Cake Prince") or mobNameMatches(mob.Name, "Dough King")) then
                    return mob, true
                end
            end
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) then
                    for _, cName in ipairs(CAKE_MOB_NAMES) do
                        if mobNameMatches(mob.Name, cName) then
                            return mob, false
                        end
                    end
                end
            end
        end
        return nil, false
    end

    local function notifyOnce(key, title, content)
        if not _G.EventNotifier then return end
        local now = os.clock()
        if notifiedEvents[key] and now - notifiedEvents[key] < 180 then return end
        notifiedEvents[key] = now
        notify(title, content, 7)
    end

    function EventModule.Scan(forceNotify)
        lastEventScanAt = os.clock()
        local activeList = {}

        local fullMoon = isFullMoon()
        if fullMoon then
            table.insert(activeList, "🌕 Trăng tròn (Full Moon)")
            notifyOnce("FullMoon", "Sự kiện: Trăng tròn", "Phát hiện Full Moon trong máy chủ!")
        end

        if findSpecialIsland("Mirage") then
            table.insert(activeList, "🏝️ Mirage Island")
            notifyOnce("Mirage", "Sự kiện: Mirage Island", "Đảo Bí Ẩn (Mirage Island) vừa xuất hiện!")
        end
        if findSpecialIsland("Kitsune") then
            table.insert(activeList, "🦊 Kitsune Island")
            notifyOnce("Kitsune", "Sự kiện: Kitsune Island", "Đảo Kitsune vừa xuất hiện!")
        end
        if findSpecialIsland("Prehistoric") then
            table.insert(activeList, "🌋 Prehistoric Island")
            notifyOnce("Prehistoric", "Sự kiện: Prehistoric Island", "Đảo Tiền Sử (Prehistoric) vừa xuất hiện!")
        end
        if WorldSea == 2 and isFactoryCoreActive() then
            table.insert(activeList, "🏭 Nhà Máy (Factory Core)")
            notifyOnce("Factory", "Sự kiện: Nhà Máy", "Cửa Nhà Máy Sea 2 đang mở!")
        end

        local magActive, magRemain = getMagnetEventClock()
        local magMob, magCount = findMagnetizedMob()
        activeMagnetMob = magMob
        if magMob then
            table.insert(activeList, string.format("🧲 Magnet Event: %d quái Magnetized (còn %s)", magCount, formatClockShort(magRemain)))
            notifyOnce("MagnetEvent", "Sự kiện Magnet (Update 30)", string.format("Phát hiện %d quái [Magnetized]! Đánh để nhận Magnet Tokens.", magCount))
        elseif magActive then
            table.insert(activeList, "🧲 Magnet Event đang mở (còn " .. formatClockShort(magRemain) .. " • chưa thấy quái gần)")
        else
            table.insert(activeList, "⏳ Magnet Event kế tiếp sau " .. formatClockShort(magRemain))
        end

        activeAwakenedBoss = findAwakenedBoss()
        if activeAwakenedBoss then
            table.insert(activeList, "⚡ Boss Thức Tỉnh (U30): " .. tostring(activeAwakenedBoss.Name))
            notifyOnce("AwakenedBoss_" .. tostring(activeAwakenedBoss.Name), "Boss Thức Tỉnh (Update 30)", activeAwakenedBoss.Name .. " vừa xuất hiện!")
        end

        local hKind, hObj = findHolidayDropOrMob()
        activeHolidayTarget = hObj
        if hObj then
            table.insert(activeList, "🎁 Sự kiện mùa: " .. tostring(hObj.Name))
            notifyOnce("Holiday_" .. tostring(hObj.Name), "Sự kiện theo mùa", "Phát hiện: " .. tostring(hObj.Name))
        end

        activeDarkbeard = findDarkbeardBoss()
        if activeDarkbeard then
            table.insert(activeList, "☠️ Râu Đen (Darkbeard — Dark Arena)")
            notifyOnce("Darkbeard", "☠️ Boss Râu Đen xuất hiện!", "Darkbeard đang có mặt tại Dark Arena (Biển 2)!")
        end

        activeCursedCaptain = findCursedCaptainBoss()
        if activeCursedCaptain then
            table.insert(activeList, "👻 Boss Tộc Quỷ (Cursed Captain — Cursed Ship)")
            notifyOnce("CursedCaptain", "👻 Boss Tộc Quỷ xuất hiện!", "Cursed Captain đang có mặt tại Cursed Ship (rơi Hellfire Torch)!")
        end

        if WorldSea == 2 and hasHellfireTorch() and not torchDropNotified then
            torchDropNotified = true
            notify("🔥 ĐÃ NHẬN HELLFIRE TORCH!", "Bạn vừa nhận được Hellfire Torch từ Cursed Captain! Gặp Experimic trong Cursed Ship (100 Ectoplasm) để đổi Tộc Quỷ (Ghoul).", 10)
        end

        activeEventBoss = findEventBoss()
        if activeEventBoss then
            table.insert(activeList, "👑 Boss hiếm: " .. tostring(activeEventBoss.Name))
            notifyOnce("Boss_" .. tostring(activeEventBoss.Name), "Boss Sự Kiện", activeEventBoss.Name .. " đang xuất hiện!")
        end

        activePirateMob = findPirateRaidMob()
        if activePirateMob or (WorldSea == 3 and os.clock() < pirateRaidActiveUntil) then
            table.insert(activeList, "🏴‍☠️ Pirate Raid (Castle on the Sea)")
            notifyOnce("PirateRaid", "Sự kiện: Pirate Raid", "Đợt tấn công Castle on the Sea đang diễn ra!")
        end

        activeEliteBoss = findEliteBoss()
        if activeEliteBoss then
            table.insert(activeList, "⚔️ Elite Hunter: " .. tostring(activeEliteBoss.Name))
            notifyOnce("Elite_" .. tostring(activeEliteBoss.Name), "Sự kiện: Elite Boss", activeEliteBoss.Name .. " đang có mặt tại Sea 3!")
        end

        if #activeList == 0 then
            cachedEventSummary = "Hiện chưa có sự kiện hiếm nào đang mở tại Biển " .. WorldSea .. "."
        else
            cachedEventSummary = table.concat(activeList, "\n")
        end
        if forceNotify then
            notify("Trạng thái sự kiện", cachedEventSummary, 5)
        end
        return cachedEventSummary
    end

    function EventModule.GetSummary()
        return cachedEventSummary
    end

    function EventModule.GetPriorityMode()
        if _G.AutoDarkbeard and WorldSea == 2 and activeDarkbeard and activeDarkbeard.Parent then
            return "event_darkbeard"
        end
        if _G.AutoCursedCaptain and WorldSea == 2 and activeCursedCaptain and activeCursedCaptain.Parent then
            return "event_cursed_captain"
        end
        if _G.AutoAwakenedBoss and activeAwakenedBoss and activeAwakenedBoss.Parent then
            return "event_awakened_boss"
        end
        if _G.AutoMagnetEvent and activeMagnetMob and activeMagnetMob.Parent then
            return "event_magnet"
        end
        if _G.AutoHolidayEvent and activeHolidayTarget and activeHolidayTarget.Parent then
            return "event_holiday"
        end
        if _G.AutoEventBoss and activeEventBoss and activeEventBoss.Parent then
            return "event_boss"
        end
        if _G.AutoPirateRaid and WorldSea == 3
            and ((activePirateMob and activePirateMob.Parent) or os.clock() < pirateRaidActiveUntil) then
            return "pirate_raid"
        end
        if _G.AutoEliteHunter and WorldSea == 3 and activeEliteBoss and activeEliteBoss.Parent then
            return "elite_hunter"
        end
        if _G.AutoCakePrince and WorldSea == 3 then
            return "cake_prince"
        end
        return nil
    end

    -- Vòng quét sự kiện định kỳ (6s/lần; bỏ qua hoàn toàn khi tắt cả thông báo lẫn mọi auto sự kiện!)
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local anyEventNeeded = _G.EventNotifier or _G.AutoDarkbeard or _G.AutoCursedCaptain
                or _G.AutoAwakenedBoss or _G.AutoMagnetEvent or _G.AutoHolidayEvent
                or _G.AutoEventBoss or _G.AutoPirateRaid or _G.AutoEliteHunter or _G.AutoCakePrince
            if anyEventNeeded then
                runFeature("Quét sự kiện", function()
                    EventModule.Scan(false)
                end)
                task.wait(6)
            else
                task.wait(4)
            end
        end
    end)

    -- Vòng thực thi Auto Sự Kiện (ngủ 0.65s khi không có sự kiện đang chạy)
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local anyEventToggle = _G.AutoDarkbeard or _G.AutoCursedCaptain
                or _G.AutoAwakenedBoss or _G.AutoMagnetEvent or _G.AutoHolidayEvent
                or _G.AutoEventBoss or _G.AutoPirateRaid or _G.AutoEliteHunter or _G.AutoCakePrince
            local mode = anyEventToggle and getActiveMovementMode() or nil
            local isEventMode = mode == "event_darkbeard" or mode == "event_cursed_captain"
                or mode == "event_awakened_boss" or mode == "event_magnet" or mode == "event_holiday"
                or mode == "event_boss" or mode == "pirate_raid" or mode == "elite_hunter" or mode == "cake_prince"
            task.wait(isEventMode and 0.08 or 0.65)
            if not isEventMode then
                -- Tiết kiệm CPU khi không ở chế độ sự kiện
            elseif mode == "event_darkbeard" then
                runFeature("Auto Râu Đen (Darkbeard)", function()
                    local boss = findDarkbeardBoss()
                    activeDarkbeard = boss
                    if not boss then return end
                    engageSpawnedBoss(boss, false, DARKBEARD_POS)
                end)
            elseif mode == "event_cursed_captain" then
                runFeature("Auto Boss Tộc Quỷ (Cursed Captain)", function()
                    local boss = findCursedCaptainBoss()
                    activeCursedCaptain = boss
                    if not boss then return end
                    engageSpawnedBoss(boss, true, CURSED_CAPTAIN_POS)
                end)
            elseif mode == "event_awakened_boss" then
                runFeature("Auto Boss Thức Tỉnh", function()
                    local boss = findAwakenedBoss()
                    activeAwakenedBoss = boss
                    if not boss then return end
                    if boss.Parent == ReplicatedStorage then
                        local root = boss:FindFirstChild("HumanoidRootPart")
                        if root then toTarget(root.CFrame + Vector3.new(0, 12, 0)) end
                    else
                        engageTarget(boss, boss.Name, _G.SelectWeapon, true)
                    end
                end)
            elseif mode == "event_magnet" then
                runFeature("Auto Magnet Event", function()
                    local mob = findMagnetizedMob()
                    activeMagnetMob = mob
                    if not mob then return end
                    engageTarget(mob, mob.Name, _G.SelectWeapon, false)
                end)
            elseif mode == "event_holiday" then
                runFeature("Auto Sự Kiện Mùa", function()
                    local kind, obj, part = findHolidayDropOrMob()
                    activeHolidayTarget = obj
                    if not obj or not part then return end
                    if kind == "drop" then
                        toTarget(part.CFrame + Vector3.new(0, 3, 0))
                        pcall(function()
                            local char = Player.Character
                            local hrp = char and char:FindFirstChild("HumanoidRootPart")
                            if hrp and firetouchinterest then
                                firetouchinterest(hrp, part, 0)
                                task.wait(0.05)
                                firetouchinterest(hrp, part, 1)
                            end
                        end)
                    else
                        engageTarget(obj, obj.Name, _G.SelectWeapon, true)
                    end
                end)
            elseif mode == "event_boss" then
                runFeature("Auto Boss Sự Kiện", function()
                    local boss = findEventBoss()
                    activeEventBoss = boss
                    if not boss then return end
                    local isCursed = mobNameMatches(boss.Name, "Cursed Captain")
                    engageSpawnedBoss(boss, isCursed, isCursed and CURSED_CAPTAIN_POS or nil)
                end)
            elseif mode == "pirate_raid" then
                runFeature("Auto Pirate Raid", function()
                    local mob = findPirateRaidMob()
                    activePirateMob = mob
                    if mob then
                        pirateCastleArrivedAt = 0
                        if mob.Parent == ReplicatedStorage then
                            local root = mob:FindFirstChild("HumanoidRootPart")
                            if root then
                                toTarget(CFrame.new(root.Position + Vector3.new(0, 18, 0)), function()
                                    local live = findPirateRaidMob()
                                    return (not _G.AutoPirateRaid) or (live ~= nil and live.Parent ~= ReplicatedStorage)
                                end)
                            end
                        else
                            engageTarget(mob, mob.Name, _G.SelectWeapon, false)
                        end
                    else
                        local char = Player.Character
                        local hrp = char and char:FindFirstChild("HumanoidRootPart")
                        local waitPos = CASTLE_SEA_POS + Vector3.new(0, 22, 0)
                        if not hrp or (hrp.Position - waitPos).Magnitude > 140 then
                            pirateCastleArrivedAt = 0
                            toTarget(CFrame.new(waitPos), function()
                                return (not _G.AutoPirateRaid) or (findPirateRaidMob() ~= nil)
                            end)
                        else
                            if pirateCastleArrivedAt == 0 then
                                pirateCastleArrivedAt = os.clock()
                            end
                            holdWaitHover(waitPos)
                            -- Đã đứng tại sân lâu đài >= 25s không thấy đợt quái nào nữa -> kết thúc Pirate Raid, trả lại Auto Farm!
                            if (os.clock() - pirateCastleArrivedAt) >= 25 and (os.clock() - lastPirateMobSeenAt) >= 25 then
                                pirateRaidActiveUntil = 0
                                pirateCastleArrivedAt = 0
                                clearFarmTarget()
                            end
                        end
                    end
                end)
            elseif mode == "elite_hunter" then
                runFeature("Auto Elite Hunter", function()
                    local now = os.clock()
                    local qText = hasClassicQuestGuiVisible() and getActiveQuestText() or ""
                    local hasEliteQ = qText ~= "" and (qText:find("diablo", 1, true) or qText:find("deandre", 1, true)
                        or qText:find("urban", 1, true) or qText:find("elite", 1, true) or qText:find("tinh anh", 1, true))
                    if hasClassicQuestGuiVisible() and not hasEliteQ and (now - lastEliteAbandonAt) >= 6 then
                        lastEliteAbandonAt = now
                        abandonQuest()
                        acceptedQuestSignature = nil
                        task.wait(0.35)
                    end
                    if not hasEliteQ and now - lastEliteQuestAt >= 6 then
                        lastEliteQuestAt = now
                        safeCommF("EliteHunter")
                    end
                    local elite = findEliteBoss()
                    activeEliteBoss = elite
                    if not elite then return end
                    if elite.Parent == ReplicatedStorage then
                        local root = elite:FindFirstChild("HumanoidRootPart")
                        if root then
                            toTarget(CFrame.new(root.Position + Vector3.new(0, 18, 0)), function()
                                local live = findEliteBoss()
                                return (not _G.AutoEliteHunter) or (live ~= nil and live.Parent ~= ReplicatedStorage)
                            end)
                        end
                    else
                        engageTarget(elite, elite.Name, _G.SelectWeapon, false)
                    end
                end)
            elseif mode == "cake_prince" then
                runFeature("Auto Cake Prince", function()
                    local target, isBoss = findCakeTarget()
                    if target then
                        engageTarget(target, target.Name, _G.SelectWeapon, isBoss)
                    else
                        toTarget(CFrame.new(CAKE_LAND_POS))
                    end
                end)
            end
        end
    end)
end)()

-- ====== HỆ THỐNG AUTO NÂNG TỘC (RACE V1 → V2 → V3 → V4 — MIRAGE GEAR & TRIAL) ======
;(function()
    local ALCHEMIST_POS   = Vector3.new(-2779, 73, -3577)
    local AROWE_POS       = Vector3.new(-1981, 125, -75)
    local SWAN_PIRATE_POS = Vector3.new(1065, 138, 1324)

    -- Tọa độ Sea 3: Temple of Time, Cần gạt (Lever) & Cửa Trial từng tộc
    local TEMPLE_OF_TIME_POS = Vector3.new(28286.355, 14895.301, 102.624)
    local LEVER_POS          = Vector3.new(28575, 14937, 72)
    local GREAT_TREE_TOP_POS = Vector3.new(3028, 2281, -7325)
    local RACE_DOOR_POS = {
        Human   = Vector3.new(29221, 14890, -205),
        Mink    = Vector3.new(29012, 14890, -380),
        Fishman = Vector3.new(28224, 14890, -210),
        Shark   = Vector3.new(28224, 14890, -210),
        Skypiea = Vector3.new(28960, 14919, 235),
        Angel   = Vector3.new(28960, 14919, 235),
        Cyborg  = Vector3.new(28492, 14895, -422),
        Ghoul   = Vector3.new(28674, 14890, 445),
    }

    -- Các điểm spawn Hoa Xanh (ban đêm) và Hoa Đỏ (ban ngày) tại Sea 2
    local BLUE_FLOWER_SPOTS = {
        Vector3.new(-5415, 48, -721),   -- Graveyard
        Vector3.new(-5784, 5, -245),    -- Graveyard góc 2
        Vector3.new(5222, 38, 4088),    -- Cave Island
        Vector3.new(4933, 5, 4050),     -- Cave Island bãi
        Vector3.new(4816, 8, 2863),     -- Usoap's Island
    }
    local RED_FLOWER_SPOTS = {
        Vector3.new(-356, 73, 1983),    -- Swan Mansion
        Vector3.new(-1007, 73, 1656),   -- Kingdom of Rose
        Vector3.new(-2448, 73, -3210),  -- Green Zone
        Vector3.new(636, 73, 1018),     -- Khu vực Factory / Cafe
        Vector3.new(-1880, 198, -460),  -- Đồi Diamond
    }

    local V3_HUMAN_BOSSES = {
        {Name = "Diamond", Pos = Vector3.new(-1736, 198, -236)},
        {Name = "Jeremy",  Pos = Vector3.new(2007, 449, 853)},
        {Name = "Orbitus", Pos = Vector3.new(-2085, 75, -4208)},
    }

    local CHEAP_CYBORG_FRUITS = {
        "rocket", "spin", "blade", "chop", "spring", "bomb",
        "smoke", "spike", "flame", "eagle", "falcon", "ice", "sand", "dark",
    }

    local TRIAL_FOLDER_NAMES = {
        "MinkTrial", "SkyTrial", "FishmanTrial", "HumanTrial", "CyborgTrial", "GhoulTrial",
    }

    local raceStatusText = "Chờ bật tính năng nâng tộc"
    local flowerSpotIndex = 1
    local lastAlchemistCheck = 0
    local cachedAlchemistState = nil
    local lastAroweCheck = 0
    local cachedAroweState = nil
    local lastRaceAbilityAt = 0
    local lastAwakeningAt = 0
    local lastMirageLookAt = 0
    local lastRaceWarnAt = 0
    local lastTrialScanAt = 0
    local cachedTrialFinish = nil
    local cachedTrialKind = nil
    local lastInvScanAt = 0
    local cachedHasMirrorFractal = nil
    local chestFailCounts = setmetatable({}, {__mode = "k"})
    local ignoredRaceChests = setmetatable({}, {__mode = "k"})
    local blueGearNotified = false

    local function getRaceName()
        local data = getPlayerData()
        local raceVal = data and data:FindFirstChild("Race")
        if raceVal and tostring(raceVal.Value) ~= "" then
            return tostring(raceVal.Value)
        end
        return "Không rõ"
    end

    local function getRaceDisplayName(raw)
        local map = {
            Human   = "Human (Người)",
            Mink    = "Mink (Thỏ)",
            Fishman = "Shark (Người cá)",
            Shark   = "Shark (Người cá)",
            Skypiea = "Angel (Thiên thần)",
            Angel   = "Angel (Thiên thần)",
            Cyborg  = "Cyborg (Người máy)",
            Ghoul   = "Ghoul (Quỷ)",
            Draco   = "Draco (Rồng)",
        }
        return map[raw] or raw
    end

    local function hasItemInInventory(itemName)
        local backpack = Player:FindFirstChild("Backpack")
        local char = Player.Character
        if backpack and backpack:FindFirstChild(itemName) then return true end
        if char and char:FindFirstChild(itemName) then return true end
        return false
    end

    local function hasAwakeningTool()
        return hasItemInInventory("Awakening")
    end

    local function checkHasMirrorFractal(force)
        local now = os.clock()
        if not force and cachedHasMirrorFractal ~= nil and (now - lastInvScanAt) < 12 then
            return cachedHasMirrorFractal
        end
        lastInvScanAt = now
        local found = false
        local ok, inv = safeCommF("getInventory")
        if ok and type(inv) == "table" then
            for _, entry in pairs(inv) do
                local name = type(entry) == "table" and tostring(entry.Name or entry.name or "") or tostring(entry or "")
                if string.lower(name):find("mirror fractal", 1, true) then
                    found = true
                    break
                end
            end
        end
        cachedHasMirrorFractal = found
        return found
    end

    local function detectRaceTierLabel(forceProbe)
        if hasAwakeningTool() then
            return "V4"
        end
        if forceProbe or (os.clock() - lastAroweCheck >= 15) then
            local okW, stW = safeCommF("Wenlocktoad", "1")
            if okW then cachedAroweState = stW end
            local okA, stA = safeCommF("Alchemist", "1")
            if okA then cachedAlchemistState = stA end
        end
        if cachedAroweState == -2 then return "V3" end
        if cachedAlchemistState == -2 then return "V2" end
        return "V1"
    end

    local function invokeCommF(...)
        return safeCommF(...)
    end

    local function resolveLiveNpcPos(npcName, fallbackPos)
        if WorldResolver and WorldResolver.FindExactNamedNpcPos then
            local live = WorldResolver.FindExactNamedNpcPos({npcName}, fallbackPos, 3000)
            if live then return live end
        end
        return fallbackPos
    end

    local function activateRaceAbility(force)
        local now = os.clock()
        local fired = false

        -- 1. Kích hoạt biến hình Race V4 (Awakening) khi thanh RaceEnergy đầy
        local char = Player.Character
        local energyVal = char and char:FindFirstChild("RaceEnergy")
        local transformedVal = char and char:FindFirstChild("RaceTransformed")
        local canAwaken = energyVal and energyVal:IsA("NumberValue") and energyVal.Value >= 1
            and (not transformedVal or not transformedVal.Value)
        if canAwaken and (force or (now - lastAwakeningAt) >= 2.0) then
            lastAwakeningAt = now
            local bp = Player:FindFirstChildOfClass("Backpack")
            local awkTool = (char and char:FindFirstChild("Awakening")) or (bp and bp:FindFirstChild("Awakening"))
            if awkTool then
                local rf = awkTool:FindFirstChild("RemoteFunction") or awkTool:FindFirstChildWhichIsA("RemoteFunction", true)
                if rf then
                    pcall(function() rf:InvokeServer(true) end)
                    fired = true
                end
            end
            if not UserInputService:GetFocusedTextBox() then
                pcall(function()
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Y, false, game)
                    task.wait(0.04)
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Y, false, game)
                    fired = true
                end)
            end
        end

        -- 2. Kích hoạt kỹ năng Tộc V3 (CommE + dự phòng phím T)
        if not force and (now - lastRaceAbilityAt) < 5 then
            return fired
        end
        lastRaceAbilityAt = now
        pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local commE = remotes and remotes:FindFirstChild("CommE")
            if commE and commE:IsA("RemoteEvent") then
                commE:FireServer("ActivateAbility")
                fired = true
            end
        end)
        if not UserInputService:GetFocusedTextBox() then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.T, false, game)
                task.wait(0.04)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.T, false, game)
                fired = true
            end)
        end
        return fired
    end

    local function touchPartSafely(part)
        if not part or not part:IsA("BasePart") or not part.Parent then return end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
            or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
            or (type(_G.firetouchinterest) == "function" and _G.firetouchinterest)
        local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
            or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
            or (type(_G.fireproximityprompt) == "function" and _G.fireproximityprompt)
        local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
            or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
            or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)

        pcall(function()
            hrp.CFrame = part.CFrame
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        local pp = part:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pp and type(promptFn) == "function" then
            pcall(function() promptFn(pp) end)
        end
        local cd = part:FindFirstChildWhichIsA("ClickDetector", true)
        if cd and type(clickFn) == "function" then
            pcall(function() clickFn(cd) end)
        end
        if type(touchFn) == "function" then
            pcall(function()
                touchFn(hrp, part, 0)
                task.wait(0.05)
                touchFn(hrp, part, 1)
            end)
        end
    end

    local function findSpawnedFlower(flowerName)
        local obj = workspace:FindFirstChild(flowerName)
        if not obj then return nil end
        if obj:IsA("BasePart") and obj.Transparency < 0.95 then
            return obj
        end
        if obj:IsA("Model") or obj:IsA("Tool") then
            local p = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
            if p and p:IsA("BasePart") and p.Transparency < 0.95 then
                return p
            end
        end
        return nil
    end

    -- Hỗ trợ cả StreamingEnabled: tìm Mirage trong workspace.Map lẫn _WorldOrigin.Locations!
    local function findMirageIsland()
        local map = workspace:FindFirstChild("Map")
        if map then
            local m = map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island")
            if m then return m, nil end
        end
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local locs = origin and origin:FindFirstChild("Locations")
        local loc = locs and (locs:FindFirstChild("Mirage Island") or locs:FindFirstChild("MysticIsland"))
        if loc then
            local pos = loc:IsA("BasePart") and loc.Position
                or (loc:IsA("Model") and (loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)) and (loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)).Position)
            if pos then
                return nil, pos
            end
        end
        return nil, nil
    end

    local function findMirageHighestPart(mirage)
        if not mirage then return nil end
        local highest = mirage:FindFirstChild("HighestPoint", true)
        if highest and highest:IsA("BasePart") then return highest end
        local bestPart, bestY = nil, -math.huge
        for _, obj in ipairs(mirage:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Position.Y > bestY and obj.Size.X >= 4 and obj.Size.Z >= 4 then
                bestY = obj.Position.Y
                bestPart = obj
            end
        end
        return bestPart
    end

    -- CHỈ nhận diện Blue Gear khi thực sự HIỆN HÌNH (Transparency < 0.5) — tránh khóa nhầm BlueGear tàng hình (Transparency == 1) trước khi cộng hưởng Mặt Trăng!
    local function findBlueGear(mirage)
        if not mirage then return nil end
        for _, obj in ipairs(mirage:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Transparency < 0.5 then
                local low = string.lower(obj.Name)
                if low:find("gear", 1, true) then
                    return obj
                end
                if obj:IsA("MeshPart") and obj.Material == Enum.Material.Neon
                    and obj.Color.B >= 0.65 and obj.Color.R <= 0.45
                    and obj.Size.Magnitude <= 14 then
                    return obj
                end
            end
        end
        return nil
    end

    local function isNightTime()
        local clock = Lighting.ClockTime or 12
        return clock >= 18 or clock <= 5.5
    end

    local function isFullMoonNow()
        local ok, res = pcall(function()
            local sky = Lighting:FindFirstChildOfClass("Sky")
            if not sky then return false end
            return tostring(sky.MoonTextureId or ""):find("9709149431") ~= nil
        end)
        return ok and res == true
    end

    -- Tiện ích rút & cầm trái rẻ nhất (≤ 500k Beli, tuyệt đối không đụng trái ≥ 1M!) cho nhiệm vụ Cyborg V3
    local function prepareCheapFruitForCyborgV3()
        local function isCheapName(raw)
            local low = string.lower(tostring(raw or ""))
            for _, kw in ipairs(CHEAP_CYBORG_FRUITS) do
                if low:find(kw, 1, true) then return true end
            end
            return false
        end
        local function findHeldCheap()
            local bp = Player:FindFirstChildOfClass("Backpack")
            for _, cont in ipairs({Player.Character, bp}) do
                if cont then
                    for _, item in ipairs(cont:GetChildren()) do
                        if item:IsA("Tool") and (item:FindFirstChild("EatRemote") or string.lower(item.Name):find("fruit", 1, true)) then
                            if isCheapName(item.Name) then
                                return item
                            end
                        end
                    end
                end
            end
            return nil
        end

        local held = findHeldCheap()
        if held then
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
            return held
        end

        local ok, inv = safeCommF("getInventory")
        if ok and type(inv) == "table" then
            for _, kw in ipairs(CHEAP_CYBORG_FRUITS) do
                for _, entry in pairs(inv) do
                    if type(entry) == "table" and (not entry.Type or entry.Type == "Blox Fruit") then
                        local cnt = tonumber(entry.Count)
                        if (not cnt or cnt > 0) and string.lower(tostring(entry.Name or "")):find(kw, 1, true) then
                            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
                            safeCommF("LoadFruit", entry.Name)
                            task.wait(0.6)
                            local loaded = findHeldCheap()
                            if loaded then return loaded end
                        end
                    end
                end
            end
        end
        return nil
    end

    local function stepRaceV2()
        local race = getRaceName()
        if race == "Draco" then
            raceStatusText = "Tộc Draco (Rồng) không dùng Alchemist V2 — hãy nâng tại Dragon Wizard (Hydra Dojo Sea 3)."
            _G.AutoRaceV2 = false
            stopFarmMovement()
            notify("🐉 Nâng Tộc Draco", raceStatusText, 7)
            return
        end
        if WorldSea ~= 2 then
            raceStatusText = "Race V2 chỉ làm được tại Biển 2 (Sea 2 — Green Zone)."
            return
        end
        if getPlayerLevel() < 850 then
            raceStatusText = "Cần đạt cấp 850+ và hoàn thành nhiệm vụ Bartilo (Colosseum) để nâng Race V2."
            return
        end

        local now = os.clock()
        if now - lastAlchemistCheck >= 5 then
            lastAlchemistCheck = now
            local ok, state = invokeCommF("Alchemist", "1")
            if ok then cachedAlchemistState = state end
            if ok and state == -2 then
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V2!"
                _G.AutoRaceV2 = false
                stopFarmMovement()
                notify("Nâng Tộc V2", raceStatusText, 6)
                return
            end
            if state == 0 or state == nil then
                invokeCommF("Alchemist", "2")
                task.wait(0.35)
                local okAfter, stAfter = invokeCommF("Alchemist", "1")
                if okAfter then cachedAlchemistState = stAfter end
                if stAfter == 0 and (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    raceStatusText = "Alchemist chưa nhận quest — hãy hoàn thành NV Bartilo (Colosseum) trước!"
                    notify("⚠️ Chưa mở khóa NV Race V2", raceStatusText, 7)
                    return
                end
            end
        end

        local hasF1 = hasItemInInventory("Flower 1")
        local hasF2 = hasItemInInventory("Flower 2")
        local hasF3 = hasItemInInventory("Flower 3")

        if hasF1 and hasF2 and hasF3 then
            local beli = getPlayerBeli()
            if beli < 500000 then
                raceStatusText = "Đã đủ 3 Hoa nhưng thiếu 500.000 Beli (hiện có " .. tostring(beli) .. " Beli)."
                if (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    notify("⚠️ Race V2 — Thiếu Beli", raceStatusText, 6)
                end
                stopFarmMovement()
                return
            end
            raceStatusText = "Đủ 3 Hoa → Đang về Alchemist nâng Race V2 (500k Beli)..."
            local alcPos = resolveLiveNpcPos("Alchemist", ALCHEMIST_POS)
            toTarget(CFrame.new(alcPos + Vector3.new(0, 3, 0)))
            local ok = invokeCommF("Alchemist", "3")
            if ok then
                task.wait(0.8)
                local _, verify = invokeCommF("Alchemist", "1")
                cachedAlchemistState = verify
                if verify == -2 then
                    raceStatusText = "🎉 Đã nâng thành công Race V2!"
                    _G.AutoRaceV2 = false
                    stopFarmMovement()
                    notify("Nâng Tộc V2 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V2!", 7)
                else
                    raceStatusText = "Đã gửi trả 3 Hoa tại Alchemist — đang chờ xác nhận..."
                end
            end
            return
        end

        -- 1. Nhặt Hoa Xanh (Flower 1 — chỉ xuất hiện ban đêm)
        if not hasF1 then
            local f1 = findSpawnedFlower("Flower1")
            if f1 then
                raceStatusText = "Đang bay nhặt Hoa Xanh (Flower 1)..."
                toTarget(f1.CFrame + Vector3.new(0, 2, 0))
                touchPartSafely(f1)
                task.wait(0.25)
                return
            elseif isNightTime() then
                raceStatusText = "Đang tuần tra điểm Hoa Xanh ban đêm (" .. (((flowerSpotIndex - 1) % #BLUE_FLOWER_SPOTS) + 1) .. "/" .. #BLUE_FLOWER_SPOTS .. ")..."
                local spot = BLUE_FLOWER_SPOTS[((flowerSpotIndex - 1) % #BLUE_FLOWER_SPOTS) + 1]
                flowerSpotIndex = flowerSpotIndex + 1
                toTarget(CFrame.new(spot), function()
                    return (not _G.AutoRaceV2) or (findSpawnedFlower("Flower1") ~= nil)
                end)
                task.wait(0.45)
                return
            end
        end

        -- 2. Nhặt Hoa Đỏ (Flower 2 — xuất hiện ban ngày)
        if not hasF2 then
            local f2 = findSpawnedFlower("Flower2")
            if f2 then
                raceStatusText = "Đang bay nhặt Hoa Đỏ (Flower 2)..."
                toTarget(f2.CFrame + Vector3.new(0, 2, 0))
                touchPartSafely(f2)
                task.wait(0.25)
                return
            elseif not isNightTime() then
                raceStatusText = "Đang tuần tra điểm Hoa Đỏ ban ngày (" .. (((flowerSpotIndex - 1) % #RED_FLOWER_SPOTS) + 1) .. "/" .. #RED_FLOWER_SPOTS .. ")..."
                local spot = RED_FLOWER_SPOTS[((flowerSpotIndex - 1) % #RED_FLOWER_SPOTS) + 1]
                flowerSpotIndex = flowerSpotIndex + 1
                toTarget(CFrame.new(spot), function()
                    return (not _G.AutoRaceV2) or (findSpawnedFlower("Flower2") ~= nil)
                end)
                task.wait(0.45)
                return
            end
        end

        -- 3. Farm Hoa Vàng (Flower 3 — đánh Swan Pirate rơi ra)
        if not hasF3 then
            local mob = findMob("Swan Pirate", false)
            if mob then
                raceStatusText = "Đang đánh Swan Pirate tìm Hoa Vàng (Flower 3)..."
                engageTarget(mob, "Swan Pirate", _G.SelectWeapon, false)
            else
                raceStatusText = "Đang bay đến khu Swan Pirate tìm Hoa Vàng..."
                toTarget(CFrame.new(SWAN_PIRATE_POS), function()
                    return (not _G.AutoRaceV2) or (findMob("Swan Pirate", false) ~= nil)
                end)
            end
            return
        end

        raceStatusText = string.format(
            "Đang chờ chu kỳ ngày/đêm cho Hoa còn thiếu (Xanh:%s Đỏ:%s Vàng:%s)",
            hasF1 and "✓" or "✗", hasF2 and "✓" or "✗", hasF3 and "✓" or "✗"
        )
    end

    local function stepRaceV3()
        local race = getRaceName()
        if race == "Draco" then
            raceStatusText = "Tộc Draco (Rồng) nâng V3 tại Dragon Wizard (Hydra Dojo Sea 3), không dùng Arowe."
            _G.AutoRaceV3 = false
            stopFarmMovement()
            notify("🐉 Nâng Tộc Draco", raceStatusText, 7)
            return
        end
        if WorldSea ~= 2 then
            raceStatusText = "Race V3 chỉ làm được tại Biển 2 (Sea 2 — Arowe)."
            return
        end
        if getPlayerLevel() < 1000 then
            raceStatusText = "Cần đạt cấp 1000+, đã có Race V2 và đã hạ Don Swan để nhận NV Race V3."
            return
        end

        local now = os.clock()
        if now - lastAroweCheck >= 5 then
            lastAroweCheck = now
            -- Kiểm tra đã có V2 chưa
            local okV2, stV2 = invokeCommF("Alchemist", "1")
            if okV2 then cachedAlchemistState = stV2 end
            if okV2 and stV2 ~= -2 then
                raceStatusText = "Chưa đạt Race V2 — hãy hoàn thành Tự động nâng Tộc V2 trước!"
                if (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    notify("⚠️ Race V3 — Cần Race V2", raceStatusText, 6)
                end
                return
            end

            local ok, state = invokeCommF("Wenlocktoad", "1")
            if ok then cachedAroweState = state end
            if ok and state == -2 then
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V3!"
                _G.AutoRaceV3 = false
                stopFarmMovement()
                notify("Nâng Tộc V3", raceStatusText, 6)
                return
            end

            if state == 0 or state == nil then
                invokeCommF("Wenlocktoad", "2")
                task.wait(0.35)
                local okAfter, stAfter = invokeCommF("Wenlocktoad", "1")
                if okAfter then cachedAroweState = stAfter end
                if stAfter == 0 and (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    raceStatusText = "Arowe chưa giao NV V3 — kiểm tra đã hạ Don Swan (Mansion) và Lv 1000+ chưa!"
                    notify("⚠️ Chưa mở khóa NV Race V3", raceStatusText, 7)
                    return
                end
            end

            -- Nếu đã xong điều kiện (state == 2 hoặc thử trả quest khi đủ 2M Beli)
            if getPlayerBeli() >= 2000000 then
                local okDone, resDone = invokeCommF("Wenlocktoad", "3")
                local lowRes = type(resDone) == "string" and string.lower(resDone) or ""
                if okDone and (lowRes:find("congrat", 1, true) or lowRes:find("unlock", 1, true)) then
                    raceStatusText = "🎉 Đã nâng thành công Race V3!"
                    _G.AutoRaceV3 = false
                    stopFarmMovement()
                    notify("Nâng Tộc V3 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V3!", 7)
                    return
                end
                local _, verify3 = invokeCommF("Wenlocktoad", "1")
                cachedAroweState = verify3
                if verify3 == -2 then
                    raceStatusText = "🎉 Đã nâng thành công Race V3!"
                    _G.AutoRaceV3 = false
                    stopFarmMovement()
                    notify("Nâng Tộc V3 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V3!", 7)
                    return
                end
            elseif cachedAroweState == 2 and (now - lastRaceWarnAt) >= 15 then
                lastRaceWarnAt = now
                raceStatusText = "Đã xong NV V3 nhưng thiếu 2.000.000 Beli (hiện có " .. tostring(getPlayerBeli()) .. " Beli)!"
                notify("⚠️ Race V3 — Thiếu 2M Beli", raceStatusText, 6)
                stopFarmMovement()
                return
            end
        end

        if race == "Mink" then
            -- Nhặt đủ 30 Rương (ưu tiên ChestModels, bỏ qua rương lỗi kẹt sau 3 lần thử)
            local targetChest, bestDist = nil, math.huge
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local function checkChestObj(obj)
                local part = nil
                if obj:IsA("BasePart") and string.lower(obj.Name):find("chest", 1, true) then
                    part = obj
                elseif obj:IsA("Model") and string.lower(obj.Name):find("chest", 1, true) then
                    part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                end
                if part and part.Parent and not ignoredRaceChests[part] then
                    local d = hrp and (part.Position - hrp.Position).Magnitude or 0
                    if d < bestDist then
                        bestDist = d
                        targetChest = part
                    end
                end
            end
            local chestFolder = workspace:FindFirstChild("ChestModels")
            if chestFolder then
                for _, obj in ipairs(chestFolder:GetChildren()) do checkChestObj(obj) end
            end
            if not targetChest then
                for _, obj in ipairs(workspace:GetChildren()) do checkChestObj(obj) end
            end
            if targetChest then
                raceStatusText = "Mink V3: Đang bay nhặt Rương (" .. math.floor(bestDist) .. "m)..."
                toTarget(targetChest.CFrame + Vector3.new(0, 2, 0))
                touchPartSafely(targetChest)
                task.wait(0.25)
                if targetChest.Parent then
                    local f = (chestFailCounts[targetChest] or 0) + 1
                    chestFailCounts[targetChest] = f
                    if f >= 3 then ignoredRaceChests[targetChest] = true end
                end
            else
                raceStatusText = "Mink V3: Đang chờ Rương hồi sinh (có thể đổi server để nhặt đủ 30 Rương nhanh hơn)."
            end
        elseif race == "Human" then
            -- Đánh 3 Boss: Diamond, Jeremy, Orbitus (Fajita) — dùng findBoss hỗ trợ cả ReplicatedStorage & alias!
            for _, entry in ipairs(V3_HUMAN_BOSSES) do
                local boss = findBoss(entry.Name, true)
                if boss then
                    if boss.Parent == ReplicatedStorage then
                        local bRoot = boss:FindFirstChild("HumanoidRootPart")
                        local pos = (bRoot and bRoot.Position) or entry.Pos
                        raceStatusText = "Human V3: Đang bay đến Boss " .. entry.Name .. "..."
                        toTarget(CFrame.new(pos + Vector3.new(0, 18, 0)), function()
                            return (not _G.AutoRaceV3) or (findBoss(entry.Name, false) ~= nil)
                        end)
                    else
                        raceStatusText = "Human V3: Đang đánh Boss " .. boss.Name .. "..."
                        engageTarget(boss, boss.Name, _G.SelectWeapon, false)
                    end
                    return
                end
            end
            clearFarmTarget()
            raceStatusText = "Human V3: Chưa thấy Diamond / Jeremy / Orbitus spawn (có thể đổi server)."
        elseif race == "Fishman" or race == "Shark" then
            local seaBeasts = workspace:FindFirstChild("SeaBeasts")
            local targetSB = nil
            if seaBeasts then
                for _, sb in ipairs(seaBeasts:GetChildren()) do
                    local hum = sb:FindFirstChildOfClass("Humanoid")
                    local hpVal = sb:FindFirstChild("Health")
                    local alive = (hum and hum.Health > 0) or (hpVal and hpVal:IsA("NumberValue") and hpVal.Value > 0)
                    if alive and (sb:FindFirstChild("HumanoidRootPart") or sb.PrimaryPart) then
                        targetSB = sb
                        break
                    end
                end
            end
            if targetSB then
                if not _G.AutoSkill and (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    notify("🦈 Shark V3 — Sea Beast", "Sea Beast chỉ nhận sát thương từ Kỹ năng (Z/X/C/V) — hãy bật 'Tự dùng kỹ năng'!", 6)
                end
                raceStatusText = "Shark V3: Đang đánh Sea Beast..."
                engageTarget(targetSB, targetSB.Name, _G.SelectWeapon, false)
            else
                clearFarmTarget()
                raceStatusText = "Shark V3: Chưa có Sea Beast (hãy lái thuyền ra biển để triệu hồi Sea Beast)."
            end
        elseif race == "Cyborg" then
            -- Cyborg V3: tự rút trái rẻ ≤ 500k (KHÔNG đụng trái ≥ 1M), cầm trên tay, bay tới Arowe nộp + mua 2M Beli!
            local cheapTool = prepareCheapFruitForCyborgV3()
            if not cheapTool then
                raceStatusText = "Cyborg V3: Không có trái rẻ ≤ 500k trong túi/balo (bảo vệ trái ≥ 1M) — hãy cầm 1 trái rác rồi thử lại."
                if (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    notify("⚠️ Cyborg V3 — Cần Trái rác", raceStatusText, 7)
                end
                return
            end
            raceStatusText = "Cyborg V3: Đang mang " .. cheapTool.Name .. " về nộp cho Arowe (2M Beli)..."
            local arowePos = resolveLiveNpcPos("Arowe", AROWE_POS)
            toTarget(CFrame.new(arowePos + Vector3.new(0, 3, 0)))
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and cheapTool.Parent ~= char then
                pcall(function() hum:EquipTool(cheapTool) end)
                task.wait(0.25)
            end
            invokeCommF("Wenlocktoad", "3")
            task.wait(0.6)
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
        elseif race == "Skypiea" or race == "Angel" then
            raceStatusText = "Angel V3: Cần tự hạ 1 người chơi khác cùng tộc Angel (hệ thống tự trả quest khi xong + đủ 2M Beli)."
        elseif race == "Ghoul" then
            raceStatusText = "Ghoul V3: Cần tự hạ 5 người chơi (hệ thống tự trả quest khi xong + đủ 2M Beli)."
        else
            raceStatusText = getRaceDisplayName(race) .. " V3: Đang chờ hoàn thành điều kiện tộc (tự trả quest khi xong)."
        end
    end

    local function stepMirageGear()
        local race = getRaceName()
        if race == "Draco" then
            raceStatusText = "Tộc Draco V4 mở khóa qua Prehistoric Island & Dragon Tether, không dùng Mirage Blue Gear."
            _G.AutoMirageGear = false
            stopFarmMovement()
            return
        end
        if WorldSea ~= 3 then
            raceStatusText = "Săn Blue Gear (V4) chỉ thực hiện tại Biển 3 (Sea 3)."
            return
        end

        local mirage, mirageLocPos = findMirageIsland()
        if not mirage and not mirageLocPos then
            blueGearNotified = false
            raceStatusText = "V4 Mirage: Chưa thấy Mirage Island trong máy chủ."
            return
        end

        if not checkHasMirrorFractal(false) and (os.clock() - lastRaceWarnAt) >= 20 then
            lastRaceWarnAt = os.clock()
            notify("⚠️ Mirage V4 — Thiếu Mirror Fractal", "Cần có Mirror Fractal (hạ Dough King) & đã gặp Sealed King mới kích sáng được Blue Gear!", 7)
        end

        -- Nếu Mirage chỉ mới hiện trong _WorldOrigin.Locations (chưa stream vào Map) -> bay lại gần để Roblox tải đảo!
        if not mirage and mirageLocPos then
            raceStatusText = "🏝️ Phát hiện Mirage Island từ xa! Đang bay tới tải đảo..."
            toTarget(CFrame.new(mirageLocPos + Vector3.new(0, 220, 0)), function()
                local m = findMirageIsland()
                return (not _G.AutoMirageGear) or (m ~= nil)
            end)
            return
        end

        -- 1. Chỉ nhặt Blue Gear khi ĐÃ HIỆN HÌNH (Transparency < 0.5)
        local gear = findBlueGear(mirage)
        if gear then
            raceStatusText = "✨ ĐÃ THẤY BLUE GEAR! Đang bay tới nhặt ngay..."
            toTarget(gear.CFrame + Vector3.new(0, 2, 0))
            touchPartSafely(gear)
            if not blueGearNotified then
                blueGearNotified = true
                notify("✨ Race V4 • Blue Gear", "Đã bay tới chạm & nhặt Blue Gear! Hãy vào Temple of Time gạt cần (Pull Lever).", 8)
            end
            return
        end

        -- 2. Chưa thấy Blue Gear -> Lên đỉnh cao nhất Mirage, đợi ban đêm, nhìn thẳng Mặt Trăng & kích Tộc V3!
        local highest = findMirageHighestPart(mirage)
        if highest then
            local standPos = highest.Position + Vector3.new(0, 6, 0)
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - standPos).Magnitude > 22 then
                raceStatusText = "🏝️ Mirage đang mở: Đang bay lên đỉnh cao nhất..."
                toTarget(CFrame.new(standPos), function()
                    return (not _G.AutoMirageGear) or (findBlueGear(mirage) ~= nil)
                end)
                return
            end
            holdWaitHover(standPos)

            if isNightTime() then
                raceStatusText = isFullMoonNow()
                    and "🌕 Mirage + Full Moon: Đang khóa camera nhìn Trăng & bật Tộc V3 kích sáng Blue Gear..."
                    or "🌙 Mirage Ban Đêm: Đang nhìn Trăng & bật Tộc V3 kích cộng hưởng Mirror Fractal..."
                pcall(function()
                    local cam = workspace.CurrentCamera
                    local moonDir = Lighting:GetMoonDirection()
                    if cam and moonDir and moonDir.Magnitude > 0 then
                        local pos = cam.CFrame.Position
                        cam.CFrame = CFrame.lookAt(pos, pos + moonDir * 100)
                    end
                end)
                local now = os.clock()
                if now - lastMirageLookAt >= 2.0 then
                    lastMirageLookAt = now
                    activateRaceAbility(true)
                end
            else
                raceStatusText = "🏝️ Đã đứng trên đỉnh Mirage — đang chờ trời tối để nhìn Trăng kích Blue Gear..."
            end
        end
    end

    -- Quét ĐÚNG thư mục Trial cụ thể (KHÔNG quét workspace.Map:GetDescendants() gây lag 1 FPS!)
    local function detectActiveTrialRoom(hrp)
        local now = os.clock()
        if cachedTrialFinish and cachedTrialFinish.Parent and (now - lastTrialScanAt) < 1.0 then
            if (cachedTrialFinish.Position - hrp.Position).Magnitude <= 1400 then
                return cachedTrialKind, cachedTrialFinish
            end
        end
        lastTrialScanAt = now
        cachedTrialKind, cachedTrialFinish = nil, nil

        local map = workspace:FindFirstChild("Map")
        if not map then return nil, nil end

        -- 1. Kiểm tra các phòng Trial đích đến (MinkTrial / SkyTrial)
        for _, folderName in ipairs({"MinkTrial", "SkyTrial"}) do
            local folder = map:FindFirstChild(folderName)
            if folder then
                local finish = folder:FindFirstChild("FinishPart", true)
                    or folder:FindFirstChild("Ceiling", true)
                    or folder:FindFirstChild("EndPoint", true)
                if finish and finish:IsA("BasePart") and (finish.Position - hrp.Position).Magnitude <= 1400 then
                    cachedTrialKind, cachedTrialFinish = folderName, finish
                    return folderName, finish
                end
            end
        end

        -- 2. Kiểm tra phòng CyborgTrial (né bom trên cao)
        local cyborgFolder = map:FindFirstChild("CyborgTrial")
        if cyborgFolder then
            local ref = cyborgFolder:FindFirstChildWhichIsA("BasePart", true)
            if ref and (ref.Position - hrp.Position).Magnitude <= 700 then
                cachedTrialKind, cachedTrialFinish = "CyborgTrial", ref
                return "CyborgTrial", ref
            end
        end

        return nil, nil
    end

    local function stepRaceTrial()
        if WorldSea ~= 3 then
            raceStatusText = "Auto Trial V4 chỉ hoạt động tại Biển 3 (Sea 3)."
            return
        end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local race = getRaceName()
        local trialKind, trialPart = detectActiveTrialRoom(hrp)

        -- 1. Phòng Trial vượt ải (Mink / Angel): bay thẳng tới FinishPart chạm đích
        if (trialKind == "MinkTrial" or trialKind == "SkyTrial") and trialPart then
            raceStatusText = "Auto Trial (" .. trialKind .. "): Đang bay thẳng tới đích vượt ải!"
            toTarget(trialPart.CFrame + Vector3.new(0, 3, 0))
            touchPartSafely(trialPart)
            return
        end

        -- 2. Phòng Cyborg Trial: bay lơ lửng cao né toàn bộ bom rơi!
        if trialKind == "CyborgTrial" and trialPart then
            local safeBombPos = Vector3.new(trialPart.Position.X, trialPart.Position.Y + 65, trialPart.Position.Z)
            raceStatusText = "Auto Trial (Cyborg): Đang bay cao né bom an toàn..."
            if (hrp.Position - safeBombPos).Magnitude > 25 then
                toTarget(CFrame.new(safeBombPos))
            else
                holdWaitHover(safeBombPos)
            end
            return
        end

        -- 3. Phòng Shark (Fishman) Trial: tiêu diệt Sea Beast trong phòng Trial
        if race == "Fishman" or race == "Shark" then
            local seaBeasts = workspace:FindFirstChild("SeaBeasts")
            if seaBeasts then
                for _, sb in ipairs(seaBeasts:GetChildren()) do
                    local root = sb:FindFirstChild("HumanoidRootPart") or sb.PrimaryPart
                    local hum = sb:FindFirstChildOfClass("Humanoid")
                    local hpVal = sb:FindFirstChild("Health")
                    local alive = (hum and hum.Health > 0) or (hpVal and hpVal:IsA("NumberValue") and hpVal.Value > 0)
                    if alive and root and (root.Position - hrp.Position).Magnitude <= 1200 then
                        raceStatusText = "Auto Trial (Shark): Đang đánh Trial Sea Beast..."
                        engageTarget(sb, sb.Name, _G.SelectWeapon, false)
                        return
                    end
                end
            end
        end

        -- 4. Phòng Trial đánh quái (Human / Ghoul): tự đánh quái gần nhất trong bán kính 700 studs
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            local closest, bestDist = nil, 700
            for _, mob in ipairs(enemies:GetChildren()) do
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local root = mob:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and root then
                    local d = (root.Position - hrp.Position).Magnitude
                    if d < bestDist then
                        bestDist = d
                        closest = mob
                    end
                end
            end
            if closest then
                raceStatusText = "Auto Trial: Đang tiêu diệt " .. closest.Name .. "..."
                engageTarget(closest, closest.Name, _G.SelectWeapon, false)
                return
            end
        end

        clearFarmTarget()
        raceStatusText = isFullMoonNow()
            and "🌕 Full Moon! Đứng trước Cửa Trial đúng Tộc & bấm kích hoạt Tộc V3 để mở phòng Trial!"
            or "Auto Trial V4: Đang chờ vào phòng Trial (dùng nút Di chuyển tới Cửa Tộc trước giờ Full Moon)."
    end

    function RaceModule.GetRaceDisplay()
        return getRaceDisplayName(getRaceName())
    end

    function RaceModule.CheckFullStatus()
        local race = getRaceName()
        local tier = detectRaceTierLabel(true)
        local mirror = WorldSea == 3 and (checkHasMirrorFractal(true) and "Có ✓" or "Chưa có ✗") or "N/A"
        local mObj, mPos = findMirageIsland()
        local mirageStr = (mObj or mPos) and "Đang xuất hiện ✓" or "Không có"
        local moonStr = isFullMoonNow() and "🌕 FULL MOON!" or (isNightTime() and "🌙 Ban đêm" or "☀️ Ban ngày")
        return string.format(
            "Tộc: %s [%s]\nThời gian: %s | Mirage: %s\nMirror Fractal: %s | Beli: %s\nTrạng thái: %s",
            getRaceDisplayName(race), tier, moonStr, mirageStr, mirror, tostring(getPlayerBeli()), raceStatusText
        )
    end

    function RaceModule.GetStatus()
        local tier = detectRaceTierLabel(false)
        local moonTag = isFullMoonNow() and " • 🌕 FULL MOON" or ""
        return "Tộc hiện tại: " .. getRaceDisplayName(getRaceName()) .. " [" .. tier .. "]" .. moonTag .. "\n" .. raceStatusText
    end

    function RaceModule.ActivateAbility()
        return activateRaceAbility(true)
    end

    function RaceModule.TeleportTo(key)
        task.spawn(function()
            if key == "Alchemist" then
                if WorldSea ~= 2 then notify("Nâng Tộc", "Alchemist ở Biển 2 (Sea 2).", 4); return end
                local pos = resolveLiveNpcPos("Alchemist", ALCHEMIST_POS)
                manualTeleportTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
                invokeCommF("Alchemist", "1")
                notify("Nâng Tộc V2", "Đã bay tới NPC Alchemist (Green Zone).", 4)
            elseif key == "Arowe" then
                if WorldSea ~= 2 then notify("Nâng Tộc", "Arowe ở Biển 2 (Sea 2).", 4); return end
                local pos = resolveLiveNpcPos("Arowe", AROWE_POS)
                manualTeleportTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
                invokeCommF("Wenlocktoad", "1")
                notify("Nâng Tộc V3", "Đã bay tới NPC Arowe (phòng ẩn đồi Diamond).", 4)
            elseif key == "TempleOfTime" then
                if WorldSea ~= 3 then notify("Race V4", "Temple of Time ở Biển 3 (Sea 3).", 4); return end
                invokeCommF("requestEntrance", TEMPLE_OF_TIME_POS)
                task.wait(0.45)
                manualTeleportTo(CFrame.new(TEMPLE_OF_TIME_POS))
                notify("Race V4", "Đã di chuyển tới Temple of Time.", 4)
            elseif key == "GreatTree" then
                if WorldSea ~= 3 then notify("Race V4", "Great Tree ở Biển 3 (Sea 3).", 4); return end
                manualTeleportTo(CFrame.new(GREAT_TREE_TOP_POS))
                notify("Race V4", "Đã bay lên đỉnh Great Tree.", 4)
            elseif key == "Lever" then
                if WorldSea ~= 3 then notify("Race V4", "Cần gạt (Lever) ở Temple of Time (Sea 3).", 4); return end
                invokeCommF("requestEntrance", TEMPLE_OF_TIME_POS)
                task.wait(0.45)
                manualTeleportTo(CFrame.new(LEVER_POS))
                -- Thử tự tương tác với Lever tại Temple of Time nếu đã có Blue Gear
                local map = workspace:FindFirstChild("Map")
                local tot = map and map:FindFirstChild("Temple of Time")
                local lever = tot and (tot:FindFirstChild("Lever", true) or tot:FindFirstChild("PullLever", true))
                if lever then
                    local lp = lever:IsA("BasePart") and lever or lever:FindFirstChildWhichIsA("BasePart", true)
                    if lp then touchPartSafely(lp) end
                end
                notify("Race V4", "Đã tới vị trí Cần Gạt (Pull Lever) tại Temple of Time.", 5)
            elseif key == "RaceDoor" then
                if WorldSea ~= 3 then notify("Race V4", "Cửa Trial ở Temple of Time (Sea 3).", 4); return end
                local race = getRaceName()
                local pos = RACE_DOOR_POS[race] or TEMPLE_OF_TIME_POS
                invokeCommF("requestEntrance", TEMPLE_OF_TIME_POS)
                task.wait(0.45)
                manualTeleportTo(CFrame.new(pos))
                notify("Race V4", "Đã tới cửa Trial của tộc " .. getRaceDisplayName(race) .. ".", 4)
            elseif key == "MirageTop" then
                local mirage, mirageLocPos = findMirageIsland()
                if not mirage and mirageLocPos then
                    manualTeleportTo(CFrame.new(mirageLocPos + Vector3.new(0, 220, 0)))
                    task.wait(0.8)
                    mirage = findMirageIsland()
                end
                local highest = findMirageHighestPart(mirage)
                if highest then
                    manualTeleportTo(highest.CFrame + Vector3.new(0, 8, 0))
                    notify("Race V4 • Mirage", "Đã bay lên đỉnh cao nhất Mirage Island.", 4)
                else
                    notify("Race V4 • Mirage", "Hiện chưa có Mirage Island trong server.", 4)
                end
            end
        end)
    end

    function RaceModule.GetPriorityMode()
        if _G.AutoMirageGear and WorldSea == 3 then
            local mObj, mPos = findMirageIsland()
            if mObj ~= nil or mPos ~= nil then
                return "race_mirage"
            end
        end
        if _G.AutoRaceTrial and WorldSea == 3 then
            return "race_trial"
        end
        if _G.AutoRaceV2 and WorldSea == 2 then
            return "race_v2"
        end
        if _G.AutoRaceV3 and WorldSea == 2 then
            return "race_v3"
        end
        return nil
    end

    -- Vòng thực thi Auto Nâng Tộc V2 / V3 / V4 (ngủ 0.75s khi tắt tất cả công tắc Tộc)
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local anyRaceToggle = _G.AutoMirageGear or _G.AutoRaceTrial or _G.AutoRaceV2 or _G.AutoRaceV3
            local mode = anyRaceToggle and getActiveMovementMode() or nil
            local isRaceMode = mode == "race_mirage" or mode == "race_trial" or mode == "race_v2" or mode == "race_v3"
            task.wait(isRaceMode and 0.12 or 0.75)
            if mode == "race_mirage" then
                runFeature("Auto Mirage Gear", stepMirageGear)
            elseif mode == "race_trial" then
                runFeature("Auto Race Trial", stepRaceTrial)
            elseif mode == "race_v2" then
                runFeature("Auto Race V2", stepRaceV2)
            elseif mode == "race_v3" then
                runFeature("Auto Race V3", stepRaceV3)
            end
        end
    end)

    -- Vòng tự kích hoạt kỹ năng Tộc V3 & Biến hình Awakening V4 khi đầy thanh năng lượng
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(_G.AutoRaceV3Skill and 1.2 or 2.0)
            if _G.AutoRaceV3Skill then
                runFeature("Auto Kỹ năng Tộc", function()
                    activateRaceAbility(false)
                end)
            end
        end
    end)
end)()

-- ====== LOOP 10: Auto Stats ======
local restoreMovementStats, buildSystemDiagnostic
;(function()
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local spent = false
        if _G.AutoStats then
            runFeature("Auto Stats", function()
                local data = getPlayerData()
                local pointsObj = data and data:FindFirstChild("Points")
                if pointsObj and pointsObj.Value > 0 then
                    local statName = _G.StatToUpgrade == "Blox Fruit"
                        and "Demon Fruit" or _G.StatToUpgrade
                    safeCommF("AddPoint", statName, math.min(pointsObj.Value, 3))
                    spent = true
                end
            end)
        end
        task.wait(spent and 0.3 or 1.2)
    end
end)

-- ====== LOOP 11: Auto Farm Chest (ưu tiên ChestModels + chạm tức thì, không quét GetDescendants gây lag) ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeChest = _G.AutoFarmChest and modeCanMove("chest")
        task.wait(activeChest and 0.35 or 0.9)
        if activeChest then
            runFeature("Auto Farm Chest", function()
                local targetChest = nil
                local char = Player.Character
                local rootPart = char and char:FindFirstChild("HumanoidRootPart")
                local closestDist = math.huge

                local function inspectChest(obj)
                    local part = nil
                    if obj:IsA("BasePart") and string.lower(obj.Name):find("chest", 1, true) then
                        part = obj
                    elseif obj:IsA("Model") and string.lower(obj.Name):find("chest", 1, true) then
                        part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                    end
                    if part and part.Parent then
                        local d = rootPart and (part.Position - rootPart.Position).Magnitude or 0
                        if d < closestDist then
                            closestDist = d
                            targetChest = part
                        end
                    end
                end

                local chestModels = workspace:FindFirstChild("ChestModels")
                if chestModels then
                    for _, obj in ipairs(chestModels:GetChildren()) do inspectChest(obj) end
                end
                if not targetChest then
                    for _, obj in ipairs(workspace:GetChildren()) do inspectChest(obj) end
                end

                if targetChest then
                    toTarget(targetChest.CFrame + Vector3.new(0, 2, 0))
                    if rootPart and firetouchinterest and targetChest.Parent then
                        pcall(function()
                            firetouchinterest(rootPart, targetChest, 0)
                            task.wait(0.05)
                            firetouchinterest(rootPart, targetChest, 1)
                        end)
                    end
                    task.wait(0.15)
                end
            end)
        end
    end
end)

-- ====== LOOP 12: Auto Gacha Fruit (mỗi 2 giờ 1 lần, tự đếm ngược & không chạy xen khi đang Raid) ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(_G.AutoGachaFruit and 3 or 5)
        if _G.AutoGachaFruit and FruitStorage and FruitStorage.RollGacha then
            local inRaidNow = type(RuntimeEnv.HAOTOOL_IS_IN_RAID_FN) == "function" and RuntimeEnv.HAOTOOL_IS_IN_RAID_FN() or false
            if (not inRaidNow) and FruitStorage.GetNextGachaWait() <= 0 then
                runFeature("Auto Gacha", function()
                    FruitStorage.RollGacha(false)
                end)
            end
        end
    end
end)

-- ====== LOOP 13: Speed / Jump / Energy ======
local humanoidDefaults = setmetatable({}, {__mode = "k"})
local function rememberHumanoidDefaults(humanoid)
    if humanoid and not humanoidDefaults[humanoid] then
        humanoidDefaults[humanoid] = {
            WalkSpeed = humanoid.WalkSpeed,
            JumpPower = humanoid.JumpPower,
        }
    end
end

function restoreMovementStats(statName)
    local humanoid = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
    local defaults = humanoid and humanoidDefaults[humanoid]
    if not humanoid or not defaults then return end
    if statName == nil or statName == "WalkSpeed" then humanoid.WalkSpeed = defaults.WalkSpeed end
    if statName == nil or statName == "JumpPower" then humanoid.JumpPower = defaults.JumpPower end
end

trackConnection(RunService.RenderStepped:Connect(function()
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if not (_G.WalkSpeedHack or _G.JumpPowerHack or _G.InfiniteEnergy) then return end
    local char = Player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    rememberHumanoidDefaults(humanoid)

    if _G.WalkSpeedHack then humanoid.WalkSpeed = tonumber(_G.WalkSpeedVal) or 50 end
    if _G.JumpPowerHack then humanoid.JumpPower = tonumber(_G.JumpPowerVal) or 100 end

    if _G.InfiniteEnergy then
        local energy = char:FindFirstChild("Energy") or Player:FindFirstChild("Energy")
        if energy and (energy:IsA("NumberValue") or energy:IsA("IntValue")) and energy.Value < 5000 then
            energy.Value = 5000
        end
    end
end))

-- ====== LOOP 14: Infinite Jump ======
trackConnection(UserInputService.JumpRequest:Connect(function()
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if _G.InfiniteJump then
        pcall(function()
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
    end
end))

-- ====== LOOP 15: Anti-AFK (tương thích PC & Mobile) ======
trackConnection(Player.Idled:Connect(function()
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if _G.AntiAFK then
        runFeature("Anti AFK", function()
            local okVU = pcall(function()
                local cam = workspace.CurrentCamera
                local cf = cam and cam.CFrame or CFrame.new()
                VirtualUser:Button2Down(Vector2.new(0, 0), cf)
                task.wait(0.1)
                VirtualUser:Button2Up(Vector2.new(0, 0), cf)
            end)
            if not okVU then
                VirtualInputManager:SendMouseButtonEvent(0, 0, 1, true, game, 0)
                task.wait(0.04)
                VirtualInputManager:SendMouseButtonEvent(0, 0, 1, false, game, 0)
            end
        end)
    end
end))

-- ====== LOOP 16: ESP Update Loop (ngủ hoàn toàn khi tắt tất cả ESP để 0% CPU) ======
task.spawn(function()
    local espWasActive = false
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local anyEsp = _G.ESPPlayer or _G.ESPMob or _G.ESPBoss or _G.FruitESP
            or _G.ESPChest or _G.ESPFlower or _G.ESPIsland
        if not anyEsp then
            if espWasActive then
                espWasActive = false
                pcall(function() pruneESP({}) end)
                if #islandParts > 0 then clearIslandESP() end
            end
            task.wait(2.5)
        else
            espWasActive = true
            task.wait(1.5)
            runFeature("ESP", function()
            local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not rootPart then return end
            local seen = {}
            local maxDistance = math.max(100, tonumber(_G.ESPDistance) or 2000)

            if _G.ESPPlayer then
                for _, plr in ipairs(Players:GetPlayers()) do
                    local char = plr.Character
                    local targetRoot = char and char:FindFirstChild("HumanoidRootPart")
                    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                    local sameTeam = _G.ESPTeamCheck and plr.Team ~= nil and plr.Team == Player.Team
                    if plr ~= Player and targetRoot and humanoid and humanoid.Health > 0 and not sameTeam
                        and (targetRoot.Position - rootPart.Position).Magnitude <= maxDistance then
                        seen[char] = true
                        createESP(char, "player", _G.ESPPlayerColor,
                            plr.DisplayName .. "  HP " .. math.floor(humanoid.Health))
                    end
                end
            end

            local enemies = workspace:FindFirstChild("Enemies")
            if (_G.ESPMob or _G.ESPBoss) and enemies then
                for _, mob in ipairs(enemies:GetChildren()) do
                    local humanoid = mob:FindFirstChildOfClass("Humanoid")
                    local targetRoot = mob:FindFirstChild("HumanoidRootPart")
                    if humanoid and humanoid.Health > 0 and targetRoot
                        and (targetRoot.Position - rootPart.Position).Magnitude <= maxDistance then
                        local lowerName = string.lower(mob.Name)
                        local isBoss = string.find(lowerName, "[boss]", 1, true) ~= nil
                            or string.find(lowerName, "[raid boss]", 1, true) ~= nil
                            or getBossData(mob.Name) ~= nil
                        if isBoss and _G.ESPBoss then
                            seen[mob] = true
                            createESP(mob, "boss", _G.ESPBossColor,
                                "⭐ " .. normalizeMobName(mob.Name) .. "  HP " .. math.floor(humanoid.Health))
                        elseif not isBoss and _G.ESPMob then
                            seen[mob] = true
                            createESP(mob, "mob", _G.ESPMobColor, normalizeMobName(mob.Name))
                        end
                    end
                end
            end

            -- Fruit ESP luôn hiển thị TOÀN BẢN ĐỒ (chỉ hiện trái thật còn tồn tại & chưa bị nhặt)
            if _G.FruitESP then
                for _, fruit in ipairs(getSpawnedFruits(false)) do
                    local handle = getFruitHandle(fruit)
                    if handle and handle:IsDescendantOf(workspace) then
                        seen[fruit] = true
                        createESP(fruit, "fruit", _G.ESPFruitColor, "🍎 " .. fruit.Name)
                    end
                end
            end

            if _G.ESPChest then
                local function markChest(obj)
                    local part = nil
                    if obj:IsA("BasePart") and string.lower(obj.Name):find("chest", 1, true) then
                        part = obj
                    elseif obj:IsA("Model") and string.lower(obj.Name):find("chest", 1, true) then
                        part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                    end
                    if part and (part.Position - rootPart.Position).Magnitude <= maxDistance then
                        seen[part] = true
                        createESP(part, "chest", _G.ESPChestColor, "📦 Chest")
                    end
                end
                local chestFolder = workspace:FindFirstChild("ChestModels")
                if chestFolder then
                    for _, obj in ipairs(chestFolder:GetChildren()) do markChest(obj) end
                end
                for _, obj in ipairs(workspace:GetChildren()) do markChest(obj) end
            end

            if _G.ESPFlower then
                for _, obj in ipairs(workspace:GetChildren()) do
                    local lowerName = string.lower(obj.Name)
                    if string.find(lowerName, "flower", 1, true) or string.find(lowerName, "flora", 1, true) then
                        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                        if part and part.Transparency < 0.95 then
                            seen[part] = true
                            createESP(part, "flower", _G.ESPFlowerColor, "🌸 " .. obj.Name)
                        end
                    end
                end
            end

            pruneESP(seen)
            if _G.ESPIsland and #islandParts == 0 then setIslandESP(true) end
            if not _G.ESPIsland and #islandParts > 0 then clearIslandESP() end
            end)
        end
    end
end)
-- ====== LOOP 17: Auto Dodge ======
local lastDodgeTime = 0
local HazardWords = {"projectile", "bullet", "missile", "blast", "attack", "slash", "beam"}
local function looksLikeHazard(part)
    if not part:IsA("BasePart") or part.Anchored then return false end
    local lowerName = string.lower(part.Name)
    for _, word in ipairs(HazardWords) do
        if string.find(lowerName, word, 1, true) then return true end
    end
    return false
end

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeDodge = _G.AutoDodge and getActiveMovementMode() == nil
        task.wait(activeDodge and 0.15 or 0.8)
        if activeDodge and os.clock() - lastDodgeTime >= 0.8 then
            runFeature("Auto Dodge", function()
                local char = Player.Character
                local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                local rootPart = char and char:FindFirstChild("HumanoidRootPart")
                if not humanoid or humanoid.Health <= 0 or not rootPart then return end

                local effectsFolder = workspace:FindFirstChild("Effects")
                if effectsFolder then
                    for _, obj in ipairs(effectsFolder:GetChildren()) do
                        local part = obj:IsA("BasePart") and obj or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")))
                        if part and looksLikeHazard(part) and (part.Position - rootPart.Position).Magnitude < 28 then
                            local side = math.random(0, 1) == 0 and -10 or 10
                            rootPart.CFrame = rootPart.CFrame * CFrame.new(side, 0, 0)
                            rootPart.AssemblyLinearVelocity = Vector3.zero
                            lastDodgeTime = os.clock()
                            return
                        end
                    end
                end
            end)
        end
    end
end)
-- ====== LOOP 18: Server Hop khi hết mob/trái ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(30)
        if _G.ServerHopNoFruit then
            runFeature("Server Hop Fruit", function()
                local hasFruit = #getSpawnedFruits() > 0
                if not hasFruit then
                    notify("Đổi máy chủ", "Không có Trái, đang chuyển máy chủ ít người...", 3)
                    task.wait(2)
                    serverHop(true, _G.LowServerMaxPlayers)
                end
            end)
        end
    end
end)

-- ====== Sự kiện khi chết → thông báo + tiếp tục farm ======
trackConnection(Player.CharacterAdded:Connect(function(char)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    task.wait(1)
    if _G.AutoChooseTeam and not teamIsSelected() then
        choosePreferredTeam(false)
    end
    if _G.AutoFarmLevel or _G.AutoFarmMastery or _G.AutoFarmBoss then
        notify("💀 Đã hồi sinh", "Tiếp tục hoạt động tự động...", 3)
    end
end))

function buildSystemDiagnostic()
    local passed, failed, notes = 0, {}, {}
    local function check(name, condition)
        if condition then
            passed = passed + 1
        else
            table.insert(failed, name)
        end
    end

    local char = Player.Character
    check("Nhân vật", char and char:FindFirstChildOfClass("Humanoid")
        and char:FindFirstChild("HumanoidRootPart"))
    check("Player.Data.Level", Player:FindFirstChild("Data")
        and Player.Data:FindFirstChild("Level"))
    check("Remote CommF_", ReplicatedStorage:FindFirstChild("Remotes")
        and ReplicatedStorage.Remotes:FindFirstChild("CommF_"))
    check("Folder Enemies", workspace:FindFirstChild("Enemies"))
    check("Dữ liệu quest Sea hiện tại", getQuestData(
        getPlayerLevel()
    ) ~= nil)
    check("VirtualInputManager", VirtualInputManager ~= nil)

    if type(firetouchinterest) ~= "function" then
        table.insert(notes, "Nhặt trái: dùng fallback chạm trực tiếp")
    end
    if type(fireclickdetector) ~= "function" then
        table.insert(notes, "Raid: cần tự bấm nút khởi động")
    end
    if not teleportReloadReady then
        table.insert(notes, "Đổi server: executor không hỗ trợ tự nạp")
    end

    local runtimeErrors = {}
    for featureName, info in pairs(featureErrors) do
        table.insert(runtimeErrors, featureName .. ": " .. tostring(info.Message))
    end
    table.sort(runtimeErrors)

    if RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR then
        table.insert(notes, "Lỗi khởi động: " .. tostring(RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR))
    end

    local status = "Kiểm tra lõi: " .. passed .. "/" .. (passed + #failed)
    if #failed > 0 then status = status .. "\nThiếu: " .. table.concat(failed, ", ") end
    if #notes > 0 then status = status .. "\nLưu ý: " .. table.concat(notes, "; ") end
    if #runtimeErrors > 0 then
        status = status .. "\nLỗi gần nhất: " .. table.concat(runtimeErrors, " | ")
    else
        status = status .. "\nKhông ghi nhận lỗi vòng chạy."
    end
    status = status .. "\nChế độ di chuyển: " .. tostring(getActiveMovementMode() or "không")
    status = status .. "\nFarm: " .. tostring(lastFarmStatus)
    status = status .. "\nTrái: " .. tostring(lastFruitStatus)
    status = status .. "\nĐánh: " .. tostring(lastAttackMethod)
    return status
end
end)()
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
                    local statusTitle = (perf and perf.GetActivityInfo and perf.GetActivityInfo())
                        or tostring(getActiveMovementMode() or "Đang chờ")
                    fText.Text = string.format(
                        "[●] %s  |  SEA-%d  |  LV.%d  |  %d FPS  |  %dms",
                        statusTitle,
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
        if v and not changingCoreFarmMode then
            changingCoreFarmMode = true
            disableOtherCoreFarm("AutoFarmMastery", "AutoFarmMastery")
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
    Default = _G.AutoFarmBone,
    Callback = function(v) _G.AutoFarmBone = v end,
})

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

local ElectricV1Section = UITabs.RaceQuest:AddSection("⚡ Nhiệm vụ & Mua Electric V1 (Update 30)")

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

Secret3000Section:AddToggle("AutoSecret3000Toggle", {
    Title = "🤖 Bật AUTO Làm Nhiệm Vụ Level 3000 (Tối ưu nhất)",
    Description = "Ưu tiên làm các bí mật nhanh nhất trước (Frozen Ice -> Pirate Windmill -> Desert Hasan/Runes/Cactus -> Colosseum 3 đợt & Tượng -> Prison -> Magma -> Fountain) + tự sửa lỗi NPC chỉ cộng +2 cấp!",
    Default = _G.AutoSecret3000,
    Callback = function(v)
        _G.AutoSecret3000 = v
        RuntimeEnv._modeCacheAt = 0
        if not v then
            stopFarmMovement()
        elseif WorldSea ~= 1 and not _G.AutoSecret3000Patrol then
            notify("🌟 Auto NV Lv 3000", "Hãy bật 'Tự về Biển 1 & tuần tra 13 đảo' hoặc bấm nút 'Về Biển 1' bên dưới!", 5)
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

local secret3000Islands = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetIslandNames and RuntimeEnv.HAOTOOL_SECRET3000.GetIslandNames()) or {"Auto (Tuần tra toàn bộ 13 đảo)"}
local selectedSecretIsland = table.find(secret3000Islands, _G.SelectedSecretIsland) and _G.SelectedSecretIsland or secret3000Islands[1]
_G.SelectedSecretIsland = selectedSecretIsland

local secretGuideParagraph = Secret3000Section:AddParagraph({
    Title = "📖 Hướng dẫn 3 Bí mật của Đảo đang chọn (40 Bí mật = +200 Lv)",
    Content = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide(selectedSecretIsland)) or "",
})

Secret3000Section:AddDropdown("Secret3000IslandDrop", {
    Title = "Chế độ / Đảo Biển 1 (13 Đảo có Bí mật)",
    Values = secret3000Islands,
    Default = selectedSecretIsland,
    Callback = function(v)
        if type(v) == "string" and v ~= "" then
            selectedSecretIsland = v
            _G.SelectedSecretIsland = v
            if secretGuideParagraph and secretGuideParagraph.SetDesc and RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetGuide then
                pcall(function() secretGuideParagraph:SetDesc(RuntimeEnv.HAOTOOL_SECRET3000.GetGuide(v)) end)
            end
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
    Title = "⭐ Hỏi Secrets Master (Xem & Khóa Boss Thức Tỉnh giờ này)",
    Description = "Bay tới tầng 2 Middle Town, hỏi Secrets Master và tự khóa đảo có Boss Thức Tỉnh làm ưu tiên #1.",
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
local PerformanceSection = MiscTab:AddSection("🚀 Hiệu năng & Tối ưu mượt (FPS Boost)")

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
        AutoFPSBoostToggle = "AutoFPSBoost",
        AutoClearVFXToggle = "AutoClearVFX",
        HideDamageCounterToggle = "HideDamageCounter",
        Disable3DRenderToggle = "Disable3DRender",
        TargetFPSCapDrop = "TargetFPSCap",
        AutoUpdateFromGit = "AutoUpdateFromGit",
        GitUrlInput = "HAOTOOL_GIT_URL",
        AutoFarmObs = "AutoFarmObs",
        AutoFarmBone = "AutoFarmBone",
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
        AutoSecret3000Toggle = "AutoSecret3000",
        AutoSecret3000PatrolToggle = "AutoSecret3000Patrol",
        AutoSecret3000HopToggle = "AutoSecret3000Hop",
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
]========]

local HAOTOOL_FLUENT_SOURCE = [==========[
--[[
    Fluent Interface Suite
    This script is not intended to be modified.
    To view the source code, see the 'src' folder on GitHub!

    Author: dawid
    License: MIT
    GitHub: https://github.com/dawid-scripts/Fluent
--]]

local a,b={{1,'ModuleScript',{'MainModule'},{{18,'ModuleScript',{'Creator'}},{28,'ModuleScript',{'Icons'}},{47,'ModuleScript',{'Themes'},{{50,'ModuleScript',{'Dark'}},{52,'ModuleScript',{'Light'}},{51,'ModuleScript',{'Darker'}},{53,'ModuleScript',{'Rose'}},{49,'ModuleScript',{'Aqua'}},{48,'ModuleScript',{'Amethyst'}},{54,'ModuleScript',{'Hacker'}}}},{19,'ModuleScript',{'Elements'},{{21,'ModuleScript',{'Colorpicker'}},{27,'ModuleScript',{'Toggle'}},{23,'ModuleScript',{'Input'}},{20,'ModuleScript',{'Button'}},{25,'ModuleScript',{'Paragraph'}},{22,'ModuleScript',{'Dropdown'}},{26,'ModuleScript',{'Slider'}},{24,'ModuleScript',{'Keybind'}}}},{29,'Folder',{'Packages'},{{30,'ModuleScript',{'Flipper'},{{33,'ModuleScript',{'GroupMotor'}},{46,'ModuleScript',{'isMotor.spec'}},{39,'ModuleScript',{'Signal'}},{40,'ModuleScript',{'Signal.spec'}},{45,'ModuleScript',{'isMotor'}},{36,'ModuleScript',{'Instant.spec'}},{44,'ModuleScript',{'Spring.spec'}},{42,'ModuleScript',{'SingleMotor.spec'}},{38,'ModuleScript',{'Linear.spec'}},{31,'ModuleScript',{'BaseMotor'}},{43,'ModuleScript',{'Spring'}},{35,'ModuleScript',{'Instant'}},{37,'ModuleScript',{'Linear'}},{41,'ModuleScript',{'SingleMotor'}},{34,'ModuleScript',{'GroupMotor.spec'}},{32,'ModuleScript',{'BaseMotor.spec'}}}}}},{2,'ModuleScript',{'Acrylic'},{{3,'ModuleScript',{'AcrylicBlur'}},{5,'ModuleScript',{'CreateAcrylic'}},{6,'ModuleScript',{'Utils'}},{4,'ModuleScript',{'AcrylicPaint'}}}},{7,'Folder',{'Components'},{{9,'ModuleScript',{'Button'}},{12,'ModuleScript',{'Notification'}},{13,'ModuleScript',{'Section'}},{17,'ModuleScript',{'Window'}},{14,'ModuleScript',{'Tab'}},{10,'ModuleScript',{'Dialog'}},{8,'ModuleScript',{'Assets'}},{16,'ModuleScript',{'TitleBar'}},{15,'ModuleScript',{'Textbox'}},{11,'ModuleScript',{'Element'}}}}}}}local aa={function()local c,d,e,f,g=b(1)local h,i,j,k,l,m=game:GetService'Lighting',game:GetService'RunService',game:GetService'Players'.LocalPlayer,game:GetService'UserInputService',game:GetService'TweenService',game:GetService'Workspace'.CurrentCamera local n,o=j:GetMouse(),d local p,q,r,s=e(o.Creator),e(o.Elements),e(o.Acrylic),o.Components local t,u,v=e(s.Notification),p.New,protectgui or(syn and syn.protect_gui)or function()end local w=u('ScreenGui',{Parent=i:IsStudio()and j.PlayerGui or game:GetService'CoreGui'})v(w)t:Init(w)local x={Version='1.1.0',OpenFrames={},Options={},Themes=e(o.Themes).Names,Window=nil,WindowFrame=nil,Unloaded=false,Theme='Dark',DialogOpen=false,UseAcrylic=false,Acrylic=false,Transparency=true,MinimizeKeybind=nil,MinimizeKey=Enum.KeyCode.LeftControl,GUI=w}function x.SafeCallback(y,z,...)if not z then return end local A,B=pcall(z,...)if not A then local C,D=B:find':%d+: 'if not D then return x:Notify{Title='Interface',Content='Callback error',SubContent=B,Duration=5}end return x:Notify{Title='Interface',Content='Callback error',SubContent=B:sub(D+1),Duration=5}end end function x.Round(y,z,A)if A==0 then return math.floor(z)end z=tostring(z)return z:find'%.'and tonumber(z:sub(1,z:find'%.'+A))or z end local y=e(o.Icons).assets function x.GetIcon(z,A)if A~=nil and y['lucide-'..A]then return y['lucide-'..A]end return nil end local z={}z.__index=z z.__namecall=function(A,B,...)return z[B](...)end for A,B in ipairs(q)do z['Add'..B.__type]=function(C,D,E)B.Container=C.Container B.Type=C.Type B.ScrollFrame=C.ScrollFrame B.Library=x return B:New(D,E)end end x.Elements=z function x.CreateWindow(C,D)assert(D.Title,'Window - Missing Title')if x.Window then print'You cannot create more than one window.'return end x.MinimizeKey=D.MinimizeKey x.UseAcrylic=D.Acrylic if D.Acrylic then r.init()end local E=e(s.Window){Parent=w,Size=D.Size,Title=D.Title,SubTitle=D.SubTitle,TabWidth=D.TabWidth}x.Window=E x:SetTheme(D.Theme)return E end function x.SetTheme(C,D)if x.Window and table.find(x.Themes,D)then x.Theme=D p.UpdateTheme()end end function x.Destroy(C)if x.Window then x.Unloaded=true if x.UseAcrylic then x.Window.AcrylicPaint.Model:Destroy()end p.Disconnect()x.GUI:Destroy()end end function x.ToggleAcrylic(C,D)if x.Window then if x.UseAcrylic then x.Acrylic=D x.Window.AcrylicPaint.Model.Transparency=D and 0.98 or 1 if D then r.Enable()else r.Disable()end end end end function x.ToggleTransparency(C,D)if x.Window then x.Window.AcrylicPaint.Frame.Background.BackgroundTransparency=D and 0.35 or 0 end end function x.Notify(C,D)return t:New(D)end if getgenv then getgenv().Fluent=x end return x end,function()local c,d,e,f,g=b(2)local h={AcrylicBlur=e(d.AcrylicBlur),CreateAcrylic=e(d.CreateAcrylic),AcrylicPaint=e(d.AcrylicPaint)}function h.init()local i=Instance.new'DepthOfFieldEffect'i.FarIntensity=0 i.InFocusRadius=0.1 i.NearIntensity=1 local j={}function h.Enable()for k,l in pairs(j)do l.Enabled=false end i.Parent=game:GetService'Lighting'end function h.Disable()for k,l in pairs(j)do l.Enabled=l.enabled end i.Parent=nil end local k=function()local k=function(k)if k:IsA'DepthOfFieldEffect'then j[k]={enabled=k.Enabled}end end for l,m in pairs(game:GetService'Lighting':GetChildren())do k(m)end if game:GetService'Workspace'.CurrentCamera then for n,o in pairs(game:GetService'Workspace'.CurrentCamera:GetChildren())do k(o)end end end k()h.Enable()end return h end,function()local c,d,e,f,g=b(3)local h,i,j,k=e(d.Parent.Parent.Creator),e(d.Parent.CreateAcrylic),unpack(e(d.Parent.Utils))local l=function(l)local m={}l=l or 0.001 local n,o={topLeft=Vector2.new(),topRight=Vector2.new(),bottomRight=Vector2.new()},i()o.Parent=workspace local p,q=function(p,q)n.topLeft=q n.topRight=q+Vector2.new(p.X,0)n.bottomRight=q+p end,function()local p=game:GetService'Workspace'.CurrentCamera if p then p=p.CFrame end local q=p if not q then q=CFrame.new()end local r,s,t,u=q,n.topLeft,n.topRight,n.bottomRight local v,w,x=j(s,l),j(t,l),j(u,l)local y,z=(w-v).Magnitude,(w-x).Magnitude o.CFrame=CFrame.fromMatrix((v+x)/2,r.XVector,r.YVector,r.ZVector)o.Mesh.Scale=Vector3.new(y,z,0)end local r,s=function(r)local s=k()local t,u=r.AbsoluteSize-Vector2.new(s,s),r.AbsolutePosition+Vector2.new(s/2,s/2)p(t,u)task.spawn(q)end,function()local r=game:GetService'Workspace'.CurrentCamera if not r then return end table.insert(m,r:GetPropertyChangedSignal'CFrame':Connect(q))table.insert(m,r:GetPropertyChangedSignal'ViewportSize':Connect(q))table.insert(m,r:GetPropertyChangedSignal'FieldOfView':Connect(q))task.spawn(q)end o.Destroying:Connect(function()for t,u in m do pcall(function()u:Disconnect()end)end end)s()return r,o end return function(m)local n,o,p={},l(m)local q=h.New('Frame',{BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})h.AddSignal(q:GetPropertyChangedSignal'AbsolutePosition',function()o(q)end)h.AddSignal(q:GetPropertyChangedSignal'AbsoluteSize',function()o(q)end)n.AddParent=function(r)h.AddSignal(r:GetPropertyChangedSignal'Visible',function()n.SetVisibility(r.Visible)end)end n.SetVisibility=function(r)p.Transparency=r and 0.98 or 1 end n.Frame=q n.Model=p return n end end,function()local c,d,e,f,g=b(4)local h,i=e(d.Parent.Parent.Creator),e(d.Parent.AcrylicBlur)local j=h.New return function(k)local l={}l.Frame=j('Frame',{Size=UDim2.fromScale(1,1),BackgroundTransparency=0.9,BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0},{j('ImageLabel',{Image='rbxassetid://8992230677',ScaleType='Slice',SliceCenter=Rect.new(Vector2.new(99,99),Vector2.new(99,99)),AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.new(1,120,1,116),Position=UDim2.new(0.5,0,0.5,0),BackgroundTransparency=1,ImageColor3=Color3.fromRGB(0,0,0),ImageTransparency=0.7}),j('UICorner',{CornerRadius=UDim.new(0,8)}),j('Frame',{BackgroundTransparency=0.45,Size=UDim2.fromScale(1,1),Name='Background',ThemeTag={BackgroundColor3='AcrylicMain'}},{j('UICorner',{CornerRadius=UDim.new(0,8)})}),j('Frame',{BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=0.4,Size=UDim2.fromScale(1,1)},{j('UICorner',{CornerRadius=UDim.new(0,8)}),j('UIGradient',{Rotation=90,ThemeTag={Color='AcrylicGradient'}})}),j('ImageLabel',{Image='rbxassetid://9968344105',ImageTransparency=0.98,ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.new(0,128,0,128),Size=UDim2.fromScale(1,1),BackgroundTransparency=1},{j('UICorner',{CornerRadius=UDim.new(0,8)})}),j('ImageLabel',{Image='rbxassetid://9968344227',ImageTransparency=0.9,ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.new(0,128,0,128),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ThemeTag={ImageTransparency='AcrylicNoise'}},{j('UICorner',{CornerRadius=UDim.new(0,8)})}),j('Frame',{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=2},{j('UICorner',{CornerRadius=UDim.new(0,8)}),j('UIStroke',{Transparency=0.5,Thickness=1,ThemeTag={Color='AcrylicBorder'}})})})local m if e(d.Parent.Parent).UseAcrylic then m=i()m.Frame.Parent=l.Frame l.Model=m.Model l.AddParent=m.AddParent l.SetVisibility=m.SetVisibility end return l end end,function()local c,d,e,f,g=b(5)local h=d.Parent.Parent local i=e(h.Creator)local j=function()local j=i.New('Part',{Name='Body',Color=Color3.new(0,0,0),Material=Enum.Material.Glass,Size=Vector3.new(1,1,0),Anchored=true,CanCollide=false,Locked=true,CastShadow=false,Transparency=0.98},{i.New('SpecialMesh',{MeshType=Enum.MeshType.Brick,Offset=Vector3.new(0,0,-1E-6)})})return j end return j end,function()local c,d,e,f,g=b(6)local h,i=function(h,i,j,k,l)return(h-i)*(l-k)/(j-i)+k end,function(h,i)local j=game:GetService'Workspace'.CurrentCamera:ScreenPointToRay(h.X,h.Y)return j.Origin+j.Direction*i end local j=function()local j=game:GetService'Workspace'.CurrentCamera.ViewportSize.Y return h(j,0,2560,8,56)end return{i,j}end,[8]=function()local c,d,e,f,g=b(8)return{Close='rbxassetid://9886659671',Min='rbxassetid://9886659276',Max='rbxassetid://9886659406',Restore='rbxassetid://9886659001'}end,[9]=function()local c,d,e,f,g=b(9)local h=d.Parent.Parent local i,j=e(h.Packages.Flipper),e(h.Creator)local k,l=j.New,i.Spring.new return function(m,n,o)o=o or false local p={}p.Title=k('TextLabel',{FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',TextColor3=Color3.fromRGB(200,200,200),TextSize=14,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,BackgroundColor3=Color3.fromRGB(255,255,255),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ThemeTag={TextColor3='Text'}})p.HoverFrame=k('Frame',{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ThemeTag={BackgroundColor3='Hover'}},{k('UICorner',{CornerRadius=UDim.new(0,4)})})p.Frame=k('TextButton',{Size=UDim2.new(0,0,0,32),Parent=n,ThemeTag={BackgroundColor3='DialogButton'}},{k('UICorner',{CornerRadius=UDim.new(0,4)}),k('UIStroke',{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Transparency=0.65,ThemeTag={Color='DialogButtonBorder'}}),p.HoverFrame,p.Title})local q,r=j.SpringMotor(1,p.HoverFrame,'BackgroundTransparency',o)j.AddSignal(p.Frame.MouseEnter,function()r(0.97)end)j.AddSignal(p.Frame.MouseLeave,function()r(1)end)j.AddSignal(p.Frame.MouseButton1Down,function()r(1)end)j.AddSignal(p.Frame.MouseButton1Up,function()r(0.97)end)return p end end,[10]=function()local c,d,e,f,g=b(10)local h,i,j,k=game:GetService'UserInputService',game:GetService'Players'.LocalPlayer:GetMouse(),game:GetService'Workspace'.CurrentCamera,d.Parent.Parent local l,m=e(k.Packages.Flipper),e(k.Creator)local n,o,p,q=l.Spring.new,l.Instant.new,m.New,{Window=nil}function q.Init(r,s)q.Window=s return q end function q.Create(r)local s={Buttons=0}s.TintFrame=p('TextButton',{Text='',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(0,0,0),BackgroundTransparency=1,Parent=q.Window.Root},{p('UICorner',{CornerRadius=UDim.new(0,8)})})local t,u=m.SpringMotor(1,s.TintFrame,'BackgroundTransparency',true)s.ButtonHolder=p('Frame',{Size=UDim2.new(1,-40,1,-40),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1},{p('UIListLayout',{Padding=UDim.new(0,10),FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder})})s.ButtonHolderFrame=p('Frame',{Size=UDim2.new(1,0,0,70),Position=UDim2.new(0,0,1,-70),ThemeTag={BackgroundColor3='DialogHolder'}},{p('Frame',{Size=UDim2.new(1,0,0,1),ThemeTag={BackgroundColor3='DialogHolderLine'}}),s.ButtonHolder})s.Title=p('TextLabel',{FontFace=Font.new('rbxasset://fonts/families/GothamSSm.json',Enum.FontWeight.SemiBold,Enum.FontStyle.Normal),Text='Dialog',TextColor3=Color3.fromRGB(240,240,240),TextSize=22,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,0,0,22),Position=UDim2.fromOffset(20,25),BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,ThemeTag={TextColor3='Text'}})s.Scale=p('UIScale',{Scale=1})local v,w=m.SpringMotor(1.1,s.Scale,'Scale')s.Root=p('CanvasGroup',{Size=UDim2.fromOffset(300,165),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),GroupTransparency=1,Parent=s.TintFrame,ThemeTag={BackgroundColor3='Dialog'}},{p('UICorner',{CornerRadius=UDim.new(0,8)}),p('UIStroke',{Transparency=0.5,ThemeTag={Color='DialogBorder'}}),s.Scale,s.Title,s.ButtonHolderFrame})local x,y=m.SpringMotor(1,s.Root,'GroupTransparency')function s.Open(z)e(k).DialogOpen=true s.Scale.Scale=1.1 u(0.75)y(0)w(1)end function s.Close(z)e(k).DialogOpen=false u(1)y(1)w(1.1)s.Root.UIStroke:Destroy()task.wait(0.15)s.TintFrame:Destroy()end function s.Button(z,A,B)s.Buttons=s.Buttons+1 A=A or'Button'B=B or function()end local C=e(k.Components.Button)('',s.ButtonHolder,true)C.Title.Text=A for D,E in next,s.ButtonHolder:GetChildren()do if E:IsA'TextButton'then E.Size=UDim2.new(1/s.Buttons,-(((s.Buttons-1)*10)/s.Buttons),0,32)end end m.AddSignal(C.Frame.MouseButton1Click,function()e(k):SafeCallback(B)pcall(function()s:Close()end)end)return C end return s end return q end,[11]=function()local c,d,e,f,g=b(11)local h=d.Parent.Parent local i,j=e(h.Packages.Flipper),e(h.Creator)local k,l=j.New,i.Spring.new return function(m,n,o,p)local q={}q.TitleLabel=k('TextLabel',{FontFace=Font.new('rbxasset://fonts/families/GothamSSm.json',Enum.FontWeight.Medium,Enum.FontStyle.Normal),Text=m,TextColor3=Color3.fromRGB(240,240,240),TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,0,0,14),BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,ThemeTag={TextColor3='Text'}})q.DescLabel=k('TextLabel',{FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',Text=n,TextColor3=Color3.fromRGB(200,200,200),TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundColor3=Color3.fromRGB(255,255,255),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Size=UDim2.new(1,0,0,14),ThemeTag={TextColor3='SubText'}})q.LabelHolder=k('Frame',{AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-28,0,0)},{k('UIListLayout',{SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Center}),k('UIPadding',{PaddingBottom=UDim.new(0,13),PaddingTop=UDim.new(0,13)}),q.TitleLabel,q.DescLabel})q.Border=k('UIStroke',{Transparency=0.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=Color3.fromRGB(0,0,0),ThemeTag={Color='ElementBorder'}})q.Frame=k('TextButton',{Size=UDim2.new(1,0,0,0),BackgroundTransparency=0.89,BackgroundColor3=Color3.fromRGB(130,130,130),Parent=o,AutomaticSize=Enum.AutomaticSize.Y,Text='',LayoutOrder=7,ThemeTag={BackgroundColor3='Element',BackgroundTransparency='ElementTransparency'}},{k('UICorner',{CornerRadius=UDim.new(0,4)}),q.Border,q.LabelHolder})function q.SetTitle(r,s)q.TitleLabel.Text=s end function q.SetDesc(r,s)if s==nil then s=''end if s==''then q.DescLabel.Visible=false else q.DescLabel.Visible=true end q.DescLabel.Text=s end function q.Destroy(r)q.Frame:Destroy()end q:SetTitle(m)q:SetDesc(n)if p then local r,s,t=h.Themes,j.SpringMotor(j.GetThemeProperty'ElementTransparency',q.Frame,'BackgroundTransparency',false,true)j.AddSignal(q.Frame.MouseEnter,function()t(j.GetThemeProperty'ElementTransparency'-j.GetThemeProperty'HoverChange')end)j.AddSignal(q.Frame.MouseLeave,function()t(j.GetThemeProperty'ElementTransparency')end)j.AddSignal(q.Frame.MouseButton1Down,function()t(j.GetThemeProperty'ElementTransparency'+j.GetThemeProperty'HoverChange')end)j.AddSignal(q.Frame.MouseButton1Up,function()t(j.GetThemeProperty'ElementTransparency'-j.GetThemeProperty'HoverChange')end)end return q end end,[12]=function()local c,d,e,f,g=b(12)local h=d.Parent.Parent local i,j,k=e(h.Packages.Flipper),e(h.Creator),e(h.Acrylic)local l,m,n,o=i.Spring.new,i.Instant.new,j.New,{}function o.Init(p,q)o.Holder=n('Frame',{Position=UDim2.new(1,-30,1,-30),Size=UDim2.new(0,310,1,-30),AnchorPoint=Vector2.new(1,1),BackgroundTransparency=1,Parent=q},{n('UIListLayout',{HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Bottom,Padding=UDim.new(0,20)})})end function o.New(p,q)q.Title=q.Title or'Title'q.Content=q.Content or'Content'q.SubContent=q.SubContent or''q.Duration=q.Duration or nil q.Buttons=q.Buttons or{}local r={Closed=false}r.AcrylicPaint=k.AcrylicPaint()r.Title=n('TextLabel',{Position=UDim2.new(0,14,0,17),Text=q.Title,RichText=true,TextColor3=Color3.fromRGB(255,255,255),TextTransparency=0,FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',TextSize=13,TextXAlignment='Left',TextYAlignment='Center',Size=UDim2.new(1,-12,0,12),TextWrapped=true,BackgroundTransparency=1,ThemeTag={TextColor3='Text'}})r.ContentLabel=n('TextLabel',{FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',Text=q.Content,TextColor3=Color3.fromRGB(240,240,240),TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,AutomaticSize=Enum.AutomaticSize.Y,Size=UDim2.new(1,0,0,14),BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,TextWrapped=true,ThemeTag={TextColor3='Text'}})r.SubContentLabel=n('TextLabel',{FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',Text=q.SubContent,TextColor3=Color3.fromRGB(240,240,240),TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,AutomaticSize=Enum.AutomaticSize.Y,Size=UDim2.new(1,0,0,14),BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,TextWrapped=true,ThemeTag={TextColor3='SubText'}})r.LabelHolder=n('Frame',{AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Position=UDim2.fromOffset(14,40),Size=UDim2.new(1,-28,0,0)},{n('UIListLayout',{SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,3)}),r.ContentLabel,r.SubContentLabel})r.CloseButton=n('TextButton',{Text='',Position=UDim2.new(1,-14,0,13),Size=UDim2.fromOffset(20,20),AnchorPoint=Vector2.new(1,0),BackgroundTransparency=1},{n('ImageLabel',{Image=e(d.Parent.Assets).Close,Size=UDim2.fromOffset(16,16),Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),BackgroundTransparency=1,ThemeTag={ImageColor3='Text'}})})r.Root=n('Frame',{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0),Position=UDim2.fromScale(1,0)},{r.AcrylicPaint.Frame,r.Title,r.CloseButton,r.LabelHolder})if q.Content==''then r.ContentLabel.Visible=false end if q.SubContent==''then r.SubContentLabel.Visible=false end r.Holder=n('Frame',{BackgroundTransparency=1,Size=UDim2.new(1,0,0,200),Parent=o.Holder},{r.Root})local s=i.GroupMotor.new{Scale=1,Offset=60}s:onStep(function(t)r.Root.Position=UDim2.new(t.Scale,t.Offset,0,0)end)j.AddSignal(r.CloseButton.MouseButton1Click,function()r:Close()end)function r.Open(t)local u=r.LabelHolder.AbsoluteSize.Y r.Holder.Size=UDim2.new(1,0,0,58+u)s:setGoal{Scale=l(0,{frequency=5}),Offset=l(0,{frequency=5})}end function r.Close(t)if not r.Closed then r.Closed=true task.spawn(function()s:setGoal{Scale=l(1,{frequency=5}),Offset=l(60,{frequency=5})}task.wait(0.4)if e(h).UseAcrylic then r.AcrylicPaint.Model:Destroy()end r.Holder:Destroy()end)end end r:Open()if q.Duration then task.delay(q.Duration,function()r:Close()end)end return r end return o end,[13]=function()local c,d,e,f,g=b(13)local h=d.Parent.Parent local i=e(h.Creator)local j=i.New return function(k,l)local m={}m.Layout=j('UIListLayout',{Padding=UDim.new(0,5)})m.Container=j('Frame',{Size=UDim2.new(1,0,0,26),Position=UDim2.fromOffset(0,24),BackgroundTransparency=1},{m.Layout})m.Root=j('Frame',{BackgroundTransparency=1,Size=UDim2.new(1,0,0,26),LayoutOrder=7,Parent=l},{j('TextLabel',{RichText=true,Text=k,TextTransparency=0,FontFace=Font.new('rbxassetid://12187365364',Enum.FontWeight.SemiBold,Enum.FontStyle.Normal),TextSize=18,TextXAlignment='Left',TextYAlignment='Center',Size=UDim2.new(1,-16,0,18),Position=UDim2.fromOffset(0,2),ThemeTag={TextColor3='Text'}}),m.Container})i.AddSignal(m.Layout:GetPropertyChangedSignal'AbsoluteContentSize',function()m.Container.Size=UDim2.new(1,0,0,m.Layout.AbsoluteContentSize.Y)m.Root.Size=UDim2.new(1,0,0,m.Layout.AbsoluteContentSize.Y+25)end)return m end end,[14]=function()local c,d,e,f,g=b(14)local h=d.Parent.Parent local i,j=e(h.Packages.Flipper),e(h.Creator)local k,l,m,n,o=j.New,i.Spring.new,i.Instant.new,h.Components,{Window=nil,Tabs={},Containers={},SelectedTab=0,TabCount=0}function o.Init(p,q)o.Window=q return o end function o.GetCurrentTabPos(p)local q,r=o.Window.TabHolder.AbsolutePosition.Y,o.Tabs[o.SelectedTab].Frame.AbsolutePosition.Y return r-q end function o.New(p,q,r,s)local t,u=e(h),o.Window local v=t.Elements o.TabCount=o.TabCount+1 local w,x=o.TabCount,{Selected=false,Name=q,Type='Tab'}if t:GetIcon(r)then r=t:GetIcon(r)end if r==''or nil then r=nil end x.Frame=k('TextButton',{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1,Parent=s,ThemeTag={BackgroundColor3='Tab'}},{k('UICorner',{CornerRadius=UDim.new(0,6)}),k('TextLabel',{AnchorPoint=Vector2.new(0,0.5),Position=r and UDim2.new(0,30,0.5,0)or UDim2.new(0,12,0.5,0),Text=q,RichText=true,TextColor3=Color3.fromRGB(255,255,255),TextTransparency=0,FontFace=Font.new('rbxasset://fonts/families/GothamSSm.json',Enum.FontWeight.Regular,Enum.FontStyle.Normal),TextSize=12,TextXAlignment='Left',TextYAlignment='Center',Size=UDim2.new(1,-12,1,0),BackgroundTransparency=1,ThemeTag={TextColor3='Text'}}),k('ImageLabel',{AnchorPoint=Vector2.new(0,0.5),Size=UDim2.fromOffset(16,16),Position=UDim2.new(0,8,0.5,0),BackgroundTransparency=1,Image=r and r or nil,ThemeTag={ImageColor3='Text'}})})local y=k('UIListLayout',{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})x.ContainerFrame=k('ScrollingFrame',{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Parent=u.ContainerHolder,Visible=false,BottomImage='rbxassetid://6889812791',MidImage='rbxassetid://6889812721',TopImage='rbxassetid://6276641225',ScrollBarImageColor3=Color3.fromRGB(255,255,255),ScrollBarImageTransparency=0.95,ScrollBarThickness=3,BorderSizePixel=0,CanvasSize=UDim2.fromScale(0,0),ScrollingDirection=Enum.ScrollingDirection.Y},{y,k('UIPadding',{PaddingRight=UDim.new(0,10),PaddingLeft=UDim.new(0,1),PaddingTop=UDim.new(0,1),PaddingBottom=UDim.new(0,1)})})j.AddSignal(y:GetPropertyChangedSignal'AbsoluteContentSize',function()x.ContainerFrame.CanvasSize=UDim2.new(0,0,0,y.AbsoluteContentSize.Y+2)end)x.Motor,x.SetTransparency=j.SpringMotor(1,x.Frame,'BackgroundTransparency')j.AddSignal(x.Frame.MouseEnter,function()x.SetTransparency(x.Selected and 0.85 or 0.89)end)j.AddSignal(x.Frame.MouseLeave,function()x.SetTransparency(x.Selected and 0.89 or 1)end)j.AddSignal(x.Frame.MouseButton1Down,function()x.SetTransparency(0.92)end)j.AddSignal(x.Frame.MouseButton1Up,function()x.SetTransparency(x.Selected and 0.85 or 0.89)end)j.AddSignal(x.Frame.MouseButton1Click,function()o:SelectTab(w)end)o.Containers[w]=x.ContainerFrame o.Tabs[w]=x x.Container=x.ContainerFrame x.ScrollFrame=x.Container function x.AddSection(z,A)local B,C={Type='Section'},e(n.Section)(A,x.Container)B.Container=C.Container B.ScrollFrame=x.Container setmetatable(B,v)return B end setmetatable(x,v)return x end function o.SelectTab(p,q)local r=o.Window o.SelectedTab=q for s,t in next,o.Tabs do t.SetTransparency(1)t.Selected=false end o.Tabs[q].SetTransparency(0.89)o.Tabs[q].Selected=true r.TabDisplay.Text=o.Tabs[q].Name r.SelectorPosMotor:setGoal(l(o:GetCurrentTabPos(),{frequency=14}))for u,v in next,o.Containers do v.Visible=false end o.Containers[q].Visible=true r.ContainerPosMotor:setGoal(l(94,{frequency=14}))r.ContainerBackMotor:setGoal(l(0,{frequency=16}))end return o end,[15]=function()local c,d,e,f,g=b(15)local h,i=game:GetService'TextService',d.Parent.Parent local j,k=e(i.Packages.Flipper),e(i.Creator)local l=k.New return function(m,n)n=n or false local o={}o.Input=l('TextBox',{FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',TextColor3=Color3.fromRGB(200,200,200),TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,BackgroundColor3=Color3.fromRGB(255,255,255),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Position=UDim2.fromOffset(10,0),ThemeTag={TextColor3='Text',PlaceholderColor3='SubText'}})o.Container=l('Frame',{BackgroundTransparency=1,ClipsDescendants=true,Position=UDim2.new(0,6,0,0),Size=UDim2.new(1,-12,1,0)},{o.Input})o.Indicator=l('Frame',{Size=UDim2.new(1,-4,0,1),Position=UDim2.new(0,2,1,0),AnchorPoint=Vector2.new(0,1),BackgroundTransparency=n and 0.5 or 0,ThemeTag={BackgroundColor3=n and'InputIndicator'or'DialogInputLine'}})o.Frame=l('Frame',{Size=UDim2.new(0,0,0,30),BackgroundTransparency=n and 0.9 or 0,Parent=m,ThemeTag={BackgroundColor3=n and'Input'or'DialogInput'}},{l('UICorner',{CornerRadius=UDim.new(0,4)}),l('UIStroke',{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Transparency=n and 0.5 or 0.65,ThemeTag={Color=n and'InElementBorder'or'DialogButtonBorder'}}),o.Indicator,o.Container})local p=function()local p,q=2,o.Container.AbsoluteSize.X if not o.Input:IsFocused()or o.Input.TextBounds.X<=q-2*p then o.Input.Position=UDim2.new(0,p,0,0)else local r=o.Input.CursorPosition if r~=-1 then local s=string.sub(o.Input.Text,1,r-1)local t=h:GetTextSize(s,o.Input.TextSize,o.Input.Font,Vector2.new(math.huge,math.huge)).X local u=o.Input.Position.X.Offset+t if u<p then o.Input.Position=UDim2.fromOffset(p-t,0)elseif u>q-p-1 then o.Input.Position=UDim2.fromOffset(q-t-p-1,0)end end end end task.spawn(p)k.AddSignal(o.Input:GetPropertyChangedSignal'Text',p)k.AddSignal(o.Input:GetPropertyChangedSignal'CursorPosition',p)k.AddSignal(o.Input.Focused,function()p()o.Indicator.Size=UDim2.new(1,-2,0,2)o.Indicator.Position=UDim2.new(0,1,1,0)o.Indicator.BackgroundTransparency=0 k.OverrideTag(o.Frame,{BackgroundColor3=n and'InputFocused'or'DialogHolder'})k.OverrideTag(o.Indicator,{BackgroundColor3='Accent'})end)k.AddSignal(o.Input.FocusLost,function()p()o.Indicator.Size=UDim2.new(1,-4,0,1)o.Indicator.Position=UDim2.new(0,2,1,0)o.Indicator.BackgroundTransparency=0.5 k.OverrideTag(o.Frame,{BackgroundColor3=n and'Input'or'DialogInput'})k.OverrideTag(o.Indicator,{BackgroundColor3=n and'InputIndicator'or'DialogInputLine'})end)return o end end,[16]=function()local c,d,e,f,g=b(16)local h,i=d.Parent.Parent,e(d.Parent.Assets)local j,k=e(h.Creator),e(h.Packages.Flipper)local l,m=j.New,j.AddSignal return function(n)local o,p,q={},e(h),function(o,p,q,r)local s={Callback=r or function()end}s.Frame=l('TextButton',{Size=UDim2.new(0,34,1,-8),AnchorPoint=Vector2.new(1,0),BackgroundTransparency=1,Parent=q,Position=p,Text='',ThemeTag={BackgroundColor3='Text'}},{l('UICorner',{CornerRadius=UDim.new(0,7)}),l('ImageLabel',{Image=o,Size=UDim2.fromOffset(16,16),Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),BackgroundTransparency=1,Name='Icon',ThemeTag={ImageColor3='Text'}})})local t,u=j.SpringMotor(1,s.Frame,'BackgroundTransparency')m(s.Frame.MouseEnter,function()u(0.94)end)m(s.Frame.MouseLeave,function()u(1,true)end)m(s.Frame.MouseButton1Down,function()u(0.96)end)m(s.Frame.MouseButton1Up,function()u(0.94)end)m(s.Frame.MouseButton1Click,s.Callback)s.SetCallback=function(v)s.Callback=v end return s end o.Frame=l('Frame',{Size=UDim2.new(1,0,0,42),BackgroundTransparency=1,Parent=n.Parent},{l('Frame',{Size=UDim2.new(1,-16,1,0),Position=UDim2.new(0,16,0,0),BackgroundTransparency=1},{l('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder}),l('TextLabel',{RichText=true,Text=n.Title,FontFace=Font.new('rbxasset://fonts/families/GothamSSm.json',Enum.FontWeight.Regular,Enum.FontStyle.Normal),TextSize=12,TextXAlignment='Left',TextYAlignment='Center',Size=UDim2.fromScale(0,1),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,ThemeTag={TextColor3='Text'}}),l('TextLabel',{RichText=true,Text=n.SubTitle,TextTransparency=0.4,FontFace=Font.new('rbxasset://fonts/families/GothamSSm.json',Enum.FontWeight.Regular,Enum.FontStyle.Normal),TextSize=12,TextXAlignment='Left',TextYAlignment='Center',Size=UDim2.fromScale(0,1),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,ThemeTag={TextColor3='Text'}})}),l('Frame',{BackgroundTransparency=0.5,Size=UDim2.new(1,0,0,1),Position=UDim2.new(0,0,1,0),ThemeTag={BackgroundColor3='TitleBarLine'}})})o.CloseButton=q(i.Close,UDim2.new(1,-4,0,4),o.Frame,function()p.Window:Dialog{Title='Close',Content='Are you sure you want to unload the interface?',Buttons={{Title='Yes',Callback=function()p:Destroy()end},{Title='No'}}}end)o.MaxButton=q(i.Max,UDim2.new(1,-40,0,4),o.Frame,function()n.Window.Maximize(not n.Window.Maximized)end)o.MinButton=q(i.Min,UDim2.new(1,-80,0,4),o.Frame,function()p.Window:Minimize()end)return o end end,[17]=function()local c,d,e,f,g=b(17)local h,i,j,k=game:GetService'UserInputService',game:GetService'Players'.LocalPlayer:GetMouse(),game:GetService'Workspace'.CurrentCamera,d.Parent.Parent local l,m,n,o,p=e(k.Packages.Flipper),e(k.Creator),e(k.Acrylic),e(d.Parent.Assets),d.Parent local q,r,s=l.Spring.new,l.Instant.new,m.New return function(t)local u,v,w,x,y,z=e(k),{Minimized=false,Maximized=false,Size=t.Size,CurrentPos=0,Position=UDim2.fromOffset(j.ViewportSize.X/2-t.Size.X.Offset/2,j.ViewportSize.Y/2-t.Size.Y.Offset/2)},false local A,B=false local C=false v.AcrylicPaint=n.AcrylicPaint()local D,E=s('Frame',{Size=UDim2.fromOffset(4,0),BackgroundColor3=Color3.fromRGB(76,194,255),Position=UDim2.fromOffset(0,17),AnchorPoint=Vector2.new(0,0.5),ThemeTag={BackgroundColor3='Accent'}},{s('UICorner',{CornerRadius=UDim.new(0,2)})}),s('Frame',{Size=UDim2.fromOffset(20,20),BackgroundTransparency=1,Position=UDim2.new(1,-20,1,-20)})v.TabHolder=s('ScrollingFrame',{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ScrollBarImageTransparency=1,ScrollBarThickness=0,BorderSizePixel=0,CanvasSize=UDim2.fromScale(0,0),ScrollingDirection=Enum.ScrollingDirection.Y},{s('UIListLayout',{Padding=UDim.new(0,4)})})local F=s('Frame',{Size=UDim2.new(0,t.TabWidth,1,-66),Position=UDim2.new(0,12,0,54),BackgroundTransparency=1,ClipsDescendants=true},{v.TabHolder,D})v.TabDisplay=s('TextLabel',{RichText=true,Text='Tab',TextTransparency=0,FontFace=Font.new('rbxassetid://12187365364',Enum.FontWeight.SemiBold,Enum.FontStyle.Normal),TextSize=28,TextXAlignment='Left',TextYAlignment='Center',Size=UDim2.new(1,-16,0,28),Position=UDim2.fromOffset(t.TabWidth+26,56),BackgroundTransparency=1,ThemeTag={TextColor3='Text'}})v.ContainerHolder=s('CanvasGroup',{Size=UDim2.new(1,-t.TabWidth-32,1,-102),Position=UDim2.fromOffset(t.TabWidth+26,90),BackgroundTransparency=1})v.Root=s('Frame',{BackgroundTransparency=1,Size=v.Size,Position=v.Position,Parent=t.Parent},{v.AcrylicPaint.Frame,v.TabDisplay,v.ContainerHolder,F,E})v.TitleBar=e(d.Parent.TitleBar){Title=t.Title,SubTitle=t.SubTitle,Parent=v.Root,Window=v}if e(k).UseAcrylic then v.AcrylicPaint.AddParent(v.Root)end local G,H=l.GroupMotor.new{X=v.Size.X.Offset,Y=v.Size.Y.Offset},l.GroupMotor.new{X=v.Position.X.Offset,Y=v.Position.Y.Offset}v.SelectorPosMotor=l.SingleMotor.new(17)v.SelectorSizeMotor=l.SingleMotor.new(0)v.ContainerBackMotor=l.SingleMotor.new(0)v.ContainerPosMotor=l.SingleMotor.new(94)G:onStep(function(I)v.Root.Size=UDim2.new(0,I.X,0,I.Y)end)H:onStep(function(I)v.Root.Position=UDim2.new(0,I.X,0,I.Y)end)local I,J=0,0 v.SelectorPosMotor:onStep(function(K)D.Position=UDim2.new(0,0,0,K+17)local L=tick()local M=L-J if I~=nil then v.SelectorSizeMotor:setGoal(q((math.abs(K-I)/(M*60))+16))I=K end J=L end)v.SelectorSizeMotor:onStep(function(K)D.Size=UDim2.new(0,4,0,K)end)v.ContainerBackMotor:onStep(function(K)v.ContainerHolder.GroupTransparency=K end)v.ContainerPosMotor:onStep(function(K)v.ContainerHolder.Position=UDim2.fromOffset(t.TabWidth+26,K)end)local K,L v.Maximize=function(M,N,O)v.Maximized=M v.TitleBar.MaxButton.Frame.Icon.Image=M and o.Restore or o.Max if M then K=v.Size.X.Offset L=v.Size.Y.Offset end local P,Q=M and j.ViewportSize.X or K,M and j.ViewportSize.Y or L G:setGoal{X=l[O and'Instant'or'Spring'].new(P,{frequency=6}),Y=l[O and'Instant'or'Spring'].new(Q,{frequency=6})}v.Size=UDim2.fromOffset(P,Q)if not N then H:setGoal{X=q(M and 0 or v.Position.X.Offset,{frequency=6}),Y=q(M and 0 or v.Position.Y.Offset,{frequency=6})}end end m.AddSignal(v.TitleBar.Frame.InputBegan,function(M)if M.UserInputType==Enum.UserInputType.MouseButton1 or M.UserInputType==Enum.UserInputType.Touch then w=true y=M.Position z=v.Root.Position if v.Maximized then z=UDim2.fromOffset(i.X-(i.X*((K-100)/v.Root.AbsoluteSize.X)),i.Y-(i.Y*(L/v.Root.AbsoluteSize.Y)))end M.Changed:Connect(function()if M.UserInputState==Enum.UserInputState.End then w=false end end)end end)m.AddSignal(v.TitleBar.Frame.InputChanged,function(M)if M.UserInputType==Enum.UserInputType.MouseMovement or M.UserInputType==Enum.UserInputType.Touch then x=M end end)m.AddSignal(E.InputBegan,function(M)if M.UserInputType==Enum.UserInputType.MouseButton1 or M.UserInputType==Enum.UserInputType.Touch then A=true B=M.Position end end)m.AddSignal(h.InputChanged,function(M)if M==x and w then local N=M.Position-y v.Position=UDim2.fromOffset(z.X.Offset+N.X,z.Y.Offset+N.Y)H:setGoal{X=r(v.Position.X.Offset),Y=r(v.Position.Y.Offset)}if v.Maximized then v.Maximize(false,true,true)end end if(M.UserInputType==Enum.UserInputType.MouseMovement or M.UserInputType==Enum.UserInputType.Touch)and A then local N,O=M.Position-B,v.Size local P=Vector3.new(O.X.Offset,O.Y.Offset,0)+Vector3.new(1,1,0)*N local Q=Vector2.new(math.clamp(P.X,470,2048),math.clamp(P.Y,380,2048))G:setGoal{X=l.Instant.new(Q.X),Y=l.Instant.new(Q.Y)}end end)m.AddSignal(h.InputEnded,function(M)if A==true or M.UserInputType==Enum.UserInputType.Touch then A=false v.Size=UDim2.fromOffset(G:getValue().X,G:getValue().Y)end end)m.AddSignal(v.TabHolder.UIListLayout:GetPropertyChangedSignal'AbsoluteContentSize',function()v.TabHolder.CanvasSize=UDim2.new(0,0,0,v.TabHolder.UIListLayout.AbsoluteContentSize.Y)end)m.AddSignal(h.InputBegan,function(M)if type(u.MinimizeKeybind)=='table'and u.MinimizeKeybind.Type=='Keybind'and not h:GetFocusedTextBox()then if M.KeyCode.Name==u.MinimizeKeybind.Value then v:Minimize()end elseif M.KeyCode==u.MinimizeKey and not h:GetFocusedTextBox()then v:Minimize()end end)function v.Minimize(M)v.Minimized=not v.Minimized v.Root.Visible=not v.Minimized if not C then C=true local N=u.MinimizeKeybind and u.MinimizeKeybind.Value or u.MinimizeKey.Name u:Notify{Title='Interface',Content='Press '..N..' to toggle the inteface.',Duration=6}end end function v.Destroy(M)if e(k).UseAcrylic then v.AcrylicPaint.Model:Destroy()end v.Root:Destroy()end local M=e(p.Dialog):Init(v)function v.Dialog(N,O)local P=M:Create()P.Title.Text=O.Title local Q=s('TextLabel',{FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',Text=O.Content,TextColor3=Color3.fromRGB(240,240,240),TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Size=UDim2.new(1,-40,1,0),Position=UDim2.fromOffset(20,60),BackgroundTransparency=1,Parent=P.Root,ClipsDescendants=false,ThemeTag={TextColor3='Text'}})s('UISizeConstraint',{MinSize=Vector2.new(300,165),MaxSize=Vector2.new(620,math.huge),Parent=P.Root})P.Root.Size=UDim2.fromOffset(Q.TextBounds.X+40,165)if Q.TextBounds.X+40>v.Size.X.Offset-120 then P.Root.Size=UDim2.fromOffset(v.Size.X.Offset-120,165)Q.TextWrapped=true P.Root.Size=UDim2.fromOffset(v.Size.X.Offset-120,Q.TextBounds.Y+150)end for R,S in next,O.Buttons do P:Button(S.Title,S.Callback)end P:Open()end local N=e(p.Tab):Init(v)function v.AddTab(O,P)return N:New(P.Title,P.Icon,v.TabHolder)end function v.SelectTab(O,P)N:SelectTab(1)end m.AddSignal(v.TabHolder:GetPropertyChangedSignal'CanvasPosition',function()I=N:GetCurrentTabPos()+16 J=0 v.SelectorPosMotor:setGoal(r(N:GetCurrentTabPos()))end)return v end end,[18]=function()local c,d,e,f,g=b(18)local h=d.Parent local i,j,k=e(h.Themes),e(h.Packages.Flipper),{Registry={},Signals={},TransparencyMotors={},DefaultProperties={ScreenGui={ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},Frame={BackgroundColor3=Color3.new(1,1,1),BorderColor3=Color3.new(0,0,0),BorderSizePixel=0},ScrollingFrame={BackgroundColor3=Color3.new(1,1,1),BorderColor3=Color3.new(0,0,0),ScrollBarImageColor3=Color3.new(0,0,0)},TextLabel={BackgroundColor3=Color3.new(1,1,1),BorderColor3=Color3.new(0,0,0),Font=Enum.Font.SourceSans,Text='',TextColor3=Color3.new(0,0,0),BackgroundTransparency=1,TextSize=14},TextButton={BackgroundColor3=Color3.new(1,1,1),BorderColor3=Color3.new(0,0,0),AutoButtonColor=false,Font=Enum.Font.SourceSans,Text='',TextColor3=Color3.new(0,0,0),TextSize=14},TextBox={BackgroundColor3=Color3.new(1,1,1),BorderColor3=Color3.new(0,0,0),ClearTextOnFocus=false,Font=Enum.Font.SourceSans,Text='',TextColor3=Color3.new(0,0,0),TextSize=14},ImageLabel={BackgroundTransparency=1,BackgroundColor3=Color3.new(1,1,1),BorderColor3=Color3.new(0,0,0),BorderSizePixel=0},ImageButton={BackgroundColor3=Color3.new(1,1,1),BorderColor3=Color3.new(0,0,0),AutoButtonColor=false},CanvasGroup={BackgroundColor3=Color3.new(1,1,1),BorderColor3=Color3.new(0,0,0),BorderSizePixel=0}}}local l=function(l,m)if m.ThemeTag then k.AddThemeObject(l,m.ThemeTag)end end function k.AddSignal(m,n)table.insert(k.Signals,m:Connect(n))end function k.Disconnect()for m=#k.Signals,1,-1 do local n=table.remove(k.Signals,m)n:Disconnect()end end function k.GetThemeProperty(m)if i[e(h).Theme][m]then return i[e(h).Theme][m]end return i.Dark[m]end function k.UpdateTheme()for m,n in next,k.Registry do for o,p in next,n.Properties do m[o]=k.GetThemeProperty(p)end end for o,p in next,k.TransparencyMotors do p:setGoal(j.Instant.new(k.GetThemeProperty'ElementTransparency'))end end function k.AddThemeObject(m,n)local o=#k.Registry+1 local p={Object=m,Properties=n,Idx=o}k.Registry[m]=p k.UpdateTheme()return m end function k.OverrideTag(m,n)k.Registry[m].Properties=n k.UpdateTheme()end function k.New(m,n,o)local p=Instance.new(m)for q,r in next,k.DefaultProperties[m]or{}do p[q]=r end for s,t in next,n or{}do if s~='ThemeTag'then p[s]=t end end for u,v in next,o or{}do v.Parent=p end l(p,n)return p end function k.SpringMotor(m,n,o,p,s)p=p or false s=s or false local t=j.SingleMotor.new(m)t:onStep(function(u)n[o]=u end)if s then table.insert(k.TransparencyMotors,t)end local u=function(u,v)v=v or false if not p then if not v then if o=='BackgroundTransparency'and e(h).DialogOpen then return end end end t:setGoal(j.Spring.new(u,{frequency=8}))end return t,u end return k end,[19]=function()local c,d,e,f,g=b(19)local h={}for i,j in next,d:GetChildren()do table.insert(h,e(j))end return h end,[20]=function()local c,d,e,f,g=b(20)local h=d.Parent.Parent local i=e(h.Creator)local j,k,l=i.New,h.Components,{}l.__index=l l.__type='Button'function l.New(m,n)assert(n.Title,'Button - Missing Title')n.Callback=n.Callback or function()end local o=e(k.Element)(n.Title,n.Description,m.Container,true)local p=j('ImageLabel',{Image='rbxassetid://10709791437',Size=UDim2.fromOffset(16,16),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),BackgroundTransparency=1,Parent=o.Frame,ThemeTag={ImageColor3='Text'}})i.AddSignal(o.Frame.MouseButton1Click,function()m.Library:SafeCallback(n.Callback)end)return o end return l end,[21]=function()local c,d,e,f,g=b(21)local h,i,j,k=game:GetService'UserInputService',game:GetService'TouchInputService',game:GetService'RunService',game:GetService'Players'local l,m=j.RenderStepped,k.LocalPlayer local n,o=m:GetMouse(),d.Parent.Parent local p=e(o.Creator)local s,t,u=p.New,o.Components,{}u.__index=u u.__type='Colorpicker'function u.New(v,w,x)local y=v.Library assert(x.Title,'Colorpicker - Missing Title')assert(x.Default,'AddColorPicker: Missing default value.')local z={Value=x.Default,Transparency=x.Transparency or 0,Type='Colorpicker',Title=type(x.Title)=='string'and x.Title or'Colorpicker',Callback=x.Callback or function(z)end}function z.SetHSVFromRGB(A,B)local C,D,E=Color3.toHSV(B)z.Hue=C z.Sat=D z.Vib=E end z:SetHSVFromRGB(z.Value)local A=e(t.Element)(x.Title,x.Description,v.Container,true)z.SetTitle=A.SetTitle z.SetDesc=A.SetDesc local B=s('Frame',{Size=UDim2.fromScale(1,1),BackgroundColor3=z.Value,Parent=A.Frame},{s('UICorner',{CornerRadius=UDim.new(0,4)})})local aa,ab=s('ImageLabel',{Size=UDim2.fromOffset(26,26),Position=UDim2.new(1,-10,0.5,0),AnchorPoint=Vector2.new(1,0.5),Parent=A.Frame,Image='http://www.roblox.com/asset/?id=14204231522',ImageTransparency=0.45,ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.fromOffset(40,40)},{s('UICorner',{CornerRadius=UDim.new(0,4)}),B}),function()local C=e(t.Dialog):Create()C.Title.Text=z.Title C.Root.Size=UDim2.fromOffset(430,330)local D,E,F,G,H,I=z.Hue,z.Sat,z.Vib,z.Transparency,function()local D=e(t.Textbox)()D.Frame.Parent=C.Root D.Frame.Size=UDim2.new(0,90,0,32)return D end,function(D,E)return s('TextLabel',{FontFace=Font.new('rbxasset://fonts/families/GothamSSm.json',Enum.FontWeight.Medium,Enum.FontStyle.Normal),Text=D,TextColor3=Color3.fromRGB(240,240,240),TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,0,0,32),Position=E,BackgroundTransparency=1,Parent=C.Root,ThemeTag={TextColor3='Text'}})end local J,K=function()local J=Color3.fromHSV(D,E,F)return{R=math.floor(J.r*255),G=math.floor(J.g*255),B=math.floor(J.b*255)}end,s('ImageLabel',{Size=UDim2.new(0,18,0,18),ScaleType=Enum.ScaleType.Fit,AnchorPoint=Vector2.new(0.5,0.5),BackgroundTransparency=1,Image='http://www.roblox.com/asset/?id=4805639000'})local L,M=s('ImageLabel',{Size=UDim2.fromOffset(180,160),Position=UDim2.fromOffset(20,55),Image='rbxassetid://4155801252',BackgroundColor3=z.Value,BackgroundTransparency=0,Parent=C.Root},{s('UICorner',{CornerRadius=UDim.new(0,4)}),K}),s('Frame',{BackgroundColor3=z.Value,Size=UDim2.fromScale(1,1),BackgroundTransparency=z.Transparency},{s('UICorner',{CornerRadius=UDim.new(0,4)})})local N,O=s('ImageLabel',{Image='http://www.roblox.com/asset/?id=14204231522',ImageTransparency=0.45,ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.fromOffset(40,40),BackgroundTransparency=1,Position=UDim2.fromOffset(112,220),Size=UDim2.fromOffset(88,24),Parent=C.Root},{s('UICorner',{CornerRadius=UDim.new(0,4)}),s('UIStroke',{Thickness=2,Transparency=0.75}),M}),s('Frame',{BackgroundColor3=z.Value,Size=UDim2.fromScale(1,1),BackgroundTransparency=0},{s('UICorner',{CornerRadius=UDim.new(0,4)})})local P,Q=s('ImageLabel',{Image='http://www.roblox.com/asset/?id=14204231522',ImageTransparency=0.45,ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.fromOffset(40,40),BackgroundTransparency=1,Position=UDim2.fromOffset(20,220),Size=UDim2.fromOffset(88,24),Parent=C.Root},{s('UICorner',{CornerRadius=UDim.new(0,4)}),s('UIStroke',{Thickness=2,Transparency=0.75}),O}),{}for R=0,1,0.1 do table.insert(Q,ColorSequenceKeypoint.new(R,Color3.fromHSV(R,1,1)))end local R,S=s('UIGradient',{Color=ColorSequence.new(Q),Rotation=90}),s('Frame',{Size=UDim2.new(1,0,1,-10),Position=UDim2.fromOffset(0,5),BackgroundTransparency=1})local T,U,V=s('ImageLabel',{Size=UDim2.fromOffset(14,14),Image='http://www.roblox.com/asset/?id=12266946128',Parent=S,ThemeTag={ImageColor3='DialogInput'}}),s('Frame',{Size=UDim2.fromOffset(12,190),Position=UDim2.fromOffset(210,55),Parent=C.Root},{s('UICorner',{CornerRadius=UDim.new(1,0)}),R,S}),H()V.Frame.Position=UDim2.fromOffset(x.Transparency and 260 or 240,55)I('Hex',UDim2.fromOffset(x.Transparency and 360 or 340,55))local W=H()W.Frame.Position=UDim2.fromOffset(x.Transparency and 260 or 240,95)I('Red',UDim2.fromOffset(x.Transparency and 360 or 340,95))local X=H()X.Frame.Position=UDim2.fromOffset(x.Transparency and 260 or 240,135)I('Green',UDim2.fromOffset(x.Transparency and 360 or 340,135))local Y=H()Y.Frame.Position=UDim2.fromOffset(x.Transparency and 260 or 240,175)I('Blue',UDim2.fromOffset(x.Transparency and 360 or 340,175))local Z if x.Transparency then Z=H()Z.Frame.Position=UDim2.fromOffset(260,215)I('Alpha',UDim2.fromOffset(360,215))end local _,aa,ab if x.Transparency then local ac=s('Frame',{Size=UDim2.new(1,0,1,-10),Position=UDim2.fromOffset(0,5),BackgroundTransparency=1})aa=s('ImageLabel',{Size=UDim2.fromOffset(14,14),Image='http://www.roblox.com/asset/?id=12266946128',Parent=ac,ThemeTag={ImageColor3='DialogInput'}})ab=s('Frame',{Size=UDim2.fromScale(1,1)},{s('UIGradient',{Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)},Rotation=270}),s('UICorner',{CornerRadius=UDim.new(1,0)})})_=s('Frame',{Size=UDim2.fromOffset(12,190),Position=UDim2.fromOffset(230,55),Parent=C.Root,BackgroundTransparency=1},{s('UICorner',{CornerRadius=UDim.new(1,0)}),s('ImageLabel',{Image='http://www.roblox.com/asset/?id=14204231522',ImageTransparency=0.45,ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.fromOffset(40,40),BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Parent=C.Root},{s('UICorner',{CornerRadius=UDim.new(1,0)})}),ab,ac})end local ac=function()L.BackgroundColor3=Color3.fromHSV(D,1,1)T.Position=UDim2.new(0,-1,D,-6)K.Position=UDim2.new(E,0,1-F,0)O.BackgroundColor3=Color3.fromHSV(D,E,F)V.Input.Text='#'..Color3.fromHSV(D,E,F):ToHex()W.Input.Text=J().R X.Input.Text=J().G Y.Input.Text=J().B if x.Transparency then ab.BackgroundColor3=Color3.fromHSV(D,E,F)O.BackgroundTransparency=G aa.Position=UDim2.new(0,-1,1-G,-6)Z.Input.Text=e(o):Round((1-G)*100,0)..'%'end end p.AddSignal(V.Input.FocusLost,function(ad)if ad then local ae,af=pcall(Color3.fromHex,V.Input.Text)if ae and typeof(af)=='Color3'then D,E,F=Color3.toHSV(af)end end ac()end)p.AddSignal(W.Input.FocusLost,function(ad)if ad then local ae=J()local af,ag=pcall(Color3.fromRGB,W.Input.Text,ae.G,ae.B)if af and typeof(ag)=='Color3'then if tonumber(W.Input.Text)<=255 then D,E,F=Color3.toHSV(ag)end end end ac()end)p.AddSignal(X.Input.FocusLost,function(ad)if ad then local ae=J()local af,ag=pcall(Color3.fromRGB,ae.R,X.Input.Text,ae.B)if af and typeof(ag)=='Color3'then if tonumber(X.Input.Text)<=255 then D,E,F=Color3.toHSV(ag)end end end ac()end)p.AddSignal(Y.Input.FocusLost,function(ad)if ad then local ae=J()local af,ag=pcall(Color3.fromRGB,ae.R,ae.G,Y.Input.Text)if af and typeof(ag)=='Color3'then if tonumber(Y.Input.Text)<=255 then D,E,F=Color3.toHSV(ag)end end end ac()end)if x.Transparency then p.AddSignal(Z.Input.FocusLost,function(ad)if ad then pcall(function()local ae=tonumber(Z.Input.Text)if ae>=0 and ae<=100 then G=1-ae*0.01 end end)end ac()end)end p.AddSignal(L.InputBegan,function(ad)if ad.UserInputType==Enum.UserInputType.MouseButton1 or ad.UserInputType==Enum.UserInputType.Touch then while h:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)do local ae=L.AbsolutePosition.X local af=ae+L.AbsoluteSize.X local ag,ah=math.clamp(n.X,ae,af),L.AbsolutePosition.Y local ai=ah+L.AbsoluteSize.Y local aj=math.clamp(n.Y,ah,ai)E=(ag-ae)/(af-ae)F=1-((aj-ah)/(ai-ah))ac()l:Wait()end end end)p.AddSignal(U.InputBegan,function(ad)if ad.UserInputType==Enum.UserInputType.MouseButton1 or ad.UserInputType==Enum.UserInputType.Touch then while h:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)do local ae=U.AbsolutePosition.Y local af=ae+U.AbsoluteSize.Y local ag=math.clamp(n.Y,ae,af)D=((ag-ae)/(af-ae))ac()l:Wait()end end end)if x.Transparency then p.AddSignal(_.InputBegan,function(ad)if ad.UserInputType==Enum.UserInputType.MouseButton1 then while h:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)do local ae=_.AbsolutePosition.Y local af=ae+_.AbsoluteSize.Y local ag=math.clamp(n.Y,ae,af)G=1-((ag-ae)/(af-ae))ac()l:Wait()end end end)end ac()C:Button('Done',function()z:SetValue({D,E,F},G)end)C:Button'Cancel'C:Open()end function z.Display(ac)z.Value=Color3.fromHSV(z.Hue,z.Sat,z.Vib)B.BackgroundColor3=z.Value B.BackgroundTransparency=z.Transparency u.Library:SafeCallback(z.Callback,z.Value)u.Library:SafeCallback(z.Changed,z.Value)end function z.SetValue(ac,ad,ae)local af=Color3.fromHSV(ad[1],ad[2],ad[3])z.Transparency=ae or 0 z:SetHSVFromRGB(af)z:Display()end function z.SetValueRGB(ac,ad,ae)z.Transparency=ae or 0 z:SetHSVFromRGB(ad)z:Display()end function z.OnChanged(ac,ad)z.Changed=ad ad(z.Value)end function z.Destroy(ac)A:Destroy()y.Options[w]=nil end p.AddSignal(A.Frame.MouseButton1Click,function()ab()end)z:Display()y.Options[w]=z return z end return u end,[22]=function()local aa,ab,ac,ad,ae=b(22)local af,ag,ah,ai,aj=game:GetService'TweenService',game:GetService'UserInputService',game:GetService'Players'.LocalPlayer:GetMouse(),game:GetService'Workspace'.CurrentCamera,ab.Parent.Parent local c,d=ac(aj.Creator),ac(aj.Packages.Flipper)local e,f,g=c.New,aj.Components,{}g.__index=g g.__type='Dropdown'function g.New(h,i,j)local k,l,m=h.Library,{Values=j.Values,Value=j.Default,Multi=j.Multi,Buttons={},Opened=false,Type='Dropdown',Callback=j.Callback or function()end},ac(f.Element)(j.Title,j.Description,h.Container,false)m.DescLabel.Size=UDim2.new(1,-170,0,14)l.SetTitle=m.SetTitle l.SetDesc=m.SetDesc local n,o=e('TextLabel',{FontFace=Font.new('rbxasset://fonts/families/GothamSSm.json',Enum.FontWeight.Regular,Enum.FontStyle.Normal),Text='Value',TextColor3=Color3.fromRGB(240,240,240),TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,-30,0,14),Position=UDim2.new(0,8,0.5,0),AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,TextTruncate=Enum.TextTruncate.AtEnd,ThemeTag={TextColor3='Text'}}),e('ImageLabel',{Image='rbxassetid://10709790948',Size=UDim2.fromOffset(16,16),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-8,0.5,0),BackgroundTransparency=1,ThemeTag={ImageColor3='SubText'}})local p,s=e('TextButton',{Size=UDim2.fromOffset(160,30),Position=UDim2.new(1,-10,0.5,0),AnchorPoint=Vector2.new(1,0.5),BackgroundTransparency=0.9,Parent=m.Frame,ThemeTag={BackgroundColor3='DropdownFrame'}},{e('UICorner',{CornerRadius=UDim.new(0,5)}),e('UIStroke',{Transparency=0.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,ThemeTag={Color='InElementBorder'}}),o,n}),e('UIListLayout',{Padding=UDim.new(0,3)})local t=e('ScrollingFrame',{Size=UDim2.new(1,-5,1,-10),Position=UDim2.fromOffset(5,5),BackgroundTransparency=1,BottomImage='rbxassetid://6889812791',MidImage='rbxassetid://6889812721',TopImage='rbxassetid://6276641225',ScrollBarImageColor3=Color3.fromRGB(255,255,255),ScrollBarImageTransparency=0.95,ScrollBarThickness=4,BorderSizePixel=0,CanvasSize=UDim2.fromScale(0,0)},{s})local u=e('Frame',{Size=UDim2.fromScale(1,0.6),ThemeTag={BackgroundColor3='DropdownHolder'}},{t,e('UICorner',{CornerRadius=UDim.new(0,7)}),e('UIStroke',{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,ThemeTag={Color='DropdownBorder'}}),e('ImageLabel',{BackgroundTransparency=1,Image='http://www.roblox.com/asset/?id=5554236805',ScaleType=Enum.ScaleType.Slice,SliceCenter=Rect.new(23,23,277,277),Size=UDim2.fromScale(1,1)+UDim2.fromOffset(30,30),Position=UDim2.fromOffset(-15,-15),ImageColor3=Color3.fromRGB(0,0,0),ImageTransparency=0.1})})local v=e('Frame',{BackgroundTransparency=1,Size=UDim2.fromOffset(170,300),Parent=h.Library.GUI,Visible=false},{u,e('UISizeConstraint',{MinSize=Vector2.new(170,0)})})table.insert(k.OpenFrames,v)local w,x=function()local w=0 if ai.ViewportSize.Y-p.AbsolutePosition.Y<v.AbsoluteSize.Y-5 then w=v.AbsoluteSize.Y-5-(ai.ViewportSize.Y-p.AbsolutePosition.Y)+40 end v.Position=UDim2.fromOffset(p.AbsolutePosition.X-1,p.AbsolutePosition.Y-5-w)end,0 local y,z=function()if#l.Values>10 then v.Size=UDim2.fromOffset(x,392)else v.Size=UDim2.fromOffset(x,s.AbsoluteContentSize.Y+10)end end,function()t.CanvasSize=UDim2.fromOffset(0,s.AbsoluteContentSize.Y)end w()y()c.AddSignal(p:GetPropertyChangedSignal'AbsolutePosition',w)c.AddSignal(p.MouseButton1Click,function()l:Open()end)c.AddSignal(ag.InputBegan,function(A)if A.UserInputType==Enum.UserInputType.MouseButton1 or A.UserInputType==Enum.UserInputType.Touch then local B,C=u.AbsolutePosition,u.AbsoluteSize if ah.X<B.X or ah.X>B.X+C.X or ah.Y<(B.Y-20-1)or ah.Y>B.Y+C.Y then l:Close()end end end)local A=h.ScrollFrame function l.Open(B)l.Opened=true A.ScrollingEnabled=false v.Visible=true af:Create(u,TweenInfo.new(0.2,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=UDim2.fromScale(1,1)}):Play()end function l.Close(B)l.Opened=false A.ScrollingEnabled=true u.Size=UDim2.fromScale(1,0.6)v.Visible=false end function l.Display(B)local C,D=l.Values,''if j.Multi then for E,F in next,C do if l.Value[F]then D=D..F..', 'end end D=D:sub(1,#D-2)else D=l.Value or''end n.Text=(D==''and'--'or D)end function l.GetActiveValues(B)if j.Multi then local C={}for D,E in next,l.Value do table.insert(C,D)end return C else return l.Value and 1 or 0 end end function l.BuildDropdownList(B)local C,D=l.Values,{}for E,F in next,t:GetChildren()do if not F:IsA'UIListLayout'then F:Destroy()end end local G=0 for H,I in next,C do local J={}G=G+1 local K,L=e('Frame',{Size=UDim2.fromOffset(4,14),BackgroundColor3=Color3.fromRGB(76,194,255),Position=UDim2.fromOffset(-1,16),AnchorPoint=Vector2.new(0,0.5),ThemeTag={BackgroundColor3='Accent'}},{e('UICorner',{CornerRadius=UDim.new(0,2)})}),e('TextLabel',{FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',Text=I,TextColor3=Color3.fromRGB(200,200,200),TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,BackgroundColor3=Color3.fromRGB(255,255,255),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Position=UDim2.fromOffset(10,0),Name='ButtonLabel',ThemeTag={TextColor3='Text'}})local M,N=(e('TextButton',{Size=UDim2.new(1,-5,0,32),BackgroundTransparency=1,ZIndex=23,Text='',Parent=t,ThemeTag={BackgroundColor3='DropdownOption'}},{K,L,e('UICorner',{CornerRadius=UDim.new(0,6)})}))if j.Multi then N=l.Value[I]else N=l.Value==I end local O,P=c.SpringMotor(1,M,'BackgroundTransparency')local Q,R=c.SpringMotor(1,K,'BackgroundTransparency')local S=d.SingleMotor.new(6)S:onStep(function(T)K.Size=UDim2.new(0,4,0,T)end)c.AddSignal(M.MouseEnter,function()P(N and 0.85 or 0.89)end)c.AddSignal(M.MouseLeave,function()P(N and 0.89 or 1)end)c.AddSignal(M.MouseButton1Down,function()P(0.92)end)c.AddSignal(M.MouseButton1Up,function()P(N and 0.85 or 0.89)end)function J.UpdateButton(T)if j.Multi then N=l.Value[I]if N then P(0.89)end else N=l.Value==I P(N and 0.89 or 1)end S:setGoal(d.Spring.new(N and 14 or 6,{frequency=6}))R(N and 0 or 1)end L.InputBegan:Connect(function(T)if T.UserInputType==Enum.UserInputType.MouseButton1 or T.UserInputType==Enum.UserInputType.Touch then local U=not N if l:GetActiveValues()==1 and not U and not j.AllowNull then else if j.Multi then N=U l.Value[I]=N and true or nil else N=U l.Value=N and I or nil for V,W in next,D do W:UpdateButton()end end J:UpdateButton()l:Display()k:SafeCallback(l.Callback,l.Value)k:SafeCallback(l.Changed,l.Value)end end end)J:UpdateButton()l:Display()D[M]=J end x=0 for J,K in next,D do if J.ButtonLabel then if J.ButtonLabel.TextBounds.X>x then x=J.ButtonLabel.TextBounds.X end end end x=x+30 z()y()end function l.SetValues(B,C)if C then l.Values=C end l:BuildDropdownList()end function l.OnChanged(B,C)l.Changed=C C(l.Value)end function l.SetValue(B,C)if l.Multi then local D={}for E,F in next,C do if table.find(l.Values,E)then D[E]=true end end l.Value=D else if not C then l.Value=nil elseif table.find(l.Values,C)then l.Value=C end end l:BuildDropdownList()k:SafeCallback(l.Callback,l.Value)k:SafeCallback(l.Changed,l.Value)end function l.Destroy(B)m:Destroy()k.Options[i]=nil end l:BuildDropdownList()l:Display()local B={}if type(j.Default)=='string'then local C=table.find(l.Values,j.Default)if C then table.insert(B,C)end elseif type(j.Default)=='table'then for C,D in next,j.Default do local E=table.find(l.Values,D)if E then table.insert(B,E)end end elseif type(j.Default)=='number'and l.Values[j.Default]~=nil then table.insert(B,j.Default)end if next(B)then for C=1,#B do local D=B[C]if j.Multi then l.Value[l.Values[D]]=true else l.Value=l.Values[D]end if not j.Multi then break end end l:BuildDropdownList()l:Display()end k.Options[i]=l return l end return g end,[23]=function()local aa,ab,ac,ad,ae=b(23)local af=ab.Parent.Parent local ag=ac(af.Creator)local ah,ai,aj,c=ag.New,ag.AddSignal,af.Components,{}c.__index=c c.__type='Input'function c.New(d,e,f)local g=d.Library assert(f.Title,'Input - Missing Title')f.Callback=f.Callback or function()end local h,i={Value=f.Default or'',Numeric=f.Numeric or false,Finished=f.Finished or false,Callback=f.Callback or function(h)end,Type='Input'},ac(aj.Element)(f.Title,f.Description,d.Container,false)h.SetTitle=i.SetTitle h.SetDesc=i.SetDesc local j=ac(aj.Textbox)(i.Frame,true)j.Frame.Position=UDim2.new(1,-10,0.5,0)j.Frame.AnchorPoint=Vector2.new(1,0.5)j.Frame.Size=UDim2.fromOffset(160,30)j.Input.Text=f.Default or''j.Input.PlaceholderText=f.Placeholder or''local k=j.Input function h.SetValue(l,m)if f.MaxLength and#m>f.MaxLength then m=m:sub(1,f.MaxLength)end if h.Numeric then if(not tonumber(m))and m:len()>0 then m=h.Value end end h.Value=m k.Text=m g:SafeCallback(h.Callback,h.Value)g:SafeCallback(h.Changed,h.Value)end if h.Finished then ai(k.FocusLost,function(l)if not l then return end h:SetValue(k.Text)end)else ai(k:GetPropertyChangedSignal'Text',function()h:SetValue(k.Text)end)end function h.OnChanged(l,m)h.Changed=m m(h.Value)end function h.Destroy(l)i:Destroy()g.Options[e]=nil end g.Options[e]=h return h end return c end,[24]=function()local aa,ab,ac,ad,ae=b(24)local af,ag=game:GetService'UserInputService',ab.Parent.Parent local ah=ac(ag.Creator)local ai,aj,c=ah.New,ag.Components,{}c.__index=c c.__type='Keybind'function c.New(d,e,f)local g=d.Library assert(f.Title,'KeyBind - Missing Title')assert(f.Default,'KeyBind - Missing default value.')local h,i,j={Value=f.Default,Toggled=false,Mode=f.Mode or'Toggle',Type='Keybind',Callback=f.Callback or function(h)end,ChangedCallback=f.ChangedCallback or function(h)end},false,ac(aj.Element)(f.Title,f.Description,d.Container,true)h.SetTitle=j.SetTitle h.SetDesc=j.SetDesc local k=ai('TextLabel',{FontFace=Font.new('rbxasset://fonts/families/GothamSSm.json',Enum.FontWeight.Regular,Enum.FontStyle.Normal),Text=f.Default,TextColor3=Color3.fromRGB(240,240,240),TextSize=13,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.new(0,0,0,14),Position=UDim2.new(0,0,0.5,0),AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=Color3.fromRGB(255,255,255),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,ThemeTag={TextColor3='Text'}})local l=ai('TextButton',{Size=UDim2.fromOffset(0,30),Position=UDim2.new(1,-10,0.5,0),AnchorPoint=Vector2.new(1,0.5),BackgroundTransparency=0.9,Parent=j.Frame,AutomaticSize=Enum.AutomaticSize.X,ThemeTag={BackgroundColor3='Keybind'}},{ai('UICorner',{CornerRadius=UDim.new(0,5)}),ai('UIPadding',{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)}),ai('UIStroke',{Transparency=0.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,ThemeTag={Color='InElementBorder'}}),k})function h.GetState(m)if af:GetFocusedTextBox()and h.Mode~='Always'then return false end if h.Mode=='Always'then return true elseif h.Mode=='Hold'then if h.Value=='None'then return false end local n=h.Value if n=='MouseLeft'or n=='MouseRight'then return n=='MouseLeft'and af:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)or n=='MouseRight'and af:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)else return af:IsKeyDown(Enum.KeyCode[h.Value])end else return h.Toggled end end function h.SetValue(m,n,o)n=n or h.Key o=o or h.Mode k.Text=n h.Value=n h.Mode=o end function h.OnClick(m,n)h.Clicked=n end function h.OnChanged(m,n)h.Changed=n n(h.Value)end function h.DoClick(m)g:SafeCallback(h.Callback,h.Toggled)g:SafeCallback(h.Clicked,h.Toggled)end function h.Destroy(m)j:Destroy()g.Options[e]=nil end ah.AddSignal(l.InputBegan,function(m)if m.UserInputType==Enum.UserInputType.MouseButton1 or m.UserInputType==Enum.UserInputType.Touch then i=true k.Text='...'wait(0.2)local n n=af.InputBegan:Connect(function(o)local p if o.UserInputType==Enum.UserInputType.Keyboard then p=o.KeyCode.Name elseif o.UserInputType==Enum.UserInputType.MouseButton1 then p='MouseLeft'elseif o.UserInputType==Enum.UserInputType.MouseButton2 then p='MouseRight'end local s s=af.InputEnded:Connect(function(t)if t.KeyCode.Name==p or p=='MouseLeft'and t.UserInputType==Enum.UserInputType.MouseButton1 or p=='MouseRight'and t.UserInputType==Enum.UserInputType.MouseButton2 then i=false k.Text=p h.Value=p g:SafeCallback(h.ChangedCallback,t.KeyCode or t.UserInputType)g:SafeCallback(h.Changed,t.KeyCode or t.UserInputType)n:Disconnect()s:Disconnect()end end)end)end end)ah.AddSignal(af.InputBegan,function(m)if not i and not af:GetFocusedTextBox()then if h.Mode=='Toggle'then local n=h.Value if n=='MouseLeft'or n=='MouseRight'then if n=='MouseLeft'and m.UserInputType==Enum.UserInputType.MouseButton1 or n=='MouseRight'and m.UserInputType==Enum.UserInputType.MouseButton2 then h.Toggled=not h.Toggled h:DoClick()end elseif m.UserInputType==Enum.UserInputType.Keyboard then if m.KeyCode.Name==n then h.Toggled=not h.Toggled h:DoClick()end end end end end)g.Options[e]=h return h end return c end,[25]=function()local aa,ab,ac,ad,ae=b(25)local af=ab.Parent.Parent local ag,ah,ai,aj=af.Components,ac(af.Packages.Flipper),ac(af.Creator),{}aj.__index=aj aj.__type='Paragraph'function aj.New(c,d)assert(d.Title,'Paragraph - Missing Title')d.Content=d.Content or''local e=ac(ag.Element)(d.Title,d.Content,aj.Container,false)e.Frame.BackgroundTransparency=0.92 e.Border.Transparency=0.6 return e end return aj end,[26]=function()local aa,ab,ac,ad,ae=b(26)local af,ag=game:GetService'UserInputService',ab.Parent.Parent local ah=ac(ag.Creator)local ai,aj,c=ah.New,ag.Components,{}c.__index=c c.__type='Slider'function c.New(d,e,f)local g=d.Library assert(f.Title,'Slider - Missing Title.')assert(f.Default,'Slider - Missing default value.')assert(f.Min,'Slider - Missing minimum value.')assert(f.Max,'Slider - Missing maximum value.')assert(f.Rounding,'Slider - Missing rounding value.')local h,i,j={Value=nil,Min=f.Min,Max=f.Max,Rounding=f.Rounding,Callback=f.Callback or function(h)end,Type='Slider'},false,ac(aj.Element)(f.Title,f.Description,d.Container,false)j.DescLabel.Size=UDim2.new(1,-170,0,14)h.SetTitle=j.SetTitle h.SetDesc=j.SetDesc local k=ai('ImageLabel',{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,-7,0.5,0),Size=UDim2.fromOffset(14,14),Image='http://www.roblox.com/asset/?id=12266946128',ThemeTag={ImageColor3='Accent'}})local l,m,n=ai('Frame',{BackgroundTransparency=1,Position=UDim2.fromOffset(7,0),Size=UDim2.new(1,-14,1,0)},{k}),ai('Frame',{Size=UDim2.new(0,0,1,0),ThemeTag={BackgroundColor3='Accent'}},{ai('UICorner',{CornerRadius=UDim.new(1,0)})}),ai('TextLabel',{FontFace=Font.new'rbxasset://fonts/families/GothamSSm.json',Text='Value',TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Right,BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Size=UDim2.new(0,100,0,14),Position=UDim2.new(0,-4,0.5,0),AnchorPoint=Vector2.new(1,0.5),ThemeTag={TextColor3='SubText'}})local o=ai('Frame',{Size=UDim2.new(1,0,0,4),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),BackgroundTransparency=0.4,Parent=j.Frame,ThemeTag={BackgroundColor3='SliderRail'}},{ai('UICorner',{CornerRadius=UDim.new(1,0)}),ai('UISizeConstraint',{MaxSize=Vector2.new(150,math.huge)}),n,m,l})ah.AddSignal(k.InputBegan,function(p)if p.UserInputType==Enum.UserInputType.MouseButton1 or p.UserInputType==Enum.UserInputType.Touch then i=true end end)ah.AddSignal(k.InputEnded,function(p)if p.UserInputType==Enum.UserInputType.MouseButton1 or p.UserInputType==Enum.UserInputType.Touch then i=false end end)ah.AddSignal(af.InputChanged,function(p)if i and(p.UserInputType==Enum.UserInputType.MouseMovement or p.UserInputType==Enum.UserInputType.Touch)then local s=math.clamp((p.Position.X-l.AbsolutePosition.X)/l.AbsoluteSize.X,0,1)h:SetValue(h.Min+((h.Max-h.Min)*s))end end)function h.OnChanged(p,s)h.Changed=s s(h.Value)end function h.SetValue(p,s)p.Value=g:Round(math.clamp(s,h.Min,h.Max),h.Rounding)k.Position=UDim2.new((p.Value-h.Min)/(h.Max-h.Min),-7,0.5,0)m.Size=UDim2.fromScale((p.Value-h.Min)/(h.Max-h.Min),1)n.Text=tostring(p.Value)g:SafeCallback(h.Callback,p.Value)g:SafeCallback(h.Changed,p.Value)end function h.Destroy(p)j:Destroy()g.Options[e]=nil end h:SetValue(f.Default)g.Options[e]=h return h end return c end,[27]=function()local aa,ab,ac,ad,ae=b(27)local af,ag=game:GetService'TweenService',ab.Parent.Parent local ah=ac(ag.Creator)local ai,aj,c=ah.New,ag.Components,{}c.__index=c c.__type='Toggle'function c.New(d,e,f)local g=d.Library assert(f.Title,'Toggle - Missing Title')local h,i={Value=f.Default or false,Callback=f.Callback or function(h)end,Type='Toggle'},ac(aj.Element)(f.Title,f.Description,d.Container,true)i.DescLabel.Size=UDim2.new(1,-54,0,14)h.SetTitle=i.SetTitle h.SetDesc=i.SetDesc local j,k=ai('ImageLabel',{AnchorPoint=Vector2.new(0,0.5),Size=UDim2.fromOffset(14,14),Position=UDim2.new(0,2,0.5,0),Image='http://www.roblox.com/asset/?id=12266946128',ImageTransparency=0.5,ThemeTag={ImageColor3='ToggleSlider'}}),ai('UIStroke',{Transparency=0.5,ThemeTag={Color='ToggleSlider'}})local l=ai('Frame',{Size=UDim2.fromOffset(36,18),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Parent=i.Frame,BackgroundTransparency=1,ThemeTag={BackgroundColor3='Accent'}},{ai('UICorner',{CornerRadius=UDim.new(0,9)}),k,j})function h.OnChanged(m,n)h.Changed=n n(h.Value)end function h.SetValue(m,n)n=not not n h.Value=n ah.OverrideTag(k,{Color=h.Value and'Accent'or'ToggleSlider'})ah.OverrideTag(j,{ImageColor3=h.Value and'ToggleToggled'or'ToggleSlider'})af:Create(j,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=UDim2.new(0,h.Value and 19 or 2,0.5,0)}):Play()af:Create(l,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{BackgroundTransparency=h.Value and 0 or 1}):Play()j.ImageTransparency=h.Value and 0 or 0.5 g:SafeCallback(h.Callback,h.Value)g:SafeCallback(h.Changed,h.Value)end function h.Destroy(m)i:Destroy()g.Options[e]=nil end ah.AddSignal(i.Frame.MouseButton1Click,function()h:SetValue(not h.Value)end)h:SetValue(h.Value)g.Options[e]=h return h end return c end,[28]=function()local aa,ab,ac,ad,ae=b(28)return{assets={['lucide-accessibility']='rbxassetid://10709751939',['lucide-activity']='rbxassetid://10709752035',['lucide-air-vent']='rbxassetid://10709752131',['lucide-airplay']='rbxassetid://10709752254',['lucide-alarm-check']='rbxassetid://10709752405',['lucide-alarm-clock']='rbxassetid://10709752630',['lucide-alarm-clock-off']='rbxassetid://10709752508',['lucide-alarm-minus']='rbxassetid://10709752732',['lucide-alarm-plus']='rbxassetid://10709752825',['lucide-album']='rbxassetid://10709752906',['lucide-alert-circle']='rbxassetid://10709752996',['lucide-alert-octagon']='rbxassetid://10709753064',['lucide-alert-triangle']='rbxassetid://10709753149',['lucide-align-center']='rbxassetid://10709753570',['lucide-align-center-horizontal']='rbxassetid://10709753272',['lucide-align-center-vertical']='rbxassetid://10709753421',['lucide-align-end-horizontal']='rbxassetid://10709753692',['lucide-align-end-vertical']='rbxassetid://10709753808',['lucide-align-horizontal-distribute-center']='rbxassetid://10747779791',['lucide-align-horizontal-distribute-end']='rbxassetid://10747784534',['lucide-align-horizontal-distribute-start']='rbxassetid://10709754118',['lucide-align-horizontal-justify-center']='rbxassetid://10709754204',['lucide-align-horizontal-justify-end']='rbxassetid://10709754317',['lucide-align-horizontal-justify-start']='rbxassetid://10709754436',['lucide-align-horizontal-space-around']='rbxassetid://10709754590',['lucide-align-horizontal-space-between']='rbxassetid://10709754749',['lucide-align-justify']='rbxassetid://10709759610',['lucide-align-left']='rbxassetid://10709759764',['lucide-align-right']='rbxassetid://10709759895',['lucide-align-start-horizontal']='rbxassetid://10709760051',['lucide-align-start-vertical']='rbxassetid://10709760244',['lucide-align-vertical-distribute-center']='rbxassetid://10709760351',['lucide-align-vertical-distribute-end']='rbxassetid://10709760434',['lucide-align-vertical-distribute-start']='rbxassetid://10709760612',['lucide-align-vertical-justify-center']='rbxassetid://10709760814',['lucide-align-vertical-justify-end']='rbxassetid://10709761003',['lucide-align-vertical-justify-start']='rbxassetid://10709761176',['lucide-align-vertical-space-around']='rbxassetid://10709761324',['lucide-align-vertical-space-between']='rbxassetid://10709761434',['lucide-anchor']='rbxassetid://10709761530',['lucide-angry']='rbxassetid://10709761629',['lucide-annoyed']='rbxassetid://10709761722',['lucide-aperture']='rbxassetid://10709761813',['lucide-apple']='rbxassetid://10709761889',['lucide-archive']='rbxassetid://10709762233',['lucide-archive-restore']='rbxassetid://10709762058',['lucide-armchair']='rbxassetid://10709762327',['lucide-arrow-big-down']='rbxassetid://10747796644',['lucide-arrow-big-left']='rbxassetid://10709762574',['lucide-arrow-big-right']='rbxassetid://10709762727',['lucide-arrow-big-up']='rbxassetid://10709762879',['lucide-arrow-down']='rbxassetid://10709767827',['lucide-arrow-down-circle']='rbxassetid://10709763034',['lucide-arrow-down-left']='rbxassetid://10709767656',['lucide-arrow-down-right']='rbxassetid://10709767750',['lucide-arrow-left']='rbxassetid://10709768114',['lucide-arrow-left-circle']='rbxassetid://10709767936',['lucide-arrow-left-right']='rbxassetid://10709768019',['lucide-arrow-right']='rbxassetid://10709768347',['lucide-arrow-right-circle']='rbxassetid://10709768226',['lucide-arrow-up']='rbxassetid://10709768939',['lucide-arrow-up-circle']='rbxassetid://10709768432',['lucide-arrow-up-down']='rbxassetid://10709768538',['lucide-arrow-up-left']='rbxassetid://10709768661',['lucide-arrow-up-right']='rbxassetid://10709768787',['lucide-asterisk']='rbxassetid://10709769095',['lucide-at-sign']='rbxassetid://10709769286',['lucide-award']='rbxassetid://10709769406',['lucide-axe']='rbxassetid://10709769508',['lucide-axis-3d']='rbxassetid://10709769598',['lucide-baby']='rbxassetid://10709769732',['lucide-backpack']='rbxassetid://10709769841',['lucide-baggage-claim']='rbxassetid://10709769935',['lucide-banana']='rbxassetid://10709770005',['lucide-banknote']='rbxassetid://10709770178',['lucide-bar-chart']='rbxassetid://10709773755',['lucide-bar-chart-2']='rbxassetid://10709770317',['lucide-bar-chart-3']='rbxassetid://10709770431',['lucide-bar-chart-4']='rbxassetid://10709770560',['lucide-bar-chart-horizontal']='rbxassetid://10709773669',['lucide-barcode']='rbxassetid://10747360675',['lucide-baseline']='rbxassetid://10709773863',['lucide-bath']='rbxassetid://10709773963',['lucide-battery']='rbxassetid://10709774640',['lucide-battery-charging']='rbxassetid://10709774068',['lucide-battery-full']='rbxassetid://10709774206',['lucide-battery-low']='rbxassetid://10709774370',['lucide-battery-medium']='rbxassetid://10709774513',['lucide-beaker']='rbxassetid://10709774756',['lucide-bed']='rbxassetid://10709775036',['lucide-bed-double']='rbxassetid://10709774864',['lucide-bed-single']='rbxassetid://10709774968',['lucide-beer']='rbxassetid://10709775167',['lucide-bell']='rbxassetid://10709775704',['lucide-bell-minus']='rbxassetid://10709775241',['lucide-bell-off']='rbxassetid://10709775320',['lucide-bell-plus']='rbxassetid://10709775448',['lucide-bell-ring']='rbxassetid://10709775560',['lucide-bike']='rbxassetid://10709775894',['lucide-binary']='rbxassetid://10709776050',['lucide-bitcoin']='rbxassetid://10709776126',['lucide-bluetooth']='rbxassetid://10709776655',['lucide-bluetooth-connected']='rbxassetid://10709776240',['lucide-bluetooth-off']='rbxassetid://10709776344',['lucide-bluetooth-searching']='rbxassetid://10709776501',['lucide-bold']='rbxassetid://10747813908',['lucide-bomb']='rbxassetid://10709781460',['lucide-bone']='rbxassetid://10709781605',['lucide-book']='rbxassetid://10709781824',['lucide-book-open']='rbxassetid://10709781717',['lucide-bookmark']='rbxassetid://10709782154',['lucide-bookmark-minus']='rbxassetid://10709781919',['lucide-bookmark-plus']='rbxassetid://10709782044',['lucide-bot']='rbxassetid://10709782230',['lucide-box']='rbxassetid://10709782497',['lucide-box-select']='rbxassetid://10709782342',['lucide-boxes']='rbxassetid://10709782582',['lucide-briefcase']='rbxassetid://10709782662',['lucide-brush']='rbxassetid://10709782758',['lucide-bug']='rbxassetid://10709782845',['lucide-building']='rbxassetid://10709783051',['lucide-building-2']='rbxassetid://10709782939',['lucide-bus']='rbxassetid://10709783137',['lucide-cake']='rbxassetid://10709783217',['lucide-calculator']='rbxassetid://10709783311',['lucide-calendar']='rbxassetid://10709789505',['lucide-calendar-check']='rbxassetid://10709783474',['lucide-calendar-check-2']='rbxassetid://10709783392',['lucide-calendar-clock']='rbxassetid://10709783577',['lucide-calendar-days']='rbxassetid://10709783673',['lucide-calendar-heart']='rbxassetid://10709783835',['lucide-calendar-minus']='rbxassetid://10709783959',['lucide-calendar-off']='rbxassetid://10709788784',['lucide-calendar-plus']='rbxassetid://10709788937',['lucide-calendar-range']='rbxassetid://10709789053',['lucide-calendar-search']='rbxassetid://10709789200',['lucide-calendar-x']='rbxassetid://10709789407',['lucide-calendar-x-2']='rbxassetid://10709789329',['lucide-camera']='rbxassetid://10709789686',['lucide-camera-off']='rbxassetid://10747822677',['lucide-car']='rbxassetid://10709789810',['lucide-carrot']='rbxassetid://10709789960',['lucide-cast']='rbxassetid://10709790097',['lucide-charge']='rbxassetid://10709790202',['lucide-check']='rbxassetid://10709790644',['lucide-check-circle']='rbxassetid://10709790387',['lucide-check-circle-2']='rbxassetid://10709790298',['lucide-check-square']='rbxassetid://10709790537',['lucide-chef-hat']='rbxassetid://10709790757',['lucide-cherry']='rbxassetid://10709790875',['lucide-chevron-down']='rbxassetid://10709790948',['lucide-chevron-first']='rbxassetid://10709791015',['lucide-chevron-last']='rbxassetid://10709791130',['lucide-chevron-left']='rbxassetid://10709791281',['lucide-chevron-right']='rbxassetid://10709791437',['lucide-chevron-up']='rbxassetid://10709791523',['lucide-chevrons-down']='rbxassetid://10709796864',['lucide-chevrons-down-up']='rbxassetid://10709791632',['lucide-chevrons-left']='rbxassetid://10709797151',['lucide-chevrons-left-right']='rbxassetid://10709797006',['lucide-chevrons-right']='rbxassetid://10709797382',['lucide-chevrons-right-left']='rbxassetid://10709797274',['lucide-chevrons-up']='rbxassetid://10709797622',['lucide-chevrons-up-down']='rbxassetid://10709797508',['lucide-chrome']='rbxassetid://10709797725',['lucide-circle']='rbxassetid://10709798174',['lucide-circle-dot']='rbxassetid://10709797837',['lucide-circle-ellipsis']='rbxassetid://10709797985',['lucide-circle-slashed']='rbxassetid://10709798100',['lucide-citrus']='rbxassetid://10709798276',['lucide-clapperboard']='rbxassetid://10709798350',['lucide-clipboard']='rbxassetid://10709799288',['lucide-clipboard-check']='rbxassetid://10709798443',['lucide-clipboard-copy']='rbxassetid://10709798574',['lucide-clipboard-edit']='rbxassetid://10709798682',['lucide-clipboard-list']='rbxassetid://10709798792',['lucide-clipboard-signature']='rbxassetid://10709798890',['lucide-clipboard-type']='rbxassetid://10709798999',['lucide-clipboard-x']='rbxassetid://10709799124',['lucide-clock']='rbxassetid://10709805144',['lucide-clock-1']='rbxassetid://10709799535',['lucide-clock-10']='rbxassetid://10709799718',['lucide-clock-11']='rbxassetid://10709799818',['lucide-clock-12']='rbxassetid://10709799962',['lucide-clock-2']='rbxassetid://10709803876',['lucide-clock-3']='rbxassetid://10709803989',['lucide-clock-4']='rbxassetid://10709804164',['lucide-clock-5']='rbxassetid://10709804291',['lucide-clock-6']='rbxassetid://10709804435',['lucide-clock-7']='rbxassetid://10709804599',['lucide-clock-8']='rbxassetid://10709804784',['lucide-clock-9']='rbxassetid://10709804996',['lucide-cloud']='rbxassetid://10709806740',['lucide-cloud-cog']='rbxassetid://10709805262',['lucide-cloud-drizzle']='rbxassetid://10709805371',['lucide-cloud-fog']='rbxassetid://10709805477',['lucide-cloud-hail']='rbxassetid://10709805596',['lucide-cloud-lightning']='rbxassetid://10709805727',['lucide-cloud-moon']='rbxassetid://10709805942',['lucide-cloud-moon-rain']='rbxassetid://10709805838',['lucide-cloud-off']='rbxassetid://10709806060',['lucide-cloud-rain']='rbxassetid://10709806277',['lucide-cloud-rain-wind']='rbxassetid://10709806166',['lucide-cloud-snow']='rbxassetid://10709806374',['lucide-cloud-sun']='rbxassetid://10709806631',['lucide-cloud-sun-rain']='rbxassetid://10709806475',['lucide-cloudy']='rbxassetid://10709806859',['lucide-clover']='rbxassetid://10709806995',['lucide-code']='rbxassetid://10709810463',['lucide-code-2']='rbxassetid://10709807111',['lucide-codepen']='rbxassetid://10709810534',['lucide-codesandbox']='rbxassetid://10709810676',['lucide-coffee']='rbxassetid://10709810814',['lucide-cog']='rbxassetid://10709810948',['lucide-coins']='rbxassetid://10709811110',['lucide-columns']='rbxassetid://10709811261',['lucide-command']='rbxassetid://10709811365',['lucide-compass']='rbxassetid://10709811445',['lucide-component']='rbxassetid://10709811595',['lucide-concierge-bell']='rbxassetid://10709811706',['lucide-connection']='rbxassetid://10747361219',['lucide-contact']='rbxassetid://10709811834',['lucide-contrast']='rbxassetid://10709811939',['lucide-cookie']='rbxassetid://10709812067',['lucide-copy']='rbxassetid://10709812159',['lucide-copyleft']='rbxassetid://10709812251',['lucide-copyright']='rbxassetid://10709812311',['lucide-corner-down-left']='rbxassetid://10709812396',['lucide-corner-down-right']='rbxassetid://10709812485',['lucide-corner-left-down']='rbxassetid://10709812632',['lucide-corner-left-up']='rbxassetid://10709812784',['lucide-corner-right-down']='rbxassetid://10709812939',['lucide-corner-right-up']='rbxassetid://10709813094',['lucide-corner-up-left']='rbxassetid://10709813185',['lucide-corner-up-right']='rbxassetid://10709813281',['lucide-cpu']='rbxassetid://10709813383',['lucide-croissant']='rbxassetid://10709818125',['lucide-crop']='rbxassetid://10709818245',['lucide-cross']='rbxassetid://10709818399',['lucide-crosshair']='rbxassetid://10709818534',['lucide-crown']='rbxassetid://10709818626',['lucide-cup-soda']='rbxassetid://10709818763',['lucide-curly-braces']='rbxassetid://10709818847',['lucide-currency']='rbxassetid://10709818931',['lucide-database']='rbxassetid://10709818996',['lucide-delete']='rbxassetid://10709819059',['lucide-diamond']='rbxassetid://10709819149',['lucide-dice-1']='rbxassetid://10709819266',['lucide-dice-2']='rbxassetid://10709819361',['lucide-dice-3']='rbxassetid://10709819508',['lucide-dice-4']='rbxassetid://10709819670',['lucide-dice-5']='rbxassetid://10709819801',['lucide-dice-6']='rbxassetid://10709819896',['lucide-dices']='rbxassetid://10723343321',['lucide-diff']='rbxassetid://10723343416',['lucide-disc']='rbxassetid://10723343537',['lucide-divide']='rbxassetid://10723343805',['lucide-divide-circle']='rbxassetid://10723343636',['lucide-divide-square']='rbxassetid://10723343737',['lucide-dollar-sign']='rbxassetid://10723343958',['lucide-download']='rbxassetid://10723344270',['lucide-download-cloud']='rbxassetid://10723344088',['lucide-droplet']='rbxassetid://10723344432',['lucide-droplets']='rbxassetid://10734883356',['lucide-drumstick']='rbxassetid://10723344737',['lucide-edit']='rbxassetid://10734883598',['lucide-edit-2']='rbxassetid://10723344885',['lucide-edit-3']='rbxassetid://10723345088',['lucide-egg']='rbxassetid://10723345518',['lucide-egg-fried']='rbxassetid://10723345347',['lucide-electricity']='rbxassetid://10723345749',['lucide-electricity-off']='rbxassetid://10723345643',['lucide-equal']='rbxassetid://10723345990',['lucide-equal-not']='rbxassetid://10723345866',['lucide-eraser']='rbxassetid://10723346158',['lucide-euro']='rbxassetid://10723346372',['lucide-expand']='rbxassetid://10723346553',['lucide-external-link']='rbxassetid://10723346684',['lucide-eye']='rbxassetid://10723346959',['lucide-eye-off']='rbxassetid://10723346871',['lucide-factory']='rbxassetid://10723347051',['lucide-fan']='rbxassetid://10723354359',['lucide-fast-forward']='rbxassetid://10723354521',['lucide-feather']='rbxassetid://10723354671',['lucide-figma']='rbxassetid://10723354801',['lucide-file']='rbxassetid://10723374641',['lucide-file-archive']='rbxassetid://10723354921',['lucide-file-audio']='rbxassetid://10723355148',['lucide-file-audio-2']='rbxassetid://10723355026',['lucide-file-axis-3d']='rbxassetid://10723355272',['lucide-file-badge']='rbxassetid://10723355622',['lucide-file-badge-2']='rbxassetid://10723355451',['lucide-file-bar-chart']='rbxassetid://10723355887',['lucide-file-bar-chart-2']='rbxassetid://10723355746',['lucide-file-box']='rbxassetid://10723355989',['lucide-file-check']='rbxassetid://10723356210',['lucide-file-check-2']='rbxassetid://10723356100',['lucide-file-clock']='rbxassetid://10723356329',['lucide-file-code']='rbxassetid://10723356507',['lucide-file-cog']='rbxassetid://10723356830',['lucide-file-cog-2']='rbxassetid://10723356676',['lucide-file-diff']='rbxassetid://10723357039',['lucide-file-digit']='rbxassetid://10723357151',['lucide-file-down']='rbxassetid://10723357322',['lucide-file-edit']='rbxassetid://10723357495',['lucide-file-heart']='rbxassetid://10723357637',['lucide-file-image']='rbxassetid://10723357790',['lucide-file-input']='rbxassetid://10723357933',['lucide-file-json']='rbxassetid://10723364435',['lucide-file-json-2']='rbxassetid://10723364361',['lucide-file-key']='rbxassetid://10723364605',['lucide-file-key-2']='rbxassetid://10723364515',['lucide-file-line-chart']='rbxassetid://10723364725',['lucide-file-lock']='rbxassetid://10723364957',['lucide-file-lock-2']='rbxassetid://10723364861',['lucide-file-minus']='rbxassetid://10723365254',['lucide-file-minus-2']='rbxassetid://10723365086',['lucide-file-output']='rbxassetid://10723365457',['lucide-file-pie-chart']='rbxassetid://10723365598',['lucide-file-plus']='rbxassetid://10723365877',['lucide-file-plus-2']='rbxassetid://10723365766',['lucide-file-question']='rbxassetid://10723365987',['lucide-file-scan']='rbxassetid://10723366167',['lucide-file-search']='rbxassetid://10723366550',['lucide-file-search-2']='rbxassetid://10723366340',['lucide-file-signature']='rbxassetid://10723366741',['lucide-file-spreadsheet']='rbxassetid://10723366962',['lucide-file-symlink']='rbxassetid://10723367098',['lucide-file-terminal']='rbxassetid://10723367244',['lucide-file-text']='rbxassetid://10723367380',['lucide-file-type']='rbxassetid://10723367606',['lucide-file-type-2']='rbxassetid://10723367509',['lucide-file-up']='rbxassetid://10723367734',['lucide-file-video']='rbxassetid://10723373884',['lucide-file-video-2']='rbxassetid://10723367834',['lucide-file-volume']='rbxassetid://10723374172',['lucide-file-volume-2']='rbxassetid://10723374030',['lucide-file-warning']='rbxassetid://10723374276',['lucide-file-x']='rbxassetid://10723374544',['lucide-file-x-2']='rbxassetid://10723374378',['lucide-files']='rbxassetid://10723374759',['lucide-film']='rbxassetid://10723374981',['lucide-filter']='rbxassetid://10723375128',['lucide-fingerprint']='rbxassetid://10723375250',['lucide-flag']='rbxassetid://10723375890',['lucide-flag-off']='rbxassetid://10723375443',['lucide-flag-triangle-left']='rbxassetid://10723375608',['lucide-flag-triangle-right']='rbxassetid://10723375727',['lucide-flame']='rbxassetid://10723376114',['lucide-flashlight']='rbxassetid://10723376471',['lucide-flashlight-off']='rbxassetid://10723376365',['lucide-flask-conical']='rbxassetid://10734883986',['lucide-flask-round']='rbxassetid://10723376614',['lucide-flip-horizontal']='rbxassetid://10723376884',['lucide-flip-horizontal-2']='rbxassetid://10723376745',['lucide-flip-vertical']='rbxassetid://10723377138',['lucide-flip-vertical-2']='rbxassetid://10723377026',['lucide-flower']='rbxassetid://10747830374',['lucide-flower-2']='rbxassetid://10723377305',['lucide-focus']='rbxassetid://10723377537',['lucide-folder']='rbxassetid://10723387563',['lucide-folder-archive']='rbxassetid://10723384478',['lucide-folder-check']='rbxassetid://10723384605',['lucide-folder-clock']='rbxassetid://10723384731',['lucide-folder-closed']='rbxassetid://10723384893',['lucide-folder-cog']='rbxassetid://10723385213',['lucide-folder-cog-2']='rbxassetid://10723385036',['lucide-folder-down']='rbxassetid://10723385338',['lucide-folder-edit']='rbxassetid://10723385445',['lucide-folder-heart']='rbxassetid://10723385545',['lucide-folder-input']='rbxassetid://10723385721',['lucide-folder-key']='rbxassetid://10723385848',['lucide-folder-lock']='rbxassetid://10723386005',['lucide-folder-minus']='rbxassetid://10723386127',['lucide-folder-open']='rbxassetid://10723386277',['lucide-folder-output']='rbxassetid://10723386386',['lucide-folder-plus']='rbxassetid://10723386531',['lucide-folder-search']='rbxassetid://10723386787',['lucide-folder-search-2']='rbxassetid://10723386674',['lucide-folder-symlink']='rbxassetid://10723386930',['lucide-folder-tree']='rbxassetid://10723387085',['lucide-folder-up']='rbxassetid://10723387265',['lucide-folder-x']='rbxassetid://10723387448',['lucide-folders']='rbxassetid://10723387721',['lucide-form-input']='rbxassetid://10723387841',['lucide-forward']='rbxassetid://10723388016',['lucide-frame']='rbxassetid://10723394389',['lucide-framer']='rbxassetid://10723394565',['lucide-frown']='rbxassetid://10723394681',['lucide-fuel']='rbxassetid://10723394846',['lucide-function-square']='rbxassetid://10723395041',['lucide-gamepad']='rbxassetid://10723395457',['lucide-gamepad-2']='rbxassetid://10723395215',['lucide-gauge']='rbxassetid://10723395708',['lucide-gavel']='rbxassetid://10723395896',['lucide-gem']='rbxassetid://10723396000',['lucide-ghost']='rbxassetid://10723396107',['lucide-gift']='rbxassetid://10723396402',['lucide-gift-card']='rbxassetid://10723396225',['lucide-git-branch']='rbxassetid://10723396676',['lucide-git-branch-plus']='rbxassetid://10723396542',['lucide-git-commit']='rbxassetid://10723396812',['lucide-git-compare']='rbxassetid://10723396954',['lucide-git-fork']='rbxassetid://10723397049',['lucide-git-merge']='rbxassetid://10723397165',['lucide-git-pull-request']='rbxassetid://10723397431',['lucide-git-pull-request-closed']='rbxassetid://10723397268',['lucide-git-pull-request-draft']='rbxassetid://10734884302',['lucide-glass']='rbxassetid://10723397788',['lucide-glass-2']='rbxassetid://10723397529',['lucide-glass-water']='rbxassetid://10723397678',['lucide-glasses']='rbxassetid://10723397895',['lucide-globe']='rbxassetid://10723404337',['lucide-globe-2']='rbxassetid://10723398002',['lucide-grab']='rbxassetid://10723404472',['lucide-graduation-cap']='rbxassetid://10723404691',['lucide-grape']='rbxassetid://10723404822',['lucide-grid']='rbxassetid://10723404936',['lucide-grip-horizontal']='rbxassetid://10723405089',['lucide-grip-vertical']='rbxassetid://10723405236',['lucide-hammer']='rbxassetid://10723405360',['lucide-hand']='rbxassetid://10723405649',['lucide-hand-metal']='rbxassetid://10723405508',['lucide-hard-drive']='rbxassetid://10723405749',['lucide-hard-hat']='rbxassetid://10723405859',['lucide-hash']='rbxassetid://10723405975',['lucide-haze']='rbxassetid://10723406078',['lucide-headphones']='rbxassetid://10723406165',['lucide-heart']='rbxassetid://10723406885',['lucide-heart-crack']='rbxassetid://10723406299',['lucide-heart-handshake']='rbxassetid://10723406480',['lucide-heart-off']='rbxassetid://10723406662',['lucide-heart-pulse']='rbxassetid://10723406795',['lucide-help-circle']='rbxassetid://10723406988',['lucide-hexagon']='rbxassetid://10723407092',['lucide-highlighter']='rbxassetid://10723407192',['lucide-history']='rbxassetid://10723407335',['lucide-home']='rbxassetid://10723407389',['lucide-hourglass']='rbxassetid://10723407498',['lucide-ice-cream']='rbxassetid://10723414308',['lucide-image']='rbxassetid://10723415040',['lucide-image-minus']='rbxassetid://10723414487',['lucide-image-off']='rbxassetid://10723414677',['lucide-image-plus']='rbxassetid://10723414827',['lucide-import']='rbxassetid://10723415205',['lucide-inbox']='rbxassetid://10723415335',['lucide-indent']='rbxassetid://10723415494',['lucide-indian-rupee']='rbxassetid://10723415642',['lucide-infinity']='rbxassetid://10723415766',['lucide-info']='rbxassetid://10723415903',['lucide-inspect']='rbxassetid://10723416057',['lucide-italic']='rbxassetid://10723416195',['lucide-japanese-yen']='rbxassetid://10723416363',['lucide-joystick']='rbxassetid://10723416527',['lucide-key']='rbxassetid://10723416652',['lucide-keyboard']='rbxassetid://10723416765',['lucide-lamp']='rbxassetid://10723417513',['lucide-lamp-ceiling']='rbxassetid://10723416922',['lucide-lamp-desk']='rbxassetid://10723417016',['lucide-lamp-floor']='rbxassetid://10723417131',['lucide-lamp-wall-down']='rbxassetid://10723417240',['lucide-lamp-wall-up']='rbxassetid://10723417356',['lucide-landmark']='rbxassetid://10723417608',['lucide-languages']='rbxassetid://10723417703',['lucide-laptop']='rbxassetid://10723423881',['lucide-laptop-2']='rbxassetid://10723417797',['lucide-lasso']='rbxassetid://10723424235',['lucide-lasso-select']='rbxassetid://10723424058',['lucide-laugh']='rbxassetid://10723424372',['lucide-layers']='rbxassetid://10723424505',['lucide-layout']='rbxassetid://10723425376',['lucide-layout-dashboard']='rbxassetid://10723424646',['lucide-layout-grid']='rbxassetid://10723424838',['lucide-layout-list']='rbxassetid://10723424963',['lucide-layout-template']='rbxassetid://10723425187',['lucide-leaf']='rbxassetid://10723425539',['lucide-library']='rbxassetid://10723425615',['lucide-life-buoy']='rbxassetid://10723425685',['lucide-lightbulb']='rbxassetid://10723425852',['lucide-lightbulb-off']='rbxassetid://10723425762',['lucide-line-chart']='rbxassetid://10723426393',['lucide-link']='rbxassetid://10723426722',['lucide-link-2']='rbxassetid://10723426595',['lucide-link-2-off']='rbxassetid://10723426513',['lucide-list']='rbxassetid://10723433811',['lucide-list-checks']='rbxassetid://10734884548',['lucide-list-end']='rbxassetid://10723426886',['lucide-list-minus']='rbxassetid://10723426986',['lucide-list-music']='rbxassetid://10723427081',['lucide-list-ordered']='rbxassetid://10723427199',['lucide-list-plus']='rbxassetid://10723427334',['lucide-list-start']='rbxassetid://10723427494',['lucide-list-video']='rbxassetid://10723427619',['lucide-list-x']='rbxassetid://10723433655',['lucide-loader']='rbxassetid://10723434070',['lucide-loader-2']='rbxassetid://10723433935',['lucide-locate']='rbxassetid://10723434557',['lucide-locate-fixed']='rbxassetid://10723434236',['lucide-locate-off']='rbxassetid://10723434379',['lucide-lock']='rbxassetid://10723434711',['lucide-log-in']='rbxassetid://10723434830',['lucide-log-out']='rbxassetid://10723434906',['lucide-luggage']='rbxassetid://10723434993',['lucide-magnet']='rbxassetid://10723435069',['lucide-mail']='rbxassetid://10734885430',['lucide-mail-check']='rbxassetid://10723435182',['lucide-mail-minus']='rbxassetid://10723435261',['lucide-mail-open']='rbxassetid://10723435342',['lucide-mail-plus']='rbxassetid://10723435443',['lucide-mail-question']='rbxassetid://10723435515',['lucide-mail-search']='rbxassetid://10734884739',['lucide-mail-warning']='rbxassetid://10734885015',['lucide-mail-x']='rbxassetid://10734885247',['lucide-mails']='rbxassetid://10734885614',['lucide-map']='rbxassetid://10734886202',['lucide-map-pin']='rbxassetid://10734886004',['lucide-map-pin-off']='rbxassetid://10734885803',['lucide-maximize']='rbxassetid://10734886735',['lucide-maximize-2']='rbxassetid://10734886496',['lucide-medal']='rbxassetid://10734887072',['lucide-megaphone']='rbxassetid://10734887454',['lucide-megaphone-off']='rbxassetid://10734887311',['lucide-meh']='rbxassetid://10734887603',['lucide-menu']='rbxassetid://10734887784',['lucide-message-circle']='rbxassetid://10734888000',['lucide-message-square']='rbxassetid://10734888228',['lucide-mic']='rbxassetid://10734888864',['lucide-mic-2']='rbxassetid://10734888430',['lucide-mic-off']='rbxassetid://10734888646',['lucide-microscope']='rbxassetid://10734889106',['lucide-microwave']='rbxassetid://10734895076',['lucide-milestone']='rbxassetid://10734895310',['lucide-minimize']='rbxassetid://10734895698',['lucide-minimize-2']='rbxassetid://10734895530',['lucide-minus']='rbxassetid://10734896206',['lucide-minus-circle']='rbxassetid://10734895856',['lucide-minus-square']='rbxassetid://10734896029',['lucide-monitor']='rbxassetid://10734896881',['lucide-monitor-off']='rbxassetid://10734896360',['lucide-monitor-speaker']='rbxassetid://10734896512',['lucide-moon']='rbxassetid://10734897102',['lucide-more-horizontal']='rbxassetid://10734897250',['lucide-more-vertical']='rbxassetid://10734897387',['lucide-mountain']='rbxassetid://10734897956',['lucide-mountain-snow']='rbxassetid://10734897665',['lucide-mouse']='rbxassetid://10734898592',['lucide-mouse-pointer']='rbxassetid://10734898476',['lucide-mouse-pointer-2']='rbxassetid://10734898194',['lucide-mouse-pointer-click']='rbxassetid://10734898355',['lucide-move']='rbxassetid://10734900011',['lucide-move-3d']='rbxassetid://10734898756',['lucide-move-diagonal']='rbxassetid://10734899164',['lucide-move-diagonal-2']='rbxassetid://10734898934',['lucide-move-horizontal']='rbxassetid://10734899414',['lucide-move-vertical']='rbxassetid://10734899821',['lucide-music']='rbxassetid://10734905958',['lucide-music-2']='rbxassetid://10734900215',['lucide-music-3']='rbxassetid://10734905665',['lucide-music-4']='rbxassetid://10734905823',['lucide-navigation']='rbxassetid://10734906744',['lucide-navigation-2']='rbxassetid://10734906332',['lucide-navigation-2-off']='rbxassetid://10734906144',['lucide-navigation-off']='rbxassetid://10734906580',['lucide-network']='rbxassetid://10734906975',['lucide-newspaper']='rbxassetid://10734907168',['lucide-octagon']='rbxassetid://10734907361',['lucide-option']='rbxassetid://10734907649',['lucide-outdent']='rbxassetid://10734907933',['lucide-package']='rbxassetid://10734909540',['lucide-package-2']='rbxassetid://10734908151',['lucide-package-check']='rbxassetid://10734908384',['lucide-package-minus']='rbxassetid://10734908626',['lucide-package-open']='rbxassetid://10734908793',['lucide-package-plus']='rbxassetid://10734909016',['lucide-package-search']='rbxassetid://10734909196',['lucide-package-x']='rbxassetid://10734909375',['lucide-paint-bucket']='rbxassetid://10734909847',['lucide-paintbrush']='rbxassetid://10734910187',['lucide-paintbrush-2']='rbxassetid://10734910030',['lucide-palette']='rbxassetid://10734910430',['lucide-palmtree']='rbxassetid://10734910680',['lucide-paperclip']='rbxassetid://10734910927',['lucide-party-popper']='rbxassetid://10734918735',['lucide-pause']='rbxassetid://10734919336',['lucide-pause-circle']='rbxassetid://10735024209',['lucide-pause-octagon']='rbxassetid://10734919143',['lucide-pen-tool']='rbxassetid://10734919503',['lucide-pencil']='rbxassetid://10734919691',['lucide-percent']='rbxassetid://10734919919',['lucide-person-standing']='rbxassetid://10734920149',['lucide-phone']='rbxassetid://10734921524',['lucide-phone-call']='rbxassetid://10734920305',['lucide-phone-forwarded']='rbxassetid://10734920508',['lucide-phone-incoming']='rbxassetid://10734920694',['lucide-phone-missed']='rbxassetid://10734920845',['lucide-phone-off']='rbxassetid://10734921077',['lucide-phone-outgoing']='rbxassetid://10734921288',['lucide-pie-chart']='rbxassetid://10734921727',['lucide-piggy-bank']='rbxassetid://10734921935',['lucide-pin']='rbxassetid://10734922324',['lucide-pin-off']='rbxassetid://10734922180',['lucide-pipette']='rbxassetid://10734922497',['lucide-pizza']='rbxassetid://10734922774',['lucide-plane']='rbxassetid://10734922971',['lucide-play']='rbxassetid://10734923549',['lucide-play-circle']='rbxassetid://10734923214',['lucide-plus']='rbxassetid://10734924532',['lucide-plus-circle']='rbxassetid://10734923868',['lucide-plus-square']='rbxassetid://10734924219',['lucide-podcast']='rbxassetid://10734929553',['lucide-pointer']='rbxassetid://10734929723',['lucide-pound-sterling']='rbxassetid://10734929981',['lucide-power']='rbxassetid://10734930466',['lucide-power-off']='rbxassetid://10734930257',['lucide-printer']='rbxassetid://10734930632',['lucide-puzzle']='rbxassetid://10734930886',['lucide-quote']='rbxassetid://10734931234',['lucide-radio']='rbxassetid://10734931596',['lucide-radio-receiver']='rbxassetid://10734931402',['lucide-rectangle-horizontal']='rbxassetid://10734931777',['lucide-rectangle-vertical']='rbxassetid://10734932081',['lucide-recycle']='rbxassetid://10734932295',['lucide-redo']='rbxassetid://10734932822',['lucide-redo-2']='rbxassetid://10734932586',['lucide-refresh-ccw']='rbxassetid://10734933056',['lucide-refresh-cw']='rbxassetid://10734933222',['lucide-refrigerator']='rbxassetid://10734933465',['lucide-regex']='rbxassetid://10734933655',['lucide-repeat']='rbxassetid://10734933966',['lucide-repeat-1']='rbxassetid://10734933826',['lucide-reply']='rbxassetid://10734934252',['lucide-reply-all']='rbxassetid://10734934132',['lucide-rewind']='rbxassetid://10734934347',['lucide-rocket']='rbxassetid://10734934585',['lucide-rocking-chair']='rbxassetid://10734939942',['lucide-rotate-3d']='rbxassetid://10734940107',['lucide-rotate-ccw']='rbxassetid://10734940376',['lucide-rotate-cw']='rbxassetid://10734940654',['lucide-rss']='rbxassetid://10734940825',['lucide-ruler']='rbxassetid://10734941018',['lucide-russian-ruble']='rbxassetid://10734941199',['lucide-sailboat']='rbxassetid://10734941354',['lucide-save']='rbxassetid://10734941499',['lucide-scale']='rbxassetid://10734941912',['lucide-scale-3d']='rbxassetid://10734941739',['lucide-scaling']='rbxassetid://10734942072',['lucide-scan']='rbxassetid://10734942565',['lucide-scan-face']='rbxassetid://10734942198',['lucide-scan-line']='rbxassetid://10734942351',['lucide-scissors']='rbxassetid://10734942778',['lucide-screen-share']='rbxassetid://10734943193',['lucide-screen-share-off']='rbxassetid://10734942967',['lucide-scroll']='rbxassetid://10734943448',['lucide-search']='rbxassetid://10734943674',['lucide-send']='rbxassetid://10734943902',['lucide-separator-horizontal']='rbxassetid://10734944115',['lucide-separator-vertical']='rbxassetid://10734944326',['lucide-server']='rbxassetid://10734949856',['lucide-server-cog']='rbxassetid://10734944444',['lucide-server-crash']='rbxassetid://10734944554',['lucide-server-off']='rbxassetid://10734944668',['lucide-settings']='rbxassetid://10734950309',['lucide-settings-2']='rbxassetid://10734950020',['lucide-share']='rbxassetid://10734950813',['lucide-share-2']='rbxassetid://10734950553',['lucide-sheet']='rbxassetid://10734951038',['lucide-shield']='rbxassetid://10734951847',['lucide-shield-alert']='rbxassetid://10734951173',['lucide-shield-check']='rbxassetid://10734951367',['lucide-shield-close']='rbxassetid://10734951535',['lucide-shield-off']='rbxassetid://10734951684',['lucide-shirt']='rbxassetid://10734952036',['lucide-shopping-bag']='rbxassetid://10734952273',['lucide-shopping-cart']='rbxassetid://10734952479',['lucide-shovel']='rbxassetid://10734952773',['lucide-shower-head']='rbxassetid://10734952942',['lucide-shrink']='rbxassetid://10734953073',['lucide-shrub']='rbxassetid://10734953241',['lucide-shuffle']='rbxassetid://10734953451',['lucide-sidebar']='rbxassetid://10734954301',['lucide-sidebar-close']='rbxassetid://10734953715',['lucide-sidebar-open']='rbxassetid://10734954000',['lucide-sigma']='rbxassetid://10734954538',['lucide-signal']='rbxassetid://10734961133',['lucide-signal-high']='rbxassetid://10734954807',['lucide-signal-low']='rbxassetid://10734955080',['lucide-signal-medium']='rbxassetid://10734955336',['lucide-signal-zero']='rbxassetid://10734960878',['lucide-siren']='rbxassetid://10734961284',['lucide-skip-back']='rbxassetid://10734961526',['lucide-skip-forward']='rbxassetid://10734961809',['lucide-skull']='rbxassetid://10734962068',['lucide-slack']='rbxassetid://10734962339',['lucide-slash']='rbxassetid://10734962600',['lucide-slice']='rbxassetid://10734963024',['lucide-sliders']='rbxassetid://10734963400',['lucide-sliders-horizontal']='rbxassetid://10734963191',['lucide-smartphone']='rbxassetid://10734963940',['lucide-smartphone-charging']='rbxassetid://10734963671',['lucide-smile']='rbxassetid://10734964441',['lucide-smile-plus']='rbxassetid://10734964188',['lucide-snowflake']='rbxassetid://10734964600',['lucide-sofa']='rbxassetid://10734964852',['lucide-sort-asc']='rbxassetid://10734965115',['lucide-sort-desc']='rbxassetid://10734965287',['lucide-speaker']='rbxassetid://10734965419',['lucide-sprout']='rbxassetid://10734965572',['lucide-square']='rbxassetid://10734965702',['lucide-star']='rbxassetid://10734966248',['lucide-star-half']='rbxassetid://10734965897',['lucide-star-off']='rbxassetid://10734966097',['lucide-stethoscope']='rbxassetid://10734966384',['lucide-sticker']='rbxassetid://10734972234',['lucide-sticky-note']='rbxassetid://10734972463',['lucide-stop-circle']='rbxassetid://10734972621',['lucide-stretch-horizontal']='rbxassetid://10734972862',['lucide-stretch-vertical']='rbxassetid://10734973130',['lucide-strikethrough']='rbxassetid://10734973290',['lucide-subscript']='rbxassetid://10734973457',['lucide-sun']='rbxassetid://10734974297',['lucide-sun-dim']='rbxassetid://10734973645',['lucide-sun-medium']='rbxassetid://10734973778',['lucide-sun-moon']='rbxassetid://10734973999',['lucide-sun-snow']='rbxassetid://10734974130',['lucide-sunrise']='rbxassetid://10734974522',['lucide-sunset']='rbxassetid://10734974689',['lucide-superscript']='rbxassetid://10734974850',['lucide-swiss-franc']='rbxassetid://10734975024',['lucide-switch-camera']='rbxassetid://10734975214',['lucide-sword']='rbxassetid://10734975486',['lucide-swords']='rbxassetid://10734975692',['lucide-syringe']='rbxassetid://10734975932',['lucide-table']='rbxassetid://10734976230',['lucide-table-2']='rbxassetid://10734976097',['lucide-tablet']='rbxassetid://10734976394',['lucide-tag']='rbxassetid://10734976528',['lucide-tags']='rbxassetid://10734976739',['lucide-target']='rbxassetid://10734977012',['lucide-tent']='rbxassetid://10734981750',['lucide-terminal']='rbxassetid://10734982144',['lucide-terminal-square']='rbxassetid://10734981995',['lucide-text-cursor']='rbxassetid://10734982395',['lucide-text-cursor-input']='rbxassetid://10734982297',['lucide-thermometer']='rbxassetid://10734983134',['lucide-thermometer-snowflake']='rbxassetid://10734982571',['lucide-thermometer-sun']='rbxassetid://10734982771',['lucide-thumbs-down']='rbxassetid://10734983359',['lucide-thumbs-up']='rbxassetid://10734983629',['lucide-ticket']='rbxassetid://10734983868',['lucide-timer']='rbxassetid://10734984606',['lucide-timer-off']='rbxassetid://10734984138',['lucide-timer-reset']='rbxassetid://10734984355',['lucide-toggle-left']='rbxassetid://10734984834',['lucide-toggle-right']='rbxassetid://10734985040',['lucide-tornado']='rbxassetid://10734985247',['lucide-toy-brick']='rbxassetid://10747361919',['lucide-train']='rbxassetid://10747362105',['lucide-trash']='rbxassetid://10747362393',['lucide-trash-2']='rbxassetid://10747362241',['lucide-tree-deciduous']='rbxassetid://10747362534',['lucide-tree-pine']='rbxassetid://10747362748',['lucide-trees']='rbxassetid://10747363016',['lucide-trending-down']='rbxassetid://10747363205',['lucide-trending-up']='rbxassetid://10747363465',['lucide-triangle']='rbxassetid://10747363621',['lucide-trophy']='rbxassetid://10747363809',['lucide-truck']='rbxassetid://10747364031',['lucide-tv']='rbxassetid://10747364593',['lucide-tv-2']='rbxassetid://10747364302',['lucide-type']='rbxassetid://10747364761',['lucide-umbrella']='rbxassetid://10747364971',['lucide-underline']='rbxassetid://10747365191',['lucide-undo']='rbxassetid://10747365484',['lucide-undo-2']='rbxassetid://10747365359',['lucide-unlink']='rbxassetid://10747365771',['lucide-unlink-2']='rbxassetid://10747397871',['lucide-unlock']='rbxassetid://10747366027',['lucide-upload']='rbxassetid://10747366434',['lucide-upload-cloud']='rbxassetid://10747366266',['lucide-usb']='rbxassetid://10747366606',['lucide-user']='rbxassetid://10747373176',['lucide-user-check']='rbxassetid://10747371901',['lucide-user-cog']='rbxassetid://10747372167',['lucide-user-minus']='rbxassetid://10747372346',['lucide-user-plus']='rbxassetid://10747372702',['lucide-user-x']='rbxassetid://10747372992',['lucide-users']='rbxassetid://10747373426',['lucide-utensils']='rbxassetid://10747373821',['lucide-utensils-crossed']='rbxassetid://10747373629',['lucide-venetian-mask']='rbxassetid://10747374003',['lucide-verified']='rbxassetid://10747374131',['lucide-vibrate']='rbxassetid://10747374489',['lucide-vibrate-off']='rbxassetid://10747374269',['lucide-video']='rbxassetid://10747374938',['lucide-video-off']='rbxassetid://10747374721',['lucide-view']='rbxassetid://10747375132',['lucide-voicemail']='rbxassetid://10747375281',['lucide-volume']='rbxassetid://10747376008',['lucide-volume-1']='rbxassetid://10747375450',['lucide-volume-2']='rbxassetid://10747375679',['lucide-volume-x']='rbxassetid://10747375880',['lucide-wallet']='rbxassetid://10747376205',['lucide-wand']='rbxassetid://10747376565',['lucide-wand-2']='rbxassetid://10747376349',['lucide-watch']='rbxassetid://10747376722',['lucide-waves']='rbxassetid://10747376931',['lucide-webcam']='rbxassetid://10747381992',['lucide-wifi']='rbxassetid://10747382504',['lucide-wifi-off']='rbxassetid://10747382268',['lucide-wind']='rbxassetid://10747382750',['lucide-wrap-text']='rbxassetid://10747383065',['lucide-wrench']='rbxassetid://10747383470',['lucide-x']='rbxassetid://10747384394',['lucide-x-circle']='rbxassetid://10747383819',['lucide-x-octagon']='rbxassetid://10747384037',['lucide-x-square']='rbxassetid://10747384217',['lucide-zoom-in']='rbxassetid://10747384552',['lucide-zoom-out']='rbxassetid://10747384679'}}end,[30]=function()local aa,ab,ac,ad,ae=b(30)local af={SingleMotor=ac(ab.SingleMotor),GroupMotor=ac(ab.GroupMotor),Instant=ac(ab.Instant),Linear=ac(ab.Linear),Spring=ac(ab.Spring),isMotor=ac(ab.isMotor)}return af end,[31]=function()local aa,ab,ac,ad,ae=b(31)local af,ag,ah,ai=game:GetService'RunService',ac(ab.Parent.Signal),function()end,{}ai.__index=ai function ai.new()return setmetatable({_onStep=ag.new(),_onStart=ag.new(),_onComplete=ag.new()},ai)end function ai.onStep(aj,c)return aj._onStep:connect(c)end function ai.onStart(aj,c)return aj._onStart:connect(c)end function ai.onComplete(aj,c)return aj._onComplete:connect(c)end function ai.start(aj)if not aj._connection then aj._connection=af.RenderStepped:Connect(function(c)aj:step(c)end)end end function ai.stop(aj)if aj._connection then aj._connection:Disconnect()aj._connection=nil end end ai.destroy=ai.stop ai.step=ah ai.getValue=ah ai.setGoal=ah function ai.__tostring(aj)return'Motor'end return ai end,[32]=function()local aa,ab,ac,ad,ae=b(32)return function()local af,ag=game:GetService'RunService',ac(ab.Parent.BaseMotor)describe('connection management',function()local ah=ag.new()it('should hook up connections on :start()',function()ah:start()expect(typeof(ah._connection)).to.equal'RBXScriptConnection'end)it('should remove connections on :stop() or :destroy()',function()ah:stop()expect(ah._connection).to.equal(nil)end)end)it('should call :step() with deltaTime',function()local ah,ai=(ag.new())function ah.step(aj,...)ai={...}ah:stop()end ah:start()local aj=af.RenderStepped:Wait()af.RenderStepped:Wait()expect(ai).to.be.ok()expect(ai[1]).to.equal(aj)end)end end,[33]=function()local aa,ab,ac,ad,ae=b(33)local af,ag,ah=ac(ab.Parent.BaseMotor),ac(ab.Parent.SingleMotor),ac(ab.Parent.isMotor)local ai=setmetatable({},af)ai.__index=ai local aj=function(aj)if ah(aj)then return aj end local c=typeof(aj)if c=='number'then return ag.new(aj,false)elseif c=='table'then return ai.new(aj,false)end error(('Unable to convert %q to motor; type %s is unsupported'):format(aj,c),2)end function ai.new(c,d)assert(c,'Missing argument #1: initialValues')assert(typeof(c)=='table','initialValues must be a table!')assert(not c.step,[[initialValues contains disallowed property "step". Did you mean to put a table of values here?]])local e=setmetatable(af.new(),ai)if d~=nil then e._useImplicitConnections=d else e._useImplicitConnections=true end e._complete=true e._motors={}for f,g in pairs(c)do e._motors[f]=aj(g)end return e end function ai.step(c,d)if c._complete then return true end local e=true for f,g in pairs(c._motors)do local h=g:step(d)if not h then e=false end end c._onStep:fire(c:getValue())if e then if c._useImplicitConnections then c:stop()end c._complete=true c._onComplete:fire()end return e end function ai.setGoal(c,d)assert(not d.step,[[goals contains disallowed property "step". Did you mean to put a table of goals here?]])c._complete=false c._onStart:fire()for e,f in pairs(d)do local g=assert(c._motors[e],('Unknown motor for key %s'):format(e))g:setGoal(f)end if c._useImplicitConnections then c:start()end end function ai.getValue(c)local d={}for e,f in pairs(c._motors)do d[e]=f:getValue()end return d end function ai.__tostring(c)return'Motor(Group)'end return ai end,[34]=function()local aa,ab,ac,ad,ae=b(34)return function()local af,ag,ah=ac(ab.Parent.GroupMotor),ac(ab.Parent.Instant),ac(ab.Parent.Spring)it('should complete when all child motors are complete',function()local ai=af.new({A=1,B=2},false)expect(ai._complete).to.equal(true)ai:setGoal{A=ag.new(3),B=ah.new(4,{frequency=7.5,dampingRatio=1})}expect(ai._complete).to.equal(false)ai:step(1.6666666666666665E-2)expect(ai._complete).to.equal(false)for aj=1,30 do ai:step(1.6666666666666665E-2)end expect(ai._complete).to.equal(true)end)it('should start when the goal is set',function()local ai,aj=af.new({A=0},false),false ai:onStart(function()aj=not aj end)ai:setGoal{A=ag.new(1)}expect(aj).to.equal(true)ai:setGoal{A=ag.new(1)}expect(aj).to.equal(false)end)it('should properly return all values',function()local ai=af.new({A=1,B=2},false)local aj=ai:getValue()expect(aj.A).to.equal(1)expect(aj.B).to.equal(2)end)it('should error when a goal is given to GroupMotor.new',function()local ai=pcall(function()af.new(ag.new(0))end)expect(ai).to.equal(false)end)it([[should error when a single goal is provided to GroupMotor:step]],function()local ai=pcall(function()af.new{a=1}:setGoal(ag.new(0))end)expect(ai).to.equal(false)end)end end,[35]=function()local aa,ab,ac,ad,ae=b(35)local af={}af.__index=af function af.new(ag)return setmetatable({_targetValue=ag},af)end function af.step(ag)return{complete=true,value=ag._targetValue}end return af end,[36]=function()local aa,ab,ac,ad,ae=b(36)return function()local af=ac(ab.Parent.Instant)it('should return a completed state with the provided value',function()local ag=af.new(1.23)local ah=ag:step(0.1,{value=0,complete=false})expect(ah.complete).to.equal(true)expect(ah.value).to.equal(1.23)end)end end,[37]=function()local aa,ab,ac,ad,ae=b(37)local af={}af.__index=af function af.new(ag,ah)assert(ag,'Missing argument #1: targetValue')ah=ah or{}return setmetatable({_targetValue=ag,_velocity=ah.velocity or 1},af)end function af.step(ag,ah,ai)local aj,c,d=ah.value,ag._velocity,ag._targetValue local e=ai*c local f=e>=math.abs(d-aj)aj=aj+e*(d>aj and 1 or-1)if f then aj=ag._targetValue c=0 end return{complete=f,value=aj,velocity=c}end return af end,[38]=function()local aa,ab,ac,ad,ae=b(38)return function()local af,ag=ac(ab.Parent.SingleMotor),ac(ab.Parent.Linear)describe('completed state',function()local ah,ai=af.new(0,false),ag.new(1,{velocity=1})ah:setGoal(ai)for aj=1,60 do ah:step(1.6666666666666665E-2)end it('should complete',function()expect(ah._state.complete).to.equal(true)end)it('should be exactly the goal value when completed',function()expect(ah._state.value).to.equal(1)end)end)describe('uncompleted state',function()local ah,ai=af.new(0,false),ag.new(1,{velocity=1})ah:setGoal(ai)for aj=1,59 do ah:step(1.6666666666666665E-2)end it('should be uncomplete',function()expect(ah._state.complete).to.equal(false)end)end)describe('negative velocity',function()local ah,ai=af.new(1,false),ag.new(0,{velocity=1})ah:setGoal(ai)for aj=1,60 do ah:step(1.6666666666666665E-2)end it('should complete',function()expect(ah._state.complete).to.equal(true)end)it('should be exactly the goal value when completed',function()expect(ah._state.value).to.equal(0)end)end)end end,[39]=function()local aa,ab,ac,ad,ae=b(39)local af={}af.__index=af function af.new(ag,ah)return setmetatable({signal=ag,connected=true,_handler=ah},af)end function af.disconnect(ag)if ag.connected then ag.connected=false for ah,ai in pairs(ag.signal._connections)do if ai==ag then table.remove(ag.signal._connections,ah)return end end end end local ag={}ag.__index=ag function ag.new()return setmetatable({_connections={},_threads={}},ag)end function ag.fire(ah,...)for ai,aj in pairs(ah._connections)do aj._handler(...)end for c,d in pairs(ah._threads)do coroutine.resume(d,...)end ah._threads={}end function ag.connect(ah,aj)local c=af.new(ah,aj)table.insert(ah._connections,c)return c end function ag.wait(ah)table.insert(ah._threads,coroutine.running())return coroutine.yield()end return ag end,[40]=function()local aa,ab,ac,ad,ae=b(40)return function()local af=ac(ab.Parent.Signal)it('should invoke all connections, instantly',function()local ag,ah,aj=(af.new())ag:connect(function(c)ah=c end)ag:connect(function(c)aj=c end)ag:fire'hello'expect(ah).to.equal'hello'expect(aj).to.equal'hello'end)it('should return values when :wait() is called',function()local ag=af.new()spawn(function()ag:fire(123,'hello')end)local ah,aj=ag:wait()expect(ah).to.equal(123)expect(aj).to.equal'hello'end)it('should properly handle disconnections',function()local ag,ah=af.new(),false local aj=ag:connect(function()ah=true end)aj:disconnect()ag:fire()expect(ah).to.equal(false)end)end end,[41]=function()local aa,ab,ac,ad,ae=b(41)local af=ac(ab.Parent.BaseMotor)local ag=setmetatable({},af)ag.__index=ag function ag.new(ah,aj)assert(ah,'Missing argument #1: initialValue')assert(typeof(ah)=='number','initialValue must be a number!')local c=setmetatable(af.new(),ag)if aj~=nil then c._useImplicitConnections=aj else c._useImplicitConnections=true end c._goal=nil c._state={complete=true,value=ah}return c end function ag.step(ah,aj)if ah._state.complete then return true end local c=ah._goal:step(ah._state,aj)ah._state=c ah._onStep:fire(c.value)if c.complete then if ah._useImplicitConnections then ah:stop()end ah._onComplete:fire()end return c.complete end function ag.getValue(ah)return ah._state.value end function ag.setGoal(ah,aj)ah._state.complete=false ah._goal=aj ah._onStart:fire()if ah._useImplicitConnections then ah:start()end end function ag.__tostring(ah)return'Motor(Single)'end return ag end,[42]=function()local aa,ab,ac,ad,ae=b(42)return function()local af,ag=ac(ab.Parent.SingleMotor),ac(ab.Parent.Instant)it('should assign new state on step',function()local ah=af.new(0,false)ah:setGoal(ag.new(5))ah:step(1.6666666666666665E-2)expect(ah._state.complete).to.equal(true)expect(ah._state.value).to.equal(5)end)it([[should invoke onComplete listeners when the goal is completed]],function()local ah,aj=af.new(0,false),false ah:onComplete(function()aj=true end)ah:setGoal(ag.new(5))ah:step(1.6666666666666665E-2)expect(aj).to.equal(true)end)it('should start when the goal is set',function()local ah,aj=af.new(0,false),false ah:onStart(function()aj=not aj end)ah:setGoal(ag.new(5))expect(aj).to.equal(true)ah:setGoal(ag.new(5))expect(aj).to.equal(false)end)end end,[43]=function()local aa,ab,ac,ad,ae=b(43)local af,ag,ah,aj=0.001,0.001,0.0001,{}aj.__index=aj function aj.new(c,d)assert(c,'Missing argument #1: targetValue')d=d or{}return setmetatable({_targetValue=c,_frequency=d.frequency or 4,_dampingRatio=d.dampingRatio or 1},aj)end function aj.step(c,d,e)local f,g,h,i,j=c._dampingRatio,c._frequency*2*math.pi,c._targetValue,d.value,d.velocity or 0 local k,l,m,n=i-h,(math.exp(-f*g*e))if f==1 then m=(k*(1+g*e)+j*e)*l+h n=(j*(1-g*e)-k*(g*g*e))*l elseif f<1 then local o=math.sqrt(1-f*f)local p,s,t=math.cos(g*o*e),(math.sin(g*o*e))if o>ah then t=s/o else local u=e*g t=u+((u*u)*(o*o)*(o*o)/20-o*o)*(u*u*u)/6 end local u if g*o>ah then u=s/(g*o)else local v=g*o u=e+((e*e)*(v*v)*(v*v)/20-v*v)*(e*e*e)/6 end m=(k*(p+f*t)+j*u)*l+h n=(j*(p-t*f)-k*(t*g))*l else local o=math.sqrt(f*f-1)local p,s=-g*(f-o),-g*(f+o)local t=(j-k*p)/(2*g*o)local u=k-t local v,w=u*math.exp(p*e),t*math.exp(s*e)m=v+w+h n=v*p+w*s end local o=math.abs(n)<af and math.abs(m-h)<ag return{complete=o,value=o and h or m,velocity=n}end return aj end,[44]=function()local aa,ab,ac,ad,ae=b(44)return function()local af,ag=ac(ab.Parent.SingleMotor),ac(ab.Parent.Spring)describe('completed state',function()local ah,aj=af.new(0,false),ag.new(1,{frequency=2,dampingRatio=0.75})ah:setGoal(aj)for c=1,100 do ah:step(1.6666666666666665E-2)end it('should complete',function()expect(ah._state.complete).to.equal(true)end)it('should be exactly the goal value when completed',function()expect(ah._state.value).to.equal(1)end)end)it('should inherit velocity',function()local ah=af.new(0,false)ah._state={complete=false,value=0,velocity=-5}local aj=ag.new(1,{frequency=2,dampingRatio=1})ah:setGoal(aj)ah:step(1.6666666666666665E-2)expect(ah._state.velocity<0).to.equal(true)end)end end,[45]=function()local aa,ab,ac,ad,ae=b(45)local af=function(af)local ag=tostring(af):match'^Motor%((.+)%)$'if ag then return true,ag else return false end end return af end,[46]=function()local aa,ab,ac,ad,ae=b(46)return function()local af,ag,ah=ac(ab.Parent.isMotor),ac(ab.Parent.SingleMotor),ac(ab.Parent.GroupMotor)local aj,c=ag.new(0),ah.new{}it('should properly detect motors',function()expect(af(aj)).to.equal(true)expect(af(c)).to.equal(true)end)it("shouldn't detect things that aren't motors",function()expect(af{}).to.equal(false)end)it('should return the proper motor type',function()local d,e=af(aj)local f,g=af(c)expect(e).to.equal'Single'expect(g).to.equal'Group'end)end end,[47]=function()local aa,ab,ac,ad,ae=b(47)local af={Names={'Hacker','Dark','Darker','Light','Aqua','Amethyst','Rose'}}for ag,ah in next,ab:GetChildren()do local aj=ac(ah)af[aj.Name]=aj end return af end,[48]=function()local aa,ab,ac,ad,ae=b(48)return{Name='Amethyst',Accent=Color3.fromRGB(97,62,167),AcrylicMain=Color3.fromRGB(20,20,20),AcrylicBorder=Color3.fromRGB(110,90,130),AcrylicGradient=ColorSequence.new(Color3.fromRGB(85,57,139),Color3.fromRGB(40,25,65)),AcrylicNoise=0.92,TitleBarLine=Color3.fromRGB(95,75,110),Tab=Color3.fromRGB(160,140,180),Element=Color3.fromRGB(140,120,160),ElementBorder=Color3.fromRGB(60,50,70),InElementBorder=Color3.fromRGB(100,90,110),ElementTransparency=0.87,ToggleSlider=Color3.fromRGB(140,120,160),ToggleToggled=Color3.fromRGB(0,0,0),SliderRail=Color3.fromRGB(140,120,160),DropdownFrame=Color3.fromRGB(170,160,200),DropdownHolder=Color3.fromRGB(60,45,80),DropdownBorder=Color3.fromRGB(50,40,65),DropdownOption=Color3.fromRGB(140,120,160),Keybind=Color3.fromRGB(140,120,160),Input=Color3.fromRGB(140,120,160),InputFocused=Color3.fromRGB(20,10,30),InputIndicator=Color3.fromRGB(170,150,190),Dialog=Color3.fromRGB(60,45,80),DialogHolder=Color3.fromRGB(45,30,65),DialogHolderLine=Color3.fromRGB(40,25,60),DialogButton=Color3.fromRGB(60,45,80),DialogButtonBorder=Color3.fromRGB(95,80,110),DialogBorder=Color3.fromRGB(85,70,100),DialogInput=Color3.fromRGB(70,55,85),DialogInputLine=Color3.fromRGB(175,160,190),Text=Color3.fromRGB(240,240,240),SubText=Color3.fromRGB(170,170,170),Hover=Color3.fromRGB(140,120,160),HoverChange=0.04}end,[49]=function()local aa,ab,ac,ad,ae=b(49)return{Name='Aqua',Accent=Color3.fromRGB(60,165,165),AcrylicMain=Color3.fromRGB(20,20,20),AcrylicBorder=Color3.fromRGB(50,100,100),AcrylicGradient=ColorSequence.new(Color3.fromRGB(60,140,140),Color3.fromRGB(40,80,80)),AcrylicNoise=0.92,TitleBarLine=Color3.fromRGB(60,120,120),Tab=Color3.fromRGB(140,180,180),Element=Color3.fromRGB(110,160,160),ElementBorder=Color3.fromRGB(40,70,70),InElementBorder=Color3.fromRGB(80,110,110),ElementTransparency=0.84,ToggleSlider=Color3.fromRGB(110,160,160),ToggleToggled=Color3.fromRGB(0,0,0),SliderRail=Color3.fromRGB(110,160,160),DropdownFrame=Color3.fromRGB(160,200,200),DropdownHolder=Color3.fromRGB(40,80,80),DropdownBorder=Color3.fromRGB(40,65,65),DropdownOption=Color3.fromRGB(110,160,160),Keybind=Color3.fromRGB(110,160,160),Input=Color3.fromRGB(110,160,160),InputFocused=Color3.fromRGB(20,10,30),InputIndicator=Color3.fromRGB(130,170,170),Dialog=Color3.fromRGB(40,80,80),DialogHolder=Color3.fromRGB(30,60,60),DialogHolderLine=Color3.fromRGB(25,50,50),DialogButton=Color3.fromRGB(40,80,80),DialogButtonBorder=Color3.fromRGB(80,110,110),DialogBorder=Color3.fromRGB(50,100,100),DialogInput=Color3.fromRGB(45,90,90),DialogInputLine=Color3.fromRGB(130,170,170),Text=Color3.fromRGB(240,240,240),SubText=Color3.fromRGB(170,170,170),Hover=Color3.fromRGB(110,160,160),HoverChange=0.04}end,[50]=function()local aa,ab,ac,ad,ae=b(50)return{Name='Dark',Accent=Color3.fromRGB(96,205,255),AcrylicMain=Color3.fromRGB(60,60,60),AcrylicBorder=Color3.fromRGB(90,90,90),AcrylicGradient=ColorSequence.new(Color3.fromRGB(40,40,40),Color3.fromRGB(40,40,40)),AcrylicNoise=0.9,TitleBarLine=Color3.fromRGB(75,75,75),Tab=Color3.fromRGB(120,120,120),Element=Color3.fromRGB(120,120,120),ElementBorder=Color3.fromRGB(35,35,35),InElementBorder=Color3.fromRGB(90,90,90),ElementTransparency=0.87,ToggleSlider=Color3.fromRGB(120,120,120),ToggleToggled=Color3.fromRGB(0,0,0),SliderRail=Color3.fromRGB(120,120,120),DropdownFrame=Color3.fromRGB(160,160,160),DropdownHolder=Color3.fromRGB(45,45,45),DropdownBorder=Color3.fromRGB(35,35,35),DropdownOption=Color3.fromRGB(120,120,120),Keybind=Color3.fromRGB(120,120,120),Input=Color3.fromRGB(160,160,160),InputFocused=Color3.fromRGB(10,10,10),InputIndicator=Color3.fromRGB(150,150,150),Dialog=Color3.fromRGB(45,45,45),DialogHolder=Color3.fromRGB(35,35,35),DialogHolderLine=Color3.fromRGB(30,30,30),DialogButton=Color3.fromRGB(45,45,45),DialogButtonBorder=Color3.fromRGB(80,80,80),DialogBorder=Color3.fromRGB(70,70,70),DialogInput=Color3.fromRGB(55,55,55),DialogInputLine=Color3.fromRGB(160,160,160),Text=Color3.fromRGB(240,240,240),SubText=Color3.fromRGB(170,170,170),Hover=Color3.fromRGB(120,120,120),HoverChange=0.07}end,[51]=function()local aa,ab,ac,ad,ae=b(51)return{Name='Darker',Accent=Color3.fromRGB(72,138,182),AcrylicMain=Color3.fromRGB(30,30,30),AcrylicBorder=Color3.fromRGB(60,60,60),AcrylicGradient=ColorSequence.new(Color3.fromRGB(25,25,25),Color3.fromRGB(15,15,15)),AcrylicNoise=0.94,TitleBarLine=Color3.fromRGB(65,65,65),Tab=Color3.fromRGB(100,100,100),Element=Color3.fromRGB(70,70,70),ElementBorder=Color3.fromRGB(25,25,25),InElementBorder=Color3.fromRGB(55,55,55),ElementTransparency=0.82,DropdownFrame=Color3.fromRGB(120,120,120),DropdownHolder=Color3.fromRGB(35,35,35),DropdownBorder=Color3.fromRGB(25,25,25),Dialog=Color3.fromRGB(35,35,35),DialogHolder=Color3.fromRGB(25,25,25),DialogHolderLine=Color3.fromRGB(20,20,20),DialogButton=Color3.fromRGB(35,35,35),DialogButtonBorder=Color3.fromRGB(55,55,55),DialogBorder=Color3.fromRGB(50,50,50),DialogInput=Color3.fromRGB(45,45,45),DialogInputLine=Color3.fromRGB(120,120,120)}end,[52]=function()local aa,ab,ac,ad,ae=b(52)return{Name='Light',Accent=Color3.fromRGB(0,103,192),AcrylicMain=Color3.fromRGB(200,200,200),AcrylicBorder=Color3.fromRGB(120,120,120),AcrylicGradient=ColorSequence.new(Color3.fromRGB(255,255,255),Color3.fromRGB(255,255,255)),AcrylicNoise=0.96,TitleBarLine=Color3.fromRGB(160,160,160),Tab=Color3.fromRGB(90,90,90),Element=Color3.fromRGB(255,255,255),ElementBorder=Color3.fromRGB(180,180,180),InElementBorder=Color3.fromRGB(150,150,150),ElementTransparency=0.65,ToggleSlider=Color3.fromRGB(40,40,40),ToggleToggled=Color3.fromRGB(255,255,255),SliderRail=Color3.fromRGB(40,40,40),DropdownFrame=Color3.fromRGB(200,200,200),DropdownHolder=Color3.fromRGB(240,240,240),DropdownBorder=Color3.fromRGB(200,200,200),DropdownOption=Color3.fromRGB(150,150,150),Keybind=Color3.fromRGB(120,120,120),Input=Color3.fromRGB(200,200,200),InputFocused=Color3.fromRGB(100,100,100),InputIndicator=Color3.fromRGB(80,80,80),Dialog=Color3.fromRGB(255,255,255),DialogHolder=Color3.fromRGB(240,240,240),DialogHolderLine=Color3.fromRGB(228,228,228),DialogButton=Color3.fromRGB(255,255,255),DialogButtonBorder=Color3.fromRGB(190,190,190),DialogBorder=Color3.fromRGB(140,140,140),DialogInput=Color3.fromRGB(250,250,250),DialogInputLine=Color3.fromRGB(160,160,160),Text=Color3.fromRGB(0,0,0),SubText=Color3.fromRGB(40,40,40),Hover=Color3.fromRGB(50,50,50),HoverChange=0.16}end,[53]=function()local aa,ab,ac,ad,ae=b(53)return{Name='Rose',Accent=Color3.fromRGB(180,55,90),AcrylicMain=Color3.fromRGB(40,40,40),AcrylicBorder=Color3.fromRGB(130,90,110),AcrylicGradient=ColorSequence.new(Color3.fromRGB(190,60,135),Color3.fromRGB(165,50,70)),AcrylicNoise=0.92,TitleBarLine=Color3.fromRGB(140,85,105),Tab=Color3.fromRGB(180,140,160),Element=Color3.fromRGB(200,120,170),ElementBorder=Color3.fromRGB(110,70,85),InElementBorder=Color3.fromRGB(120,90,90),ElementTransparency=0.86,ToggleSlider=Color3.fromRGB(200,120,170),ToggleToggled=Color3.fromRGB(0,0,0),SliderRail=Color3.fromRGB(200,120,170),DropdownFrame=Color3.fromRGB(200,160,180),DropdownHolder=Color3.fromRGB(120,50,75),DropdownBorder=Color3.fromRGB(90,40,55),DropdownOption=Color3.fromRGB(200,120,170),Keybind=Color3.fromRGB(200,120,170),Input=Color3.fromRGB(200,120,170),InputFocused=Color3.fromRGB(20,10,30),InputIndicator=Color3.fromRGB(170,150,190),Dialog=Color3.fromRGB(120,50,75),DialogHolder=Color3.fromRGB(95,40,60),DialogHolderLine=Color3.fromRGB(90,35,55),DialogButton=Color3.fromRGB(120,50,75),DialogButtonBorder=Color3.fromRGB(155,90,115),DialogBorder=Color3.fromRGB(100,70,90),DialogInput=Color3.fromRGB(135,55,80),DialogInputLine=Color3.fromRGB(190,160,180),Text=Color3.fromRGB(240,240,240),SubText=Color3.fromRGB(170,170,170),Hover=Color3.fromRGB(200,120,170),HoverChange=0.04}end,[54]=function()local aa,ab,ac,ad,ae=b(54)return{Name='Hacker',Accent=Color3.fromRGB(0,255,136),AcrylicMain=Color3.fromRGB(7,13,12),AcrylicBorder=Color3.fromRGB(0,225,130),AcrylicGradient=ColorSequence.new(Color3.fromRGB(10,26,20),Color3.fromRGB(4,9,10)),AcrylicNoise=0.95,TitleBarLine=Color3.fromRGB(0,195,115),Tab=Color3.fromRGB(16,52,40),Element=Color3.fromRGB(12,34,28),ElementBorder=Color3.fromRGB(0,135,84),InElementBorder=Color3.fromRGB(0,190,120),ElementTransparency=0.45,ToggleSlider=Color3.fromRGB(0,185,118),ToggleToggled=Color3.fromRGB(4,16,11),SliderRail=Color3.fromRGB(0,175,110),DropdownFrame=Color3.fromRGB(14,42,32),DropdownHolder=Color3.fromRGB(6,16,13),DropdownBorder=Color3.fromRGB(0,205,120),DropdownOption=Color3.fromRGB(18,56,42),Keybind=Color3.fromRGB(16,48,36),Input=Color3.fromRGB(10,30,24),InputFocused=Color3.fromRGB(4,14,12),InputIndicator=Color3.fromRGB(0,255,136),Dialog=Color3.fromRGB(8,22,17),DialogHolder=Color3.fromRGB(5,12,10),DialogHolderLine=Color3.fromRGB(0,165,98),DialogButton=Color3.fromRGB(14,40,30),DialogButtonBorder=Color3.fromRGB(0,210,125),DialogBorder=Color3.fromRGB(0,235,135),DialogInput=Color3.fromRGB(10,28,22),DialogInputLine=Color3.fromRGB(0,255,136),Text=Color3.fromRGB(220,255,238),SubText=Color3.fromRGB(115,195,158),Hover=Color3.fromRGB(0,230,135),HoverChange=0.06}end}do local ab,ac,ad,ae,af,ag,ah,aj,c,e,f,g,h,i,j,k=task,setmetatable,error,newproxy,getmetatable,next,table,unpack,coroutine,script,type,require,pcall,getfenv,setfenv,rawget local l,m,n,o,p,s,t,u,v,w,x=ah.insert,ah.remove,ah.freeze or function(l)return l end,ab and ab.defer or function(l,...)local m=c.create(l)c.resume(m,...)return m end,'0.0.0-venv',{},{},{},{},{},{}local y,z={GetChildren=function(y)local z,A=x[y],{}for B in ag,z do l(A,B)end return A end,FindFirstChild=function(y,z)if not z then ad('Argument 1 missing or nil',2)end for A in ag,x[y]do if A.Name==z then return A end end return end,GetFullName=function(y)local z,A=y.Name,y.Parent while A do z=A.Name..'.'..z A=A.Parent end return'VirtualEnv.'..z end},{}for A,B in ag,y do z[A]=function(C,...)if not x[C]then ad("Expected ':' not '.' calling member function "..A,1)end return B(C,...)end end local C=function(C,D,E)local F,G,H,I,J=ac({},{__mode='k'}),function(F)ad(F..' is not a valid (virtual) member of '..C..' "'..D..'"',1)end,function(F)ad('Unable to assign (virtual) property '..F..'. Property is read only',1)end,(ae(true))local K=af(I)K.__index=function(L,M)if M=='ClassName'then return C elseif M=='Name'then return D elseif M=='Parent'then return E elseif C=='StringValue'and M=='Value'then return J else local N=z[M]if N then return N end end for N in ag,F do if N.Name==M then return N end end G(M)end K.__newindex=function(L,M,N)if M=='ClassName'then H(M)elseif M=='Name'then D=N elseif M=='Parent'then if N==I then return end if E~=nil then x[E][I]=nil end E=N if N~=nil then x[N][I]=true end elseif C=='StringValue'and M=='Value'then J=N else G(M)end end K.__tostring=function()return D end x[I]=F if E~=nil then x[E][I]=true end return I end local function D(E,F)local G,H,I,J=E[1],E[2],E[3],E[4]local K=m(I,1)local L=C(H,K,F)s[G]=L if I then for M,N in ag,I do L[M]=N end end if J then for M,N in ag,J do D(N,L)end end return L end local E={}for F,G in ag,a do l(E,D(G))end for H,I in ag,aa do local J=s[H]t[J]=I local K=J.ClassName if K=='LocalScript'or K=='Script'then l(v,J)end end local J=function(J)local K,L=J.ClassName,u[J]if L and K=='ModuleScript'then return aj(L)end local M=t[J]if not M then return end if K=='LocalScript'or K=='Script'then M()return else local N={M()}u[J]=N return aj(N)end end function b(K)local L=s[K]local M=t[L]if not M then return end local N,O,P,Q,R,S,T=false,n{Version=p,Script=e,Shared=w,GetScript=function()return e end,GetShared=function()return w end},L,function(N,...)if x[N]and N.ClassName=='ModuleScript'and t[N]then return J(N)end return g(N,...)end local U,V=function(U,...)if not N then T()end if f(U)=='number'and U>=0 then if U==0 then return S else U=U+1 local V,W=h(i,U)if V and W==R then return S end end end return i(U,...)end,function(U,V,...)if not N then T()end if f(U)=='number'and U>=0 then if U==0 then return j(S,V)else U=U+1 local W,X=h(i,U)if W and X==R then return j(S,V)end end end return j(U,V,...)end function T()R=i(0)local W={maui=O,script=P,require=Q,getfenv=U,setfenv=V}S=ac({},{__index=function(X,Y)local Z=k(S,Y)if Z~=nil then return Z end local _=W[Y]if _~=nil then return _ end return R[Y]end})j(M,S)N=true end return O,P,Q,U,V end for K,L in ag,v do o(J,L)end do local M for N,O in ag,E do if O.ClassName=='ModuleScript'and O.Name=='MainModule'then M=O break end end if M then return J(M)end end end
]==========]

local RuntimeEnv = getgenv and getgenv() or _G
local storageFolder = "HaoToolHub"
local storageFile = storageFolder .. "/autoload.lua"
local fluentFile = storageFolder .. "/fluent.lua"
local sourceSaved = false

if makefolder then
    pcall(function()
        if not isfolder or not isfolder(storageFolder) then makefolder(storageFolder) end
    end)
end

if writefile then
    sourceSaved = pcall(function() writefile(storageFile, HAOTOOL_SOURCE) end)
    pcall(function() writefile(fluentFile, HAOTOOL_FLUENT_SOURCE) end)
end
RuntimeEnv.HAOTOOL_SOURCE_SAVED = sourceSaved
RuntimeEnv.HAOTOOL_CACHED_SOURCE = HAOTOOL_SOURCE
RuntimeEnv.HAOTOOL_EMBEDDED_FLUENT_SOURCE = HAOTOOL_FLUENT_SOURCE

local function failStartup(message)
    RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
    RuntimeEnv.HAOTOOL_RUNNING = nil
    RuntimeEnv.HAOTOOL_UI_READY = false
    RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = tostring(message)
    if type(RuntimeEnv.HAOTOOL_SHOW_STARTUP_ERROR) == "function" then
        pcall(RuntimeEnv.HAOTOOL_SHOW_STARTUP_ERROR, message)
    else
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "HAOTOOL Lỗi khởi động",
                Text = tostring(message):sub(1, 180),
                Duration = 10,
            })
        end)
    end
    if type(RuntimeEnv.HAOTOOL_DESTROY_UI) == "function" then
        pcall(RuntimeEnv.HAOTOOL_DESTROY_UI)
    end
    RuntimeEnv.HAOTOOL_TOGGLE_MENU = nil
    RuntimeEnv.HAOTOOL_DESTROY_UI = nil
end

local runner, compileError = loadstring(HAOTOOL_SOURCE)
if not runner then
    failStartup(compileError)
    warn("[HAOTOOL] Không biên dịch được tool: " .. tostring(compileError))
else
    local ok, runError = pcall(runner)
    if not ok then
        failStartup(runError)
        warn("[HAOTOOL] Tool gặp lỗi: " .. tostring(runError))
    elseif RuntimeEnv.HAOTOOL_UI_READY then
        RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = nil
    end
end
