-- ====== HỆ THỐNG AUTO SỰ KIỆN (WORLD EVENTS + SEASONAL/HOLIDAY EVENTS) ======
;(function()
    local CASTLE_SEA_POS = Vector3.new(-5540, 314, -2800)
    local CAKE_LAND_POS = Vector3.new(-2020, 70, -12100)
    local ELITE_NAMES = {"Diablo", "Deandre", "Urban"}
    local CAKE_MOB_NAMES = {"Cookie Crafter", "Cake Guard", "Baking Staff", "Head Baker"}
    local EVENT_BOSS_NAMES = {
        "rip_indra True Form", "rip_indra", "Dough King", "Cake Prince",
        "Darkbeard", "Soul Reaper", "The Great Pumpkin", "Hellfire"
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
    local activeEventBoss = nil
    local activePirateMob = nil
    local activeEliteBoss = nil
    local lastEliteQuestAt = 0

    local function isAliveMob(mob)
        if not mob or not mob.Parent then return false end
        local hum = mob:FindFirstChildOfClass("Humanoid")
        local root = mob:FindFirstChild("HumanoidRootPart")
        return hum ~= nil and hum.Health > 0 and root ~= nil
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

    local function findEventBoss()
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) then
                    for _, bName in ipairs(EVENT_BOSS_NAMES) do
                        if mobNameMatches(mob.Name, bName) then
                            return mob
                        end
                    end
                end
            end
        end
        for _, bName in ipairs(EVENT_BOSS_NAMES) do
            local rep = ReplicatedStorage:FindFirstChild(bName)
            if rep and rep:FindFirstChild("HumanoidRootPart") then
                return rep
            end
        end
        return nil
    end

    local function findPirateRaidMob()
        if WorldSea ~= 3 then return nil end
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return nil end
        local best, bestDist = nil, 950
        for _, mob in ipairs(enemies:GetChildren()) do
            if isAliveMob(mob) then
                local root = mob:FindFirstChild("HumanoidRootPart")
                local d = (root.Position - CASTLE_SEA_POS).Magnitude
                if d <= bestDist then
                    -- Lọc đúng khu vực Castle on the Sea (tránh nhầm quái đảo khác)
                    bestDist = d
                    best = mob
                end
            end
        end
        return best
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
        for _, eName in ipairs(ELITE_NAMES) do
            local rep = ReplicatedStorage:FindFirstChild(eName)
            if rep and rep:FindFirstChild("HumanoidRootPart") then
                return rep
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

        local hKind, hObj = findHolidayDropOrMob()
        activeHolidayTarget = hObj
        if hObj then
            table.insert(activeList, "🎁 Sự kiện mùa: " .. tostring(hObj.Name))
            notifyOnce("Holiday_" .. tostring(hObj.Name), "Sự kiện theo mùa", "Phát hiện: " .. tostring(hObj.Name))
        end

        activeEventBoss = findEventBoss()
        if activeEventBoss then
            table.insert(activeList, "👑 Boss hiếm: " .. tostring(activeEventBoss.Name))
            notifyOnce("Boss_" .. tostring(activeEventBoss.Name), "Boss Sự Kiện", activeEventBoss.Name .. " đang xuất hiện!")
        end

        activePirateMob = findPirateRaidMob()
        if activePirateMob then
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
        if _G.AutoHolidayEvent and activeHolidayTarget and activeHolidayTarget.Parent then
            return "event_holiday"
        end
        if _G.AutoEventBoss and activeEventBoss and activeEventBoss.Parent then
            return "event_boss"
        end
        if _G.AutoPirateRaid and WorldSea == 3 and activePirateMob and activePirateMob.Parent then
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

    -- Vòng quét sự kiện định kỳ (4s/lần, rất nhẹ)
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            runFeature("Quét sự kiện", function()
                EventModule.Scan(false)
            end)
            task.wait(4)
        end
    end)

    -- Vòng thực thi Auto Sự Kiện
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(0.12)
            local mode = getActiveMovementMode()

            if mode == "event_holiday" then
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
                    if boss.Parent == ReplicatedStorage then
                        local root = boss:FindFirstChild("HumanoidRootPart")
                        if root then toTarget(root.CFrame + Vector3.new(0, 12, 0)) end
                    else
                        engageTarget(boss, boss.Name, _G.SelectWeapon, true)
                    end
                end)
            elseif mode == "pirate_raid" then
                runFeature("Auto Pirate Raid", function()
                    local mob = findPirateRaidMob()
                    activePirateMob = mob
                    if mob then
                        engageTarget(mob, mob.Name, _G.SelectWeapon, false)
                    else
                        toTarget(CFrame.new(CASTLE_SEA_POS))
                    end
                end)
            elseif mode == "elite_hunter" then
                runFeature("Auto Elite Hunter", function()
                    local now = os.clock()
                    if not hasActiveQuest() and now - lastEliteQuestAt >= 8 then
                        lastEliteQuestAt = now
                        pcall(function()
                            ReplicatedStorage.Remotes.CommF_:InvokeServer("EliteHunter")
                        end)
                    end
                    local elite = findEliteBoss()
                    activeEliteBoss = elite
                    if not elite then return end
                    if elite.Parent == ReplicatedStorage then
                        local root = elite:FindFirstChild("HumanoidRootPart")
                        if root then toTarget(root.CFrame + Vector3.new(0, 12, 0)) end
                    else
                        engageTarget(elite, elite.Name, _G.SelectWeapon, true)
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
