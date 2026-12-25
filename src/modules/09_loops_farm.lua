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
        local secret3000Active = _G.AutoSecret3000 or _G.AutoSecret3000DoNow or _G.AutoSecret3000ByMap
            or (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.IsActive and RuntimeEnv.HAOTOOL_SECRET3000.IsActive())
        local fsActive = _G.AutoFightingStyleQuest == true
        local swordActive = _G.AutoSwordQuest == true
        local anyQuestOn = _G.AutoSea2Quest or _G.AutoSea3Quest or _G.AutoSaberQuest or _G.AutoElectricV1Quest or fsActive or swordActive or secret3000Active
        task.wait((fsActive or swordActive) and (_G.MultiAccMode and 0.10 or 0.06) or (anyQuestOn and 0.25 or 1.8))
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
        elseif _G.AutoFightingStyleQuest and modeCanMove("fighting_style") then
            runFeature("Auto Võ V1 & V2", function()
                if RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.Step then
                    RuntimeEnv.HAOTOOL_FIGHTING_STYLES.Step()
                    if RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStatus then
                        lastFarmStatus = RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStatus()
                    end
                end
            end)
        elseif _G.AutoSwordQuest and modeCanMove("sword_quest") then
            runFeature("Auto Nhiệm Vụ Kiếm / Song Kiếm", function()
                if RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.Step then
                    RuntimeEnv.HAOTOOL_SWORD_QUESTS.Step()
                    if RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetStatus then
                        lastFarmStatus = RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetStatus()
                    end
                end
            end)
        elseif _G.AutoElectricV1Quest and modeCanMove("electric_v1") then
            runFeature("NV Electric V1", function()
                if RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.Step then
                    RuntimeEnv.HAOTOOL_ELECTRIC_V1.Step()
                end
            end)
        elseif secret3000Active and modeCanMove("secret3000") then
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
        task.wait(activeLevel and (_G.MultiAccMode and 0.09 or 0.05) or (_G.AutoFarmLevel and 0.6 or 1.8))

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
                        RuntimeEnv.HAOTOOL_FARM_STATUS = lastFarmStatus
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
                    if not hrpCheck then return end
                    if hrpCheck.Position.Y > -1000 then
                        lastFarmStatus = "Đang dùng tàu ngầm xuống Submerged Island..."
                        RuntimeEnv.HAOTOOL_FARM_STATUS = lastFarmStatus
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
                        RuntimeEnv.HAOTOOL_FARM_STATUS = lastFarmStatus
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
                                -- Chỉ đứng chờ tại chỗ nếu ĐÃ đứng sát tọa độ bãi quái (<= 85 studs của MobPosition) — TUYỆT ĐỐI không đứng chết tại NPC nhiệm vụ khi bãi quái cách 200-400 studs (như Grand Devotee trên Submerged Island)!
                                local alreadyAtMobCamp = (lastFarmSpotPos == nil or lastFarmSpotSig ~= currentSig)
                                    and not isLiveVerified
                                    and Vector3.new(rootPart.Position.X - quest.MobPosition.X, 0, rootPart.Position.Z - quest.MobPosition.Z).Magnitude <= 85
                                    and math.abs(rootPart.Position.Y - quest.MobPosition.Y) <= 80
                                    and (not (humanoid and humanoid:GetState() == Enum.HumanoidStateType.Swimming))
                                    and (isSubmerged or WorldResolver.HasSolidGroundBelow(rootPart.Position))

                                if alreadyAtMobCamp then
                                    if farmState ~= "waiting" then
                                        holdWaitHover(Vector3.new(rootPart.Position.X, rootPart.Position.Y, rootPart.Position.Z))
                                    end
                                    task.wait(0.15)
                                else
                                    -- Ưu tiên bãi quái thật đã từng đánh (lastFarmSpotPos); nếu chưa từng thấy quái thì bay thẳng tới liveMobPos / quest.MobPosition!
                                    local targetSpot = (lastFarmSpotPos and lastFarmSpotSig == currentSig) and lastFarmSpotPos or liveMobPos
                                    local safeWaitPos = WorldResolver.EnsureSafeAboveWater(targetSpot, isSubmerged, waitLift)
                                    local horizDist = Vector3.new(rootPart.Position.X - safeWaitPos.X, 0, rootPart.Position.Z - safeWaitPos.Z).Magnitude
                                    local vertDist = math.abs(rootPart.Position.Y - safeWaitPos.Y)
                                    if horizDist > 25 or vertDist > 30 then
                                        lastFarmStatus = "Đang bay tới bãi quái " .. tostring(quest.MobName) .. "..."
                                        RuntimeEnv.HAOTOOL_FARM_STATUS = lastFarmStatus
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
        task.wait(activeMastery and (_G.MultiAccMode and 0.09 or 0.05) or (_G.AutoFarmMastery and 0.7 or 2.0))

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

-- ====== LOOP 2B: Auto Farm Thông Thạo (Level) Trái Ác Quỷ (Đánh rút máu -> Chuyển Trái dùng chiêu kết liễu) ======
do
    local KEY_DEFS = {
        { Key = "Z", Code = Enum.KeyCode.Z, Flag = "FruitMasterySkillZ" },
        { Key = "X", Code = Enum.KeyCode.X, Flag = "FruitMasterySkillX" },
        { Key = "C", Code = Enum.KeyCode.C, Flag = "FruitMasterySkillC" },
        { Key = "V", Code = Enum.KeyCode.V, Flag = "FruitMasterySkillV" },
        { Key = "F", Code = Enum.KeyCode.F, Flag = "FruitMasterySkillF" },
    }

    local fruitStatusText = "Chờ bật Farm Thông Thạo Trái (Đánh rút máu -> Kết liễu bằng chiêu Trái)"
    RuntimeEnv.HAOTOOL_FRUIT_MASTERY_STATUS = fruitStatusText
    RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
    RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = false
    RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = false

    local fmCampIdx = 1
    local fmCampEmptySince = 0
    local fmLastCampSwitchAt = 0
    local lastNoFruitWarnAt = 0
    local lastSkillCastAt = 0
    local lastPrepStrikeAt = 0
    local skillNextReadyAt = {}
    local learnedSkillMinMas = {}
    local lockedFinishMobs = setmetatable({}, { __mode = "k" })
    local lastTrackedMob = nil
    local lastTrackedHp = 0
    local lastTrackedMaxHp = 0
    local lastTrackedAt = 0
    local estPrepHitDmg = 0
    local cachedFruitInvMas = {}
    local lastFruitInvMasAt = 0

    local PORTAL_MIN_MAS = { Z = 1, X = 50, F = 100, C = 200, V = 300 }
    local CLOSE_RANGE_FRUIT_KWS = {
        "portal", "cổng", "door", "dark", "bóng tối", "rubber", "cao su",
        "blade", "chop", "spin", "diamond", "buddha", "phật",
        "leopard", "báo", "yeti", "t-rex", "kitsune", "tiger",
    }

    local function isPortalFruitName(name)
        local low = string.lower(tostring(name or ""))
        return low:find("portal", 1, true) ~= nil
            or low:find("cổng", 1, true) ~= nil
            or low:find("door", 1, true) ~= nil
    end

    local function isCloseRangeFruitName(name)
        local low = string.lower(tostring(name or ""))
        for _, kw in ipairs(CLOSE_RANGE_FRUIT_KWS) do
            if low:find(kw, 1, true) then return true end
        end
        return false
    end

    local function setFruitMasteryStatus(msg)
        fruitStatusText = tostring(msg or "")
        RuntimeEnv.HAOTOOL_FRUIT_MASTERY_STATUS = fruitStatusText
        lastFarmStatus = fruitStatusText
    end

    local function findActiveSkillsContainer(fruitName)
        local pgui = Player:FindFirstChildOfClass("PlayerGui")
        local mainG = pgui and pgui:FindFirstChild("Main")
        local skillsG = mainG and mainG:FindFirstChild("Skills")
        if not skillsG then return nil, skillsG end

        -- 1. Ưu tiên bảng kỹ năng đang HIỂN THỊ (Visible) có nút [Z] (đúng cả tiếng Việt như "CỔNG KHÔNG GIAN" lẫn tiếng Anh "Portal-Portal")
        for _, ch in ipairs(skillsG:GetChildren()) do
            if ch:IsA("GuiObject") and ch.Visible and ch:FindFirstChild("Z") then
                return ch, skillsG
            end
        end
        -- 2. Fallback theo tên tool
        local exact = skillsG:FindFirstChild(fruitName)
        if exact then return exact, skillsG end
        local lowName = string.lower(tostring(fruitName or ""))
        for _, ch in ipairs(skillsG:GetChildren()) do
            if string.lower(ch.Name) == lowName then
                return ch, skillsG
            end
        end
        return nil, skillsG
    end

    local function readMasteryFromSkillsGui(skillsG)
        if not skillsG then return nil end
        for _, desc in ipairs(skillsG:GetDescendants()) do
            if desc:IsA("TextLabel") and desc.Visible then
                local txt = tostring(desc.Text or "")
                local low = string.lower(txt)
                if (low:find("thông thạo", 1, true) or low:find("mastery", 1, true))
                    and not low:find("thông thạo.", 1, true) and not low:find("mastery.", 1, true) then
                    local num = tonumber(txt:match("(%d+)"))
                    if num and num >= 1 then return num end
                end
            end
        end
        return nil
    end

    local function getFruitToolAndMastery()
        local finder = RuntimeEnv.HAOTOOL_FIND_FRUIT_TOOL
        local tool, equipped = nil, false
        if type(finder) == "function" then
            tool, equipped = finder()
        end
        if not tool then return nil, false, "Chưa ăn Trái", 0 end

        local fname = tostring(tool.Name or "Blox Fruit")
        local mas = 0
        local lvObj = tool:FindFirstChild("Level")
        if lvObj and tonumber(lvObj.Value) and tonumber(lvObj.Value) > 0 then
            mas = tonumber(lvObj.Value)
        end
        if mas <= 0 then
            local attrMas = tool:GetAttribute("Mastery") or tool:GetAttribute("Level")
            if tonumber(attrMas) and tonumber(attrMas) > 0 then
                mas = tonumber(attrMas)
            end
        end
        if mas <= 0 and equipped then
            local _, skillsG = findActiveSkillsContainer(fname)
            local guiMas = readMasteryFromSkillsGui(skillsG)
            if guiMas and guiMas > 0 then
                mas = guiMas
                cachedFruitInvMas[fname] = mas
            end
        end
        if mas <= 0 then
            local now = os.clock()
            if (cachedFruitInvMas[fname] or 0) <= 0 and (now - lastFruitInvMasAt) >= 8.0 then
                lastFruitInvMasAt = now
                local ok, inv = safeCommF("getInventory")
                if ok and type(inv) == "table" then
                    local lowF = string.lower(fname)
                    for _, it in ipairs(inv) do
                        if type(it) == "table" and it.Name then
                            local ln = string.lower(tostring(it.Name))
                            if ln == lowF or lowF:find(ln, 1, true) then
                                local m = tonumber(it.Mastery) or 0
                                if m > 0 then
                                    cachedFruitInvMas[fname] = m
                                    break
                                end
                            end
                        end
                    end
                end
            end
            mas = cachedFruitInvMas[fname] or 0
        end
        -- Mọi Trái Ác Quỷ đã ăn luôn có ít nhất Thông thạo 1 (tránh lỗi 0 < 1 khóa nhầm chiêu [Z]!)
        mas = math.max(1, math.floor(mas))
        return tool, equipped, fname, mas
    end

    local function extractRequiredMasteryFromSlot(slot)
        if not slot then return nil end
        for _, desc in ipairs(slot:GetDescendants()) do
            if desc:IsA("TextLabel") then
                local txt = tostring(desc.Text or "")
                local low = string.lower(txt)
                if low:find("mastery", 1, true) or low:find("thông thạo", 1, true) or low:find("mas", 1, true) then
                    local num = tonumber(txt:match("(%d+)"))
                    if num then return num end
                end
            end
        end
        return nil
    end

    local function scanNotificationForLockedMastery(fruitName, keyLetter)
        -- Chiêu [Z] luôn mở ở Thông thạo 1, tuyệt đối không khóa [Z]
        if keyLetter == "Z" then return end
        local pgui = Player:FindFirstChildOfClass("PlayerGui")
        if not pgui then return end
        local notifFolder = pgui:FindFirstChild("Notifications")
        if not notifFolder then return end
        for _, desc in ipairs(notifFolder:GetDescendants()) do
            if desc:IsA("TextLabel") and desc.Visible then
                local txt = tostring(desc.Text or "")
                local low = string.lower(txt)
                if low:find("chưa được mở khóa", 1, true)
                    or low:find("not unlocked", 1, true)
                    or low:find("yêu cầu điểm thông thạo", 1, true)
                    or low:find("requires mastery", 1, true) then
                    local req = tonumber(txt:match("(%d+)"))
                    if req and req > 1 then
                        learnedSkillMinMas[fruitName .. ":" .. keyLetter] = req
                        return
                    end
                end
            end
        end
    end

    local function findMobileUseButtonInSlot(slot)
        if not slot then return nil end
        local fallbackBtn = slot:IsA("GuiButton") and slot or nil
        for _, desc in ipairs(slot:GetDescendants()) do
            if desc:IsA("GuiButton") and desc.Visible then
                local ln = string.lower(desc.Name)
                local lt = desc:IsA("TextButton") and string.lower(tostring(desc.Text or "")) or ""
                if ln:find("use", 1, true) or ln:find("mobile", 1, true) or lt == "dùng" or lt == "use" then
                    return desc
                end
                if not fallbackBtn then fallbackBtn = desc end
            end
        end
        return fallbackBtn
    end

    local function inspectSkillSlotGui(fruitName, keyLetter, currentMastery)
        local mas = math.max(1, tonumber(currentMastery) or 1)

        -- Portal: CHỈ bỏ qua C (World Warp mở bảng dịch chuyển đảo); cho phép dùng đầy đủ Z (Mas 1), X (Mas 50), V (Mas 300) và F (nếu bật)!
        if isPortalFruitName(fruitName) then
            if keyLetter == "C" then
                return false, nil
            end
            local pReq = PORTAL_MIN_MAS[keyLetter]
            if pReq and mas < pReq then
                return false, nil
            end
        end

        if keyLetter ~= "Z" then
            local learnedReq = learnedSkillMinMas[fruitName .. ":" .. keyLetter]
            if learnedReq and mas < learnedReq then
                return false, nil
            end
        end

        local container = findActiveSkillsContainer(fruitName)
        if not container then return true, nil end

        local slot = container:FindFirstChild(keyLetter)
        if not slot then return (keyLetter == "Z"), nil end
        if slot:IsA("GuiObject") and not slot.Visible then return false, nil end

        local useBtn = findMobileUseButtonInSlot(slot)

        -- Kiểm tra mốc Thông thạo (chỉ áp dụng cho X/C/V/F; Z luôn mở ở Mas 1)
        if keyLetter ~= "Z" then
            local slotReqMas = extractRequiredMasteryFromSlot(slot)
            if slotReqMas and mas < slotReqMas then
                learnedSkillMinMas[fruitName .. ":" .. keyLetter] = slotReqMas
                return false, nil
            end
            local titleObj = slot:FindFirstChild("Title")
            if titleObj and titleObj:IsA("TextLabel") and titleObj.TextTransparency and titleObj.TextTransparency > 0.45 then
                return false, nil
            end
            local lockImg = slot:FindFirstChild("Locked") or slot:FindFirstChild("Lock")
            if lockImg and lockImg:IsA("GuiObject") and lockImg.Visible then
                return false, nil
            end
        end

        -- Kiểm tra Cooldown chuẩn 2 chiều (chỉ coi là đang hồi khi CẢ chiều rộng lẫn chiều cao > 4px, tránh lỗi thanh hồi dọc có X.Scale = 1 lúc đã sẵn sàng!)
        local cdBar = slot:FindFirstChild("Cooldown")
        if cdBar and cdBar:IsA("GuiObject") and cdBar.Visible and (cdBar.BackgroundTransparency or 0) < 0.95 then
            if cdBar.AbsoluteSize.X > 4 and cdBar.AbsoluteSize.Y > 4 then
                return false, useBtn
            end
        end

        return true, useBtn
    end

    local function aimAndCastFruitSkill(keyDef, fruitName, fruitMas, aimPos)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end

        local ready, guiBtn = inspectSkillSlotGui(fruitName, keyDef.Key, fruitMas)
        if not ready then return false end

        local isCloseFruit = isCloseRangeFruitName(fruitName)
        local castPos = isCloseFruit
            and (aimPos + Vector3.new(0, 2.5, 5.5))
            or (aimPos + Vector3.new(0, 12, 7.5))

        RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = isCloseFruit

        local castOk = pcall(function()
            hrp.CFrame = CFrame.lookAt(castPos, aimPos)
            hrp.AssemblyLinearVelocity = Vector3.zero
            local cam = Workspace.CurrentCamera
            if cam then
                cam.CFrame = CFrame.lookAt(castPos + Vector3.new(0, 2.5, 5.5), aimPos)
            end
            task.wait(0.05)

            if isCloseFruit then
                RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = true
            end

            -- Đường 1: Bấm phím bàn phím (PC & Executor hỗ trợ SendKeyEvent)
            VirtualInputManager:SendKeyEvent(true, keyDef.Code, false, game)

            -- Đường 2: Kích hoạt trực tiếp nút "Dùng" / "Use" trên Mobile (Delta X Android)
            local tappedTouchPos = nil
            if guiBtn and guiBtn.Parent then
                local gc = getconnections or (getgenv and getgenv().getconnections)
                local fireSig = getgenv and getgenv().firesignal
                if type(gc) == "function" then
                    for _, sigName in ipairs({ "MouseButton1Down", "Activated", "MouseButton1Click", "TouchTap" }) do
                        local sig = guiBtn[sigName]
                        if sig then
                            for _, cn in ipairs(gc(sig)) do
                                if cn and type(cn.Fire) == "function" then pcall(function() cn:Fire() end) end
                            end
                        end
                    end
                elseif type(fireSig) == "function" then
                    pcall(fireSig, guiBtn.MouseButton1Down)
                    pcall(fireSig, guiBtn.Activated)
                end

                -- Đường 3: Chạm trực tiếp vào tọa độ tâm nút "Dùng" khi Menu đang thu gọn (bảo đảm 100% ăn nút trên Delta X Mobile!)
                if UserInputService.TouchEnabled and RuntimeEnv.HAOTOOL_MENU_VISIBLE ~= true
                    and os.clock() >= (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0)
                    and os.clock() >= (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0)
                    and guiBtn.Visible and guiBtn.AbsoluteSize.X > 6 and guiBtn.AbsoluteSize.Y > 6 then
                    local insetY = 36
                    pcall(function()
                        local gs = game:GetService("GuiService")
                        local tl = gs and gs:GetGuiInset()
                        if tl then insetY = tl.Y end
                    end)
                    local cx = math.floor(guiBtn.AbsolutePosition.X + guiBtn.AbsoluteSize.X * 0.5)
                    local cy = math.floor(guiBtn.AbsolutePosition.Y + guiBtn.AbsoluteSize.Y * 0.5 + insetY)
                    tappedTouchPos = { cx, cy }
                    RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
                    pcall(function()
                        VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                    end)
                    RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
                end
            end

            task.wait(0.18)
            VirtualInputManager:SendKeyEvent(false, keyDef.Code, false, game)
            if tappedTouchPos then
                RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
                pcall(function()
                    VirtualInputManager:SendMouseButtonEvent(tappedTouchPos[1], tappedTouchPos[2], 0, false, game, 1)
                end)
                RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
            end
            if guiBtn and guiBtn.Parent then
                local gc = getconnections or (getgenv and getgenv().getconnections)
                local fireSig = getgenv and getgenv().firesignal
                if type(gc) == "function" and guiBtn.MouseButton1Up then
                    for _, cn in ipairs(gc(guiBtn.MouseButton1Up)) do
                        if cn and type(cn.Fire) == "function" then pcall(function() cn:Fire() end) end
                    end
                elseif type(fireSig) == "function" and guiBtn.MouseButton1Up then
                    pcall(fireSig, guiBtn.MouseButton1Up)
                end
            end

            if isCloseFruit then
                task.wait(0.22)
            end

            -- Riêng Portal [X] (Thế Giới Song Song): bấm nhịp 2 để thoát chiều không gian ngay trên cụm quái & gây sát thương nổ AoE!
            if isPortalFruitName(fruitName) and keyDef.Key == "X" then
                task.wait(0.18)
                VirtualInputManager:SendKeyEvent(true, keyDef.Code, false, game)
                if tappedTouchPos and os.clock() >= (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0) then
                    RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
                    pcall(function() VirtualInputManager:SendMouseButtonEvent(tappedTouchPos[1], tappedTouchPos[2], 0, true, game, 1) end)
                    RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
                end
                task.wait(0.10)
                VirtualInputManager:SendKeyEvent(false, keyDef.Code, false, game)
                if tappedTouchPos then
                    RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
                    pcall(function() VirtualInputManager:SendMouseButtonEvent(tappedTouchPos[1], tappedTouchPos[2], 0, false, game, 1) end)
                    RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
                end
            end
        end)

        RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = false
        RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = false

        scanNotificationForLockedMastery(fruitName, keyDef.Key)
        skillNextReadyAt[keyDef.Key] = os.clock() + 0.85
        lastSkillCastAt = os.clock()
        return castOk
    end

    local function findPriorityFinishingMob(filterFn)
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return nil end
        local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local thresholdPct = math.clamp(tonumber(_G.FruitMasteryHpPct) or 25, 10, 100)
        local bestMob = nil
        local bestScore = math.huge
        for _, mob in ipairs(enemies:GetChildren()) do
            if mob:IsA("Model") and mob.Parent and (not filterFn or filterFn(mob)) then
                local h = mob:FindFirstChildOfClass("Humanoid")
                local r = mob:FindFirstChild("HumanoidRootPart")
                if h and h.Health > 0 and h:GetState() ~= Enum.HumanoidStateType.Dead and r and r.Transparency < 1 then
                    local dist = rootPart and (r.Position - rootPart.Position).Magnitude or 0
                    if dist <= 220 then
                        local pct = (h.Health / math.max(1, h.MaxHealth)) * 100
                        local isLocked = (lockedFinishMobs[mob] == true)
                            or (pct <= thresholdPct)
                            or (estPrepHitDmg > 0 and h.Health <= (estPrepHitDmg * 1.15))
                        if isLocked then
                            lockedFinishMobs[mob] = true
                            local score = pct + (dist * 0.05)
                            if score < bestScore then
                                bestScore = score
                                bestMob = mob
                            end
                        end
                    end
                end
            end
        end
        return bestMob
    end
    RuntimeEnv.HAOTOOL_FIND_FINISHING_MOB = findPriorityFinishingMob

    local function analyzeMobCluster(primaryMob)
        local pHum = primaryMob:FindFirstChildOfClass("Humanoid")
        local pRoot = primaryMob:FindFirstChild("HumanoidRootPart")
        if not pHum or not pRoot or pHum.Health <= 0 then
            return 100, math.huge, 1, Vector3.zero, 0, false
        end
        local minHp = pHum.Health
        local maxHpRef = math.max(1, pHum.MaxHealth)
        local minPct = (minHp / maxHpRef) * 100
        local sumPos = pRoot.Position
        local count = 1
        local hasLocked = (lockedFinishMobs[primaryMob] == true)
        local pNorm = normalizeMobName(primaryMob.Name)
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if mob ~= primaryMob and mob:IsA("Model") and mob.Parent then
                    local h = mob:FindFirstChildOfClass("Humanoid")
                    local r = mob:FindFirstChild("HumanoidRootPart")
                    -- Quét rộng 140 studs (khớp vùng kéo BringMob) để KHÔNG BAO GIỜ chuyển về Melee khi còn quái yếu/đã chốt kết liễu quanh bãi!
                    if h and h.Health > 0 and h:GetState() ~= Enum.HumanoidStateType.Dead and r and r.Transparency < 1 and (r.Position - pRoot.Position).Magnitude <= 140 then
                        if normalizeMobName(mob.Name) == pNorm then
                            local pct = (h.Health / math.max(1, h.MaxHealth)) * 100
                            if pct < minPct then minPct = pct end
                            if h.Health < minHp then minHp = h.Health end
                            if lockedFinishMobs[mob] == true then hasLocked = true end
                            if (r.Position - pRoot.Position).Magnitude <= 45 then
                                sumPos = sumPos + r.Position
                                count = count + 1
                            end
                        end
                    end
                end
            end
        end
        return minPct, minHp, maxHpRef, (sumPos / count), count, hasLocked
    end

    local BONE_MOB_SET = {
        ["reborn skeleton"] = true,
        ["living zombie"] = true,
        ["demonic soul"] = true,
        ["posessed mummy"] = true,
        ["evil wraith"] = true,
    }
    local lastBoneComboWarnAt = 0

    local function pickBoneMobForCombo()
        if WorldSea ~= 3 then
            if os.clock() - lastBoneComboWarnAt >= 12 then
                lastBoneComboWarnAt = os.clock()
                notify("🦴🍎 Farm Xương + Trái", "Bãi Xương Lâu đài ma (Haunted Castle) chỉ có tại Biển 3.", 5)
            end
            setFruitMasteryStatus("🦴🍎 Cần ở Biển 3 (Lâu đài ma) để vừa Farm Xương vừa Farm Level Trái.")
            return nil
        end
        -- ƯU TIÊN TUYỆT ĐỐI: bám chặt con quái đã tụt máu tử / đang chờ kết liễu cho tới khi CHẾT HẲN mới chuyển con mới!
        local lockedMob = findPriorityFinishingMob(function(m)
            return BONE_MOB_SET[normalizeMobName(m.Name)] == true
        end)
        if lockedMob then return lockedMob end

        local target = nil
        local nearest = math.huge
        local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                local h = mob:FindFirstChildOfClass("Humanoid")
                local r = mob:FindFirstChild("HumanoidRootPart")
                if BONE_MOB_SET[normalizeMobName(mob.Name)] and h and h.Health > 0 and r then
                    local dist = rootPart and (r.Position - rootPart.Position).Magnitude or 0
                    if dist < nearest then
                        nearest = dist
                        target = mob
                    end
                end
            end
        end
        if target then return target end
        clearFarmTarget()
        setFruitMasteryStatus("🦴🍎 Đang bay tới Lâu đài ma (Haunted Castle) tìm quái Xương...")
        toTarget(CFrame.new(IslandsSea3["Haunted Castle"]))
        return nil
    end

    local function pickFruitMasteryTarget()
        local mode = _G.FruitMasteryMode or "Quest"
        -- Nếu người dùng bật đồng thời AutoFarmBone + AutoFarmFruitMastery -> tự động ưu tiên bãi Xương Lâu đài ma!
        if mode == "Bone" or _G.AutoFarmBone == true then
            return pickBoneMobForCombo(), "🦴[Xương+Trái] "
        end
        if mode == "Nearest" then
            local lockedNear = findPriorityFinishingMob(nil)
            if lockedNear then return lockedNear, "" end
            local near = findMob("", true)
            if not near then
                setFruitMasteryStatus("🍎 Chưa thấy quái quanh vị trí hiện tại — đang chờ quái hồi sinh...")
            end
            return near, ""
        end

        local lv = getPlayerLevel()
        local quest = getQuestData(lv)
        if not quest then
            return findMob("", true)
        end

        QuestTracker.TrackCombatProgress(quest)
        local expectedSig = questSignature(quest)
        if hasActiveQuest() and acceptedQuestSignature ~= nil and acceptedQuestSignature ~= expectedSig then
            clearFarmTarget()
            abandonQuest()
            acceptedQuestSignature = nil
            task.wait(0.25)
            return nil
        end
        if not hasActiveQuest() then
            setFruitMasteryStatus("🍎 Đang nhận nhiệm vụ " .. tostring(quest.MobName) .. " để cày Thông thạo Trái...")
            if not startQuest(quest) then return nil end
        end

        local isSub = (quest.Travel == "Submerged")
        if isSub then
            local ch = Player.Character
            local rp = ch and ch:FindFirstChild("HumanoidRootPart")
            if rp and rp.Position.Y > -1000 then
                ensureQuestArea(quest)
                return nil
            end
        end

        local liveNpcAnchor = WorldResolver.LastQuestNpcPos or quest.QuestNpc
        local liveMobPos = WorldResolver.GetLiveMobAnchor(quest.MobName, quest.MobPosition, isSub, quest.Island, liveNpcAnchor) or quest.MobPosition
        local lockedQuestMob = findPriorityFinishingMob(function(m)
            return mobNameMatches(m.Name, quest.MobName)
        end)
        local targetMob = lockedQuestMob or findMob(quest.MobName, false, liveMobPos) or findMob(quest.MobName, false)
        if targetMob then
            fmCampEmptySince = 0
            return targetMob
        end

        clearFarmTarget()
        if not ensureQuestArea(quest) then return nil end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end

        local waitLift = math.max(10, tonumber(_G.FarmHeight) or 16)
        local clusters = WorldResolver.GetMobSpawnClusters(quest.MobName, isSub, liveNpcAnchor)
        if #clusters >= 2 then
            local now = os.clock()
            if fmCampEmptySince == 0 then fmCampEmptySince = now end
            if (now - fmCampEmptySince) >= 0.45 and (now - fmLastCampSwitchAt) >= 1.5 then
                for step = 1, #clusters do
                    local idx = ((fmCampIdx + step - 1) % #clusters) + 1
                    local cand = clusters[idx]
                    if Vector3.new(hrp.Position.X - cand.X, 0, hrp.Position.Z - cand.Z).Magnitude >= 95 then
                        fmCampIdx = idx
                        fmLastCampSwitchAt = now
                        fmCampEmptySince = 0
                        local safeCamp = WorldResolver.EnsureSafeAboveWater(cand, isSub, waitLift)
                        toTarget(CFrame.new(safeCamp), function()
                            return (not _G.AutoFarmFruitMastery) or (findMob(quest.MobName, false) ~= nil)
                        end)
                        return nil
                    end
                end
            end
        end

        local safeWait = WorldResolver.EnsureSafeAboveWater(liveMobPos, isSub, waitLift)
        if (hrp.Position - safeWait).Magnitude > 30 then
            toTarget(CFrame.new(safeWait), function()
                return (not _G.AutoFarmFruitMastery) or (findMob(quest.MobName, false, liveMobPos) ~= nil)
            end)
        else
            holdWaitHover(safeWait)
        end
        return nil
    end

    -- Hàm kết liễu dùng chung cho CẢ AutoFarmFruitMastery lẫn chế độ Kết liễu Trái Toàn Cục (Bone / Level / Boss / Cake Prince...)
    local function tryExecuteFruitFinish(targetMob, prepWeapon, tagPrefix)
        local fruitTool, _, fruitName, fruitMas = getFruitToolAndMastery()
        if not fruitTool then
            RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
            return false
        end

        local thresholdPct = math.clamp(tonumber(_G.FruitMasteryHpPct) or 25, 10, 100)
        local minHpPct, minHp, maxHpRef, stackCenter, stackCount, hasLockedMob = analyzeMobCluster(targetMob)
        local tag = tagPrefix or ""

        -- Tự động đo sát thương thực tế của 1 đòn Melee/Kiếm (kể cả khi 1 đòn đánh chết luôn quái trước!) để KHÔNG BAO GIỜ cướp mạng kết liễu!
        local nowTrack = os.clock()
        if lastTrackedMob and lastTrackedMob ~= targetMob and (not RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING) and (nowTrack - lastTrackedAt) <= 1.5 then
            local prevHum = lastTrackedMob.Parent and lastTrackedMob:FindFirstChildOfClass("Humanoid") or nil
            if (not prevHum or prevHum.Health <= 0) and lastTrackedHp >= (lastTrackedMaxHp * 0.65) and lastTrackedHp > 100 then
                estPrepHitDmg = math.max(estPrepHitDmg, lastTrackedHp)
            end
        end
        local pHum = targetMob:FindFirstChildOfClass("Humanoid")
        if pHum and pHum.Health > 0 then
            if lastTrackedMob == targetMob and (not RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING) and pHum.Health < lastTrackedHp then
                local dmg = lastTrackedHp - pHum.Health
                if dmg > 100 and dmg < maxHpRef then
                    estPrepHitDmg = estPrepHitDmg > 0 and math.max(estPrepHitDmg * 0.6 + dmg * 0.4, dmg) or dmg
                end
            end
            lastTrackedMob = targetMob
            lastTrackedHp = pHum.Health
            lastTrackedMaxHp = maxHpRef
            lastTrackedAt = nowTrack
        end

        local lethalNextHit = (estPrepHitDmg > 0 and minHp <= (estPrepHitDmg * 1.15))
        local oneShotTooStrong = (estPrepHitDmg > 0 and estPrepHitDmg >= (maxHpRef * 0.88))
        local shouldFinishNow = hasLockedMob or (thresholdPct >= 95) or (minHpPct <= thresholdPct) or lethalNextHit or oneShotTooStrong

        if not shouldFinishNow then
            RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
            RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = false
            RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = false
            setFruitMasteryStatus(string.format(
                "🍎 %s (Mas %d) • %s⚔️ Rút máu %d quái (%d%% > %d%%) bằng %s",
                fruitName, fruitMas, tag, stackCount, math.ceil(minHpPct), thresholdPct, tostring(prepWeapon or "Melee")
            ))
            return false
        end

        -- CHỐT KHÓA KẾT LIỄU: một khi đã vào pha kết liễu, KHÔNG BAO GIỜ chuyển về Melee cho tới khi quái chết hẳn!
        lockedFinishMobs[targetMob] = true
        RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = true
        checkHaki()
        holdFarmTarget(targetMob)
        equipWeapon("Blox Fruit")

        local char = Player.Character
        local eqTool = char and char:FindFirstChildOfClass("Tool")
        if not eqTool or eqTool ~= fruitTool then
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and fruitTool.Parent then
                pcall(function() hum:EquipTool(fruitTool) end)
            end
            task.wait(0.06)
        end

        local now = os.clock()
        local castKey = nil
        if (now - lastSkillCastAt) >= 0.22 then
            for _, kDef in ipairs(KEY_DEFS) do
                if _G[kDef.Flag] == true and now >= (skillNextReadyAt[kDef.Key] or 0) then
                    if aimAndCastFruitSkill(kDef, fruitName, fruitMas, stackCenter) then
                        castKey = kDef.Key
                        break
                    end
                end
            end
        end

        local reasonNote = oneShotTooStrong and " [Melee 1-hit → dùng thẳng Trái]"
            or (lethalNextHit and minHpPct > thresholdPct and " [Chặn lố đòn Melee]" or "")

        setFruitMasteryStatus(string.format(
            "🍎 %s (Mas %d) • %s✨ Kết liễu %d quái (%d%%)%s%s",
            fruitName,
            fruitMas,
            tag,
            stackCount,
            math.ceil(minHpPct),
            reasonNote,
            castKey and (" [Chiêu " .. castKey .. "]") or " [Đang hồi chiêu]"
        ))
        return true
    end
    RuntimeEnv.HAOTOOL_FRUIT_FINISH_STEP = tryExecuteFruitFinish

    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local activeFM = _G.AutoFarmFruitMastery and modeCanMove("fruit_mastery")
            task.wait(activeFM and (_G.MultiAccMode and 0.09 or 0.05) or (_G.AutoFarmFruitMastery and 0.6 or 2.0))

            if not activeFM then
                if (not _G.FruitFinisherUniversal) and RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING then
                    RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
                    RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = false
                    RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = false
                end
            else
                runFeature("Auto Farm Fruit Mastery", function()
                    local fruitTool = getFruitToolAndMastery()
                    if not fruitTool then
                        RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
                        setFruitMasteryStatus("⚠️ Không tìm thấy Trái Ác Quỷ đã ăn trong túi (Backpack)!")
                        if os.clock() - lastNoFruitWarnAt >= 15 then
                            lastNoFruitWarnAt = os.clock()
                            notify("🍎 Farm Thông Thạo Trái", "Chưa tìm thấy Trái Ác Quỷ đã ăn để dùng chiêu kết liễu!", 6)
                        end
                        return
                    end

                    local targetMob, tagPrefix = pickFruitMasteryTarget()
                    if not targetMob then
                        RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
                        return
                    end

                    local prepWeapon = _G.FruitMasteryPrepWeapon or "Melee"
                    local finishedHandled = tryExecuteFruitFinish(targetMob, prepWeapon, tagPrefix)
                    if not finishedHandled then
                        -- Pha 1 rút máu có kiểm soát: mỗi 0.24s đánh đúng 1 đòn Melee/Kiếm để tự đo sát thương & không bao giờ đánh lố giết chết quái!
                        holdFarmTarget(targetMob)
                        local now = os.clock()
                        if (now - lastPrepStrikeAt) >= 0.24 then
                            lastPrepStrikeAt = now
                            engageTarget(targetMob, targetMob.Name, prepWeapon, false, true)
                        end
                    end
                end)
            end
        end
    end)
