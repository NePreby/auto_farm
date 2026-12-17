local RuntimeEnv = getgenv and getgenv() or _G
local storageFolder = "HaoToolHub"
local storageFile = storageFolder .. "/autoload.lua"
local fluentFile = storageFolder .. "/fluent.lua"
local sourceSaved = false
RuntimeEnv.HAOTOOL_BOOTSTRAPPING = true

-- ====== TỰ CHỌN PHE TRƯỚC KHI NẠP LOADSCRIPT CHÍNH (HỖ TRỢ getgenv().Team = "Pirates" / "Marines") ======
do
    local function normalizeTeamValue(v)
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

    if not game:IsLoaded() then
        pcall(function() game.Loaded:Wait() end)
    end

    local playersSvc = game:GetService("Players")
    local plr = playersSvc.LocalPlayer
    while not plr do
        task.wait(0.2)
        plr = playersSvc.LocalPlayer
    end

    local savedPref = nil
    if type(readfile) == "function" then
        pcall(function()
            local raw = readfile("HaoToolHub/session.json")
            if type(raw) == "string" and #raw > 2 then
                savedPref = game:GetService("HttpService"):JSONDecode(raw)
            end
        end)
    end

    local explicitTeam = normalizeTeamValue(RuntimeEnv.Team) or normalizeTeamValue(_G.Team)
    local teamName = explicitTeam
        or normalizeTeamValue(RuntimeEnv.PreferredTeam)
        or normalizeTeamValue(_G.PreferredTeam)
        or (type(savedPref) == "table" and normalizeTeamValue(savedPref.PreferredTeam))
        or "Pirates"
    _G.PreferredTeam = teamName

    local autoPick = true
    if explicitTeam ~= nil then
        autoPick = true
    elseif type(savedPref) == "table" and savedPref.TeamDefaultV524 == true then
        local validPendingHop = (savedPref.PendingHopResume == true)
            and (savedPref.UserActivatedSession == true)
            and (type(savedPref.HopArmedAtUnix) == "number")
            and (math.abs(os.time() - savedPref.HopArmedAtUnix) <= 300)
        autoPick = (savedPref.AutoChooseTeam ~= false) or validPendingHop
    end

    local function hasTeamNow()
        return plr.Team ~= nil and plr.Neutral == false
    end

    if not hasTeamNow() then
        local preBannerGui, preBannerLbl = nil, nil
        local function destroyPreBanner()
            if preBannerGui then
                pcall(function() preBannerGui:Destroy() end)
                preBannerGui = nil
                preBannerLbl = nil
            end
        end
        local function setPreBanner(txt)
            pcall(function()
                if not preBannerGui or not preBannerGui.Parent then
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
                        parentTarget = plr:FindFirstChildOfClass("PlayerGui")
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
                    pill.Size = UDim2.fromOffset(390, 32)
                    pill.Position = UDim2.new(0.5, -195, 0, 12)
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
                    preBannerGui = sg
                    preBannerLbl = lbl
                end
                if preBannerLbl then preBannerLbl.Text = txt end
            end)
        end

        local function isVisibleChain(node, pg)
            if not node or not node.Parent or not pg then return false end
            local cur = node
            local hasSg = false
            while cur and cur ~= pg do
                if cur:IsA("GuiObject") then
                    if not cur.Visible then return false end
                elseif cur:IsA("ScreenGui") then
                    if not cur.Enabled then return false end
                    hasSg = true
                end
                cur = cur.Parent
            end
            return cur == pg and hasSg
        end

        local function findChooseGuiNow(pg)
            if not pg then return nil end
            local minG = pg:FindFirstChild("Main (minimal)")
            local minC = minG and minG:FindFirstChild("ChooseTeam")
            if minC and isVisibleChain(minC, pg) then return minC end
            local mainG = pg:FindFirstChild("Main")
            local mainC = mainG and mainG:FindFirstChild("ChooseTeam")
            if mainC and isVisibleChain(mainC, pg) then return mainC end
            for _, d in ipairs(pg:GetDescendants()) do
                if d.Name == "ChooseTeam" and isVisibleChain(d, pg) then
                    return d
                end
            end
            return nil
        end

        local function findTeamButtonNow(cg, pg)
            if not cg then return nil end
            local container = cg:FindFirstChild("Container")
            local teamNode = container and container:FindFirstChild(teamName)
            if teamNode then
                local frame = teamNode:FindFirstChild("Frame")
                local textBtn = frame and frame:FindFirstChild("TextButton")
                if textBtn and textBtn:IsA("GuiButton") and isVisibleChain(textBtn, pg) then return textBtn end
                local vp = frame and frame:FindFirstChild("ViewportFrame")
                local vpBtn = vp and vp:FindFirstChild("TextButton")
                if vpBtn and vpBtn:IsA("GuiButton") and isVisibleChain(vpBtn, pg) then return vpBtn end
                local anyBtn = teamNode:FindFirstChildWhichIsA("TextButton", true) or teamNode:FindFirstChildWhichIsA("GuiButton", true)
                if anyBtn and isVisibleChain(anyBtn, pg) then return anyBtn end
            end
            local keywords = teamName == "Marines" and {"marine", "hải quân", "hai quan"} or {"pirate", "hải tặc", "hai tac"}
            for _, obj in ipairs(cg:GetDescendants()) do
                if obj:IsA("GuiButton") and isVisibleChain(obj, pg) then
                    local parts = {obj.Name}
                    if obj:IsA("TextButton") and type(obj.Text) == "string" then
                        table.insert(parts, obj.Text)
                    end
                    for _, child in ipairs(obj:GetDescendants()) do
                        if child:IsA("TextLabel") and type(child.Text) == "string" and child.Text ~= "" then
                            table.insert(parts, child.Text)
                        end
                    end
                    local anc = obj.Parent
                    for _ = 1, 4 do
                        if not anc or anc == cg then break end
                        table.insert(parts, anc.Name)
                        anc = anc.Parent
                    end
                    local joined = string.lower(table.concat(parts, " "))
                    for _, kw in ipairs(keywords) do
                        if string.find(joined, kw, 1, true) then
                            return obj
                        end
                    end
                end
            end
            return nil
        end

        local vim = game:GetService("VirtualInputManager")
        local guiSvc = game:GetService("GuiService")
        local rs = game:GetService("ReplicatedStorage")
        local fireSig = RuntimeEnv.firesignal or _G.firesignal
        local getConns = (type(getconnections) == "function" and getconnections) or RuntimeEnv.getconnections

        local function triggerGuiSignal(sig)
            if type(getConns) == "function" then
                local okC, conns = pcall(getConns, sig)
                if okC and type(conns) == "table" then
                    for _, c in ipairs(conns) do
                        pcall(function()
                            if c.Enabled ~= false and c.Function ~= nil then
                                c:Fire()
                            end
                        end)
                    end
                end
            end
            if type(fireSig) == "function" then
                pcall(fireSig, sig)
            end
        end

        local function clickTeamButtonOnce(btn)
            if not btn or not btn.Parent then return end
            triggerGuiSignal(btn.Activated)
            task.wait(0.25)
            if hasTeamNow() then return end
            triggerGuiSignal(btn.MouseButton1Click)
            task.wait(0.15)
            if hasTeamNow() then return end
            if btn.AbsoluteSize.X > 10 and btn.AbsoluteSize.Y > 10 then
                local ancSg = btn:FindFirstAncestorWhichIsA("ScreenGui")
                local inset = Vector2.zero
                if not (ancSg and ancSg.IgnoreGuiInset == true) then
                    pcall(function() inset = guiSvc:GetGuiInset() end)
                end
                local cx = math.floor(btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5 + inset.X)
                local cy = math.floor(btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + inset.Y)
                if cx > 0 and cy > 0 then
                    pcall(function()
                        vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                        task.wait(0.06)
                        vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
                    end)
                end
            end
        end

        local function callSetTeamRemote()
            local remotes = rs:FindFirstChild("Remotes")
            local commF = remotes and remotes:FindFirstChild("CommF_")
            if commF and commF:IsA("RemoteFunction") then
                pcall(function() commF:InvokeServer("SetTeam", teamName) end)
                pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true) end)
                return true
            end
            return false
        end

        local preWaitStart = os.clock()
        local chooseSeenAt = nil
        local uiTriedAt = 0
        local setTeamTries = 0
        local lastSetTeamAt = 0

        while not hasTeamNow() do
            local pg = plr:FindFirstChildOfClass("PlayerGui")
            local cg = findChooseGuiNow(pg)
            if cg and not chooseSeenAt then
                chooseSeenAt = os.clock()
            end
            if pg then
                if autoPick then
                    local elapsedStart = os.clock() - preWaitStart
                    local elapsedChoose = chooseSeenAt and (os.clock() - chooseSeenAt) or 0
                    -- Bước 1: Thử bấm nút giao diện sau 1.8s UI ổn định
                    if cg and uiTriedAt == 0 and elapsedChoose >= 1.8 then
                        local btn = findTeamButtonNow(cg, pg)
                        uiTriedAt = os.clock()
                        if btn then
                            setPreBanner("HAOTOOL • Tự chọn phe " .. teamName .. " trước khi nạp script...")
                            clickTeamButtonOnce(btn)
                        end
                    -- Bước 2: Dự phòng chắc chắn gọi SetTeam nếu nút UI không phản hồi sau 1.0s hoặc không thấy nút sau 3.2s
                    elseif setTeamTries < 4
                        and ((uiTriedAt > 0 and (os.clock() - uiTriedAt) >= 1.0) or elapsedStart >= 3.2)
                        and (os.clock() - lastSetTeamAt) >= 2.0 then
                        setTeamTries = setTeamTries + 1
                        lastSetTeamAt = os.clock()
                        setPreBanner("HAOTOOL • Đang vào phe " .. teamName .. " (" .. setTeamTries .. "/4)...")
                        callSetTeamRemote()
                    else
                        setPreBanner("HAOTOOL • Đang chuẩn bị tự chọn phe " .. teamName .. "...")
                    end
                else
                    setPreBanner("HAOTOOL • Hãy chạm chọn Hải Tặc / Hải Quân (script tự nạp sau khi vào game)")
                end
            end
            task.wait(0.25)
        end

        -- Chờ nhân vật + Data.Level + PlayerGui.Main tải đủ rồi mới nạp HAOTOOL_SOURCE
        setPreBanner("HAOTOOL • Đã vào phe " .. tostring(plr.Team and plr.Team.Name or teamName) .. ", đang chờ nhân vật & HUD...")
        local spawnDeadline = os.clock() + 25
        while os.clock() < spawnDeadline do
            local ch = plr.Character
            local hm = ch and ch:FindFirstChildOfClass("Humanoid")
            local rp = ch and ch:FindFirstChild("HumanoidRootPart")
            local data = plr:FindFirstChild("Data")
            local pg = plr:FindFirstChildOfClass("PlayerGui")
            if ch and hm and hm.Health > 0 and rp and data and data:FindFirstChild("Level") and pg and pg:FindFirstChild("Main") then
                break
            end
            task.wait(0.2)
        end

        pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true) end)
        setPreBanner("HAOTOOL • Đã vào game, đang ổn định Kho Vật Phẩm & Shop...")
        task.wait(2.8)

        -- Dọn dẹp ChooseTeam / Camera nếu game chưa tự ẩn sau nhánh SetTeam
        pcall(function()
            local pg = plr:FindFirstChildOfClass("PlayerGui")
            local minG = pg and pg:FindFirstChild("Main (minimal)")
            local minC = minG and minG:FindFirstChild("ChooseTeam")
            if minC and minC:IsA("GuiObject") and minC.Visible then
                minC.Visible = false
            end
            if minG and minG:IsA("ScreenGui") and minG.Enabled and pg:FindFirstChild("Main") then
                minG.Enabled = false
            end
            local mainG = pg and pg:FindFirstChild("Main")
            local mainC = mainG and mainG:FindFirstChild("ChooseTeam")
            if mainC and mainC:IsA("GuiObject") and mainC.Visible then
                mainC.Visible = false
            end
            local cam = workspace.CurrentCamera
            local ch = plr.Character
            local hm = ch and ch:FindFirstChildOfClass("Humanoid")
            if cam and hm and cam.CameraType == Enum.CameraType.Scriptable then
                cam.CameraSubject = hm
                cam.CameraType = Enum.CameraType.Custom
            end
        end)

        destroyPreBanner()
        RuntimeEnv.HAOTOOL_INV_QUIET_UNTIL = os.clock() + 5.0
        RuntimeEnv.HAOTOOL_PREBOOT_SETTLED = true
    else
        local ch = plr.Character
        local hm = ch and ch:FindFirstChildOfClass("Humanoid")
        local rp = ch and ch:FindFirstChild("HumanoidRootPart")
        local data = plr:FindFirstChild("Data")
        local pg = plr:FindFirstChildOfClass("PlayerGui")
        if ch and hm and hm.Health > 0 and rp and data and data:FindFirstChild("Level") and pg and pg:FindFirstChild("Main") then
            RuntimeEnv.HAOTOOL_PREBOOT_SETTLED = true
        end
    end
