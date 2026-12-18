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
    if questGui and questGui.Visible then
        local parts = {}
        for _, item in ipairs(questGui:GetDescendants()) do
            if (item:IsA("TextLabel") or item:IsA("TextButton")) and item.Text ~= "" then
                table.insert(parts, string.lower(item.Text))
            end
        end
        local joined = table.concat(parts, " ")
        if joined ~= "" then return joined end
    end

    -- Dự phòng cho bảng Quest React mới (Update 27–30) khi Main.Quest ẩn
    local playerGui = Player:FindFirstChild("PlayerGui")
    if not playerGui then return "" end
    local found = {}
    for _, gui in ipairs(playerGui:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled then
            local gLow = string.lower(gui.Name)
            if not gLow:find("haotool", 1, true) and not gLow:find("chat", 1, true)
                and not gLow:find("topbar", 1, true) and not gLow:find("touchgui", 1, true)
                and not gLow:find("backpack", 1, true) then
                for _, desc in ipairs(gui:GetDescendants()) do
                    if desc:IsA("TextLabel") and desc.Visible then
                        local t = tostring(desc.Text or "")
                        if #t >= 4 and #t <= 140 and t:match("%d+%s*/%s*%d+") then
                            local lt = string.lower(t)
                            if lt:find("ánh bại", 1, true) or lt:find("defeat", 1, true)
                                or lt:find("diablo", 1, true) or lt:find("deandre", 1, true)
                                or lt:find("urban", 1, true) or lt:find("elite", 1, true) then
                                table.insert(found, lt)
                            end
                        end
                    end
                end
            end
        end
    end
    return table.concat(found, " ")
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
        if not arrivedTiki then
            lastSubmergedTravel = 0
            return false
        end
        task.wait(0.35)

        -- Nếu thấy NPC Submarine Worker trực tiếp trong workspace.NPCs -> lại sát NPC trước khi gọi remote/thoại
        local npcsFolder = workspace:FindFirstChild("NPCs")
        local subNpc, subPart = nil, nil
        if npcsFolder then
            for _, npc in ipairs(npcsFolder:GetChildren()) do
                if string.lower(npc.Name):find("submarine worker", 1, true) then
                    subNpc = npc
                    subPart = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart", true)
                    break
                end
            end
        end
        if subPart then
            local curR = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if curR and (curR.Position - subPart.Position).Magnitude > 14 then
                toTarget(CFrame.new(subPart.Position + Vector3.new(0, 2.5, 3.5)))
                task.wait(0.25)
            end
        end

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
            -- Chờ thực sự xuống tới Đảo Ngầm (Y <= -1000) mới cho phép tiếp tục; sau 2.5s chưa xuống thì thử kích hoạt thêm ProximityPrompt trên Submarine Worker
            local promptTried = false
            local deadline = os.clock() + 7.5
            while os.clock() < deadline and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                local c = Player.Character
                local r = c and c:FindFirstChild("HumanoidRootPart")
                if r and r.Position.Y <= -1000 then
                    task.wait(0.4)
                    return true
                end
                if (not promptTried) and (deadline - os.clock()) <= 5.0 then
                    promptTried = true
                    pcall(function() submarineRemote:InvokeServer("TravelToSubmergedIsland") end)
                    if subNpc and fireproximityprompt then
                        local pp = subNpc:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if pp then pcall(fireproximityprompt, pp) end
                    end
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
    local function isAnyQuestFarmActive()
        return _G.AutoFarmLevel == true
            or _G.AutoFarmFruitMastery == true
            or _G.AutoFightingStyleQuest == true
            or _G.AutoSwordQuest == true
    end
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
                if not isAnyQuestFarmActive() then return false end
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
            if not isAnyQuestFarmActive() then return false end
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
    if not isAnyQuestFarmActive() then return false end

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
        if not isAnyQuestFarmActive() then return false end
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

local isFruitObject
local ignoredFruits = setmetatable({}, {__mode = "k"})
local getSpawnedFruits, findNearestFruit, touchFruit, moveToFruitSafely
do
local streamedEmptyFruits = setmetatable({}, {__mode = "k"})
local hadRealHandleFruits = setmetatable({}, {__mode = "k"})
local lastFruitCacheJobId = ""

local function syncFruitJobCache()
    local jid = tostring(game.JobId or "")
    if jid ~= lastFruitCacheJobId then
        lastFruitCacheJobId = jid
        table.clear(streamedEmptyFruits)
        table.clear(hadRealHandleFruits)
        table.clear(ignoredFruits)
    end
end

local EXCLUDED_FRUIT_CONTAINERS = {
    "Map", "Characters", "Enemies", "NPCs", "_WorldOrigin", "Effects", "Boats", "SeaBeasts",
}

local function isAllowedFruitContainer(obj)
    if not obj or not obj.Parent or not obj:IsDescendantOf(workspace) then return false end
    if Players:GetPlayerFromCharacter(obj) ~= nil then return false end
    for _, folderName in ipairs(EXCLUDED_FRUIT_CONTAINERS) do
        local badFolder = workspace:FindFirstChild(folderName)
        if badFolder and obj:IsDescendantOf(badFolder) then
            return false
        end
    end
    local p = obj.Parent
    if p == workspace then return true end
    for _, okName in ipairs({"Fruit", "Fruits", "SpawnedFruits"}) do
        local f = workspace:FindFirstChild(okName)
        if f and obj:IsDescendantOf(f) then
            return true
        end
    end
    return false
end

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

local function getFruitPositionSafe(obj)
    syncFruitJobCache()
    if not obj or not obj.Parent or not obj:IsDescendantOf(workspace) then
        return nil, nil, false
    end
    if not isAllowedFruitContainer(obj) then
        return nil, nil, false
    end
    local h = getFruitHandle(obj)
    if h and h:IsDescendantOf(workspace) then
        hadRealHandleFruits[obj] = true
        return h.Position, h, false
    end
    if hadRealHandleFruits[obj] then
        -- Đã từng có Handle thật rồi mất Handle (đã bị nhặt / biến mất trên đảo trước!) -> tuyệt đối không coi là trái ở đảo xa!
        streamedEmptyFruits[obj] = true
        ignoredFruits[obj] = true
        return nil, nil, false
    end
    if streamedEmptyFruits[obj] or not obj:IsA("Model") then
        return nil, nil, false
    end
    if obj:FindFirstChildOfClass("Humanoid") or obj.Parent:FindFirstChildOfClass("Humanoid") then
        return nil, nil, false
    end
    local lowerName = string.lower(obj.Name)
    for _, bad in ipairs(FRUIT_IGNORE_KEYWORDS) do
        if lowerName:find(bad, 1, true) then
            return nil, nil, false
        end
    end
    local trimmed = lowerName:gsub("^%s+", ""):gsub("%s+$", "")
    local isFruitModelName = (trimmed == "fruit")
        or (trimmed:sub(-5) == "fruit")
        or (string.find(trimmed, "trái", 1, true) ~= nil)
    if not isFruitModelName then
        return nil, nil, false
    end
    local okP, cf = pcall(function() return obj:GetPivot() end)
    if okP and typeof(cf) == "CFrame" then
        local pos = cf.Position
        if pos.Magnitude > 5 and pos.Y > -500 and pos.Y < 10000 then
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - pos).Magnitude <= 550 then
                -- Trong bán kính 550 studs Roblox đã stream đầy đủ mà Model vẫn rỗng 0 part -> vỏ trái cũ đã despawn/nhặt mất!
                streamedEmptyFruits[obj] = true
                ignoredFruits[obj] = true
                return nil, nil, false
            end
            return pos, nil, true
        end
    end
    return nil, nil, false