end
-- ====== LOOP 3: Auto Farm Boss ======
task.spawn(function()
    local trackedManualBoss = nil
    local manualBossBaseHp = nil
    local manualBossCloseSince = 0
    local manualBossDamaged = false
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeBoss = _G.AutoFarmBoss and modeCanMove("boss")
        task.wait(activeBoss and (_G.MultiAccMode and 0.10 or 0.06) or (_G.AutoFarmBoss and 0.7 or 2.0))

        if not activeBoss then
            trackedManualBoss = nil
            manualBossBaseHp = nil
            manualBossCloseSince = 0
            manualBossDamaged = false
        else
            runFeature("Auto Farm Boss", function()
                local selBoss = tostring(_G.SelectedBoss or "")
                if selBoss ~= "" and type(RuntimeEnv.HAOTOOL_IS_BOSS_UNLOCKED_FN) == "function" then
                    local okOpen, lockReason = RuntimeEnv.HAOTOOL_IS_BOSS_UNLOCKED_FN(selBoss, false)
                    if not okOpen then
                        _G.AutoFarmBoss = false
                        if Fluent and Fluent.Options and Fluent.Options.AutoFarmBoss and Fluent.Options.AutoFarmBoss.SetValue then
                            pcall(function() Fluent.Options.AutoFarmBoss:SetValue(false) end)
                        end
                        stopFarmMovement()
                        notify("🔒 Phòng Boss chưa mở khóa", tostring(lockReason or ("Bạn chưa mở khóa phòng Boss " .. selBoss .. ".")), 8)
                        return
                    end
                end

                local boss = findBoss(_G.SelectedBoss)
                if boss then
                    if WorldSea == 3 and (mobNameMatches(boss.Name, "Dough King") or mobNameMatches(boss.Name, "Cake Prince"))
                        and type(RuntimeEnv.HAOTOOL_ENGAGE_DIMENSIONAL_BOSS_FN) == "function" then
                        RuntimeEnv.HAOTOOL_ENGAGE_DIMENSIONAL_BOSS_FN(boss, function() return not _G.AutoFarmBoss end)
                        return
                    end
                    if boss ~= trackedManualBoss then
                        trackedManualBoss = boss
                        manualBossBaseHp = nil
                        manualBossCloseSince = 0
                        manualBossDamaged = false
                    end
                    local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    local bRoot = boss:FindFirstChild("HumanoidRootPart")
                    local needTransit = myRoot and bRoot and (
                        (WorldSea == 2 and (myRoot.Position.Z > 25000) ~= (bRoot.Position.Z > 25000))
                        or (myRoot.Position - bRoot.Position).Magnitude > 350
                    )
                    if needTransit then
                        clearFarmTarget()
                        manualBossCloseSince = 0
                        local hoverY = (WorldSea == 2 and bRoot.Position.Z > 25000) and 11 or 18
                        toTarget(CFrame.new(bRoot.Position + Vector3.new(0, hoverY, 0)), function()
                            if not _G.AutoFarmBoss then return true end
                            local rNow = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                            local sameSide = (WorldSea ~= 2) or (rNow ~= nil and (rNow.Position.Z > 25000) == (bRoot.Position.Z > 25000))
                            return rNow ~= nil and sameSide and (rNow.Position - bRoot.Position).Magnitude <= 140
                        end)
                        return
                    end
                    local bHum = boss:FindFirstChildOfClass("Humanoid")
                    if myRoot and bRoot and bHum and bHum.Health > 0 and (myRoot.Position - bRoot.Position).Magnitude <= 42 then
                        local now = os.clock()
                        if manualBossBaseHp == nil then
                            manualBossBaseHp = bHum.Health
                            manualBossCloseSince = now
                        elseif bHum.Health < manualBossBaseHp - 1 then
                            manualBossDamaged = true
                            manualBossBaseHp = bHum.Health
                            if type(RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE) == "function" then
                                RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE(selBoss ~= "" and selBoss or boss.Name, true)
                            end
                        elseif not manualBossDamaged then
                            local lowB = string.lower(selBoss ~= "" and selBoss or boss.Name)
                            local isGatedBoss = lowB:find("longma", 1, true) or lowB:find("don swan", 1, true)
                                or lowB:find("saber expert", 1, true) or (WorldSea == 1 and lowB:find("ice admiral", 1, true))
                            local lockNotif = type(RuntimeEnv.HAOTOOL_HAS_BOSS_LOCK_NOTIF_FN) == "function" and RuntimeEnv.HAOTOOL_HAS_BOSS_LOCK_NOTIF_FN()
                            local zeroElapsed = now - manualBossCloseSince
                            if (lockNotif and zeroElapsed >= 1.5) or (isGatedBoss and zeroElapsed >= 6.0) then
                                if type(RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE) == "function" then
                                    RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE(selBoss ~= "" and selBoss or boss.Name, false)
                                end
                                _G.AutoFarmBoss = false
                                if Fluent and Fluent.Options and Fluent.Options.AutoFarmBoss and Fluent.Options.AutoFarmBoss.SetValue then
                                    pcall(function() Fluent.Options.AutoFarmBoss:SetValue(false) end)
                                end
                                stopFarmMovement()
                                notify("🔒 Boss chưa mở khóa / miễn nhiễm!", "Đã đánh 6s nhưng " .. tostring(boss.Name) .. " không nhận sát thương (cửa Boss chưa mở khóa) — đã tự dừng Auto Boss!", 8)
                                return
                            end
                        end
                    end
                    engageTarget(boss, boss.Name, _G.SelectWeapon)
                    return
                end

                trackedManualBoss = nil
                manualBossBaseHp = nil
                manualBossCloseSince = 0
                manualBossDamaged = false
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
task.spawn(function()
    local SEA_MOB_KEYWORDS = {
        "terrorshark", "terror shark", "piranha", "shark", "fish crew", "haunted crew", "frozen watcher", "sea soldier",
    }
    local SEA_SHIP_KEYWORDS = {
        "piratebrigade", "pirate brigade", "pirategrandbrigade", "ghost ship", "ghostship", "haunted ship", "fishboat",
    }

    local function isAliveSeaTargetObj(obj)
        if type(RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE) == "function" then
            return RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE(obj)
        end
        local hum = obj and obj:FindFirstChildOfClass("Humanoid")
        local healthVal = obj and obj:FindFirstChild("Health")
        if healthVal and (healthVal:IsA("NumberValue") or healthVal:IsA("IntValue")) then
            return (tonumber(healthVal.Value) or 0) > 0
        end
        return (hum and hum.Health > 0) == true
    end

    local function findSeaEventTarget()
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local myPos = myRoot and myRoot.Position or nil

        -- 1. Quét Sea Beast / Leviathan trong workspace.SeaBeasts, workspace.Enemies & workspace
        local sbFolder = workspace:FindFirstChild("SeaBeasts")
        local enemiesF = workspace:FindFirstChild("Enemies")
        local sbSources = {}
        if sbFolder then table.insert(sbSources, sbFolder) end
        if enemiesF then table.insert(sbSources, enemiesF) end
        table.insert(sbSources, workspace)

        local bestSB, bestSBRoot, bestSBDist = nil, nil, math.huge
        for _, container in ipairs(sbSources) do
            for _, obj in ipairs(container:GetChildren()) do
                if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
                    local lowerName = string.lower(obj.Name)
                    if (lowerName:find("seabeast", 1, true) or lowerName:find("sea beast", 1, true) or lowerName:find("leviathan", 1, true))
                        and isAliveSeaTargetObj(obj) then
                        local rootPart = obj:FindFirstChild("HumanoidRootPart")
                            or obj:FindFirstChild("Hitbox")
                            or obj:FindFirstChild("RootPart")
                            or obj.PrimaryPart
                            or obj:FindFirstChildWhichIsA("BasePart")
                        if rootPart then
                            local d = myPos and (rootPart.Position - myPos).Magnitude or 0
                            if d < bestSBDist then
                                bestSBDist = d
                                bestSB = obj
                                bestSBRoot = rootPart
                            end
                        end
                    end
                end
            end
        end
        if bestSB and bestSBRoot then
            return bestSB, bestSBRoot, "seabeast"
        end

        -- 2. Quét Terrorshark / Shark / Piranha / Hải tặc tàu biển trong workspace.Enemies & workspace.Boats
        local bestMob, bestRoot, bestKind, bestDist = nil, nil, nil, math.huge
        local boatsF = workspace:FindFirstChild("Boats")
        for _, container in ipairs({enemiesF, boatsF}) do
            if container then
                for _, obj in ipairs(container:GetChildren()) do
                    local owner = obj:FindFirstChild("Owner")
                    local isPlayerOwned = owner and (
                        (owner:IsA("ObjectValue") and owner.Value ~= nil)
                        or (owner:IsA("StringValue") and owner.Value ~= "")
                    )
                    if obj:IsA("Model") and not isPlayerOwned then
                        local lowerName = string.lower(obj.Name)
                        local kind = nil
                        for _, kw in ipairs(SEA_SHIP_KEYWORDS) do
                            if lowerName:find(kw, 1, true) then
                                kind = "ship"
                                break
                            end
                        end
                        if not kind then
                            for _, kw in ipairs(SEA_MOB_KEYWORDS) do
                                if lowerName:find(kw, 1, true) then
                                    kind = "seamob"
                                    break
                                end
                            end
                        end
                        if kind and isAliveSeaTargetObj(obj) then
                            local rootPart = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Engine") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                            if rootPart then
                                local d = myPos and (rootPart.Position - myPos).Magnitude or 0
                                if d < bestDist then
                                    bestDist = d
                                    bestMob = obj
                                    bestRoot = rootPart
                                    bestKind = kind
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestMob, bestRoot, bestKind
    end

    local lastLiveSeaCheckAt = 0
    local cachedHasLiveSeaTarget = false
    RuntimeEnv.HAOTOOL_HAS_LIVE_SEA_TARGET = function()
        local now = os.clock()
        if (now - lastLiveSeaCheckAt) < 0.6 then
            return cachedHasLiveSeaTarget
        end
        lastLiveSeaCheckAt = now
        local t = findSeaEventTarget()
        cachedHasLiveSeaTarget = (t ~= nil)
        return cachedHasLiveSeaTarget
    end

    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local activeSB = _G.AutoFarmSeaBeast and modeCanMove("sea_beast")
        task.wait(activeSB and (_G.MultiAccMode and 0.11 or 0.08) or (_G.AutoFarmSeaBeast and 0.7 or 2.0))

        if activeSB then
            runFeature("Auto Sea Beast", function()
                if WorldSea == 1 then
                    if os.clock() - lastSeaBeastWarning >= 15 then
                        lastSeaBeastWarning = os.clock()
                        notify("Quái biển", "Quái biển & Hải tặc biển chỉ xuất hiện tại Biển 2 và Biển 3.", 5)
                    end
                    return
                end
                local target, targetRoot, targetKind = findSeaEventTarget()
                if target and targetRoot then
                    cachedHasLiveSeaTarget = true
                    lastLiveSeaCheckAt = os.clock()
                    if targetKind == "seabeast" and type(RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST) == "function" then
                        RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST(target, targetRoot)
                        return
                    elseif targetKind == "ship" and type(RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST) == "function" then
                        RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST(target, targetRoot, {
                            allowM1 = true,
                            hoverHeight = 20,
                            orbitRadius = 14,
                        })
                        return
                    end
                    engageTarget(target, target.Name, _G.SelectWeapon, false)
                    return
                end
                cachedHasLiveSeaTarget = false
                clearFarmTarget()
            end)
        end
    end
end)

-- ====== LOOP 6: Auto Farm Factory Sea 2 ======
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local factoryEnabled = _G.AutoFactory or (_G.ServerHopNoFruit and _G.FruitHopFactory)
        local activeFactory = factoryEnabled and modeCanMove("factory")
        task.wait(activeFactory and (_G.MultiAccMode and 0.11 or 0.08) or (factoryEnabled and 0.8 or 2.2))
        if activeFactory then
            runFeature("Auto Factory", function()
                if WorldSea ~= 2 then
                    if _G.AutoFactory then
                        notify("Auto Factory", "Chỉ hoạt động tại Biển 2 (Kingdom of Rose).", 4)
                        _G.AutoFactory = false
                        stopFarmMovement()
                    end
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
                    win:SetSubTitle("v" .. RequestedScriptVersion .. " · Biển " .. WorldSea)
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
            task.wait(activeObs and 0.15 or (_G.AutoFarmObs and 0.8 or 2.2))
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
        local activeBone = _G.AutoFarmBone and modeCanMove("bone") and (not RuntimeEnv.HAOTOOL_BONE_APPROACHING_NPC)
        task.wait(activeBone and (_G.MultiAccMode and 0.11 or 0.08) or (_G.AutoFarmBone and 0.7 or 2.0))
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
                if _G.FruitFinisherUniversal == true and type(RuntimeEnv.HAOTOOL_FIND_FINISHING_MOB) == "function" then
                    target = RuntimeEnv.HAOTOOL_FIND_FINISHING_MOB(function(m)
                        return BoneMobNames[normalizeMobName(m.Name)] == true
                    end)
                end
                local nearest = math.huge
                local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                local enemies = workspace:FindFirstChild("Enemies")
                if (not target) and enemies then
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

-- ====== LOOP 6B: Auto Random Bone (Death King — Haunted Castle Sea 3, 50 Xương/lượt, tối đa 10 lượt/2 giờ) ======
do
    local DEATH_KING_POS = Vector3.new(-9516, 172, 6078)
    local BONE_ROLL_COST = 50
    local isRollingBone = false
    local lastBonesCount = nil
    local lastRollsLeft = nil
    local lastMaxRolls = 10
    local lastCooldownStr = ""
    local lastRewardStr = "Chưa quay lượt nào"
    local sessionBoneRolls = 0
    local nextBoneRollAt = 0
    local lastCooldownNotifyAt = 0
    local lastSea3WarnAt = 0
    local lastBoneStatusText = (WorldSea == 3)
        and "Sẵn sàng Random Xương tại Death King (50 Xương/lượt — tối đa 10 lượt/2 giờ)"
        or "Chỉ hoạt động tại Biển 3 (Haunted Castle — Death King)"
    RuntimeEnv.HAOTOOL_BONE_STATUS = lastBoneStatusText
    RuntimeEnv.HAOTOOL_BONE_APPROACHING_NPC = false

    local function formatCommaInt(n)
        local num = math.floor(tonumber(n) or 0)
        local s = tostring(num)
        for _ = 1, 10 do
            local replaced, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
            s = replaced
            if k == 0 then break end
        end
        return s
    end

    local function getPlayerFragmentsSafe()
        local data = Player:FindFirstChild("Data")
        local frags = data and data:FindFirstChild("Fragments")
        return tonumber(frags and frags.Value) or 0
    end

    local function invokeBonesPack(...)
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commF = remotes and remotes:FindFirstChild("CommF_")
        if not commF or not commF:IsA("RemoteFunction") then
            return false, { n = 0 }
        end
        local args = { ... }
        local packed = nil
        local ok = pcall(function()
            packed = table.pack(commF:InvokeServer(table.unpack(args)))
        end)
        return ok, packed or { n = 0 }
    end

    local function getBonesFromInventory()
        local ok, inv = safeCommF("getInventory")
        if ok and type(inv) == "table" then
            for _, item in ipairs(inv) do
                if type(item) == "table" and item.Name then
                    local lname = string.lower(tostring(item.Name))
                    if lname == "bones" or lname == "bone" or lname == "xương"
                        or (tostring(item.Type or "") == "Material" and lname:find("bone", 1, true)) then
                        return math.floor(tonumber(item.Count) or 0)
                    end
                end
            end
        end
        return nil
    end

    local function snapshotOwnedTools()
        local counts = {}
        local function scanContainer(container)
            if not container then return end
            for _, child in ipairs(container:GetChildren()) do
                if child:IsA("Tool") then
                    counts[child.Name] = (counts[child.Name] or 0) + 1
                end
            end
        end
        scanContainer(Player:FindFirstChild("Backpack"))
        scanContainer(Player.Character)
        return counts
    end

    local function diffNewTools(beforeCounts)
        local afterCounts = snapshotOwnedTools()
        local gained = {}
        for name, cnt in pairs(afterCounts) do
            local prev = beforeCounts[name] or 0
            if cnt > prev then
                table.insert(gained, name)
            end
        end
        return gained
    end

    local function findLiveDeathKingNpc()
        local roots = { workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }
        for _, root in ipairs(roots) do
            if root then
                for _, npc in ipairs(root:GetChildren()) do
                    if string.lower(npc.Name):find("death king", 1, true) then
                        local part = npc:FindFirstChild("HumanoidRootPart")
                            or npc:FindFirstChild("Head")
                            or (npc:IsA("Model") and npc.PrimaryPart)
                            or npc:FindFirstChildWhichIsA("BasePart")
                        if part then
                            return npc, part
                        end
                    end
                end
            end
        end
        return nil, nil
    end

    local function triggerDeathKingDialogue(npc, part)
        if npc then
            pcall(function()
                for _, desc in ipairs(npc:GetDescendants()) do
                    if desc:IsA("ProximityPrompt") and fireproximityprompt then
                        fireproximityprompt(desc)
                    elseif desc:IsA("ClickDetector") and fireclickdetector then
                        fireclickdetector(desc)
                    end
                end
            end)
        elseif part then
            pcall(function()
                local pp = part:FindFirstChildOfClass("ProximityPrompt")
                if pp and fireproximityprompt then fireproximityprompt(pp) end
                local cd = part:FindFirstChildOfClass("ClickDetector")
                if cd and fireclickdetector then fireclickdetector(cd) end
            end)
        end
        task.wait(0.25)
        local fireSig = getgenv and getgenv().firesignal
        local pgui = Player:FindFirstChild("PlayerGui")
        local mainGui = pgui and pgui:FindFirstChild("Main")
        local dialogue = mainGui and mainGui:FindFirstChild("Dialogue")
        if dialogue and dialogue.Visible and fireSig then
            local keywords = { "random", "surprise", "buy", "yes", "ngẫu nhiên", "bất ngờ", "mua", "có", "ok" }
            for _ = 1, 3 do
                if not dialogue.Visible then break end
                local clicked = false
                for _, desc in ipairs(dialogue:GetDescendants()) do
                    if (desc:IsA("TextButton") or desc:IsA("ImageButton")) and desc.Visible then
                        local txt = string.lower(tostring(desc.Text or desc.Name or ""))
                        for _, kw in ipairs(keywords) do
                            if txt:find(kw, 1, true) then
                                pcall(fireSig, desc.MouseButton1Click)
                                pcall(fireSig, desc.Activated)
                                clicked = true
                                break
                            end
                        end
                        if clicked then break end
                    end
                end
                if not clicked then break end
                task.wait(0.25)
            end
        end
    end

    local function formatBoneStatusText()
        if WorldSea ~= 3 then
            return "Chỉ hoạt động tại Biển 3 (Haunted Castle — Death King)"
        end
        local boneStr = lastBonesCount ~= nil and tostring(lastBonesCount) or "?"
        local rollStr = lastRollsLeft ~= nil
            and string.format("%d/%d", lastRollsLeft, lastMaxRolls)
            or "?/10"
        local cdPart = ""
        if lastRollsLeft == 0 then
            cdPart = (lastCooldownStr ~= "")
                and (" • Hồi: " .. lastCooldownStr)
                or " • Đang hồi lượt 2h"
        elseif nextBoneRollAt > os.clock() + 10 then
            cdPart = string.format(" • Chờ: %ds", math.ceil(nextBoneRollAt - os.clock()))
        end
        return string.format(
            "Xương: %s • Lượt còn: %s%s\nGần nhất: %s (Phiên này: %d lượt)",
            boneStr,
            rollStr,
            cdPart,
            lastRewardStr,
            sessionBoneRolls
        )
    end

    local function updateBoneStatus(customText)
        lastBoneStatusText = customText or formatBoneStatusText()
        RuntimeEnv.HAOTOOL_BONE_STATUS = lastBoneStatusText
    end

    local function extractRemoteReplyString(packed)
        if type(packed) ~= "table" then return "" end
        local parts = {}
        for i = 1, (packed.n or #packed) do
            local v = packed[i]
            if type(v) == "string" and v ~= "" then
                table.insert(parts, v)
            elseif type(v) == "table" then
                for _, tv in pairs(v) do
                    if type(tv) == "string" and tv ~= "" then
                        table.insert(parts, tv)
                        break
                    end
                end
            end
        end
        return table.concat(parts, " | ")
    end

    local function isCooldownMessage(text)
        if type(text) ~= "string" or text == "" then return false end
        local low = string.lower(text)
        return low:find("wait", 1, true) ~= nil
            or low:find("come back", 1, true) ~= nil
            or low:find("limit", 1, true) ~= nil
            or low:find("cooldown", 1, true) ~= nil
            or low:find("hour", 1, true) ~= nil
            or low:find("minute", 1, true) ~= nil
            or low:find("max", 1, true) ~= nil
            or low:find("quay lại", 1, true) ~= nil
            or low:find("hồi", 1, true) ~= nil
    end

    local BoneRandomizer = {}

    BoneRandomizer.CheckStatus = function(showNotify)
        if WorldSea ~= 3 then
            updateBoneStatus("Chỉ hoạt động tại Biển 3 (Haunted Castle — Death King)")
            if showNotify then
                notify("🦴 Kiểm tra Xương", "Random Xương (Death King) chỉ hoạt động tại Biển 3 (Haunted Castle).", 5)
            end
            return { ok = false, sea3 = false, bones = 0, rollsLeft = 0, maxRolls = 10, cooldown = "" }
        end

        local ok, pack = invokeBonesPack("Bones", "Check")
        local bones = nil
        local rollsLeft = nil
        local cooldown = ""
        local maxRolls = lastMaxRolls or 10

        if ok and pack then
            if type(pack[1]) == "number" then
                bones = math.floor(pack[1])
            end
            if type(pack[2]) == "number" then
                rollsLeft = math.floor(pack[2])
            end
            if type(pack[3]) == "string" then
                cooldown = pack[3]
            elseif type(pack[3]) == "number" and pack[3] > 0 then
                cooldown = string.format("%dm %ds", math.floor(pack[3] / 60), math.floor(pack[3] % 60))
            end
            if type(pack[4]) == "number" and pack[4] > 0 then
                maxRolls = math.floor(pack[4])
            end
        end

        if bones == nil then
            bones = getBonesFromInventory() or (lastBonesCount or 0)
        end

        lastBonesCount = bones
        if rollsLeft ~= nil then
            lastRollsLeft = rollsLeft
            if rollsLeft > 0 and nextBoneRollAt > os.clock() + 10 then
                nextBoneRollAt = 0
            end
        end
        lastMaxRolls = maxRolls
        lastCooldownStr = cooldown
        updateBoneStatus()

        if showNotify then
            notify("🦴 Trạng thái Death King", lastBoneStatusText, 6)
        end
        return {
            ok = true,
            sea3 = true,
            bones = bones,
            rollsLeft = rollsLeft,
            maxRolls = maxRolls,
            cooldown = cooldown,
        }
    end

    BoneRandomizer.GetStatus = function()
        return lastBoneStatusText
    end

    BoneRandomizer.ResetCooldown = function()
        nextBoneRollAt = 0
        lastCooldownNotifyAt = 0
    end

    BoneRandomizer.RollOnce = function(isManual, suppressNormalNotify)
        if isRollingBone then
            return false, "Đang thực hiện lượt Random Xương khác..."
        end
        if WorldSea ~= 3 then
            updateBoneStatus("Chỉ hoạt động tại Biển 3 (Haunted Castle — Death King)")
            if isManual or (os.clock() - lastSea3WarnAt >= 30) then
                lastSea3WarnAt = os.clock()
                notify("🎲 Random Xương", "Chỉ có thể Random Xương (Death King) tại Biển 3 — Haunted Castle.", 5)
            end
            return false, lastBoneStatusText
        end
        if (not isManual) and os.clock() < nextBoneRollAt then
            return false, lastBoneStatusText
        end

        isRollingBone = true
        local resultOk, resultMsg = false, ""

        local execOk, execErr = pcall(function()
            local info = BoneRandomizer.CheckStatus(false)
            local bonesBefore = info.bones or 0
            local rollsBefore = info.rollsLeft

            if bonesBefore < BONE_ROLL_COST then
                updateBoneStatus(string.format(
                    "Xương: %d/50 (thiếu %d Xương) • Lượt còn: %s\nGần nhất: %s (Phiên này: %d lượt)",
                    bonesBefore,
                    BONE_ROLL_COST - bonesBefore,
                    rollsBefore ~= nil and string.format("%d/%d", rollsBefore, info.maxRolls) or "?/10",
                    lastRewardStr,
                    sessionBoneRolls
                ))
                if not isManual then
                    nextBoneRollAt = os.clock() + 5
                elseif not suppressNormalNotify then
                    notify(
                        "🦴 Không đủ Xương",
                        string.format("Hiện có %d Xương — cần 50 Xương/lượt. Hãy bật Tự động kiếm Xương tại Haunted Castle.", bonesBefore),
                        5
                    )
                end
                resultOk, resultMsg = false, lastBoneStatusText
                return
            end

            if rollsBefore ~= nil and rollsBefore <= 0 then
                nextBoneRollAt = os.clock() + 90
                updateBoneStatus()
                if isManual or (os.clock() - lastCooldownNotifyAt >= 180) then
                    lastCooldownNotifyAt = os.clock()
                    if not suppressNormalNotify then
                        local cdInfo = (info.cooldown and info.cooldown ~= "")
                            and ("Hồi sau: " .. info.cooldown)
                            or "Chờ hồi 2 giờ (tự kiểm tra lại mỗi 90s)"
                        notify(
                            "⏳ Hết lượt Random Xương",
                            string.format("Đã dùng hết %d/%d lượt Death King • %s\nHiện có %d Xương — sẽ tự quay tiếp ngay khi hồi!", info.maxRolls, info.maxRolls, cdInfo, bonesBefore),
                            6
                        )
                    end
                end
                resultOk, resultMsg = false, lastBoneStatusText
                return
            end

            local beforeBeli = getPlayerBeli()
            local beforeFrags = getPlayerFragmentsSafe()
            local beforeTools = snapshotOwnedTools()

            -- Bước 1: Thử quay trực tiếp từ xa (không cắt ngang di chuyển khi đang farm)
            local _, buyPack = invokeBonesPack("Bones", "Buy", 1, 1)
            local replyStr = extractRemoteReplyString(buyPack)
            task.wait(0.35)

            local afterInfo = BoneRandomizer.CheckStatus(false)
            local afterBeli = getPlayerBeli()
            local afterFrags = getPlayerFragmentsSafe()
            local gainedTools = diffNewTools(beforeTools)

            local rolled = (afterInfo.bones < bonesBefore)
                or (rollsBefore ~= nil and afterInfo.rollsLeft ~= nil and afterInfo.rollsLeft < rollsBefore)
                or (#gainedTools > 0)
                or (afterBeli > beforeBeli)
                or (afterFrags > beforeFrags)

            local hitCooldown = (not rolled) and (isCooldownMessage(replyStr) or (afterInfo.rollsLeft ~= nil and afterInfo.rollsLeft <= 0))

            -- Bước 2: Nếu bản update yêu cầu đứng gần NPC Death King -> chỉ bay lại gần khi an toàn (không Raid/Boss/Fruit)
            if (not rolled) and (not hitCooldown) then
                local inRaidNow = type(RuntimeEnv.HAOTOOL_IS_IN_RAID_FN) == "function" and RuntimeEnv.HAOTOOL_IS_IN_RAID_FN() or false
                local curMode = getActiveMovementMode()
                local canApproachNpc = (not inRaidNow) and (isManual or curMode == nil or curMode == "bone")
                if canApproachNpc then
                    RuntimeEnv.HAOTOOL_BONE_APPROACHING_NPC = true
                    local dkNpc, dkPart = findLiveDeathKingNpc()
                    local targetPos = (dkPart and dkPart.Position) or DEATH_KING_POS
                    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    if hrp and (hrp.Position - targetPos).Magnitude > 22 then
                        if isManual and not suppressNormalNotify then
                            notify("🎲 Đang bay tới Death King", "Đứng sát Death King tại Haunted Castle để quay Xương...", 4)
                        end
                        if isManual and manualTeleportTo then
                            manualTeleportTo(CFrame.new(targetPos + Vector3.new(0, 2.5, 3.5)))
                        else
                            toTarget(CFrame.new(targetPos + Vector3.new(0, 2.5, 3.5)), function()
                                local r = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                                return (not _G.AutoRandomBone) or (r and (r.Position - targetPos).Magnitude <= 18)
                            end)
                        end
                        task.wait(0.25)
                        dkNpc, dkPart = findLiveDeathKingNpc()
                    end

                    local _, buyPack2 = invokeBonesPack("Bones", "Buy", 1, 1)
                    local replyStr2 = extractRemoteReplyString(buyPack2)
                    if replyStr2 ~= "" then replyStr = replyStr2 end
                    triggerDeathKingDialogue(dkNpc, dkPart)
                    task.wait(0.45)
                    RuntimeEnv.HAOTOOL_BONE_APPROACHING_NPC = false

                    afterInfo = BoneRandomizer.CheckStatus(false)
                    afterBeli = getPlayerBeli()
                    afterFrags = getPlayerFragmentsSafe()
                    gainedTools = diffNewTools(beforeTools)

                    rolled = (afterInfo.bones < bonesBefore)
                        or (rollsBefore ~= nil and afterInfo.rollsLeft ~= nil and afterInfo.rollsLeft < rollsBefore)
                        or (#gainedTools > 0)
                        or (afterBeli > beforeBeli)
                        or (afterFrags > beforeFrags)
                    hitCooldown = (not rolled) and (isCooldownMessage(replyStr) or (afterInfo.rollsLeft ~= nil and afterInfo.rollsLeft <= 0))
                end
            end

            if rolled then
                sessionBoneRolls = sessionBoneRolls + 1
                local rewards = {}
                local rareDropTitle = nil

                for _, tName in ipairs(gainedTools) do
                    local lowT = string.lower(tName)
                    if lowT:find("fire essence", 1, true)
                        or lowT:find("tinh chất lửa", 1, true)
                        or lowT:find("tinh hoa lửa", 1, true) then
                        rareDropTitle = "🔥 TRÚNG FIRE ESSENCE (TINH CHẤT LỬA)!"
                        table.insert(rewards, "🔥 Fire Essence (Mở khóa Dragon Talon)")
                    elseif lowT:find("hallow essence", 1, true)
                        or lowT:find("tinh chất linh thiêng", 1, true)
                        or lowT:find("linh thiêng", 1, true) then
                        rareDropTitle = "👻 TRÚNG HALLOW ESSENCE (TINH CHẤT LINH THIÊNG)!"
                        table.insert(rewards, "👻 Hallow Essence (Triệu hồi Soul Reaper)")
                    else
                        table.insert(rewards, "🎁 " .. tName)
                    end
                end

                local diffFrags = afterFrags - beforeFrags
                if diffFrags > 0 then
                    table.insert(rewards, string.format("+%s Fragments", formatCommaInt(diffFrags)))
                end

                local diffBeli = afterBeli - beforeBeli
                if diffBeli > 0 then
                    table.insert(rewards, string.format("+%s Beli", formatCommaInt(diffBeli)))
                end

                if #rewards == 0 then
                    if replyStr ~= "" and replyStr ~= "1" and replyStr ~= "0" and string.lower(replyStr) ~= "true" then
                        table.insert(rewards, replyStr)
                    else
                        table.insert(rewards, "⚡ 2x EXP (10 phút) hoặc phần thưởng ngẫu nhiên")
                    end
                end

                lastRewardStr = table.concat(rewards, " • ")
                nextBoneRollAt = os.clock() + 1.2
                updateBoneStatus()

                if rareDropTitle then
                    local autoHint = ""
                    if rareDropTitle:find("FIRE ESSENCE", 1, true) then
                        autoHint = _G.AutoUnlockMeleeItems
                            and "\n⚡ Tự động mang tới Uzoth (Hydra Island) mở Dragon Talon!"
                            or "\n💡 Bật 'Tự động nộp Vật phẩm mở Võ' hoặc bấm nút Nộp Fire Essence ngay!"
                    elseif rareDropTitle:find("HALLOW ESSENCE", 1, true) then
                        autoHint = _G.AutoSummonBossItems
                            and "\n⚡ Tự động mang tới Bệ thờ Haunted Castle triệu hồi & đánh Soul Reaper!"
                            or "\n💡 Bật 'Tự động dùng Vật phẩm mở Boss' hoặc bấm nút Triệu hồi Soul Reaper ngay!"
                    end
                    notify(
                        rareDropTitle,
                        string.format("Quay ra: %s\nCòn: %d Xương • Lượt còn: %s%s", lastRewardStr, afterInfo.bones, afterInfo.rollsLeft ~= nil and string.format("%d/%d", afterInfo.rollsLeft, afterInfo.maxRolls) or "?/10", autoHint),
                        10
                    )
                elseif not suppressNormalNotify then
                    notify(
                        string.format("🎲 Random Xương (#%d)", sessionBoneRolls),
                        string.format("Nhận: %s\nCòn: %d Xương • Lượt còn: %s", lastRewardStr, afterInfo.bones, afterInfo.rollsLeft ~= nil and string.format("%d/%d", afterInfo.rollsLeft, afterInfo.maxRolls) or "?/10"),
                        5
                    )
                end

                resultOk, resultMsg = true, lastRewardStr
                return
            end

            -- Không trừ Xương -> tránh spam remote bằng hồi chờ 90-120s
            nextBoneRollAt = os.clock() + (hitCooldown and 90 or 120)
            updateBoneStatus()
            if isManual and not suppressNormalNotify then
                local reason = hitCooldown
                    and (replyStr ~= "" and replyStr or "Đã hết 10/10 lượt quay Death King trong 2 giờ.")
                    or "Server không trừ Xương (có thể đã hết lượt quay 2 giờ hoặc cần đứng gần Death King tại Haunted Castle)."
                notify("🎲 Chưa quay được Xương", reason, 6)
            end
            resultOk, resultMsg = false, lastBoneStatusText
        end)

        RuntimeEnv.HAOTOOL_BONE_APPROACHING_NPC = false
        isRollingBone = false
        if not execOk then
            nextBoneRollAt = os.clock() + 15
            return false, tostring(execErr)
        end
        return resultOk, resultMsg
    end

    BoneRandomizer.RollAllNow = function()
        if isRollingBone then
            notify("🎲 Random Xương", "Đang quay Xương, vui lòng chờ hoàn tất lượt hiện tại.", 4)
            return
        end
        if WorldSea ~= 3 then
            notify("🎲 Random Xương", "Chỉ hoạt động tại Biển 3 (Haunted Castle — Death King).", 5)
            return
        end

        local startInfo = BoneRandomizer.CheckStatus(false)
        if (startInfo.bones or 0) < BONE_ROLL_COST then
            notify("🦴 Không đủ Xương", string.format("Hiện có %d Xương — cần tối thiểu 50 Xương để quay.", startInfo.bones or 0), 5)
            return
        end
        if startInfo.rollsLeft ~= nil and startInfo.rollsLeft <= 0 then
            notify("⏳ Hết lượt Random Xương", string.format("Đã hết %d/%d lượt Death King (%s).", startInfo.maxRolls, startInfo.maxRolls, startInfo.cooldown ~= "" and ("hồi sau " .. startInfo.cooldown) or "chờ hồi 2 giờ"), 6)
            return
        end

        BoneRandomizer.ResetCooldown()
        local maxTries = math.min(math.floor((startInfo.bones or 0) / BONE_ROLL_COST), startInfo.rollsLeft or 10, 10)
        local rolledCount = 0
        local rewardLog = {}

        for _ = 1, maxTries do
            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
            local okRoll, reward = BoneRandomizer.RollOnce(true, true)
            if not okRoll then break end
            rolledCount = rolledCount + 1
            table.insert(rewardLog, tostring(reward))
            task.wait(0.35)
        end

        local endInfo = BoneRandomizer.CheckStatus(false)
        if rolledCount > 0 then
            notify(
                string.format("🔥 Đã xả xong %d lượt Xương!", rolledCount),
                string.format(
                    "Còn: %d Xương • Lượt còn: %s\nKết quả gần nhất: %s",
                    endInfo.bones or 0,
                    endInfo.rollsLeft ~= nil and string.format("%d/%d", endInfo.rollsLeft, endInfo.maxRolls) or "?/10",
                    rewardLog[#rewardLog] or lastRewardStr
                ),
                8
            )
        else
            notify("🎲 Xả Xương", "Không thể quay thêm lượt nào (hết Xương hoặc hết 10/10 lượt 2 giờ).", 5)
        end
    end

    RuntimeEnv.HAOTOOL_BONE_RANDOMIZER = BoneRandomizer

    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local enabled = _G.AutoRandomBone == true
            task.wait(enabled and 2.2 or 3.5)
            if enabled then
                local inRaidNow = type(RuntimeEnv.HAOTOOL_IS_IN_RAID_FN) == "function" and RuntimeEnv.HAOTOOL_IS_IN_RAID_FN() or false
                if (not inRaidNow) and (not isRollingBone) and os.clock() >= nextBoneRollAt then
                    runFeature("Auto Random Bone", function()
                        BoneRandomizer.RollOnce(false, false)
                    end)
                end
            end
        end
    end)
end

-- ====== LOOP 6C: Auto Dùng Vật Phẩm Mở Boss, Chìa Khóa Mở Võ V2 / Kiếm / Tộc / Raid (13 vật phẩm rơi) ======
do
    local HALLOW_ALTAR_FALLBACK = Vector3.new(-8932.32, 146.83, 6062.55)
    local SOUL_REAPER_SPAWN_POS = Vector3.new(-9516, 316, 6691)
    local UZOTH_DOJO_POS = Vector3.new(5661, 1210, 863)
    local HYDRA_PORTAL_POS = Vector3.new(5749, 612, -276)
    local DARKBEARD_ALTAR_POS = Vector3.new(3779, 15, -3498)
    local DARKBEARD_BOSS_POS = Vector3.new(3876, 28, -3820)
    local INDRA_ALTAR_POS = Vector3.new(-5561, 314, -2663)
    local INDRA_BOSS_POS = Vector3.new(-5359, 424, -2735)
    local DRIP_MAMA_POS = Vector3.new(-2021, 38, -12028)
    local DOUGH_KING_POS = Vector3.new(-2021, 45, -12028)
    local DAIGROCK_POS = Vector3.new(-2604, 239, -10315)
    local LIBRARY_DOOR_POS = Vector3.new(6371, 297, -6842)
    local PHOEYU_LIBRARY_POS = Vector3.new(6355, 297, -6867)
    local RENGOKU_CHEST_POS = Vector3.new(6571, 299, -6967)
    local HOT_COLD_ORDER_POS = Vector3.new(-6217, 16, -5040)
    local RED_KEY_DOOR_POS = Vector3.new(-2681, 64, -12852)
    local SHANKS_RELIC_DOOR_POS = Vector3.new(-1406.6, 29.9, 4.9)
    local CURSED_SHIP_EXPERIMIC_POS = Vector3.new(904.6, 181.1, 33315.4)
    local TUSHITA_TORCH_POSITIONS = {
        Vector3.new(-10752, 417, -9366),
        Vector3.new(-11672, 334, -9474),
        Vector3.new(-12132, 521, -10655),
        Vector3.new(-13336, 486, -6985),
        Vector3.new(-13489, 332, -7925),
    }

    local ITEM_DEFS = {
        holy_torch = {
            Id = "holy_torch",
            Category = "melee",
            Sea = 3,
            Label = "✨ Holy Torch (Đuốc Thánh -> Thắp 5 Đuốc Tushita)",
            Keywords = { "holy torch", "đuốc thánh", "duoc thanh" },
        },
        core_brain = {
            Id = "core_brain",
            Category = "melee",
            Sea = 2,
            Label = "🧠 Core Brain (Lõi Não -> Mở phòng Tộc Cyborg)",
            Keywords = { "core brain", "lõi não", "loi nao" },
        },
        library_key = {
            Id = "library_key",
            Category = "melee",
            Sea = 2,
            Label = "🗝️ Library Key (Chìa Khóa Thư Viện -> Võ Chân V2 Death Step)",
            Keywords = { "library key", "chìa khóa thư viện", "chia khoa thu vien" },
        },
        water_key = {
            Id = "water_key",
            Category = "melee",
            Sea = 2,
            Label = "🔑 Water Key (Chìa Khóa Nước -> Võ Người Cá V2 Sharkman Karate)",
            Keywords = { "water key", "chìa khóa nước", "chia khoa nuoc" },
        },
        hidden_key = {
            Id = "hidden_key",
            Category = "melee",
            Sea = 2,
            Label = "🔥 Hidden Key (Chìa Khóa Ẩn -> Rương Kiếm Rengoku)",
            Keywords = { "hidden key", "chìa khóa ẩn", "chia khoa an" },
        },
        fire = {
            Id = "fire",
            Category = "melee",
            Sea = 3,
            Label = "🔥 Fire Essence (Tinh Chất Lửa -> Võ Rồng V2 Dragon Talon)",
            Keywords = { "fire essence", "tinh chất lửa", "tinh chat lua", "tinh hoa lửa", "tinh hoa lua" },
        },
        red_key = {
            Id = "red_key",
            Category = "melee",
            Sea = 3,
            Label = "🔴 Red Key (Chìa Khóa Đỏ -> Mở Raid Dough)",
            Keywords = { "red key", "chìa khóa đỏ", "chia khoa do" },
        },
        hellfire_torch = {
            Id = "hellfire_torch",
            Category = "melee",
            Sea = 2,
            Label = "👻 Hellfire Torch (Đuốc Địa Ngục -> Tộc Quỷ Ghoul)",
            Keywords = { "hellfire torch", "ngọn đuốc địa ngục", "ngon duoc dia nguc", "hellfire" },
        },
        relic = {
            Id = "relic",
            Category = "melee",
            Sea = 1,
            Label = "⚡ Relic (Thánh Tích -> Mở cửa phòng Shanks / Saber)",
            Keywords = { "relic", "thánh tích", "thanh tich" },
        },
        hallow = {
            Id = "hallow",
            Category = "boss",
            Sea = 3,
            Label = "👻 Hallow Essence (Tinh Chất Linh Thiêng -> Soul Reaper)",
            BossName = "Soul Reaper",
            BossPos = SOUL_REAPER_SPAWN_POS,
            Keywords = { "hallow essence", "tinh chất linh thiêng", "tinh chat linh thieng", "linh thiêng", "linh thieng" },
        },
        fist = {
            Id = "fist",
            Category = "boss",
            Sea = 2,
            Label = "☠️ Fist of Darkness (Nắm Đấm Bóng Tối -> Máy Cyborg / Darkbeard)",
            BossName = "Darkbeard",
            BossPos = DARKBEARD_BOSS_POS,
            Keywords = { "fist of darkness", "nắm đấm bóng tối", "nam dam bong toi", "nắm đấm đen", "nam dam den" },
        },
        sweet_chalice = {
            Id = "sweet_chalice",
            Category = "boss",
            Sea = 3,
            Label = "🍰 Sweet Chalice (Chén Thánh Ngọt -> Dough King)",
            BossName = "Dough King",
            BossPos = DOUGH_KING_POS,
            Keywords = { "sweet chalice", "chén thánh ngọt", "chen thanh ngot", "cốc thánh ngọt", "coc thanh ngot", "chén ngọt", "chen ngot" },
        },
        gods_chalice = {
            Id = "gods_chalice",
            Category = "boss",
            Sea = 3,
            Label = "🏆 God's Chalice (Chén Thánh -> rip_indra)",
            BossName = "rip_indra True Form",
            BossPos = INDRA_BOSS_POS,
            Keywords = { "god's chalice", "gods chalice", "chén thánh", "chen thanh", "cốc thánh", "coc thanh" },
            Exclude = { "sweet", "ngọt", "ngot" },
        },
    }

    local ITEM_ORDER_BOSS = { "hallow", "fist", "sweet_chalice", "gods_chalice" }
    local ITEM_ORDER_MELEE = { "holy_torch", "core_brain", "library_key", "water_key", "hidden_key", "fire", "red_key", "hellfire_torch", "relic" }
    local ITEM_ORDER_ALL = {
        "holy_torch", "core_brain", "library_key", "water_key", "hidden_key", "fire", "red_key", "hellfire_torch", "relic",
        "hallow", "fist", "sweet_chalice", "gods_chalice",
    }

    local specialStatusText = "Chưa có vật phẩm mở Boss / Mở Võ trong túi."
    RuntimeEnv.HAOTOOL_SPECIAL_ITEM_STATUS = specialStatusText

    local itemRetryBlockedUntil = {}
    local itemFailCount = {}
    local summonedBossWatch = {}
    local activeOneShotKind = nil
    local activeOneShotUntil = 0
    local lastAlertAt = {}
    local lastScanAt = 0
    local cachedHeldById = {}

    local function setSpecialStatus(msg)
        specialStatusText = msg
        RuntimeEnv.HAOTOOL_SPECIAL_ITEM_STATUS = msg
    end

    local function notifyThrottled(key, title, msg, duration, interval)
        local now = os.clock()
        if (now - (lastAlertAt[key] or 0)) >= (interval or 12) then
            lastAlertAt[key] = now
            notify(title, msg, duration or 6)
        end
    end

    local function toolMatchesDef(tool, def)
        if not tool or not tool:IsA("Tool") then return false end
        local raw = string.lower(tostring(tool.Name or "") .. " " .. tostring(tool.ToolTip or ""))
        if def.Exclude then
            for _, ex in ipairs(def.Exclude) do
                if raw:find(ex, 1, true) then
                    return false
                end
            end
        end
        for _, kw in ipairs(def.Keywords) do
            if raw:find(kw, 1, true) then
                return true
            end
        end
        return false
    end

    local function scanHeldSpecialItems(forceNow)
        local now = os.clock()
        if (not forceNow) and (now - lastScanAt) < 0.6 then
            return cachedHeldById
        end
        lastScanAt = now
        local found = {}
        local containers = { Player.Character, Player:FindFirstChild("Backpack") }
        for _, cont in ipairs(containers) do
            if cont then
                for _, child in ipairs(cont:GetChildren()) do
                    if child:IsA("Tool") then
                        for _, id in ipairs(ITEM_ORDER_ALL) do
                            if not found[id] and toolMatchesDef(child, ITEM_DEFS[id]) then
                                found[id] = child
                                break
                            end
                        end
                    end
                end
            end
        end
        cachedHeldById = found
        return found
    end

    local function findSpecialBossEntity(bossName)
        local lowTarget = string.lower(bossName)
        local shortTarget = lowTarget:gsub(" true form", "")
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                local lname = string.lower(mob.Name)
                if lname:find(lowTarget, 1, true) or lname:find(shortTarget, 1, true) then
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    local hrp = mob:FindFirstChild("HumanoidRootPart")
                    if hum and hum.Health > 0 and hrp then
                        return mob, false
                    end
                end
            end
        end
        for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
            local lname = string.lower(obj.Name)
            if lname:find(lowTarget, 1, true) or lname:find(shortTarget, 1, true) then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if not hum or hum.Health > 0 then
                    return obj, true
                end
            end
        end
        return nil, false
    end

    local function equipSpecialTool(tool)
        if not tool or not tool.Parent then return false end
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum then return false end
        if tool.Parent == char then return true end
        pcall(function() hum:EquipTool(tool) end)
        task.wait(0.2)
        return tool.Parent == char
    end

    local function findBasePartIn(inst)
        if not inst then return nil end
        if inst:IsA("BasePart") then return inst end
        if inst:IsA("Model") and inst.PrimaryPart then return inst.PrimaryPart end
        return inst:FindFirstChild("Detection")
            or inst:FindFirstChild("Hitbox")
            or inst:FindFirstChildWhichIsA("BasePart", true)
    end

    local function findPedestalPart(mapFolderNames, centerFallback, searchRadius)
        local mapFolder = workspace:FindFirstChild("Map")
        if mapFolder then
            for _, fname in ipairs(mapFolderNames) do
                local area = mapFolder:FindFirstChild(fname)
                if area then
                    local summoner = area:FindFirstChild("Summoner")
                    if summoner then
                        local det = summoner:FindFirstChild("Detection") or findBasePartIn(summoner)
                        if det then return det end
                    end
                    for _, desc in ipairs(area:GetDescendants()) do
                        if desc:IsA("BasePart") then
                            local lname = string.lower(desc.Name)
                            if (lname == "detection" or lname:find("summoner", 1, true) or lname:find("pedestal", 1, true) or lname:find("altar", 1, true))
                                and (desc:FindFirstChildOfClass("TouchTransmitter") or desc:FindFirstChild("TouchInterest") or desc:FindFirstChildOfClass("ProximityPrompt")) then
                                return desc
                            end
                        end
                    end
                end
            end
            -- Fallback scan gần tọa độ chuẩn nếu bản update đổi tên folder Map
            if centerFallback and searchRadius then
                local bestPart, bestDist = nil, searchRadius
                for _, area in ipairs(mapFolder:GetChildren()) do
                    local summoner = area:FindFirstChild("Summoner")
                    if summoner then
                        local det = summoner:FindFirstChild("Detection") or findBasePartIn(summoner)
                        if det then
                            local d = (det.Position - centerFallback).Magnitude
                            if d < bestDist then
                                bestDist = d
                                bestPart = det
                            end
                        end
                    end
                end
                if bestPart then return bestPart end
            end
        end
        return nil
    end

    local function findNpcModelByKeywords(keywords)
        local roots = { workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }
        for _, root in ipairs(roots) do
            if root then
                for _, npc in ipairs(root:GetChildren()) do
                    local lname = string.lower(npc.Name)
                    for _, kw in ipairs(keywords) do
                        if lname:find(kw, 1, true) then
                            local part = npc:FindFirstChild("HumanoidRootPart")
                                or npc:FindFirstChild("Head")
                                or (npc:IsA("Model") and npc.PrimaryPart)
                                or npc:FindFirstChildWhichIsA("BasePart")
                            if part then
                                return npc, part
                            end
                        end
                    end
                end
            end
        end
        return nil, nil
    end

    local function interactNpcDialogueKeywords(npc, part, extraKeywords)
        if npc then
            pcall(function()
                for _, desc in ipairs(npc:GetDescendants()) do
                    if desc:IsA("ProximityPrompt") and fireproximityprompt then
                        fireproximityprompt(desc)
                    elseif desc:IsA("ClickDetector") and fireclickdetector then
                        fireclickdetector(desc)
                    end
                end
            end)
        elseif part then
            pcall(function()
                local pp = part:FindFirstChildOfClass("ProximityPrompt")
                if pp and fireproximityprompt then fireproximityprompt(pp) end
                local cd = part:FindFirstChildOfClass("ClickDetector")
                if cd and fireclickdetector then fireclickdetector(cd) end
            end)
        end
        task.wait(0.25)
        local fireSig = getgenv and getgenv().firesignal
        local pgui = Player:FindFirstChild("PlayerGui")
        local mainGui = pgui and pgui:FindFirstChild("Main")
        local dialogue = mainGui and mainGui:FindFirstChild("Dialogue")
        if dialogue and dialogue.Visible and fireSig then
            local kws = extraKeywords or { "yes", "buy", "learn", "confirm", "unlock", "summon", "có", "mua", "học", "đồng ý", "triệu hồi", "mở", "ok" }
            for _ = 1, 4 do
                if not dialogue.Visible then break end
                local clicked = false
                for _, desc in ipairs(dialogue:GetDescendants()) do
                    if (desc:IsA("TextButton") or desc:IsA("ImageButton")) and desc.Visible then
                        local txt = string.lower(tostring(desc.Text or desc.Name or ""))
                        for _, kw in ipairs(kws) do
                            if txt:find(kw, 1, true) then
                                pcall(fireSig, desc.MouseButton1Click)
                                pcall(fireSig, desc.Activated)
                                clicked = true
                                break
                            end
                        end
                        if clicked then break end
                    end
                end
                if not clicked then break end
                task.wait(0.25)
            end
        end
    end

    local function touchPedestalWithTool(pedestalPart, fallbackPos, tool)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hrp then return false end

        local targetPos = (pedestalPart and pedestalPart.Position) or fallbackPos
        if (hrp.Position - targetPos).Magnitude > 14 then
            toTarget(CFrame.new(targetPos + Vector3.new(0, 2.5, 0)))
            return false
        end

        stopFarmMovement()
        equipSpecialTool(tool)

        -- Chạm trực tiếp vật lý + firetouchinterest (cả HRP lẫn Handle của tool) + ProximityPrompt
        pcall(function()
            hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 1.8, 0))
        end)
        if pedestalPart then
            local handle = tool and tool:FindFirstChild("Handle")
            if firetouchinterest then
                pcall(function()
                    firetouchinterest(hrp, pedestalPart, 0)
                    if handle and handle:IsA("BasePart") then
                        firetouchinterest(handle, pedestalPart, 0)
                    end
                end)
                task.wait(0.18)
                pcall(function()
                    firetouchinterest(hrp, pedestalPart, 1)
                    if handle and handle:IsA("BasePart") then
                        firetouchinterest(handle, pedestalPart, 1)
                    end
                end)
            end
            pcall(function()
                for _, desc in ipairs(pedestalPart:GetDescendants()) do
                    if desc:IsA("ProximityPrompt") and fireproximityprompt then
                        fireproximityprompt(desc)
                    elseif desc:IsA("ClickDetector") and fireclickdetector then
                        fireclickdetector(desc)
                    end
                end
                local parentModel = pedestalPart.Parent
                if parentModel then
                    for _, desc in ipairs(parentModel:GetDescendants()) do
                        if desc:IsA("ProximityPrompt") and fireproximityprompt then
                            fireproximityprompt(desc)
                        elseif desc:IsA("ClickDetector") and fireclickdetector then
                            fireclickdetector(desc)
                        end
                    end
                end
            end)
        end
        task.wait(0.35)
        return true
    end

    local function findNearbyInteractiveParts(mapFolderNames, centerPos, maxRadius, keywords)
        local mapFolder = workspace:FindFirstChild("Map")
        if not mapFolder or not centerPos then return {} end
        local scored = {}
        local function scanContainer(area)
            if not area then return end
            for _, desc in ipairs(area:GetDescendants()) do
                if desc:IsA("BasePart") then
                    local dist = (desc.Position - centerPos).Magnitude
                    if dist <= (maxRadius or 45) then
                        local score = 0
                        if desc:FindFirstChildOfClass("TouchTransmitter") or desc:FindFirstChild("TouchInterest") then
                            score = score + 100
                        end
                        if desc:FindFirstChildOfClass("ProximityPrompt") or desc:FindFirstChildOfClass("ClickDetector") then
                            score = score + 90
                        end
                        local ln = string.lower(desc.Name)
                        if keywords then
                            for _, kw in ipairs(keywords) do
                                if ln:find(kw, 1, true) then
                                    score = score + 40
                                    break
                                end
                            end
                        end
                        if score > 0 then
                            table.insert(scored, { Part = desc, Score = score, Dist = dist })
                        end
                    end
                end
            end
        end
        for _, fname in ipairs(mapFolderNames or {}) do
            scanContainer(mapFolder:FindFirstChild(fname))
        end
        if #scored == 0 then
            for _, area in ipairs(mapFolder:GetChildren()) do
                local okP, cf = pcall(function() return area:GetPivot() end)
                if (not okP) or (not cf) or (cf.Position - centerPos).Magnitude <= 1400 then
                    scanContainer(area)
                end
            end
        end
        table.sort(scored, function(a, b)
            if a.Score ~= b.Score then return a.Score > b.Score end
            return a.Dist < b.Dist
        end)
        local out = {}
        for i = 1, math.min(#scored, 5) do
            table.insert(out, scored[i].Part)
        end
        return out
    end

    local function touchInteractiveZoneWithTool(parts, fallbackPos, tool)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hrp then return false end

        local anchorPos = (parts and parts[1] and parts[1].Position) or fallbackPos
        if (hrp.Position - anchorPos).Magnitude > 14 then
            toTarget(CFrame.new(anchorPos + Vector3.new(0, 2.2, 0)))
            return false
        end

        stopFarmMovement()
        equipSpecialTool(tool)

        local handle = tool and tool:FindFirstChild("Handle")
        local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
            or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
            or (type(_G.firetouchinterest) == "function" and _G.firetouchinterest)
        local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
            or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
        local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
            or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)

        local targets = (parts and #parts > 0) and parts or {}
        for _, part in ipairs(targets) do
            if part and part.Parent and part:IsA("BasePart") then
                pcall(function()
                    hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 1.5, 0))
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end)
                if type(touchFn) == "function" and (part:FindFirstChildOfClass("TouchTransmitter") or part:FindFirstChild("TouchInterest")) then
                    pcall(function()
                        touchFn(hrp, part, 0)
                        if handle and handle:IsA("BasePart") then touchFn(handle, part, 0) end
                    end)
                    task.wait(0.12)
                    pcall(function()
                        if part.Parent and hrp.Parent then touchFn(hrp, part, 1) end
                        if part.Parent and handle and handle.Parent and handle:IsA("BasePart") then touchFn(handle, part, 1) end
                    end)
                end
                pcall(function()
                    for _, d in ipairs(part:GetDescendants()) do
                        if d:IsA("ProximityPrompt") and type(promptFn) == "function" then
                            promptFn(d)
                        elseif d:IsA("ClickDetector") and type(clickFn) == "function" then
                            clickFn(d)
                        end
                    end
                    local pm = part.Parent
                    if pm and pm ~= workspace then
                        local pp = pm:FindFirstChildOfClass("ProximityPrompt")
                        if pp and type(promptFn) == "function" then promptFn(pp) end
                        local cd = pm:FindFirstChildOfClass("ClickDetector")
                        if cd and type(clickFn) == "function" then clickFn(cd) end
                    end
                end)
                task.wait(0.12)
            end
        end

        if #targets == 0 and fallbackPos then
            pcall(function()
                hrp.CFrame = CFrame.new(fallbackPos + Vector3.new(0, 1.6, 0))
                hrp.AssemblyLinearVelocity = Vector3.zero
            end)
            task.wait(0.25)
        end
        return true
    end

    local function findOrderMachineDetectorAndPart()
        local map = workspace:FindFirstChild("Map")
        local ci = map and map:FindFirstChild("CircleIsland")
        local raidSummon = ci and ci:FindFirstChild("RaidSummon")
        if not raidSummon then return nil, nil end
        local btnFolder = raidSummon:FindFirstChild("Button")
        local btnMain = btnFolder and (btnFolder:FindFirstChild("Main") or btnFolder)
        local detector = (btnMain and btnMain:FindFirstChildWhichIsA("ClickDetector", true))
            or raidSummon:FindFirstChildWhichIsA("ClickDetector", true)
        local part = detector and detector.Parent
        if part and not part:IsA("BasePart") then
            part = (btnMain and btnMain:IsA("BasePart") and btnMain) or raidSummon:FindFirstChildWhichIsA("BasePart", true)
        end
        return detector, part
    end

    local function tryAutoBuyFightingStyleOnce(remoteName)
        local okChk, chkRes = safeCommF(remoteName, true)
        if okChk and chkRes == 1 then
            -- Đã sở hữu từ trước -> không đổi đè Võ hiện tại của người chơi!
            return false
        end
        safeCommF(remoteName)
        return true
    end

    local function findTushitaTorchPartByIdx(idx)
        local mapFolder = workspace:FindFirstChild("Map")
        local turtle = mapFolder and mapFolder:FindFirstChild("Turtle")
        local torches = turtle and turtle:FindFirstChild("QuestTorches")
        local tObj = torches and torches:FindFirstChild("Torch" .. tostring(idx))
        if tObj then
            if tObj:IsA("BasePart") then return tObj end
            return tObj:FindFirstChildWhichIsA("BasePart", true)
        end
        return nil
    end

    local function getSpecialRaceName()
        local data = getPlayerData()
        local rv = data and data:FindFirstChild("Race")
        return (rv and tostring(rv.Value)) or ""
    end

    local fistCyborgClickAttempts = 0

    local function fightSpecialBoss(bossName, fallbackPos)
        local boss, inRS = findSpecialBossEntity(bossName)
        if not boss then
            return false
        end
        setSpecialStatus(string.format("⚔️ Đang đánh Boss %s...", bossName))
        if WorldSea == 3 and (bossName == "Dough King" or bossName == "Cake Prince")
            and type(RuntimeEnv.HAOTOOL_ENGAGE_DIMENSIONAL_BOSS_FN) == "function" then
            RuntimeEnv.HAOTOOL_ENGAGE_DIMENSIONAL_BOSS_FN(boss)
            return true
        end
        if inRS then
            local bRoot = boss:FindFirstChild("HumanoidRootPart")
            local dest = (bRoot and bRoot.Position) or fallbackPos
            toTarget(CFrame.new(dest + Vector3.new(0, 14, 0)))
        else
            engageTarget(boss, boss.Name, _G.SelectWeapon)
        end
        return true
    end

    local function resolveActiveSpecialTask()
        local now = os.clock()
        if now < (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) then
            return nil
        end
        if activeOneShotKind and now >= activeOneShotUntil then
            activeOneShotKind = nil
        end

        local held = scanHeldSpecialItems(false)
        local allowBoss = (_G.AutoSummonBossItems == true) or (activeOneShotKind == "hallow") or (activeOneShotKind == "any")
        local allowMelee = (_G.AutoUnlockMeleeItems == true) or (activeOneShotKind == "fire") or (activeOneShotKind == "any")

        -- 1. Ưu tiên xử lý vật phẩm đang cầm trong tay/túi (tránh mất khi chết/rời server!)
        if activeOneShotKind == "hallow" then
            if WorldSea == 3 and held.hallow then
                return "special_item_boss", "item", "hallow", held.hallow
            end
            if WorldSea == 3 and findSpecialBossEntity("Soul Reaper") then
                return "special_item_boss", "boss", "Soul Reaper", SOUL_REAPER_SPAWN_POS
            end
            return nil
        elseif activeOneShotKind == "fire" then
            if WorldSea == 3 and held.fire then
                return "special_item_melee", "item", "fire", held.fire
            end
            return nil
        end

        if allowMelee then
            for _, id in ipairs(ITEM_ORDER_MELEE) do
                local def = ITEM_DEFS[id]
                local skipGhoul = (id == "hellfire_torch")
                    and ((_G.FruitHopAutoBuyGhoul ~= true) or (_G.ServerHopNoFruit == true) or getPlayerLevel() < 1000 or getSpecialRaceName() == "Ghoul")
                if (not skipGhoul) and held[id] and def.Sea == WorldSea and now >= (itemRetryBlockedUntil[id] or 0) then
                    return "special_item_melee", "item", id, held[id]
                end
            end
        end

        if allowBoss then
            for _, id in ipairs(ITEM_ORDER_BOSS) do
                local def = ITEM_DEFS[id]
                local reserveFistForCyborg = (id == "fist" and _G.AutoCyborgRace == true and _G.CyborgFistInserted ~= true)
                local reserveChaliceForDK = (_G.AutoDoughKing == true and (id == "gods_chalice" or id == "sweet_chalice"))
                if (not reserveFistForCyborg) and (not reserveChaliceForDK) and held[id] and def.Sea == WorldSea and now >= (itemRetryBlockedUntil[id] or 0) then
                    return "special_item_boss", "item", id, held[id]
                end
            end

            -- 2. Nếu vừa triệu hồi Boss (hoặc Soul Reaper đang sống ở Sea 3 khi người dùng đã bật Auto) -> đánh hạ Boss ngay!
            for bossName, watchUntil in pairs(summonedBossWatch) do
                if now <= watchUntil then
                    local boss = findSpecialBossEntity(bossName)
                    if boss then
                        local pos = (bossName == "Soul Reaper" and SOUL_REAPER_SPAWN_POS)
                            or (bossName == "Darkbeard" and DARKBEARD_BOSS_POS)
                            or (bossName == "Dough King" and DOUGH_KING_POS)
                            or INDRA_BOSS_POS
                        return "special_item_boss", "boss", bossName, pos
                    end
                else
                    summonedBossWatch[bossName] = nil
                end
            end

            if WorldSea == 3 and RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO == true and findSpecialBossEntity("Soul Reaper") then
                return "special_item_boss", "boss", "Soul Reaper", SOUL_REAPER_SPAWN_POS
            end
        end

        return nil
    end

    local function stepSpecialItem(id, tool)
        local def = ITEM_DEFS[id]
        if not def then return end

        if id == "hallow" then
            local pedPart = findPedestalPart({ "HauntedCastle", "Haunted Castle" }, HALLOW_ALTAR_FALLBACK, 900)
            local pedPos = (pedPart and pedPart.Position) or HALLOW_ALTAR_FALLBACK
            setSpecialStatus("👻 Đang mang Tinh Chất Linh Thiêng (Hallow Essence) tới Bệ thờ Haunted Castle triệu hồi Soul Reaper...")
            if touchPedestalWithTool(pedPart, pedPos, tool) then
                task.wait(0.45)
                local stillHeld = scanHeldSpecialItems(true).hallow
                local bossAlive = findSpecialBossEntity("Soul Reaper")
                if (not stillHeld) or bossAlive then
                    itemFailCount.hallow = 0
                    summonedBossWatch["Soul Reaper"] = os.clock() + 360
                    setSpecialStatus("👻 Đã triệu hồi Soul Reaper! Đang bay tới phòng Boss đánh hạ...")
                    notify("👻 ĐÃ TRIỆU HỒI SOUL REAPER!", "Đã dùng Tinh Chất Linh Thiêng thành công — đang tự động đánh Boss Soul Reaper!", 8)
                else
                    itemFailCount.hallow = (itemFailCount.hallow or 0) + 1
                    if itemFailCount.hallow >= 6 then
                        itemFailCount.hallow = 0
                        itemRetryBlockedUntil.hallow = os.clock() + 15
                        notifyThrottled("hallow_retry", "👻 Triệu hồi Soul Reaper", "Chưa tiêu thụ được Hallow Essence tại bệ thờ (có thể Soul Reaper đang hồi hoặc đang có mặt). Sẽ thử lại sau 15s.", 5, 20)
                    end
                end
            end
            return
        end

        if id == "fire" then
            setSpecialStatus("🔥 Đang mang Tinh Chất Lửa (Fire Essence) tới Uzoth (Hydra Island) mở khóa Võ Dragon Talon...")
            local uzNpc, uzPart = findNpcModelByKeywords({ "uzoth" })
            local uzPos = (uzPart and uzPart.Position) or UZOTH_DOJO_POS
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end

            if (not uzPart) and (hrp.Position - uzPos).Magnitude > 2500 then
                safeCommF("requestEntrance", HYDRA_PORTAL_POS)
                task.wait(0.75)
                uzNpc, uzPart = findNpcModelByKeywords({ "uzoth" })
                if uzPart then uzPos = uzPart.Position end
            end

            char = Player.Character
            hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - uzPos).Magnitude > 14 then
                toTarget(CFrame.new(uzPos + Vector3.new(0, 2.5, 3.5)))
                return
            end

            stopFarmMovement()
            equipSpecialTool(tool)
            safeCommF("BuyDragonTalon", true)
            interactNpcDialogueKeywords(uzNpc, uzPart)
            task.wait(0.45)

            local stillFire = scanHeldSpecialItems(true).fire
            if not stillFire then
                itemFailCount.fire = 0
                -- Tự mua luôn Dragon Talon nếu lần đầu mở khóa (chưa sở hữu) và đủ điều kiện
                tryAutoBuyFightingStyleOnce("BuyDragonTalon")
                if activeOneShotKind == "fire" then activeOneShotKind = nil end
                setSpecialStatus("🔥 Đã nộp Fire Essence cho Uzoth — Mở khóa vĩnh viễn Võ Dragon Talon!")
                notify("🔥 ĐÃ NỘP FIRE ESSENCE!", "Đã nộp Tinh Chất Lửa cho Uzoth (Hydra Island) mở khóa vĩnh viễn Dragon Talon!", 9)
            else
                itemFailCount.fire = (itemFailCount.fire or 0) + 1
                if itemFailCount.fire >= 4 then
                    itemFailCount.fire = 0
                    itemRetryBlockedUntil.fire = os.clock() + 25
                    notifyThrottled("fire_retry", "🔥 Nộp Fire Essence", "Đã nói chuyện với Uzoth nhưng Fire Essence vẫn còn (có thể đã mở khóa Dragon Talon trước đó). Sẽ kiểm tra lại sau 25s.", 6, 30)
                end
            end
            return
        end

        if id == "fist" then
            -- Nếu bật ưu tiên nạp Fist of Darkness mở khóa máy Cyborg (Hot & Cold) trước và chưa xác nhận đã nạp -> thử nạp máy Order trước (trừ khi đang Auto Soul Guitar cần Darkbeard lấy Dark Fragment)!
            if _G.PreferFistForCyborg ~= false and _G.CyborgFistInserted ~= true and _G.AutoSoulGuitar ~= true then
                local okC, resC = safeCommF("CyborgTrainer", "Check")
                local lowC = type(resC) == "string" and string.lower(resC) or ""
                if okC and (resC == 1 or resC == 2 or resC == true or lowC:find("2,500", 1, true) or lowC:find("cyborg", 1, true) or lowC:find("fragment", 1, true)) then
                    _G.CyborgFistInserted = true
                    fistCyborgClickAttempts = 0
                else
                    setSpecialStatus("🤖 Đang mang Fist of Darkness tới máy Order (Hot & Cold) nạp mở khóa Cyborg...")
                    local det, btnPart = findOrderMachineDetectorAndPart()
                    local targetPos = (btnPart and btnPart.Position) or HOT_COLD_ORDER_POS
                    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    if (not det) or (hrp and (hrp.Position - targetPos).Magnitude > 14) then
                        toTarget(CFrame.new(targetPos + Vector3.new(0, 2, 0)))
                        return
                    end
                    stopFarmMovement()
                    equipSpecialTool(tool)
                    local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
                        or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
                        or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)
                    if type(clickFn) == "function" then
                        pcall(function() clickFn(det) end)
                    end
                    task.wait(0.65)
                    local stillFist = scanHeldSpecialItems(true).fist
                    if not stillFist then
                        _G.CyborgFistInserted = true
                        fistCyborgClickAttempts = 0
                        itemFailCount.fist = 0
                        setSpecialStatus("🤖 Đã nạp Fist of Darkness vào máy Order (Hot & Cold) — Mở khóa bước 1 Tộc Cyborg vĩnh viễn!")
                        notify("🤖 ĐÃ NẠP FIST CHO CYBORG!", "Fist of Darkness đã được lưu vĩnh viễn vào máy Order tại Hot & Cold (chỉ cần thêm Core Brain để mở Tộc Cyborg)!", 9)
                        return
                    end
                    fistCyborgClickAttempts = fistCyborgClickAttempts + 1
                    if fistCyborgClickAttempts >= 2 then
                        -- Máy Order đã nạp Fist từ trước -> tự chuyển sang Dark Arena triệu hồi Râu Đen!
                        _G.CyborgFistInserted = true
                        fistCyborgClickAttempts = 0
                    else
                        return
                    end
                end
            end

            local pedPart = findPedestalPart({ "DarkbeardArena", "Dark Arena" }, DARKBEARD_ALTAR_POS, 900)
            local pedPos = (pedPart and pedPart.Position) or DARKBEARD_ALTAR_POS
            setSpecialStatus("☠️ Đang mang Fist of Darkness tới Dark Arena triệu hồi Râu Đen (Darkbeard)...")
            if touchPedestalWithTool(pedPart, pedPos, tool) then
                task.wait(0.45)
                local stillFist = scanHeldSpecialItems(true).fist
                if (not stillFist) or findSpecialBossEntity("Darkbeard") then
                    itemFailCount.fist = 0
                    summonedBossWatch["Darkbeard"] = os.clock() + 360
                    notify("☠️ ĐÃ TRIỆU HỒI DARKBEARD!", "Đã dùng Fist of Darkness — đang tự động đánh Boss Râu Đen!", 8)
                else
                    itemFailCount.fist = (itemFailCount.fist or 0) + 1
                    if itemFailCount.fist >= 5 then
                        itemFailCount.fist = 0
                        itemRetryBlockedUntil.fist = os.clock() + 20
                    end
                end
            end
            return
        end

        if id == "sweet_chalice" then
            setSpecialStatus("🍰 Đang mang Sweet Chalice tới drip_mama (Cake Land) kiểm tra & triệu hồi Dough King...")
            local npc, part = findNpcModelByKeywords({ "drip_mama", "cake" })
            local targetPos = (part and part.Position) or DRIP_MAMA_POS
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - targetPos).Magnitude > 16 then
                toTarget(CFrame.new(targetPos + Vector3.new(0, 2.5, 3.5)))
                return
            end
            stopFarmMovement()
            local _, spawnerRes = safeCommF("CakePrinceSpawner", true)
            local spNorm = type(spawnerRes) == "string" and (type(RuntimeEnv.HAOTOOL_STRIP_VI_FN) == "function" and RuntimeEnv.HAOTOOL_STRIP_VI_FN(spawnerRes) or string.lower(spawnerRes)) or ""
            local spRemNum = tonumber(spNorm:match("(%d+)"))
            local portalReady = spNorm:find("open the portal", 1, true) ~= nil
                or spNorm:find("do you want", 1, true) ~= nil
                or spNorm:find("mo cong", 1, true) ~= nil
                or spNorm:find("ngay bay gio", 1, true) ~= nil
                or (spRemNum ~= nil and spRemNum <= 0)
            if portalReady then
                pcall(function()
                    RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 8
                    equipSpecialTool(tool)
                    task.wait(0.2)
                    if tool and tool.Parent == Player.Character then
                        safeCommF("CakePrinceSpawner")
                        interactNpcDialogueKeywords(npc, part)
                        task.wait(0.5)
                    end
                end)
                RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
            end
            local stillSweet = scanHeldSpecialItems(true).sweet_chalice
            if (not stillSweet) or findSpecialBossEntity("Dough King") then
                itemFailCount.sweet_chalice = 0
                summonedBossWatch["Dough King"] = os.clock() + 360
                notify("🍰 ĐÃ TRIỆU HỒI DOUGH KING!", "Đã dùng Sweet Chalice triệu hồi Dough King — đang vào Gương Không Gian đánh!", 8)
            else
                itemRetryBlockedUntil.sweet_chalice = os.clock() + 35
                local infoStr = type(spawnerRes) == "string" and ("\n" .. spawnerRes) or ""
                notifyThrottled("sweet_wait", "🍰 Chờ đủ 500 quái Cake Land", "Chưa đủ 500 kill Cake Land để mở Dough King — giữ an toàn Sweet Chalice, sẽ kiểm tra lại sau 35s." .. infoStr, 6, 40)
            end
            return
        end

        if id == "gods_chalice" then
            local pedPart = findPedestalPart({ "Boat Castle", "Castle on the Sea", "FloatingTurtle" }, INDRA_ALTAR_POS, 900)
            local pedPos = (pedPart and pedPart.Position) or INDRA_ALTAR_POS
            setSpecialStatus("🏆 Đang mang God's Chalice tới bệ thờ Castle on the Sea triệu hồi rip_indra...")
            if touchPedestalWithTool(pedPart, pedPos, tool) then
                task.wait(0.45)
                local stillChalice = scanHeldSpecialItems(true).gods_chalice
                if (not stillChalice) or findSpecialBossEntity("rip_indra True Form") then
                    itemFailCount.gods_chalice = 0
                    summonedBossWatch["rip_indra True Form"] = os.clock() + 360
                    notify("🏆 ĐÃ TRIỆU HỒI RIP_INDRA!", "Đã đặt God's Chalice thành công — đang bay đánh rip_indra True Form!", 8)
                else
                    itemFailCount.gods_chalice = (itemFailCount.gods_chalice or 0) + 1
                    if itemFailCount.gods_chalice >= 3 then
                        itemFailCount.gods_chalice = 0
                        itemRetryBlockedUntil.gods_chalice = os.clock() + 45
                        notifyThrottled("indra_haki", "🏆 Chưa bật đủ 3 màu Haki huyền thoại", "Chén Thánh chưa được tiêu thụ (cần kích hoạt 3 nút Haki Snow White / Pure Red / Winter Sky ở Castle on the Sea). Sẽ thử lại sau 45s.", 7, 50)
                    end
                end
            end
            return
        end

        if id == "water_key" then
            setSpecialStatus("🔑 Đang mang Water Key tới Daigrock (Forgotten Island) mở khóa Võ Người Cá V2 (Sharkman Karate)...")
            local npc, part = findNpcModelByKeywords({ "daigrock", "sharkman" })
            local targetPos = (part and part.Position) or DAIGROCK_POS
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - targetPos).Magnitude > 14 then
                toTarget(CFrame.new(targetPos + Vector3.new(0, 2.5, 3.5)))
                return
            end
            stopFarmMovement()
            equipSpecialTool(tool)
            safeCommF("BuySharkmanKarate", true)
            interactNpcDialogueKeywords(npc, part)
            task.wait(0.45)
            local stillKey = scanHeldSpecialItems(true).water_key
            if not stillKey then
                itemFailCount.water_key = 0
                local boughtNow = tryAutoBuyFightingStyleOnce("BuySharkmanKarate")
                setSpecialStatus("🔑 Đã nộp Water Key cho Daigrock — Mở khóa vĩnh viễn Võ Người Cá V2 (Sharkman Karate)!")
                notify(
                    "🔑 ĐÃ NỘP WATER KEY!",
                    boughtNow and "Đã nộp Chìa Khóa Nước cho Daigrock & tự kiểm tra mua Võ Người Cá V2 (Sharkman Karate)!"
                        or "Đã nộp Chìa Khóa Nước cho Daigrock mở khóa vĩnh viễn Võ Sharkman Karate!",
                    9
                )
            else
                itemFailCount.water_key = (itemFailCount.water_key or 0) + 1
                if itemFailCount.water_key >= 4 then
                    itemFailCount.water_key = 0
                    itemRetryBlockedUntil.water_key = os.clock() + 25
                end
            end
            return
        end

        if id == "library_key" then
            setSpecialStatus("🗝️ Đang mang Library Key tới cửa Thư viện Ice Castle mở khóa Võ Chân V2 (Death Step)...")
            local doorParts = findNearbyInteractiveParts({ "IceCastle", "Ice Castle" }, LIBRARY_DOOR_POS, 48, { "door", "library", "lock", "key", "gate" })
            if touchInteractiveZoneWithTool(doorParts, LIBRARY_DOOR_POS, tool) then
                task.wait(0.45)
                local stillKey = scanHeldSpecialItems(true).library_key
                if not stillKey then
                    itemFailCount.library_key = 0
                    -- Vào gặp Phoeyu trong thư viện kiểm tra & tự mua Death Step V2 nếu chưa sở hữu!
                    toTarget(CFrame.new(PHOEYU_LIBRARY_POS + Vector3.new(0, 2, 2)))
                    task.wait(0.25)
                    local boughtNow = tryAutoBuyFightingStyleOnce("BuyDeathStep")
                    setSpecialStatus("🗝️ Đã mở cửa Thư viện Ice Castle — Mở khóa vĩnh viễn phòng Võ Chân V2 (Death Step)!")
                    notify(
                        "🗝️ ĐÃ MỞ THƯ VIỆN DEATH STEP!",
                        boughtNow and "Đã dùng Library Key mở phòng Phoeyu & tự kiểm tra mua Võ Chân V2 (Death Step)!"
                            or "Đã dùng Library Key mở khóa vĩnh viễn phòng Phoeyu (Death Step)!",
                        9
                    )
                else
                    itemFailCount.library_key = (itemFailCount.library_key or 0) + 1
                    if itemFailCount.library_key >= 5 then
                        itemFailCount.library_key = 0
                        itemRetryBlockedUntil.library_key = os.clock() + 20
                    end
                end
            end
            return
        end

        if id == "hidden_key" then
            setSpecialStatus("🔥 Đang mang Hidden Key tới rương bí mật Ice Castle mở khóa Kiếm Rengoku...")
            local chestParts = findNearbyInteractiveParts({ "IceCastle", "Ice Castle" }, RENGOKU_CHEST_POS, 38, { "chest", "rengoku", "key", "box", "secret", "door" })
            if touchInteractiveZoneWithTool(chestParts, RENGOKU_CHEST_POS, tool) then
                task.wait(0.45)
                local stillKey = scanHeldSpecialItems(true).hidden_key
                if not stillKey then
                    itemFailCount.hidden_key = 0
                    setSpecialStatus("🔥 Đã mở rương bí mật Ice Castle — Nhận thành công Kiếm Rengoku!")
                    notify("🔥 ĐÃ MỞ RƯƠNG RENGOKU!", "Đã dùng Hidden Key mở rương bí mật sau cầu thang Ice Castle nhận Kiếm Rengoku!", 9)
                else
                    itemFailCount.hidden_key = (itemFailCount.hidden_key or 0) + 1
                    if itemFailCount.hidden_key >= 5 then
                        itemFailCount.hidden_key = 0
                        itemRetryBlockedUntil.hidden_key = os.clock() + 20
                    end
                end
            end
            return
        end

        if id == "core_brain" then
            setSpecialStatus("🧠 Đang mang Core Brain tới máy Order (Hot & Cold) mở cầu thang bí mật Tộc Cyborg...")
            local det, btnPart = findOrderMachineDetectorAndPart()
            local targetPos = (btnPart and btnPart.Position) or HOT_COLD_ORDER_POS
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if (not det) or (hrp and (hrp.Position - targetPos).Magnitude > 14) then
                toTarget(CFrame.new(targetPos + Vector3.new(0, 2, 0)))
                return
            end
            stopFarmMovement()
            equipSpecialTool(tool)
            local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
                or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
                or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)
            if type(clickFn) == "function" then
                pcall(function() clickFn(det) end)
            end
            task.wait(0.6)
            local stillCore = scanHeldSpecialItems(true).core_brain
            if not stillCore then
                _G.CyborgFistInserted = true
                itemFailCount.core_brain = 0
                setSpecialStatus("🧠 Đã nạp Core Brain — Cửa bí mật Tộc Cyborg tại Hot & Cold đã mở vĩnh viễn!")
                notify("🧠 ĐÃ NẠP CORE BRAIN!", "Cầu thang bí mật Tộc Cyborg đã mở vĩnh viễn — có thể mua Tộc Cyborg với 2.500 Fragments!", 10)
            else
                itemFailCount.core_brain = (itemFailCount.core_brain or 0) + 1
                if itemFailCount.core_brain >= 4 then
                    itemFailCount.core_brain = 0
                    itemRetryBlockedUntil.core_brain = os.clock() + 25
                end
            end
            return
        end

        if id == "red_key" then
            setSpecialStatus("🔴 Đang mang Red Key tới đền Cake Scientist (Cake Land) mở khóa Raid Dough...")
            local doorParts = findNearbyInteractiveParts({ "CakeLoaf", "CakeLand", "Sea of Treats", "Treats" }, RED_KEY_DOOR_POS, 50, { "door", "red", "key", "lock", "cake", "dough" })
            if touchInteractiveZoneWithTool(doorParts, RED_KEY_DOOR_POS, tool) then
                safeCommF("CakeScientist", "Check")
                task.wait(0.45)
                local stillKey = scanHeldSpecialItems(true).red_key
                if not stillKey then
                    itemFailCount.red_key = 0
                    setSpecialStatus("🔴 Đã mở cửa Cake Scientist — Mở khóa vĩnh viễn Raid Dough (Mochi)!")
                    notify("🔴 ĐÃ MỞ RAID DOUGH!", "Đã dùng Red Key mở cửa đền Cake Scientist mở khóa vĩnh viễn Đột kích Dough!", 9)
                else
                    itemFailCount.red_key = (itemFailCount.red_key or 0) + 1
                    if itemFailCount.red_key >= 5 then
                        itemFailCount.red_key = 0
                        itemRetryBlockedUntil.red_key = os.clock() + 25
                    end
                end
            end
            return
        end

        if id == "holy_torch" then
            for i = 1, 5 do
                local tPart = findTushitaTorchPartByIdx(i)
                local alreadyLit = false
                if tPart then
                    local fx = tPart:FindFirstChild("Particles") or tPart:FindFirstChildWhichIsA("Fire", true) or tPart:FindFirstChildWhichIsA("PointLight", true)
                    if fx and ((fx:IsA("ParticleEmitter") and fx.Enabled) or (fx:IsA("Fire") and fx.Enabled) or (fx:IsA("PointLight") and fx.Enabled)) then
                        alreadyLit = true
                    end
                end
                if not alreadyLit then
                    setSpecialStatus(string.format("✨ Đang cầm Holy Torch thắp Đuốc Thánh %d/5 (Floating Turtle -> Tushita)...", i))
                    touchInteractiveZoneWithTool(tPart and { tPart } or {}, TUSHITA_TORCH_POSITIONS[i], tool)
                    task.wait(0.25)
                    return
                end
            end
            itemRetryBlockedUntil.holy_torch = os.clock() + 10
            if type(RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE) == "function" then
                RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE("Longma", true)
            end
            setSpecialStatus("✨ Đã thắp đủ 5 Đuốc Thánh Tushita! Phòng Boss Longma đã mở!")
            notify("✨ ĐÃ THẮP 5 ĐUỐC TUSHITA!", "Đã thắp sáng toàn bộ 5 Đuốc Thánh trên Floating Turtle — cửa Boss Longma đã mở!", 9)
            return
        end

        if id == "hellfire_torch" then
            setSpecialStatus("👻 Đang mang Hellfire Torch tới Experimic (Thuyền Ma) kiểm tra đổi Tộc Quỷ (Ghoul)...")
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - CURSED_SHIP_EXPERIMIC_POS).Magnitude > 14 then
                toTarget(CFrame.new(CURSED_SHIP_EXPERIMIC_POS + Vector3.new(0, 2, 3)))
                return
            end
            stopFarmMovement()
            equipSpecialTool(tool)
            local okE, ectoVal = safeCommF("Ectoplasm", "Check")
            local ecto = (okE and type(ectoVal) == "number") and ectoVal or 0
            if ecto < 100 then
                itemRetryBlockedUntil.hellfire_torch = os.clock() + 40
                setSpecialStatus(string.format("👻 Đang có Hellfire Torch nhưng mới có %d/100 Ectoplasm để đổi Tộc Quỷ.", ecto))
                notifyThrottled("torch_ecto", "👻 Thiếu Ectoplasm", string.format("Đang cầm Hellfire Torch nhưng mới có %d/100 Ectoplasm — hãy cày đủ 100 Ectoplasm trên Thuyền Ma để đổi Tộc Ghoul!", ecto), 7, 45)
                return
            end
            safeCommF("Ectoplasm", "BuyCheck", 4)
            safeCommF("Ectoplasm", "Change", 4)
            task.wait(0.55)
            if getSpecialRaceName() == "Ghoul" or (not scanHeldSpecialItems(true).hellfire_torch) then
                itemFailCount.hellfire_torch = 0
                setSpecialStatus("👻 Đã nộp Hellfire Torch + 100 Ectoplasm — Đổi thành công Tộc Quỷ (Ghoul)!")
                notify("👻 ĐÃ ĐỔI TỘC QUỶ (GHOUL)!", "Đã nộp Hellfire Torch tại Experimic thành công!", 9)
            else
                itemRetryBlockedUntil.hellfire_torch = os.clock() + 30
            end
            return
        end

        if id == "relic" then
            setSpecialStatus("⚡ Đang mang Relic tới cửa phòng Shanks (Jungle Biển 1) mở khóa Boss Saber Expert...")
            local doorParts = findNearbyInteractiveParts({ "Jungle" }, SHANKS_RELIC_DOOR_POS, 35, { "door", "relic", "lock", "key", "hole" })
            if touchInteractiveZoneWithTool(doorParts, SHANKS_RELIC_DOOR_POS, tool) then
                task.wait(0.45)
                local stillRelic = scanHeldSpecialItems(true).relic
                if not stillRelic then
                    itemFailCount.relic = 0
                    setSpecialStatus("⚡ Đã mở cửa phòng Shanks bằng Relic — Có thể vào đánh Saber Expert!")
                    notify("⚡ ĐÃ MỞ CỬA PHÒNG SHANKS!", "Đã dùng Relic mở khóa phòng Boss Saber Expert tại Jungle!", 9)
                else
                    itemFailCount.relic = (itemFailCount.relic or 0) + 1
                    if itemFailCount.relic >= 5 then
                        itemFailCount.relic = 0
                        itemRetryBlockedUntil.relic = os.clock() + 25
                    end
                end
            end
            return
        end
    end

    local SpecialItems = {}

    SpecialItems.GetPriorityMode = function()
        local mode = resolveActiveSpecialTask()
        return mode
    end

    SpecialItems.GetHeldSummary = function()
        local held = scanHeldSpecialItems(false)
        local names = {}
        for _, id in ipairs(ITEM_ORDER_ALL) do
            if held[id] then
                table.insert(names, ITEM_DEFS[id].Label)
            end
        end
        local bossNote = ""
        if WorldSea == 3 and findSpecialBossEntity("Soul Reaper") then
            bossNote = " • ⚔️ Boss Soul Reaper đang xuất hiện!"
        end
        if #names > 0 then
            return "Đang giữ: " .. table.concat(names, ", ") .. bossNote
        end
        return "Đang giữ: Chưa có vật phẩm mở Boss / Mở Võ trong túi" .. bossNote
    end

    SpecialItems.GetStatus = function()
        local heldLine = SpecialItems.GetHeldSummary()
        if specialStatusText and specialStatusText ~= "" and not specialStatusText:find("Chưa có vật phẩm", 1, true) then
            return heldLine .. "\n" .. specialStatusText
        end
        return heldLine
    end

    SpecialItems.ClearBackoff = function()
        table.clear(itemRetryBlockedUntil)
        table.clear(itemFailCount)
    end

    SpecialItems.RunOneShot = function(kind)
        SpecialItems.ClearBackoff()
        local held = scanHeldSpecialItems(true)

        if kind == "hallow" then
            if WorldSea ~= 3 then
                notify("👻 Hallow Essence", "Triệu hồi & đánh Soul Reaper chỉ hoạt động tại Biển 3 (Haunted Castle).", 5)
                return
            end
            if (not held.hallow) and (not findSpecialBossEntity("Soul Reaper")) then
                notify("👻 Chưa có Hallow Essence", "Không tìm thấy Tinh Chất Linh Thiêng (Hallow Essence) trong túi và Boss Soul Reaper chưa xuất hiện.", 6)
                return
            end
            activeOneShotKind = "hallow"
            activeOneShotUntil = os.clock() + 240
            RuntimeEnv._modeCacheAt = 0
            notify("👻 Bắt đầu xử lý Hallow Essence", held.hallow and "Đang bay tới Bệ thờ Haunted Castle triệu hồi & đánh Boss Soul Reaper!" or "Phát hiện Boss Soul Reaper đang có mặt — đang bay tới đánh ngay!", 6)
            return
        end

        if kind == "fire" then
            if WorldSea ~= 3 then
                notify("🔥 Fire Essence", "Nộp Tinh Chất Lửa cho Uzoth mở Dragon Talon chỉ hoạt động tại Biển 3 (Hydra Island).", 5)
                return
            end
            if not held.fire then
                notify("🔥 Chưa có Fire Essence", "Không tìm thấy Tinh Chất Lửa (Fire Essence) trong túi. Hãy quay Xương tại Death King trước!", 6)
                return
            end
            activeOneShotKind = "fire"
            activeOneShotUntil = os.clock() + 180
            RuntimeEnv._modeCacheAt = 0
            notify("🔥 Bắt đầu nộp Fire Essence", "Đang bay thẳng tới Uzoth (Hydra Island — Dragon Dojo) để mở khóa vĩnh viễn Võ Dragon Talon!", 6)
            return
        end

        -- kind == "any": tự phát hiện bất kỳ vật phẩm mở Boss / Mở Võ nào đang có ở Biển hiện tại
        local pickedLabel = nil
        for _, id in ipairs(ITEM_ORDER_ALL) do
            if held[id] and ITEM_DEFS[id].Sea == WorldSea then
                pickedLabel = ITEM_DEFS[id].Label
                break
            end
        end
        if (not pickedLabel) and WorldSea == 3 and findSpecialBossEntity("Soul Reaper") then
            pickedLabel = "⚔️ Boss Soul Reaper đang xuất hiện"
        end
        if not pickedLabel then
            notify("⚡ Kiểm tra vật phẩm Boss / Võ", "Không có vật phẩm mở Boss / Mở Võ phù hợp tại Biển " .. tostring(WorldSea) .. " trong túi hiện tại.", 5)
            return
        end
        activeOneShotKind = "any"
        activeOneShotUntil = os.clock() + 240
        RuntimeEnv._modeCacheAt = 0
        notify("⚡ Tự động dùng vật phẩm ngay", "Phát hiện: " .. pickedLabel .. "\nĐang tự động bay tới điểm kích hoạt!", 6)
    end

    SpecialItems.StopOneShot = function()
        activeOneShotKind = nil
        activeOneShotUntil = 0
        RuntimeEnv._modeCacheAt = 0
    end

    SpecialItems.PauseCurrentItems = function()
        activeOneShotKind = nil
        activeOneShotUntil = 0
        table.clear(summonedBossWatch)
        local held = scanHeldSpecialItems(true)
        local untilAt = os.clock() + 300
        for id in pairs(held) do
            itemRetryBlockedUntil[id] = untilAt
        end
        RuntimeEnv._modeCacheAt = 0
    end

    RuntimeEnv.HAOTOOL_SPECIAL_ITEMS = SpecialItems

    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local mode, taskType, targetKey, payload = resolveActiveSpecialTask()
            local canRun = mode ~= nil and modeCanMove(mode)
            task.wait(canRun and (_G.MultiAccMode and 0.13 or 0.1) or 1.8)
            if canRun then
                runFeature("Auto Vật Phẩm Boss/Võ", function()
                    if taskType == "item" then
                        stepSpecialItem(targetKey, payload)
                    elseif taskType == "boss" then
                        local stillAlive = fightSpecialBoss(targetKey, payload)
                        if not stillAlive then
                            summonedBossWatch[targetKey] = nil
                            clearFarmTarget()
                            stopFarmMovement()
                            if activeOneShotKind == "hallow" or activeOneShotKind == "any" then
                                activeOneShotKind = nil
                            end
                            setSpecialStatus("✅ Đã hạ gục Boss " .. tostring(targetKey) .. "!")
                            notify("🏆 HẠ GỤC BOSS!", "Đã tiêu diệt thành công Boss " .. tostring(targetKey) .. "!", 7)
                        end
                    end
                end)
            elseif activeOneShotKind and not mode then
                activeOneShotKind = nil
            end
        end
    end)
