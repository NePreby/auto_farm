------------------------------------------------------------
-- PHẦN 6: VÒNG LẶP NỀN (BACKGROUND LOOPS)
------------------------------------------------------------

-- ====== LOOP 0: Tự động làm Saber Puzzle ======
local lastFarmStatus = "Chờ bật Auto Farm Level"
local lastFruitStatus = "Chờ bật Auto Nhặt Trái"
;(function()
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(0.2)
        if _G.AutoSea2Quest and modeCanMove("sea2") then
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
        elseif _G.AutoSaberQuest and modeCanMove("saber") then
            runFeature("Saber Puzzle", SaberQuest.Step)
        end
    end
end)

-- ====== LOOP 1: Auto Farm Level ======
local lastFarmSpotPos = nil
local lastFarmSpotSig = nil
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(0.05)

        if _G.AutoFarmLevel and modeCanMove("level") then
            runFeature("Auto Farm Level", function()
                local level = getPlayerLevel()
                if Sea2Quest.ShouldRun(level) then
                    Sea2Quest.Step()
                    lastFarmStatus = Sea2Quest.GetStatus()
                    return
                end

                local quest = getQuestData(level)
                local method = _G.FarmMethod or "Quest"
                if not quest then
                    lastFarmStatus = "Không có dữ liệu quest cho cấp " .. level
                    return
                end

                local currentSig = questSignature(quest)
                if method == "Quest" then
                    -- Cập nhật tiến độ giết quái / thưởng Beli mỗi tick để nhận nhiệm vụ mới NGAY LẬP TỨC khi xong
                    QuestTracker.TrackCombatProgress(quest)

                    local expectedSignature = currentSig
                    -- Nếu vừa mở script mà người chơi ĐANG có sẵn đúng nhiệm vụ trên đảo hiện tại (VD: 4/8 Biệt Đội Hoàng Gia),
                    -- tiếp tục làm tiếp thay vì hủy bỏ nhiệm vụ cũ!
                    if acceptedQuestSignature == nil and hasClassicQuestGuiVisible() then
                        local qText = getActiveQuestText()
                        local mobNorm = normalizeMobName(quest.MobName)
                        local charR = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                        local nearQuestIsland = charR and ((charR.Position - quest.QuestNpc).Magnitude <= 900 or (charR.Position - quest.MobPosition).Magnitude <= 900)
                        if (mobNorm ~= "" and qText:find(mobNorm, 1, true)) or nearQuestIsland then
                            acceptedQuestSignature = expectedSignature
                            QuestTracker.OnAccepted(quest)
                        end
                    end

                    -- Chỉ hủy quest cũ khi thật sự vừa lên cấp sang nhiệm vụ đảo mới (acceptedQuestSignature ~= expectedSignature)
                    local needSwitchQuest = (acceptedQuestSignature ~= nil and acceptedQuestSignature ~= expectedSignature)
                        or (hasClassicQuestGuiVisible() and acceptedQuestSignature ~= expectedSignature)
                    if needSwitchQuest and (os.clock() - lastAbandonQuestAt) >= 8 then
                        lastAbandonQuestAt = os.clock()
                        lastFarmStatus = "Đang đổi sang quest đảo mới: "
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
                        lastFarmStatus = "Vừa xong/chưa có nhiệm vụ → đang nhận " .. tostring(quest.MobName)
                        if not startQuest(quest) then return end
                    end
                end

                local isSubmerged = quest.Travel == "Submerged"
                local liveNpcAnchor = WorldResolver.LastQuestNpcPos or WorldResolver.GetCompassQuestTargetPos(quest.QuestNpc.Y)
                local liveMobPos, isLiveVerified = WorldResolver.GetLiveMobAnchor(quest.MobName, quest.MobPosition, isSubmerged, quest.Island, liveNpcAnchor)
                liveMobPos = liveMobPos or quest.MobPosition

                local targetMob
                if method == "Nearest" then
                    targetMob = findMob("", true)
                elseif method == "Selected Mob" then
                    targetMob = findMob(_G.SelectedMob, false)
                else
                    targetMob = findMob(quest.MobName, false, liveMobPos)
                end

                if not targetMob then
                    if activeFarmTarget ~= nil or farmState == "attacking" then
                        clearFarmTarget()
                    end
                    if method == "Quest" then
                        lastFarmStatus = "Đứng chờ quái " .. tostring(quest.MobName) .. " hồi sinh..."
                        if ensureQuestArea(quest) then
                            local char = Player.Character
                            local rootPart = char and char:FindFirstChild("HumanoidRootPart")
                            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                            if not rootPart then return end

                            local waitLift = math.max(8, tonumber(_G.FarmHeight) or 15)
                            -- Kiểm tra cả khoảng cách ngang (<= 220) VÀ độ cao (<= 85) để phân biệt tầng NPC (Y=716) với tầng bãi quái (Y=295) trên Đảo Trời!
                            local atLiveFarmSpot = lastFarmSpotPos ~= nil
                                and lastFarmSpotSig == currentSig
                                and Vector3.new(rootPart.Position.X - lastFarmSpotPos.X, 0, rootPart.Position.Z - lastFarmSpotPos.Z).Magnitude <= 220
                                and math.abs(rootPart.Position.Y - lastFarmSpotPos.Y) <= 85

                            if atLiveFarmSpot then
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
                engageTarget(targetMob, bringName, _G.SelectWeapon)
            end)
        else
            if not _G.AutoFarmLevel then
                lastFarmStatus = "Chờ bật Auto Farm Level"
                lastFarmSpotPos = nil
                lastFarmSpotSig = nil
            end
        end
    end
