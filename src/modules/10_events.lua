-- ====== HỆ THỐNG AUTO SỰ KIỆN (WORLD EVENTS + SEASONAL/HOLIDAY EVENTS) ======
;(function()
    local CASTLE_SEA_POS = Vector3.new(-5540, 314, -2800)
    local CAKE_LAND_POS = Vector3.new(-2020, 70, -12100)
    local DARKBEARD_POS = Vector3.new(3876, 28, -3820)
    local CURSED_SHIP_ENTRANCE = Vector3.new(923.212, 126.976, 32852.832)
    local CURSED_CAPTAIN_POS = Vector3.new(917, 181, 33422)
    local ELITE_NAMES = {"Diablo", "Deandre", "Urban"}
    local CAKE_MOB_NAMES = {"Cookie Crafter", "Cake Guard", "Baking Staff", "Head Baker"}
    local DK_CFG = {
        DRIP_MAMA_POS = Vector3.new(-2021.32, 37.80, -12028.73),
        BIG_MIRROR_POS = Vector3.new(-2142.67, 70.0, -12169.34),
        SWEET_CRAFTER_POS = Vector3.new(121.755, 25.2, -12552.327),
        GRAVESTONE_POS = Vector3.new(-8653, 142, 6160),
        ELITE_CAT_POS = Vector3.new(-5419, 314, -2801),
        COCOA_MOBS = {"Cocoa Warrior", "Chocolate Bar Battler"},
        COCOA_CAMPS = {
            Vector3.new(137.829, 82.420, -12396.800),
            Vector3.new(721.716, 82.420, -12596.176),
        },
        CAKE_CAMPS = {
            Vector3.new(-2322.064, 52.0, -12150.913),
            Vector3.new(-1418.110, 52.0, -12255.732),
            Vector3.new(-1837.280, 78.0, -12896.552),
            Vector3.new(-2203.302, 72.0, -12903.390),
        },
        ELITE_PATROL = {
            Vector3.new(-12548, 355, -7481),
            Vector3.new(5300, 625, -450),
            Vector3.new(2350, 95, -6450),
            Vector3.new(-290, 68, 5368),
        },
        MODES = {
            "Tự động toàn trình (10 Cocoa → Săn Elite/Cầu mộ → Ghép Chén → 500 Quái → Mở Dough King)",
            "Săn God's Chalice nhanh (10 Cocoa → Elite + Quét Rương + Hop Server)",
            "Chỉ Dọn 500 Quái Cake Land & Mở Dough King khi có sẵn Chén",
        },
    }
    local dkState = {
        status = "Chưa bật Auto Boss Dough King.",
        invAt = 0,
        invLoaded = false,
        cocoa = 0,
        hasFractal = false,
        spawnerAt = 0,
        spawnerMode = "unknown",
        spawnerRem = nil,
        spawnerRaw = "",
        cocoaCampIdx = 1,
        cakeCampIdx = 1,
        elitePatrolIdx = 1,
        lastEliteProbeAt = 0,
        mirrorBossRef = nil,
        mirrorTries = 0,
        lastMirrorAt = 0,
        lastTravelSea3At = 0,
        lastPrayAt = 0,
        lastCraftAt = 0,
        lastSummonAt = 0,
        lastHopAt = 0,
        chestStartedAt = 0,
        chestsCollected = 0,
        ignoredChests = setmetatable({}, {__mode = "k"}),
        chestFailCounts = setmetatable({}, {__mode = "k"}),
    }
    RuntimeEnv.HAOTOOL_DOUGH_KING_STATUS = dkState.status
    local EVENT_BOSS_NAMES = {
        "rip_indra True Form", "rip_indra", "Dough King", "Cake Prince",
        "Darkbeard", "Greybeard", "Cursed Captain", "Order", "Soul Reaper",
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

    -- Lắng nghe thông báo Pirate Raid từ mọi đảo tại Sea 3 (CHỈ gắn ở Biển 3 để tiết kiệm CPU Biển 1/2!)
    task.spawn(function()
        if WorldSea ~= 3 then return end
        task.wait(1.8)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            local notifGui = pg and pg:FindFirstChild("Notifications")
            if notifGui then
                trackConnection(notifGui.DescendantAdded:Connect(function(desc)
                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
                    if not (_G.AutoPirateRaid or _G.EventNotifier) then return end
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
                    if not (_G.AutoPirateRaid or _G.EventNotifier) then return end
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
        local unlockFn = RuntimeEnv.HAOTOOL_IS_BOSS_UNLOCKED_FN
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) then
                    for _, bName in ipairs(nameList) do
                        if mobNameMatches(mob.Name, bName) and (type(unlockFn) ~= "function" or unlockFn(bName, true)) then
                            return mob
                        end
                    end
                end
            end
        end
        local rsEnemies = ReplicatedStorage:FindFirstChild("Enemies")
        local rsContainers = rsEnemies and { ReplicatedStorage, rsEnemies } or { ReplicatedStorage }
        for _, container in ipairs(rsContainers) do
            for _, obj in ipairs(container:GetChildren()) do
                if obj:IsA("Model") then
                    local hum = obj:FindFirstChildOfClass("Humanoid")
                    if not hum or hum.Health > 0 then
                        for _, bName in ipairs(nameList) do
                            if mobNameMatches(obj.Name, bName) and (type(unlockFn) ~= "function" or unlockFn(bName, true)) then
                                return obj
                            end
                        end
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

    local function normViText(raw)
        if type(raw) ~= "string" then return "" end
        local fn = RuntimeEnv.HAOTOOL_STRIP_VI_FN
        if type(fn) == "function" then return fn(raw) end
        return string.lower(raw)
    end

    local function isDimensionalBossName(name)
        local n = normViText(name)
        return n:find("dough king", 1, true) ~= nil
            or n:find("vua bot", 1, true) ~= nil
            or n:find("cake prince", 1, true) ~= nil
            or n:find("hoang tu banh", 1, true) ~= nil
    end

    local function findDoughKingBoss()
        if WorldSea ~= 3 then return nil end
        local direct = findNamedSpawnBoss({"Dough King"})
        if direct then return direct end
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if isAliveMob(mob) then
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    local dn = normViText(hum and hum.DisplayName or mob.Name)
                    if dn:find("dough king", 1, true) or dn:find("vua bot", 1, true) then
                        return mob
                    end
                end
            end
        end
        return nil
    end

    local function findCakePrinceOnlyBoss()
        if WorldSea ~= 3 then return nil end
        return findNamedSpawnBoss({"Cake Prince"})
    end

    local function findBigMirrorParts()
        local map = workspace:FindFirstChild("Map")
        local loaf = map and map:FindFirstChild("CakeLoaf")
        local mirror = loaf and loaf:FindFirstChild("BigMirror")
        if not mirror then return nil, nil, nil end
        local other = mirror:FindFirstChild("Other")
        local main = mirror:FindFirstChild("Main")
        local primary = (other and other:IsA("BasePart") and other)
            or (main and main:IsA("BasePart") and main)
            or mirror:FindFirstChildWhichIsA("BasePart", true)
        return mirror, primary, main
    end

    local function engageDimensionalShiftBoss(boss, earlyStopFn)
        if not boss or not boss.Parent then return false end
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local bRoot = boss:FindFirstChild("HumanoidRootPart") or boss.PrimaryPart or boss:FindFirstChildWhichIsA("BasePart")
        local inWorkspace = boss.Parent == workspace:FindFirstChild("Enemies")

        if inWorkspace and myRoot and bRoot and (myRoot.Position - bRoot.Position).Magnitude <= 520 then
            dkState.mirrorTries = 0
            engageTarget(boss, boss.Name, _G.SelectWeapon, true)
            return true
        end

        if dkState.mirrorBossRef ~= boss then
            dkState.mirrorBossRef = boss
            dkState.mirrorTries = 0
            dkState.lastMirrorAt = 0
        end

        clearFarmTarget()
        local _, mirrorPrimary, mirrorMain = findBigMirrorParts()
        local mirrorPos = (mirrorPrimary and mirrorPrimary.Position) or DK_CFG.BIG_MIRROR_POS
        local portalReady = (mirrorPrimary == nil) or (mirrorPrimary.Transparency < 0.95)

        if portalReady and dkState.mirrorTries < 3 then
            if (not myRoot) or (myRoot.Position - mirrorPos).Magnitude > 22 then
                toTarget(CFrame.new(mirrorPos + Vector3.new(0, 2, 0)), earlyStopFn)
                return true
            end
            stopFarmMovement()
            dkState.mirrorTries = dkState.mirrorTries + 1
            dkState.lastMirrorAt = os.clock()
            local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
                or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
                or (type(_G.firetouchinterest) == "function" and _G.firetouchinterest)
            local touchList = {}
            if mirrorPrimary and mirrorPrimary:IsA("BasePart") then table.insert(touchList, mirrorPrimary) end
            if mirrorMain and mirrorMain:IsA("BasePart") and mirrorMain ~= mirrorPrimary then table.insert(touchList, mirrorMain) end
            local cNow = Player.Character
            local rNow = cNow and cNow:FindFirstChild("HumanoidRootPart")
            if rNow then
                for _, part in ipairs(touchList) do
                    pcall(function()
                        rNow.CFrame = part.CFrame
                        rNow.AssemblyLinearVelocity = Vector3.zero
                        if type(touchFn) == "function" then
                            touchFn(rNow, part, 0)
                            task.wait(0.08)
                            if rNow.Parent and part.Parent then touchFn(rNow, part, 1) end
                        end
                    end)
                end
            end
            task.wait(0.55)
            return true
        end

        -- Fallback: nếu đã chạm Gương 3 lần mà Boss ở tọa độ trực tiếp trong Dimensional Shift -> bay tới vị trí Boss
        if bRoot then
            toTarget(CFrame.new(bRoot.Position + Vector3.new(0, 15, 0)), earlyStopFn)
        else
            toTarget(CFrame.new(DK_CFG.BIG_MIRROR_POS), earlyStopFn)
        end
        return true
    end
    RuntimeEnv.HAOTOOL_ENGAGE_DIMENSIONAL_BOSS_FN = engageDimensionalShiftBoss

    local function engageSpawnedBoss(boss, isCursedShip, fallbackPos)
        if not boss then return end
        if WorldSea == 3 and isDimensionalBossName(boss.Name) then
            engageDimensionalShiftBoss(boss)
            return
        end
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")

        -- Cursed Captain ở trong khoang Thuyền Ma (Z > 25000): dùng toTarget để tự bay ra cửa Thuyền Ma (-6508, 89, -132) vào khoang giống AutoFarmBoss!
        if isCursedShip and myRoot and myRoot.Position.Z <= 25000 then
            clearFarmTarget()
            local bRoot = boss:FindFirstChild("HumanoidRootPart")
            local destPos = (bRoot and bRoot.Position.Z > 25000 and bRoot.Position) or CURSED_CAPTAIN_POS
            toTarget(CFrame.new(destPos + Vector3.new(0, 11, 0)))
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

    local function setDkStatus(msg)
        dkState.status = msg
        RuntimeEnv.HAOTOOL_DOUGH_KING_STATUS = msg
    end

    local function findHeldChaliceTools()
        local sweetTool, godsTool = nil, nil
        for _, cont in ipairs({Player.Character, Player:FindFirstChildOfClass("Backpack")}) do
            if cont then
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") then
                        local parts = { tostring(item.Name or "") }
                        for _, aName in ipairs({ "OriginalName", "ItemName" }) do
                            local okA, aVal = pcall(function() return item:GetAttribute(aName) end)
                            if okA and type(aVal) == "string" and aVal ~= "" then
                                table.insert(parts, aVal)
                            end
                        end
                        local norm = normViText(table.concat(parts, " "))
                        if norm:find("sweet chalice", 1, true)
                            or norm:find("chen thanh ngot", 1, true)
                            or norm:find("coc thanh ngot", 1, true)
                            or norm:find("chen ngot", 1, true)
                            or norm:find("ly ngot", 1, true) then
                            sweetTool = sweetTool or item
                        elseif (norm:find("god's chalice", 1, true)
                            or norm:find("gods chalice", 1, true)
                            or norm:find("chen thanh", 1, true)
                            or norm:find("coc thanh", 1, true)
                            or norm:find("ly thanh", 1, true))
                            and (not norm:find("sweet", 1, true)) and (not norm:find("ngot", 1, true)) then
                            godsTool = godsTool or item
                        end
                    end
                end
            end
        end
        return sweetTool, godsTool
    end

    local function getDoughKingInventoryState(forceRefresh)
        local sweetTool, godsTool = findHeldChaliceTools()
        local now = os.clock()
        if forceRefresh or (not dkState.invLoaded) or (now - dkState.invAt) >= 3.0 then
            local okInv, inv = safeCommF("getInventory")
            if okInv and type(inv) == "table" then
                dkState.invAt = now
                dkState.invLoaded = true
                local cocoa, fractal = 0, false
                for key, item in pairs(inv) do
                    if type(item) == "table" then
                        local rawParts = {}
                        if type(key) == "string" then table.insert(rawParts, key) end
                        for _, fName in ipairs({ "Name", "name", "DisplayName", "OriginalName", "ItemName" }) do
                            local fv = item[fName]
                            if type(fv) == "string" and fv ~= "" then
                                table.insert(rawParts, fv)
                            end
                        end
                        local n = normViText(table.concat(rawParts, " "))
                        local rawCnt = item.Count or item.count or item.Amount or item.Value
                        local cnt = (rawCnt ~= nil) and (tonumber(rawCnt) or 0) or 1
                        local itemType = normViText(tostring(item.Type or ""))
                        if itemType ~= "blox fruit"
                            and (not n:find("chalice", 1, true))
                            and (not n:find("chen", 1, true))
                            and (not n:find("coc ", 1, true))
                            and (n:find("conjured cocoa", 1, true)
                                or n:find("bot cacao", 1, true)
                                or n:find("cacao", 1, true)
                                or n:find("cocoa", 1, true)
                                or n:find("ca cao", 1, true)) then
                            cocoa = math.max(cocoa, math.floor(cnt))
                        elseif n:find("mirror fractal", 1, true)
                            or n:find("manh guong", 1, true)
                            or n:find("manh vo guong", 1, true)
                            or n:find("phan canh guong", 1, true)
                            or n:find("guong phan", 1, true) then
                            if cnt > 0 then fractal = true end
                        end
                    end
                end
                dkState.cocoa = cocoa
                dkState.hasFractal = fractal
            end
        end
        return sweetTool, godsTool, dkState.cocoa, dkState.hasFractal
    end

    local function parseCakeSpawnerText(res)
        if type(res) ~= "string" or res == "" then
            return "unknown", nil, ""
        end
        local norm = normViText(res)
        if norm:find("open the portal", 1, true) or norm:find("do you want", 1, true)
            or norm:find("mo cong", 1, true) or norm:find("ngay bay gio", 1, true) then
            return "ready", 0, res
        end
        if norm:find("where did he go", 1, true) or norm:find("just opened", 1, true)
            or norm:find("vua mo", 1, true) then
            return "portal_open", 0, res
        end
        local num = tonumber(norm:match("(%d+)"))
        if num then
            if num <= 0 then return "ready", 0, res end
            if num <= 500 then return "killing", num, res end
        end
        return "unknown", nil, res
    end

    local function queryCakeSpawnerCounter(forceRefresh)
        local now = os.clock()
        if forceRefresh or (now - dkState.spawnerAt) >= 5.5 then
            dkState.spawnerAt = now
            local ok, res = safeCommF("CakePrinceSpawner", true)
            if ok then
                local st, rem, raw = parseCakeSpawnerText(res)
                dkState.spawnerMode = st
                dkState.spawnerRem = rem
                dkState.spawnerRaw = raw
            end
        end
        return dkState.spawnerMode, dkState.spawnerRem, dkState.spawnerRaw
    end

    local function findLiveNpcByKeywords(keywords, fallbackPos)
        local npcs = workspace:FindFirstChild("NPCs")
        if npcs then
            local nearNpc, nearPos, nearDist = nil, nil, 28
            for _, npc in ipairs(npcs:GetChildren()) do
                local n = normViText(npc.Name or "")
                local p = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart", true)
                for _, kw in ipairs(keywords) do
                    if n:find(kw, 1, true) and p then
                        return npc, p.Position
                    end
                end
                if p and fallbackPos then
                    local d = (p.Position - fallbackPos).Magnitude
                    if d < nearDist then
                        nearDist = d
                        nearNpc = npc
                        nearPos = p.Position
                    end
                end
            end
            if nearNpc and nearPos then
                return nearNpc, nearPos
            end
        end
        return nil, fallbackPos
    end

    local function clickDialogueConfirmOnce(npcModel)
        if npcModel then
            local pp = npcModel:FindFirstChildWhichIsA("ProximityPrompt", true)
            local pFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
                or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
            if pp and type(pFn) == "function" then
                pcall(pFn, pp)
                task.wait(0.2)
            end
        end
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            local mainGui = pg and pg:FindFirstChild("Main")
            local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
            if dlg and dlg.Visible then
                local opt1 = dlg:FindFirstChild("Option1") or dlg:FindFirstChild("Option1", true)
                if opt1 and opt1:IsA("GuiButton") and opt1.Visible then
                    local gc = getconnections or (getgenv and getgenv().getconnections)
                    if type(gc) == "function" then
                        for _, conn in ipairs(gc(opt1.Activated)) do
                            if conn and type(conn.Fire) == "function" then pcall(function() conn:Fire() end) end
                        end
                    end
                    local fireSig = RuntimeEnv.firesignal or _G.firesignal
                    if type(fireSig) == "function" then
                        pcall(fireSig, opt1.Activated)
                        pcall(fireSig, opt1.MouseButton1Click)
                    end
                end
            end
        end)
    end

    local function craftSweetChaliceStep(godsTool)
        local npc, targetPos = findLiveNpcByKeywords({"sweet crafter"}, DK_CFG.SWEET_CRAFTER_POS)
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        setDkStatus("🍰 Đủ God's Chalice + 10 Ca Cao — đang tới Sweet Crafter ghép Sweet Chalice...")
        if hrp and (hrp.Position - targetPos).Magnitude > 16 then
            toTarget(CFrame.new(targetPos + Vector3.new(0, 2.5, 3.5)), function()
                return (not _G.AutoDoughKing) or (findDoughKingBoss() ~= nil)
            end)
            return
        end
        if (os.clock() - dkState.lastCraftAt) < 2.2 then return end
        dkState.lastCraftAt = os.clock()
        stopFarmMovement()
        local okC = pcall(function()
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 6
            local c = Player.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h and godsTool and godsTool.Parent and godsTool.Parent ~= c then
                pcall(function() h:EquipTool(godsTool) end)
                task.wait(0.25)
            end
            safeCommF("SweetChaliceNpc", "2")
            safeCommF("SweetChaliceNpc")
            clickDialogueConfirmOnce(npc)
            task.wait(0.45)
        end)
        RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
        if okC then
            local sweetNow = getDoughKingInventoryState(true)
            if sweetNow then
                setDkStatus("🍰 Đã ghép thành công Sweet Chalice! Chuẩn bị dọn 500 quái mở Dough King...")
                notify("🍰 ĐÃ GHÉP SWEET CHALICE!", "Đã dùng God's Chalice + 10 Conjured Cocoa ghép thành công Sweet Chalice!", 8)
            end
        end
    end

    local function summonDoughKingAtDripMama(sweetTool)
        local npc, targetPos = findLiveNpcByKeywords({"drip_mama", "cake"}, DK_CFG.DRIP_MAMA_POS)
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        setDkStatus("👑 Đã đủ 500 quái & cầm Sweet Chalice — đang tới drip_mama triệu hồi DOUGH KING!")
        if hrp and (hrp.Position - targetPos).Magnitude > 16 then
            toTarget(CFrame.new(targetPos + Vector3.new(0, 2.5, 3.5)), function()
                return (not _G.AutoDoughKing) or (findDoughKingBoss() ~= nil)
            end)
            return
        end
        if (os.clock() - dkState.lastSummonAt) < 2.5 then return end
        dkState.lastSummonAt = os.clock()
        stopFarmMovement()
        local summoned = false
        pcall(function()
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 8
            local c = Player.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if not c or not h or not sweetTool or not sweetTool.Parent then return end
            for _ = 1, 3 do
                if sweetTool.Parent == c then break end
                pcall(function() h:EquipTool(sweetTool) end)
                task.wait(0.18)
            end
            -- Khóa an toàn: CHỈ gọi mở cổng khi Sweet Chalice đang nằm chắc trên tay nhân vật (tuyệt đối không mở nhầm Cake Prince thường!)
            if sweetTool.Parent ~= c then return end
            safeCommF("CakePrinceSpawner")
            clickDialogueConfirmOnce(npc)
            task.wait(0.6)
            local stillSweet = findHeldChaliceTools()
            if (not stillSweet) or findDoughKingBoss() ~= nil then
                summoned = true
            end
        end)
        RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
        if summoned then
            dkState.spawnerAt = 0
            setDkStatus("👑 ĐÃ TRIỆU HỒI DOUGH KING — đang vào Gương Không Gian đánh Boss!")
            notify("👑 ĐÃ TRIỆU HỒI DOUGH KING!", "Sweet Chalice đã mở cổng Gương — đang tự vào Dimensional Shift tiêu diệt Vua Bột!", 9)
        end
    end

    local function findAliveMobFromList(nameList)
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return nil end
        local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local best, bestDist = nil, math.huge
        for _, mob in ipairs(enemies:GetChildren()) do
            if isAliveMob(mob) then
                for _, mName in ipairs(nameList) do
                    if mobNameMatches(mob.Name, mName) then
                        local r = mob:FindFirstChild("HumanoidRootPart")
                        local d = (myRoot and r) and (myRoot.Position - r.Position).Magnitude or 0
                        if d < bestDist then
                            bestDist = d
                            best = mob
                        end
                        break
                    end
                end
            end
        end
        return best
    end

    local function farmCocoaStep(cocoaCount, hasGods)
        setDkStatus(string.format(
            "🍫 %sĐang cày Bột Cacao Diệu Kì (%d/10) tại Đảo Sô-cô-la...",
            hasGods and "Đã có God's Chalice! " or "Bước 1/4: ",
            cocoaCount
        ))
        local mob = findAliveMobFromList(DK_CFG.COCOA_MOBS)
        if mob then
            engageTarget(mob, mob.Name, _G.SelectWeapon, false)
            return
        end
        clearFarmTarget()
        dkState.cocoaCampIdx = (dkState.cocoaCampIdx % #DK_CFG.COCOA_CAMPS) + 1
        local camp = DK_CFG.COCOA_CAMPS[dkState.cocoaCampIdx]
        toTarget(CFrame.new(camp), function()
            return (not _G.AutoDoughKing) or (findAliveMobFromList(DK_CFG.COCOA_MOBS) ~= nil) or (findDoughKingBoss() ~= nil)
        end)
    end

    local function farmCakeLandMobsStep(statusPrefix)
        setDkStatus(statusPrefix)
        local mob = findAliveMobFromList(CAKE_MOB_NAMES)
        if mob then
            engageTarget(mob, mob.Name, _G.SelectWeapon, false)
            return
        end
        clearFarmTarget()
        dkState.cakeCampIdx = (dkState.cakeCampIdx % #DK_CFG.CAKE_CAMPS) + 1
        local camp = DK_CFG.CAKE_CAMPS[dkState.cakeCampIdx]
        toTarget(CFrame.new(camp), function()
            return (not _G.AutoDoughKing) or (findAliveMobFromList(CAKE_MOB_NAMES) ~= nil) or (findDoughKingBoss() ~= nil)
        end)
    end

    local function findNearestSea3Chest(myRoot)
        local best, bestDist = nil, math.huge
        local containers = {}
        local cm = workspace:FindFirstChild("ChestModels")
        if cm then table.insert(containers, cm) end
        table.insert(containers, workspace)
        local map = workspace:FindFirstChild("Map")
        if map then
            for _, isl in ipairs(map:GetChildren()) do
                local cf = isl:FindFirstChild("Chests") or isl:FindFirstChild("ChestModels")
                if cf then table.insert(containers, cf) end
            end
        end
        for _, cont in ipairs(containers) do
            for _, obj in ipairs(cont:GetChildren()) do
                if not dkState.ignoredChests[obj] then
                    local low = string.lower(obj.Name or "")
                    if low:find("chest", 1, true) then
                        local part = obj:IsA("BasePart") and obj
                            or obj:FindFirstChild("TouchInterest") and obj.Parent
                            or obj:FindFirstChildWhichIsA("BasePart", true)
                        if part and part:IsA("BasePart") and part.Transparency < 1 then
                            local d = (part.Position - myRoot.Position).Magnitude
                            if d < bestDist then
                                bestDist = d
                                best = part
                            end
                        end
                    end
                end
            end
        end
        return best, bestDist
    end

    local function collectSea3ChestStep(allowHop)
        local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        if dkState.chestStartedAt == 0 then dkState.chestStartedAt = os.clock() end
        local chest, dist = findNearestSea3Chest(myRoot)
        if chest then
            setDkStatus(string.format("🧰 Đang nhặt Rương Biển 3 tìm God's Chalice (%dm · đã nhặt %d)...", math.floor(dist), dkState.chestsCollected))
            toTarget(chest.CFrame + Vector3.new(0, 2, 0), function()
                return (not _G.AutoDoughKing) or (not chest.Parent) or (findDoughKingBoss() ~= nil)
            end)
            if chest.Parent then
                local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
                    or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
                if type(touchFn) == "function" then
                    pcall(function()
                        local rNow = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                        if rNow then
                            touchFn(rNow, chest, 0)
                            task.wait(0.06)
                            if rNow.Parent and chest.Parent then touchFn(rNow, chest, 1) end
                        end
                    end)
                end
                task.wait(0.18)
            end
            if not chest.Parent then
                dkState.chestsCollected = dkState.chestsCollected + 1
            else
                local f = (dkState.chestFailCounts[chest] or 0) + 1
                dkState.chestFailCounts[chest] = f
                if f >= 2 then dkState.ignoredChests[chest] = true end
            end
        end

        if allowHop then
            local elapsed = os.clock() - dkState.chestStartedAt
            if ((not chest) or dkState.chestsCollected >= 35 or elapsed >= 65) and (os.clock() - dkState.lastHopAt) >= 8 then
                local sweetNow, godsNow = findHeldChaliceTools()
                if (not sweetNow) and (not godsNow) and (not findDoughKingBoss()) and (not findEliteBoss()) then
                    dkState.lastHopAt = os.clock()
                    dkState.chestStartedAt = 0
                    dkState.chestsCollected = 0
                    setDkStatus("🔄 Chưa thấy God's Chalice / Dough King — đang Hop sang Server mới...")
                    notify("👑 Auto Dough King (Hop)", "Đang đổi phòng tìm Dough King / Boss Elite / Rương God's Chalice...", 4)
                    if type(serverHop) == "function" then
                        serverHop(false)
                    end
                end
            end
        end
    end

    local function hasActiveEliteQuestNow()
        local qNorm = normViText(tostring(getActiveQuestText() or ""))
        if qNorm == "" then return false end
        return qNorm:find("diablo", 1, true) ~= nil
            or qNorm:find("deandre", 1, true) ~= nil
            or qNorm:find("urban", 1, true) ~= nil
            or qNorm:find("elite", 1, true) ~= nil
            or qNorm:find("tinh nhue", 1, true) ~= nil
            or qNorm:find("tinh anh", 1, true) ~= nil
    end

    local function stepDoughKingEliteHunt(elite)
        local now = os.clock()
        local qText = tostring(getActiveQuestText() or "")
        local hasEliteQ = hasActiveEliteQuestNow()
        if (qText ~= "" or hasClassicQuestGuiVisible()) and not hasEliteQ and (now - lastEliteAbandonAt) >= 4 then
            lastEliteAbandonAt = now
            abandonQuest()
            acceptedQuestSignature = nil
            task.wait(0.3)
        end
        if not hasEliteQ then
            setDkStatus("🐱 Phát hiện Boss Elite (" .. tostring(elite and elite.Name or "Elite") .. ") — đang nhận NV tại Mèo săn God's Chalice...")
            local _, catPos = findLiveNpcByKeywords({"elite hunter", "tho san tinh nhue"}, DK_CFG.ELITE_CAT_POS)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - catPos).Magnitude > 20 then
                if (hrp.Position - catPos).Magnitude > 2600 then
                    safeCommF("requestEntrance", Vector3.new(-5075.509, 314.515, -3150.022))
                    task.wait(0.5)
                end
                toTarget(CFrame.new(catPos + Vector3.new(0, 2.5, 4.0)))
                return
            end
            if (now - lastEliteQuestAt) >= 3 then
                lastEliteQuestAt = now
                safeCommF("EliteHunter")
                task.wait(0.4)
            end
            return
        end
        elite = elite or findEliteBoss()
        if elite then
            setDkStatus("⚔️ Đang hạ Boss Elite " .. tostring(elite.Name) .. " săn God's Chalice...")
            if elite.Parent == ReplicatedStorage then
                local root = elite:FindFirstChild("HumanoidRootPart") or elite.PrimaryPart
                if root then
                    toTarget(CFrame.new(root.Position + Vector3.new(0, 18, 0)), function()
                        local live = findEliteBoss()
                        return (not _G.AutoDoughKing) or (live ~= nil and live.Parent ~= ReplicatedStorage)
                    end)
                end
            else
                engageTarget(elite, elite.Name, _G.SelectWeapon, false)
            end
            return
        end
        -- Đang giữ NV Boss Elite (vd: Diablo / Deandre / Urban) nhưng Boss ở đảo xa bị StreamingEnabled ẩn -> rà 4 đảo spawn Boss Elite!
        clearFarmTarget()
        dkState.elitePatrolIdx = (dkState.elitePatrolIdx % #DK_CFG.ELITE_PATROL) + 1
        setDkStatus("🔍 Đang giữ NV Boss Elite — rà tìm Diablo/Deandre/Urban đảo " .. dkState.elitePatrolIdx .. "/4 để lấy God's Chalice...")
        toTarget(CFrame.new(DK_CFG.ELITE_PATROL[dkState.elitePatrolIdx]), function()
            local live = findEliteBoss()
            return (not _G.AutoDoughKing) or (not hasActiveEliteQuestNow()) or (live ~= nil and live.Parent ~= ReplicatedStorage) or (findDoughKingBoss() ~= nil)
        end)
    end

    local function stepAutoDoughKing()
        local lv = getPlayerLevel()
        if lv < 1500 then
            setDkStatus("⚠️ Cần đạt cấp 1500+ và vào Biển 3 để săn Boss Dough King (hiện tại Lv." .. lv .. ").")
            return
        end
        if WorldSea ~= 3 then
            setDkStatus("🌊 Đang tự chuyển sang Biển 3 (Sea of Treats) để săn Boss Dough King...")
            if (os.clock() - dkState.lastTravelSea3At) >= 8 then
                dkState.lastTravelSea3At = os.clock()
                safeCommF("TravelZou")
            end
            return
        end

        -- Ưu tiên 0: DOUGH KING đang sống -> vào thẳng Gương Không Gian (Dimensional Shift) đánh ngay!
        local dkBoss = findDoughKingBoss()
        if dkBoss then
            RuntimeEnv.HAOTOOL_HOP_POST_REWARD_UNTIL = os.clock() + 5.0
            setDkStatus("👑 PHÁT HIỆN DOUGH KING — đang vào Gương Không Gian (Dimensional Shift) tiêu diệt!")
            engageDimensionalShiftBoss(dkBoss, function() return not _G.AutoDoughKing end)
            return
        end

        local sweetTool, godsTool, cocoaCount = getDoughKingInventoryState(false)
        local modeStr = tostring(_G.DoughKingMode or DK_CFG.MODES[1])
        local isHopMode = modeStr:find("Hop Server", 1, true) ~= nil
        local isOnly500Mode = modeStr:find("Chỉ Dọn 500", 1, true) ~= nil

        -- Ưu tiên 1: Đang giữ God's Chalice -> cày nốt Ca Cao nếu < 10 rồi ghép Sweet Chalice ngay tại Sweet Crafter!
        if godsTool and not sweetTool then
            if cocoaCount < 10 then
                farmCocoaStep(cocoaCount, true)
            else
                craftSweetChaliceStep(godsTool)
            end
            return
        end

        -- Ưu tiên 2: Đang giữ Sweet Chalice -> dọn nốt 500 quái Cake Land & triệu hồi DOUGH KING tại drip_mama!
        if sweetTool then
            local regularCP = findCakePrinceOnlyBoss()
            if regularCP then
                setDkStatus("🍰 Đã có Sweet Chalice nhưng Cake Prince thường đang mở — đang dọn nhanh để reset cổng cho Dough King...")
                engageDimensionalShiftBoss(regularCP, function() return (not _G.AutoDoughKing) or (findDoughKingBoss() ~= nil) end)
                return
            end
            local spMode, spRem = queryCakeSpawnerCounter(false)
            if spMode == "ready" then
                summonDoughKingAtDripMama(sweetTool)
            elseif spMode == "portal_open" then
                setDkStatus("👑 Cổng Gương vừa mở — đang kiểm tra Dough King trong Dimensional Shift...")
                toTarget(CFrame.new(DK_CFG.BIG_MIRROR_POS))
            else
                local remLabel = spRem and tostring(spRem) or "?"
                farmCakeLandMobsStep("🍰 Đã cầm Sweet Chalice — đang dọn quái Cake Land (còn " .. remLabel .. "/500) để triệu hồi Dough King!")
            end
            return
        end

        -- Ưu tiên 3: Chưa có Chén Thánh -> chờ đọc kho thành công ít nhất 1 lần trước khi quyết định cày Bột Cacao!
        if (not isOnly500Mode) and (not dkState.invLoaded) then
            setDkStatus("⏳ Đang đọc Kho Vật Phẩm kiểm tra Bột Cacao Diệu Kì & Chén Thánh...")
            return
        end

        if (not isOnly500Mode) and cocoaCount < 10 then
            farmCocoaStep(cocoaCount, false)
            return
        end

        -- Cầu nguyện bia mộ Haunted Castle vào ban đêm (tăng cơ hội rơi miễn phí God's Chalice)
        if not isOnly500Mode then
            local clockTime = tonumber(Lighting.ClockTime) or 12
            if (clockTime >= 18 or clockTime < 6) and (os.clock() - dkState.lastPrayAt) >= 600 then
                dkState.lastPrayAt = os.clock()
                safeCommF("gravestoneEvent", 2)
                task.wait(0.25)
                if findHeldChaliceTools() then return end
            end

            local elite = findEliteBoss()
            local holdingElite = hasActiveEliteQuestNow()
            if (not elite) and (not holdingElite) and (os.clock() - dkState.lastEliteProbeAt) >= 55 then
                dkState.lastEliteProbeAt = os.clock()
                safeCommF("EliteHunter")
                task.wait(0.25)
                holdingElite = hasActiveEliteQuestNow()
                elite = findEliteBoss()
            end
            if elite or holdingElite then
                activeEliteBoss = elite
                stepDoughKingEliteHunt(elite)
                return
            end
        end

        if isHopMode then
            collectSea3ChestStep(true)
            return
        end

        -- Chế độ Toàn trình hoặc Chỉ Dọn 500 Quái: dọn sẵn quái Cake Land tới ngưỡng chốt an toàn (485/500)
        local spMode, spRem = queryCakeSpawnerCounter(false)
        local safeBuf = (_G.DoughKingSafeBuffer ~= false) and 15 or 0
        if spMode == "killing" and spRem and spRem > safeBuf then
            local note = safeBuf > 0 and (" · chốt an toàn ở " .. safeBuf .. " chờ Chén") or " · dọn sát 500/500"
            farmCakeLandMobsStep("🍰 Đang dọn sẵn quái Cake Land (còn " .. spRem .. "/500" .. note .. ")...")
            return
        end

        if not isOnly500Mode then
            collectSea3ChestStep(false)
            setDkStatus(string.format(
                "🏆 Đã chuẩn bị %d/10 Ca Cao & dọn sẵn %s quái Cake — đang nhặt Rương & canh Elite Boss săn God's Chalice...",
                cocoaCount,
                spRem and (tostring(500 - spRem) .. "/500") or "gần đủ"
            ))
        else
            local hoverPos = DK_CFG.DRIP_MAMA_POS + Vector3.new(0, 32, 0)
            local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not myRoot or (myRoot.Position - hoverPos).Magnitude > 60 then
                toTarget(CFrame.new(hoverPos))
            else
                holdWaitHover(hoverPos)
            end
            setDkStatus("⏳ Đã dọn tới ngưỡng (" .. tostring(spRem or 0) .. " con còn lại) — đang chờ Sweet Chalice / đồng đội mở cổng Dough King!")
        end
    end

    function EventModule.GetDoughKingModes()
        return DK_CFG.MODES
    end

    function EventModule.GetDoughKingStatus(forceRefresh)
        if WorldSea ~= 3 then
            return "Hiện đang ở Biển " .. tostring(WorldSea) .. " (bật Auto Dough King sẽ tự bay sang Biển 3 nếu Lv ≥ 1500).\n" .. tostring(dkState.status)
        end
        local sweetTool, godsTool, cocoaCount, hasFractal = getDoughKingInventoryState(forceRefresh == true)
        local spMode, spRem = queryCakeSpawnerCounter(forceRefresh == true)
        local dkAlive = findDoughKingBoss() ~= nil
        local chaliceStr = sweetTool and "🍰 Sweet Chalice (SẴN SÀNG MỞ DOUGH KING)"
            or (godsTool and "🏆 God's Chalice (cần đủ 10 Ca Cao để ghép)" or "Chưa có Chén Thánh")
        local killStr = spMode == "ready" and "500/500 (SẴN SÀNG MỞ CỔNG!)"
            or (spMode == "portal_open" and "Cổng Gương đang mở!"
            or (spRem and string.format("%d/500 (còn %d con)", math.max(0, 500 - spRem), spRem) or "Chưa đọc được"))
        return string.format(
            "Boss Dough King: %s • Mirror Fractal: %s\nBột Cacao Diệu Kì: %d/10 • Chén: %s\nTiến độ Cake Land: %s\nTrạng thái: %s",
            dkAlive and "👑 ĐANG XUẤT HIỆN!" or "Chưa mở",
            hasFractal and "✅ Đã có" or "Chưa có",
            cocoaCount,
            chaliceStr,
            killStr,
            tostring(dkState.status)
        )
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

        local dkLive = findDoughKingBoss()
        if dkLive then
            table.insert(activeList, "👑 DOUGH KING (Vua Bột — Gương Không Gian)")
            notifyOnce("DoughKing", "👑 DOUGH KING XUẤT HIỆN!", "Boss Dough King (Vua Bột) đang mở trong Gương Không Gian (Cake Land)!")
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
        if _G.AutoDoughKing and (WorldSea == 3 or getPlayerLevel() >= 1500) then
            return "dough_king"
        end
        if _G.AutoEliteHunter and WorldSea == 3 then
            local qTxt = string.lower(tostring(getActiveQuestText() or ""))
            local holdingEliteQ = qTxt ~= "" and (qTxt:find("diablo", 1, true) or qTxt:find("deandre", 1, true) or qTxt:find("urban", 1, true))
            if (activeEliteBoss and activeEliteBoss.Parent) or holdingEliteQ then
                return "elite_hunter"
            end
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
                or _G.AutoEventBoss or _G.AutoPirateRaid or _G.AutoEliteHunter or _G.AutoCakePrince or _G.AutoDoughKing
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
                or _G.AutoEventBoss or _G.AutoPirateRaid or _G.AutoEliteHunter or _G.AutoCakePrince or _G.AutoDoughKing
            local mode = anyEventToggle and getActiveMovementMode() or nil
            local isEventMode = mode == "event_darkbeard" or mode == "event_cursed_captain"
                or mode == "event_awakened_boss" or mode == "event_magnet" or mode == "event_holiday"
                or mode == "event_boss" or mode == "pirate_raid" or mode == "elite_hunter"
                or mode == "cake_prince" or mode == "dough_king"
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
                    local qText = string.lower(tostring(getActiveQuestText() or ""))
                    local hasEliteQ = qText ~= "" and (qText:find("diablo", 1, true) or qText:find("deandre", 1, true)
                        or qText:find("urban", 1, true) or qText:find("elite", 1, true)
                        or qText:find("tinh nhuệ", 1, true) or qText:find("tinh nhue", 1, true) or qText:find("tinh anh", 1, true))
                    if (qText ~= "" or hasClassicQuestGuiVisible()) and not hasEliteQ and (now - lastEliteAbandonAt) >= 4 then
                        lastEliteAbandonAt = now
                        abandonQuest()
                        acceptedQuestSignature = nil
                        task.wait(0.35)
                    end
                    -- Bắt buộc ra gặp Mèo Thợ Săn Tinh Nhuệ (Castle on the Sea) nhận nhiệm vụ trước khi đi đánh Boss Elite!
                    if not hasEliteQ then
                        local catPos = Vector3.new(-5419, 314, -2801)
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
                        if hrp and (hrp.Position - catPos).Magnitude > 20 then
                            if (hrp.Position - catPos).Magnitude > 2600 then
                                safeCommF("requestEntrance", Vector3.new(-5075.509, 314.515, -3150.022))
                                task.wait(0.55)
                            end
                            toTarget(CFrame.new(catPos + Vector3.new(0, 2.5, 4.0)))
                            return
                        end
                        if now - lastEliteQuestAt >= 3 then
                            lastEliteQuestAt = now
                            safeCommF("EliteHunter")
                            task.wait(0.4)
                        end
                        local qAfter = string.lower(tostring(getActiveQuestText() or ""))
                        hasEliteQ = qAfter ~= "" and (qAfter:find("diablo", 1, true) or qAfter:find("deandre", 1, true)
                            or qAfter:find("urban", 1, true) or qAfter:find("elite", 1, true)
                            or qAfter:find("tinh nhuệ", 1, true) or qAfter:find("tinh nhue", 1, true) or qAfter:find("tinh anh", 1, true))
                        if not hasEliteQ then return end
                    end
                    local elite = findEliteBoss()
                    activeEliteBoss = elite
                    if elite then
                        if elite.Parent == ReplicatedStorage then
                            local root = elite:FindFirstChild("HumanoidRootPart") or elite:FindFirstChild("UpperTorso") or elite.PrimaryPart
                            local dest = root and root.Position or nil
                            if not dest then
                                local okP, cf = pcall(function() return elite:GetPivot() end)
                                if okP and cf then dest = cf.Position end
                            end
                            if dest and dest.Magnitude > 50 then
                                toTarget(CFrame.new(dest + Vector3.new(0, 18, 0)), function()
                                    local live = findEliteBoss()
                                    return (not _G.AutoEliteHunter) or (live ~= nil and live.Parent ~= ReplicatedStorage)
                                end)
                                return
                            end
                        else
                            engageTarget(elite, elite.Name, _G.SelectWeapon, false)
                            return
                        end
                    end
                    -- Boss Elite đang bị StreamingEnabled ẩn ở đảo xa -> rà tuần tự 4 đảo spawn Boss Elite (Turtle / Hydra / Great Tree / Port Town)
                    local patrolSpots = {
                        Vector3.new(-12548, 355, -7481),
                        Vector3.new(5300, 625, -450),
                        Vector3.new(2350, 95, -6450),
                        Vector3.new(-290, 68, 5368),
                    }
                    RuntimeEnv._eliteEvtIdx = ((tonumber(RuntimeEnv._eliteEvtIdx) or 0) % #patrolSpots) + 1
                    toTarget(CFrame.new(patrolSpots[RuntimeEnv._eliteEvtIdx]), function()
                        local live = findEliteBoss()
                        return (not _G.AutoEliteHunter) or (live ~= nil and live.Parent ~= ReplicatedStorage)
                    end)
                end)
            elseif mode == "dough_king" then
                runFeature("Auto Dough King", stepAutoDoughKing)
            elseif mode == "cake_prince" then
                runFeature("Auto Cake Prince", function()
                    local liveBoss = findDoughKingBoss() or findCakePrinceOnlyBoss()
                    if liveBoss then
                        engageDimensionalShiftBoss(liveBoss, function() return not _G.AutoCakePrince end)
                        return
                    end
                    local spMode = queryCakeSpawnerCounter(false)
                    if spMode == "ready" and _G.AutoDoughKing ~= true then
                        local npc, dPos = findLiveNpcByKeywords({"drip_mama", "cake"}, DK_CFG.DRIP_MAMA_POS)
                        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                        if hrp and (hrp.Position - dPos).Magnitude > 16 then
                            toTarget(CFrame.new(dPos + Vector3.new(0, 2.5, 3.5)))
                            return
                        end
                        safeCommF("CakePrinceSpawner")
                        clickDialogueConfirmOnce(npc)
                        dkState.spawnerAt = 0
                        task.wait(0.5)
                        return
                    end
                    local target, isBoss = findCakeTarget()
                    if target then
                        if isBoss then
                            engageDimensionalShiftBoss(target, function() return not _G.AutoCakePrince end)
                        else
                            engageTarget(target, target.Name, _G.SelectWeapon, false)
                        end
                    else
                        toTarget(CFrame.new(CAKE_LAND_POS))
                    end
                end)
            end
        end
    end)
end)()
