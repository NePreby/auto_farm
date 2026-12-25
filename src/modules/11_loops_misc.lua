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
        task.wait(activeChest and (_G.MultiAccMode and 0.45 or 0.35) or (_G.AutoFarmChest and 0.9 or 2.2))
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
                    local chNow = Player.Character
                    local rpNow = chNow and chNow:FindFirstChild("HumanoidRootPart")
                    if rpNow and firetouchinterest and targetChest.Parent
                        and not targetChest:IsDescendantOf(chNow)
                        and targetChest:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                        pcall(function()
                            firetouchinterest(rpNow, targetChest, 0)
                            task.wait(0.05)
                            if targetChest.Parent and rpNow.Parent
                                and not targetChest:IsDescendantOf(chNow)
                                and targetChest:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                                firetouchinterest(rpNow, targetChest, 1)
                            end
                        end)
                    end
                    task.wait(0.15)
                end
            end)
        end
    end
end)

-- ====== LOOP 12: Auto Gacha Fruit (mỗi 2 giờ) & Random Kẹo Festive Gacha (250 Kẹo) ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait((_G.AutoGachaFruit or _G.ChristmasAutoGacha) and 3 or 5)
        local inRaidNow = type(RuntimeEnv.HAOTOOL_IS_IN_RAID_FN) == "function" and RuntimeEnv.HAOTOOL_IS_IN_RAID_FN() or false
        if not inRaidNow and (RuntimeEnv.HAOTOOL_GACHA_HOLD_UNTIL or 0) <= os.clock() then
            if _G.AutoGachaFruit and not _G.ChristmasAutoGacha and FruitStorage and FruitStorage.RollGacha
                and FruitStorage.GetNextGachaWait and FruitStorage.GetNextGachaWait() <= 0 then
                runFeature("Auto Gacha", function()
                    FruitStorage.RollGacha(false)
                end)
            end
            if _G.ChristmasAutoGacha and EventModule
                and EventModule.IsWinterGachaReady and EventModule.IsWinterGachaReady() then
                runFeature("Auto Random Kẹo (Festive Gacha)", function()
                    EventModule.RollWinterGachaIfReady()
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

trackConnection(RunService.Heartbeat:Connect(function()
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

-- ====== LOOP 15: Anti-AFK (tương thích PC, Mobile & MuMu Player — kèm keepalive 12 phút chống lỗi 278 khi tắt 3D) ======
local function performSafeAntiAfkPulse()
    local okVU = pcall(function()
        local cam = workspace.CurrentCamera
        local cf = cam and cam.CFrame or CFrame.new()
        VirtualUser:Button2Down(Vector2.new(0, 0), cf)
        task.wait(0.08)
        VirtualUser:Button2Up(Vector2.new(0, 0), cf)
    end)
    if not okVU then
        VirtualInputManager:SendMouseButtonEvent(0, 0, 1, true, game, 0)
        task.wait(0.04)
        VirtualInputManager:SendMouseButtonEvent(0, 0, 1, false, game, 0)
    end
end

trackConnection(Player.Idled:Connect(function()
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if _G.AntiAFK then
        runFeature("Anti AFK", performSafeAntiAfkPulse)
    end
end))

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(720)
        if _G.AntiAFK then
            runFeature("Anti AFK Keepalive", performSafeAntiAfkPulse)
        end
    end
end)

-- ====== LOOP 16: ESP Update Loop (ngủ hoàn toàn khi tắt tất cả ESP để 0% CPU) ======
task.spawn(function()
    local espWasActive = false
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local anyEsp = _G.ESPPlayer or _G.ESPMob or _G.ESPBoss or _G.FruitESP
            or _G.ESPChest or _G.ESPGiftBox or _G.ESPGiftBoxDebug or _G.ESPFlower or _G.ESPIsland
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

            if _G.ESPGiftBox and EventModule and type(EventModule.GetGiftBoxESPTargets) == "function" then
                local giftColor = _G.ESPGiftBoxColor or Color3.fromRGB(0, 255, 220)
                for _, entry in ipairs(EventModule.GetGiftBoxESPTargets(maxDistance)) do
                    local targetObj = entry.obj
                    if targetObj and targetObj.Parent then
                        seen[targetObj] = true
                        local label = entry.isSparkle and "🎁 Hộp Quà" or "📦 Quà (Prompt)"
                        createESP(targetObj, "giftbox", giftColor, label)
                    end
                end
            end

            if _G.ESPGiftBoxDebug and EventModule and type(EventModule.ProbeNearbyGiftObjects) == "function" then
                local _, dbgEntries = EventModule.ProbeNearbyGiftObjects(100)
                local dbgColor = Color3.fromRGB(255, 165, 0)
                for _, row in ipairs(dbgEntries) do
                    local obj = row.obj
                    if obj and obj.Parent and not seen[obj] then
                        seen[obj] = true
                        local fl = (row.flagStr and row.flagStr ~= "") and (" [" .. row.flagStr .. "]") or ""
                        createESP(obj, "giftbox_dbg", dbgColor, "[DBG] " .. obj.Name .. fl)
                    end
                end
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
        task.wait(activeDodge and 0.15 or (_G.AutoDodge and 0.8 or 2.5))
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

-- ====== Tự động kết nối lại bền bỉ khi mất mạng / văng server (Multi-Acc Jitter + ErrorPrompt Watchdog) ======
do
    local reconnectingNow = false
    local reconnectAttempts = 0
    local okGs, guiSvc = pcall(function() return game:GetService("GuiService") end)

    local function isDisconnectPromptVisible()
        local hasErr = false
        pcall(function()
            if okGs and guiSvc and guiSvc.GetErrorCode then
                local code = guiSvc:GetErrorCode()
                if code and code ~= Enum.ConnectionError.OK then
                    hasErr = true
                end
            end
        end)
        if hasErr then return true end
        pcall(function()
            local cg = game:GetService("CoreGui")
            local promptGui = cg and cg:FindFirstChild("RobloxPromptGui")
            local overlay = promptGui and promptGui:FindFirstChild("promptOverlay")
            if overlay and overlay:FindFirstChild("ErrorPrompt") then
                hasErr = true
            end
        end)
        return hasErr
    end

    local function triggerPersistentReconnect(reasonMsg)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        if _G.AutoReconnect ~= true or reconnectingNow then return end
        reconnectingNow = true
        task.spawn(function()
            local lowerMsg = string.lower(tostring(reasonMsg or ""))
            local forceFreshServer = lowerMsg:find("kick", 1, true) ~= nil
                or lowerMsg:find("267", 1, true) ~= nil
                or lowerMsg:find("277", 1, true) ~= nil
                or lowerMsg:find("279", 1, true) ~= nil
                or lowerMsg:find("773", 1, true) ~= nil
                or lowerMsg:find("shut", 1, true) ~= nil
                or lowerMsg:find("full", 1, true) ~= nil
            while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken and _G.AutoReconnect == true do
                reconnectAttempts = reconnectAttempts + 1
                if type(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT) == "function" then
                    pcall(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT, true, not forceFreshServer)
                else
                    pcall(saveTeleportState, true, not forceFreshServer)
                end
                -- Độ trễ ngẫu nhiên theo từng acc tránh 5-10 giả lập MuMu kết nối lại cùng 1 giây gây lỗi 773/279
                local jitter = (reconnectAttempts == 1)
                    and (2.5 + math.random() * 4.0)
                    or (8.0 + math.random() * 6.0)
                task.wait(jitter)
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or _G.AutoReconnect ~= true then break end

                local trySame = (not forceFreshServer) and reconnectAttempts == 1 and #Players:GetPlayers() > 1
                local okTp = pcall(function()
                    if trySame then
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Player)
                    else
                        TeleportService:Teleport(game.PlaceId, Player)
                    end
                end)
                if not okTp then
                    task.wait(2.5)
                    pcall(function() TeleportService:Teleport(game.PlaceId, Player) end)
                end
                -- Chờ 14s xem teleport có thành công không; nếu bảng lỗi vẫn còn thì tự thử lại vòng sau!
                task.wait(14.0)
                if not isDisconnectPromptVisible() then
                    break
                end
            end
            reconnectingNow = false
        end)
    end

    if okGs and guiSvc and guiSvc.ErrorMessageChanged then
        trackConnection(guiSvc.ErrorMessageChanged:Connect(function(errMsg)
            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
            if type(errMsg) == "string" and errMsg ~= "" then
                triggerPersistentReconnect(errMsg)
            end
        end))
    end

    -- Watchdog 6 giây phòng trường hợp Android/MuMu hiện ErrorPrompt mà không bắn ErrorMessageChanged
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(6.0)
            if _G.AutoReconnect == true and (not reconnectingNow) and isDisconnectPromptVisible() then
                triggerPersistentReconnect("watchdog_prompt")
            end
        end
    end)
end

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