end

-- ====== LOOP 6D: Tổ Hợp Săn Đa Mục Tiêu Khi Hop Server Kiếm Trái (Tộc Quỷ Ghoul / Boss Server / Pirate Raid / Boss Map) ======
do
    local CURSED_SHIP_ENTRANCE = Vector3.new(923.213, 126.976, 32852.832)
    local CURSED_CAPTAIN_POS = Vector3.new(917, 181, 33422)
    local EXPERIMIC_POS = Vector3.new(904.6, 181.1, 33315.4)
    local CURSED_SHIP_MOB_SPOTS = {
        Vector3.new(919.4, 129.6, 33436.0),
        Vector3.new(1036.0, 181.4, 33315.7),
        Vector3.new(1212.0, 150.8, 33059.2),
        Vector3.new(919.5, 43.5, 32780.0),
    }
    local CURSED_SHIP_MOBS = { "Ship Steward", "Ship Officer", "Ship Deckhand", "Ship Engineer" }
    local CASTLE_SEA_POS = Vector3.new(-5540, 314, -2800)
    local ELITE_CAT_POS = Vector3.new(-5419, 314, -2801)
    local ELITE_NAMES = { "Diablo", "Deandre", "Urban" }

    local SERVER_BOSS_DEFS_BY_SEA = {
        [1] = {
            { Name = "Greybeard", Pos = Vector3.new(-5023, 28, 4287) },
        },
        [2] = {
            { Name = "Darkbeard", Pos = Vector3.new(3876, 28, -3820) },
            { Name = "Cursed Captain", Pos = CURSED_CAPTAIN_POS, CursedShip = true },
            { Name = "Order", Pos = Vector3.new(-6221, 20, -5045), WorkspaceOnly = true },
        },
        [3] = {
            { Name = "rip_indra True Form", Pos = Vector3.new(-5359, 424, -2735) },
            { Name = "rip_indra", Pos = Vector3.new(-5359, 424, -2735) },
            { Name = "Dough King", Pos = Vector3.new(-2021, 45, -12028) },
            { Name = "Cake Prince", Pos = Vector3.new(-2021, 45, -12028) },
            { Name = "Soul Reaper", Pos = Vector3.new(-9516, 316, 6691) },
            { Name = "Tyrant of the Skies", Pos = Vector3.new(-16547, 120, -173) },
        },
    }

    local ignoredHopBosses = {}
    local lastPortalUseAt = 0
    local lastEctoCheckAt = 0
    local cachedEctoplasm = 0
    local ectoMobSpotIdx = 1
    local experimicFails = 0
    local forceEctoFarmUntil = 0
    local pirateRaidHoldUntil = 0
    local lastEliteQuestAt = 0
    local lastEliteAbandonAt = 0
    local trackedBossKey = nil
    local arrivedNearSpawnAt = 0
    local bossLastHp = nil
    local bossLastHpDropAt = 0
    local bossHasTakenDamage = false
    local bossCloseCombatSince = 0
    local lastTaskScanAt = 0
    local cachedTaskKind = nil
    local cachedTaskPayload = nil
    local cursedShipPeekedThisServer = false
    local lastHopHuntJobId = tostring(game.JobId or "")

    local function getCurrentRaceName()
        local data = getPlayerData()
        local raceVal = data and data:FindFirstChild("Race")
        return (raceVal and tostring(raceVal.Value)) or ""
    end

    local function findHellfireTorchTool()
        local char = Player.Character
        local bp = Player:FindFirstChildOfClass("Backpack")
        for _, cont in ipairs({ char, bp }) do
            if cont then
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") then
                        local low = string.lower(tostring(item.Name or ""))
                        if low:find("hellfire", 1, true) or low:find("ngọn đuốc", 1, true) or low:find("ngon duoc", 1, true) then
                            return item
                        end
                    end
                end
            end
        end
        return nil
    end

    local function getEctoplasmCount(force)
        local now = os.clock()
        if (not force) and (now - lastEctoCheckAt) < 4.5 then
            return cachedEctoplasm
        end
        lastEctoCheckAt = now
        local okE, resE = safeCommF("Ectoplasm", "Check")
        if okE and type(resE) == "number" then
            cachedEctoplasm = math.max(0, math.floor(resE))
            return cachedEctoplasm
        end
        local okI, inv = safeCommF("getInventory")
        if okI and type(inv) == "table" then
            for _, entry in pairs(inv) do
                if type(entry) == "table" then
                    local nm = string.lower(tostring(entry.Name or entry.name or ""))
                    if nm:find("ectoplasm", 1, true) then
                        cachedEctoplasm = math.max(0, tonumber(entry.Count) or 0)
                        return cachedEctoplasm
                    end
                end
            end
        end
        return cachedEctoplasm
    end

    local function isAliveModelNow(mob)
        if not mob or not mob.Parent then return false end
        local hum = mob:FindFirstChildOfClass("Humanoid")
        local root = mob:FindFirstChild("HumanoidRootPart")
        if not hum or hum.Health <= 0 or not root then return false end
        local okSt, st = pcall(function() return hum:GetState() end)
        if okSt and st == Enum.HumanoidStateType.Dead then return false end
        return true
    end

    local function isBossIgnoredNow(bossName)
        local key = string.lower(tostring(bossName or ""))
        local untilAt = ignoredHopBosses[key]
        return untilAt ~= nil and os.clock() < untilAt
    end

    local function markBossIgnored(bossObj, bossName, duration)
        local key = string.lower(tostring(bossName or ""))
        if key ~= "" then
            ignoredHopBosses[key] = os.clock() + (duration or 120)
        end
        if bossObj and type(RuntimeEnv.HAOTOOL_GHOST_MOBS) == "table" then
            RuntimeEnv.HAOTOOL_GHOST_MOBS[bossObj] = os.clock() + 180
        end
        trackedBossKey = nil
        arrivedNearSpawnAt = 0
        bossLastHp = nil
        bossLastHpDropAt = 0
        bossHasTakenDamage = false
        bossCloseCombatSince = 0
        clearFarmTarget()
    end

    local function findAwakenedBossU30()
        if WorldSea ~= 1 then return nil end
        local ghosts = RuntimeEnv.HAOTOOL_GHOST_MOBS
        local now = os.clock()
        local function isAwakenedCandidate(mob)
            if not mob or not mob.Parent then return false end
            if ghosts and ghosts[mob] and now < ghosts[mob] then return false end
            if isBossIgnoredNow(mob.Name) then return false end
            local low = string.lower(tostring(mob.Name or ""))
            if low:find("awakened", 1, true) then return true end
            local okA, v = pcall(function()
                return mob:GetAttribute("Awakened") or mob:GetAttribute("IsAwakened") or mob:GetAttribute("AwakenedBoss")
            end)
            return okA and v == true
        end
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveModelNow(mob) and isAwakenedCandidate(mob) then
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

    local function findPirateRaidMobSea3()
        if WorldSea ~= 3 then return nil end
        local best, bestDist = nil, 1350
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveModelNow(mob) then
                    local root = mob:FindFirstChild("HumanoidRootPart")
                    local d = root and (root.Position - CASTLE_SEA_POS).Magnitude or math.huge
                    if d <= bestDist then
                        bestDist = d
                        best = mob
                    end
                end
            end
        end
        if best then return best end
        for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
            if obj:IsA("Model") then
                local root = obj:FindFirstChild("HumanoidRootPart")
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if root and (not hum or hum.Health > 0) then
                    local d = (root.Position - CASTLE_SEA_POS).Magnitude
                    if d <= 1350 then
                        return obj
                    end
                end
            end
        end
        return nil
    end

    local function findEliteBossSea3()
        if WorldSea ~= 3 or getPlayerLevel() < 1500 then return nil, nil end
        for _, eName in ipairs(ELITE_NAMES) do
            if not isBossIgnoredNow(eName) then
                local b = findBoss(eName, true)
                if b then return b, eName end
            end
        end
        return nil, nil
    end

    local function resolveActiveHopTask(forceRefresh)
        if _G.ServerHopNoFruit ~= true then
            cachedTaskKind, cachedTaskPayload = nil, nil
            return nil, nil
        end
        local now = os.clock()
        if (not forceRefresh) and (now - lastTaskScanAt) < 0.35 then
            return cachedTaskKind, cachedTaskPayload
        end
        lastTaskScanAt = now

        -- Ưu tiên 1: Đổi Tộc Quỷ (Ghoul) khi đang cầm Hellfire Torch tại Biển 2
        if _G.FruitHopAutoBuyGhoul == true and WorldSea == 2 and getPlayerLevel() >= 1000
            and getCurrentRaceName() ~= "Ghoul" and findHellfireTorchTool() ~= nil then
            cachedTaskKind, cachedTaskPayload = "ghoul_unlock", { Label = "Mở khóa Tộc Quỷ (Ghoul)" }
            return cachedTaskKind, cachedTaskPayload
        end

        -- Ưu tiên 2: Săn Boss Tộc Quỷ (Cursed Captain — Biển 2)
        if _G.FruitHopGhoulBoss == true and WorldSea == 2 and not isBossIgnoredNow("Cursed Captain") then
            local cc = findBoss("Cursed Captain", true)
            if cc then
                cachedTaskKind, cachedTaskPayload = "boss", {
                    Mob = cc,
                    Name = "Cursed Captain",
                    Pos = CURSED_CAPTAIN_POS,
                    CursedShip = true,
                    IsGhoulBoss = true,
                }
                return cachedTaskKind, cachedTaskPayload
            end
        end

        -- Ưu tiên 3: Boss Server / Boss Raid Hiếm & Elite Boss
        if _G.FruitHopServerBoss == true then
            local defs = SERVER_BOSS_DEFS_BY_SEA[WorldSea] or {}
            for _, def in ipairs(defs) do
                if not isBossIgnoredNow(def.Name) then
                    local b = findBoss(def.Name, def.WorkspaceOnly ~= true)
                    if b then
                        cachedTaskKind, cachedTaskPayload = "boss", {
                            Mob = b,
                            Name = def.Name,
                            Pos = def.Pos,
                            CursedShip = def.CursedShip == true,
                            IsGhoulBoss = def.Name == "Cursed Captain",
                        }
                        return cachedTaskKind, cachedTaskPayload
                    end
                end
            end
            if WorldSea == 1 then
                local aw = findAwakenedBossU30()
                if aw then
                    cachedTaskKind, cachedTaskPayload = "boss", {
                        Mob = aw,
                        Name = tostring(aw.Name),
                        Pos = nil,
                    }
                    return cachedTaskKind, cachedTaskPayload
                end
            elseif WorldSea == 3 then
                local eliteMob, eliteName = findEliteBossSea3()
                if eliteMob then
                    cachedTaskKind, cachedTaskPayload = "boss", {
                        Mob = eliteMob,
                        Name = eliteName,
                        Pos = nil,
                        IsElite = true,
                    }
                    return cachedTaskKind, cachedTaskPayload
                end
            end
        end

        -- Ưu tiên 4: Hải Tặc Lâu Đài (Pirate Raid — Biển 3 thưởng Trái)
        if _G.FruitHopPirateRaid == true and WorldSea == 3 then
            local pmob = findPirateRaidMobSea3()
            if pmob then
                pirateRaidHoldUntil = now + 8.0
                cachedTaskKind, cachedTaskPayload = "pirate_raid", { Mob = pmob }
                return cachedTaskKind, cachedTaskPayload
            elseif now < pirateRaidHoldUntil then
                cachedTaskKind, cachedTaskPayload = "pirate_raid", { Mob = nil }
                return cachedTaskKind, cachedTaskPayload
            end
        end

        -- Ưu tiên 5: Quét Boss Đảo Thường đang sống (tùy chọn — luôn bỏ qua phòng Boss chưa mở khóa như Longma / Don Swan!)
        if _G.FruitHopAllMapBoss == true then
            local bossTable = WorldSea == 1 and BossesSea1 or (WorldSea == 2 and BossesSea2 or BossesSea3)
            local myLvl = getPlayerLevel()
            local unlockFn = RuntimeEnv.HAOTOOL_IS_BOSS_UNLOCKED_FN
            for _, entry in ipairs(bossTable) do
                local bName = entry.Name
                local isUnlocked = (type(unlockFn) ~= "function") or unlockFn(bName, true)
                if bName ~= "Order" and isUnlocked and (not isBossIgnoredNow(bName)) and myLvl >= math.max(1, (entry.Level or 1) - 150) then
                    local liveOnly = (bName == "Don Swan")
                    local b = findBoss(bName, not liveOnly)
                    if b then
                        cachedTaskKind, cachedTaskPayload = "boss", {
                            Mob = b,
                            Name = bName,
                            Pos = entry.Position,
                            CursedShip = (bName == "Cursed Captain"),
                            IsGhoulBoss = (bName == "Cursed Captain"),
                        }
                        return cachedTaskKind, cachedTaskPayload
                    end
                end
            end
        end

        cachedTaskKind, cachedTaskPayload = nil, nil
        return nil, nil
    end

    local function ensureInsideCursedShip(earlyStopFn)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        if hrp.Position.Z > 25000 then return true end
        clearFarmTarget()
        toTarget(CFrame.new(CURSED_SHIP_ENTRANCE), earlyStopFn or function()
            return not _G.ServerHopNoFruit
        end)
        local hrp2 = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        return hrp2 ~= nil and hrp2.Position.Z > 25000
    end

    local function tryUseBossPortal(targetPos, isCursedShip)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp or not targetPos then return false end
        if isCursedShip then return false end
        local now = os.clock()
        if (now - lastPortalUseAt) < 3.2 then return false end
        if WorldSea == 1 then
            if targetPos.X > 55000 and hrp.Position.X < 50000 then
                lastPortalUseAt = now
                safeCommF("requestEntrance", Vector3.new(61163.852, 11.680, 1819.785))
                task.wait(0.5)
                return true
            elseif targetPos.Y > 4500 and hrp.Position.Y < 4200 then
                lastPortalUseAt = now
                safeCommF("requestEntrance", Vector3.new(-7894.618, 5547.142, -380.291))
                task.wait(0.5)
                return true
            end
        elseif WorldSea == 3 then
            if (hrp.Position - targetPos).Magnitude > 2600 then
                if (targetPos - Vector3.new(5749, 612, -276)).Magnitude < 1600 then
                    lastPortalUseAt = now
                    safeCommF("requestEntrance", Vector3.new(5749, 612, -276))
                    task.wait(0.45)
                    return true
                elseif (targetPos - CASTLE_SEA_POS).Magnitude < 1500 then
                    lastPortalUseAt = now
                    safeCommF("requestEntrance", Vector3.new(-5075.509, 314.515, -3150.022))
                    task.wait(0.45)
                    return true
                end
            end
        end
        return false
    end

    local function stepGhoulUnlock()
        local torch = findHellfireTorchTool()
        if not torch or getCurrentRaceName() == "Ghoul" then
            if getCurrentRaceName() == "Ghoul" then
                notify("👻 ĐÃ ĐỔI TỘC QUỶ (GHOUL)!", "Mở khóa & chuyển thành công sang Tộc Quỷ (Ghoul)! Tiếp tục săn Trái.", 9)
            end
            return
        end

        if not ensureInsideCursedShip() then
            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "👻 Đang vào Thuyền Ma (Cursed Ship) để đổi Tộc Quỷ (Ghoul)..."
            return
        end

        local ecto = getEctoplasmCount(false)
        local needFarmEcto = (ecto < 100) or (os.clock() < forceEctoFarmUntil)

        if not needFarmEcto then
            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = string.format("🧬 Đã có Hellfire Torch & %d/100 Ectoplasm — đang tới Experimic đổi Tộc Quỷ...", ecto)
            local expPos = EXPERIMIC_POS
            local npcs = workspace:FindFirstChild("NPCs")
            if npcs then
                for _, npc in ipairs(npcs:GetChildren()) do
                    if string.lower(npc.Name):find("experimic", 1, true) then
                        local p = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart", true)
                        if p then expPos = p.Position end
                        break
                    end
                end
            end
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hrp and (hrp.Position - expPos).Magnitude > 14 then
                toTarget(CFrame.new(expPos + Vector3.new(0, 2.5, 3.5)), function()
                    return (not _G.ServerHopNoFruit) or (not _G.FruitHopAutoBuyGhoul)
                end)
                return
            end
            stopFarmMovement()
            if hum and torch.Parent ~= char then
                pcall(function() hum:EquipTool(torch) end)
                task.wait(0.25)
            end
            safeCommF("Ectoplasm", "Check")
            safeCommF("Ectoplasm", "BuyCheck", 4)
            safeCommF("Ectoplasm", "Change", 4)
            task.wait(0.55)
            if getCurrentRaceName() == "Ghoul" then
                experimicFails = 0
                if hum then pcall(function() hum:UnequipTools() end) end
                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "✅ Đã mở khóa & đổi thành công Tộc Quỷ (Ghoul)!"
                notify("👻 ĐÃ ĐỔI TỘC QUỶ (GHOUL)!", "Đã nộp Hellfire Torch + 100 Ectoplasm tại Experimic — nhân vật đã chuyển sang Tộc Ghoul!", 10)
                return
            end
            experimicFails = experimicFails + 1
            if experimicFails >= 3 then
                experimicFails = 0
                getEctoplasmCount(true)
                forceEctoFarmUntil = os.clock() + 35
            end
            return
        end

        -- Cày bù Ectoplasm trên Thuyền Ma (Ship Steward / Officer / Deckhand / Engineer)
        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = string.format("🧬 Đã có Hellfire Torch — đang cày Ectoplasm mở Tộc Quỷ (%d/100)...", ecto)
        local targetMob = nil
        local bestDist = math.huge
        local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveModelNow(mob) then
                    local r = mob:FindFirstChild("HumanoidRootPart")
                    if r and r.Position.Z > 25000 then
                        for _, mName in ipairs(CURSED_SHIP_MOBS) do
                            if mobNameMatches(mob.Name, mName) then
                                local d = myRoot and (r.Position - myRoot.Position).Magnitude or 0
                                if d < bestDist then
                                    bestDist = d
                                    targetMob = mob
                                end
                                break
                            end
                        end
                    end
                end
            end
        end
        if targetMob then
            engageTarget(targetMob, targetMob.Name, _G.SelectWeapon or "Melee", false)
        else
            ectoMobSpotIdx = (ectoMobSpotIdx % #CURSED_SHIP_MOB_SPOTS) + 1
            toTarget(CFrame.new(CURSED_SHIP_MOB_SPOTS[ectoMobSpotIdx]), function()
                return (not _G.ServerHopNoFruit) or (not _G.FruitHopAutoBuyGhoul)
            end)
        end
    end

    local function ensureEliteQuestIfNeeded()
        local now = os.clock()
        local qText = string.lower(tostring(getActiveQuestText() or ""))
        local hasEliteQ = qText ~= "" and (qText:find("diablo", 1, true) or qText:find("deandre", 1, true)
            or qText:find("urban", 1, true) or qText:find("elite", 1, true)
            or qText:find("tinh nhuệ", 1, true) or qText:find("tinh nhue", 1, true) or qText:find("tinh anh", 1, true))
        if hasEliteQ then return true end
        if (qText ~= "" or hasClassicQuestGuiVisible()) and (now - lastEliteAbandonAt) >= 4 then
            lastEliteAbandonAt = now
            abandonQuest()
            acceptedQuestSignature = nil
            task.wait(0.3)
        end
        local catPos = ELITE_CAT_POS
        local npcs = workspace:FindFirstChild("NPCs")
        if npcs then
            for _, npc in ipairs(npcs:GetChildren()) do
                local ln = string.lower(npc.Name)
                if ln:find("elite hunter", 1, true) or ln:find("thợ săn tinh nhuệ", 1, true) then
                    local p = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart", true)
                    if p then catPos = p.Position end
                    break
                end
            end
        end
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - catPos).Magnitude > 22 then
            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🐱 Đang tới Mèo Elite Hunter nhận nhiệm vụ Boss Elite trước khi đánh..."
            tryUseBossPortal(catPos, false)
            toTarget(CFrame.new(catPos + Vector3.new(0, 2.5, 4.0)), function()
                return not _G.ServerHopNoFruit
            end)
            return false
        end
        if (now - lastEliteQuestAt) >= 2.8 then
            lastEliteQuestAt = now
            safeCommF("EliteHunter")
            task.wait(0.35)
        end
        return true
    end

    local function stepBossPayload(payload)
        if not payload or not payload.Name then return end
        local bossName = payload.Name
        local bKey = string.lower(bossName)
        local now = os.clock()
        if trackedBossKey ~= bKey then
            trackedBossKey = bKey
            arrivedNearSpawnAt = 0
            bossLastHp = nil
            bossLastHpDropAt = now
            bossHasTakenDamage = false
            bossCloseCombatSince = 0
            clearFarmTarget()
        end

        if payload.IsElite then
            if not ensureEliteQuestIfNeeded() then return end
        end

        -- Luôn ưu tiên bản sống thật trong workspace.Enemies trước
        local liveBoss = findBoss(bossName, false)
        local boss = liveBoss or payload.Mob
        if not boss or not boss.Parent then
            trackedBossKey = nil
            arrivedNearSpawnAt = 0
            clearFarmTarget()
            return
        end

        if payload.IsGhoulBoss then
            RuntimeEnv.HAOTOOL_HOP_POST_REWARD_UNTIL = now + 2.2
        end

        if WorldSea == 3 and (mobNameMatches(bossName, "Dough King") or mobNameMatches(bossName, "Cake Prince"))
            and type(RuntimeEnv.HAOTOOL_ENGAGE_DIMENSIONAL_BOSS_FN) == "function" then
            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "👑 Phát hiện " .. bossName .. " — đang vào Gương Không Gian (Dimensional Shift) đánh Boss!"
            RuntimeEnv.HAOTOOL_ENGAGE_DIMENSIONAL_BOSS_FN(boss, function() return not _G.ServerHopNoFruit end)
            return
        end

        local bRoot = boss:FindFirstChild("HumanoidRootPart") or boss.PrimaryPart or boss:FindFirstChildWhichIsA("BasePart")
        local destPos = (bRoot and bRoot.Position) or payload.Pos
        if not destPos then
            local okP, cf = pcall(function() return boss:GetPivot() end)
            if okP and cf then destPos = cf.Position end
        end

        local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local needEnterCursedShip = (payload.CursedShip == true) and (myRoot == nil or myRoot.Position.Z <= 25000)
        local dist = (myRoot and destPos) and (myRoot.Position - destPos).Magnitude or math.huge
        local hoverY = payload.CursedShip and 11 or 16

        if (not liveBoss) or needEnterCursedShip or dist > 320 then
            clearFarmTarget()
            if not destPos then
                markBossIgnored(boss, bossName, 120)
                return
            end
            tryUseBossPortal(destPos, payload.CursedShip == true)
            local icon = payload.IsGhoulBoss and "👻" or "👑"
            if needEnterCursedShip then
                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = string.format("%s Phát hiện %s — đang bay ra Thuyền Ma vào khoang Boss...", icon, bossName)
            else
                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = string.format("%s Phát hiện %s [%dm] — đang bay tới đánh...", icon, bossName, math.floor(dist))
            end
            pcall(function()
                if Player.RequestStreamAroundAsync then
                    task.spawn(function() pcall(Player.RequestStreamAroundAsync, Player, destPos, 1.5) end)
                end
            end)
            if needEnterCursedShip or dist > 140 then
                arrivedNearSpawnAt = 0
                -- toTarget tự bay ra cửa Thuyền Ma (-6508, 89, -132) -> vào khoang trong -> bay thẳng tới phòng Cursed Captain giống AutoFarmBoss!
                toTarget(CFrame.new(destPos + Vector3.new(0, hoverY, 0)), function()
                    if not _G.ServerHopNoFruit then return true end
                    local rNow = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    if payload.CursedShip and (not rNow or rNow.Position.Z <= 25000) then
                        return false
                    end
                    local liveNow = findBoss(bossName, false)
                    if liveNow and rNow then
                        local lr = liveNow:FindFirstChild("HumanoidRootPart")
                        if lr and (rNow.Position - lr.Position).Magnitude <= 220 then
                            return true
                        end
                    end
                    return false
                end)
            else
                local graceSec = payload.CursedShip and 3.5 or 2.2
                if arrivedNearSpawnAt == 0 then
                    arrivedNearSpawnAt = now
                elseif (now - arrivedNearSpawnAt) >= graceSec then
                    -- Đã tới sát bãi > graceSec mà không có Boss sống trong workspace.Enemies (template ảo / phòng khóa) -> bỏ qua ngay!
                    markBossIgnored(boss, bossName, 120)
                    return
                end
                holdWaitHover(destPos + Vector3.new(0, hoverY, 0))
            end
            return
        end

        -- Boss đang sống trong workspace.Enemies & đã ở đúng khoang/khoảng cách chiến đấu
        arrivedNearSpawnAt = 0
        local hum = liveBoss:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            if bossLastHp == nil then
                bossLastHp = hum.Health
                bossLastHpDropAt = now
            elseif hum.Health < bossLastHp - 1 then
                bossLastHp = hum.Health
                bossLastHpDropAt = now
                bossHasTakenDamage = true
                if type(RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE) == "function" then
                    RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE(bossName, true)
                end
            end
            if dist <= 42 then
                if bossCloseCombatSince == 0 then
                    bossCloseCombatSince = now
                end
                if not bossHasTakenDamage then
                    local lockNotif = type(RuntimeEnv.HAOTOOL_HAS_BOSS_LOCK_NOTIF_FN) == "function" and RuntimeEnv.HAOTOOL_HAS_BOSS_LOCK_NOTIF_FN()
                    local closeElapsed = now - bossCloseCombatSince
                    if (lockNotif and closeElapsed >= 1.5) or closeElapsed >= 6.0 then
                        if type(RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE) == "function" then
                            RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE(bossName, false)
                        end
                        markBossIgnored(liveBoss, bossName, 600)
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🔒 Bỏ qua " .. tostring(bossName) .. " (phòng Boss chưa mở khóa / miễn nhiễm sát thương)..."
                        notify("🔒 Bỏ qua Boss " .. tostring(bossName), "Boss không nhận sát thương sau 6s (phòng Boss chưa mở khóa) — tự chuyển mục tiêu tiếp theo!", 6)
                        return
                    end
                elseif (now - bossLastHpDropAt) >= 60 then
                    markBossIgnored(liveBoss, bossName, 120)
                    return
                end
            elseif (now - bossLastHpDropAt) >= 75 then
                markBossIgnored(liveBoss, bossName, 120)
                return
            end
            local hpPct = hum.MaxHealth > 0 and math.floor((hum.Health / hum.MaxHealth) * 100) or 100
            local prefix = payload.IsGhoulBoss and "👻 Đang săn Boss Tộc Quỷ" or (payload.IsElite and "⚔️ Đang hạ Boss Elite" or "👑 Đang hạ Boss Server")
            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = string.format("%s: %s (HP %d%%)", prefix, bossName, hpPct)
        end

        engageTarget(liveBoss, liveBoss.Name, _G.SelectWeapon or "Melee", not payload.IsElite)
    end

    local function stepPirateRaidPayload(payload)
        local now = os.clock()
        RuntimeEnv.HAOTOOL_HOP_POST_REWARD_UNTIL = now + 2.8
        local mob = findPirateRaidMobSea3()
        if mob then
            pirateRaidHoldUntil = now + 8.0
            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🏴‍☠️ Đang dọn Hải Tặc Lâu Đài (Pirate Raid): " .. tostring(mob.Name)
            if mob.Parent == ReplicatedStorage then
                local r = mob:FindFirstChild("HumanoidRootPart")
                if r then
                    tryUseBossPortal(r.Position, false)
                    toTarget(CFrame.new(r.Position + Vector3.new(0, 18, 0)), function()
                        local live = findPirateRaidMobSea3()
                        return (not _G.ServerHopNoFruit) or (live ~= nil and live.Parent ~= ReplicatedStorage)
                    end)
                end
            else
                engageTarget(mob, mob.Name, _G.SelectWeapon or "Melee", false)
            end
        else
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            local waitPos = CASTLE_SEA_POS + Vector3.new(0, 22, 0)
            local rem = math.max(0, math.ceil(pirateRaidHoldUntil - now))
            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = string.format("🏴‍☠️ Đang kiểm tra đợt Hải Tặc Lâu Đài tiếp theo (%ds)...", rem)
            if not hrp or (hrp.Position - waitPos).Magnitude > 140 then
                tryUseBossPortal(waitPos, false)
                toTarget(CFrame.new(waitPos), function()
                    return (not _G.ServerHopNoFruit) or (findPirateRaidMobSea3() ~= nil)
                end)
            else
                holdWaitHover(waitPos)
            end
        end
    end

    local HopHunt = {}
    HopHunt.GetPriorityMode = function()
        local curJob = tostring(game.JobId or "")
        if curJob ~= lastHopHuntJobId then
            lastHopHuntJobId = curJob
            cursedShipPeekedThisServer = false
        end
        local kind = resolveActiveHopTask(false)
        return kind ~= nil and "hop_hunt" or nil
    end
    HopHunt.HasPendingWork = function()
        if _G.ServerHopNoFruit ~= true then return false end
        local kind = resolveActiveHopTask(true)
        return kind ~= nil
    end
    HopHunt.PeekCursedShipIfNeeded = function()
        if _G.ServerHopNoFruit ~= true or WorldSea ~= 2 then return false end
        if _G.FruitHopGhoulBoss ~= true and _G.FruitHopServerBoss ~= true then return false end
        local curJob = tostring(game.JobId or "")
        if curJob ~= lastHopHuntJobId then
            lastHopHuntJobId = curJob
            cursedShipPeekedThisServer = false
        end
        if cursedShipPeekedThisServer or isBossIgnoredNow("Cursed Captain") then return false end
        if findBoss("Cursed Captain", true) ~= nil then
            cursedShipPeekedThisServer = true
            lastTaskScanAt = 0
            RuntimeEnv._modeCacheAt = 0
            return true
        end
        cursedShipPeekedThisServer = true
        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "👻 Đang quét nhanh phòng Thuyền Ma kiểm tra Boss Tộc Quỷ (Cursed Captain)..."
        pcall(function()
            if Player.RequestStreamAroundAsync then
                Player:RequestStreamAroundAsync(CURSED_CAPTAIN_POS, 1.5)
            end
        end)
        task.wait(0.25)
        lastTaskScanAt = 0
        RuntimeEnv._modeCacheAt = 0
        return findBoss("Cursed Captain", true) ~= nil
    end
    HopHunt.Reset = function()
        table.clear(ignoredHopBosses)
        trackedBossKey = nil
        arrivedNearSpawnAt = 0
        pirateRaidHoldUntil = 0
        lastTaskScanAt = 0
        cachedTaskKind, cachedTaskPayload = nil, nil
        cursedShipPeekedThisServer = false
        lastHopHuntJobId = tostring(game.JobId or "")
    end
    RuntimeEnv.HAOTOOL_HOP_HUNT = HopHunt

    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local canRun = (_G.ServerHopNoFruit == true) and modeCanMove("hop_hunt")
            task.wait(canRun and 0.08 or 0.65)
            if canRun then
                runFeature("Hop Server Săn Đa Mục Tiêu", function()
                    local kind, payload = resolveActiveHopTask(true)
                    if kind == "ghoul_unlock" then
                        stepGhoulUnlock()
                    elseif kind == "boss" then
                        stepBossPayload(payload)
                    elseif kind == "pirate_raid" then
                        stepPirateRaidPayload(payload)
                    else
                        clearFarmTarget()
                    end
                end)
            end
        end
    end)
