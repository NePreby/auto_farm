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

    local function engageSpawnedBoss(boss, isCursedShip, fallbackPos)
        if not boss then return end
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