end
RuntimeEnv.HAOTOOL_GET_FRUIT_POS = getFruitPositionSafe

isFruitObject = function(obj)
    syncFruitJobCache()
    if not isAllowedFruitContainer(obj) then return false end
    if not (obj:IsA("Tool") or obj:IsA("Model")) then return false end
    -- Loại trừ trái đang cầm trên tay người chơi khác hoặc NPC có Humanoid
    if obj:FindFirstChildOfClass("Humanoid") or obj.Parent:FindFirstChildOfClass("Humanoid") then return false end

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
    if not handle or not handle:IsDescendantOf(workspace) then
        local sPos, _, isStreamed = getFruitPositionSafe(obj)
        if isStreamed and sPos then
            return true
        end
        return false
    end
    if handle.Size.Magnitude > 38 then return false end
    if not hasVisibleFruitPart(obj, handle) then return false end

    -- Tool rơi trực tiếp trong workspace (hoặc có EatRemote) là trái thật
    if obj:IsA("Tool") or hasEatRemote then
        hadRealHandleFruits[obj] = true
        return true
    end
    -- Model trái spawn tự nhiên của Blox Fruits bắt buộc có Handle/Fruit + TouchTransmitter hoặc ProximityPrompt (loại trừ VFX chiêu thức!)
    local hasCorePart = (obj:FindFirstChild("Handle") ~= nil) or (obj:FindFirstChild("Fruit") ~= nil)
    local hasInteraction = (obj:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil)
        or (obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil)
    if hasCorePart and hasInteraction then
        hadRealHandleFruits[obj] = true
        return true
    end
    return false
