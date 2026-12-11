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

-- ====== Kiểm tra quest đang hoạt động (ổn định cho cả HUD cũ & Update 30) ======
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

local function hasActiveQuest()
    if hasClassicQuestGuiVisible() then return true end
    if os.clock() < questAcceptedFallbackUntil then return true end
    return false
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
    questAcceptedFallbackUntil = 0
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

    if quest.Travel == "Submerged" and rootPart.Position.Y > -1000 then
        if tick() - lastSubmergedTravel < 8 then return false end
        lastSubmergedTravel = tick()

        toTarget(CFrame.new(-16269.704, 25.229, 1373.660))
        task.wait(1)

        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local submarineRemote = remotes and remotes:FindFirstChild("RF/SubmarineWorkerSpeak")
        if submarineRemote then
            pcall(function()
                submarineRemote:InvokeServer("TravelToSubmergedIsland")
            end)
            task.wait(5)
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

local function startQuest(quest)
    clearFarmTarget()
    if not ensureQuestArea(quest) then return false end

    if not toTarget(CFrame.new(quest.QuestNpc)) then return false end
    if not _G.AutoFarmLevel then return false end

    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if not rootPart or (rootPart.Position - quest.QuestNpc).Magnitude > 30 then
        return false
    end

    local invokedOk = false
    for _ = 1, 2 do
        if not _G.AutoFarmLevel then return false end
        if hasClassicQuestGuiVisible() then
            acceptedQuestSignature = questSignature(quest)
            return true
        end

        local ok, res = safeCommF("StartQuest", quest.QuestName, quest.QuestNumber)
        if ok and res ~= false then
            invokedOk = true
        end

        task.wait(0.35)
        if hasClassicQuestGuiVisible() then
            acceptedQuestSignature = questSignature(quest)
            return true
        end
    end

    -- Nếu server đã nhận StartQuest (hoặc HUD v30 không dùng PlayerGui.Main.Quest):
    -- Chuyển thẳng sang đánh quái trong 35s thay vì đứng im ở NPC!
    acceptedQuestSignature = questSignature(quest)
    questAcceptedFallbackUntil = os.clock() + (invokedOk and 35 or 15)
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

local function isFruitObject(obj)
    if not obj or not obj.Parent then return false end
    if not (obj:IsA("Tool") or obj:IsA("Model")) then return false end
    -- Loại trừ NPC / nhân vật / quái có Humanoid
    if obj:FindFirstChildOfClass("Humanoid") then return false end

    local lowerName = string.lower(obj.Name)
    for _, bad in ipairs(FRUIT_IGNORE_KEYWORDS) do
        if lowerName:find(bad, 1, true) then return false end
    end

    local hasFruitName = string.find(lowerName, "fruit", 1, true) ~= nil
        or string.find(lowerName, "trái", 1, true) ~= nil
    if not hasFruitName then return false end

    local handle = getFruitHandle(obj)
    if not handle then return false end

    -- Tool rơi trực tiếp trong workspace là trái thật; còn Model BẮT BUỘC phải có TouchTransmitter (tránh nhầm vật trang trí ở Đấu trường La Mã / đảo!)
    if obj:IsA("Tool") then
        return true
    end
    return obj:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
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

    for _ = 1, 3 do
        if not fruit.Parent or not getFruitHandle(fruit) then return true end
        rootPart.CFrame = handle.CFrame
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
        if type(firetouchinterest) == "function" then
            runFeature("Nhặt trái", function()
                for _, part in ipairs(touchParts) do
                    if part and part.Parent then
                        firetouchinterest(rootPart, part, 0)
                        task.wait(0.05)
                        firetouchinterest(rootPart, part, 1)
                    end
                end
            end)
        end
        task.wait(0.15)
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
    local anchorBest, anchorDist = nil, 600

    for _, mob in ipairs(enemiesFolder:GetChildren()) do
        local hum = mob:FindFirstChildOfClass("Humanoid")
        local mobRoot = mob:FindFirstChild("HumanoidRootPart")
        if hum and hum.Health > 0 and mobRoot then
            local dist = refPos and (mobRoot.Position - refPos).Magnitude or 0
            local distToAnchor = anchorPos and (mobRoot.Position - anchorPos).Magnitude or 0
            if useNearest or wantedNorm == "" then
                if dist < exactDist then
                    exactDist = dist
                    exactBest = mob
                end
            else
                -- Khi có tọa độ bãi nhiệm vụ (anchorPos), bỏ qua quái ở đảo cũ (> 900 studs) để không bị kéo ngược về đảo cũ
                if (not anchorPos) or distToAnchor <= 900 then
                    local mobNorm = normalizeMobName(mob.Name)
                    if mobNorm == wantedNorm then
                        if dist < exactDist then
                            exactDist = dist
                            exactBest = mob
                        end
                    elseif mobNorm:find(wantedNorm, 1, true) or wantedNorm:find(mobNorm, 1, true) then
                        if dist < partialDist then
                            partialDist = dist
                            partialBest = mob
                        end
                    elseif anchorPos and distToAnchor < anchorDist then
                        anchorDist = distToAnchor
                        anchorBest = mob
                    end
                end
            end
        end
    end
    return exactBest or partialBest or anchorBest