end

-- ====== LOOP 7: Auto Fruit Finder, Collector & Fast Server Hopper ======
local announcedFruits = setmetatable({}, {__mode = "k"})
local fruitFailCounts = setmetatable({}, {__mode = "k"})
task.spawn(function()
    local fruitHopScanStart = os.clock()
    local lastHopAttemptAt = 0
    local pickedThisServer = 0
    local lastLoop7JobId = tostring(game.JobId or "")
    local PRECIOUS_KEEP_KEYWORDS = {
        "fist of darkness", "nắm đấm bóng tối", "nam dam bong toi",
        "god's chalice", "sweet chalice", "chén thánh", "chen thanh", "cốc thánh", "coc thanh", "chén ngọt", "chen ngot",
        "core brain", "lõi não", "loi nao",
        "hallow essence", "fire essence",
        "library key", "chìa khóa thư viện", "chia khoa thu vien",
        "water key", "chìa khóa nước", "chia khoa nuoc",
        "hidden key", "chìa khóa ẩn", "chia khoa an",
        "red key", "chìa khóa đỏ", "chia khoa do",
        "holy torch", "đuốc thánh", "duoc thanh",
        "relic", "thánh tích", "thanh tich",
        "special microchip", "vi mạch đặc biệt", "vi mach dac biet", "chip đặc biệt", "chip dac biet",
    }

    RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = _G.ServerHopNoFruit
        and "🔍 Đã vào Server mới — đang quét Trái, Nhà Máy & Boss Server..."
        or "Chưa bật Hop Server Nhặt Trái."
    RuntimeEnv.HAOTOOL_RESET_FRUIT_HOP_TIMER = function()
        fruitHopScanStart = os.clock()
        lastHopAttemptAt = 0
    end

    local function findPreciousHeldItem()
        local char = Player.Character
        local bp = Player:FindFirstChildOfClass("Backpack")
        local data = getPlayerData()
        local raceVal = data and data:FindFirstChild("Race")
        local isGhoulNow = (raceVal and tostring(raceVal.Value) == "Ghoul") == true
        for _, cont in ipairs({ char, bp }) do
            if cont then
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") then
                        local low = string.lower(tostring(item.Name or ""))
                        for _, kw in ipairs(PRECIOUS_KEEP_KEYWORDS) do
                            if low:find(kw, 1, true) then
                                return tostring(item.Name)
                            end
                        end
                        if (not isGhoulNow) and (low:find("hellfire", 1, true) or low:find("ngọn đuốc", 1, true) or low:find("ngon duoc", 1, true)) then
                            return tostring(item.Name)
                        end
                    end
                end
            end
        end
        return nil
    end

    local function getFruitDistPos(fruit)
        local handle = getFruitHandle(fruit)
        if handle and handle:IsDescendantOf(workspace) then
            return handle.Position, false
        end
        if type(RuntimeEnv.HAOTOOL_GET_FRUIT_POS) == "function" then
            local pos, _, isStreamed = RuntimeEnv.HAOTOOL_GET_FRUIT_POS(fruit)
            if pos then return pos, isStreamed == true end
        end
        return nil, false
    end

    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local shouldCollect = (_G.AutoCollectFruit == true) or (_G.ServerHopNoFruit == true)
        local shouldStore = (_G.AutoStoreFruit == true) or (_G.ServerHopNoFruit == true)
        local fruitActive = _G.AutoFruitFinder or shouldCollect
        task.wait(fruitActive and 0.45 or 1.4)

        if not shouldCollect then
            activeFruitTarget = nil
        end
        if not _G.ServerHopNoFruit then
            fruitHopScanStart = os.clock()
        end

        if fruitActive then
            runFeature("Theo dõi & Hop Trái", function()
                local curJobId = tostring(game.JobId or "")
                if curJobId ~= lastLoop7JobId then
                    lastLoop7JobId = curJobId
                    pickedThisServer = 0
                    fruitHopScanStart = os.clock()
                    lastHopAttemptAt = 0
                    table.clear(announcedFruits)
                    table.clear(fruitFailCounts)
                    if RuntimeEnv.HAOTOOL_HOP_HUNT and RuntimeEnv.HAOTOOL_HOP_HUNT.Reset then
                        RuntimeEnv.HAOTOOL_HOP_HUNT.Reset()
                    end
                end

                local rawFruits = getSpawnedFruits(false)
                local verifyFn = RuntimeEnv.HAOTOOL_VERIFY_FRUIT_CANDIDATE
                local fruits = {}
                for _, fruit in ipairs(rawFruits) do
                    local handleNow = getFruitHandle(fruit)
                    if handleNow and handleNow:IsDescendantOf(workspace) then
                        table.insert(fruits, fruit)
                    elseif type(verifyFn) == "function" then
                        if verifyFn(fruit) then
                            table.insert(fruits, fruit)
                        end
                    else
                        table.insert(fruits, fruit)
                    end
                end
                local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                lastFruitStatus = #fruits > 0 and ("Tìm thấy " .. #fruits .. " trái") or "Không có trái trên bản đồ"

                if _G.AutoFruitFinder or _G.ServerHopNoFruit then
                    for _, fruit in ipairs(fruits) do
                        local handleNow = getFruitHandle(fruit)
                        if not announcedFruits[fruit] and handleNow and handleNow:IsDescendantOf(workspace) then
                            announcedFruits[fruit] = true
                            local pos = handleNow.Position
                            local distance = (rootPart and pos) and math.floor((pos - rootPart.Position).Magnitude) or 0
                            notify("🍎 Phát hiện trái", fruit.Name .. " [" .. distance .. "m]", 6)
                        end
                    end
                end

                if shouldCollect then
                    local fruit = findNearestFruit()
                    if activeFruitTarget ~= fruit then
                        activeFruitTarget = fruit
                        RuntimeEnv._modeCacheAt = 0
                    end
                    local fruitPos, isStreamed = fruit and getFruitDistPos(fruit) or nil, false
                    if fruit and fruitPos and modeCanMove("fruit") then
                        fruitHopScanStart = os.clock()
                        local fruitDisplayName = tostring(fruit.Name)
                        local isPickedFn = RuntimeEnv.HAOTOOL_IS_FRUIT_PICKED_OR_GONE
                        local heldBefore = (FruitStorage and FruitStorage.CountHeldFruits and FruitStorage.CountHeldFruits()) or 0
                        local distNow = rootPart and math.floor((fruitPos - rootPart.Position).Magnitude) or 0

                        lastFruitStatus = "Đang nhặt " .. fruitDisplayName
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = string.format(
                            "🍎 Phát hiện %s [%dm%s] — đang bay nhặt...",
                            fruitDisplayName,
                            distNow,
                            isStreamed and " · đảo xa" or ""
                        )

                        local arrived = moveToFruitSafely(fruit, false, function(status)
                            lastFruitStatus = status
                            if _G.ServerHopNoFruit then
                                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🍎 " .. tostring(status)
                            end
                        end)

                        local goneNow = (type(isPickedFn) == "function" and isPickedFn(fruit))
                            or (not fruit.Parent)
                            or (ignoredFruits[fruit] == true)
                        if (not goneNow) and arrived then
                            task.wait(0.08)
                            goneNow = (type(isPickedFn) == "function" and isPickedFn(fruit))
                                or (not fruit.Parent)
                                or (ignoredFruits[fruit] == true)
                            if not goneNow then
                                touchFruit(fruit)
                                goneNow = (type(isPickedFn) == "function" and isPickedFn(fruit))
                                    or (not fruit.Parent)
                                    or (ignoredFruits[fruit] == true)
                            end
                        end

                        local charNow = Player.Character
                        local bpNow = Player:FindFirstChildOfClass("Backpack")
                        local heldAfter = (FruitStorage and FruitStorage.CountHeldFruits and FruitStorage.CountHeldFruits()) or 0
                        local genuinelyInBag = (charNow and fruit:IsDescendantOf(charNow))
                            or (bpNow and fruit:IsDescendantOf(bpNow))
                            or (heldAfter > heldBefore)

                        if genuinelyInBag then
                            activeFruitTarget = nil
                            RuntimeEnv._modeCacheAt = 0
                            pickedThisServer = pickedThisServer + 1
                            lastFruitStatus = "Đã nhặt " .. fruitDisplayName
                            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "📦 Đã nhặt " .. fruitDisplayName .. " — đang cất vào Kho..."
                            notify("🍎 Đã nhặt Trái", fruitDisplayName, 4)
                            if dismissFruitPromptDialog then dismissFruitPromptDialog() end
                            if shouldStore and FruitStorage and FruitStorage.FlushBeforeHop then
                                FruitStorage.FlushBeforeHop()
                                local postStatus = (FruitStorage.GetStatus and FruitStorage.GetStatus()) or ("Đã nhặt & xử lý kho: " .. fruitDisplayName)
                                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "✅ " .. tostring(postStatus) .. " (tổng phòng này: " .. pickedThisServer .. ")"
                                local hasChipAfterPick = (WorldSea ~= 1 and getPlayerLevel() >= 1100
                                    and type(RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN) == "function"
                                    and RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN())
                                if RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true or (hasChipAfterPick and _G.AutoRaidOnDupFruit == true) then
                                    if hasChipAfterPick and _G.AutoRaidOnDupFruit == true and (not _G.AutoRaid) and (not _G.AutoFarmFragment) then
                                        RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = true
                                        RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ARMED_AT = os.clock()
                                        RuntimeEnv._modeCacheAt = 0
                                    end
                                    RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Đã đổi " .. fruitDisplayName .. " lấy Chip Raid — đang tự vào Phòng Lab chạy Raid (Đảo 1 → 5)!"
                                    fruitHopScanStart = os.clock()
                                    return
                                end
                            elseif shouldStore and FruitStorage and FruitStorage.StoreNow then
                                task.delay(0.45, function()
                                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
                                    if dismissFruitPromptDialog then dismissFruitPromptDialog() end
                                    FruitStorage.StoreNow(false)
                                end)
                            end
                            fruitHopScanStart = os.clock()
                        elseif goneNow then
                            activeFruitTarget = nil
                            RuntimeEnv._modeCacheAt = 0
                            lastFruitStatus = "Trái đã biến mất hoặc người khác nhặt: " .. fruitDisplayName
                            if _G.ServerHopNoFruit then
                                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🔍 " .. fruitDisplayName .. " không còn trên đảo — đang kiểm tra trái tiếp theo..."
                            end
                        else
                            local fails = (fruitFailCounts[fruit] or 0) + 1
                            fruitFailCounts[fruit] = fails
                            if fails >= 3 then
                                ignoredFruits[fruit] = true
                                activeFruitTarget = nil
                                RuntimeEnv._modeCacheAt = 0
                                lastFruitStatus = "Bỏ qua trái không nhặt được: " .. fruitDisplayName
                            else
                                lastFruitStatus = "Đang thử nhặt lại " .. fruitDisplayName .. " (" .. fails .. "/3)"
                            end
                        end
                        return
                    elseif not fruit then
                        if activeFruitTarget ~= nil then
                            activeFruitTarget = nil
                            RuntimeEnv._modeCacheAt = 0
                        end
                    end
                end

                -- Pha Hop Server Nhặt Trái khi bản đồ không còn Trái nào
                if _G.ServerHopNoFruit == true and #fruits == 0 and #getSpawnedFruits(false) == 0 then
                    local raidLaunchingNow = type(RuntimeEnv.HAOTOOL_IS_RAID_LAUNCHING_FN) == "function" and RuntimeEnv.HAOTOOL_IS_RAID_LAUNCHING_FN() or false
                    if (type(isInRaid) == "function" and isInRaid()) or RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true or raidLaunchingNow then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Đang tự chạy Đột kích (Raid) — xong Đảo 5 sẽ tự tiếp tục Hop Server!"
                        fruitHopScanStart = os.clock()
                        return
                    end
                    if (_G.AutoRaid or _G.AutoFarmFragment or _G.AutoRaidOnDupFruit)
                        and WorldSea ~= 1 and getPlayerLevel() >= 1100
                        and type(RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN) == "function"
                        and RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN() then
                        if _G.AutoRaidOnDupFruit == true and (not _G.AutoRaid) and (not _G.AutoFarmFragment) then
                            RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = true
                            RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ARMED_AT = os.clock()
                            RuntimeEnv._modeCacheAt = 0
                        end
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Đã có Chip Raid — đang tự vào Phòng Lab chạy Raid (Đảo 1 → 5) rồi mới Hop Server!"
                        fruitHopScanStart = os.clock()
                        return
                    end
                    if RuntimeEnv.HAOTOOL_SPECIAL_ITEMS and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetPriorityMode
                        and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetPriorityMode() ~= nil then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🗝️ " .. tostring(RuntimeEnv.HAOTOOL_SPECIAL_ITEM_STATUS or "Đang tự dùng Chìa khóa / Vật phẩm rơi ra trước khi Hop...")
                        fruitHopScanStart = os.clock()
                        return
                    end
                    -- Biển 2: Ghé Thuyền Ma 0.5s 1 lần/phòng để stream & phát hiện Boss Tộc Quỷ (Cursed Captain) nếu đang có mặt!
                    if WorldSea == 2 and RuntimeEnv.HAOTOOL_HOP_HUNT and RuntimeEnv.HAOTOOL_HOP_HUNT.PeekCursedShipIfNeeded then
                        if RuntimeEnv.HAOTOOL_HOP_HUNT.PeekCursedShipIfNeeded() then
                            fruitHopScanStart = os.clock()
                            return
                        end
                    end
                    -- Tạm hoãn Hop nếu Nhà Máy, Boss Tộc Quỷ, Boss Server hoặc Pirate Raid đang hoạt động trong phòng
                    if (WorldSea == 2 and _G.FruitHopFactory == true and isFactoryCoreActive())
                        or (RuntimeEnv.HAOTOOL_HOP_HUNT and RuntimeEnv.HAOTOOL_HOP_HUNT.HasPendingWork and RuntimeEnv.HAOTOOL_HOP_HUNT.HasPendingWork()) then
                        fruitHopScanStart = os.clock()
                        return
                    end
                    if os.clock() < (RuntimeEnv.HAOTOOL_HOP_POST_REWARD_UNTIL or 0) then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🎁 Đang chờ nhận & cất Trái / Vật phẩm thưởng sau khi hạ Boss / Nhà Máy..."
                        if FruitStorage and FruitStorage.FlushBeforeHop and FruitStorage.CountHeldFruits and FruitStorage.CountHeldFruits() > 0 then
                            FruitStorage.FlushBeforeHop()
                        end
                        fruitHopScanStart = os.clock()
                        return
                    end
                    local precious = findPreciousHeldItem()
                    if precious then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚠️ Đang giữ " .. precious .. " — tạm dừng Hop để không mất vật phẩm quý!"
                        return
                    end

                    local hopDelay = math.clamp(tonumber(_G.FruitHopDelay) or 4, 2, 15)
                    local elapsed = os.clock() - fruitHopScanStart
                    if elapsed < hopDelay then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = string.format(
                            "🔍 Đang quét Trái · Nhà Máy · Boss Server (%.1fs/%ds) · Đã nhặt: %d",
                            elapsed,
                            hopDelay,
                            pickedThisServer
                        )
                        return
                    end

                    if (os.clock() - lastHopAttemptAt) < 4.5 then
                        return
                    end

                    if FruitStorage and FruitStorage.FlushBeforeHop then
                        if FruitStorage.CountHeldFruits and FruitStorage.CountHeldFruits() > 0 then
                            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "📦 Đang cất Trái an toàn vào Kho trước khi Hop..."
                        end
                        FruitStorage.FlushBeforeHop()
                    end

                    -- Nếu bật kèm Auto Random Trái và đã hồi 2 giờ -> quay & cất trước khi rời phòng
                    if _G.AutoGachaFruit == true and not _G.ChristmasAutoGacha and FruitStorage and FruitStorage.RollGacha
                        and FruitStorage.GetNextGachaWait and FruitStorage.GetNextGachaWait() <= 0 then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🎲 Đang Random Trái (Gacha) trước khi Hop Server..."
                        FruitStorage.RollGacha(false)
                        if FruitStorage.FlushBeforeHop then
                            FruitStorage.FlushBeforeHop()
                        end
                    end

                    -- Nếu bật Random Kẹo & đủ 250 Kẹo -> quay Vòng Quay Lễ Hội Mùa Đông trước khi Hop
                    if _G.ChristmasAutoGacha == true and EventModule
                        and EventModule.IsWinterGachaReady and EventModule.IsWinterGachaReady() then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🍬 Đang quay Festive Gacha (250 Kẹo) trước khi Hop..."
                        EventModule.RollWinterGachaIfReady()
                        if FruitStorage and FruitStorage.FlushBeforeHop then
                            FruitStorage.FlushBeforeHop()
                        end
                    end

                    -- Kiểm tra lần cuối trước khi rời server
                    if not _G.ServerHopNoFruit or #getSpawnedFruits(false) > 0 then
                        return
                    end
                    local hasChipPreHop = WorldSea ~= 1 and getPlayerLevel() >= 1100
                        and (_G.AutoRaid or _G.AutoFarmFragment or _G.AutoRaidOnDupFruit)
                        and type(RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN) == "function"
                        and RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN()
                    if hasChipPreHop and _G.AutoRaidOnDupFruit == true and (not _G.AutoRaid) and (not _G.AutoFarmFragment) then
                        RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = true
                        RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ARMED_AT = os.clock()
                        RuntimeEnv._modeCacheAt = 0
                    end
                    if (WorldSea == 2 and _G.FruitHopFactory == true and isFactoryCoreActive())
                        or hasChipPreHop
                        or RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true
                        or (RuntimeEnv.HAOTOOL_SPECIAL_ITEMS and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetPriorityMode and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetPriorityMode() ~= nil)
                        or (RuntimeEnv.HAOTOOL_HOP_HUNT and RuntimeEnv.HAOTOOL_HOP_HUNT.HasPendingWork and RuntimeEnv.HAOTOOL_HOP_HUNT.HasPendingWork())
                        or findPreciousHeldItem() ~= nil then
                        if hasChipPreHop or RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true then
                            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Đã có Chip Raid từ Trái trùng — đang tự vào Phòng Lab chạy Raid (Đảo 1 → 5) rồi mới Hop!"
                        end
                        fruitHopScanStart = os.clock()
                        return
                    end

                    lastHopAttemptAt = os.clock()
                    local preferLow = (_G.FruitHopPreferLow == true)
                    RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = preferLow
                        and "🔄 Không còn Trái — đang Hop sang Server ít người..."
                        or "🔄 Không còn Trái — đang Hop sang Server mới tìm Trái..."
                    notify("🍎 Hop Server Săn Trái", RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS, 4)
                    local okHop, hopRes = serverHop(preferLow, _G.LowServerMaxPlayers)
                    if not okHop then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚠️ Đổi phòng tạm lỗi (" .. tostring(hopRes) .. ") — tự thử lại sau 4.5s..."
                    end
                end
            end)
        end
    end
end)
-- ====== LOOP 8: Auto Raid / Farm Fragment / Tự Chạy Raid Khi Đổi Trái Trùng ======
task.spawn(function()
    local wasInRaid = false
    local raidEmptySince = 0
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local movementMode = getActiveMovementMode()
        local dupRaid = (RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true) and (WorldSea == 2 or WorldSea == 3)
        local wantsStart = (_G.AutoFarmFragment and movementMode == "fragment")
            or ((_G.AutoRaid or dupRaid) and (movementMode == nil or movementMode == "raid"))
        local wantsCombat = ((_G.AutoRaidFarm or dupRaid) and (movementMode == "raid" or movementMode == nil))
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
                    local finishedDupRaid = (RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true)
                    if finishedDupRaid then
                        RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = false
                        RuntimeEnv._modeCacheAt = 0
                    end
                    clearFarmTarget()
                    stopFarmMovement()
                    RuntimeEnv.HAOTOOL_RAID_STATUS = finishedDupRaid
                        and "Hoàn thành Đột kích Trái trùng — đang kiểm tra tiếp..."
                        or "Hoàn thành Đột kích — đang chuẩn bị lượt kế tiếp..."
                    if finishedDupRaid then
                        RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "🎉 Đã hoàn thành Raid Trái trùng (+Fragments) — tiếp tục săn Trái & Hop Server!"
                        notify("🎉 Hoàn thành Raid Trái trùng!", "Đã dọn xong Đột kích (Đảo 1 → 5) từ Chip Trái trùng — tự quay lại Farm / Hop Server!", 6)
                    end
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
                    -- Nếu trong Balo vẫn còn trái trùng chờ đổi Chip tiếp theo -> tự đổi & chạy tiếp ngay!
                    if finishedDupRaid and _G.AutoBuyChipOnDupFruit == true
                        and FruitStorage and FruitStorage.ExchangeHeldDuplicatesNow then
                        pcall(function() FruitStorage.ExchangeHeldDuplicatesNow(false) end)
                    end
                    return
                end

                if not inRaidNow then
                    raidEmptySince = 0
                    if dupRaid and (not _G.AutoRaid) and (not _G.AutoFarmFragment) then
                        local launching = type(RuntimeEnv.HAOTOOL_IS_RAID_LAUNCHING_FN) == "function" and RuntimeEnv.HAOTOOL_IS_RAID_LAUNCHING_FN() or false
                        local hasChip = type(RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN) == "function" and RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN() or false
                        local armedElapsed = os.clock() - (RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ARMED_AT or os.clock())
                        if (((not hasChip) and armedElapsed >= 5.0) and (not launching)) or (armedElapsed > 120 and not launching) then
                            RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = false
                            RuntimeEnv._modeCacheAt = 0
                            return
                        end
                    end
                    if wantsStart then
                        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang chuẩn bị chip & vào Raid " .. tostring(_G.RaidChip or "")
                        if dupRaid then
                            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Raid Trái trùng: " .. RuntimeEnv.HAOTOOL_RAID_STATUS
                        end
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
                        if dupRaid then
                            RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Raid Trái trùng: " .. RuntimeEnv.HAOTOOL_RAID_STATUS
                        end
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
                            if dupRaid then
                                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Raid Trái trùng: " .. RuntimeEnv.HAOTOOL_RAID_STATUS
                            end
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
