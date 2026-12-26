local RuntimeEnv = getgenv and getgenv() or _G
local RequestedScriptVersion = "6.4.4"
RuntimeEnv.HAOTOOL_BOOTSTRAPPING = nil
if RuntimeEnv.HAOTOOL_RUNNING then
    -- Khi nạp chồng cùng phòng (autoexec chạy trễ sau queuedLoader hoặc bấm Execute lại): chụp nguyên Auto đang chạy nếu người dùng đã bật trong phiên
    if RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO == true and type(RuntimeEnv.HAOTOOL_CAPTURE_INPLACE_RELOAD) == "function" then
        pcall(RuntimeEnv.HAOTOOL_CAPTURE_INPLACE_RELOAD)
    end
    -- Khi người dùng bấm EXECUTE lại trong Delta X: Xóa giao diện cũ (kể cả banner chờ chọn phe) và dựng lại mới 100%
    if type(RuntimeEnv.HAOTOOL_DESTROY_UI) == "function" then
        pcall(RuntimeEnv.HAOTOOL_DESTROY_UI)
    end
    if type(RuntimeEnv.HAOTOOL_DESTROY_WAIT_BANNER) == "function" then
        pcall(RuntimeEnv.HAOTOOL_DESTROY_WAIT_BANNER)
    end
    RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
    RuntimeEnv.HAOTOOL_RUNNING = nil
    RuntimeEnv.HAOTOOL_TOGGLE_MENU = nil
    RuntimeEnv.HAOTOOL_DESTROY_UI = nil
    RuntimeEnv.HAOTOOL_DESTROY_WAIT_BANNER = nil
    RuntimeEnv.HAOTOOL_TELEPORT_QUEUED = nil
    task.wait(0.1)
end
RuntimeEnv.HAOTOOL_RUNNING = true
RuntimeEnv.HAOTOOL_TELEPORT_BOOTING = nil
local CurrentRunToken = {}
RuntimeEnv.HAOTOOL_RUN_TOKEN = CurrentRunToken
RuntimeEnv.HAOTOOL_SCRIPT_VERSION = RequestedScriptVersion
RuntimeEnv.HAOTOOL_UI_READY = false
RuntimeEnv.HAOTOOL_TAB_COUNT = 0