end

-- ====== Tìm boss ======
findBoss = function(bossName)
    if not workspace:FindFirstChild("Enemies") then return nil end
    for _, mob in pairs(workspace.Enemies:GetChildren()) do
        if mobNameMatches(mob.Name, bossName)
            and mob:FindFirstChild("Humanoid") and mob.Humanoid.Health > 0
            and mob:FindFirstChild("HumanoidRootPart") then
            return mob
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

-- ====== Chuyển máy chủ, ưu tiên máy chủ ít người ======
local serverHopBusy = false
local function serverHop(preferLowPopulation, wantedMaximum)
    if serverHopBusy then return false, "Hệ thống đang tìm máy chủ." end
    serverHopBusy = true

    local targetPlaceId = getCurrentSeaPlaceId()

    local ok, result = pcall(function()
        local available, visitedFallback = {}, {}
        local visited = RuntimeEnv.HAOTOOL_VISITED_SERVERS or {}
        RuntimeEnv.HAOTOOL_VISITED_SERVERS = visited
        local cursor = nil

        -- Đọc tối đa 300 máy chủ công khai rồi sắp theo số người và độ trễ.
        for _ = 1, 3 do
            local url = "https://games.roblox.com/v1/games/" .. targetPlaceId
                .. "/servers/Public?sortOrder=Asc&limit=100"
            if cursor and cursor ~= "" then
                url = url .. "&cursor=" .. HttpService:UrlEncode(cursor)
            end

            local data = HttpService:JSONDecode(game:HttpGet(url, true))
            for _, server in ipairs(data.data or {}) do
                if server.id ~= game.JobId and server.playing < server.maxPlayers then
                    table.insert(visited[server.id] and visitedFallback or available, server)
                end
            end
            cursor = data.nextPageCursor
            if not cursor or cursor == "" then break end
        end

        local candidates = #available > 0 and available or visitedFallback
        table.sort(candidates, function(a, b)
            if a.playing == b.playing then
                return (tonumber(a.ping) or math.huge) < (tonumber(b.ping) or math.huge)
            end
            return a.playing < b.playing
        end)
        if #candidates == 0 then error("Không tìm thấy máy chủ còn chỗ trống tại Biển " .. WorldSea .. ".") end

        local chosen = nil
        if preferLowPopulation then
            local maximum = math.clamp(tonumber(wantedMaximum) or 5, 1, 12)
            for _, server in ipairs(candidates) do
                if server.playing <= maximum then
                    chosen = server
                    break
                end
            end
            chosen = chosen or candidates[1]
        else
            chosen = candidates[math.random(1, math.min(#candidates, 20))]
        end

        visited[chosen.id] = true
        saveTeleportState()
        TeleportService:TeleportToPlaceInstance(targetPlaceId, chosen.id, Player)
        return chosen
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