end

-- Chuyển ghi đĩa 1.7 MB (autoload.lua + fluent.lua) ra nền sau 1.2s để không làm đơ luồng khởi động!
sourceSaved = false
RuntimeEnv.HAOTOOL_SOURCE_SAVED = false
RuntimeEnv.HAOTOOL_CACHED_SOURCE = HAOTOOL_SOURCE
RuntimeEnv.HAOTOOL_EMBEDDED_FLUENT_SOURCE = HAOTOOL_FLUENT_SOURCE

if type(writefile) == "function" then
    task.delay(1.2, function()
        if makefolder then
            pcall(function()
                if not isfolder or not isfolder(storageFolder) then makefolder(storageFolder) end
            end)
        end
        local function writeIfChanged(path, content)
            local needWrite = true
            if type(readfile) == "function" then
                local okR, old = pcall(readfile, path)
                if okR and type(old) == "string" and old == content then
                    needWrite = false
                end
            end
            if needWrite then
                return pcall(writefile, path, content)
            end
            return true
        end
        local okSrc = writeIfChanged(storageFile, HAOTOOL_SOURCE)
        sourceSaved = okSrc == true
        RuntimeEnv.HAOTOOL_SOURCE_SAVED = sourceSaved
        task.wait(0.25)
        writeIfChanged(fluentFile, HAOTOOL_FLUENT_SOURCE)
    end)
end

local function failStartup(message)
    RuntimeEnv.HAOTOOL_BOOTSTRAPPING = nil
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
    RuntimeEnv.HAOTOOL_BOOTSTRAPPING = nil
    local ok, runError = pcall(runner)
    if not ok then
        failStartup(runError)
        warn("[HAOTOOL] Tool gặp lỗi: " .. tostring(runError))
    elseif RuntimeEnv.HAOTOOL_UI_READY then
        RuntimeEnv.HAOTOOL_LAST_FATAL_ERROR = nil
    end
end