--[[
    ================================================================================
    HAOTOOL | BLOX FRUITS v6.4.4 — GROUNDED CHIMNEY INTERIOR WALK, NO CEILING FLY-OUT & EXIT PROBE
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
if RuntimeEnv.HAOTOOL_PREBOOT_SETTLED == true then
    RuntimeEnv.HAOTOOL_PREBOOT_SETTLED = nil
else
    local lpFast = game:GetService("Players").LocalPlayer
    local alreadyReady = lpFast ~= nil and lpFast.Team ~= nil and lpFast.Neutral == false and lpFast.Character ~= nil
    if not alreadyReady then
        task.wait(0.35)
    end
end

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

local safeCommF
;(function()
    local commCache = {}
    local commInFlight = 0
    local READ_CACHE_TTL = {
        ["getInventory"] = 18.0,
        ["getInventoryWeapons"] = 20.0,
        ["getInventoryFruits"] = 18.0,
        ["EliteHunter|Progress"] = 5.0,
        ["Bones|Check"] = 2.0,
        ["KenTalk|Start"] = 4.0,
    }
    local function getCacheKey(a1, a2)
        if type(a1) ~= "string" then return nil end
        if a1 == "getInventory" or a1 == "getInventoryWeapons" or a1 == "getInventoryFruits" then
            return a1
        end
        if type(a2) == "string" then
            local k = a1 .. "|" .. a2
            if READ_CACHE_TTL[k] then return k end
        end
        return nil
    end

    safeCommF = function(...)
        local a1Guard = select(1, ...)
        local isSeaTravelCall = (a1Guard == "TravelMain" or a1Guard == "TravelDressrosa" or a1Guard == "TravelZou")
        if isSeaTravelCall then
            if type(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT) == "function" then
                pcall(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT, true)
            end
        else
            if RuntimeEnv.HAOTOOL_STARTUP_GATE_PASSED ~= true
                or Player.Team == nil or Player.Neutral == true then
                return false, "waiting_for_team"
            end
            -- Nhường hoàn toàn băng thông getInventory trong 5s đầu sau khi vào nhân vật để Kho Vật Phẩm (Inventory UI) của Blox Fruits nạp sạch 100%!
            if (a1Guard == "getInventory" or a1Guard == "getInventoryWeapons" or a1Guard == "getInventoryFruits")
                and os.clock() < (RuntimeEnv.HAOTOOL_INV_QUIET_UNTIL or 0) then
                return false, "inventory_settle_grace"
            end
        end
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commF = remotes and remotes:FindFirstChild("CommF_")
        if not commF or not commF:IsA("RemoteFunction") then
            return false, nil
        end
        local args = {...}
        local a1, a2 = args[1], args[2]
        local cacheKey = getCacheKey(a1, a2)
        local now = os.clock()

        if cacheKey then
            local entry = commCache[cacheKey]
            if entry and (now - entry.at) < READ_CACHE_TTL[cacheKey] then
                return true, table.unpack(entry.packed, 1, entry.packed.n)
            end
        elseif type(a1) == "string" then
            -- Xóa cache kho ngay khi có thao tác thay đổi vật phẩm / mua / quay / rút trái
            if a1 == "Bones" or a1 == "StoreFruit" or a1 == "LoadFruit" or a1 == "LoadItem" or a1 == "PurchaseRawFruit" or a1 == "SweetChaliceNpc" or a1:sub(1, 3) == "Buy" then
                commCache["getInventory"] = nil
                commCache["getInventoryWeapons"] = nil
                commCache["getInventoryFruits"] = nil
                commCache["Bones|Check"] = nil
            end
        end

        -- Giới hạn tối đa 3 gọi CommF_ đồng thời để chạy nhiều chức năng không nghẽn mạng / văng game
        local waitDeadline = os.clock() + 1.5
        while commInFlight >= 3 and os.clock() < waitDeadline and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(0.05)
        end
        commInFlight = commInFlight + 1

        local packed = nil
        local ok, err = pcall(function()
            packed = table.pack(commF:InvokeServer(table.unpack(args)))
        end)
        commInFlight = math.max(0, commInFlight - 1)

        if not ok then
            return false, err
        end
        if cacheKey and packed then
            commCache[cacheKey] = { at = os.clock(), packed = packed }
        end
        if packed then
            return true, table.unpack(packed, 1, packed.n)
        end
        return true, nil
    end
end)()

-- Giữ nguyên game.__namecall gốc C++ (KHÔNG gắn hook __namecall bằng closure Lua)
-- để bộ React-Lua Inventory/Shop/Modules.Net của Blox Fruits Update 30 chạy ổn định và mượt FPS.

-- ====== CỔNG CHẶN KHỞI ĐỘNG TRƯỚC KHI CHỌN PHE (TRÁNH LAG & LIỆT KHO VẬT PHẨM / SHOP TRÁI / NPC) ======
-- Tuyệt đối KHÔNG chạy Fluent UI, KHÔNG gọi CommF_ và KHÔNG chạy bất kỳ vòng Auto nào khi nhân vật chưa chọn phe & spawn xong!
RuntimeEnv.HAOTOOL_TEAM_CONTROLLER_READY = false
RuntimeEnv.HAOTOOL_STARTUP_GATE_PASSED = false
RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Đang chờ chọn phe"

do
    local savedDiskPref = nil
    if type(readfile) == "function" then
        pcall(function()
            local raw = readfile("HaoToolHub/session.json")
            if type(raw) == "string" and #raw > 2 then
                savedDiskPref = HttpService:JSONDecode(raw)
            end
        end)
    end
    -- CHỈ khôi phục session.json từ đĩa khi có vé Hop 1-lần hợp lệ do chính phiên trước đóng dấu lúc chuyển server (lần đầu vào game LUÔN bỏ qua!)
    local curJobIdStr = tostring(game.JobId or "")
    if type(RuntimeEnv.HAOTOOL_TELEPORT_STATE) ~= "table" and type(savedDiskPref) == "table" then
        local validTicket = (savedDiskPref.PendingHopResume == true)
            and (savedDiskPref.UserActivatedSession == true)
            and (type(savedDiskPref.HopArmedAtUnix) == "number")
            and (math.abs(os.time() - savedDiskPref.HopArmedAtUnix) <= 300)
            and (tostring(savedDiskPref.SourceJobId or "") ~= "")
            and (curJobIdStr == "" or tostring(savedDiskPref.SourceJobId) ~= curJobIdStr or savedDiskPref.AllowSameJobRejoin == true)
        if validTicket then
            RuntimeEnv.HAOTOOL_TELEPORT_STATE = savedDiskPref
            RuntimeEnv.HAOTOOL_SERVER_HOP_CACHE = {
                JobId = curJobIdStr,
                State = savedDiskPref,
                ConsumedAt = os.clock(),
            }
        end
    end
    if type(RuntimeEnv.HAOTOOL_TELEPORT_STATE) ~= "table" and type(RuntimeEnv.HAOTOOL_SERVER_HOP_CACHE) == "table" then
        local hopCache = RuntimeEnv.HAOTOOL_SERVER_HOP_CACHE
        if curJobIdStr ~= "" and hopCache.JobId == curJobIdStr
            and type(hopCache.State) == "table"
            and (os.clock() - (tonumber(hopCache.ConsumedAt) or 0)) <= 30 then
            RuntimeEnv.HAOTOOL_TELEPORT_STATE = hopCache.State
        end
    end

    local function normalizeStartupTeam(v)
        if type(v) ~= "string" or v == "" then return nil end
        local low = string.lower(v)
        if low:find("marine", 1, true) or low:find("hải quân", 1, true) or low:find("hai quan", 1, true) then
            return "Marines"
        end
        if low:find("pirate", 1, true) or low:find("hải tặc", 1, true) or low:find("hai tac", 1, true) then
            return "Pirates"
        end
        return nil
    end

    local teleportPreference = type(RuntimeEnv.HAOTOOL_TELEPORT_STATE) == "table"
        and RuntimeEnv.HAOTOOL_TELEPORT_STATE or savedDiskPref
    local migratedV524 = type(teleportPreference) == "table" and teleportPreference.TeamDefaultV524 == true
    local pendingHop = type(teleportPreference) == "table" and teleportPreference.PendingHopResume == true
    local explicitTeamOverride = normalizeStartupTeam(RuntimeEnv.Team) or normalizeStartupTeam(_G.Team)
    local preferredFromPref = type(teleportPreference) == "table"
        and normalizeStartupTeam(teleportPreference.PreferredTeam) or nil
    -- Mặc định BẬT tự chọn phe; ưu tiên getgenv().Team nếu người dùng khai báo trước loadstring!
    local startupAutoEnabled = true
    if explicitTeamOverride ~= nil then
        startupAutoEnabled = true
    elseif migratedV524 then
        startupAutoEnabled = (teleportPreference.AutoChooseTeam ~= false) or pendingHop
    end
    local startupTeamName = explicitTeamOverride
        or normalizeStartupTeam(RuntimeEnv.PreferredTeam)
        or normalizeStartupTeam(_G.PreferredTeam)
        or preferredFromPref
        or "Pirates"
    _G.PreferredTeam = startupTeamName

    local GuiService = game:GetService("GuiService")
    local startupUiClickAttempts = 0
    local teamSpawnReadySince = nil

    local function teamAlreadySelected()
        return Player.Team ~= nil and Player.Neutral == false
    end

    local function isGuiChainVisible(node)
        if not node or not node.Parent then return false end
        local pg = Player:FindFirstChildOfClass("PlayerGui")
        if not pg then return false end
        local cur = node
        local hasScreenGui = false
        while cur and cur ~= pg do
            if cur:IsA("GuiObject") then
                if not cur.Visible then return false end
            elseif cur:IsA("ScreenGui") then
                if not cur.Enabled then return false end
                hasScreenGui = true
            end
            cur = cur.Parent
        end
        return cur == pg and hasScreenGui
    end

    local function getChooseTeamGui()
        local playerGui = Player:FindFirstChildOfClass("PlayerGui")
        if not playerGui then return nil end
        local candidates = {}
        local minimalGui = playerGui:FindFirstChild("Main (minimal)")
        local minimalChoose = minimalGui and minimalGui:FindFirstChild("ChooseTeam")
        if minimalChoose then table.insert(candidates, minimalChoose) end
        local mainGui = playerGui:FindFirstChild("Main")
        local mainChoose = mainGui and mainGui:FindFirstChild("ChooseTeam")
        if mainChoose then table.insert(candidates, mainChoose) end
        for _, cand in ipairs(candidates) do
            if isGuiChainVisible(cand) then
                return cand
            end
        end
        for _, desc in ipairs(playerGui:GetDescendants()) do
            if desc.Name == "ChooseTeam" and isGuiChainVisible(desc) then
                return desc
            end
        end
        return nil
    end

    local function isChooseTeamVisible(chooseGui)
        return isGuiChainVisible(chooseGui)
    end

    local function isGameSessionReadyForHub()
        if not teamAlreadySelected() then
            teamSpawnReadySince = nil
            return false
        end
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hum or hum.Health <= 0 or not hrp then
            teamSpawnReadySince = nil
            return false
        end
        local data = Player:FindFirstChild("Data")
        if not data or not data:FindFirstChild("Level") then
            teamSpawnReadySince = nil
            return false
        end
        local pg = Player:FindFirstChildOfClass("PlayerGui")
        if not pg or not pg:FindFirstChild("Main") then
            teamSpawnReadySince = nil
            return false
        end
        teamSpawnReadySince = teamSpawnReadySince or os.clock()
        local chooseGui = getChooseTeamGui()
        if chooseGui and isChooseTeamVisible(chooseGui) and (os.clock() - teamSpawnReadySince) < 2.2 then
            return false
        end
        return true
    end
    RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME = isGameSessionReadyForHub

    local function findStartupTeamButton(teamName)
        local chooseGui = getChooseTeamGui()
        if not chooseGui or not isChooseTeamVisible(chooseGui) then return nil, chooseGui end

        -- 1. Đường dẫn chuẩn Update 30: ưu tiên Frame.TextButton rồi tới ViewportFrame.TextButton
        local container = chooseGui:FindFirstChild("Container")
        local teamNode = container and container:FindFirstChild(teamName)
        if teamNode then
            local frame = teamNode:FindFirstChild("Frame")
            local textBtn = frame and frame:FindFirstChild("TextButton")
            if textBtn and textBtn:IsA("GuiButton") and isGuiChainVisible(textBtn) then return textBtn, chooseGui end
            local vp = frame and frame:FindFirstChild("ViewportFrame")
            local vpBtn = vp and vp:FindFirstChild("TextButton")
            if vpBtn and vpBtn:IsA("GuiButton") and isGuiChainVisible(vpBtn) then return vpBtn, chooseGui end
            local anyBtn = teamNode:FindFirstChildWhichIsA("TextButton", true) or teamNode:FindFirstChildWhichIsA("GuiButton", true)
            if anyBtn and isGuiChainVisible(anyBtn) then return anyBtn, chooseGui end
        end

        local direct = chooseGui:FindFirstChild(teamName, true)
        if direct then
            if direct:IsA("GuiButton") and isGuiChainVisible(direct) then return direct, chooseGui end
            local directButton = direct:FindFirstChildWhichIsA("TextButton", true) or direct:FindFirstChildWhichIsA("GuiButton", true)
            if directButton and isGuiChainVisible(directButton) then return directButton, chooseGui end
        end

        local keywords = teamName == "Marines" and {"marine", "hải quân", "hai quan"} or {"pirate", "hải tặc", "hai tac"}
        for _, object in ipairs(chooseGui:GetDescendants()) do
            if object:IsA("GuiButton") and isGuiChainVisible(object) then
                local parts = {object.Name}
                if object:IsA("TextButton") and type(object.Text) == "string" then
                    table.insert(parts, object.Text)
                end
                for _, child in ipairs(object:GetDescendants()) do
                    if child:IsA("TextLabel") and type(child.Text) == "string" and child.Text ~= "" then
                        table.insert(parts, child.Text)
                    end
                end
                local ancestor = object.Parent
                for _ = 1, 4 do
                    if not ancestor or ancestor == chooseGui then break end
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

    -- Kích hoạt sạch nút chọn phe (chạy trực tiếp conn:Fire() + firesignal trên Activated -> MouseButton1Click -> VIM chuẩn IgnoreGuiInset)
    local function clickStartupTeamButton(button, _attemptIdx)
        if not button or not button.Parent then return false end
        if not isGuiChainVisible(button) or button.AbsoluteSize.X <= 10 or button.AbsoluteSize.Y <= 10 then
            return false
        end

        local fireSig = RuntimeEnv.firesignal or _G.firesignal
        local function fireOneSignal(sig)
            if type(getconnections) == "function" then
                local okC, conns = pcall(getconnections, sig)
                if okC and type(conns) == "table" then
                    for _, conn in ipairs(conns) do
                        pcall(function()
                            if conn.Enabled ~= false and conn.Function ~= nil then
                                conn:Fire()
                            end
                        end)
                    end
                end
            end
            if type(fireSig) == "function" then
                pcall(fireSig, sig)
            end
        end

        fireOneSignal(button.Activated)
        task.wait(0.25)
        if teamAlreadySelected() then return true end
        fireOneSignal(button.MouseButton1Click)
        task.wait(0.15)
        if teamAlreadySelected() then return true end

        local ancestorSg = button:FindFirstAncestorWhichIsA("ScreenGui")
        local inset = Vector2.zero
        if not (ancestorSg and ancestorSg.IgnoreGuiInset == true) then
            pcall(function() inset = GuiService:GetGuiInset() end)
        end
        local cx = math.floor(button.AbsolutePosition.X + button.AbsoluteSize.X * 0.5 + inset.X)
        local cy = math.floor(button.AbsolutePosition.Y + button.AbsoluteSize.Y * 0.5 + inset.Y)
        if cx <= 0 or cy <= 0 then return false end

        local ok = pcall(function()
            VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
            task.wait(0.06)
            VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
        end)
        return ok
    end

    local function invokeSetTeamFallback(teamName)
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commF = remotes and remotes:FindFirstChild("CommF_")
        if commF and commF:IsA("RemoteFunction") then
            pcall(function() commF:InvokeServer("SetTeam", teamName) end)
            return true
        end
        return false
    end

    local function tryStartupTeam(teamName, allowRemoteFallback)
        if teamAlreadySelected() then
            RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Đã vào phe (" .. tostring(Player.Team and Player.Team.Name or "OK") .. ")"
            return true, "Nhân vật đã có phe."
        end

        local button = findStartupTeamButton(teamName)
        if button then
            startupUiClickAttempts = startupUiClickAttempts + 1
            clickStartupTeamButton(button, startupUiClickAttempts)
            task.wait(0.75)
            if teamAlreadySelected() then
                RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Đã chọn " .. teamName .. " trên giao diện"
                return true, "Đã chọn phe."
            end
        end

        if allowRemoteFallback and not teamAlreadySelected() then
            if invokeSetTeamFallback(teamName) then
                task.wait(0.6)
                if teamAlreadySelected() then
                    RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Đã chọn " .. teamName .. " (SetTeam)"
                    return true, "Đã chọn phe."
                end
            end
        end

        RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = button
            and ("Đang chờ xác nhận chọn phe (" .. startupUiClickAttempts .. ")...")
            or "Đang chờ màn hình chọn phe Blox Fruits tải xong..."
        return false, RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS
    end

    RuntimeEnv.HAOTOOL_STARTUP_TEAM_PICKER = tryStartupTeam

    -- Thanh chờ siêu nhẹ ở sát mép trên màn hình (Active = false: KHÔNG chặn click/touch vào Hải Tặc / Hải Quân)
    local waitBannerGui = nil
    local waitBannerLabel = nil

    local function destroyWaitBanner()
        if waitBannerGui then
            pcall(function() waitBannerGui:Destroy() end)
            waitBannerGui = nil
            waitBannerLabel = nil
        end
    end
    RuntimeEnv.HAOTOOL_DESTROY_WAIT_BANNER = destroyWaitBanner

    local function updateWaitBanner(text)
        RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = text
        pcall(function()
            if not waitBannerGui or not waitBannerGui.Parent then
                local parentTarget = nil
                if type(gethui) == "function" then
                    local okH, h = pcall(gethui)
                    if okH and h then parentTarget = h end
                end
                if not parentTarget then
                    local okC, cg = pcall(function() return game:GetService("CoreGui") end)
                    if okC and cg then parentTarget = cg end
                end
                if not parentTarget then
                    parentTarget = Player:FindFirstChildOfClass("PlayerGui")
                end
                if not parentTarget then return end

                local old = parentTarget:FindFirstChild("HAOTOOL_TeamWaitBanner")
                if old then old:Destroy() end

                local sg = Instance.new("ScreenGui")
                sg.Name = "HAOTOOL_TeamWaitBanner"
                sg.ResetOnSpawn = false
                sg.DisplayOrder = 1500000
                sg.IgnoreGuiInset = true

                local pill = Instance.new("Frame")
                pill.Name = "Pill"
                pill.Size = UDim2.fromOffset(380, 32)
                pill.Position = UDim2.new(0.5, -190, 0, 12)
                pill.BackgroundColor3 = Color3.fromRGB(16, 19, 25)
                pill.BackgroundTransparency = 0.08
                pill.BorderSizePixel = 0
                pill.Active = false
                pill.Parent = sg

                local corner = Instance.new("UICorner")
                corner.CornerRadius = UDim.new(0, 8)
                corner.Parent = pill

                local stroke = Instance.new("UIStroke")
                stroke.Color = Color3.fromRGB(59, 130, 246)
                stroke.Thickness = 1
                stroke.Transparency = 0.35
                stroke.Parent = pill

                local lbl = Instance.new("TextLabel")
                lbl.Name = "Status"
                lbl.Size = UDim2.new(1, -20, 1, 0)
                lbl.Position = UDim2.fromOffset(10, 0)
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.GothamMedium
                lbl.TextSize = 12
                lbl.TextColor3 = Color3.fromRGB(226, 232, 240)
                lbl.TextXAlignment = Enum.TextXAlignment.Center
                lbl.TextTruncate = Enum.TextTruncate.AtEnd
                lbl.Active = false
                lbl.Parent = pill

                sg.Parent = parentTarget
                waitBannerGui = sg
                waitBannerLabel = lbl
            end
            if waitBannerLabel then
                waitBannerLabel.Text = text
            end
        end)
    end

    -- CỔNG CHỜ ĐỒNG BỘ: Nếu chưa chọn phe hoặc nhân vật chưa spawn xong -> TẠM DỪNG toàn bộ script tại đây!
    -- Khi bạn đã chọn phe sẵn trước khi chạy script -> đi thẳng qua ngay (0ms delay)!
    if not isGameSessionReadyForHub() then
        local gateWaitStart = os.clock()
        local chooseVisibleSince = nil
        local uiTriedAt = 0
        local setTeamTries = 0
        local lastSetTeamAt = 0

        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken and not isGameSessionReadyForHub() do
            if teamAlreadySelected() then
                if (os.clock() - gateWaitStart) >= 1.5 or waitBannerGui then
                    updateWaitBanner("HAOTOOL • Đã chọn phe, đang chờ nhân vật & HUD tải xong...")
                end
            else
                local btn, chooseGui = findStartupTeamButton(startupTeamName)
                if chooseGui and isChooseTeamVisible(chooseGui) and not chooseVisibleSince then
                    chooseVisibleSince = os.clock()
                end
                if startupAutoEnabled then
                    local elapsedGate = os.clock() - gateWaitStart
                    local elapsedGui = chooseVisibleSince and (os.clock() - chooseVisibleSince) or 0
                    if btn and uiTriedAt == 0 and elapsedGui >= 1.8 then
                        uiTriedAt = os.clock()
                        updateWaitBanner("HAOTOOL • Đang tự bấm chọn phe " .. startupTeamName .. "...")
                        clickStartupTeamButton(btn, 1)
                    elseif setTeamTries < 4
                        and ((uiTriedAt > 0 and (os.clock() - uiTriedAt) >= 1.0) or elapsedGate >= 3.2)
                        and (os.clock() - lastSetTeamAt) >= 2.0 then
                        setTeamTries = setTeamTries + 1
                        lastSetTeamAt = os.clock()
                        updateWaitBanner("HAOTOOL • Tự vào phe " .. startupTeamName .. " (" .. setTeamTries .. "/4)...")
                        invokeSetTeamFallback(startupTeamName)
                    elseif elapsedGate >= 1.2 or chooseGui then
                        updateWaitBanner("HAOTOOL • Đang chuẩn bị tự chọn phe " .. startupTeamName .. "...")
                    end
                elseif chooseGui then
                    updateWaitBanner("HAOTOOL • Hãy chạm chọn Hải Tặc / Hải Quân (script tự chạy sau khi vào game)")
                elseif (os.clock() - gateWaitStart) >= 3.5 then
                    updateWaitBanner("HAOTOOL • Đang chờ màn hình chọn phe Blox Fruits tải xong...")
                end
            end
            task.wait(0.25)
        end

        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then
            destroyWaitBanner()
            return
        end

        -- Chờ thêm 2.8s sau khi chọn phe + nhân vật spawn xong để Blox Fruits khởi tạo 100% Kho Vật Phẩm (Inventory), Shop Trái & Cửa Hàng!
        updateWaitBanner("HAOTOOL • Đã vào game, đang chờ Kho Vật Phẩm & Shop tải hoàn tất...")
        local settleUntil = os.clock() + 2.8
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken and os.clock() < settleUntil do
            task.wait(0.15)
        end
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            local minG = pg and pg:FindFirstChild("Main (minimal)")
            local minC = minG and minG:FindFirstChild("ChooseTeam")
            if minC and minC:IsA("GuiObject") and minC.Visible then minC.Visible = false end
            if minG and minG:IsA("ScreenGui") and minG.Enabled and pg:FindFirstChild("Main") then minG.Enabled = false end
            local mainG = pg and pg:FindFirstChild("Main")
            local mainC = mainG and mainG:FindFirstChild("ChooseTeam")
            if mainC and mainC:IsA("GuiObject") and mainC.Visible then mainC.Visible = false end
            local cam = Workspace.CurrentCamera
            local ch = Player.Character
            local hm = ch and ch:FindFirstChildOfClass("Humanoid")
            if cam and hm and cam.CameraType == Enum.CameraType.Scriptable then
                cam.CameraSubject = hm
                cam.CameraType = Enum.CameraType.Custom
            end
        end)
        destroyWaitBanner()
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then
            return
        end
        RuntimeEnv.HAOTOOL_INV_QUIET_UNTIL = os.clock() + 5.0
    end

    -- Dọn sạch thanh CoreGui.Backpack mặc định nếu phiên cũ từng ép bật chồng đè lên thanh Hotbar tùy biến của Blox Fruits Update 30
    pcall(function()
        local sg = game:GetService("StarterGui")
        if sg:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) ~= true then return end
        local pg = Player:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        local cam = Workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local hasCustomHotbar = false
        for _, gui in ipairs(pg:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled then
                local gLow = string.lower(gui.Name)
                if gLow:find("hotbar", 1, true) or gLow:find("backpack", 1, true) then
                    for _, desc in ipairs(gui:GetDescendants()) do
                        if desc:IsA("GuiObject") and desc.Visible and desc.AbsoluteSize.X >= 32 and desc.AbsoluteSize.Y >= 32
                            and desc.AbsolutePosition.Y >= vp.Y * 0.68 then
                            hasCustomHotbar = true
                            break
                        end
                    end
                elseif gLow == "main" or gLow:find("hud", 1, true) then
                    for _, desc in ipairs(gui:GetDescendants()) do
                        if desc:IsA("GuiObject") and desc.Visible then
                            local dLow = string.lower(desc.Name)
                            if (dLow:find("hotbar", 1, true) or dLow:find("backpack", 1, true) or dLow == "slots")
                                and desc.AbsoluteSize.X >= 32 and desc.AbsoluteSize.Y >= 32
                                and desc.AbsolutePosition.Y >= vp.Y * 0.68 then
                                hasCustomHotbar = true
                                break
                            end
                        end
                    end
                end
            end
            if hasCustomHotbar then break end
        end
        if hasCustomHotbar then
            sg:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
        end
    end)

    RuntimeEnv.HAOTOOL_STARTUP_GATE_PASSED = true
    RuntimeEnv.HAOTOOL_STARTUP_TEAM_STATUS = "Đã vào phe (" .. tostring(Player.Team and Player.Team.Name or "OK") .. ")"
end

local featureErrors = {}
RuntimeEnv.HAOTOOL_IS_MENU_OPEN = function()
    if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true then return true end
    local win = RuntimeEnv.HAOTOOL_WINDOW
    if not win then return false end
    local ok, vis = pcall(function()
        local r = win.Root
        return r ~= nil and r.Visible == true
    end)
    return ok and vis == true
end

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

    -- Tầng 2: _WorldOrigin.Locations (O(1) GetChildren — luôn có sẵn trên client dù StreamingEnabled đang bật!)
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

    -- Tầng 3: _WorldOrigin.EnemySpawns (luôn replicate đủ toàn Sea)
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

    -- Tầng 4 (Dự phòng): Đọc nhãn phiên bản game góc dưới trái (VD: "v30.1.7-Sea2 : 77638ba7")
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

-- SaveManager & InterfaceManager được nạp bất đồng bộ trong 12_ui.lua sau khi Tab 1 đã hiện để không làm khựng khung hình mở menu!
end)()