end)

-- ====== LOOP 2: Auto Farm Mastery ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(0.03)

        if _G.AutoFarmMastery and modeCanMove("mastery") then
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
        task.wait(0.03)

        if _G.AutoFarmBoss and modeCanMove("boss") then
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
-- ====== LOOP 4: Auto Farm Sea Beast ======
local lastSeaBeastWarning = 0
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(0.05)

        if _G.AutoFarmSeaBeast and modeCanMove("sea_beast") then
            runFeature("Auto Sea Beast", function()
                if WorldSea == 1 then
                    if os.clock() - lastSeaBeastWarning >= 15 then
                        lastSeaBeastWarning = os.clock()
                        notify("Quái biển", "Quái biển chỉ xuất hiện tại Biển 2 và Biển 3.", 5)
                    end
                    return
                end
                local candidates = {}
                for _, obj in ipairs(workspace:GetChildren()) do
                    table.insert(candidates, obj)
                    if obj:IsA("Folder") and string.find(string.lower(obj.Name), "sea", 1, true) then
                        for _, child in ipairs(obj:GetChildren()) do table.insert(candidates, child) end
                    end
                end

                for _, obj in ipairs(candidates) do
                    local humanoid = obj:FindFirstChildOfClass("Humanoid")
                    local rootPart = obj:FindFirstChild("HumanoidRootPart")
                    local lowerName = string.lower(obj.Name)
                    if humanoid and humanoid.Health > 0 and rootPart
                        and (string.find(lowerName, "sea beast", 1, true)
                            or string.find(lowerName, "seabeast", 1, true)) then
                        engageTarget(obj, obj.Name, _G.SelectWeapon, true)
                        return
                    end
                end
                clearFarmTarget()
            end)
        end
    end
end)

-- ====== LOOP 6: Auto Farm Factory Sea 2 ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(0.05)
        if _G.AutoFactory and modeCanMove("factory") then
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

-- Hoàn nguyên mục tiêu cũ khi đổi giữa hai chế độ farm; KHÔNG hủy chuyến bay thủ công hoặc chuyến bay vừa khởi động.
local supervisedMovementMode = nil
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(0.15)
        local mode = getActiveMovementMode()
        if mode ~= supervisedMovementMode then
            if supervisedMovementMode ~= nil and mode ~= "manual"
                and (farmState == "attacking" or farmState == "waiting" or activeFarmTarget) then
                stopFarmMovement()
            end
            supervisedMovementMode = mode
        elseif mode == nil and (farmState ~= "idle" or activeFarmTarget or currentTween) then
            stopFarmMovement()
        end
    end
end)
-- ====== LOOP 0: Tự động cập nhật WorldSea khi chuyển vùng / load map ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(1)
        local detectedSea = detectWorldSea()
        if detectedSea and detectedSea ~= WorldSea then
            WorldSea = detectedSea
            pcall(function()
                local win = RuntimeEnv.HAOTOOL_WINDOW
                if win and type(win.SetSubTitle) == "function" then
                    win:SetSubTitle("V" .. RequestedScriptVersion .. "  •  Biển " .. WorldSea .. "  |  Trung tâm điều khiển")
                end
            end)
        end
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
        task.wait(0.75)
        if _G.AutoHaki or _G.AutoKen or _G.AutoObsV2 then
            checkHaki()
        end
        if _G.AutoFarmObs then activateObservation(false) end
    end
end)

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
        task.wait(0.08)
        if _G.AutoFarmBone and modeCanMove("bone") then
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
        task.wait(0.5)

        if not _G.AutoCollectFruit then activeFruitTarget = nil end
        if _G.AutoFruitFinder or _G.AutoCollectFruit then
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
                    activeFruitTarget = fruit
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
                            lastFruitStatus = "Đã nhặt " .. fruit.Name
                            notify("🍎 Đã nhặt trái", fruit.Name, 5)
                            if _G.AutoStoreFruit and FruitStorage and FruitStorage.StoreNow then
                                task.delay(0.5, function() FruitStorage.StoreNow(false) end)
                            end
                        else
                            local fails = (fruitFailCounts[fruit] or 0) + 1
                            fruitFailCounts[fruit] = fails
                            if fails >= 3 then
                                ignoredFruits[fruit] = true
                                activeFruitTarget = nil
                                lastFruitStatus = "Bỏ qua trái không nhặt được: " .. fruit.Name
                            else
                                lastFruitStatus = "Đang thử nhặt lại " .. fruit.Name .. " (" .. fails .. "/3)"
                            end
                        end
                    elseif not fruit then
                        activeFruitTarget = nil
                    end
                end
            end)
        end
    end
end)
-- ====== LOOP 8: Auto Raid / Farm Fragment ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local movementMode = getActiveMovementMode()
        local wantsRaid = (_G.AutoFarmFragment and movementMode == "fragment")
            or (_G.AutoRaid and (movementMode == nil or movementMode == "raid"))
        local wantsCombat = (_G.AutoRaidFarm and movementMode == "raid")
            or (_G.AutoFarmFragment and movementMode == "fragment")
        task.wait((wantsRaid and wantsCombat) and 0.05 or 0.8)

        if wantsRaid then
            runFeature("Auto Raid", function()
                if not isInRaid() then
                    startSelectedRaid()
                    return
                end

                if wantsCombat then
                    local targetMob = findMob("", true)
                    if targetMob then
                        engageTarget(targetMob, targetMob.Name, _G.SelectWeapon)
                    else
                        clearFarmTarget()
                    end
                end
            end)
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