end

local function verifyStreamedFruitCandidate(obj)
    syncFruitJobCache()
    if not obj or not obj.Parent or not obj:IsDescendantOf(workspace) then return false end
    if ignoredFruits[obj] or streamedEmptyFruits[obj] then return false end
    local h = getFruitHandle(obj)
    if h and h:IsDescendantOf(workspace) then
        hadRealHandleFruits[obj] = true
        return isFruitObject(obj)
    end
    local pos, _, isStreamed = getFruitPositionSafe(obj)
    if not (isStreamed and pos) then return false end
    if type(Player.RequestStreamAroundAsync) == "function" then
        pcall(function() Player:RequestStreamAroundAsync(pos, 1.5) end)
        task.wait(0.18)
        if not obj.Parent or not obj:IsDescendantOf(workspace) then return false end
        h = getFruitHandle(obj)
        if h and h:IsDescendantOf(workspace) then
            hadRealHandleFruits[obj] = true
            return isFruitObject(obj)
        end
        if #obj:GetChildren() == 0 then
            streamedEmptyFruits[obj] = true
            ignoredFruits[obj] = true
            return false
        end
    end
    return isFruitObject(obj)
end
RuntimeEnv.HAOTOOL_VERIFY_FRUIT_CANDIDATE = verifyStreamedFruitCandidate

getSpawnedFruits = function(includeIgnored)
    syncFruitJobCache()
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

findNearestFruit = function()
    local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    local closest, closestDistance = nil, math.huge
    for _, fruit in ipairs(getSpawnedFruits(false)) do
        local handle = getFruitHandle(fruit)
        local pos = (handle and handle.Position) or (getFruitPositionSafe(fruit))
        if pos then
            local distance = rootPart and (pos - rootPart.Position).Magnitude or 0
            if distance < closestDistance then
                closest, closestDistance = fruit, distance
            end
        end
    end
    return closest, closestDistance
end

local function isFruitPickedOrGone(fruit)
    if not fruit or not fruit.Parent then return true end
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    if (char and fruit:IsDescendantOf(char)) or (bp and fruit:IsDescendantOf(bp)) then
        return true
    end
    if not fruit:IsDescendantOf(workspace) then
        return true
    end
    if fruit.Parent:FindFirstChildOfClass("Humanoid") ~= nil then
        return true
    end
    local h = getFruitHandle(fruit)
    if not h or not h:IsDescendantOf(workspace) then
        if hadRealHandleFruits[fruit] then
            streamedEmptyFruits[fruit] = true
            ignoredFruits[fruit] = true
            return true
        end
        if not streamedEmptyFruits[fruit] then
            local sPos, _, isStreamed = getFruitPositionSafe(fruit)
            if isStreamed and sPos then
                return false
            end
        end
        return true
    end
    return false
end
RuntimeEnv.HAOTOOL_IS_FRUIT_PICKED_OR_GONE = isFruitPickedOrGone

touchFruit = function(fruit)
    if isFruitPickedOrGone(fruit) then return true end
    local handle = getFruitHandle(fruit)
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if not handle or not rootPart then return false end

    -- Bước 1: Chạm vật lý tự nhiên 100% của Roblox (0 gọi hàm C++ firetouchinterest -> tuyệt đối không crash Delta X khi trái vừa nhảy lên tay!)
    for step = 1, 2 do
        if isFruitPickedOrGone(fruit) then return true end
        handle = getFruitHandle(fruit)
        char = Player.Character
        rootPart = char and char:FindFirstChild("HumanoidRootPart")
        if not handle or not rootPart then return isFruitPickedOrGone(fruit) end
        local yOff = (step == 1) and 1.2 or 0.1
        rootPart.CFrame = CFrame.new(handle.Position + Vector3.new(0, yOff, 0))
        rootPart.AssemblyLinearVelocity = Vector3.new(0, -2, 0)
        rootPart.AssemblyAngularVelocity = Vector3.zero
        task.wait(0.18)
        if isFruitPickedOrGone(fruit) then return true end
    end

    -- Bước 2: Dự phòng ProximityPrompt / firetouchinterest CHỈ KHI trái VẪN CÒN nằm dưới đất trong workspace và còn TouchTransmitter thật!
    local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
        or (type(_G.fireproximityprompt) == "function" and _G.fireproximityprompt)
    local pp = (not isFruitPickedOrGone(fruit)) and fruit:FindFirstChildWhichIsA("ProximityPrompt", true) or nil
    if pp and pp.Parent and pp.Enabled and type(promptFn) == "function" then
        pcall(function() promptFn(pp) end)
        task.wait(0.18)
        if isFruitPickedOrGone(fruit) then return true end
    end

    local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
        or (type(_G.firetouchinterest) == "function" and _G.firetouchinterest)
    if type(touchFn) == "function" and not isFruitPickedOrGone(fruit) then
        handle = getFruitHandle(fruit)
        char = Player.Character
        rootPart = char and char:FindFirstChild("HumanoidRootPart")
        if handle and rootPart and handle:IsA("BasePart")
            and not handle:IsDescendantOf(char)
            and handle:FindFirstChildOfClass("TouchTransmitter") ~= nil then
            pcall(function() touchFn(rootPart, handle, 0) end)
            task.wait(0.05)
            -- Kiểm tra lại sau 0.05s: nếu trái đã nhảy vào tay nhân vật (mất TouchTransmitter) thì TUYỆT ĐỐI KHÔNG gọi touchFn(..., 1)!
            if not isFruitPickedOrGone(fruit)
                and handle.Parent and rootPart.Parent
                and not handle:IsDescendantOf(char)
                and handle:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                pcall(function() touchFn(rootPart, handle, 1) end)
            end
            task.wait(0.16)
        end
    end

    return isFruitPickedOrGone(fruit)
end

-- Khi đang ở dưới biển, nổi thẳng lên rồi ghé bờ trước khi bay tới trái trên đất.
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
    if isFruitPickedOrGone(fruit) then return false end
    if manual then return true end
    return (_G.AutoCollectFruit or _G.ServerHopNoFruit) and activeFruitTarget == fruit and modeCanMove("fruit")
end

moveToFruitSafely = function(fruit, manual, statusCallback)
    local targetPos, handle, isStreamedOut = getFruitPositionSafe(fruit)
    local character = Player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if isFruitPickedOrGone(fruit) or (not handle and not targetPos) or not rootPart or not humanoid then return false end

    local function report(message)
        if type(statusCallback) == "function" then
            pcall(statusCallback, message)
        end
    end
    local function travel(targetCFrame, extraStopFn)
        if not fruitTravelIsActive(fruit, manual) then return isFruitPickedOrGone(fruit) end
        if manual then return manualTeleportTo(targetCFrame) end
        local done = toTarget(targetCFrame, function()
            if isFruitPickedOrGone(fruit) or (not (_G.AutoCollectFruit or _G.ServerHopNoFruit)) or (activeFruitTarget ~= fruit) then
                return true
            end
            return type(extraStopFn) == "function" and extraStopFn() == true
        end)
        return done or isFruitPickedOrGone(fruit)
    end

    -- Nếu Trái nằm ở đảo xa chưa kịp stream Handle (StreamingEnabled) -> bay áp sát tọa độ Pivot để map tự stream vào!
    if (not handle) and isStreamedOut and targetPos then
        report("Đang bay tới đảo xa kiểm tra " .. tostring(fruit.Name) .. "...")
        pcall(function()
            if Player.RequestStreamAroundAsync then
                task.spawn(function() pcall(Player.RequestStreamAroundAsync, Player, targetPos, 2) end)
            end
        end)
        travel(CFrame.new(targetPos + Vector3.new(0, 18, 0)), function()
            return getFruitHandle(fruit) ~= nil
        end)
        handle = getFruitHandle(fruit)
        if not handle then
            for _ = 1, 5 do
                if isFruitPickedOrGone(fruit) or (not fruitTravelIsActive(fruit, manual)) then break end
                task.wait(0.17)
                handle = getFruitHandle(fruit)
                if handle then break end
            end
        end
        if not handle then
            streamedEmptyFruits[fruit] = true
            ignoredFruits[fruit] = true
            return false
        end
        targetPos = handle.Position
    end

    if isFruitPickedOrGone(fruit) then return true end
    if not fruitTravelIsActive(fruit, manual) then return false end
    handle = getFruitHandle(fruit)
    if not handle then return isFruitPickedOrGone(fruit) end

    -- Nếu đang ở trong Đảo Ngầm (Submerged Island, Y < -1000) -> KHÔNG bơi thẳng lên xuyên trần hang!
    -- Để toTarget() tự thoát Đảo Ngầm an toàn qua TravelToTikiOutpost / cổng Castle on the Sea rồi bay tới trái.
    character = Player.Character
    rootPart = character and character:FindFirstChild("HumanoidRootPart")
    humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not rootPart or not humanoid then return false end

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

    if isFruitPickedOrGone(fruit) then return true end
    if not fruitTravelIsActive(fruit, manual) then return false end
    handle = getFruitHandle(fruit)
    if not handle then return isFruitPickedOrGone(fruit) end
    report("Đang di chuyển tới " .. fruit.Name)
    return travel(CFrame.new(handle.Position + Vector3.new(0, 1.5, 0)))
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
        local hasCustomMesh = false
        for _, ch in ipairs(mob:GetChildren()) do
            if ch:IsA("MeshPart") and ch.Transparency < 0.85 then
                hasCustomMesh = true
                break
            end
        end
        local corpseBroken = (okState and st == Enum.HumanoidStateType.Dead)
            or ((not hasCustomMesh) and head and head:IsA("BasePart") and (head.Transparency >= 0.95 or (mobRoot and (head.Position - mobRoot.Position).Magnitude >= 16)))
            or ((not hasCustomMesh) and torso and torso:IsA("BasePart") and torso.Transparency >= 0.95)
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
        local rsEnemies = ReplicatedStorage:FindFirstChild("Enemies")
        local rsContainers = rsEnemies and { ReplicatedStorage, rsEnemies } or { ReplicatedStorage }
        for _, container in ipairs(rsContainers) do
            for _, mob in ipairs(container:GetChildren()) do
                if mob:IsA("Model") then
                    local ghostUntil = ghostTable and ghostTable[mob]
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    if (not ghostUntil or now >= ghostUntil) and (not hum or hum.Health > 0) then
                        if matchesAlias(mob) then
                            return mob
                        end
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
    if (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) > os.clock() then
        pcall(saveTeleportState, false)
        return false, "Đã hủy đổi máy chủ theo lệnh Tắt Auto."
    end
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
        local function checkEmergencyAbort()
            if (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) > os.clock() then
                pcall(saveTeleportState, false)
                error("Đã hủy đổi máy chủ theo lệnh Tắt Auto.")
            end
        end
        checkEmergencyAbort()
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
                checkEmergencyAbort()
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
                checkEmergencyAbort()
                saveTeleportState(true, true)
                if type(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT) == "function" then
                    pcall(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT, false, true)
                end
                pcall(stopFarmMovement)
                pcall(function() setNoclip(false) end)
                pcall(function()
                    if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.Cleanup then
                        RuntimeEnv.HAOTOOL_PERF.Cleanup()
                    end
                end)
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

        -- Thực thi dịch chuyển sạch 1 luồng duy nhất (ưu tiên TeleportToPlaceInstance gốc Roblox -> chỉ dùng __ServerBrowser nếu lỗi, TUYỆT ĐỐI không bắn chồng 2 lệnh làm kẹt màn hình biển xanh!)
        checkEmergencyAbort()
        saveTeleportState(true)
        if type(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT) == "function" then
            pcall(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT, false)
        end
        pcall(stopFarmMovement)
        pcall(function() setNoclip(false) end)
        pcall(function()
            if RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.Cleanup then
                RuntimeEnv.HAOTOOL_PERF.Cleanup()
            end
        end)

        local lastFailReason = nil
        for attempt, chosen in ipairs(pickQueue) do
            checkEmergencyAbort()
            if attempt > 1 and type(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT) == "function" then
                pcall(RuntimeEnv.HAOTOOL_PREPARE_TELEPORT, true)
            end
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

            -- Bước 1: Dùng TeleportToPlaceInstance gốc của Roblox (không gắn TeleportGui biển xanh của Blox Fruits)
            local okTpCall, tpErr = pcall(function()
                TeleportService:TeleportToPlaceInstance(targetPlaceId, chosen.id, Player)
            end)
            if not okTpCall then
                failedThisTry = true
                lastFailReason = tostring(tpErr or "TeleportToPlaceInstance lỗi")
            else
                local waitEnd = os.clock() + 4.2
                while os.clock() < waitEnd and not failedThisTry and not tpStarted and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    task.wait(0.2)
                end
            end

            -- Bước 2 (Dự phòng): CHỈ gọi __ServerBrowser("teleport") nếu TeleportToPlaceInstance thực sự lỗi và chưa bắt đầu dịch chuyển
            local sentNative = false
            if failedThisTry and (not tpStarted) and serverBrowser and serverBrowser:IsA("RemoteFunction") then
                checkEmergencyAbort()
                failedThisTry = false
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
                local nativeWaitEnd = os.clock() + 4.5
                while os.clock() < nativeWaitEnd and not tpStarted and not failedThisTry and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    if nativeDone and not sentNative then
                        failedThisTry = true
                        break
                    end
                    task.wait(0.2)
                end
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
    if not ok then
        pcall(saveTeleportState, false)
        return false, tostring(result)
    end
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
