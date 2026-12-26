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
        cocoaSource = "",
        lastGcScanAt = 0,
        netInvRemote = nil,
        netInvScanned = false,
        knownSweetToolRef = nil,
        craftTriesForRef = nil,
        craftTryCount = 0,
        needCocoaUntil = 0,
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
        "Tyrant of the Skies", "Krampus", "The Great Pumpkin", "Hellfire", "Unbound Werewolf"
    }
    local HOLIDAY_ITEM_KEYWORDS = {
        "gift", "present", "christmas", "holiday", "candy", "stocking", "ornament", "easter", "egg", "pumpkin"
    }
    local HOLIDAY_MOB_KEYWORDS = {
        "elf", "elf thief", "elf thieves", "gift thief", "present thief", "christmas thief", "holiday thief",
        "intrud", "festive", "boxed snowman", "evil snowman", "frosty snowman", "santa",
        "grinch", "pumpkin", "reindeer", "krampus", "holiday",
        "mimic", "greedy", "naughty", "toy", "nutcracker", "gingerbread", "goblin",
        "goon", "boxed", "runaway", "sneaky", "mischief",
        "shipment", "coal",
        "gift", "present", "evil elf", "wicked elf",
        "kẻ trộm quà", "ke trom qua", "trộm quà", "trom qua",
        "yêu tinh độc ác", "yeu tinh doc ac", "yêu tinh", "yeu tinh",
        "người tuyết hộp quà", "nguoi tuyet hop qua", "hộp quà", "hop qua",
    }

    local regularQuestMobSet = nil
    local function isRegularQuestMobName(rawName)
        if not rawName or rawName == "" then return false end
        local low = string.lower(tostring(rawName))
        if low:find("sweet thief", 1, true) or low:find("hải tặc kẹo ngọt", 1, true)
            or low:find("candy pirate", 1, true) or low:find("candy rebel", 1, true)
            or low:find("snow demon", 1, true) or low:find("cake guard", 1, true)
            or low:find("lính gác bánh", 1, true) or low:find("linh gac banh", 1, true)
            or low:find("cookie crafter", 1, true) or low:find("baking staff", 1, true)
            or low:find("head baker", 1, true) or low:find("đầu bếp trưởng", 1, true)
            or low:find("nhân viên làm bánh", 1, true) or low:find("thợ bánh", 1, true)
            or low:find("cocoa warrior", 1, true) or low:find("chocolate bar", 1, true)
            or low:find("chiến binh ca cao", 1, true) or low:find("hải tặc kẹo", 1, true)
            or low:find("quân kẹo", 1, true) or low:find("quỷ tuyết", 1, true) then
            return true
        end
        if not regularQuestMobSet then
            regularQuestMobSet = {}
            local normFn = type(normalizeMobName) == "function" and normalizeMobName or function(s) return string.lower(tostring(s or "")) end
            for _, tbl in ipairs({ QuestsSea1, QuestsSea2, QuestsSea3 }) do
                if type(tbl) == "table" then
                    for _, q in ipairs(tbl) do
                        if q.MobName then
                            regularQuestMobSet[normFn(q.MobName)] = true
                        end
                    end
                end
            end
        end
        local normFn = type(normalizeMobName) == "function" and normalizeMobName or function(s) return string.lower(tostring(s or "")) end
        return regularQuestMobSet[normFn(rawName)] == true
    end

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
    local activeKrampusBoss = nil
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

    local function checkHourlyPresentAnnouncementText(rawText)
        if type(rawText) ~= "string" or #rawText < 6 then return end
        local low = string.lower(rawText)
        -- Bắt thông báo mẻ quà Santa mới: "Ông Già Noel có mẻ quà mới! Bạn có thể giao thêm 8 món nữa."
        if low:find("mẻ quà mới", 1, true) or low:find("giao thêm 8", 1, true)
            or low:find("new batch", 1, true) or low:find("deliver 8", 1, true) then
            RuntimeEnv.HAOTOOL_SANTA_BATCH_READY = true
            return
        end
        local isGiftEvent = (
            (low:find("sự kiện quà tặng", 1, true) ~= nil)
            or (low:find("su kien qua tang", 1, true) ~= nil)
            or (low:find("present event", 1, true) ~= nil)
            or (low:find("gift event", 1, true) ~= nil)
            or (low:find("presents have", 1, true) ~= nil)
            or (low:find("gifts have", 1, true) ~= nil)
            or ((low:find("quà noel", 1, true) ~= nil or low:find("hộp quà", 1, true) ~= nil)
                and (low:find("bắt đầu", 1, true) ~= nil or low:find("phút", 1, true) ~= nil or low:find("đã rơi", 1, true) ~= nil))
        )
        if not isGiftEvent then return end
        local mins = tonumber(low:match("(%d+)%s*phút")) or tonumber(low:match("(%d+)%s*phut"))
            or tonumber(low:match("(%d+)%s*minute")) or tonumber(low:match("(%d+)%s*min"))
        if not mins then
            if low:find("đã bắt đầu", 1, true) or low:find("has started", 1, true)
                or low:find("dropped", 1, true) or low:find("đã rơi", 1, true)
                or low:find("bắt đầu ngay", 1, true) or low:find("starting now", 1, true) then
                mins = 0
            else
                mins = 5
            end
        end
        mins = math.clamp(mins, 0, 15)
        local nowA = os.clock()
        local prevWindow = tonumber(RuntimeEnv.HAOTOOL_HOURLY_EVENT_UNTIL) or 0
        RuntimeEnv.HAOTOOL_HOURLY_EVENT_DROP_AT = nowA + (mins * 60)
        RuntimeEnv.HAOTOOL_HOURLY_EVENT_UNTIL = nowA + (mins * 60) + 420
        RuntimeEnv.HAOTOOL_HOURLY_EVENT_MINS = mins
        -- Chỉ reset cờ nhận quà & bấm xe trượt nếu đây là đợt sự kiện MỚI (cách nhau > 90s sau đợt cũ)
        if nowA > prevWindow - 30 then
            RuntimeEnv.HAOTOOL_HOURLY_NEW_WAVE_SEQ = (tonumber(RuntimeEnv.HAOTOOL_HOURLY_NEW_WAVE_SEQ) or 0) + 1
        end
        if _G.EventNotifier or _G.AutoChristmasEvent or _G.AutoFarmCandy then
            local msg = (mins > 1)
                and string.format("Sự kiện quà tặng sau %d phút — sẽ tự bấm hộp quà đi tuần lộc lên Cực Bắc lúc h:59.", mins)
                or "Sắp/đã đến giờ quà (:00)! Đang đi tuần lộc lên Cực Bắc nhận 1 Tặng Quà & Lưu Trữ."
            notify("🎁 Sự kiện Quà Noel mỗi giờ", msg, 7)
        end
    end

    -- Lắng nghe thông báo Pirate Raid (Sea 3) & Sự kiện Quà tặng mỗi giờ (cả 3 Sea)
    task.spawn(function()
        task.wait(1.8)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        local lastCandyNotifPlain, lastCandyNotifAt = "", 0
        local function recordCandyNotification(txt)
            if type(txt) ~= "string" then return end
            local plain = txt:gsub("<[^>]+>", ""):gsub("&lt;", "<"):gsub("&gt;", ">")
            local low = string.lower(plain)
            if (low:find("đã nhận", 1, true) or low:find("received", 1, true) or low:find("got", 1, true))
                and (low:find("kẹo", 1, true) or low:find("keo", 1, true) or low:find("candy", 1, true)) then
                local nowC = os.clock()
                if plain == lastCandyNotifPlain and (nowC - lastCandyNotifAt) < 0.5 then
                    return
                end
                local amt = tonumber(low:match("%((%d+)x?%)")) or tonumber(low:match("(%d+)%s*x")) or tonumber(low:match("(%d+)%s*kẹo")) or tonumber(low:match("(%d+)%s*candy")) or 0
                if amt > 0 and amt <= 1000 then
                    lastCandyNotifPlain, lastCandyNotifAt = plain, nowC
                    RuntimeEnv.HAOTOOL_SESSION_CANDY_GAINED = (tonumber(RuntimeEnv.HAOTOOL_SESSION_CANDY_GAINED) or 0) + amt
                end
            end
        end
        local function handleAnnouncement(txt)
            recordCandyNotification(txt)
            if type(txt) == "string" then
                local plain = string.lower((txt:gsub("<[^>]+>", "")))
                if plain:find("xong hết rồi", 1, true) or plain:find("leo ngược lên ống khói", 1, true)
                    or plain:find("lên ống khói", 1, true) or plain:find("climb back up", 1, true)
                    or plain:find("climb up the chimney", 1, true) or plain:find("all done here", 1, true) then
                    RuntimeEnv.HAOTOOL_CHIMNEY_ROOM_DONE = true
                end
            end
            if WorldSea == 3 and (_G.AutoPirateRaid or _G.EventNotifier) then
                checkPirateRaidAnnouncementText(txt)
            end
            if (_G.ChristmasHourlyPresents ~= false) and (_G.AutoChristmasEvent or _G.AutoFarmCandy or _G.EventNotifier) then
                checkHourlyPresentAnnouncementText(txt)
            end
        end
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            local notifGui = pg and pg:FindFirstChild("Notifications")
            if notifGui then
                trackConnection(notifGui.DescendantAdded:Connect(function(desc)
                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
                    if desc:IsA("TextLabel") then
                        task.defer(function()
                            if desc and desc.Parent and desc.Visible ~= false then handleAnnouncement(desc.Text) end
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
                    if msg and msg.Text then handleAnnouncement(msg.Text) end
                end))
            end
        end)
    end)

    local function isAliveMob(mob)
        if not mob or not mob.Parent then return false end
        local ghosts = RuntimeEnv.HAOTOOL_GHOST_MOBS
        if type(ghosts) == "table" and ghosts[mob] and os.clock() < ghosts[mob] then
            return false
        end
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
                if not low:find("fruit", 1, true)
                    and not (low:find("chest", 1, true) and not (low:find("gift", 1, true) or low:find("present", 1, true)))
                    and not low:find("beli", 1, true) and not low:find("coin", 1, true) and not low:find("treasure", 1, true) then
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
                if isAliveMob(mob) and not isRegularQuestMobName(mob.Name) then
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
        local charNow = Player.Character
        local bpNow = Player:FindFirstChildOfClass("Backpack")
        if dkState.knownSweetToolRef and dkState.knownSweetToolRef.Parent
            and (dkState.knownSweetToolRef.Parent == charNow or dkState.knownSweetToolRef.Parent == bpNow) then
            sweetTool = dkState.knownSweetToolRef
        else
            dkState.knownSweetToolRef = nil
        end
        for _, cont in ipairs({charNow, bpNow}) do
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
                        local isCup = norm:find("chalice", 1, true) ~= nil
                            or norm:find("chen", 1, true) ~= nil
                            or norm:find("coc", 1, true) ~= nil
                            or norm:find("ly ", 1, true) ~= nil
                            or norm:find("dai thanh", 1, true) ~= nil
                        local isSweetMod = norm:find("sweet", 1, true) ~= nil
                            or norm:find("ngot", 1, true) ~= nil
                            or norm:find("cacao", 1, true) ~= nil
                            or norm:find("cocoa", 1, true) ~= nil
                            or norm:find("socola", 1, true) ~= nil
                            or norm:find("so-co-la", 1, true) ~= nil
                        if norm:find("sweet chalice", 1, true) or (isCup and isSweetMod) then
                            sweetTool = sweetTool or item
                        elseif (norm:find("god's chalice", 1, true)
                            or norm:find("gods chalice", 1, true)
                            or norm:find("chen thanh", 1, true)
                            or norm:find("coc thanh", 1, true)
                            or norm:find("ly thanh", 1, true))
                            and (not isSweetMod) then
                            godsTool = godsTool or item
                        end
                    end
                end
            end
        end
        return sweetTool, godsTool
    end

    local function isCocoaText(norm)
        if type(norm) ~= "string" or norm == "" then return false end
        if norm:find("chalice", 1, true) or norm:find("chen", 1, true) or norm:find("coc ", 1, true) or norm:find("blox fruit", 1, true) then
            return false
        end
        return norm:find("conjured cocoa", 1, true) ~= nil
            or norm:find("conjuredcocoa", 1, true) ~= nil
            or norm:find("bot cacao", 1, true) ~= nil
            or norm:find("cacao", 1, true) ~= nil
            or norm:find("cocoa", 1, true) ~= nil
            or norm:find("ca cao", 1, true) ~= nil
    end

    local function isFractalText(norm)
        if type(norm) ~= "string" or norm == "" then return false end
        return norm:find("mirror fractal", 1, true) ~= nil
            or norm:find("mirrorfractal", 1, true) ~= nil
            or norm:find("manh guong", 1, true) ~= nil
            or norm:find("manh vo guong", 1, true) ~= nil
            or norm:find("phan canh guong", 1, true) ~= nil
            or norm:find("guong phan", 1, true) ~= nil
    end

    local function scanInventoryTableDeep(tbl, depth, visited, outCocoa, outFractal)
        if type(tbl) ~= "table" or depth <= 0 or visited[tbl] then
            return outCocoa, outFractal
        end
        visited[tbl] = true
        for key, val in pairs(tbl) do
            if type(key) == "string" and type(val) == "number" then
                local kn = normViText(key)
                if isCocoaText(kn) and val >= 0 and val <= 9999 then
                    outCocoa = math.max(outCocoa, math.floor(val))
                elseif isFractalText(kn) and val > 0 then
                    outFractal = true
                end
            elseif type(val) == "table" then
                local rawParts = {}
                if type(key) == "string" then table.insert(rawParts, key) end
                for _, fName in ipairs({ "Name", "name", "DisplayName", "OriginalName", "ItemName", "Id", "id", "Key" }) do
                    local fv = rawget(val, fName)
                    if type(fv) == "string" and fv ~= "" then
                        table.insert(rawParts, fv)
                    end
                end
                local n = normViText(table.concat(rawParts, " "))
                local rawCnt = rawget(val, "Count") or rawget(val, "count") or rawget(val, "Amount")
                    or rawget(val, "amount") or rawget(val, "Quantity") or rawget(val, "quantity")
                    or rawget(val, "Stack") or rawget(val, "Value")
                local itemType = normViText(tostring(rawget(val, "Type") or rawget(val, "type") or ""))
                if itemType ~= "blox fruit" and isCocoaText(n) then
                    local cnt = (rawCnt ~= nil) and (tonumber(rawCnt) or 0) or 1
                    if cnt >= 0 and cnt <= 9999 then
                        outCocoa = math.max(outCocoa, math.floor(cnt))
                    end
                elseif isFractalText(n) then
                    local cnt = (rawCnt ~= nil) and (tonumber(rawCnt) or 0) or 1
                    if cnt > 0 then outFractal = true end
                end
                if depth > 1 then
                    outCocoa, outFractal = scanInventoryTableDeep(val, depth - 1, visited, outCocoa, outFractal)
                end
            end
        end
        return outCocoa, outFractal
    end

    local function scanPlayerFoldersForMaterials(outCocoa, outFractal)
        pcall(function()
            for attrName, attrVal in pairs(Player:GetAttributes()) do
                if type(attrVal) == "number" then
                    local an = normViText(attrName)
                    if isCocoaText(an) then outCocoa = math.max(outCocoa, math.floor(attrVal))
                    elseif isFractalText(an) and attrVal > 0 then outFractal = true end
                end
            end
            for _, folderName in ipairs({ "Data", "Inventory", "Materials" }) do
                local root = Player:FindFirstChild(folderName)
                if root then
                    for _, desc in ipairs(root:GetDescendants()) do
                        if desc:IsA("IntValue") or desc:IsA("NumberValue") then
                            local dn = normViText(desc.Name)
                            if isCocoaText(dn) then outCocoa = math.max(outCocoa, math.floor(desc.Value))
                            elseif isFractalText(dn) and desc.Value > 0 then outFractal = true end
                        end
                    end
                end
            end
        end)
        return outCocoa, outFractal
    end

    local function scanPlayerGuiForMaterials(outCocoa, outFractal)
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            if not pg then return end
            for _, gui in ipairs(pg:GetChildren()) do
                if gui:IsA("ScreenGui") then
                    local gl = string.lower(gui.Name)
                    if (not gl:find("haotool", 1, true)) and (not gl:find("chat", 1, true))
                        and (not gl:find("touchgui", 1, true)) and (not gl:find("topbar", 1, true)) then
                        for _, desc in ipairs(gui:GetDescendants()) do
                            local matchedCocoa = false
                            local matchedFractal = false
                            local dn = normViText(desc.Name or "")
                            if isCocoaText(dn) then matchedCocoa = true
                            elseif isFractalText(dn) then matchedFractal = true end
                            if (not matchedCocoa) and (not matchedFractal) and (desc:IsA("TextLabel") or desc:IsA("TextButton")) then
                                local tn = normViText(desc.Text or "")
                                if isCocoaText(tn) then matchedCocoa = true
                                elseif isFractalText(tn) then matchedFractal = true end
                            end
                            if matchedCocoa then
                                local host = desc:IsA("GuiObject") and desc or desc.Parent
                                local searchNodes = { host, host and host.Parent, host and host.Parent and host.Parent }
                                for _, node in ipairs(searchNodes) do
                                    if node and node:IsA("GuiObject") then
                                        for _, sub in ipairs(node:GetDescendants()) do
                                            if sub:IsA("TextLabel") and type(sub.Text) == "string" then
                                                local num = tonumber(sub.Text:match("^%s*[xX]?(%d+)%s*$"))
                                                if num and num >= 1 and num <= 9999 then
                                                    outCocoa = math.max(outCocoa, num)
                                                    break
                                                end
                                            end
                                        end
                                        if outCocoa > 0 then break end
                                    end
                                end
                            elseif matchedFractal then
                                outFractal = true
                            end
                        end
                    end
                end
            end
        end)
        return outCocoa, outFractal
    end

    local function scanClientGcInventoryStore(outCocoa, outFractal)
        if type(getgc) ~= "function" then return outCocoa, outFractal end
        pcall(function()
            local objs = getgc(true)
            if type(objs) ~= "table" then return end
            for i = 1, #objs do
                local t = objs[i]
                if type(t) == "table" then
                    -- Dạng 1: Object vật phẩm kho thật { Name/DisplayName = "Conjured Cocoa" / "Bột Cacao Diệu Kì", Count = 12, Type/Rarity/... }
                    local nm = rawget(t, "Name") or rawget(t, "DisplayName") or rawget(t, "OriginalName") or rawget(t, "ItemName")
                    if type(nm) == "string" then
                        local hasInvMeta = rawget(t, "Type") ~= nil or rawget(t, "Rarity") ~= nil
                            or rawget(t, "Texture") ~= nil or rawget(t, "Icon") ~= nil
                            or rawget(t, "Category") ~= nil or rawget(t, "Equipped") ~= nil
                        if hasInvMeta then
                            local norm = normViText(nm)
                            local rawCnt = rawget(t, "Count") or rawget(t, "Amount") or rawget(t, "Quantity") or rawget(t, "Value")
                            if type(rawCnt) == "number" and rawCnt >= 1 and rawCnt <= 9999 then
                                if isCocoaText(norm) then
                                    outCocoa = math.max(outCocoa, math.floor(rawCnt))
                                elseif isFractalText(norm) then
                                    outFractal = true
                                end
                            elseif isFractalText(norm) and rawCnt == nil then
                                outFractal = true
                            end
                        end
                    else
                        -- Dạng 2: Bảng từ điển vật liệu người chơi { ["Conjured Cocoa"] = 12, ["Scrap Metal"] = 15, ... } (>= 4 key số -> không phải bảng công thức tĩnh!)
                        local directVal = rawget(t, "Conjured Cocoa") or rawget(t, "ConjuredCocoa") or rawget(t, "Bột Cacao Diệu Kì")
                        if type(directVal) == "number" and directVal >= 1 and directVal <= 9999 then
                            local numKeys = 0
                            for k, v in pairs(t) do
                                if type(k) == "string" and type(v) == "number" then
                                    numKeys = numKeys + 1
                                    if numKeys >= 4 then break end
                                end
                            end
                            if numKeys >= 4 then
                                outCocoa = math.max(outCocoa, math.floor(directVal))
                                local mf = rawget(t, "Mirror Fractal") or rawget(t, "MirrorFractal")
                                if type(mf) == "number" and mf > 0 then outFractal = true end
                            end
                        end
                    end
                end
            end
        end)
        return outCocoa, outFractal
    end

    local function getDoughKingInventoryState(forceRefresh)
        local sweetTool, godsTool = findHeldChaliceTools()
        local now = os.clock()
        if forceRefresh or (not dkState.invLoaded) or (now - dkState.invAt) >= 3.0 then
            local cocoa, fractal = 0, dkState.hasFractal
            local gotAnySource = false

            -- Nguồn 1: CommF_("getInventory") quét đệ quy sâu (hỗ trợ cả bảng lồng / từ điển Update 30)
            local okInv, inv = safeCommF("getInventory")
            if okInv and type(inv) == "table" then
                gotAnySource = true
                cocoa, fractal = scanInventoryTableDeep(inv, 4, {}, cocoa, fractal)
                if cocoa > 0 then dkState.cocoaSource = "CommF" end
            end

            -- Nguồn 2: Thư mục Player.Data / Inventory / Materials & Attributes
            if cocoa == 0 then
                cocoa, fractal = scanPlayerFoldersForMaterials(cocoa, fractal)
                if cocoa > 0 then dkState.cocoaSource = "PlayerData" end
            end

            -- Nguồn 3: RemoteFunction trong ReplicatedStorage.Modules.Net (Update 27–30)
            if cocoa == 0 then
                if not dkState.netInvScanned then
                    dkState.netInvScanned = true
                    local modules = ReplicatedStorage:FindFirstChild("Modules")
                    local net = modules and modules:FindFirstChild("Net")
                    if net then
                        for _, obj in ipairs(net:GetChildren()) do
                            if obj:IsA("RemoteFunction") then
                                local ln = string.lower(obj.Name)
                                if ln:find("inventory", 1, true) or ln:find("material", 1, true) then
                                    dkState.netInvRemote = obj
                                    break
                                end
                            end
                        end
                    end
                end
                if dkState.netInvRemote and dkState.netInvRemote.Parent then
                    local okN, resN = pcall(function() return dkState.netInvRemote:InvokeServer() end)
                    if okN and type(resN) == "table" then
                        gotAnySource = true
                        cocoa, fractal = scanInventoryTableDeep(resN, 4, {}, cocoa, fractal)
                        if cocoa > 0 then dkState.cocoaSource = "Net" end
                    end
                end
            end

            -- Nguồn 4: Đọc trực tiếp khung Kho Vật Phẩm (PlayerGui) khi React UI đã mount
            if cocoa == 0 then
                cocoa, fractal = scanPlayerGuiForMaterials(cocoa, fractal)
                if cocoa > 0 then
                    gotAnySource = true
                    dkState.cocoaSource = "UI"
                end
            end

            -- Nguồn 5: Đọc kho React Client (CHỈ chạy khi AutoDoughKing đang bật & KHÔNG bật MultiAccMode & RAM < 520MB, tối đa 90s/lần để chống tràn RAM Android/MuMu!)
            if cocoa == 0 and (_G.AutoDoughKing == true or forceRefresh == true)
                and _G.MultiAccMode ~= true
                and (now - dkState.lastGcScanAt) >= 90.0 then
                local memNow = (RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.GetMemoryMb and RuntimeEnv.HAOTOOL_PERF.GetMemoryMb()) or 0
                if memNow < 520 then
                    dkState.lastGcScanAt = now
                    cocoa, fractal = scanClientGcInventoryStore(cocoa, fractal)
                    if cocoa > 0 then
                        gotAnySource = true
                        dkState.cocoaSource = "ClientStore"
                    end
                end
            end

            if gotAnySource or cocoa > 0 then
                dkState.invAt = now
                dkState.invLoaded = true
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
        local npc, targetPos = findLiveNpcByKeywords({"sweet crafter", "tho lam keo", "nghe nhan keo"}, DK_CFG.SWEET_CRAFTER_POS)
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        setDkStatus("🍰 Đang cầm God's Chalice — bay tới Sweet Crafter (Đảo Sô-cô-la) ghép Sweet Chalice...")
        if hrp and (hrp.Position - targetPos).Magnitude > 14 then
            toTarget(CFrame.new(targetPos + Vector3.new(0, 2.5, 3.5)), function()
                return (not _G.AutoDoughKing) or (findDoughKingBoss() ~= nil)
            end)
            return
        end
        if (os.clock() - dkState.lastCraftAt) < 2.2 then return end
        dkState.lastCraftAt = os.clock()
        stopFarmMovement()

        if dkState.craftTriesForRef ~= godsTool then
            dkState.craftTriesForRef = godsTool
            dkState.craftTryCount = 0
        end
        dkState.craftTryCount = dkState.craftTryCount + 1

        local beforeTools = {}
        for _, cont in ipairs({Player.Character, Player:FindFirstChildOfClass("Backpack")}) do
            if cont then
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") then beforeTools[item] = true end
                end
            end
        end

        local okC = pcall(function()
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 8
            local c = Player.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h and godsTool and godsTool.Parent and godsTool.Parent ~= c then
                pcall(function() h:EquipTool(godsTool) end)
                task.wait(0.25)
            end
            safeCommF("SweetChaliceNpc", "2")
            safeCommF("SweetChaliceNpc", "1")
            safeCommF("SweetChaliceNpc")
            for _ = 1, 3 do
                clickDialogueConfirmOnce(npc)
                task.wait(0.30)
            end
            -- Dự phòng: nếu NPC yêu cầu God's Chalice nằm trong Balo thay vì cầm trên tay
            if godsTool and godsTool.Parent == Player.Character and h then
                pcall(function() h:UnequipTools() end)
                task.wait(0.20)
                safeCommF("SweetChaliceNpc", "2")
                safeCommF("SweetChaliceNpc")
                clickDialogueConfirmOnce(npc)
                task.wait(0.35)
            end
        end)
        RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0

        if okC then
            local sweetNow, godsStill = findHeldChaliceTools()
            if (not sweetNow) and (not godsStill) then
                -- Nếu God's Chalice đã biến mất và xuất hiện 1 Tool mới -> ghi nhận chính xác là Sweet Chalice bất kể tên dịch Tiếng Việt!
                for _, cont in ipairs({Player.Character, Player:FindFirstChildOfClass("Backpack")}) do
                    if cont then
                        for _, item in ipairs(cont:GetChildren()) do
                            if item:IsA("Tool") and not beforeTools[item] then
                                dkState.knownSweetToolRef = item
                                sweetNow = item
                                break
                            end
                        end
                    end
                    if sweetNow then break end
                end
            end
            if sweetNow then
                dkState.craftTryCount = 0
                dkState.needCocoaUntil = 0
                getDoughKingInventoryState(true)
                setDkStatus("🍰 Đã ghép thành công Sweet Chalice! Chuyển sang Cake Land dọn 500 quái mở Dough King...")
                notify("🍰 ĐÃ GHÉP SWEET CHALICE!", "Đã dùng God's Chalice + 10 Bột Cacao Diệu Kì ghép thành công Sweet Chalice!", 8)
                return
            end
        end

        if dkState.craftTryCount >= 2 then
            dkState.craftTryCount = 0
            local _, _, cocoaAfter = getDoughKingInventoryState(true)
            if cocoaAfter < 10 then
                dkState.needCocoaUntil = os.clock() + 45
                setDkStatus("🍫 Sweet Crafter chưa đủ 10 Bột Cacao Diệu Kì — đang cày bù 45s rồi quay lại ghép!")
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

        -- Ưu tiên 1: Đang giữ God's Chalice -> LUÔN thử qua Sweet Crafter ghép Sweet Chalice trước (để server xác nhận trực tiếp nếu đã có ≥ 10 Bột Cacao!), chỉ cày thêm nếu Sweet Crafter xác nhận thiếu!
        if godsTool and not sweetTool then
            if cocoaCount >= 10 or os.clock() >= (dkState.needCocoaUntil or 0) then
                craftSweetChaliceStep(godsTool)
            else
                farmCocoaStep(cocoaCount, true)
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

    -- ====== HỆ THỐNG SỰ KIỆN GIÁNG SINH 2026 & UPDATE 31 (NORTH POLE · QUÀ :00 · 8 ỐNG KHÓI · GIFT BOX · KRAMPUS · WINTER GACHA · FARM KẸO) ======
    local stepChristmasEvent, stepCandyMobFarm
    do
        local NORTH_POLE_FALLBACK = {
            [1] = Vector3.new(1080, 45, -1620),    -- Biển 1: Cạnh Frozen Village
            [2] = Vector3.new(-4950, 45, -1650),   -- Biển 2: Cạnh Cursed Ship / Graveyard
            [3] = Vector3.new(-1150, 35, -14446),  -- Biển 3: Candy Land / North Pole (Sea of Treats)
        }
        local SCIENTIST_SEA3_POS = Vector3.new(-5044, 316, -2812)

        local xmas = {
            status = nil,
            invAt = 0,
            candy = 0,
            candyKnown = false,
            invNilV31 = false,
            stockings = 0,
            ornaments = 0,
            carryingGift = false,
            lastSleighAt = 0,
            lastSantaAt = 0,
            lastSantaRetryAt = 0,
            activeDeliverySessionUntil = 0,
            hadCarryingGiftThisBatch = false,
            santaMissingUntil = 0,
            santaLastVisitedBatch = false,
            lastTreeElfAt = 0,
            nextAutoGachaAt = 0,
            nextAutoGachaUnix = 0,
            gachaCdLoaded = false,
            festiveStatus = nil,
            lastDeliverDoneAt = 0,
            candyCampIdx = 1,
            candyPatrolWaitUntil = 0,
            candyPatrolQuickAt = 0,
            visitedChimneys = setmetatable({}, { __mode = "k" }),
            ignoredHourlyDrops = setmetatable({}, { __mode = "k" }),
            ignoredBoxes = setmetatable({}, { __mode = "k" }),
            boxState = setmetatable({}, { __mode = "k" }),
            boxScanCache = {},
            boxScanAt = 0,
            lastBoxAttackAt = 0,
            lastBoxAttackPos = nil,
            waitSpawnAfterBreakUntil = 0,
            pendingDropCollectPos = nil,
            lastScanCount = 0,
            lastProbeNote = "",
            lastProbeFileAt = 0,
            krampusPortalScanAt = 0,
            krampusPortalObj = nil,
            krampusPortalPart = nil,
            northPoleMissingUntil = 0,
            northPoleWaitStartAt = 0,
            krampusWasAlive = false,
            krampusLastPos = nil,
            krampusCoverUntil = 0,
            krampusCoverCooldownAt = 0,
            krampusCrystalScanAt = 0,
            krampusCrystals = {},
            krampusLootUntil = 0,
            preBreakEnemies = setmetatable({}, { __mode = "k" }),
            activeBoxMobs = setmetatable({}, { __mode = "k" }),
            activeBoxMobWindowUntil = 0,
            boxHadMobKilledGrace = false,
            lastAliveBoxMobCount = 0,
            pedestalPos = nil,
            pedestalScanAt = 0,
            hourlyClaimedHourKey = -1,
            hourlyProbeHourKey = -1,
            chimneyState = "outside",
            chimneyEntryOutsidePos = nil,
            chimneyRoomOrigin = nil,
            chimneyRoomEnteredAt = 0,
            chimneyRoomNpcDone = false,
            chimneyNpcTries = 0,
            chimneyActiveKey = nil,
            chimneyProbeDone = false,
            chimneyExitTries = 0,
            hourlyWaveSeqSeen = 0,
            hourlyClaimedThisWindow = false,
            hourlySleighClickedAt = 0,
            sleighRideActiveUntil = 0,
            hourlyLastStoreTryAt = 0,
            hourlyDoneHoldUntil = 0,
        }

        local function setXmasStatus(msg)
            xmas.status = msg
            RuntimeEnv.HAOTOOL_CHRISTMAS_STATUS = xmas.status
        end

        function EventModule.ResetChristmasStatus()
            setXmasStatus(nil)
        end

        -- Lịch quà theo giờ ngắn hơn sự kiện Noel. Mốc kết thúc không phải một lượt quà.
        local PRESENT_START = 1798174800 -- 25/12/2026 05:00 UTC (Quà theo giờ)
        local PRESENT_END   = 1798340400 -- 27/12/2026 03:00 UTC (Kết thúc Quà theo giờ)
        local EVENT_END     = 1799038800 -- 04/01/2027 05:00 UTC (Kết thúc Sự kiện Noel 2026)
        local GACHA_END     = 1799989200 -- ~15/01/2027 05:00 UTC (Winter Gacha)

        local function readUnixTime(getTime)
            local ok, now = pcall(getTime)
            if ok and type(now) == "number" and now > 0 and now < math.huge then
                return math.floor(now)
            end
        end

        local function getHourlyPresentClock()
            local now = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
            if not now then return "unknown" end
            if now < PRESENT_START then return "before", PRESENT_START - now end
            if now >= PRESENT_END then return "ended" end

            -- Năm phút đầu chỉ đánh dấu lượt vừa tới. Đồng hồ luôn đếm tới lượt sau.
            local elapsed = (now - PRESENT_START) % 3600
            local nextIn = 3600 - elapsed
            local phase = elapsed < 300 and "recent" or "waiting"
            return phase, now + nextIn < PRESENT_END and nextIn or nil
        end

        local function safeAboveWaterPos(pos, minY)
            local floorY = minY or 35
            if not pos then return NORTH_POLE_FALLBACK[WorldSea] or NORTH_POLE_FALLBACK[3] end
            if type(pos.Y) == "number" and pos.Y < floorY then
                return Vector3.new(pos.X, floorY, pos.Z)
            end
            return pos
        end

        local function pickIslandSurfacePos(obj)
            if obj:IsA("BasePart") then
                local p = obj.Position
                if p and (type(p.Y) ~= "number" or p.Y >= 5) then
                    return p
                end
                return nil
            end
            if obj:IsA("Model") or obj:IsA("Folder") then
                local pp = obj:IsA("Model") and obj.PrimaryPart or nil
                if pp and pp.Position and (type(pp.Position.Y) ~= "number" or pp.Position.Y >= 5) then
                    return pp.Position
                end
                local bestPos, bestScore = nil, -1
                local scanned = 0
                for _, d in ipairs(obj:GetDescendants()) do
                    if d:IsA("BasePart") then
                        scanned = scanned + 1
                        local p = d.Position
                        if p and type(p.Y) == "number" and p.Y >= 5 and p.Y <= 350 then
                            local sz = d.Size and d.Size.Magnitude or 0
                            local sc = sz + (d.CanCollide and 15 or 0) + (d.Transparency < 0.9 and 10 or 0)
                            if sc > bestScore then
                                bestScore = sc
                                bestPos = p
                            end
                        end
                        if scanned >= 80 and bestPos then break end
                    end
                end
                if bestPos then return bestPos end
                local anyP = obj:FindFirstChildWhichIsA("BasePart", true)
                if anyP and anyP.Position then
                    return safeAboveWaterPos(anyP.Position, 35)
                end
            end
            return nil
        end

        local function findNorthPoleIsland()
            local map = workspace:FindFirstChild("Map")
            local wo = workspace:FindFirstChild("_WorldOrigin")
            local locs = wo and wo:FindFirstChild("Locations")
            -- Không khớp "candy land" vì Biển 3 có sẵn đảo Candy Land riêng dễ nhận nhầm thay North Pole!
            local kws = { "north pole", "northpole", "blox mas", "bloxmas", "christmas", "xmas", "santa", "winter" }
            for _, cont in ipairs({ map, locs, workspace }) do
                if cont then
                    for _, obj in ipairs(cont:GetChildren()) do
                        local ln = string.lower(obj.Name)
                        for _, kw in ipairs(kws) do
                            if ln:find(kw, 1, true) then
                                local pos = pickIslandSurfacePos(obj)
                                if pos then
                                    return (cont == map or cont == workspace) and obj or nil, safeAboveWaterPos(pos, 20)
                                end
                            end
                        end
                    end
                end
            end
            -- Dự phòng: tìm theo NPC Santa Claus / Tree Elf đang có mặt tại đảo North Pole
            local npcsFolder = workspace:FindFirstChild("NPCs")
            if npcsFolder then
                for _, npc in ipairs(npcsFolder:GetChildren()) do
                    local nl = string.lower(npc.Name)
                    if nl:find("santa", 1, true) or nl:find("tree elf", 1, true) then
                        local p = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart", true)
                        if p then
                            local matchedIsland = nil
                            if map then
                                local bestD = 750
                                for _, m in ipairs(map:GetChildren()) do
                                    local mp = m:IsA("BasePart") and m or m:FindFirstChildWhichIsA("BasePart", true)
                                    if mp then
                                        local d = (mp.Position - p.Position).Magnitude
                                        if d < bestD then
                                            bestD = d
                                            matchedIsland = m
                                        end
                                    end
                                end
                            end
                            return matchedIsland, safeAboveWaterPos(p.Position, 20)
                        end
                    end
                end
            end
            return nil, NORTH_POLE_FALLBACK[WorldSea] or NORTH_POLE_FALLBACK[3]
        end

        -- Số dư chỉ đến từ dữ liệu vật phẩm. Giá trên nút "250 Kẹo" không phải số dư.
        local function isCandyBalance(name)
            local key = string.lower(tostring(name)):gsub("[%s_%-]", "")
            return key == "candy" or key == "candies" or key == "christmascandy"
                or key == "christmascandies" or key == "candycount"
                or key == "eventcandy" or key == "holidaycandy"
                or key == "festivecandy" or key == "noelcandy"
                or key == "wintercandy" or key == "kẹo" or key == "keo"
        end

        local function dumpCandyProbe()
            local lines = { "HAOTOOL v6.3.2 CANDY PROBE @ Sea" .. tostring(WorldSea) }
            pcall(function()
                for idx, host in ipairs({ Player, getPlayerData and getPlayerData() or nil, Player.Character }) do
                    if host then
                        if host.GetAttributes then
                            for k, v in pairs(host:GetAttributes()) do
                                local lk = string.lower(tostring(k))
                                if lk:find("cand", 1, true) or lk:find("keo", 1, true) or lk:find("kẹo", 1, true)
                                    or lk:find("stock", 1, true) or lk:find("ornam", 1, true) or lk:find("xmas", 1, true)
                                    or lk:find("fest", 1, true) or lk:find("winter", 1, true) or lk:find("holiday", 1, true) then
                                    table.insert(lines, string.format("ATTR[%d] %s = %s", idx, tostring(k), tostring(v)))
                                end
                            end
                        end
                        for _, d in ipairs(host:GetDescendants()) do
                            if d:IsA("IntValue") or d:IsA("NumberValue") or d:IsA("StringValue") then
                                local ln = string.lower(d.Name)
                                if ln:find("cand", 1, true) or ln:find("keo", 1, true) or ln:find("kẹo", 1, true)
                                    or ln:find("stock", 1, true) or ln:find("ornam", 1, true) or ln:find("xmas", 1, true)
                                    or ln:find("fest", 1, true) or ln:find("winter", 1, true) or ln:find("holiday", 1, true) then
                                    table.insert(lines, string.format("VAL %s (%s) = %s", d:GetFullName(), d.ClassName, tostring(d.Value)))
                                end
                            end
                        end
                    end
                end
            end)
            pcall(function()
                local okInv, inv = safeCommF("getInventory")
                if okInv and type(inv) == "table" then
                    for key, entry in pairs(inv) do
                        local nm = (type(entry) == "table") and tostring(entry.Name or entry.name or key) or tostring(key)
                        local ln = string.lower(nm)
                        if ln:find("cand", 1, true) or ln:find("keo", 1, true) or ln:find("kẹo", 1, true)
                            or ln:find("stock", 1, true) or ln:find("ornam", 1, true) or ln:find("present", 1, true)
                            or ln:find("gift", 1, true) or ln:find("xmas", 1, true) or ln:find("fest", 1, true)
                            or ln:find("winter", 1, true) or ln:find("holiday", 1, true) then
                            local cnt = (type(entry) == "table") and (entry.Count or entry.count or entry.Amount or entry.amount or entry.Value) or entry
                            table.insert(lines, string.format("INV key=%s name=%s val=%s", tostring(key), nm, tostring(cnt)))
                        end
                    end
                end
            end)
            local payload = table.concat(lines, "\n")
            if type(writefile) == "function" then
                pcall(function()
                    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("HaoToolHub") then
                        makefolder("HaoToolHub")
                    end
                    writefile("HaoToolHub/candy_probe.txt", payload)
                end)
            end
            local cp = (type(setclipboard) == "function" and setclipboard) or (type(toclipboard) == "function" and toclipboard)
            if cp then pcall(cp, payload) end
            warn("[HAOTOOL CANDY PROBE]\n" .. payload)
            return payload, #lines - 1
        end

        local function readChristmasInventory(forceRefresh)
            local now = os.clock()
            local carriedGift = false
            local char = Player.Character
            local bp = Player:FindFirstChildOfClass("Backpack")
            for _, cont in ipairs({ char, bp }) do
                if cont then
                    for _, item in ipairs(cont:GetChildren()) do
                        if item:IsA("Tool") then
                            local ln = string.lower(item.Name)
                            if (ln:find("present", 1, true) or ln:find("gift", 1, true)
                                or ln:find("delivery", 1, true) or ln:find("santa", 1, true)
                                or ln:find("bag", 1, true))
                                and not ln:find("fruit", 1, true) then
                                carriedGift = true
                            end
                        end
                    end
                end
            end
            if not carriedGift and type(getActiveQuestText) == "function" then
                local okQ, qTxt = pcall(getActiveQuestText)
                if okQ and type(qTxt) == "string" and qTxt ~= "" then
                    local ql = string.lower(qTxt)
                    if ql:find("chimney", 1, true) or ql:find("ống khói", 1, true) or ql:find("ong khoi", 1, true)
                        or (ql:find("deliver", 1, true) and (ql:find("gift", 1, true) or ql:find("present", 1, true)))
                        or (ql:find("giao", 1, true) and ql:find("quà", 1, true)) then
                        carriedGift = true
                    end
                end
            end
            xmas.carryingGift = carriedGift

            if (not forceRefresh) and xmas.invAt > 0 and (now - xmas.invAt) < 5.0 then
                return xmas
            end
            xmas.invAt = now

            local candy, candySource
            local stocks, orns = xmas.stockings, xmas.ornaments
            pcall(function()
                for index, attrHost in ipairs({ Player, getPlayerData(), Player:FindFirstChild("leaderstats"), Player.Character }) do
                    if attrHost and attrHost.GetAttributes then
                        for k, v in pairs(attrHost:GetAttributes()) do
                            local lk = string.lower(tostring(k))
                            if isCandyBalance(lk) and tonumber(v) and tonumber(v) >= 0 then
                                candy, candySource = math.floor(tonumber(v)), "attribute:" .. index .. ":" .. lk
                            end
                        end
                    end
                end
                for _, host in ipairs({ getPlayerData(), Player:FindFirstChild("leaderstats") }) do
                    if host then
                        for _, d in ipairs(host:GetDescendants()) do
                            if d:IsA("IntValue") or d:IsA("NumberValue") then
                                local ln = string.lower(d.Name)
                                if isCandyBalance(ln) and d.Value >= 0 then
                                    candy, candySource = math.floor(d.Value), d
                                elseif ln:find("stocking", 1, true) then
                                    stocks = math.max(0, math.floor(tonumber(d.Value) or 0))
                                elseif ln:find("ornament", 1, true) then
                                    orns = math.max(0, math.floor(tonumber(d.Value) or 0))
                                end
                            end
                        end
                    end
                end
            end)

            local okInv, inv = safeCommF("getInventory")
            if okInv and inv == nil then
                xmas.invNilV31 = true
            elseif okInv and type(inv) == "table" then
                xmas.invNilV31 = false
                for key, entry in pairs(inv) do
                    if type(entry) == "table" then
                        local nm = string.lower(tostring(entry.Name or entry.name or key or ""))
                        local cnt = tonumber(entry.Count or entry.count or entry.Amount or entry.amount or entry.Value)
                        if isCandyBalance(nm) and cnt and cnt >= 0 then
                            candy, candySource = math.floor(cnt), "inventory:" .. nm
                        elseif nm:find("stocking", 1, true) then
                            stocks = math.floor(cnt or 1)
                        elseif nm:find("ornament", 1, true) then
                            orns = math.floor(cnt or 1)
                        end
                    elseif type(entry) == "number" and entry >= 0 then
                        local nm = string.lower(tostring(key or ""))
                        if isCandyBalance(nm) then
                            candy, candySource = math.floor(entry), "inventory_num:" .. nm
                        end
                    end
                end
            end
            xmas.candy, xmas.stockings, xmas.ornaments = candy or 0, stocks, orns
            xmas.candyKnown, xmas.candySource = candy ~= nil, candySource
            return xmas
        end

        local function triggerPromptOrTouch(targetObj, doTouch)
            if not targetObj or not targetObj.Parent then return false end
            local pFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
                or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
            local cFn = (type(fireclickdetector) == "function" and fireclickdetector)
                or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
            local tFn = (type(firetouchinterest) == "function" and firetouchinterest)
                or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)

            local fired = false
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            local nodes = targetObj:GetDescendants()
            table.insert(nodes, 1, targetObj)
            for _, d in ipairs(nodes) do
                if d.Parent then
                    if d:IsA("ProximityPrompt") and d.Enabled ~= false then
                        pcall(function()
                            local h = d.HoldDuration
                            d.HoldDuration = 0
                            if type(pFn) == "function" then
                                pFn(d)
                            else
                                d:InputHoldBegin()
                                task.wait(0.04)
                                d:InputHoldEnd()
                            end
                            d.HoldDuration = h
                        end)
                        fired = true
                    elseif d:IsA("ClickDetector") then
                        if type(cFn) == "function" then
                            pcall(function() cFn(d) end)
                            fired = true
                        end
                    elseif doTouch and hrp and hrp.Parent and d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") then
                        local tp = d.Parent
                        if type(tFn) == "function" then
                            pcall(function()
                                tFn(hrp, tp, 0)
                                task.wait(0.03)
                                if hrp.Parent and tp.Parent then tFn(hrp, tp, 1) end
                            end)
                        end
                        fired = true
                    end
                end
            end
            return fired
        end

        local function clickCompassSleighButton()
            local clicked, btnName = false, nil
            pcall(function()
                local pg = Player:FindFirstChildOfClass("PlayerGui")
                local mainGui = pg and pg:FindFirstChild("Main")
                if not mainGui then return end
                local comp = mainGui:FindFirstChild("Compass")
                if not comp then return end
                local scanRoots = { comp }
                if comp.Parent and comp.Parent ~= mainGui and comp.Parent.Name:lower():find("compass", 1, true) then
                    table.insert(scanRoots, comp.Parent)
                end

                local targetBtn = nil
                local fallbackRimBtn = nil
                local compPos = comp:IsA("GuiObject") and comp.AbsolutePosition or nil
                local compSize = comp:IsA("GuiObject") and comp.AbsoluteSize or nil
                local compCx = compPos and compSize and (compPos.X + compSize.X * 0.5) or nil
                local compCy = compPos and compSize and (compPos.Y + compSize.Y * 0.5) or nil
                local compSpan = compSize and math.max(compSize.X, compSize.Y) or 0

                local function testCompassBtn(desc, requireNearRim)
                    if not (desc and desc:IsA("GuiButton") and desc.Visible) then return false end
                    local ln = string.lower(desc.Name)
                    if ln:find("setting", 1, true) or ln:find("crew", 1, true)
                        or ln:find("friend", 1, true) or ln:find("home", 1, true)
                        or ln:find("avatar", 1, true) or ln:find("close", 1, true)
                        or ln:find("shop", 1, true) or ln:find("menu", 1, true)
                        or ln:find("stat", 1, true) or ln:find("item", 1, true) then
                        return false
                    end
                    local bs = desc.AbsoluteSize
                    local bp = desc.AbsolutePosition
                    local bx, by = bp.X + bs.X * 0.5, bp.Y + bs.Y * 0.5
                    local dRim = (compCx and compCy) and math.sqrt((bx - compCx) ^ 2 + (by - compCy) ^ 2) or math.huge
                    if requireNearRim and (compSpan < 40 or dRim > compSpan * 1.25) then
                        return false
                    end
                    if ln:find("gift", 1, true) or ln:find("present", 1, true)
                        or ln:find("christmas", 1, true) or ln:find("xmas", 1, true)
                        or ln:find("sleigh", 1, true) or ln:find("north", 1, true)
                        or ln:find("holiday", 1, true) or ln:find("santa", 1, true)
                        or ln:find("event", 1, true) then
                        targetBtn = desc
                        return true
                    end
                    -- Dự phòng hình học: icon tròn nhỏ nằm ở góc dưới-phải viền la bàn xanh (đúng vị trí nút hộp quà trên map!)
                    if not fallbackRimBtn and compCx and compCy and compSpan >= 40 then
                        if bs.X >= 14 and bs.X <= 82 and bs.Y >= 14 and bs.Y <= 82 then
                            if bx >= compCx - 8 and by >= compCy - 8 and dRim >= compSpan * 0.22 and dRim <= compSpan * 1.05 then
                                fallbackRimBtn = desc
                            end
                        end
                    end
                    return false
                end

                for _, root in ipairs(scanRoots) do
                    for _, desc in ipairs(root:GetDescendants()) do
                        if testCompassBtn(desc, false) then break end
                    end
                    if targetBtn then break end
                end
                -- Dự phòng v31.0.2: nếu nút hộp quà nằm ngang hàng với Compass dưới PlayerGui.Main
                if (not targetBtn) and (not fallbackRimBtn) and compSpan >= 40 then
                    for _, ch in ipairs(mainGui:GetChildren()) do
                        if ch ~= comp then
                            if testCompassBtn(ch, true) then break end
                            if ch:IsA("GuiObject") and ch.Visible and ch.AbsoluteSize.X <= 220 and ch.AbsoluteSize.Y <= 220 then
                                for _, sub in ipairs(ch:GetDescendants()) do
                                    if testCompassBtn(sub, true) then break end
                                end
                                if targetBtn then break end
                            end
                        end
                    end
                end

                local pick = targetBtn or fallbackRimBtn
                if not pick then return end
                btnName = pick:GetFullName()

                local gc = getconnections or (getgenv and getgenv().getconnections)
                if type(gc) == "function" then
                    for _, sigName in ipairs({ "Activated", "MouseButton1Click", "TouchTap" }) do
                        local okS, sig = pcall(function() return pick[sigName] end)
                        if okS and sig then
                            for _, c in ipairs(gc(sig)) do
                                if c and type(c.Fire) == "function" then
                                    pcall(function() c:Fire() end)
                                    clicked = true
                                end
                            end
                        end
                    end
                end
                if type(firesignal) == "function" then
                    pcall(firesignal, pick.MouseButton1Click)
                    pcall(firesignal, pick.Activated)
                    clicked = true
                end

                -- Nếu menu script đang đóng -> bấm/chạm thật đúng tâm nút hộp quà trên la bàn để game gọi tuần lộc!
                local menuOpen = (type(RuntimeEnv.HAOTOOL_IS_MENU_OPEN) == "function" and RuntimeEnv.HAOTOOL_IS_MENU_OPEN())
                    or (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true)
                if (not menuOpen) and not UserInputService:GetFocusedTextBox() then
                    local sg = pick:FindFirstAncestorOfClass("ScreenGui")
                    local ix, iy = 0, 0
                    if not (sg and sg.IgnoreGuiInset) then
                        local okG, inset = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
                        ix, iy = (okG and inset and inset.X or 0), (okG and inset and inset.Y or 0)
                    end
                    local tx = math.floor(pick.AbsolutePosition.X + pick.AbsoluteSize.X * 0.5 + ix)
                    local ty = math.floor(pick.AbsolutePosition.Y + pick.AbsoluteSize.Y * 0.5 + iy)
                    pcall(function()
                        if UserInputService.TouchEnabled then
                            VirtualInputManager:SendTouchEvent(2, 0, tx, ty)
                            task.wait(0.05)
                            VirtualInputManager:SendTouchEvent(2, 2, tx, ty)
                        else
                            VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 0)
                            task.wait(0.05)
                            VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 0)
                        end
                        clicked = true
                    end)
                end
            end)
            return clicked, btnName
        end

        local function travelToNorthPole(reasonMsg)
            local npModel, rawPos = findNorthPoleIsland()
            local npPos = safeAboveWaterPos(rawPos, 25)
            local flyDest = Vector3.new(npPos.X, math.max((type(npPos.Y) == "number" and npPos.Y or 35) + 38, 68), npPos.Z)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            local hasLiveNP = (npModel ~= nil) or (findLiveNpcByKeywords({ "santa", "santa claus", "tree elf" }, npPos) ~= nil)
            local horizD = hrp and Vector3.new(hrp.Position.X - npPos.X, 0, hrp.Position.Z - npPos.Z).Magnitude or math.huge

            if hrp and horizD <= 500 and hasLiveNP then
                xmas.northPoleWaitStartAt = 0
                xmas.northPoleMissingUntil = 0
                return true, npModel, npPos
            end

            local now = os.clock()
            -- Nếu vừa bấm nút hộp quà gọi tuần lộc -> CHỜ hệ thống tự đưa tuần lộc tới Cực Bắc (tối đa 14s), KHÔNG gọi toTarget ngắt ngang!
            if now < (xmas.sleighRideActiveUntil or 0) then
                setXmasStatus("🦌 Đang đợi tuần lộc đón đến Cực Bắc (North Pole)...")
                task.wait(0.3)
                return false, npModel, npPos
            end
            if (now - xmas.lastSleighAt) >= 12.0 then
                xmas.lastSleighAt = now
                local didClick = clickCompassSleighButton()
                if didClick then
                    xmas.sleighRideActiveUntil = now + 14.0
                    setXmasStatus("🦌 Đã bấm nút hộp quà trên la bàn — chờ tuần lộc đón đến Cực Bắc...")
                    task.wait(0.6)
                    local npAfter, posAfter = findNorthPoleIsland()
                    posAfter = safeAboveWaterPos(posAfter, 25)
                    hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    local horizAfter = hrp and Vector3.new(hrp.Position.X - posAfter.X, 0, hrp.Position.Z - posAfter.Z).Magnitude or math.huge
                    if hrp and horizAfter <= 500 and npAfter then
                        xmas.sleighRideActiveUntil = 0
                        xmas.northPoleWaitStartAt = 0
                        xmas.northPoleMissingUntil = 0
                        return true, npAfter, posAfter
                    end
                    return false, npAfter, posAfter
                end
                task.wait(0.35)
                local npAfter, posAfter = findNorthPoleIsland()
                posAfter = safeAboveWaterPos(posAfter, 25)
                hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                local horizAfter = hrp and Vector3.new(hrp.Position.X - posAfter.X, 0, hrp.Position.Z - posAfter.Z).Magnitude or math.huge
                if hrp and horizAfter <= 500 and npAfter then
                    xmas.northPoleWaitStartAt = 0
                    xmas.northPoleMissingUntil = 0
                    return true, npAfter, posAfter
                end
                npModel, npPos = npAfter, posAfter
                flyDest = Vector3.new(npPos.X, math.max((type(npPos.Y) == "number" and npPos.Y or 35) + 38, 68), npPos.Z)
                horizD = horizAfter
            end

            -- Đã ở ngay tọa độ dự phòng nhưng đảo / NPC chưa xuất hiện: GIỮ BAY TRÊN CAO (holdWaitHover), tuyệt đối KHÔNG để rơi xuống biển rồi bay lên lặp vô hạn!
            if hrp and horizD <= 500 and not hasLiveNP then
                holdWaitHover(flyDest)
                if xmas.northPoleWaitStartAt == 0 then
                    xmas.northPoleWaitStartAt = now
                elseif (now - xmas.northPoleWaitStartAt) >= 4.0 then
                    xmas.northPoleMissingUntil = now + 180
                    xmas.northPoleWaitStartAt = 0
                    setXmasStatus("⚠️ Chưa thấy đảo North Pole ở Biển " .. tostring(WorldSea) .. " — tạm giữ trên cao tránh rơi biển.")
                    return false, nil, npPos
                end
                setXmasStatus("⏳ Đang giữ độ cao an toàn chờ đảo North Pole tải...")
                return false, nil, npPos
            end

            xmas.northPoleWaitStartAt = 0
            setXmasStatus(reasonMsg or ("🎄 Đang đi xe trượt tuyết / bay tới Đảo North Pole (Biển " .. WorldSea .. ")..."))
            toTarget(CFrame.new(flyDest), function()
                if not (_G.AutoChristmasEvent or _G.AutoFarmCandy) then return true end
                local m, mp = findNorthPoleIsland()
                local r = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if m ~= nil and mp ~= nil and r ~= nil then
                    return Vector3.new(r.Position.X - mp.X, 0, r.Position.Z - mp.Z).Magnitude <= 350
                end
                return false
            end)
            -- Sau khi kết thúc chuyến bay mà chưa thấy đảo -> khóa hover ngay trên mặt biển, không để trọng lực kéo xuống nước!
            local mCheck, _ = findNorthPoleIsland()
            if not mCheck then
                holdWaitHover(flyDest)
            end
            return false, mCheck, npPos
        end

        local function findHeldGiftBoxTool()
            local char = Player.Character
            local bp = Player:FindFirstChildOfClass("Backpack")
            for _, cont in ipairs({ char, bp }) do
                if cont then
                    for _, item in ipairs(cont:GetChildren()) do
                        if item:IsA("Tool") then
                            local ln = string.lower(item.Name)
                            if (ln:find("tặng quà", 1, true) or ln:find("tang qua", 1, true)
                                or ln:find("present", 1, true) or ln:find("gift", 1, true))
                                and not ln:find("delivery", 1, true) and not ln:find("giao", 1, true)
                                and not ln:find("bag", 1, true) and not ln:find("sack", 1, true) then
                                return item
                            end
                        end
                    end
                end
            end
            return nil
        end

        local function clickStoreGiftDialog()
            local clicked = false
            pcall(function()
                local pg = Player:FindFirstChildOfClass("PlayerGui")
                local mainGui = pg and pg:FindFirstChild("Main")
                local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
                if not dlg or not dlg.Visible then return end
                local isGiftDlg = false
                local storeBtn = nil
                for _, d in ipairs(dlg:GetDescendants()) do
                    if d:IsA("TextLabel") or d:IsA("TextButton") then
                        local lt = string.lower(tostring(d.Text or ""))
                        if lt:find("tặng quà", 1, true) or lt:find("tang qua", 1, true)
                            or lt:find("hộp quà", 1, true) or lt:find("present", 1, true)
                            or lt:find("gift", 1, true) or lt:find("lưu trữ", 1, true) then
                            isGiftDlg = true
                        end
                    end
                end
                if not isGiftDlg then return end
                for _, d in ipairs(dlg:GetDescendants()) do
                    if d:IsA("GuiButton") and d.Visible then
                        local parts = {}
                        if d:IsA("TextButton") and d.Text ~= "" then table.insert(parts, d.Text) end
                        for _, ch in ipairs(d:GetDescendants()) do
                            if ch:IsA("TextLabel") and ch.Text ~= "" then table.insert(parts, ch.Text) end
                        end
                        local txt = string.lower(table.concat(parts, " "))
                        if (txt:find("lưu trữ", 1, true) or txt:find("luu tru", 1, true)
                            or txt:find("store", 1, true) or txt:find("cất", 1, true) or txt:find("cat vao", 1, true))
                            and not txt:find("bỏ qua", 1, true) and not txt:find("mở", 1, true) and not txt:find("thả", 1, true)
                            and not txt:find("open", 1, true) and not txt:find("drop", 1, true) and not txt:find("cancel", 1, true) then
                            storeBtn = d
                            break
                        end
                    end
                end
                if not storeBtn then return end
                local gc = getconnections or (getgenv and getgenv().getconnections)
                if type(gc) == "function" then
                    for _, sigName in ipairs({ "Activated", "MouseButton1Click", "TouchTap" }) do
                        local okS, sig = pcall(function() return storeBtn[sigName] end)
                        if okS and sig then
                            for _, c in ipairs(gc(sig)) do
                                if c and type(c.Fire) == "function" then
                                    pcall(function() c:Fire() end)
                                    clicked = true
                                end
                            end
                        end
                    end
                end
                if type(firesignal) == "function" then
                    pcall(firesignal, storeBtn.MouseButton1Click)
                    pcall(firesignal, storeBtn.Activated)
                    clicked = true
                end
                local menuOpen = (type(RuntimeEnv.HAOTOOL_IS_MENU_OPEN) == "function" and RuntimeEnv.HAOTOOL_IS_MENU_OPEN())
                    or (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true)
                if (not menuOpen) and not UserInputService:GetFocusedTextBox() then
                    local sg = storeBtn:FindFirstAncestorOfClass("ScreenGui")
                    local ix, iy = 0, 0
                    if not (sg and sg.IgnoreGuiInset) then
                        local okG, inset = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
                        ix, iy = (okG and inset and inset.X or 0), (okG and inset and inset.Y or 0)
                    end
                    local tx = math.floor(storeBtn.AbsolutePosition.X + storeBtn.AbsoluteSize.X * 0.5 + ix)
                    local ty = math.floor(storeBtn.AbsolutePosition.Y + storeBtn.AbsoluteSize.Y * 0.5 + iy)
                    pcall(function()
                        if UserInputService.TouchEnabled then
                            VirtualInputManager:SendTouchEvent(3, 0, tx, ty)
                            task.wait(0.05)
                            VirtualInputManager:SendTouchEvent(3, 2, tx, ty)
                        else
                            VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 0)
                            task.wait(0.05)
                            VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 0)
                        end
                        clicked = true
                    end)
                end
            end)
            return clicked
        end

        local function readPlayerTotalGifts()
            local total = 0
            pcall(function()
                total = (tonumber(Player:GetAttribute("GiftCount")) or 0) + (tonumber(Player:GetAttribute("NewGiftCount")) or 0)
            end)
            return total
        end

        local function storeHeldGiftBoxIfPresent(beforeGiftTotal)
            local baseGifts = (type(beforeGiftTotal) == "number") and beforeGiftTotal or readPlayerTotalGifts()
            local giftTool = findHeldGiftBoxTool()
            if not giftTool then
                if clickStoreGiftDialog() then
                    task.wait(0.45)
                    if readPlayerTotalGifts() > baseGifts or not findHeldGiftBoxTool() then
                        local uClaim = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
                        if uClaim then xmas.hourlyClaimedHourKey = math.floor((uClaim + 120) / 3600) end
                        xmas.hourlyClaimedThisWindow = true
                        xmas.hourlyDoneHoldUntil = os.clock() + 12
                        setXmasStatus("✅ Đã nhặt & Lưu Trữ 1 hộp Tặng Quà!")
                        notify("🎁 Quà Noel mỗi giờ", "Đã nhặt & Lưu Trữ 1 hộp Tặng Quà vào rương!", 7)
                    end
                    return true
                end
                return false
            end
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 4.0
            for _ = 1, 4 do
                giftTool = findHeldGiftBoxTool()
                if not giftTool then break end
                if char and giftTool.Parent ~= char and hum then
                    pcall(function() hum:EquipTool(giftTool) end)
                    task.wait(0.25)
                end
                if not clickStoreGiftDialog() then
                    pcall(function() giftTool:Activate() end)
                    task.wait(0.35)
                    clickStoreGiftDialog()
                end
                task.wait(0.35)
            end
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
            if (not findHeldGiftBoxTool()) or readPlayerTotalGifts() > baseGifts then
                local uClaim = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
                if uClaim then xmas.hourlyClaimedHourKey = math.floor((uClaim + 120) / 3600) end
                xmas.hourlyClaimedThisWindow = true
                xmas.hourlyDoneHoldUntil = os.clock() + 12
                setXmasStatus("✅ Đã nhận Tặng Quà & nhấn Lưu Trữ vào rương!")
                notify("🎁 Quà Noel mỗi giờ", "Đã nhận Tặng Quà & Lưu Trữ vào rương!", 7)
            end
            return true
        end

        local function findBloxmasCenterPedestal(npModel, npPos)
            local now = os.clock()
            if xmas.pedestalPos and (now - (xmas.pedestalScanAt or 0)) < 3.0 then
                return xmas.pedestalPos
            end
            xmas.pedestalScanAt = now
            local foundPos = nil
            pcall(function()
                if not npModel then return end
                local bestWhite, bestWhiteArea = nil, math.huge
                local padCenters = {}
                for _, d in ipairs(npModel:GetDescendants()) do
                    if d:IsA("BasePart") and d.Position.Y >= 8 and d.Position.Y <= 260 and d.Transparency < 0.85 then
                        local ln = string.lower(d.Name)
                        if ln:find("presentpad", 1, true) or ln:find("giftpad", 1, true)
                            or ln:find("presentspawn", 1, true) or ln:find("giftspawn", 1, true)
                            or ln:find("bloxmas", 1, true) or ln:find("spawnpad", 1, true)
                            or ln:find("centerpad", 1, true) or ln:find("pedestal", 1, true) then
                            table.insert(padCenters, d.Position)
                            local area = d.Size.X * d.Size.Z
                            if d.Size.X >= 3 and d.Size.Z >= 3 and d.Size.X <= 26 and d.Size.Z <= 26 and area < bestWhiteArea then
                                bestWhiteArea = area
                                bestWhite = d
                            end
                        end
                    elseif d:IsA("Model") then
                        local ln = string.lower(d.Name)
                        if ln:find("presentpad", 1, true) or ln:find("giftpad", 1, true)
                            or ln:find("presentspawn", 1, true) or ln:find("giftspawn", 1, true)
                            or ln:find("bloxmas", 1, true) then
                            local okP, piv = pcall(function() return d:GetPivot() end)
                            if okP and piv and piv.Position.Y >= 8 then
                                table.insert(padCenters, piv.Position)
                            end
                        end
                    end
                end
                -- Dự phòng hình học: ô trắng/kem phẳng nằm giữa sàn xoắn BLOXMAS (rộng 4..24 studs, màu R/G/B >= 0.78)
                if not bestWhite then
                    local bestNear = math.huge
                    local refList = (#padCenters > 0) and padCenters or (npPos and { npPos } or {})
                    local bigFloorPos = nil
                    for _, d in ipairs(npModel:GetDescendants()) do
                        if d:IsA("BasePart") and d.Position.Y >= 8 and d.Transparency < 0.85 then
                            local sx, sy, sz = d.Size.X, d.Size.Y, d.Size.Z
                            if sx >= 30 and sz >= 30 and sy <= 10 and (d.Shape == Enum.PartType.Cylinder or string.lower(d.Name):find("floor", 1, true) or string.lower(d.Name):find("bloxmas", 1, true) or string.lower(d.Name):find("circle", 1, true) or (d.Color.R > 0.65 and d.Color.G < 0.35)) then
                                bigFloorPos = d.Position
                                break
                            end
                        end
                    end
                    if bigFloorPos then
                        table.insert(refList, 1, bigFloorPos)
                    end
                    for _, d in ipairs(npModel:GetDescendants()) do
                        if d:IsA("BasePart") and d.Position.Y >= 8 and d.Position.Y <= 260 and d.Transparency < 0.5 then
                            local sx, sy, sz = d.Size.X, d.Size.Y, d.Size.Z
                            local c = d.Color
                            if c.R >= 0.78 and c.G >= 0.78 and c.B >= 0.76
                                and sx >= 4 and sz >= 4 and sx <= 22 and sz <= 22 and sy <= 12
                                and math.abs(sx - sz) <= 6 then
                                local dName = string.lower(d.Name)
                                if not dName:find("snow", 1, true) and not dName:find("cloud", 1, true)
                                    and not dName:find("hat", 1, true) and not dName:find("head", 1, true)
                                    and not dName:find("wall", 1, true) then
                                    local distRef = math.huge
                                    for _, rp in ipairs(refList) do
                                        local hd = Vector3.new(d.Position.X - rp.X, 0, d.Position.Z - rp.Z).Magnitude
                                        if hd < distRef then distRef = hd end
                                    end
                                    local lim = bigFloorPos and 18 or 240
                                    if distRef <= lim and distRef < bestNear then
                                        bestNear = distRef
                                        bestWhite = d
                                    end
                                end
                            end
                        end
                    end
                end
                if bestWhite then
                    foundPos = Vector3.new(bestWhite.Position.X, bestWhite.Position.Y + bestWhite.Size.Y * 0.5 + 3.0, bestWhite.Position.Z)
                elseif #padCenters > 0 then
                    local p0 = padCenters[1]
                    foundPos = Vector3.new(p0.X, math.max(p0.Y + 3.0, 12.0), p0.Z)
                end
            end)
            xmas.pedestalPos = foundPos
            return foundPos
        end

        local function pressGiftInteractButton(targetObj, targetPart, beforeGiftTotal)
            if not targetObj or not targetObj.Parent or not targetPart then return false end
            local pFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
                or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
            local cFn = (type(fireclickdetector) == "function" and fireclickdetector)
                or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
            local tFn = (type(firetouchinterest) == "function" and firetouchinterest)
                or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
            local deadline = os.clock() + 4.2
            local attempt = 0
            while os.clock() < deadline and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                if findHeldGiftBoxTool() or clickStoreGiftDialog() or readPlayerTotalGifts() > beforeGiftTotal then
                    return true
                end
                if not targetObj.Parent or not targetPart.Parent then
                    return true
                end
                attempt = attempt + 1
                stopFarmMovement()
                local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - targetPart.Position).Magnitude > 6.5 then
                    local standY = math.max(targetPart.Position.Y + 1.8, 8.0)
                    hrp.CFrame = CFrame.new(targetPart.Position.X, standY, targetPart.Position.Z)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end
                local nodes = targetObj:GetDescendants()
                table.insert(nodes, 1, targetObj)
                local firedPrompt = false
                for _, d in ipairs(nodes) do
                    if d.Parent then
                        if d:IsA("ProximityPrompt") and d.Enabled ~= false then
                            firedPrompt = true
                            local origHold = d.HoldDuration
                            pcall(function()
                                if type(pFn) == "function" and attempt <= 2 then
                                    d.HoldDuration = 0
                                    pFn(d)
                                    d.HoldDuration = origHold
                                else
                                    d:InputHoldBegin()
                                    task.wait(math.clamp(origHold + 0.12, 0.14, 1.8))
                                    d:InputHoldEnd()
                                end
                            end)
                        elseif d:IsA("ClickDetector") and type(cFn) == "function" then
                            pcall(cFn, d)
                        elseif hrp and hrp.Parent and d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") then
                            local tp = d.Parent
                            if type(tFn) == "function" then
                                pcall(function()
                                    tFn(hrp, tp, 0)
                                    task.wait(0.03)
                                    if hrp.Parent and tp.Parent then tFn(hrp, tp, 1) end
                                end)
                            end
                        end
                    end
                end
                -- Dự phòng phím E / chạm trực tiếp nút ProximityPrompt trên màn hình (khi menu đóng)
                local menuOpen = (type(RuntimeEnv.HAOTOOL_IS_MENU_OPEN) == "function" and RuntimeEnv.HAOTOOL_IS_MENU_OPEN())
                    or (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true)
                if (not menuOpen) and (not UserInputService:GetFocusedTextBox()) and (not firedPrompt or attempt >= 2) then
                    pcall(function()
                        if UserInputService.TouchEnabled then
                            local pg = Player:FindFirstChildOfClass("PlayerGui")
                            local cg = game:GetService("CoreGui")
                            for _, uiRoot in ipairs({ pg, cg }) do
                                if uiRoot then
                                    local pGui = uiRoot:FindFirstChild("ProximityPrompts") or uiRoot:FindFirstChild("ProximityPromptGui")
                                    if pGui then
                                        for _, b in ipairs(pGui:GetDescendants()) do
                                            if b:IsA("GuiButton") and b.Visible and b.AbsoluteSize.X >= 20 then
                                                local sg = b:FindFirstAncestorOfClass("ScreenGui")
                                                local ix, iy = 0, 0
                                                if not (sg and sg.IgnoreGuiInset) then
                                                    local okG, inset = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
                                                    ix, iy = (okG and inset and inset.X or 0), (okG and inset and inset.Y or 0)
                                                end
                                                local tx = math.floor(b.AbsolutePosition.X + b.AbsoluteSize.X * 0.5 + ix)
                                                local ty = math.floor(b.AbsolutePosition.Y + b.AbsoluteSize.Y * 0.5 + iy)
                                                VirtualInputManager:SendTouchEvent(5, 0, tx, ty)
                                                task.wait(0.22)
                                                VirtualInputManager:SendTouchEvent(5, 2, tx, ty)
                                                break
                                            end
                                        end
                                    end
                                end
                            end
                        else
                            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                            task.wait(0.22)
                            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                        end
                    end)
                end
                task.wait(0.25)
            end
            return false
        end

        local function collectHourlyPresentAndFruits(npModel, npPos)
            -- Mỗi giờ chỉ nhặt ĐÚNG 1 hộp quà cá nhân!
            if xmas.hourlyClaimedThisWindow then
                return false
            end
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return false end
            local beforeGiftTotal = readPlayerTotalGifts()

            -- 0. Nếu đã nhặt sẵn hộp "Tặng Quà" trên tay/balo -> mở bảng và bấm "Lưu Trữ" ngay!
            if findHeldGiftBoxTool() or clickStoreGiftDialog() then
                return storeHeldGiftBoxIfPresent(beforeGiftTotal)
            end

            -- 1. Kiểm tra Trái Ác Quỷ rơi / spawn từ Hộp Quà mỗi giờ
            if type(getSpawnedFruits) == "function" and type(getFruitHandle) == "function" then
                for _, fruit in ipairs(getSpawnedFruits(false)) do
                    local handle = getFruitHandle(fruit)
                    if handle and handle.Parent then
                        setXmasStatus("🎁 Đang bay nhặt Trái Ác Quỷ rơi từ Hộp Quà Giáng Sinh: " .. tostring(fruit.Name) .. "...")
                        toTarget(CFrame.new(handle.Position + Vector3.new(0, 2, 0)), function()
                            return (not _G.AutoChristmasEvent and not _G.AutoFarmCandy) or (not fruit.Parent)
                        end)
                        if type(touchFruit) == "function" and fruit.Parent then
                            pcall(touchFruit, fruit)
                        end
                        task.wait(0.45)
                        if dismissFruitPromptDialog then dismissFruitPromptDialog() end
                        if FruitStorage and FruitStorage.StoreNow then
                            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
                            local okSt, st, dup = pcall(function() return FruitStorage.StoreNow(true) end)
                            if okSt and ((tonumber(st) or 0) > 0 or (tonumber(dup) or 0) > 0) then
                                xmas.hourlyClaimedThisWindow = true
                                xmas.hourlyDoneHoldUntil = os.clock() + 12
                                notify("🎁 Quà Noel mỗi giờ", ((tonumber(st) or 0) > 0) and "Đã nhận quà và cất Trái Ác Quỷ vào rương!" or "Đã nhận quà (Trái đã có sẵn trong rương).", 6)
                            end
                        end
                        return true
                    end
                end
            end

            -- 2. Quét Hộp Quà cá nhân (:00 Present) — ưu tiên hộp có chủ sở hữu = mình hoặc có vòng bo/Highlight/SelectionBox/BillboardGui quanh hộp!
            local giftBreakFolder = workspace:FindFirstChild("ChristmasGiftBoxes")
            local pedPos = findBloxmasCenterPedestal(npModel, npPos)
            local anchorPos = pedPos or npPos or hrp.Position
            local myNameLow = string.lower(tostring(Player.Name or ""))
            local myIdStr = tostring(Player.UserId or "")
            local nowT = os.clock()
            local bestPart, bestObj, bestDist, bestTier = nil, nil, math.huge, -1
            local seenCand = {}

            local enemiesF = workspace:FindFirstChild("Enemies")
            local npcsF = workspace:FindFirstChild("NPCs")
            local charsF = workspace:FindFirstChild("Characters")
            local boatsF = workspace:FindFirstChild("Boats")
            local chestsF = workspace:FindFirstChild("ChestModels")

            local function evalPresentCandidate(obj, forceExternalHighlight)
                if not obj or not obj.Parent or obj == giftBreakFolder or seenCand[obj] then return end
                if giftBreakFolder and obj:IsDescendantOf(giftBreakFolder) then return end
                if (enemiesF and obj:IsDescendantOf(enemiesF)) or (npcsF and obj:IsDescendantOf(npcsF))
                    or (charsF and obj:IsDescendantOf(charsF)) or (boatsF and obj:IsDescendantOf(boatsF))
                    or (chestsF and obj:IsDescendantOf(chestsF)) then
                    return
                end
                if char and (obj == char or obj:IsDescendantOf(char)) then return end
                if Players:GetPlayerFromCharacter(obj) ~= nil then return end
                local igExp = xmas.ignoredHourlyDrops[obj]
                if igExp == true or (type(igExp) == "number" and nowT < igExp) then return end
                if not (obj:IsA("Model") or obj:IsA("Tool") or obj:IsA("BasePart")) then return end
                local ln = string.lower(obj.Name)
                if ln:find("christmasgiftbox", 1, true) or ln:find("fruit", 1, true)
                    or ln:find("chest", 1, true) or ln:find("npc", 1, true)
                    or ln:find("gacha", 1, true) or ln:find("shop", 1, true)
                    or ln:find("santa", 1, true) or ln:find("elf", 1, true)
                    or ln:find("sleigh", 1, true) or ln:find("presentpad", 1, true)
                    or ln:find("giftpad", 1, true) or ln:find("tree", 1, true)
                    or ln:find("house", 1, true) or ln:find("bench", 1, true) then
                    return
                end
                local isBreakable = obj:FindFirstChildOfClass("Humanoid") ~= nil
                    or obj:FindFirstChild("Health") ~= nil or obj:FindFirstChild("HP") ~= nil
                    or (obj.GetAttribute and (obj:GetAttribute("Health") ~= nil or obj:GetAttribute("HP") ~= nil or obj:GetAttribute("MaxHealth") ~= nil))
                if isBreakable then return end
                local p = obj:IsA("BasePart") and obj or (obj:IsA("Model") and obj.PrimaryPart) or obj:FindFirstChildWhichIsA("BasePart", true)
                if not p or p.Transparency >= 0.95 or p.Size.Magnitude > 22 then return end
                local nameHit = ln:find("present", 1, true) or ln:find("gift", 1, true)
                    or ln:find("tặng quà", 1, true) or ln:find("tang qua", 1, true)
                    or ln:find("box", 1, true)
                local hasOwnerMatch, hasRingMarker, hasInteract = false, (forceExternalHighlight == true), obj:IsA("Tool")
                if obj.GetAttributes then
                    for ak, av in pairs(obj:GetAttributes()) do
                        local al, vl = string.lower(tostring(ak)), string.lower(tostring(av))
                        if (myNameLow ~= "" and vl == myNameLow) or (myIdStr ~= "" and vl == myIdStr)
                            or ((al:find("owner", 1, true) or al:find("player", 1, true) or al:find("user", 1, true))
                                and ((myNameLow ~= "" and vl:find(myNameLow, 1, true)) or (myIdStr ~= "" and vl == myIdStr))) then
                            hasOwnerMatch = true
                        end
                    end
                end
                for _, d in ipairs(obj:GetDescendants()) do
                    if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("TouchTransmitter") then
                        hasInteract = true
                    elseif (d:IsA("Highlight") or d:IsA("SelectionBox")) and not string.upper(d.Name):find("HAOTOOL", 1, true) then
                        hasRingMarker = true
                    elseif d:IsA("Beam") or d:IsA("BillboardGui") then
                        hasRingMarker = true
                        if d:IsA("BillboardGui") then
                            for _, lbl in ipairs(d:GetDescendants()) do
                                if lbl:IsA("TextLabel") and myNameLow ~= "" and string.lower(tostring(lbl.Text or "")):find(myNameLow, 1, true) then
                                    hasOwnerMatch = true
                                end
                            end
                        end
                    elseif d:IsA("BasePart") then
                        local dl = string.lower(d.Name)
                        if dl:find("ring", 1, true) or dl:find("circle", 1, true) or dl:find("halo", 1, true)
                            or dl:find("outline", 1, true) or dl:find("border", 1, true) or dl:find("marker", 1, true)
                            or dl:find("indicator", 1, true) or dl:find("beacon", 1, true) or dl:find("vong", 1, true) then
                            hasRingMarker = true
                        end
                    end
                end
                -- Chỉ giữ BoxBody/11916960988 khi nằm ngoài ChristmasGiftBoxes VÀ có đánh dấu vòng bo/Highlight/owner/nút tương tác!
                if (not nameHit) and (not hasOwnerMatch) and (not hasRingMarker) then return end
                if (not hasInteract) and (not hasOwnerMatch) and (not hasRingMarker) then return end
                local distAnchor = (p.Position - anchorPos).Magnitude
                if distAnchor > 480 then return end
                seenCand[obj] = true
                local tier = hasOwnerMatch and 4 or (hasRingMarker and 3 or (hasInteract and 2 or 1))
                local d = (p.Position - hrp.Position).Magnitude
                if tier > bestTier or (tier == bestTier and d < bestDist) then
                    bestTier, bestDist, bestPart, bestObj = tier, d, p, obj
                end
            end

            local function scanGiftContainer(cont, maxChildrenDepth)
                if not cont or cont == giftBreakFolder then return end
                for _, obj in ipairs(cont:GetChildren()) do
                    evalPresentCandidate(obj, false)
                    if maxChildrenDepth and maxChildrenDepth > 1 and (obj:IsA("Folder") or obj:IsA("Model")) and obj ~= giftBreakFolder then
                        local onl = string.lower(obj.Name)
                        if onl:find("present", 1, true) or onl:find("gift", 1, true)
                            or onl:find("drop", 1, true) or onl:find("event", 1, true)
                            or onl:find("bloxmas", 1, true) or onl:find("spawn", 1, true)
                            or onl:find("winter", 1, true) or onl:find("christmas", 1, true)
                            or onl:find("holiday", 1, true) or onl:find("reward", 1, true)
                            or onl:find("plaza", 1, true) or onl:find("center", 1, true) then
                            scanGiftContainer(obj, maxChildrenDepth - 1)
                        end
                    end
                end
            end

            -- Quét trực tiếp mọi Highlight / SelectionBox (KHÔNG phải HAOTOOL ESP!) quanh BLOXMAS -> bắt trúng hộp quà tím viền xanh dương!
            for _, src in ipairs({ workspace, npModel }) do
                if src and src.Parent then
                    for _, d in ipairs(src:GetDescendants()) do
                        if (d:IsA("Highlight") or d:IsA("SelectionBox")) and d.Enabled ~= false
                            and not string.upper(d.Name):find("HAOTOOL", 1, true) then
                            local target = d.Adornee or d.Parent
                            if target then
                                evalPresentCandidate(target, true)
                            end
                        end
                    end
                end
            end

            for _, root in ipairs({
                workspace,
                workspace:FindFirstChild("_WorldOrigin"),
                workspace:FindFirstChild("Drops"),
                workspace:FindFirstChild("Presents"),
                workspace:FindFirstChild("Gifts"),
                workspace:FindFirstChild("ChristmasPresents"),
                workspace:FindFirstChild("EventPresents"),
                workspace:FindFirstChild("HolidayPresents"),
                workspace:FindFirstChild("PresentSpawns"),
                workspace:FindFirstChild("Winter26"),
            }) do
                scanGiftContainer(root, 2)
            end
            if npModel then
                scanGiftContainer(npModel, 3)
            end

            -- Nếu qua :00 (0:05 -> 4:00) tại Cực Bắc mà chưa bắt được hộp quà -> xuất 1 file probe chẩn đoán!
            if (not bestObj) and type(writefile) == "function" then
                local uNow = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
                local hKey = uNow and math.floor(uNow / 3600) or -1
                local secInH = uNow and (uNow % 3600) or -1
                if hKey > 0 and secInH >= 5 and secInH <= 240 and xmas.hourlyProbeHourKey ~= hKey then
                    xmas.hourlyProbeHourKey = hKey
                    pcall(function()
                        local rows = { string.format("HAOTOOL v6.4.6 HOURLY GIFT PROBE | pos=%.0f,%.0f,%.0f | anchor=%.0f,%.0f,%.0f", hrp.Position.X, hrp.Position.Y, hrp.Position.Z, anchorPos.X, anchorPos.Y, anchorPos.Z) }
                        for _, d in ipairs(workspace:GetDescendants()) do
                            if d:IsA("Highlight") or d:IsA("SelectionBox") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
                                local host = (d:IsA("Highlight") or d:IsA("SelectionBox")) and (d.Adornee or d.Parent) or d.Parent
                                local bp = host and (host:IsA("BasePart") and host or host:FindFirstChildWhichIsA("BasePart", true))
                                if bp and (bp.Position - anchorPos).Magnitude <= 220 then
                                    table.insert(rows, string.format("[%s d=%.0f] %s", d.ClassName, (bp.Position - anchorPos).Magnitude, host:GetFullName()))
                                end
                            end
                        end
                        if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("HaoToolHub") then
                            makefolder("HaoToolHub")
                        end
                        writefile("HaoToolHub/hourly_gift_probe.txt", table.concat(rows, "\n"))
                    end)
                end
            end

            if bestObj and bestPart then
                local tagLabel = (bestTier >= 4) and "quà riêng" or ((bestTier == 3) and "quà có vòng bo" or "hộp quà :00")
                setXmasStatus(string.format("🎁 Phát hiện %s (%s · %dm) — bay tới bấm nút nhặt & Lưu Trữ!", tagLabel, tostring(bestObj.Name), math.floor(bestDist)))
                RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 4.5
                toTarget(CFrame.new(bestPart.Position + Vector3.new(0, 2.2, 0)), function()
                    return (not _G.AutoChristmasEvent and not _G.AutoFarmCandy) or (not bestObj.Parent)
                end)
                pressGiftInteractButton(bestObj, bestPart, beforeGiftTotal)
                -- Ưu tiên phát hiện Tool "Tặng Quà" hoặc hộp thoại Lưu Trữ ngay sau khi bấm nút nhặt!
                local waitEnd = os.clock() + 2.4
                while os.clock() < waitEnd do
                    if findHeldGiftBoxTool() or clickStoreGiftDialog() then
                        return storeHeldGiftBoxIfPresent(beforeGiftTotal)
                    end
                    if readPlayerTotalGifts() > beforeGiftTotal then
                        local uClaim = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
                        if uClaim then xmas.hourlyClaimedHourKey = math.floor((uClaim + 120) / 3600) end
                        xmas.hourlyClaimedThisWindow = true
                        xmas.hourlyDoneHoldUntil = os.clock() + 12
                        setXmasStatus("✅ Đã nhặt & Lưu Trữ 1 hộp Tặng Quà (h:00)!")
                        notify("🎁 Quà Noel mỗi giờ", "Đã nhận & Lưu Trữ 1 hộp Tặng Quà!", 7)
                        return true
                    end
                    task.wait(0.22)
                end
                RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
                if bestObj.Parent then
                    -- Cho phép thử lại sau 8s nếu thao tác đầu bị hụt do lag/chưa hết hoạt ảnh spawn
                    xmas.ignoredHourlyDrops[bestObj] = os.clock() + 8.0
                end
                return true
            end
            return false
        end

        local function findSantaNpcStrict(npModel, npPos)
            local sources = { workspace:FindFirstChild("NPCs"), npModel, workspace }
            for _, cont in ipairs(sources) do
                if cont then
                    for _, obj in ipairs(cont:GetChildren()) do
                        if obj:IsA("Model") then
                            local nl = string.lower(obj.Name)
                            if nl:find("santa", 1, true) then
                                local p = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                                if p then return obj, p.Position end
                            end
                        end
                    end
                end
            end
            if npModel then
                for _, d in ipairs(npModel:GetDescendants()) do
                    if d:IsA("Model") and string.lower(d.Name):find("santa", 1, true) then
                        local p = d:FindFirstChild("HumanoidRootPart") or d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart", true)
                        if p then return d, p.Position end
                    end
                end
            end
            return nil, npPos
        end

        local function collectChimneysOnIsland(npModel, npPos)
            local rings = {}
            local chimneys = {}
            local seenParts = {}
            local sources = {}
            if npModel then table.insert(sources, { inst = npModel, deep = true }) end
            local mapFolder = workspace:FindFirstChild("Map")
            if mapFolder then
                for _, mChild in ipairs(mapFolder:GetChildren()) do
                    local ml = string.lower(mChild.Name)
                    if mChild == npModel or ml:find("north", 1, true) or ml:find("christmas", 1, true) or ml:find("winter", 1, true) then
                        table.insert(sources, { inst = mChild, deep = true })
                    end
                end
            end
            table.insert(sources, { inst = workspace, deep = false })

            local function readCtxName(inst)
                local parts = {}
                local cur = inst
                for _ = 1, 4 do
                    if not cur or cur == workspace or cur == mapFolder then break end
                    table.insert(parts, string.lower(cur.Name))
                    cur = cur.Parent
                end
                return table.concat(parts, " ")
            end

            local function nearNP(pos)
                return (not npPos) or (pos - npPos).Magnitude <= 800
            end

            local function isDistinctSpot(existing, pos, minDist)
                for _, item in ipairs(existing) do
                    if (item.part.Position - pos).Magnitude < minDist then
                        return false
                    end
                end
                return true
            end

            for _, src in ipairs(sources) do
                if src.inst and src.inst.Parent then
                    local items = src.deep and src.inst:GetDescendants() or src.inst:GetChildren()
                    for _, desc in ipairs(items) do
                        local pp = desc:IsA("ProximityPrompt") and desc or nil
                        local cd = desc:IsA("ClickDetector") and desc or nil
                        local tt = desc:IsA("TouchTransmitter") and desc or nil
                        if pp or cd or tt then
                            local host = desc.Parent
                            local bp = host and (host:IsA("BasePart") and host or host:FindFirstChildWhichIsA("BasePart", true))
                            if bp and not seenParts[bp] and nearNP(bp.Position) then
                                local ctx = readCtxName(desc)
                                local pText = pp and string.lower(tostring(pp.ActionText or "") .. " " .. tostring(pp.ObjectText or "")) or ""
                                local excluded = ctx:find("santa", 1, true) or ctx:find("tree elf", 1, true)
                                    or ctx:find("zioles", 1, true) or ctx:find("dealer", 1, true)
                                    or ctx:find("krampus", 1, true) or ctx:find("sleigh", 1, true)
                                if not excluded then
                                    local isRingHint = (not pp or pp.Enabled ~= false) and (
                                        ctx:find("deliver", 1, true) or ctx:find("dropoff", 1, true) or ctx:find("drop_off", 1, true)
                                        or ctx:find("ring", 1, true) or ctx:find("circle", 1, true) or ctx:find("fireplace", 1, true)
                                        or ctx:find("hearth", 1, true)
                                        or pText:find("deliver", 1, true) or pText:find("drop", 1, true)
                                        or pText:find("place", 1, true) or pText:find("chimney", 1, true)
                                        or pText:find("giao", 1, true) or pText:find("đặt", 1, true) or pText:find("quà", 1, true)
                                    )
                                    local isChimneyTrigger = ctx:find("chimney", 1, true) or ctx:find("ong khoi", 1, true) or ctx:find("ống khói", 1, true)
                                    if isRingHint and isDistinctSpot(rings, bp.Position, 10) then
                                        seenParts[bp] = true
                                        table.insert(rings, { key = bp, obj = host, part = bp, kind = "ring", prompt = pp })
                                    elseif isChimneyTrigger and isDistinctSpot(chimneys, bp.Position, 14) then
                                        seenParts[bp] = true
                                        table.insert(chimneys, { key = bp, obj = host, part = bp, kind = "chimney", prompt = pp })
                                    end
                                end
                            end
                        elseif desc:IsA("Model") or desc:IsA("BasePart") then
                            local ln = string.lower(desc.Name)
                            if ln:find("chimney", 1, true) or ln:find("ong khoi", 1, true) or ln:find("ống khói", 1, true) then
                                local bp = desc:IsA("BasePart") and desc or desc.PrimaryPart or desc:FindFirstChildWhichIsA("BasePart", true)
                                if bp and not seenParts[bp] and nearNP(bp.Position) and isDistinctSpot(chimneys, bp.Position, 14) then
                                    seenParts[bp] = true
                                    table.insert(chimneys, { key = bp, obj = desc, part = bp, kind = "chimney" })
                                end
                            elseif (ln:find("ring", 1, true) or ln:find("circle", 1, true) or ln:find("deliver", 1, true) or ln:find("dropoff", 1, true)
                                or ln:find("drop_off", 1, true) or ln:find("zone", 1, true) or ln:find("spot", 1, true)
                                or ln:find("pad", 1, true) or ln:find("marker", 1, true) or ln:find("fireplace", 1, true) or ln:find("hearth", 1, true)
                                or desc:IsA("BasePart"))
                                and not ln:find("fruit", 1, true) and not ln:find("shop", 1, true) and not ln:find("chest", 1, true)
                                and not ln:find("safe", 1, true) and not ln:find("spawn", 1, true) and not ln:find("snow", 1, true) and not ln:find("window", 1, true) then
                                local bp = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
                                local ctxStr = readCtxName(desc)
                                local ctxOk = not (ctxStr:find("shop", 1, true) or ctxStr:find("gacha", 1, true)
                                    or ctxStr:find("dealer", 1, true) or ctxStr:find("santa", 1, true) or ctxStr:find("tree elf", 1, true))
                                if ctxOk and bp and bp.Transparency < 0.9 and not seenParts[bp] and nearNP(bp.Position) and isDistinctSpot(rings, bp.Position, 10) then
                                    local isPureWhiteNeonDisc = (bp.Material == Enum.Material.Neon and bp.Color
                                        and bp.Color.R > 0.84 and bp.Color.G > 0.84 and bp.Color.B > 0.84
                                        and bp.Size.Y <= 1.4 and math.max(bp.Size.X, bp.Size.Z) >= 4.0 and math.max(bp.Size.X, bp.Size.Z) <= 18.0)
                                    local isWhiteGlowHint = (ln:find("ring", 1, true) or ln:find("circle", 1, true) or ln:find("deliver", 1, true) or ln:find("dropoff", 1, true)
                                        or ln:find("zone", 1, true) or ln:find("pad", 1, true) or ln:find("fireplace", 1, true) or ln:find("hearth", 1, true))
                                        and ((bp.Material == Enum.Material.Neon and bp.Color and bp.Color.R > 0.78 and bp.Color.G > 0.78 and bp.Color.B > 0.78)
                                        or (desc:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil)
                                        or (desc:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil))
                                    if isPureWhiteNeonDisc or isWhiteGlowHint then
                                        seenParts[bp] = true
                                        table.insert(rings, { key = bp, obj = desc, part = bp, kind = "ring" })
                                    end
                                end
                            end
                        end
                    end
                end
            end

            local combined = {}
            for _, r in ipairs(rings) do table.insert(combined, r) end
            for _, c in ipairs(chimneys) do
                -- Bỏ qua ống khói trên mái nếu đã có vòng trắng/prompt tương tác ngay bên dưới nó trong cùng ngôi nhà!
                local hasInteriorBelow = false
                for _, r in ipairs(rings) do
                    local dxz = Vector3.new(r.part.Position.X - c.part.Position.X, 0, r.part.Position.Z - c.part.Position.Z).Magnitude
                    if dxz <= 28 and math.abs(r.part.Position.Y - c.part.Position.Y) <= 48 then
                        hasInteriorBelow = true
                        break
                    end
                end
                if not hasInteriorBelow then
                    table.insert(combined, c)
                end
            end
            return combined, #rings
        end

        local function interactWithDeliverySpot(spotObj, spotPart, maxDist, maxAllowedY, skipPart)
            if spotObj then triggerPromptOrTouch(spotObj, true) end
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local rad = tonumber(maxDist) or 26
                local pFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
                    or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
                local scanContainers = { spotObj, workspace }
                local mapFolder = workspace:FindFirstChild("Map")
                if mapFolder then
                    for _, m in ipairs(mapFolder:GetChildren()) do
                        local mp = m:IsA("BasePart") and m or m:FindFirstChildWhichIsA("BasePart", true)
                        if not mp or (mp.Position - hrp.Position).Magnitude <= 900 then
                            table.insert(scanContainers, m)
                        end
                    end
                end
                for _, container in ipairs(scanContainers) do
                    if container and container.Parent then
                        local items = (container == workspace) and container:GetChildren() or container:GetDescendants()
                        for _, d in ipairs(items) do
                            if d:IsA("ProximityPrompt") and d.Enabled ~= false then
                                local bp = d.Parent and (d.Parent:IsA("BasePart") and d.Parent or d.Parent:FindFirstChildWhichIsA("BasePart", true))
                                if bp and bp ~= skipPart and (not maxAllowedY or bp.Position.Y <= maxAllowedY) and (bp.Position - hrp.Position).Magnitude <= rad then
                                    pcall(function()
                                        local oldH = d.HoldDuration
                                        if type(pFn) == "function" then
                                            d.HoldDuration = 0
                                            pFn(d)
                                            d.HoldDuration = oldH
                                        else
                                            d:InputHoldBegin()
                                            task.wait(math.clamp(oldH + 0.12, 0.12, 1.6))
                                            d:InputHoldEnd()
                                        end
                                    end)
                                end
                            end
                        end
                    end
                end
                local menuOpen = (type(RuntimeEnv.HAOTOOL_IS_MENU_OPEN) == "function" and RuntimeEnv.HAOTOOL_IS_MENU_OPEN())
                    or (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true)
                if (not menuOpen) and not UserInputService:GetFocusedTextBox() then
                    pcall(function()
                        if UserInputService.TouchEnabled then
                            local pg = Player:FindFirstChildOfClass("PlayerGui")
                            local cg = game:GetService("CoreGui")
                            for _, uiRoot in ipairs({ pg, cg }) do
                                if uiRoot then
                                    local pGui = uiRoot:FindFirstChild("ProximityPrompts") or uiRoot:FindFirstChild("ProximityPromptGui")
                                    if pGui then
                                        for _, b in ipairs(pGui:GetDescendants()) do
                                            if b:IsA("GuiButton") and b.Visible and b.AbsoluteSize.X >= 20 then
                                                local sg = b:FindFirstAncestorOfClass("ScreenGui")
                                                local ix, iy = 0, 0
                                                if not (sg and sg.IgnoreGuiInset) then
                                                    local okG, inset = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
                                                    ix, iy = (okG and inset and inset.X or 0), (okG and inset and inset.Y or 0)
                                                end
                                                local tx = math.floor(b.AbsolutePosition.X + b.AbsoluteSize.X * 0.5 + ix)
                                                local ty = math.floor(b.AbsolutePosition.Y + b.AbsoluteSize.Y * 0.5 + iy)
                                                VirtualInputManager:SendTouchEvent(6, 0, tx, ty)
                                                task.wait(0.18)
                                                VirtualInputManager:SendTouchEvent(6, 2, tx, ty)
                                                break
                                            end
                                        end
                                    end
                                end
                            end
                        else
                            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                            task.wait(0.16)
                            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                        end
                    end)
                end
            end
            if spotPart and spotPart.Parent then
                triggerPromptOrTouch(spotPart, true)
            end
        end

        local function talkToSantaForDelivery(santaNpc)
            stopFarmMovement()
            local sawCooldown = false
            local gc = getconnections or (getgenv and getgenv().getconnections)
            local pFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
                or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)

            local pp = santaNpc and santaNpc:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pp and type(pFn) == "function" then
                pcall(function()
                    local h = pp.HoldDuration
                    pp.HoldDuration = 0
                    pFn(pp)
                    pp.HoldDuration = h
                end)
                task.wait(0.32)
            else
                triggerPromptOrTouch(santaNpc, false)
                task.wait(0.32)
            end

            for _ = 1, 3 do
                local pg = Player:FindFirstChildOfClass("PlayerGui")
                local mainGui = pg and pg:FindFirstChild("Main")
                local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
                if not (dlg and dlg.Visible) then break end

                local dlgTexts = {}
                local btns = {}
                for _, d in ipairs(dlg:GetDescendants()) do
                    if d:IsA("TextLabel") and type(d.Text) == "string" and d.Text ~= "" then
                        table.insert(dlgTexts, string.lower(d.Text))
                    elseif d:IsA("GuiButton") and d.Visible then
                        local parts = {}
                        if d:IsA("TextButton") and d.Text ~= "" then table.insert(parts, d.Text) end
                        for _, child in ipairs(d:GetDescendants()) do
                            if child:IsA("TextLabel") and child.Text ~= "" then table.insert(parts, child.Text) end
                        end
                        table.insert(btns, { btn = d, txt = string.lower(table.concat(parts, " ")), name = string.lower(d.Name) })
                    end
                end
                local bodyLow = table.concat(dlgTexts, " ")
                if bodyLow:find("wait", 1, true) or bodyLow:find("come back", 1, true)
                    or bodyLow:find("cooldown", 1, true) or bodyLow:find("minute", 1, true)
                    or bodyLow:find("chờ", 1, true) or bodyLow:find("quay lại", 1, true) or bodyLow:find("phút", 1, true) then
                    sawCooldown = true
                end

                local pickBtn = nil
                local function isRejectedOpt(t)
                    return t:find("reset", 1, true) or t:find("stocking", 1, true)
                        or t:find("bỏ qua", 1, true) or t:find("bo qua", 1, true)
                        or t:find("cancel", 1, true) or t:find("close", 1, true) or t:find("đóng", 1, true)
                        or t == "không" or t == "no" or t == "nevermind"
                end
                for _, info in ipairs(btns) do
                    if not isRejectedOpt(info.txt) and (
                        info.txt:find("deliver", 1, true) or info.txt:find("accept", 1, true)
                        or info.txt:find("start", 1, true) or info.txt:find("help", 1, true)
                        or info.txt:find("give", 1, true) or info.txt:find("claim", 1, true)
                        or info.txt:find("receive", 1, true) or info.txt:find("reward", 1, true)
                        or info.txt:find("gift", 1, true) or info.txt:find("present", 1, true)
                        or info.txt:find("sure", 1, true) or info.txt:find("yes", 1, true)
                        or info.txt:find("nhận", 1, true) or info.txt:find("giao", 1, true)
                        or info.txt:find("đưa", 1, true) or info.txt:find("tặng", 1, true)
                        or info.txt:find("quà", 1, true) or info.txt:find("có", 1, true)
                        or info.txt:find("đồng ý", 1, true)
                    ) then
                        pickBtn = info.btn
                        break
                    end
                end
                if not pickBtn then
                    local opt1 = dlg:FindFirstChild("Option1") or dlg:FindFirstChild("Option1", true)
                    if opt1 and opt1:IsA("GuiButton") and opt1.Visible then
                        local oParts = {}
                        if opt1:IsA("TextButton") and opt1.Text ~= "" then table.insert(oParts, opt1.Text) end
                        for _, child in ipairs(opt1:GetDescendants()) do
                            if child:IsA("TextLabel") and child.Text ~= "" then table.insert(oParts, child.Text) end
                        end
                        if not isRejectedOpt(string.lower(table.concat(oParts, " "))) then
                            pickBtn = opt1
                        end
                    end
                end
                if not pickBtn then break end

                if type(gc) == "function" then
                    for _, sigName in ipairs({ "Activated", "MouseButton1Click", "TouchTap" }) do
                        local okS, sig = pcall(function() return pickBtn[sigName] end)
                        if okS and sig then
                            for _, conn in ipairs(gc(sig)) do
                                if conn and type(conn.Fire) == "function" then pcall(function() conn:Fire() end) end
                            end
                        end
                    end
                end
                local fireSig = RuntimeEnv.firesignal or _G.firesignal
                if type(fireSig) == "function" then
                    pcall(fireSig, pickBtn.Activated)
                    pcall(fireSig, pickBtn.MouseButton1Click)
                end
                local menuOpen = (type(RuntimeEnv.HAOTOOL_IS_MENU_OPEN) == "function" and RuntimeEnv.HAOTOOL_IS_MENU_OPEN())
                    or (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true)
                if (not menuOpen) and not UserInputService:GetFocusedTextBox() then
                    pcall(function()
                        local sg = pickBtn:FindFirstAncestorOfClass("ScreenGui")
                        local ix, iy = 0, 0
                        if not (sg and sg.IgnoreGuiInset) then
                            local okG, inset = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
                            ix, iy = (okG and inset and inset.X or 0), (okG and inset and inset.Y or 0)
                        end
                        local tx = math.floor(pickBtn.AbsolutePosition.X + pickBtn.AbsoluteSize.X * 0.5 + ix)
                        local ty = math.floor(pickBtn.AbsolutePosition.Y + pickBtn.AbsoluteSize.Y * 0.5 + iy)
                        if UserInputService.TouchEnabled then
                            VirtualInputManager:SendTouchEvent(7, 0, tx, ty)
                            task.wait(0.05)
                            VirtualInputManager:SendTouchEvent(7, 2, tx, ty)
                        else
                            VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 0)
                            task.wait(0.05)
                            VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 0)
                        end
                    end)
                end
                task.wait(0.35)
            end
            return sawCooldown
        end

        local function finishChimneyDeliveryBatch(msg)
            xmas.lastDeliverDoneAt = os.clock()
            xmas.activeDeliverySessionUntil = 0
            xmas.hadCarryingGiftThisBatch = false
            xmas.santaLastVisitedBatch = false
            xmas.chimneyState = "outside"
            xmas.chimneyEntryOutsidePos = nil
            xmas.chimneyRoomOrigin = nil
            xmas.chimneyRoomNpcDone = false
            xmas.chimneyNpcTries = 0
            xmas.chimneyActiveKey = nil
            RuntimeEnv.HAOTOOL_CHIMNEY_ROOM_DONE = false
            table.clear(xmas.visitedChimneys)
            if clearFarmTarget then clearFarmTarget() end
            pcall(setNoclip, false)
            setXmasStatus(msg or "✅ Đã phát hết quà vào ống khói — dừng giao quà!")
            return false
        end

        local function resetChimneyRoomState(markVisited)
            if markVisited and xmas.chimneyActiveKey then
                xmas.visitedChimneys[xmas.chimneyActiveKey] = os.clock()
            end
            xmas.chimneyState = "outside"
            xmas.chimneyEntryOutsidePos = nil
            xmas.chimneyRoomOrigin = nil
            xmas.chimneyRoomNpcDone = false
            xmas.chimneyNpcTries = 0
            xmas.chimneyActiveKey = nil
            xmas.chimneyProbeDone = false
            xmas.chimneyExitTries = 0
            RuntimeEnv.HAOTOOL_CHIMNEY_ROOM_DONE = false
        end

        local isGhostOrCorpseMob, collectNearbyBrokenBoxDrops

        local function hasCeilingAbove(hrp)
            if not hrp or not hrp.Parent then return false end
            local hit = false
            pcall(function()
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                local ex = { Player.Character }
                local en = workspace:FindFirstChild("Enemies")
                local npcs = workspace:FindFirstChild("NPCs")
                if en then table.insert(ex, en) end
                if npcs then table.insert(ex, npcs) end
                params.FilterDescendantsInstances = ex
                local res = workspace:Raycast(hrp.Position, Vector3.new(0, 42, 0), params)
                if res and res.Instance and res.Instance.CanCollide and res.Instance.Transparency < 0.85 then
                    hit = true
                end
            end)
            return hit
        end

        local function walkToInRoom(goalPos, maxWait, stopDist)
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hrp or not hum or not goalPos then return false end
            -- Tuyệt đối tắt noclip & BodyVelocity bay lên trần nhà! Đi bộ dưới sàn tới đúng NPC / lò sưởi thoát.
            stopFarmMovement()
            pcall(setNoclip, false)
            pcall(function()
                local bv = hrp:FindFirstChild("HAOTOOL_FlightBV")
                if bv then bv:Destroy() end
                local wbv = hrp:FindFirstChild("HAOTOOL_WaitHoverBV")
                if wbv then wbv:Destroy() end
            end)
            local arrDist = tonumber(stopDist) or 5.0
            local deadline = os.clock() + (tonumber(maxWait) or 2.8)
            local lastPos = hrp.Position
            local stuckAt = os.clock()
            while os.clock() < deadline and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                char = Player.Character
                hrp = char and char:FindFirstChild("HumanoidRootPart")
                hum = char and char:FindFirstChildOfClass("Humanoid")
                if not hrp or not hum then return false end
                local flat = Vector3.new(goalPos.X - hrp.Position.X, 0, goalPos.Z - hrp.Position.Z)
                if flat.Magnitude <= arrDist then
                    hum:MoveTo(hrp.Position)
                    return true
                end
                hum:MoveTo(Vector3.new(goalPos.X, hrp.Position.Y, goalPos.Z))
                if (hrp.Position - lastPos).Magnitude < 0.45 then
                    if (os.clock() - stuckAt) >= 0.7 then
                        hum.Jump = true
                        stuckAt = os.clock()
                    end
                else
                    lastPos = hrp.Position
                    stuckAt = os.clock()
                end
                task.wait(0.14)
            end
            return false
        end

        local function runInsideChimneyRoom(npModel, npPos)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then return true end
            local now = os.clock()
            local origin = xmas.chimneyRoomOrigin or hrp.Position
            local entryOut = xmas.chimneyEntryOutsidePos
            local roofAbove = hasCeilingAbove(hrp)
            local floorMaxY = origin.Y + 14.0

            -- Chỉ thoát trạng thái "inside" khi THỰC SỰ đã ra ngoài (trên mái hoặc không còn trần nhà sau khi teleport xa)!
            if (now - (xmas.chimneyRoomEnteredAt or 0)) > 1.2 then
                if entryOut and (hrp.Position - entryOut).Magnitude <= 55 and hrp.Position.Y >= entryOut.Y - 6 then
                    resetChimneyRoomState(true)
                    readChristmasInventory(true)
                    return true
                end
                if (not roofAbove) and npPos and (origin - npPos).Magnitude > 500 and (hrp.Position - npPos).Magnitude <= 420 then
                    resetChimneyRoomState(true)
                    readChristmasInventory(true)
                    return true
                end
            end
            if (now - (xmas.chimneyRoomEnteredAt or 0)) >= 90.0 then
                resetChimneyRoomState(true)
                setXmasStatus("⏳ Hết thời gian trong nhà ống khói — trở lại quét ngoài đảo.")
                return true
            end
            xmas.activeDeliverySessionUntil = math.max(xmas.activeDeliverySessionUntil or 0, now + 60)
            if RuntimeEnv.HAOTOOL_CHIMNEY_ROOM_DONE == true then
                RuntimeEnv.HAOTOOL_CHIMNEY_ROOM_DONE = false
                xmas.chimneyRoomNpcDone = true
            end

            -- Bước 1: Nếu NPC trong nhà là quái / biến thành quái -> đánh hạ hết ngay trong phòng!
            local enemies = workspace:FindFirstChild("Enemies")
            if enemies then
                local roomMob, bestMD = nil, 130
                for _, mob in ipairs(enemies:GetChildren()) do
                    if (not isGhostOrCorpseMob(mob)) and Players:GetPlayerFromCharacter(mob) == nil then
                        local mr = mob:FindFirstChild("HumanoidRootPart")
                        if mr and mr.Position.Y <= floorMaxY + 10 then
                            local md = (mr.Position - hrp.Position).Magnitude
                            if md < bestMD then
                                bestMD = md
                                roomMob = mob
                            end
                        end
                    end
                end
                if roomMob then
                    setXmasStatus("⚔️ Trong nhà ống khói: NPC là quái (" .. tostring(roomMob.Name) .. ") — đang đánh!")
                    if engageTarget(roomMob, roomMob.Name, _G.SelectWeapon, true) then
                        if collectNearbyBrokenBoxDrops then
                            collectNearbyBrokenBoxDrops(hrp.Position, 55)
                        end
                        return true
                    end
                    if type(RuntimeEnv.HAOTOOL_GHOST_MOBS) == "table" then
                        RuntimeEnv.HAOTOOL_GHOST_MOBS[roomMob] = now + 20
                    end
                    if clearFarmTarget then clearFarmTarget() end
                end
            end

            if collectNearbyBrokenBoxDrops then
                collectNearbyBrokenBoxDrops(hrp.Position, 55)
            end

            local function isExitHint(txt)
                return txt:find("chimney", 1, true) or txt:find("ống khói", 1, true) or txt:find("ong khoi", 1, true)
                    or txt:find("exit", 1, true) or txt:find("leave", 1, true) or txt:find("outside", 1, true)
                    or txt:find("climb", 1, true) or txt:find("go up", 1, true) or txt:find("return", 1, true)
                    or txt:find("back", 1, true) or txt:find("up", 1, true) or txt:find("door", 1, true)
                    or txt:find("lên", 1, true) or txt:find("len", 1, true) or txt:find("leo", 1, true)
                    or txt:find("ra ngoài", 1, true) or txt:find("rời", 1, true) or txt:find("thoát", 1, true)
                    or txt:find("thoat", 1, true) or txt:find("fireplace", 1, true) or txt:find("lò sưởi", 1, true)
                    or txt:find("hearth", 1, true) or txt:find("ladder", 1, true) or txt:find("portal", 1, true)
            end

            local npcObj, npcPart, npcDist = nil, nil, 120
            local exitObj, exitPart, exitDist, exitTier = nil, nil, 130, 0
            local npcsF = workspace:FindFirstChild("NPCs")
            local mapF = workspace:FindFirstChild("Map")
            -- QUAN TRỌNG: BẮT BUỘC quét CẢ npModel (lỗi cũ bỏ qua npModel làm không thấy ống khói thoát trong nhà!)
            local scanRoots = { npcsF, npModel, workspace }
            if mapF then
                for _, m in ipairs(mapF:GetChildren()) do
                    if m ~= npModel then
                        local mp = m:IsA("BasePart") and m or m:FindFirstChildWhichIsA("BasePart", true)
                        if not mp or (mp.Position - origin).Magnitude <= 450 then
                            table.insert(scanRoots, m)
                        end
                    end
                end
            end
            local giftBreakF = workspace:FindFirstChild("ChristmasGiftBoxes")
            local seenI = {}
            local probeRows = {}
            for _, root in ipairs(scanRoots) do
                if root and root.Parent then
                    local list = (root == workspace) and root:GetChildren() or root:GetDescendants()
                    for _, d in ipairs(list) do
                        if not seenI[d] and (not giftBreakF or not d:IsDescendantOf(giftBreakF)) then
                            local isInteract = d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("TouchTransmitter")
                            if isInteract and d.Parent and (not d:IsA("ProximityPrompt") or d.Enabled ~= false) then
                                local host = d.Parent
                                local bp = host:IsA("BasePart") and host or host:FindFirstChildWhichIsA("BasePart", true)
                                -- Loại trừ chính ống khói TRÊN MÁI đã đi vào (chimneyActiveKey) và mọi điểm cao hơn sàn nhà (> origin.Y + 14)!
                                if bp and bp ~= xmas.chimneyActiveKey and host ~= xmas.chimneyActiveKey and bp.Position.Y <= floorMaxY then
                                    local distO = (bp.Position - origin).Magnitude
                                    if distO <= 125 then
                                        seenI[d] = true
                                        local pTxt = d:IsA("ProximityPrompt") and string.lower(tostring(d.ActionText or "") .. " " .. tostring(d.ObjectText or "")) or ""
                                        local hLow = string.lower(host.Name .. " " .. (host.Parent and host.Parent.Name or "") .. " " .. pTxt)
                                        table.insert(probeRows, string.format("[%s dist=%.0f dy=%.1f] %s txt=%q", d.ClassName, distO, bp.Position.Y - origin.Y, host:GetFullName(), pTxt))
                                        if not (hLow:find("santa", 1, true) or hLow:find("tree elf", 1, true) or hLow:find("zioles", 1, true)) then
                                            if isExitHint(hLow) then
                                                local tier = (d:IsA("ProximityPrompt") or d:IsA("ClickDetector")) and 3 or 2
                                                if tier > exitTier or (tier == exitTier and distO < exitDist) then
                                                    exitTier, exitDist, exitObj, exitPart = tier, distO, host, bp
                                                end
                                            elseif not xmas.chimneyRoomNpcDone and (d:IsA("ProximityPrompt") or d:IsA("ClickDetector")) and distO < npcDist then
                                                npcDist, npcObj, npcPart = distO, host, bp
                                            end
                                        end
                                    end
                                end
                            elseif d:IsA("BillboardGui") and d.Enabled ~= false and d.Parent then
                                local host = d.Adornee or d.Parent
                                local bp = host and (host:IsA("BasePart") and host or host:FindFirstChildWhichIsA("BasePart", true))
                                if bp and bp ~= xmas.chimneyActiveKey and bp.Position.Y <= floorMaxY then
                                    local distO = (bp.Position - origin).Magnitude
                                    if distO <= 125 then
                                        local ctx = string.lower(d.Name .. " " .. host.Name .. " " .. (host.Parent and host.Parent.Name or ""))
                                        table.insert(probeRows, string.format("[BBG dist=%.0f dy=%.1f] %s", distO, bp.Position.Y - origin.Y, host:GetFullName()))
                                        if (not ctx:find("santa", 1, true)) and (isExitHint(ctx) or ctx:find("arrow", 1, true) or ctx:find("indicator", 1, true) or ctx:find("fire", 1, true) or xmas.chimneyRoomNpcDone) then
                                            if exitTier < 4 or (exitTier == 4 and distO < exitDist) then
                                                exitTier, exitDist, exitObj, exitPart = 4, distO, host, bp
                                            end
                                        end
                                    end
                                end
                            elseif d:IsA("Fire") and d.Enabled ~= false and d.Parent and d.Parent:IsA("BasePart") then
                                local bp = d.Parent
                                if bp ~= xmas.chimneyActiveKey and bp.Position.Y <= floorMaxY then
                                    local distO = (bp.Position - origin).Magnitude
                                    if distO <= 125 and (exitTier < 2 or (exitTier == 2 and distO < exitDist)) then
                                        exitTier, exitDist, exitObj, exitPart = 2, distO, bp, bp
                                        table.insert(probeRows, string.format("[FIRE dist=%.0f dy=%.1f] %s", distO, bp.Position.Y - origin.Y, bp:GetFullName()))
                                    end
                                end
                            elseif (d:IsA("Model") or d:IsA("BasePart")) and d ~= Player.Character and d ~= xmas.chimneyActiveKey then
                                local dl = string.lower(d.Name)
                                local isEnemyDesc = (enemies ~= nil) and d:IsDescendantOf(enemies)
                                local isNpcCand = (not xmas.chimneyRoomNpcDone) and d:IsA("Model") and (not isEnemyDesc)
                                    and (Players:GetPlayerFromCharacter(d) == nil)
                                    and (root == npcsF or d:FindFirstChildOfClass("Humanoid") ~= nil)
                                    and not (dl:find("santa", 1, true) or dl:find("tree elf", 1, true) or dl:find("zioles", 1, true))
                                if isNpcCand then
                                    local bp = d:FindFirstChild("HumanoidRootPart") or d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart", true)
                                    if bp and bp.Position.Y <= floorMaxY then
                                        local distO = (bp.Position - origin).Magnitude
                                        if distO <= 115 and distO < npcDist then
                                            npcDist, npcObj, npcPart = distO, d, bp
                                        end
                                    end
                                elseif exitTier < 2 and isExitHint(dl) then
                                    local bp = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart", true)
                                    if bp and bp ~= xmas.chimneyActiveKey and bp.Position.Y <= floorMaxY then
                                        local distO = (bp.Position - origin).Magnitude
                                        if distO <= 125 and distO < exitDist then
                                            exitTier, exitDist, exitObj, exitPart = 1, distO, d, bp
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end

            -- Nếu thực sự KHÔNG có trần nhà, KHÔNG có quái, KHÔNG có NPC, KHÔNG có ống khói thoát sau 8s -> thoát an toàn
            if (not roofAbove) and (not npcObj) and (not exitObj) and (now - (xmas.chimneyRoomEnteredAt or 0)) > 8.0 then
                resetChimneyRoomState(true)
                setXmasStatus("⚠️ Không thấy NPC/ống khói thoát quanh đây — quay lại đảo Cực Bắc.")
                return true
            end

            -- Bước 2: Đi bộ dưới sàn tới NPC hiền -> đưa quà & nhận quà (không bay xuyên trần!)
            if (not xmas.chimneyRoomNpcDone) and npcObj and npcPart then
                setXmasStatus("🎁 Trong nhà ống khói: đi bộ đưa quà / nhận quà từ " .. tostring(npcObj.Name) .. "...")
                walkToInRoom(npcPart.Position, 2.8)
                xmas.chimneyNpcTries = (xmas.chimneyNpcTries or 0) + 1
                interactWithDeliverySpot(npcObj, npcPart, 20, floorMaxY, xmas.chimneyActiveKey)
                task.wait(0.32)
                talkToSantaForDelivery(npcObj:IsA("Model") and npcObj or npcObj.Parent)
                task.wait(0.55)
                if enemies then
                    for _, mob in ipairs(enemies:GetChildren()) do
                        if (not isGhostOrCorpseMob(mob)) and Players:GetPlayerFromCharacter(mob) == nil then
                            local mr = mob:FindFirstChild("HumanoidRootPart")
                            if mr and mr.Position.Y <= floorMaxY + 10 and (mr.Position - hrp.Position).Magnitude <= 130 then
                                xmas.chimneyRoomNpcDone = true
                                return true
                            end
                        end
                    end
                end
                readChristmasInventory(true)
                if (not npcObj.Parent) or xmas.chimneyNpcTries >= 3 then
                    xmas.chimneyRoomNpcDone = true
                else
                    local hasEnabledPP = npcObj:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if not hasEnabledPP or hasEnabledPP.Enabled == false then
                        xmas.chimneyRoomNpcDone = true
                    end
                end
                return true
            end

            -- Bước 3: Đi thẳng vào lò sưởi (có mũi tên trắng ▼) để game đẩy ngược lên ống khói!
            local targetExitPos = (exitPart and exitPart.Position) or origin
            setXmasStatus("🚶 Xong việc — đi thẳng vào lò sưởi thoát" .. (exitPart and (" (" .. tostring(exitPart.Name) .. ")") or " (điểm vào)") .. "...")
            walkToInRoom(targetExitPos, 3.2, 1.8)
            local beforeExit = hrp.Position
            xmas.chimneyExitTries = (xmas.chimneyExitTries or 0) + 1
            interactWithDeliverySpot(exitObj, exitPart, 20, floorMaxY, xmas.chimneyActiveKey)
            -- Nếu ống khói thoát là vùng chạm TouchTransmitter ngay sát sàn -> chạm trực tiếp tại đúng Y sàn (KHÔNG bay lên trần!)
            if exitPart and exitPart.Parent and exitPart:FindFirstChildOfClass("TouchTransmitter") then
                pcall(function()
                    local cNow = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    local tFn = (type(firetouchinterest) == "function" and firetouchinterest)
                        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
                    if cNow and type(tFn) == "function" then
                        tFn(cNow, exitPart, 0)
                        task.wait(0.05)
                        if cNow.Parent and exitPart.Parent then tFn(cNow, exitPart, 1) end
                    end
                end)
            end
            task.wait(0.85)
            local hrpAfter = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            local exitedNow = hrpAfter and (
                (hrpAfter.Position - beforeExit).Magnitude > 65
                or (entryOut and (hrpAfter.Position - entryOut).Magnitude <= 55 and hrpAfter.Position.Y >= entryOut.Y - 6)
                or ((not hasCeilingAbove(hrpAfter)) and npPos and (origin - npPos).Magnitude > 500 and (hrpAfter.Position - npPos).Magnitude <= 420)
            )
            if exitedNow then
                resetChimneyRoomState(true)
                readChristmasInventory(true)
                if xmas.hadCarryingGiftThisBatch and not xmas.carryingGift then
                    finishChimneyDeliveryBatch("✅ Đã phát hết quà vào ống khói — dừng giao quà!")
                end
            elseif (not xmas.chimneyProbeDone) and xmas.chimneyExitTries >= 2 then
                xmas.chimneyProbeDone = true
                pcall(function()
                    if type(writefile) == "function" then
                        if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("HaoToolHub") then
                            makefolder("HaoToolHub")
                        end
                        local header = string.format("HAOTOOL v6.4.6 CHIMNEY PROBE | pos=%.0f,%.0f,%.0f | origin=%.0f,%.0f,%.0f | roof=%s | exit=%s | count=%d",
                            hrp.Position.X, hrp.Position.Y, hrp.Position.Z,
                            origin.X, origin.Y, origin.Z, tostring(roofAbove),
                            exitPart and exitPart:GetFullName() or "nil", #probeRows)
                        table.insert(probeRows, 1, header)
                        writefile("HaoToolHub/chimney_probe.txt", table.concat(probeRows, "\n"))
                    end
                end)
            end
            return true
        end

        local function runChimneyDeliveryStep(npModel, npPos)
            if xmas.chimneyState == "inside" then
                return runInsideChimneyRoom(npModel, npPos)
            end
            local now = os.clock()
            local targets = collectChimneysOnIsland(npModel, npPos)
            if xmas.carryingGift then xmas.hadCarryingGiftThisBatch = true end

            -- Nếu trước đó đang cầm quà mà nay túi quà đã hết -> dừng giao quà ngay!
            if xmas.hadCarryingGiftThisBatch and not xmas.carryingGift then
                return finishChimneyDeliveryBatch("✅ Đã phát hết quà vào ống khói — dừng giao quà!")
            end

            local deliveryActive = xmas.carryingGift or (now < xmas.activeDeliverySessionUntil and #targets > 0)

            -- Đang mang quà / phiên phát quà từ Santa đang mở -> vào từng ống khói / vòng giao (KHÔNG tụt mù Y-10 xuyên mái xuống biển!)
            if deliveryActive and #targets > 0 then
                xmas.santaLastVisitedBatch = true
                local pendingSpot = nil
                local doneCount = 0
                for _, ch in ipairs(targets) do
                    local lastVis = xmas.visitedChimneys[ch.key] or 0
                    if (now - lastVis) >= 1200 then
                        if not pendingSpot then pendingSpot = ch end
                    else
                        doneCount = doneCount + 1
                    end
                end

                if pendingSpot and doneCount < 8 then
                    local totalCount = math.max(#targets, 8)
                    setXmasStatus(string.format("🎅 Vào Ống Khói phát quà (%d/%d) — %s...", doneCount + 1, totalCount, pendingSpot.kind == "ring" and "vòng giao quà" or "ống khói trên mái"))
                    local targetPos = pendingSpot.part.Position
                    toTarget(CFrame.new(targetPos + Vector3.new(0, pendingSpot.kind == "ring" and 2.0 or 2.8, 0)))
                    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    if not hrp then return true end
                    local prevPos = hrp.Position
                    stopFarmMovement()
                    interactWithDeliverySpot(pendingSpot.obj, pendingSpot.part, 24)

                    local function checkEnteredRoom(cHrp)
                        if not cHrp then return false end
                        if (cHrp.Position - prevPos).Magnitude > 85 then return true end
                        if (prevPos.Y - cHrp.Position.Y) >= 14 and hasCeilingAbove(cHrp) then return true end
                        return false
                    end

                    -- Chờ tới 1.8s xem game có teleport hoặc thả rơi xuống trong nhà ống khói không
                    local enteredRoom = false
                    local waitEnd = os.clock() + 1.8
                    while os.clock() < waitEnd and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                        task.wait(0.2)
                        if checkEnteredRoom(Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")) then
                            enteredRoom = true
                            break
                        end
                    end

                    -- Nếu là ống khói mái chưa nhảy vào -> chạm nhẹ ngay miệng trên (KHÔNG tụt Y-10 qua sàn!) rồi chờ lại 1.5s
                    if (not enteredRoom) and pendingSpot.kind == "chimney" and pendingSpot.part.Parent then
                        local cHrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                        if cHrp then
                            cHrp.CFrame = CFrame.new(targetPos.X, math.max(targetPos.Y + 0.8, 12), targetPos.Z)
                            cHrp.AssemblyLinearVelocity = Vector3.zero
                        end
                        interactWithDeliverySpot(pendingSpot.obj, pendingSpot.part, 24)
                        local wait2 = os.clock() + 1.5
                        while os.clock() < wait2 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                            task.wait(0.2)
                            if checkEnteredRoom(Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")) then
                                enteredRoom = true
                                break
                            end
                        end
                    end

                    if enteredRoom then
                        local cHrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                        xmas.chimneyState = "inside"
                        xmas.chimneyEntryOutsidePos = prevPos
                        xmas.chimneyRoomOrigin = cHrp and cHrp.Position or prevPos
                        xmas.chimneyRoomEnteredAt = os.clock()
                        xmas.chimneyRoomNpcDone = false
                        xmas.chimneyNpcTries = 0
                        xmas.chimneyExitTries = 0
                        xmas.chimneyProbeDone = false
                        xmas.chimneyActiveKey = pendingSpot.key
                        RuntimeEnv.HAOTOOL_CHIMNEY_ROOM_DONE = false
                        setXmasStatus("🏠 Đã vào trong nhà ống khói — đi bộ gặp NPC/đánh quái...")
                        return true
                    end

                    xmas.visitedChimneys[pendingSpot.key] = os.clock()
                    task.wait(0.3)
                    readChristmasInventory(true)
                    if xmas.hadCarryingGiftThisBatch and not xmas.carryingGift then
                        finishChimneyDeliveryBatch("✅ Đã phát hết quà vào ống khói — dừng giao quà!")
                    end
                    return true
                else
                    return finishChimneyDeliveryBatch("✅ Đã phát hết quà tại các ống khói — dừng giao quà!")
                end
            end

            if (now - xmas.lastDeliverDoneAt) < 1800 and not deliveryActive then
                return false
            end
            if now < xmas.lastSantaRetryAt or (now - xmas.lastSantaAt) < 8.0 then
                return false
            end

            local santaNpc, santaPos = findSantaNpcStrict(npModel, npPos)
            if not santaNpc then return false end

            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - santaPos).Magnitude > 14 then
                setXmasStatus("🎅 Đang bay gặp Santa Claus nhận quà giao 8 Ống Khói...")
                toTarget(CFrame.new(santaPos + Vector3.new(0, 2.5, 4)))
                return true
            end
            xmas.lastSantaAt = now
            local sawCooldown = talkToSantaForDelivery(santaNpc)
            task.wait(0.45)
            readChristmasInventory(true)
            local allAfter, ringsAfter = collectChimneysOnIsland(npModel, npPos)
            if xmas.carryingGift or ringsAfter > 0 then
                table.clear(xmas.visitedChimneys)
                xmas.hadCarryingGiftThisBatch = xmas.carryingGift
                xmas.activeDeliverySessionUntil = os.clock() + 240
                xmas.santaLastVisitedBatch = true
                xmas.lastSantaRetryAt = 0
                setXmasStatus("🎅 Đã nhận nhiệm vụ giao 8 Ống Khói từ Santa — bắt đầu đi giao!")
            elseif sawCooldown then
                xmas.lastDeliverDoneAt = os.clock()
                xmas.activeDeliverySessionUntil = 0
                setXmasStatus("⏳ Nhiệm vụ Ống Khói đang hồi 30 phút.")
            elseif #allAfter > 0 then
                -- Không xác nhận được nhiệm vụ từ Santa -> giãn thử lại 10 phút tránh giật người chơi về North Pole giữa đường!
                table.clear(xmas.visitedChimneys)
                xmas.hadCarryingGiftThisBatch = false
                xmas.activeDeliverySessionUntil = 0
                xmas.lastSantaRetryAt = os.clock() + 600
                setXmasStatus("⏳ Santa chưa sẵn sàng giao quà — tiếp tục săn Hộp Quà kiếm Kẹo.")
            else
                -- Chưa thấy Ống Khói / Santa bận -> thử lại sau 10 phút tránh bay vòng đi vòng lại
                xmas.lastSantaRetryAt = os.clock() + 600
            end
            return true
        end


        local function findKrampusCoverPoint(bossPos, hrp)
            local nowC = os.clock()
            if (nowC - (xmas.krampusCrystalScanAt or 0)) >= 2.0 then
                xmas.krampusCrystalScanAt = nowC
                xmas.krampusCrystals = {}
                local mapF = workspace:FindFirstChild("Map")
                for _, src in ipairs({ mapF, workspace }) do
                    if src then
                        for _, d in ipairs(src:GetDescendants()) do
                            if d:IsA("BasePart") and d.Transparency < 0.85 and d.Size.Y >= 8 then
                                local dl = string.lower(d.Name)
                                local pl = d.Parent and string.lower(d.Parent.Name) or ""
                                if (dl:find("crystal", 1, true) or dl:find("icicle", 1, true)
                                    or dl:find("icepillar", 1, true) or dl:find("ice_pillar", 1, true)
                                    or dl:find("glacial", 1, true) or pl:find("crystal", 1, true))
                                    and (d.Position - bossPos).Magnitude <= 220 then
                                    table.insert(xmas.krampusCrystals, d)
                                end
                            end
                        end
                    end
                end
            end
            local bestPos, bestD = nil, math.huge
            for _, cr in ipairs(xmas.krampusCrystals) do
                if cr and cr.Parent then
                    local d = (cr.Position - hrp.Position).Magnitude
                    if d < bestD then
                        bestD = d
                        local flatAway = Vector3.new(cr.Position.X - bossPos.X, 0, cr.Position.Z - bossPos.Z)
                        if flatAway.Magnitude < 0.5 then flatAway = Vector3.new(1, 0, 0) end
                        local halfW = math.max(cr.Size.X, cr.Size.Z) * 0.5
                        local targetY = math.max(cr.Position.Y - (cr.Size.Y * 0.25), 12)
                        bestPos = Vector3.new(
                            cr.Position.X + flatAway.Unit.X * (halfW + 4.5),
                            targetY,
                            cr.Position.Z + flatAway.Unit.Z * (halfW + 4.5)
                        )
                    end
                end
            end
            return bestPos
        end

        local function isKrampusNukeActive(krampus, bossPos)
            local eff = workspace:FindFirstChild("Effects")
            for _, src in ipairs({ krampus, eff, workspace:FindFirstChild("_WorldOrigin") }) do
                if src then
                    for _, ch in ipairs(src:GetChildren()) do
                        local cl = string.lower(ch.Name)
                        if cl:find("blizzard", 1, true) or cl:find("snowstorm", 1, true)
                            or cl:find("nuke", 1, true) or cl:find("nova", 1, true)
                            or cl:find("eruption", 1, true) or cl:find("storm", 1, true) then
                            local bp = ch:IsA("BasePart") and ch or ch:FindFirstChildWhichIsA("BasePart", true)
                            if (not bp) or (bp.Position - bossPos).Magnitude <= 260 then
                                return true
                            end
                        end
                    end
                end
            end
            return false
        end

        local function runKrampusStep(npModel, npPos)
            local nowK0 = os.clock()
            local krampus = findNamedSpawnBoss({ "Krampus" })
            if krampus then
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local kRoot = krampus:FindFirstChild("HumanoidRootPart") or krampus.PrimaryPart or krampus:FindFirstChildWhichIsA("BasePart", true)
                if kRoot then
                    xmas.krampusWasAlive = true
                    xmas.krampusLastPos = kRoot.Position
                end
                if hrp and kRoot then
                    local lowHp = hum and hum.MaxHealth > 0 and (hum.Health / hum.MaxHealth) <= 0.45
                    local nukeNow = isKrampusNukeActive(krampus, kRoot.Position)
                    if (nukeNow or (lowHp and nowK0 >= (xmas.krampusCoverCooldownAt or 0))) and nowK0 >= (xmas.krampusCoverUntil or 0) then
                        local coverPos = findKrampusCoverPoint(kRoot.Position, hrp)
                        if coverPos then
                            xmas.krampusCoverUntil = nowK0 + 2.2
                            xmas.krampusCoverCooldownAt = nowK0 + 9.0
                        end
                    end
                    if nowK0 < (xmas.krampusCoverUntil or 0) then
                        local coverPos = findKrampusCoverPoint(kRoot.Position, hrp)
                        if coverPos then
                            setXmasStatus("🧊 Boss Krampus tung chiêu bão tuyết — đang nấp sau cột băng!")
                            toTarget(CFrame.new(coverPos))
                            holdWaitHover(coverPos)
                            return true
                        end
                    end
                end
                setXmasStatus("👹 Đang tiêu diệt Boss Krampus (2 phase · Kẹo, Stockings & Vương miện)!")
                engageSpawnedBoss(krampus, false, npPos)
                return true
            end

            -- Thu gom Candy / Stockings / Krampus Antlers Crown rơi trên mặt đất ngay sau khi hạ Krampus!
            if xmas.krampusWasAlive then
                xmas.krampusWasAlive = false
                xmas.krampusLootUntil = nowK0 + 3.0
            end
            if xmas.krampusLastPos and nowK0 < (xmas.krampusLootUntil or 0) then
                setXmasStatus("🎁 Đang nhặt phần thưởng sau khi hạ Boss Krampus (Kẹo / Stockings / Crown)...")
                if collectNearbyBrokenBoxDrops then
                    collectNearbyBrokenBoxDrops(xmas.krampusLastPos, 180)
                end
                task.wait(0.2)
                return true
            end

            -- Kiểm tra cổng Krampus Portal (cache mỗi 2.0s tránh lag GetDescendants mỗi nhịp 0.08s!)
            local nowK = os.clock()
            if (nowK - (xmas.krampusPortalScanAt or 0)) >= 2.0 then
                xmas.krampusPortalScanAt = nowK
                xmas.krampusPortalObj = nil
                xmas.krampusPortalPart = nil
                for _, src in ipairs({ npModel, workspace:FindFirstChild("Map"), workspace }) do
                    if src and not xmas.krampusPortalObj then
                        for _, desc in ipairs(src:GetDescendants()) do
                            local ln = string.lower(desc.Name)
                            if ln:find("krampus", 1, true) and (ln:find("portal", 1, true) or desc:FindFirstChildOfClass("TouchTransmitter") or desc:FindFirstChildOfClass("ProximityPrompt")) then
                                local bp = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
                                if bp and bp.Transparency < 0.95 then
                                    xmas.krampusPortalObj = desc
                                    xmas.krampusPortalPart = bp
                                    break
                                end
                            end
                        end
                    end
                end
            end
            if xmas.krampusPortalObj and xmas.krampusPortalObj.Parent and xmas.krampusPortalPart and xmas.krampusPortalPart.Parent then
                setXmasStatus("🌀 Cổng Boss Krampus đang mở! Đang bay vào chiến đấu...")
                toTarget(CFrame.new(xmas.krampusPortalPart.Position + Vector3.new(0, 3, 0)))
                triggerPromptOrTouch(xmas.krampusPortalObj, true)
                return true
            end

            if _G.ChristmasAutoKrampus ~= true then return false end
            if xmas.stockings < 10 or xmas.ornaments < 30 then return false end
            if (os.clock() - xmas.lastTreeElfAt) < 10.0 then return false end

            local elfNpc, elfPos = findLiveNpcByKeywords({ "tree elf", "christmas tree" }, npPos)
            if not elfNpc then return false end

            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - elfPos).Magnitude > 16 then
                setXmasStatus(string.format("🎄 Đủ %d/10 Stockings & %d/30 Ornaments — đang tới Tree Elf mở cổng Krampus!", xmas.stockings, xmas.ornaments))
                toTarget(CFrame.new(elfPos + Vector3.new(0, 2.5, 4)))
                return true
            end
            xmas.lastTreeElfAt = os.clock()
            stopFarmMovement()
            triggerPromptOrTouch(elfNpc, false)
            task.wait(0.3)
            clickDialogueConfirmOnce(elfNpc)
            task.wait(0.45)
            readChristmasInventory(true)
            return true
        end

        local function isGiftOrPresentWord(lowName)
            return type(lowName) == "string" and (
                lowName:find("gift", 1, true) ~= nil
                or lowName:find("present", 1, true) ~= nil
                or lowName:find("christmasbox", 1, true) ~= nil
                or lowName:find("christmasgift", 1, true) ~= nil
                or lowName:find("holidaybox", 1, true) ~= nil
                or lowName:find("holidaygift", 1, true) ~= nil
                or lowName:find("winterbox", 1, true) ~= nil
                or lowName:find("wintergift", 1, true) ~= nil
                or lowName:find("xmasbox", 1, true) ~= nil
                or lowName:find("xmasgift", 1, true) ~= nil
                or lowName:find("noelbox", 1, true) ~= nil
                or lowName:find("surprise", 1, true) ~= nil
                or lowName:find("mysterybox", 1, true) ~= nil
                or lowName:find("mysterygift", 1, true) ~= nil
                or lowName:find("parcel", 1, true) ~= nil
                or lowName:find("bloxmas", 1, true) ~= nil
                or lowName:find("candybox", 1, true) ~= nil
                or lowName:find("candygift", 1, true) ~= nil
                or lowName:find("eventbox", 1, true) ~= nil
                or lowName:find("eventgift", 1, true) ~= nil
                or lowName:find("rewardbox", 1, true) ~= nil
                or lowName:find("lootbox", 1, true) ~= nil
                or lowName:find("breakablebox", 1, true) ~= nil
                or lowName:find("wrappedgift", 1, true) ~= nil
            )
        end

        local function isChestNameOrContainer(lowName)
            if type(lowName) ~= "string" or lowName == "" then return false end
            if isGiftOrPresentWord(lowName) then return false end
            return lowName:find("chest", 1, true) ~= nil
                or lowName:find("goldchest", 1, true) ~= nil
                or lowName:find("silverchest", 1, true) ~= nil
                or lowName:find("diamondchest", 1, true) ~= nil
                or lowName:find("treasure", 1, true) ~= nil
                or lowName:find("beli", 1, true) ~= nil
                or lowName:find("coin", 1, true) ~= nil
                or lowName:find("fragmentchest", 1, true) ~= nil
        end

        local function isExcludedPropName(lowName)
            if type(lowName) ~= "string" or lowName == "" then return false end
            if isChestNameOrContainer(lowName) then return true end
            if isGiftOrPresentWord(lowName) then
                return lowName:find("npc", 1, true) ~= nil
                    or lowName:find("gacha", 1, true) ~= nil
                    or lowName:find("shop", 1, true) ~= nil
                    or lowName:find("gui", 1, true) ~= nil
                    or lowName:find("fruit", 1, true) ~= nil
            end
            return lowName:find("fruit", 1, true) ~= nil
                or lowName:find("npc", 1, true) ~= nil
                or lowName:find("santa", 1, true) ~= nil
                or lowName:find("dealer", 1, true) ~= nil
                or lowName:find("gacha", 1, true) ~= nil
                or lowName:find("shop", 1, true) ~= nil
                or lowName == "ui"
                or lowName:find("gui", 1, true) ~= nil
                or lowName:find("tree", 1, true) ~= nil
                or lowName:find("house", 1, true) ~= nil
                or lowName:find("roof", 1, true) ~= nil
                or lowName:find("wall", 1, true) ~= nil
                or lowName:find("door", 1, true) ~= nil
                or lowName:find("chimney", 1, true) ~= nil
                or lowName:find("sleigh", 1, true) ~= nil
                or lowName:find("sign", 1, true) ~= nil
                or lowName:find("lamp", 1, true) ~= nil
                or lowName:find("lantern", 1, true) ~= nil
                or lowName:find("torch", 1, true) ~= nil
                or lowName:find("candle", 1, true) ~= nil
                or lowName:find("fire", 1, true) ~= nil
                or lowName:find("portal", 1, true) ~= nil
                or lowName:find("boat", 1, true) ~= nil
                or lowName:find("ship", 1, true) ~= nil
                or lowName:find("snowman", 1, true) ~= nil
                or lowName:find("snowfall", 1, true) ~= nil
                or lowName:find("snowflake", 1, true) ~= nil
                or lowName:find("weather", 1, true) ~= nil
                or lowName:find("fog", 1, true) ~= nil
                or lowName:find("cloud", 1, true) ~= nil
                or lowName:find("rain", 1, true) ~= nil
                or lowName:find("wind", 1, true) ~= nil
                or lowName:find("vfx", 1, true) ~= nil
                or lowName:find("fountain", 1, true) ~= nil
                or lowName:find("circle", 1, true) ~= nil
                or lowName == "ring"
                or lowName == "pad"
                or lowName:find("zone", 1, true) ~= nil
                or lowName:find("delivery", 1, true) ~= nil
                or lowName:find("indicator", 1, true) ~= nil
                or lowName:find("berry", 1, true) ~= nil
                or lowName:find("bush", 1, true) ~= nil
                or lowName:find("crystal", 1, true) ~= nil
                or lowName:find("gemstone", 1, true) ~= nil
                or lowName:find("barrel", 1, true) ~= nil
                or lowName:find("flower", 1, true) ~= nil
                or lowName:find("stone", 1, true) ~= nil
                or lowName:find("pillar", 1, true) ~= nil
                or lowName:find("brazier", 1, true) ~= nil
                or lowName:find("statue", 1, true) ~= nil
                or lowName:find("fence", 1, true) ~= nil
                or lowName:find("bench", 1, true) ~= nil
                or lowName:find("table", 1, true) ~= nil
                or lowName:find("chair", 1, true) ~= nil
                or lowName:find("bridge", 1, true) ~= nil
        end

        local function isBoxNameMatch(lowName, parentLowName)
            if lowName == "" or isExcludedPropName(lowName) then return false end
            if isGiftOrPresentWord(lowName) then
                return true
            end
            if (lowName:find("festive", 1, true) or lowName:find("xmas", 1, true)
                or lowName:find("christmas", 1, true) or lowName:find("holiday", 1, true)
                or lowName:find("winter", 1, true) or lowName:find("noel", 1, true))
                and (lowName:find("box", 1, true) or lowName:find("crate", 1, true)
                or lowName:find("reward", 1, true) or lowName:find("drop", 1, true)) then
                return true
            end
            if type(parentLowName) == "string" and not isChestNameOrContainer(parentLowName) and (
                parentLowName:find("gifts", 1, true) or parentLowName:find("presents", 1, true)
                or parentLowName:find("giftbox", 1, true) or parentLowName:find("giftspawn", 1, true)
                or parentLowName:find("presentspawn", 1, true) or parentLowName:find("christmas", 1, true)
                or parentLowName:find("holiday", 1, true) or parentLowName:find("bloxmas", 1, true)
                or parentLowName == "drops"
            ) then
                return lowName:find("box", 1, true) ~= nil
                    or lowName:find("crate", 1, true) ~= nil
                    or lowName:find("small", 1, true) ~= nil
                    or lowName:find("large", 1, true) ~= nil
                    or lowName:find("model", 1, true) ~= nil
                    or lowName:match("^%d+$") ~= nil
            end
            return false
        end

        local function pickBestVisibleBoxPart(targetObj)
            if not targetObj then return nil end
            if targetObj:IsA("BasePart") then
                local m = targetObj.Size.Magnitude
                if targetObj.Transparency < 0.95 and m >= 0.12 and m <= 18 then
                    return targetObj
                end
                return nil
            end
            if not targetObj:IsA("Model") then return nil end
            local pp = targetObj.PrimaryPart
            if pp and pp:IsA("BasePart") and pp.Transparency < 0.95 then
                local m = pp.Size.Magnitude
                if m >= 0.12 and m <= 18 then
                    return pp
                end
            end
            local bestP, bestVol = nil, -1
            for _, d in ipairs(targetObj:GetDescendants()) do
                if d:IsA("BasePart") and d.Transparency < 0.95 then
                    local m = d.Size.Magnitude
                    if m >= 0.12 and m <= 18 then
                        local vol = d.Size.X * d.Size.Y * d.Size.Z
                        if vol > bestVol then
                            bestVol = vol
                            bestP = d
                        end
                    end
                end
            end
            return bestP
        end

        -- Bắt mọi ParticleEmitter (kể cả loại Enabled=false kích :Emit() từng nhịp), Sparkles, Beam, Trail
        local function hasRealSparkle(obj)
            if not obj then return false end
            for _, d in ipairs(obj:GetDescendants()) do
                if d:IsA("ParticleEmitter") or d:IsA("Sparkles") then
                    return true
                elseif (d:IsA("Beam") or d:IsA("Trail")) and d.Enabled ~= false then
                    return true
                end
            end
            return false
        end

        local function readGiftBoxHealthMetric(boxObj, boxPart)
            if not boxObj or not boxObj.Parent then return 0, 0, 1, "" end
            local colorSig = ""
            if boxPart and boxPart.Parent and boxPart.Color then
                colorSig = string.format("%.2f,%.2f,%.2f,%s",
                    boxPart.Color.R, boxPart.Color.G, boxPart.Color.B,
                    tostring(boxObj:FindFirstChildOfClass("Highlight") ~= nil))
            end
            local hum = boxObj:FindFirstChildOfClass("Humanoid")
            if hum then
                return tonumber(hum.Health) or 0, #boxObj:GetDescendants(), (boxPart and boxPart.Transparency or 0), colorSig
            end
            local valObj = boxObj:FindFirstChild("Health", true) or boxObj:FindFirstChild("HP", true)
            if valObj and (valObj:IsA("IntValue") or valObj:IsA("NumberValue")) then
                return tonumber(valObj.Value) or 0, #boxObj:GetDescendants(), (boxPart and boxPart.Transparency or 0), colorSig
            end
            if boxObj.GetAttribute then
                local attrHp = tonumber(boxObj:GetAttribute("Health") or boxObj:GetAttribute("HP") or boxObj:GetAttribute("Hits") or boxObj:GetAttribute("Durability"))
                if attrHp then
                    return attrHp, #boxObj:GetDescendants(), (boxPart and boxPart.Transparency or 0), colorSig
                end
            end
            return 1, #boxObj:GetDescendants(), (boxPart and boxPart.Transparency or 0), colorSig
        end

        local function snapshotEnemiesBeforeBoxBreak(enemies)
            table.clear(xmas.preBreakEnemies)
            if not enemies then return end
            for _, mob in ipairs(enemies:GetChildren()) do
                xmas.preBreakEnemies[mob] = true
            end
        end

        isGhostOrCorpseMob = function(mob)
            if not isAliveMob(mob) then return true end
            local root = mob:FindFirstChild("HumanoidRootPart")
            if not root then return true end
            local head = mob:FindFirstChild("Head")
            if head and head:IsA("BasePart") then
                if head.Transparency >= 0.95 then return true end
                if (head.Position - root.Position).Magnitude >= 16 then return true end
            end
            local torso = mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Torso")
            if torso and torso:IsA("BasePart") and torso.Transparency >= 0.95 then return true end
            return false
        end

        local function hasExplicitGiftMobKeyword(mob)
            if not mob then return false end
            local rawName = tostring(mob.Name or "")
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local dispName = hum and tostring(hum.DisplayName or "") or ""
            local ln = string.lower(rawName)
            local ld = string.lower(dispName)
            for _, kw in ipairs({ "kẻ trộm quà", "ke trom qua", "trộm quà", "trom qua", "yêu tinh độc ác", "yeu tinh doc ac", "người tuyết hộp quà", "nguoi tuyet hop qua", "elf thief", "gift thief", "present thief", "christmas thief", "holiday thief", "evil elf", "wicked elf", "boxed snowman", "evil snowman", "frosty snowman" }) do
                if ln:find(kw, 1, true) or (ld ~= "" and ld:find(kw, 1, true)) then
                    return true
                end
            end
            return false
        end

        local function isKnownRegularQuestMob(mob)
            if not mob then return false end
            if hasExplicitGiftMobKeyword(mob) then return false end
            local rawName = tostring(mob.Name or "")
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local dispName = hum and tostring(hum.DisplayName or "") or ""
            return isRegularQuestMobName(rawName) or (dispName ~= "" and isRegularQuestMobName(dispName))
        end

        local function isHolidayMobNameOrDisplay(mob)
            if not mob or isKnownRegularQuestMob(mob) then return false end
            local rawName = tostring(mob.Name or "")
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local dispName = hum and tostring(hum.DisplayName or "") or ""
            local ln = string.lower(rawName)
            local ld = string.lower(dispName)
            for _, kw in ipairs(HOLIDAY_MOB_KEYWORDS) do
                if ln:find(kw, 1, true) or (ld ~= "" and ld:find(kw, 1, true)) then
                    return true
                end
            end
            return false
        end

        local function registerNewlySpawnedBoxMobs(enemies, boxPos)
            if not enemies or not boxPos then return 0 end
            local added = 0
            local nowR = os.clock()
            for _, mob in ipairs(enemies:GetChildren()) do
                if (not isGhostOrCorpseMob(mob)) and Players:GetPlayerFromCharacter(mob) == nil
                    and (not isKnownRegularQuestMob(mob)) and not xmas.activeBoxMobs[mob] then
                    if (not xmas.preBreakEnemies[mob]) or isHolidayMobNameOrDisplay(mob) then
                        local root = mob:FindFirstChild("HumanoidRootPart")
                        if root and (root.Position - boxPos).Magnitude <= 145 then
                            xmas.activeBoxMobs[mob] = nowR
                            added = added + 1
                        end
                    end
                end
            end
            return added
        end

        local function findGiftOrHolidayMob(enemies, hrp)
            if not enemies or not hrp then return nil, false end
            local now = os.clock()
            -- Dọn sạch quái đã chết, quái ảo (ghost/corpse), quái thường bị lọt vào cache, hoặc quá hạn 35s
            for tracked, seenAt in pairs(xmas.activeBoxMobs) do
                local age = (type(seenAt) == "number") and (now - seenAt) or 999
                if (not tracked) or (not tracked.Parent) or age > 35.0
                    or isGhostOrCorpseMob(tracked) or isKnownRegularQuestMob(tracked) then
                    xmas.activeBoxMobs[tracked] = nil
                end
            end

            local recentBoxPos = (xmas.lastBoxAttackPos and (now - xmas.lastBoxAttackAt) <= 18.0) and xmas.lastBoxAttackPos or nil
            -- Trong cửa sổ ngay sau khi vỡ hộp quà -> chỉ ghi nhận quái MỚI không phải quái thường hoặc quái Noel rõ ràng!
            if recentBoxPos and now <= (xmas.activeBoxMobWindowUntil or 0) then
                registerNewlySpawnedBoxMobs(enemies, recentBoxPos)
            end

            local alivePackCount = 0
            local bestMob, bestDist, bestTier = nil, math.huge, 0
            for _, mob in ipairs(enemies:GetChildren()) do
                if (not isGhostOrCorpseMob(mob)) and Players:GetPlayerFromCharacter(mob) == nil and (not isKnownRegularQuestMob(mob)) then
                    local root = mob:FindFirstChild("HumanoidRootPart")
                    local d = root and (root.Position - hrp.Position).Magnitude or math.huge
                    local isTracked = (xmas.activeBoxMobs[mob] ~= nil)
                    local isHoliday = isHolidayMobNameOrDisplay(mob)
                    local spawnedNear = false
                    if (not isTracked) and recentBoxPos and (now <= (xmas.activeBoxMobWindowUntil or 0) + 12.0)
                        and root and (root.Position - recentBoxPos).Magnitude <= 145
                        and (isHoliday or not xmas.preBreakEnemies[mob]) then
                        local hum = mob:FindFirstChildOfClass("Humanoid")
                        if not hum or hum.MaxHealth < 600000 or isHoliday then
                            spawnedNear = true
                        end
                    end
                    if isTracked or spawnedNear or (isHoliday and d <= 220) then
                        alivePackCount = alivePackCount + 1
                    end
                    -- Tầng 3: quái thực sự vừa nhảy ra từ hộp (activeBoxMobs, đã lọc sạch quái thường & quái ảo)
                    -- Tầng 2: quái Noel Việt/Anh hoặc quái mới ngay quanh hộp vừa vỡ
                    -- Tầng 1: quái Holiday chung trong tầm 1500m
                    local tier = isTracked and 3 or ((spawnedNear or (isHoliday and d <= 220)) and 2 or ((isHoliday and d <= 1500) and 1 or 0))
                    if tier > 0 and (tier > bestTier or (tier == bestTier and d < bestDist)) then
                        bestTier = tier
                        bestDist = d
                        bestMob = mob
                    end
                else
                    xmas.activeBoxMobs[mob] = nil
                end
            end
            xmas.lastAliveBoxMobCount = alivePackCount
            return bestMob, (bestTier >= 2)
        end

        local function pullGiftPackTogether(enemies, anchorMob)
            if not enemies or not anchorMob or isGhostOrCorpseMob(anchorMob) or isKnownRegularQuestMob(anchorMob) then return end
            local aRoot = anchorMob:FindFirstChild("HumanoidRootPart")
            if not aRoot then return end
            local anchorCF = aRoot.CFrame
            for _, mob in ipairs(enemies:GetChildren()) do
                if mob ~= anchorMob and (not isGhostOrCorpseMob(mob)) and Players:GetPlayerFromCharacter(mob) == nil
                    and (not isKnownRegularQuestMob(mob)) then
                    if xmas.activeBoxMobs[mob] ~= nil or isHolidayMobNameOrDisplay(mob) then
                        local r = mob:FindFirstChild("HumanoidRootPart")
                        if r and (r.Position - anchorCF.Position).Magnitude <= 145 and (r.Position - anchorCF.Position).Magnitude > 4 then
                            pcall(function()
                                r.CanCollide = false
                                r.CFrame = anchorCF
                                r.AssemblyLinearVelocity = Vector3.zero
                                r.AssemblyAngularVelocity = Vector3.zero
                            end)
                        end
                    end
                end
            end
        end

        local function classifyGiftBoxCandidate(targetObj, bp, enemiesFolder, mapFolder, npcsFolder, externalSparkle)
            if not targetObj or not targetObj.Parent or not bp then return 0 end
            if bp.Size.Magnitude > 18 or math.max(bp.Size.X, bp.Size.Y, bp.Size.Z) > 12.5 then
                return 0
            end
            if targetObj:IsA("Model") then
                local minX, minY, minZ = math.huge, math.huge, math.huge
                local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
                local visCnt = 0
                for _, d in ipairs(targetObj:GetDescendants()) do
                    if d:IsA("BasePart") and d.Transparency < 0.92 then
                        visCnt = visCnt + 1
                        local p, h = d.Position, d.Size * 0.5
                        minX, maxX = math.min(minX, p.X - h.X), math.max(maxX, p.X + h.X)
                        minY, maxY = math.min(minY, p.Y - h.Y), math.max(maxY, p.Y + h.Y)
                        minZ, maxZ = math.min(minZ, p.Z - h.Z), math.max(maxZ, p.Z + h.Z)
                    end
                end
                if visCnt > 0 then
                    local span = Vector3.new(maxX - minX, maxY - minY, maxZ - minZ)
                    if math.max(span.X, span.Y, span.Z) > 14 or span.Magnitude > 22 then
                        return 0
                    end
                end
            end

            local hasDamageable = false
            local hum = targetObj:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                hasDamageable = true
            else
                local hpChild = targetObj:FindFirstChild("Health", true) or targetObj:FindFirstChild("HP", true)
                if hpChild and (hpChild:IsA("IntValue") or hpChild:IsA("NumberValue")) and (tonumber(hpChild.Value) or 0) > 0 then
                    hasDamageable = true
                elseif targetObj.GetAttribute then
                    local attrHp = tonumber(targetObj:GetAttribute("Health") or targetObj:GetAttribute("HP") or targetObj:GetAttribute("MaxHealth"))
                    if attrHp and attrHp > 0 then hasDamageable = true end
                end
            end

            -- Bắt hạt lấp lánh thật (kể cả hạt VFX nằm rời gần hộp trong _WorldOrigin/Effects) và nút tương tác/chạm hộp quà
            local hasSparkle = (externalSparkle == true)
            local hasInteractive = false
            local hasTouch = false
            for _, d in ipairs(targetObj:GetDescendants()) do
                if d:IsA("ParticleEmitter") or d:IsA("Sparkles") then
                    hasSparkle = true
                elseif (d:IsA("Beam") or d:IsA("Trail")) and d.Enabled ~= false then
                    hasSparkle = true
                elseif d:IsA("ProximityPrompt") and d.Enabled ~= false then
                    local pTxt = string.lower(tostring(d.ActionText or "") .. " " .. tostring(d.ObjectText or ""))
                    if not pTxt:find("shop", 1, true) and not pTxt:find("cửa hàng", 1, true) and not pTxt:find("chest", 1, true) then
                        hasInteractive = true
                    end
                elseif d:IsA("ClickDetector") then
                    hasInteractive = true
                elseif d:IsA("TouchTransmitter") then
                    hasTouch = true
                end
            end
            if not hasSparkle and bp:IsA("BasePart") then
                if bp:FindFirstChildOfClass("ParticleEmitter") or bp:FindFirstChildOfClass("Sparkles") then
                    hasSparkle = true
                end
            end

            local inMap = mapFolder ~= nil and targetObj:IsDescendantOf(mapFolder)
            local inDynamic = (enemiesFolder ~= nil and targetObj:IsDescendantOf(enemiesFolder))
            if (hasTouch or (bp:IsA("BasePart") and bp:FindFirstChildOfClass("TouchTransmitter") ~= nil))
                and (not inMap or isGiftOrPresentWord(string.lower(targetObj.Name)) or hasSparkle) then
                hasInteractive = true
            end

            local inDecor = false
            local cur = targetObj.Parent
            for _ = 1, 4 do
                if not cur or cur == workspace or cur == mapFolder then break end
                local cl = string.lower(cur.Name)
                if (not inMap) and (cl == "gifts" or cl == "presents" or cl == "giftboxes"
                    or cl == "giftspawns" or cl == "presentspawns" or cl == "drops") then
                    inDynamic = true
                elseif cl:find("decor", 1, true) or cl:find("scenery", 1, true)
                    or cl:find("furniture", 1, true) then
                    inDecor = true
                end
                cur = cur.Parent
            end

            -- Highlight trên hộp nhỏ (không phải NPC/rương) là tín hiệu mạnh (hộp quà lóe sáng / đánh trúng chớp đỏ).
            if not hasSparkle and targetObj:FindFirstChildWhichIsA("Highlight", true) ~= nil then
                hasSparkle = true
            end
            if not hasDamageable and targetObj.GetAttributes then
                for ak, av in pairs(targetObj:GetAttributes()) do
                    local akl = string.lower(tostring(ak))
                    if (akl:find("health", 1, true) or akl == "hp" or akl:find("hit", 1, true)
                        or akl:find("durab", 1, true) or akl:find("break", 1, true)
                        or akl:find("gift", 1, true) or akl:find("present", 1, true)
                        or akl:find("candy", 1, true)) and av ~= false and av ~= 0 then
                        hasDamageable = true
                        break
                    end
                end
            end

            -- Loại bỏ hộp quà xếp cạnh gian hàng NPC (Yêu tinh tham lam / Santa / Tree Elf) trừ khi có máu/hạt lấp lánh thật!
            if npcsFolder and not (hasDamageable or hasSparkle) then
                for _, npc in ipairs(npcsFolder:GetChildren()) do
                    local nPart = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart", true)
                    if nPart and (nPart.Position - bp.Position).Magnitude <= 18 then
                        return 0
                    end
                end
            end

            -- Hộp quà trang trí không có hạt lấp lánh thật, không có máu và không có Prompt tương tác -> chấm 0 điểm!
            if inDecor and not (hasDamageable or hasSparkle or hasInteractive) then
                return 0
            end
            if not (hasDamageable or hasSparkle or hasInteractive) then
                return 0
            end

            local score = 0
            if hasDamageable then score = score + 120 end
            if hasSparkle then score = score + 120 end
            if hasInteractive then score = score + 40 end
            if inDynamic then score = score + 10 end
            return score
        end

        local GIFT_MESH_ID = "11916960988"
        local GIFT_PE_TEX_IDS = { "6771603211", "4510290214", "1075864321" }

        local function hasVerifiedGiftTexture(inst)
            if not inst then return false end
            for _, d in ipairs(inst:GetDescendants()) do
                if d:IsA("ParticleEmitter") then
                    local tx = tostring(d.Texture or "")
                    for _, id in ipairs(GIFT_PE_TEX_IDS) do
                        if tx:find(id, 1, true) then return true end
                    end
                end
            end
            return false
        end

        local function findBestBreakableGiftBox(npModel, npPos, hrp)
            if not hrp then return nil, nil, math.huge end
            local now = os.clock()
            local myChar = Player.Character
            local enemiesFolder = workspace:FindFirstChild("Enemies")
            local mapFolder = workspace:FindFirstChild("Map")
            local npcsFolder = workspace:FindFirstChild("NPCs")
            -- Quét nhanh trực tiếp workspace.ChristmasGiftBoxes & tag M1HitRegistry (v31.0.1 ground truth), fallback quét rộng chỉ khi trống (cache 0.55s)
            if (now - xmas.boxScanAt) >= 0.55 then
                xmas.boxScanAt = now
                local rebuilt = {}
                local seen = {}

                local function pushVerifiedGift(rawInst, giftFolder)
                    if not rawInst or not rawInst.Parent then return end
                    local body = nil
                    if rawInst:IsA("BasePart") then
                        body = rawInst
                    elseif rawInst:IsA("Model") or rawInst:IsA("Folder") then
                        local bb = rawInst:FindFirstChild("BoxBody", true)
                        if bb and bb:IsA("BasePart") then
                            body = bb
                        else
                            body = pickBestVisibleBoxPart(rawInst)
                        end
                    end
                    if not body or not body.Parent or body.Transparency >= 0.92 then return end
                    local owner = (body.Parent and body.Parent:IsA("Model") and body.Parent ~= workspace and body.Parent ~= giftFolder)
                        and body.Parent or rawInst
                    if not owner or not owner.Parent or seen[owner] then return end
                    if owner:IsA("Folder") then owner = body end
                    seen[owner] = true
                    seen[rawInst] = true
                    seen[body] = true
                    table.insert(rebuilt, { obj = owner, part = body, score = 300 })
                end

                -- 1) Đường dẫn chính thức: workspace.ChristmasGiftBoxes -> ChristmasGiftBox -> GiftBox -> BoxBody
                local giftFolder = workspace:FindFirstChild("ChristmasGiftBoxes")
                if giftFolder then
                    local matchedInFolder = 0
                    for _, d in ipairs(giftFolder:GetDescendants()) do
                        if d:IsA("BasePart") and (string.lower(d.Name) == "boxbody"
                            or (d:IsA("MeshPart") and tostring(d.MeshId or ""):find(GIFT_MESH_ID, 1, true) ~= nil)) then
                            pushVerifiedGift(d, giftFolder)
                            matchedInFolder = matchedInFolder + 1
                        end
                    end
                    if matchedInFolder == 0 then
                        for _, ch in ipairs(giftFolder:GetChildren()) do
                            pushVerifiedGift(ch, giftFolder)
                        end
                    end
                end

                -- 2) Tag chính thức: CollectionService:GetTagged("M1HitRegistry") khớp MeshId 11916960988 / BoxBody / PE texture hộp quà
                pcall(function()
                    local cs = game:GetService("CollectionService")
                    if cs and cs.GetTagged then
                        for _, inst in ipairs(cs:GetTagged("M1HitRegistry")) do
                            if inst and inst.Parent then
                                local inGiftRoot = (giftFolder ~= nil and inst:IsDescendantOf(giftFolder))
                                local isMeshMatch = inst:IsA("MeshPart") and tostring(inst.MeshId or ""):find(GIFT_MESH_ID, 1, true) ~= nil
                                local isBoxBodyNamed = string.lower(inst.Name) == "boxbody"
                                    and inst.Parent ~= nil
                                    and (string.lower(inst.Parent.Name):find("gift", 1, true) ~= nil
                                        or string.lower(inst.Parent.Name):find("present", 1, true) ~= nil)
                                local isPeMatch = false
                                if not (inGiftRoot or isMeshMatch or isBoxBodyNamed) then
                                    local hostM = (inst.Parent and inst.Parent:IsA("Model") and inst.Parent ~= workspace) and inst.Parent or inst
                                    isPeMatch = hasVerifiedGiftTexture(hostM)
                                end
                                if inGiftRoot or isMeshMatch or isBoxBodyNamed or isPeMatch then
                                    pushVerifiedGift(inst, giftFolder)
                                end
                            end
                        end
                    end
                end)

                if #rebuilt > 0 then
                    xmas.boxScanCache = rebuilt
                    xmas.lastScanCount = #rebuilt
                    xmas.lastProbeNote = string.format("ChristmasGiftBoxes: %d hộp thật (M1HitRegistry)", #rebuilt)
                    xmas.exactGiftMode = true
                else
                    xmas.exactGiftMode = false
                    local chestFolder = workspace:FindFirstChild("ChestModels")
                local chestPositions = {}
                if chestFolder then
                    for _, ch in ipairs(chestFolder:GetChildren()) do
                        local cp = ch:IsA("BasePart") and ch or ch.PrimaryPart or ch:FindFirstChildWhichIsA("BasePart", true)
                        if cp then table.insert(chestPositions, cp.Position) end
                    end
                end
                for _, ch in ipairs(workspace:GetChildren()) do
                    if string.lower(ch.Name):find("chest", 1, true) and not isGiftOrPresentWord(string.lower(ch.Name)) then
                        local cp = ch:IsA("BasePart") and ch or ch.PrimaryPart or ch:FindFirstChildWhichIsA("BasePart", true)
                        if cp then table.insert(chestPositions, cp.Position) end
                    end
                end

                local extSparklePts = {}
                local function pushSparkPos(pos)
                    if pos and (pos - hrp.Position).Magnitude <= 3200 then
                        table.insert(extSparklePts, pos)
                    end
                end
                local function recordExternalSparkle(container)
                    if not container then return end
                    for _, d in ipairs(container:GetDescendants()) do
                        if d:IsA("ParticleEmitter") or d:IsA("Sparkles") then
                            -- Không lọc host theo tên "vfx"/"indicator"/"effect" vì Blox Fruits gắn hạt rời đúng vào part VFX!
                            local p = d.Parent
                            if p and p:IsA("Attachment") then
                                local okW, wp = pcall(function() return p.WorldPosition end)
                                if okW and wp then pushSparkPos(wp) end
                            else
                                while p and p:IsA("Attachment") do p = p.Parent end
                                if p and p:IsA("BasePart") then
                                    pushSparkPos(p.Position)
                                end
                            end
                        end
                    end
                end
                recordExternalSparkle(workspace:FindFirstChild("Effects"))
                recordExternalSparkle(workspace:FindFirstChild("_WorldOrigin"))
                recordExternalSparkle(workspace.Terrain)
                recordExternalSparkle(workspace.CurrentCamera)
                for _, wCh in ipairs(workspace:GetChildren()) do
                    if wCh:IsA("BasePart") and (wCh.Position - hrp.Position).Magnitude <= 3200 then
                        if wCh:FindFirstChildWhichIsA("ParticleEmitter", true) or wCh:FindFirstChildWhichIsA("Sparkles", true) then
                            pushSparkPos(wCh.Position)
                        end
                    elseif wCh:IsA("Attachment") then
                        if wCh:FindFirstChildWhichIsA("ParticleEmitter", true) or wCh:FindFirstChildWhichIsA("Sparkles", true) then
                            local okW, wp = pcall(function() return wCh.WorldPosition end)
                            if okW and wp then pushSparkPos(wp) end
                        end
                    end
                end

                local probeNearestDist, probeNote = 260, ""
                local function noteRejected(obj, bpPart, reason)
                    if not obj or not bpPart then return end
                    local d = (bpPart.Position - hrp.Position).Magnitude
                    if d < probeNearestDist then
                        probeNearestDist = d
                        local pn = obj.Parent and obj.Parent.Name or "?"
                        probeNote = string.format("%s/%s:%s(%dm)", pn, obj.Name, reason, math.floor(d))
                    end
                end

                local function resolveCandidateOwner(desc)
                    if desc:IsA("ParticleEmitter") or desc:IsA("Sparkles") or desc:IsA("Beam") or desc:IsA("Trail") then
                        if (desc:IsA("Beam") or desc:IsA("Trail")) and desc.Enabled == false then return nil end
                        local p = desc.Parent
                        while p and p:IsA("Attachment") do p = p.Parent end
                        if not p then return nil end
                        if p:IsA("BasePart") then
                            local curM = p.Parent
                            local bestM = nil
                            for _ = 1, 3 do
                                if not curM or not curM:IsA("Model") or curM == workspace or curM == mapFolder or curM == npModel then break end
                                local mLow = string.lower(curM.Name)
                                if isExcludedPropName(mLow) then break end
                                local okE, ext = pcall(function() return curM:GetExtentsSize() end)
                                if okE and ext and math.max(ext.X, ext.Y, ext.Z) > 20 then break end
                                if #curM:GetChildren() > 16 then break end
                                bestM = curM
                                curM = curM.Parent
                            end
                            if bestM then return bestM end
                            return p
                        end
                        if p:IsA("Model") or p:IsA("BasePart") then return p end
                        return nil
                    end
                    if desc:IsA("BasePart") and desc.Parent and desc.Parent:IsA("Model")
                        and desc.Parent ~= workspace and desc.Parent ~= mapFolder then
                        local pLow = string.lower(desc.Parent.Name)
                        local gpLow = desc.Parent.Parent and string.lower(desc.Parent.Parent.Name) or ""
                        if isBoxNameMatch(pLow, gpLow) then
                            return desc.Parent
                        end
                    end
                    if desc:IsA("Model") or desc:IsA("BasePart") then
                        return desc
                    end
                    return nil
                end

                local function hasExternalSparkleNear(pos)
                    for i = 1, #extSparklePts do
                        if (extSparklePts[i] - pos).Magnitude <= 10.0 then
                            return true
                        end
                    end
                    return false
                end

                local function inspectCandidate(desc)
                    local targetObj = resolveCandidateOwner(desc)
                    if not targetObj then return end
                    if chestFolder and targetObj:IsDescendantOf(chestFolder) then return end
                    if npcsFolder and targetObj:IsDescendantOf(npcsFolder) then return end
                    local charsFolder = workspace:FindFirstChild("Characters")
                    if myChar and (targetObj == myChar or targetObj:IsDescendantOf(myChar)) then return end
                    if charsFolder and (targetObj == charsFolder or targetObj:IsDescendantOf(charsFolder)) then return end
                    if targetObj:FindFirstAncestorOfClass("Tool") then return end
                    if seen[targetObj] or Players:GetPlayerFromCharacter(targetObj) ~= nil then return end
                    local curA = targetObj
                    while curA and curA ~= workspace do
                        if Players:GetPlayerFromCharacter(curA) ~= nil then return end
                        if isChestNameOrContainer(string.lower(curA.Name)) then return end
                        if curA:IsA("Model") and curA:FindFirstChildOfClass("Humanoid") ~= nil
                            and (not enemiesFolder or not curA:IsDescendantOf(enemiesFolder))
                            and not isGiftOrPresentWord(string.lower(curA.Name)) then
                            return
                        end
                        curA = curA.Parent
                    end
                    seen[targetObj] = true

                    if isRegularQuestMobName(targetObj.Name) then return end
                    local lowName = string.lower(targetObj.Name)
                    if isExcludedPropName(lowName) then return end
                    local parentLow = targetObj.Parent and string.lower(targetObj.Parent.Name) or ""

                    local bp = pickBestVisibleBoxPart(targetObj)
                    if not bp then return end
                    if isChestNameOrContainer(string.lower(bp.Name)) then return end

                    local inNorthPole = (npModel ~= nil and targetObj:IsDescendantOf(npModel))
                        or (npPos ~= nil and (bp.Position - npPos).Magnitude <= 1100)

                    local extSpark = hasExternalSparkleNear(bp.Position)
                    local hlHint = targetObj:FindFirstChildWhichIsA("Highlight", true) ~= nil
                    local sparkleHint = hasRealSparkle(targetObj) or extSpark or hlHint
                    local hasHpHint = targetObj:FindFirstChildOfClass("Humanoid") ~= nil
                        or targetObj:FindFirstChild("Health", true) ~= nil
                        or targetObj:FindFirstChild("HP", true) ~= nil
                    if not hasHpHint and targetObj.GetAttribute then
                        hasHpHint = (targetObj:GetAttribute("Health") ~= nil or targetObj:GetAttribute("HP") ~= nil
                            or targetObj:GetAttribute("Hits") ~= nil or targetObj:GetAttribute("Durability") ~= nil
                            or targetObj:GetAttribute("Gift") ~= nil or targetObj:GetAttribute("Present") ~= nil)
                    end
                    local maxDim = math.max(bp.Size.X, bp.Size.Y, bp.Size.Z)
                    local minDim = math.max(0.05, math.min(bp.Size.X, bp.Size.Y, bp.Size.Z))
                    local isCubeLike = (maxDim >= 1.2 and maxDim <= 9.5 and minDim >= 0.7 and (maxDim / minDim) <= 2.6)
                    local nameOk = isBoxNameMatch(lowName, parentLow)
                    if not nameOk then
                        if not (sparkleHint or hasHpHint) then
                            if lowName:find("box", 1, true) or lowName:find("crate", 1, true) or lowName:find("cube", 1, true) then
                                noteRejected(targetObj, bp, "no_spark")
                            end
                            return
                        end
                        local hasGiftContainer = parentLow:find("gift", 1, true) ~= nil
                            or parentLow:find("present", 1, true) ~= nil
                            or parentLow:find("christmas", 1, true) ~= nil
                            or parentLow:find("holiday", 1, true) ~= nil
                            or parentLow:find("bloxmas", 1, true) ~= nil
                            or parentLow == "_worldorigin" or parentLow == "drops"
                            or parentLow == "effects"
                        local hasBoxPart = targetObj:IsA("Model") and (
                            targetObj:FindFirstChild("Box") ~= nil
                            or targetObj:FindFirstChild("Ribbon") ~= nil
                            or targetObj:FindFirstChild("Bow") ~= nil
                            or targetObj:FindFirstChild("Lid") ~= nil
                            or targetObj:FindFirstChild("Wrap") ~= nil
                        )
                        local hasEventWord = lowName:find("box", 1, true) ~= nil
                            or lowName:find("crate", 1, true) ~= nil
                            or lowName:find("cube", 1, true) ~= nil
                            or lowName:find("pack", 1, true) ~= nil
                            or lowName:find("bundle", 1, true) ~= nil
                            or lowName:find("xmas", 1, true) ~= nil
                            or lowName:find("christmas", 1, true) ~= nil
                            or lowName:find("holiday", 1, true) ~= nil
                            or lowName:find("winter", 1, true) ~= nil
                            or lowName:find("noel", 1, true) ~= nil
                            or lowName:find("festive", 1, true) ~= nil
                            or lowName:find("reward", 1, true) ~= nil
                            or lowName:find("loot", 1, true) ~= nil
                            or lowName:find("drop", 1, true) ~= nil
                            or lowName:find("candy", 1, true) ~= nil
                            or lowName:find("small", 1, true) ~= nil
                            or lowName:find("purple", 1, true) ~= nil
                            or lowName:find("white", 1, true) ~= nil
                            or lowName:find("red", 1, true) ~= nil
                            or lowName:find("blue", 1, true) ~= nil
                            or lowName:find("green", 1, true) ~= nil
                            or lowName:find("pink", 1, true) ~= nil
                            or lowName:find("gold", 1, true) ~= nil
                            or lowName:find("yellow", 1, true) ~= nil
                            or lowName:find("orange", 1, true) ~= nil
                        -- Nhận diện hộp khối lập phương có lấp lánh thật / có máu ở MỌI đảo (kể cả tên ngẫu nhiên)!
                        if not (hasGiftContainer or hasBoxPart or hasEventWord or inNorthPole or hasHpHint or (sparkleHint and isCubeLike)) then
                            noteRejected(targetObj, bp, "spark_unmatched")
                            return
                        end
                    end
                    if not nameOk and bp.Size.Y < 0.35 and not inNorthPole and not hasHpHint then
                        noteRejected(targetObj, bp, "flat")
                        return
                    end

                    -- Chống chạm rương Beli (< 10 studs) trừ khi chắc chắn có Humanoid hoặc tên Gift/Present
                    local hasHumMob = targetObj:FindFirstChildOfClass("Humanoid") ~= nil
                    if (not hasHumMob) and (not isGiftOrPresentWord(lowName)) then
                        for _, cPos in ipairs(chestPositions) do
                            if (cPos - bp.Position).Magnitude < 10 then
                                noteRejected(targetObj, bp, "near_chest")
                                return
                            end
                        end
                    end

                    local score = classifyGiftBoxCandidate(targetObj, bp, enemiesFolder, mapFolder, npcsFolder, extSpark)
                    if score > 0 then
                        table.insert(rebuilt, { obj = targetObj, part = bp, score = score })
                    else
                        noteRejected(targetObj, bp, "score0")
                    end
                end

                local function shouldSkipContainer(nl)
                    if isChestNameOrContainer(nl) then return true end
                    -- KHÔNG chặn đảo "Great Tree" (chỉ bỏ qua folder cây cảnh "tree"/"trees"/"christmastree")
                    return nl == "tree" or nl == "trees" or nl:find("christmastree", 1, true) ~= nil
                        or nl:find("water", 1, true) ~= nil
                        or nl:find("terrain", 1, true) ~= nil or nl:find("lighting", 1, true) ~= nil
                        or nl == "npcs" or nl == "boats" or nl == "seabeasts" or nl == "camera"
                end

                local function scanDepth(root, depth)
                    if not root or depth <= 0 then return end
                    for _, ch in ipairs(root:GetChildren()) do
                        local nl = string.lower(ch.Name)
                        if not shouldSkipContainer(nl) then
                            inspectCandidate(ch)
                            if ch:IsA("Folder") or ch:IsA("Model") then
                                if nl:find("gift", 1, true) or nl:find("present", 1, true)
                                    or nl:find("christmas", 1, true) or nl:find("xmas", 1, true)
                                    or nl:find("holiday", 1, true) or nl:find("bloxmas", 1, true)
                                    or nl:find("event", 1, true) or nl:find("drop", 1, true)
                                    or ch == npModel then
                                    for _, d in ipairs(ch:GetDescendants()) do inspectCandidate(d) end
                                elseif depth > 1 then
                                    scanDepth(ch, depth - 1)
                                end
                            end
                        end
                    end
                end

                if npModel and npModel.Parent then
                    for _, d in ipairs(npModel:GetDescendants()) do inspectCandidate(d) end
                end
                for _, ch in ipairs(workspace:GetChildren()) do
                    if ch ~= mapFolder and ch ~= chestFolder and ch ~= npcsFolder
                        and ch ~= workspace.Terrain and ch ~= workspace.CurrentCamera
                        and Players:GetPlayerFromCharacter(ch) == nil then
                        local chLow = string.lower(ch.Name)
                        if not shouldSkipContainer(chLow) then
                            inspectCandidate(ch)
                            if ch:IsA("Folder") or ch:IsA("Model") then
                                for _, d in ipairs(ch:GetDescendants()) do inspectCandidate(d) end
                            end
                        end
                    end
                end
                -- Quét thêm theo CollectionService Tags (nếu Blox Fruits gắn tag thay vì đặt tên gift/present)
                pcall(function()
                    local cs = game:GetService("CollectionService")
                    if cs and cs.GetAllTags then
                        for _, tag in ipairs(cs:GetAllTags()) do
                            local tl = string.lower(tostring(tag))
                            if not tl:find("chest", 1, true) and (
                                tl:find("gift", 1, true) or tl:find("present", 1, true)
                                or tl:find("christmas", 1, true) or tl:find("xmas", 1, true)
                                or tl:find("holiday", 1, true) or tl:find("noel", 1, true)
                                or tl:find("bloxmas", 1, true) or tl:find("breakable", 1, true)
                                or tl:find("destructible", 1, true) or tl:find("candy", 1, true)
                            ) then
                                for _, inst in ipairs(cs:GetTagged(tag)) do
                                    inspectCandidate(inst)
                                end
                            end
                        end
                    end
                end)
                if mapFolder then
                    for _, isl in ipairs(mapFolder:GetChildren()) do
                        if isl ~= npModel and not shouldSkipContainer(string.lower(isl.Name)) then
                            local nearIsland = true
                            if isl:IsA("Model") or isl:IsA("BasePart") then
                                local okP, piv = pcall(function() return isl:GetPivot() end)
                                if okP and piv then
                                    nearIsland = ((piv.Position - hrp.Position).Magnitude <= 3500)
                                end
                            end
                            scanDepth(isl, nearIsland and 16 or 5)
                        end
                    end
                end
                xmas.boxScanCache = rebuilt
                xmas.lastScanCount = #rebuilt
                xmas.lastProbeNote = probeNote

                -- Nếu không thấy hộp quà nào -> tự xuất snapshot chẩn đoán (1 lần / 15s) ra HaoToolHub/gift_probe.txt để thấy chính xác cấu trúc object trong game!
                if #rebuilt == 0 and (now - (xmas.lastProbeFileAt or 0)) >= 15.0 then
                    xmas.lastProbeFileAt = now
                    pcall(function()
                        local cs = game:GetService("CollectionService")
                        local rows = {}
                        local seenP = {}
                        local function probeScan(container)
                            if not container then return end
                            for _, d in ipairs(container:GetDescendants()) do
                                if (d:IsA("Model") or d:IsA("BasePart")) and not seenP[d] then
                                    local charsF = workspace:FindFirstChild("Characters")
                                    local boatsF = workspace:FindFirstChild("Boats")
                                    local skipAutoP = (myChar and (d == myChar or d:IsDescendantOf(myChar)))
                                        or (charsF and (d == charsF or d:IsDescendantOf(charsF)))
                                        or (chestFolder and (d == chestFolder or d:IsDescendantOf(chestFolder)))
                                        or (npcsFolder and (d == npcsFolder or d:IsDescendantOf(npcsFolder)))
                                        or (enemiesFolder and (d == enemiesFolder or d:IsDescendantOf(enemiesFolder)))
                                        or (boatsF and (d == boatsF or d:IsDescendantOf(boatsF)))
                                        or (d:FindFirstAncestorOfClass("Tool") ~= nil)
                                        or (Players:GetPlayerFromCharacter(d) ~= nil)
                                        or (d:FindFirstChildOfClass("Humanoid") ~= nil and not isGiftOrPresentWord(string.lower(d.Name)))
                                    if not skipAutoP then
                                        local p = d:IsA("BasePart") and d or (d:IsA("Model") and (d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart", true)))
                                        if p and p:IsA("BasePart") and (p.Position - hrp.Position).Magnitude <= 220 then
                                            local dl = string.lower(d.Name)
                                            local interested = dl:find("gift", 1, true) or dl:find("present", 1, true)
                                                or dl:find("box", 1, true) or dl:find("xmas", 1, true) or dl:find("christmas", 1, true)
                                                or dl:find("holiday", 1, true) or dl:find("candy", 1, true) or dl:find("crate", 1, true)
                                                or dl:find("reward", 1, true) or dl:find("drop", 1, true) or dl:find("spawn", 1, true)
                                                or d:FindFirstChildWhichIsA("ParticleEmitter", true) ~= nil
                                                or d:FindFirstChildWhichIsA("Sparkles", true) ~= nil
                                                or d:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
                                                or d:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
                                                or d:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
                                            if interested and p.Size.Magnitude <= 18 then
                                                seenP[d] = true
                                                local flags = {}
                                                if d:FindFirstChildWhichIsA("ParticleEmitter", true) then table.insert(flags, "PE") end
                                                if d:FindFirstChildWhichIsA("Sparkles", true) then table.insert(flags, "SP") end
                                                if d:FindFirstChildWhichIsA("Highlight", true) then table.insert(flags, "HL") end
                                                if d:FindFirstChildWhichIsA("PointLight", true) then table.insert(flags, "PL") end
                                                if d:FindFirstChildWhichIsA("ProximityPrompt", true) then table.insert(flags, "PP") end
                                                if d:FindFirstChildWhichIsA("TouchTransmitter", true) then table.insert(flags, "TT") end
                                                if d:FindFirstChildWhichIsA("ClickDetector", true) then table.insert(flags, "CD") end
                                                if d:FindFirstChildOfClass("Humanoid") then table.insert(flags, "HUM") end
                                                if d:FindFirstChildWhichIsA("SpecialMesh", true) then table.insert(flags, "SM") end
                                                local tags = {}
                                                if cs and cs.GetTags then
                                                    local okT, tList = pcall(function() return cs:GetTags(d) end)
                                                    if okT and type(tList) == "table" then tags = tList end
                                                end
                                                local attrs = {}
                                                if d.GetAttributes then
                                                    for ak in pairs(d:GetAttributes()) do table.insert(attrs, tostring(ak)) end
                                                end
                                                table.insert(rows, {
                                                    dist = (p.Position - hrp.Position).Magnitude,
                                                    line = string.format("[%.0fm] %s (%s) sz=%.1f,%.1f,%.1f tr=%.2f flags=[%s] tags=[%s] attrs=[%s]",
                                                        (p.Position - hrp.Position).Magnitude,
                                                        d:GetFullName(), d.ClassName,
                                                        p.Size.X, p.Size.Y, p.Size.Z, p.Transparency,
                                                        table.concat(flags, ","), table.concat(tags, ","), table.concat(attrs, ",")),
                                                })
                                            end
                                        end
                                    end
                                end
                            end
                        end
                        probeScan(workspace)
                        table.sort(rows, function(a, b) return a.dist < b.dist end)
                        local out = { string.format("HAOTOOL v5.8.1 GIFT PROBE @ Sea%s | npModel=%s | pos=%.0f,%.0f,%.0f | found=0",
                            tostring(WorldSea), npModel and npModel:GetFullName() or "nil", hrp.Position.X, hrp.Position.Y, hrp.Position.Z) }
                        for i = 1, math.min(30, #rows) do
                            table.insert(out, rows[i].line)
                        end
                        local payload = table.concat(out, "\n")
                        if type(writefile) == "function" then
                            if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("HaoToolHub") then
                                pcall(makefolder, "HaoToolHub")
                            end
                            writefile("HaoToolHub/gift_probe.txt", payload)
                        end
                        if #rows > 0 then
                            xmas.lastProbeNote = rows[1].line:sub(1, 78)
                            warn("[HAOTOOL GIFT PROBE] " .. rows[1].line)
                        end
                    end)
                end
                end
            end

            local bestBox, bestPart, bestDist, bestScore = nil, nil, math.huge, -1
            for _, item in ipairs(xmas.boxScanCache) do
                local targetObj, bp = item.obj, item.part
                local sc = item.score or 0
                local exp = xmas.ignoredBoxes[targetObj]
                if targetObj and targetObj.Parent and bp and bp.Parent and bp.Transparency < 0.92
                    and (not exp or now >= exp) then
                    local d = (bp.Position - hrp.Position).Magnitude
                    -- Hộp thật từ ChristmasGiftBoxes / M1HitRegistry (score >= 300): KHÔNG giới hạn 3200m, luôn lao tới hộp gần nhất toàn map!
                    if sc >= 300 or d <= 3200 then
                        local tierNew = (sc >= 300) and 3 or ((sc >= 120) and 2 or 1)
                        local tierBest = (bestScore >= 300) and 3 or ((bestScore >= 120) and 2 or (bestScore > 0 and 1 or -1))
                        if tierNew > tierBest or (tierNew == tierBest and d < bestDist) then
                            bestScore = sc
                            bestDist = d
                            bestBox = targetObj
                            bestPart = bp
                        end
                    end
                end
            end
            return bestBox, bestPart, bestDist
        end

        function EventModule.GetGiftBoxESPTargets(maxDistance)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then return {} end
            local limit = math.max(100, tonumber(maxDistance) or 2000)
            local npModel, npPos = findNorthPoleIsland()
            -- Tái dùng đúng bộ quét Hộp Quà (cache 0.9s, tự loại rương & hộp trang trí, tự ghi probe nếu 0 hộp).
            findBestBreakableGiftBox(npModel, npPos, hrp)
            local now = os.clock()
            local results = {}
            for _, item in ipairs(xmas.boxScanCache) do
                local targetObj, bp = item.obj, item.part
                local sc = item.score or 0
                local exp = xmas.ignoredBoxes[targetObj]
                if targetObj and targetObj.Parent and bp and bp.Parent and bp.Transparency < 0.92
                    and (not exp or now >= exp) then
                    local d = (bp.Position - hrp.Position).Magnitude
                    if d <= limit then
                        table.insert(results, {
                            obj = targetObj,
                            part = bp,
                            dist = d,
                            score = sc,
                            isSparkle = (sc >= 120),
                            isExact = (sc >= 300),
                        })
                    end
                end
            end
            table.sort(results, function(a, b)
                if a.isSparkle ~= b.isSparkle then return a.isSparkle end
                return a.dist < b.dist
            end)
            -- Giới hạn 20 hộp gần nhất để không chạm trần 31 Highlight của Roblox engine & mượt trên MuMu.
            if #results > 20 then
                for i = #results, 21, -1 do
                    results[i] = nil
                end
            end
            return results
        end

        function EventModule.GetGiftBoxDebugInfo()
            return tonumber(xmas.lastScanCount) or 0, tostring(xmas.lastProbeNote or "")
        end

        function EventModule.ProbeNearbyGiftObjects(maxDist)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then return "Chưa có nhân vật.", {} end
            local radius = math.max(20, tonumber(maxDist) or 90)
            local myChar = Player.Character
            local chestFolder = workspace:FindFirstChild("ChestModels")
            local npcsFolder = workspace:FindFirstChild("NPCs")
            local enemiesFolder = workspace:FindFirstChild("Enemies")
            local charsFolder = workspace:FindFirstChild("Characters")
            local boatsFolder = workspace:FindFirstChild("Boats")
            local cs = nil
            pcall(function() cs = game:GetService("CollectionService") end)
            local rows = {}
            local seenP = {}
            local function isExcludedProbeObj(d)
                if myChar and (d == myChar or d:IsDescendantOf(myChar)) then return true end
                if charsFolder and (d == charsFolder or d:IsDescendantOf(charsFolder)) then return true end
                if chestFolder and (d == chestFolder or d:IsDescendantOf(chestFolder)) then return true end
                if npcsFolder and (d == npcsFolder or d:IsDescendantOf(npcsFolder)) then return true end
                if enemiesFolder and (d == enemiesFolder or d:IsDescendantOf(enemiesFolder)) then return true end
                if boatsFolder and (d == boatsFolder or d:IsDescendantOf(boatsFolder)) then return true end
                if d:FindFirstAncestorOfClass("Tool") ~= nil then return true end
                local anc = d
                while anc and anc ~= workspace do
                    if Players:GetPlayerFromCharacter(anc) ~= nil then return true end
                    if anc:IsA("Model") and anc:FindFirstChildOfClass("Humanoid") ~= nil and not isGiftOrPresentWord(string.lower(anc.Name)) then
                        return true
                    end
                    anc = anc.Parent
                end
                return false
            end
            local function collectAssetIds(inst)
                local ids = {}
                if inst:IsA("MeshPart") then
                    if inst.MeshId ~= "" then table.insert(ids, "mesh=" .. inst.MeshId) end
                    if inst.TextureID ~= "" then table.insert(ids, "tex=" .. inst.TextureID) end
                end
                for _, ch in ipairs(inst:GetDescendants()) do
                    if #ids >= 6 then break end
                    if ch:IsA("MeshPart") and ch.MeshId ~= "" then
                        table.insert(ids, "mesh=" .. ch.MeshId)
                    elseif ch:IsA("SpecialMesh") and ch.MeshId ~= "" then
                        table.insert(ids, "sm=" .. ch.MeshId)
                    elseif ch:IsA("ParticleEmitter") then
                        table.insert(ids, "pe=" .. tostring(ch.Texture))
                    elseif (ch:IsA("Decal") or ch:IsA("Texture")) and ch.Texture ~= "" then
                        table.insert(ids, "dc=" .. ch.Texture)
                    end
                end
                return table.concat(ids, ",")
            end
            local function scanRoot(container)
                if not container then return end
                for _, d in ipairs(container:GetDescendants()) do
                    if (d:IsA("Model") or d:IsA("BasePart")) and not seenP[d] and not isExcludedProbeObj(d) then
                        local p = d:IsA("BasePart") and d or (d:IsA("Model") and (d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart", true)))
                        if p and p:IsA("BasePart") then
                            local dist = (p.Position - hrp.Position).Magnitude
                            if dist <= radius then
                                local dl = string.lower(d.Name)
                                local hasPE = d:FindFirstChildWhichIsA("ParticleEmitter", true) ~= nil
                                local hasSP = d:FindFirstChildWhichIsA("Sparkles", true) ~= nil
                                local hasHL = d:FindFirstChildWhichIsA("Highlight", true) ~= nil
                                local hasPL = d:FindFirstChildWhichIsA("PointLight", true) ~= nil
                                local hasPP = d:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
                                local hasTT = d:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
                                local hasCD = d:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
                                local hasHUM = d:FindFirstChildOfClass("Humanoid") ~= nil
                                local hasSM = d:FindFirstChildWhichIsA("SpecialMesh", true) ~= nil
                                local maxDim = math.max(p.Size.X, p.Size.Y, p.Size.Z)
                                local minDim = math.max(0.05, math.min(p.Size.X, p.Size.Y, p.Size.Z))
                                local cubeLike = (maxDim >= 1.0 and maxDim <= 9.5 and minDim >= 0.7 and (maxDim / minDim) <= 2.8)
                                local nameHit = dl:find("gift", 1, true) or dl:find("present", 1, true)
                                    or dl:find("box", 1, true) or dl:find("xmas", 1, true) or dl:find("christmas", 1, true)
                                    or dl:find("holiday", 1, true) or dl:find("candy", 1, true) or dl:find("crate", 1, true)
                                    or dl:find("reward", 1, true) or dl:find("drop", 1, true) or dl:find("cube", 1, true)
                                    or dl:find("ribbon", 1, true) or dl:find("bow", 1, true) or dl:find("wrap", 1, true)
                                if (hasPE or hasSP or hasHL or hasPP or hasTT or hasCD or hasHUM or nameHit or cubeLike)
                                    and maxDim <= 14 and not isExcludedPropName(dl) then
                                    seenP[d] = true
                                    local flags = {}
                                    if hasPE then table.insert(flags, "PE") end
                                    if hasSP then table.insert(flags, "SP") end
                                    if hasHL then table.insert(flags, "HL") end
                                    if hasPL then table.insert(flags, "PL") end
                                    if hasPP then table.insert(flags, "PP") end
                                    if hasTT then table.insert(flags, "TT") end
                                    if hasCD then table.insert(flags, "CD") end
                                    if hasHUM then table.insert(flags, "HUM") end
                                    if hasSM then table.insert(flags, "SM") end
                                    local tags = {}
                                    if cs and cs.GetTags then
                                        local okT, tList = pcall(function() return cs:GetTags(d) end)
                                        if okT and type(tList) == "table" then tags = tList end
                                    end
                                    local attrs = {}
                                    if d.GetAttributes then
                                        for ak, av in pairs(d:GetAttributes()) do table.insert(attrs, tostring(ak) .. "=" .. tostring(av)) end
                                    end
                                    if #flags > 0 or #tags > 0 or #attrs > 0 or nameHit then
                                        local idStr = collectAssetIds(d)
                                        table.insert(rows, {
                                            obj = d,
                                            part = p,
                                            dist = dist,
                                            flagStr = table.concat(flags, ","),
                                            priority = (nameHit and 3 or 0) + ((hasPE or hasSP or hasHL) and 3 or 0) + ((hasPP or hasTT or hasCD or hasHUM) and 2 or 0) + (#tags > 0 and 1 or 0),
                                            line = string.format("[%.0fm] %s (%s) sz=%.1f,%.1f,%.1f tr=%.2f [%s] ids=[%s] t=[%s] a=[%s]",
                                                dist, d:GetFullName(), d.ClassName,
                                                p.Size.X, p.Size.Y, p.Size.Z, p.Transparency,
                                                table.concat(flags, ","), idStr, table.concat(tags, ","), table.concat(attrs, ",")),
                                        })
                                    end
                                end
                            end
                        end
                    end
                end
            end
            scanRoot(workspace)
            table.sort(rows, function(a, b)
                if a.priority ~= b.priority then return a.priority > b.priority end
                return a.dist < b.dist
            end)
            local npModel = findNorthPoleIsland()
            local out = { string.format("HAOTOOL v6.4.6 GIFT PROBE @ Sea%s | np=%s | pos=%.0f,%.0f,%.0f | matched=%d | near=%d",
                tostring(WorldSea), npModel and npModel:GetFullName() or "nil", hrp.Position.X, hrp.Position.Y, hrp.Position.Z, tonumber(xmas.lastScanCount) or 0, #rows) }
            local top = {}
            for i = 1, math.min(25, #rows) do
                table.insert(out, rows[i].line)
                if i <= 16 then table.insert(top, rows[i]) end
            end
            local payload = table.concat(out, "\n")
            if type(writefile) == "function" then
                pcall(function()
                    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("HaoToolHub") then
                        makefolder("HaoToolHub")
                    end
                    writefile("HaoToolHub/gift_probe.txt", payload)
                end)
            end
            if #rows > 0 then
                xmas.lastProbeNote = rows[1].line:sub(1, 90)
                warn("[HAOTOOL GIFT PROBE] " .. rows[1].line)
            end
            return payload, top
        end

        collectNearbyBrokenBoxDrops = function(centerPos, radius)
            if not centerPos then return false end
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then return false end
            local maxR = radius or 48
            local tFn = (type(firetouchinterest) == "function" and firetouchinterest)
                or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
            local touchedAny = false
            local dropContainers = { workspace, workspace:FindFirstChild("Drops"), workspace:FindFirstChild("_WorldOrigin") }
            for _, cont in ipairs(dropContainers) do
                if cont then
                    for _, obj in ipairs(cont:GetChildren()) do
                        local ln = string.lower(obj.Name)
                        if not isChestNameOrContainer(ln) and not ln:find("fruit", 1, true)
                            and (ln:find("candy", 1, true) or ln:find("stocking", 1, true)
                            or ln:find("ornament", 1, true) or ln:find("present", 1, true)
                            or ln:find("gift", 1, true) or ln:find("orb", 1, true) or ln:find("drop", 1, true)
                            or ln:find("antler", 1, true) or ln:find("crown", 1, true)
                            or ln:find("shard", 1, true) or ln:find("relic", 1, true) or ln:find("dust", 1, true)) then
                            local p = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                            if p and p.Parent and (p.Position - centerPos).Magnitude <= maxR then
                                if (hrp.Position - p.Position).Magnitude > 6 then
                                    hrp.CFrame = CFrame.new(p.Position + Vector3.new(0, 1.5, 0))
                                    hrp.AssemblyLinearVelocity = Vector3.zero
                                end
                                if type(tFn) == "function" and p:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                                    pcall(function()
                                        tFn(hrp, p, 0)
                                        task.wait(0.02)
                                        if hrp.Parent and p.Parent then tFn(hrp, p, 1) end
                                    end)
                                end
                                triggerPromptOrTouch(obj, true)
                                touchedAny = true
                            end
                        end
                    end
                end
            end
            return touchedAny
        end

        local function handlePostBrokenBoxSpawn(spawnPos)
            local nowB = os.clock()
            xmas.lastBoxAttackPos = spawnPos
            xmas.lastBoxAttackAt = nowB
            xmas.activeBoxMobWindowUntil = nowB + 4.5
            xmas.waitSpawnAfterBreakUntil = nowB + 1.8
            xmas.boxHadMobKilledGrace = false
            xmas.pendingDropCollectPos = spawnPos
            setXmasStatus("🍬 Hộp Quà đã vỡ! Đang chờ đủ quái (1-3 con) & thu Kẹo rơi...")
            for _ = 1, 7 do
                task.wait(0.16)
                if not (_G.AutoChristmasEvent or _G.AutoFarmCandy) then break end
                local enNow = workspace:FindFirstChild("Enemies")
                registerNewlySpawnedBoxMobs(enNow, spawnPos)
                collectNearbyBrokenBoxDrops(spawnPos, 70)
                local hrpNow = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                local mobNow = findGiftOrHolidayMob(enNow, hrpNow)
                if mobNow then
                    if engageTarget(mobNow, mobNow.Name, _G.SelectWeapon, true) then
                        xmas.lastBoxAttackAt = os.clock()
                        if xmas.activeBoxMobs[mobNow] ~= nil then xmas.activeBoxMobs[mobNow] = os.clock() end
                        return true
                    else
                        xmas.activeBoxMobs[mobNow] = nil
                    end
                end
            end
            if clearFarmTarget then clearFarmTarget() end
            pcall(setNoclip, false)
            return true
        end

        local function runGiftBoxesAndElvesStep(npModel, npPos)
            local now = os.clock()
            -- 1. Hạ trọn bộ 1-3 con quái sinh ra từ Hộp Quà (không bỏ con thứ 2/3 dù tên trùng quái thường hay spawn lệch nhịp!)
            local enemies = workspace:FindFirstChild("Enemies")
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            local bestMob, nearBox = findGiftOrHolidayMob(enemies, hrp)
            if bestMob then
                pullGiftPackTogether(enemies, bestMob)
                if engageTarget(bestMob, bestMob.Name, _G.SelectWeapon, true) then
                    if nearBox and (isHolidayMobNameOrDisplay(bestMob) or xmas.activeBoxMobs[bestMob] ~= nil) then
                        xmas.activeBoxMobWindowUntil = math.max(xmas.activeBoxMobWindowUntil or 0, now + 2.0)
                        xmas.boxHadMobKilledGrace = true
                        if xmas.activeBoxMobs[bestMob] ~= nil then xmas.activeBoxMobs[bestMob] = now end
                    end
                    local cntLeft = math.max(1, xmas.lastAliveBoxMobCount or 0)
                    local prefix = nearBox and string.format("🎁⚔️ Quái Hộp Quà (còn %d con): ", cntLeft) or "🧝 Đang hạ quái sự kiện: "
                    setXmasStatus(prefix .. tostring(bestMob.Name) .. " (nhận Kẹo)...")
                    if xmas.pendingDropCollectPos then
                        collectNearbyBrokenBoxDrops(xmas.pendingDropCollectPos, 70)
                    end
                    return true
                end
                xmas.activeBoxMobs[bestMob] = nil
                if clearFarmTarget then clearFarmTarget() end
            end

            -- Sau khi hạ xong quái vừa nhảy ra, nán thêm 0.9s phòng con thứ 2/3 vừa spawn trễ hoặc còn kẹo rơi!
            if xmas.boxHadMobKilledGrace and xmas.pendingDropCollectPos then
                xmas.boxHadMobKilledGrace = false
                xmas.waitSpawnAfterBreakUntil = math.max(xmas.waitSpawnAfterBreakUntil or 0, now + 0.9)
            end

            if now < (xmas.waitSpawnAfterBreakUntil or 0) and xmas.pendingDropCollectPos then
                registerNewlySpawnedBoxMobs(enemies, xmas.pendingDropCollectPos)
                collectNearbyBrokenBoxDrops(xmas.pendingDropCollectPos, 70)
                task.wait(0.12)
                return true
            elseif xmas.pendingDropCollectPos and now >= (xmas.waitSpawnAfterBreakUntil or 0) then
                collectNearbyBrokenBoxDrops(xmas.pendingDropCollectPos, 70)
                xmas.pendingDropCollectPos = nil
            end

            -- 2. Đập Hộp Quà (Gift Boxes) — bắt nhấp nháy đỏ / đổi thuộc tính khi bị đấm, giữ tới khi vỡ!
            if hrp then
                local bestBox, bestPart, bestDist = findBestBreakableGiftBox(npModel, npPos, hrp)
                if bestBox and bestPart then
                    local boxPos = bestPart.Position
                    setXmasStatus(string.format("📦 Đang đập Hộp Quà (%s · %dm)...", tostring(bestBox.Name), math.floor(bestDist)))
                    if (hrp.Position - boxPos).Magnitude > 14 then
                        local safeBoxY = math.max((type(boxPos.Y) == "number" and boxPos.Y or 6) + 2.0, 6.0)
                        toTarget(CFrame.new(boxPos.X, safeBoxY, boxPos.Z + 3.2), function()
                            return (not _G.AutoChristmasEvent and not _G.AutoFarmCandy) or (not bestBox.Parent)
                        end)
                    end

                    hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    if bestBox.Parent and bestPart.Parent and hrp then
                        if (hrp.Position - bestPart.Position).Magnitude > 18 then
                            return true
                        end
                        local hitNow = os.clock()
                        xmas.lastBoxAttackPos = bestPart.Position
                        xmas.lastBoxAttackAt = hitNow
                        local hpNow, descCnt, transNow, colorSig = readGiftBoxHealthMetric(bestBox, bestPart)
                        local st = xmas.boxState[bestBox]
                        if not st then
                            snapshotEnemiesBeforeBoxBreak(enemies)
                            st = {
                                firstAt = hitNow, lastProgressAt = hitNow,
                                lastHp = hpNow, lastCnt = descCnt, lastTrans = transNow, lastColorSig = colorSig,
                                touchedOnce = false, tookHit = (bestPart.Name == "BoxBody") or hasRealSparkle(bestBox),
                            }
                            xmas.boxState[bestBox] = st
                            if bestBox:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil then
                                st.touchedOnce = true
                                hrp.CFrame = CFrame.new(bestPart.Position + Vector3.new(0, 1.4, 0))
                                hrp.AssemblyLinearVelocity = Vector3.zero
                            end
                        elseif hpNow ~= st.lastHp or descCnt ~= st.lastCnt or (transNow - st.lastTrans) >= 0.05 or colorSig ~= st.lastColorSig then
                            st.lastProgressAt = hitNow
                            st.tookHit = true
                            st.lastHp = hpNow
                            st.lastCnt = descCnt
                            st.lastTrans = transNow
                            st.lastColorSig = colorSig
                        end

                        triggerPromptOrTouch(bestBox, true)
                        local hum = bestBox:FindFirstChildOfClass("Humanoid")
                        local inEnemies = enemies ~= nil and bestBox:IsDescendantOf(enemies)
                        local usedMobCombat = (hum and hum.Health > 0 and inEnemies)
                            and engageTarget(bestBox, bestBox.Name, _G.SelectWeapon, false)
                        if (not usedMobCombat) and bestBox.Parent and type(RuntimeEnv.HAOTOOL_ATTACK_PROP) == "function" then
                            RuntimeEnv.HAOTOOL_ATTACK_PROP(bestBox, bestPart, _G.SelectWeapon, true)
                        end
                        task.wait(0.08)

                        local hpAfter, _, transAfter, colorAfter = readGiftBoxHealthMetric(bestBox, bestPart)
                        if colorAfter ~= st.lastColorSig then
                            st.tookHit = true
                            st.lastProgressAt = os.clock()
                            st.lastColorSig = colorAfter
                        end
                        if (not bestBox.Parent) or (not bestPart.Parent) or hpAfter <= 0 or transAfter >= 0.92 then
                            xmas.ignoredBoxes[bestBox] = os.clock() + 180
                            xmas.boxState[bestBox] = nil
                            xmas.boxScanAt = 0
                            return handlePostBrokenBoxSpawn(bestPart.Parent and bestPart.Position or boxPos)
                        else
                            local maxBreakWait = st.tookHit and 9.5 or 4.0
                            if (os.clock() - st.lastProgressAt) >= maxBreakWait then
                                xmas.ignoredBoxes[bestBox] = os.clock() + 300
                                xmas.boxState[bestBox] = nil
                                xmas.boxScanAt = 0
                                if clearFarmTarget then clearFarmTarget() end
                                pcall(setNoclip, false)
                            end
                        end
                    elseif not bestBox.Parent then
                        xmas.ignoredBoxes[bestBox] = os.clock() + 180
                        xmas.boxState[bestBox] = nil
                        xmas.boxScanAt = 0
                        return handlePostBrokenBoxSpawn(boxPos)
                    end
                    return true
                end
            end
            return false
        end

        local FESTIVE_GACHA_COOLDOWN_SECONDS = 3600 -- 1 giờ / 1 lượt Festive Winter Gacha

        local function getFestiveCooldownRemaining()
            local nowClock = os.clock()
            if not xmas.gachaCdLoaded then
                xmas.gachaCdLoaded = true
                if type(readfile) == "function" and type(isfile) == "function" then
                    local okR, raw = pcall(function()
                        if isfile("HaoToolHub/festive_gacha_cd.txt") then
                            return tonumber(readfile("HaoToolHub/festive_gacha_cd.txt"))
                        end
                        return nil
                    end)
                    if okR and type(raw) == "number" and raw > 0 then
                        xmas.nextAutoGachaUnix = raw
                    end
                end
            end
            local remClock = math.max(0, (xmas.nextAutoGachaAt or 0) - nowClock)
            local remUnix = 0
            local unixNow = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
            if unixNow and (xmas.nextAutoGachaUnix or 0) > unixNow then
                remUnix = (xmas.nextAutoGachaUnix or 0) - unixNow
            end
            return math.max(remClock, remUnix)
        end

        local function setFestiveCooldown(seconds, persistToDisk)
            local dur = math.max(1, math.floor(tonumber(seconds) or FESTIVE_GACHA_COOLDOWN_SECONDS))
            xmas.nextAutoGachaAt = os.clock() + dur
            local unixNow = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
            if unixNow and persistToDisk then
                xmas.nextAutoGachaUnix = unixNow + dur
                if type(writefile) == "function" then
                    pcall(function()
                        if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("HaoToolHub") then
                            makefolder("HaoToolHub")
                        end
                        writefile("HaoToolHub/festive_gacha_cd.txt", tostring(xmas.nextAutoGachaUnix))
                    end)
                end
            end
        end

        local function rollWinterGacha(isManual)
            local now = os.clock()
            local remCd = getFestiveCooldownRemaining()
            if not isManual and (not _G.ChristmasAutoGacha or remCd > 0) then return false end
            readChristmasInventory(true)
            local beforeCandy, source = xmas.candy, xmas.candySource
            local v31NoInv = (xmas.invNilV31 == true) and (not source)
            if (not isManual) and (not v31NoInv) and (not source or beforeCandy < 250) then
                xmas.nextAutoGachaAt = now + 20
                return false
            end
            if isManual and source and beforeCandy < 250 then
                notify("Festive Gacha", string.format("Chưa đủ Kẹo (%d/250).", beforeCandy), 5)
                return false
            end
            if isManual and not source then
                local _, foundCnt = dumpCandyProbe()
                notify("Festive Gacha", string.format("getInventory trả nil trên v31.0.1 (%d dòng probe). Đang mở thẳng Winter26Gacha_Window!", foundCnt), 6)
            end

            xmas.festiveStatus = "Đang kiểm tra lượt 250 Kẹo…"
            RuntimeEnv.HAOTOOL_GACHA_HOLD_UNTIL = now + 15
            stopFarmMovement()

            local fallbackVec = Vector3.new(-655, 24, 1550)
            if FruitStorage and FruitStorage.GetZiolesFallbackCFrame then
                fallbackVec = FruitStorage.GetZiolesFallbackCFrame().Position
            elseif WorldSea == 2 then
                fallbackVec = Vector3.new(-385, 76, 297)
            elseif WorldSea == 3 then
                fallbackVec = Vector3.new(-12550, 340, -7476)
            end
            local ziolesCF = FruitStorage and FruitStorage.FindZiolesCFrame and FruitStorage.FindZiolesCFrame() or nil
            local _, npcFallbackPos = findLiveNpcByKeywords({ "shady zioles", "zioles", "blox fruit gacha" }, fallbackVec)
            local targetCF = ziolesCF or CFrame.new(npcFallbackPos + Vector3.new(0, 3, 4))

            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - targetCF.Position).Magnitude > 14 then
                setXmasStatus("🎰 Đang bay tới Zioles quay Festive Gacha (1 giờ / 1 lượt · 250 Kẹo)...")
                local arrived = manualTeleportTo(targetCF)
                if arrived then
                    task.wait(0.4)
                    local liveAfter = FruitStorage and FruitStorage.FindZiolesCFrame and FruitStorage.FindZiolesCFrame() or nil
                    if liveAfter and (liveAfter.Position - targetCF.Position).Magnitude > 10 then
                        manualTeleportTo(liveAfter)
                        task.wait(0.35)
                    end
                end
            end

            if not isManual and not _G.ChristmasAutoGacha then
                RuntimeEnv.HAOTOOL_GACHA_HOLD_UNTIL = 0
                return false
            end

            -- Festive Winter Gacha: đúng 1 lượt / 1 giờ (xác nhận trừ đúng 250 Kẹo)!
            local clicked, wonFruit, modalOpened, cooldownSec = FruitStorage.RollFestiveWinterGacha()
            task.wait(0.3)
            readChristmasInventory(true)
            RuntimeEnv.HAOTOOL_GACHA_HOLD_UNTIL = 0

            if clicked and modalOpened and source and source == xmas.candySource and beforeCandy - xmas.candy == 250 then
                setFestiveCooldown(FESTIVE_GACHA_COOLDOWN_SECONDS, true)
                xmas.festiveStatus = string.format("Đã quay 1 lượt (-250 Kẹo, còn %d Kẹo). Lượt sau sau 60:00.", xmas.candy)
                notify("Festive Gacha", xmas.festiveStatus, 6)
                return true
            end
            if v31NoInv and clicked and modalOpened and wonFruit ~= nil then
                setFestiveCooldown(FESTIVE_GACHA_COOLDOWN_SECONDS, true)
                xmas.festiveStatus = "Đã quay Festive Gacha (nhận " .. tostring(wonFruit) .. "). Lượt sau sau 60:00."
                notify("Festive Gacha", xmas.festiveStatus, 6)
                return true
            end

            if type(cooldownSec) == "number" and cooldownSec > 0 then
                local waitCd = math.clamp(math.ceil(cooldownSec) + 5, 30, FESTIVE_GACHA_COOLDOWN_SECONDS)
                setFestiveCooldown(waitCd, true)
                xmas.festiveStatus = "Đang hồi Festive Gacha: còn " .. formatClockShort(waitCd)
                if isManual then notify("Festive Gacha", xmas.festiveStatus, 5) end
                return false
            end

            -- Chưa xác nhận được lượt quay (Zioles chưa mở/hồi) -> giãn 5 phút tránh bay lặp mỗi 45s!
            setFestiveCooldown(300, false)
            xmas.festiveStatus = "Chưa xác nhận trừ 250 Kẹo. Thử lại sau 05:00."
            if isManual then notify("Festive Gacha", xmas.festiveStatus, 5) end
            return false
        end

        local function tryRollWinterGacha(isManual)
            return FruitStorage.WithGachaLock(rollWinterGacha, isManual)
        end

        local function buildCandyGiftPatrolRoute(npPos, startPos)
            local routeKey = tostring(WorldSea) .. "_" .. tostring(_G.CandyIncludeNorthPole ~= false)
            if xmas.candyRoute and xmas.candyRouteKey == routeKey and #xmas.candyRoute > 0 then
                return xmas.candyRoute
            end
            local pool = {}
            local seen = {}
            local function pushSpot(name, pos)
                if not pos or (type(pos.Y) == "number" and pos.Y < 5) or pos.Magnitude > 22000 then return end
                for _, item in ipairs(pool) do
                    if (item.pos - pos).Magnitude < 320 then return end
                end
                if not seen[name] then
                    seen[name] = true
                    table.insert(pool, { name = name, pos = pos })
                end
            end

            if _G.CandyIncludeNorthPole ~= false and npPos then
                pushSpot("North Pole", npPos)
            end
            if type(getSeaIslands) == "function" then
                local islMap = getSeaIslands()
                if type(islMap) == "table" then
                    for name, pos in pairs(islMap) do
                        local low = string.lower(tostring(name))
                        if not low:find("submerged", 1, true) and not low:find("mirage", 1, true)
                            and not low:find("cursed ship", 1, true) and not low:find("underwater", 1, true)
                            and not low:find("upper skylands", 1, true) and not low:find("dark arena", 1, true)
                            and not low:find("north pole", 1, true) then
                            pushSpot(tostring(name), pos)
                        end
                    end
                end
            end
            if #pool <= 1 then
                xmas.candyRoute = pool
                xmas.candyRouteKey = routeKey
                return pool
            end

            -- Sắp xếp 1 lần theo lộ trình địa lý gần nhất kế tiếp (Nearest-Neighbor) -> bay vòng mượt cố định quanh biển!
            local ordered = {}
            local used = {}
            local curIdx = 1
            local anchorPos = startPos or npPos
            if anchorPos then
                local bestStartD = math.huge
                for i, it in ipairs(pool) do
                    local d = (it.pos - anchorPos).Magnitude
                    if d < bestStartD then
                        bestStartD = d
                        curIdx = i
                    end
                end
            end
            used[curIdx] = true
            table.insert(ordered, pool[curIdx])
            local curPos = pool[curIdx].pos

            for _ = 2, #pool do
                local bestIdx, bestD = nil, math.huge
                for i, it in ipairs(pool) do
                    if not used[i] then
                        local d = (it.pos - curPos).Magnitude
                        if d < bestD then
                            bestD = d
                            bestIdx = i
                        end
                    end
                end
                if not bestIdx then break end
                used[bestIdx] = true
                table.insert(ordered, pool[bestIdx])
                curPos = pool[bestIdx].pos
            end
            xmas.candyRoute = ordered
            xmas.candyRouteKey = routeKey
            return ordered
        end

        local function hasAnyLiveBoxOrMobNear(npModel, npPos, hrp, maxRange)
            if not hrp then return false end
            local limit = maxRange or 1100
            local enemies = workspace:FindFirstChild("Enemies")
            local mob, nearBox = findGiftOrHolidayMob(enemies, hrp)
            if mob then
                local mRoot = mob:FindFirstChild("HumanoidRootPart")
                if nearBox or (mRoot and (mRoot.Position - hrp.Position).Magnitude <= limit) then
                    return true
                end
            end
            local b, _, bd = findBestBreakableGiftBox(npModel, npPos, hrp)
            return b ~= nil and (xmas.exactGiftMode == true or bd <= limit)
        end

        local function isHourlyPresentWindowActive()
            if _G.ChristmasHourlyPresents == false then return false, nil end
            local now = os.clock()
            -- Reset hẹn giờ Santa ngay khi thấy banner "Ông Già Noel có mẻ quà mới! Bạn có thể giao thêm 8 món nữa."
            if RuntimeEnv.HAOTOOL_SANTA_BATCH_READY == true then
                RuntimeEnv.HAOTOOL_SANTA_BATCH_READY = false
                xmas.lastDeliverDoneAt = 0
                xmas.lastSantaRetryAt = 0
                xmas.santaMissingUntil = 0
            end
            -- Nếu đang cầm sẵn hộp "Tặng Quà" trên tay/balo -> xử lý Lưu Trữ ngay bất kể phút nào!
            if findHeldGiftBoxTool() then
                return true, 0
            end
            local seq = tonumber(RuntimeEnv.HAOTOOL_HOURLY_NEW_WAVE_SEQ) or 0
            if seq ~= (xmas.hourlyWaveSeqSeen or 0) then
                xmas.hourlyWaveSeqSeen = seq
                xmas.hourlyClaimedThisWindow = false
                xmas.hourlyDoneHoldUntil = 0
                xmas.lastSleighAt = 0
                xmas.sleighRideActiveUntil = 0
                table.clear(xmas.ignoredHourlyDrops)
            end

            -- 1) Theo giờ thực ngoài đời: đúng h:59 (giây >= 3540) bay lên Cực Bắc, trực tới h:05 (giây <= 300) để nhận ĐÚNG 1 hộp Tặng Quà!
            local unixNow = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
            if unixNow and unixNow < EVENT_END then
                local secInHour = unixNow % 3600
                if secInHour >= 3540 or secInHour <= 300 then
                    local targetHourKey = math.floor((unixNow + 120) / 3600)
                    if xmas.hourlyClaimedHourKey ~= targetHourKey and xmas.hourlyClaimedThisWindow then
                        xmas.hourlyClaimedThisWindow = false
                        xmas.hourlyDoneHoldUntil = 0
                        xmas.lastSleighAt = 0
                        xmas.sleighRideActiveUntil = 0
                        table.clear(xmas.ignoredHourlyDrops)
                    end
                    if xmas.hourlyClaimedThisWindow and xmas.hourlyClaimedHourKey == targetHourKey and now >= (xmas.hourlyDoneHoldUntil or 0) then
                        return false, nil
                    end
                    local waitLeft = (secInHour >= 3540) and (3600 - secInHour) or 0
                    return true, waitLeft
                end
            end

            -- 2) Theo thông báo chat "10 phút" / "5 phút": CHỈ đi lúc còn <= 65 giây (tức đúng h:59), không đứng chờ phí 10 phút!
            local annUntil = tonumber(RuntimeEnv.HAOTOOL_HOURLY_EVENT_UNTIL) or 0
            local annDrop = tonumber(RuntimeEnv.HAOTOOL_HOURLY_EVENT_DROP_AT) or 0
            if now < annUntil and (annDrop - now) <= 65 then
                if xmas.hourlyClaimedThisWindow and now >= (xmas.hourlyDoneHoldUntil or 0) then
                    return false, nil
                end
                return true, math.max(0, annDrop - now)
            end

            -- Ngoài khung h:59–h:05 -> tự mở khóa cho giờ tiếp theo & tiếp tục farm Kẹo/Hộp Quà bình thường!
            if xmas.hourlyClaimedThisWindow and now >= (xmas.hourlyDoneHoldUntil or 0) then
                xmas.hourlyClaimedThisWindow = false
            end
            return false, nil
        end

        local function runHourlyPresentEventStep()
            local active, waitLeft = isHourlyPresentWindowActive()
            if not active then return false end
            local arrivedNP, npM, npP = travelToNorthPole("🦌 Sự kiện quà tặng sắp bắt đầu — bấm hộp quà gọi tuần lộc lên Cực Bắc...")
            if not arrivedNP then return true end
            -- Khi đã tới Cực Bắc: ưu tiên nhận hộp quà / Trái rơi và cất thẳng vào rương!
            if collectHourlyPresentAndFruits(npM, npP) then
                return true
            end
            -- Chưa tới giờ rơi hoặc đang chờ quà xuất hiện -> đứng yên giữa ô màu trắng trên sàn BLOXMAS đợi quà spawn!
            clearFarmTarget()
            local pedPos = findBloxmasCenterPedestal(npM, npP)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if pedPos then
                local horiz = hrp and Vector3.new(hrp.Position.X - pedPos.X, 0, hrp.Position.Z - pedPos.Z).Magnitude or math.huge
                local dist = hrp and (hrp.Position - pedPos).Magnitude or math.huge
                if horiz > 8 or dist > 14 then
                    toTarget(CFrame.new(pedPos), function()
                        return (not _G.AutoChristmasEvent and not _G.AutoFarmCandy)
                    end)
                else
                    stopFarmMovement()
                end
            else
                local waitSpot = Vector3.new(npP.X, math.max((type(npP.Y) == "number" and npP.Y or 35) + 18, 52), npP.Z)
                if hrp and (hrp.Position - waitSpot).Magnitude > 65 then
                    toTarget(CFrame.new(waitSpot))
                else
                    holdWaitHover(waitSpot)
                end
            end
            if xmas.hourlyClaimedThisWindow then
                setXmasStatus("✅ Đã nhận & Lưu Trữ 1 hộp quà mỗi giờ! Chờ ít giây trước khi tiếp tục...")
            elseif waitLeft and waitLeft > 0 then
                setXmasStatus((pedPos and "🎯 Đang đứng giữa ô trắng BLOXMAS đợi quà spawn (còn " or "🎅 Đang đợi Hộp Quà tại Cực Bắc (còn ") .. formatClockShort(waitLeft) .. ")...")
            else
                setXmasStatus(pedPos and "🎁 Đang đứng giữa ô trắng BLOXMAS chờ Hộp Quà có vòng bo spawn..." or "🎁 Đang trực tại Cực Bắc chờ Hộp Quà có vòng bo spawn...")
            end
            return true
        end

        stepCandyMobFarm = function()
            local now = os.clock()
            readChristmasInventory(false)

            -- 0a. Đang ở trong nhà ống khói -> hoàn tất đánh quái/nhận quà & đi lại ống khói lên trước, tuyệt đối không bay thoát ra đại dương!
            if xmas.chimneyState == "inside" and _G.ChristmasDeliveries ~= false then
                local npM0, npP0 = findNorthPoleIsland()
                runChimneyDeliveryStep(npM0, npP0)
                return true
            end
            -- 0b. Ưu tiên cao nhất: Sự kiện quà tặng mỗi giờ (nghe thông báo chat 10p/5p -> bấm hộp quà đi tuần lộc lên Cực Bắc -> chờ nhận & cất rương!)
            if runHourlyPresentEventStep() then
                xmas.candyPatrolWaitUntil = 0
                return true
            end

            -- 1. Hạ quái sự kiện / quái vừa nhảy ra từ Hộp Quà (Elf / Thief / Goon / Mimic...)
            local enemies = workspace:FindFirstChild("Enemies")
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            local bestHoliday, nearBox = findGiftOrHolidayMob(enemies, hrp)
            if bestHoliday then
                pullGiftPackTogether(enemies, bestHoliday)
                if engageTarget(bestHoliday, bestHoliday.Name, _G.SelectWeapon, true) then
                    xmas.candyPatrolWaitUntil = 0
                    if xmas.activeBoxMobs[bestHoliday] ~= nil then xmas.activeBoxMobs[bestHoliday] = now end
                    local cntLeft = math.max(1, xmas.lastAliveBoxMobCount or 0)
                    setXmasStatus(nearBox
                        and string.format("🎁⚔️ Farm Kẹo: quái Hộp Quà (còn %d) %s • Kẹo: %d", cntLeft, tostring(bestHoliday.Name), xmas.candy)
                        or string.format("🍬 Farm Kẹo: hạ %s (Kẹo: %d)", tostring(bestHoliday.Name), xmas.candy))
                    return true
                end
                xmas.activeBoxMobs[bestHoliday] = nil
                if clearFarmTarget then clearFarmTarget() end
            end

            -- 2. Quét & đập Hộp Quà đang thấy quanh nhân vật ở bất kỳ đảo nào!
            local npModel, npPos = findNorthPoleIsland()
            if _G.ChristmasFarmGiftBoxes ~= false and runGiftBoxesAndElvesStep(npModel, npPos) then
                xmas.candyPatrolWaitUntil = 0
                return true
            end

            -- 3. Tùy chọn: kết hợp Giao Quà Santa (8 Ống Khói) khi sẵn sàng để lấy burst Kẹo
            if _G.CandyIncludeNorthPole ~= false and _G.ChristmasDeliveries ~= false and now >= (xmas.northPoleMissingUntil or 0) then
                local deliveryReady = xmas.carryingGift
                    or ((now - xmas.lastDeliverDoneAt) >= 1800 and now >= xmas.santaMissingUntil and now >= xmas.lastSantaRetryAt)
                if deliveryReady then
                    local arrivedNP, npM2, npP2 = travelToNorthPole("🍬 Đang ghé North Pole giao quà Santa 8 ống khói (+Kẹo)...")
                    if not arrivedNP then
                        setXmasStatus("🎅 Đang bay qua North Pole nhận quà Santa (+Kẹo)...")
                        return true
                    end
                    local santaNpc = findSantaNpcStrict(npM2, npP2)
                    if (not xmas.carryingGift) and not santaNpc then
                        xmas.santaMissingUntil = os.clock() + 300
                    elseif runChimneyDeliveryStep(npM2, npP2) then
                        return true
                    end
                end
            end

            -- 4. Tuần tra mượt từng đảo gần nhất kế tiếp để quét, đập Hộp Quà và nhận Kẹo
            if not hrp then return false end
            local route = buildCandyGiftPatrolRoute(npPos, hrp.Position)
            if #route == 0 then
                setXmasStatus("⚠️ Chưa có danh sách đảo tuần tra Hộp Quà cho Biển " .. tostring(WorldSea))
                return false
            end

            if xmas.candyCampIdx > #route or xmas.candyCampIdx < 1 then
                xmas.candyCampIdx = 1
            end
            local stopItem = route[xmas.candyCampIdx]
            local targetPos = Vector3.new(stopItem.pos.X, math.max((type(stopItem.pos.Y) == "number" and stopItem.pos.Y or 16) + 52, 68), stopItem.pos.Z)
            local dist = (hrp.Position - stopItem.pos).Magnitude

            if dist > 260 then
                xmas.candyPatrolWaitUntil = 0
                setXmasStatus(string.format("🗺️ Chưa thấy hộp gần — qua đảo %s (%d/%d) • Kẹo: %d · Stockings: %d", stopItem.name, xmas.candyCampIdx, #route, xmas.candy, xmas.stockings))
                toTarget(CFrame.new(targetPos), function()
                    if not (_G.AutoFarmCandy or _G.AutoChristmasEvent) then return true end
                    local curR = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    if not curR then return true end
                    if (os.clock() - xmas.candyPatrolQuickAt) >= 0.45 then
                        xmas.candyPatrolQuickAt = os.clock()
                        if hasAnyLiveBoxOrMobNear(npModel, npPos, curR, 2800) then
                            xmas.boxScanAt = 0
                            return true
                        end
                    end
                    return false
                end)
                xmas.boxScanAt = 0
                return true
            end

            -- Đã tới điểm đảo: dừng 3.0s ở cao độ 52 để Roblox stream đủ các hộp quà đa màu quanh nhà rồi mới đổi đảo!
            if xmas.candyPatrolWaitUntil == 0 then
                xmas.candyPatrolWaitUntil = now + 3.0
                xmas.boxScanAt = 0
                holdWaitHover(targetPos)
                local probeTail = (xmas.lastProbeNote and xmas.lastProbeNote ~= "") and (" • Gần: " .. xmas.lastProbeNote) or ""
                setXmasStatus(string.format("🔍 Đang quét Hộp Quà tại %s (%d/%d · Thấy: %d)%s", stopItem.name, xmas.candyCampIdx, #route, xmas.lastScanCount or 0, probeTail))
                return true
            elseif now < xmas.candyPatrolWaitUntil then
                if (now - xmas.boxScanAt) >= 0.55 then
                    xmas.boxScanAt = 0
                    if hasAnyLiveBoxOrMobNear(npModel, npPos, hrp, 2400) then
                        xmas.candyPatrolWaitUntil = 0
                        return true
                    end
                    local probeTail = (xmas.lastProbeNote and xmas.lastProbeNote ~= "") and (" • Gần: " .. xmas.lastProbeNote) or ""
                    setXmasStatus(string.format("🔍 Đang quét Hộp Quà tại %s (%d/%d · Thấy: %d)%s", stopItem.name, xmas.candyCampIdx, #route, xmas.lastScanCount or 0, probeTail))
                end
                holdWaitHover(targetPos)
                return true
            end

            xmas.candyPatrolWaitUntil = 0
            xmas.candyCampIdx = (xmas.candyCampIdx % #route) + 1
            return true
        end

        stepChristmasEvent = function()
            if not _G.AutoChristmasEvent or getActiveMovementMode() ~= "event_christmas" then return end
            readChristmasInventory(false)

            -- Đang ở trong nhà ống khói -> ưu tiên hoàn tất trong nhà và đi lại ống khói lên, không bị kéo ra <Đại Dương>!
            if xmas.chimneyState == "inside" and _G.ChristmasDeliveries ~= false then
                local npM0, npP0 = findNorthPoleIsland()
                runChimneyDeliveryStep(npM0, npP0)
                return
            end
            -- Khi bật kèm Tự động farm Kẹo -> chỉ quay về North Pole lúc có sự kiện nóng (Quà :00 / Krampus / Santa), còn lại tuần tra Hộp Quà vòng quanh các đảo!
            if runHourlyPresentEventStep() then
                return
            end
            local hourlyNow = (_G.ChristmasHourlyPresents ~= false and getHourlyPresentClock() == "recent")
            local krampusLive = (findNamedSpawnBoss({ "Krampus" }) ~= nil)
                or (_G.ChristmasAutoKrampus == true and xmas.stockings >= 10 and xmas.ornaments >= 30)
            local npModel, npPos = findNorthPoleIsland()
            local nowClock = os.clock()
            local allowNorthPoleDelivery = (_G.ChristmasDeliveries ~= false) and ((not _G.AutoFarmCandy) or (_G.CandyIncludeNorthPole ~= false))
            local deliveryPending = allowNorthPoleDelivery and (
                xmas.carryingGift
                or ((nowClock - xmas.lastDeliverDoneAt) >= 1800 and nowClock >= xmas.santaMissingUntil and nowClock >= xmas.lastSantaRetryAt)
            )
            local npAllowed = (nowClock >= (xmas.northPoleMissingUntil or 0)) or (npModel ~= nil) or hourlyNow or krampusLive
            local stayAtNorthPole = npAllowed and ((not _G.AutoFarmCandy) or hourlyNow or krampusLive or deliveryPending)

            if stayAtNorthPole then
                local arrivedNP, npM, npP = travelToNorthPole()
                if not arrivedNP then return end
                npModel, npPos = npM, npP

                if hourlyNow and collectHourlyPresentAndFruits(npModel, npPos) then
                    return
                end
                if runKrampusStep(npModel, npPos) then
                    return
                end
                if _G.ChristmasFarmGiftBoxes ~= false then
                    local enemiesNow = workspace:FindFirstChild("Enemies")
                    local hrpNow = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    local liveGiftMob = findGiftOrHolidayMob(enemiesNow, hrpNow)
                    if liveGiftMob then
                        pullGiftPackTogether(enemiesNow, liveGiftMob)
                        if engageTarget(liveGiftMob, liveGiftMob.Name, _G.SelectWeapon, true) then
                            if xmas.activeBoxMobs[liveGiftMob] ~= nil then xmas.activeBoxMobs[liveGiftMob] = os.clock() end
                            return
                        end
                        xmas.activeBoxMobs[liveGiftMob] = nil
                        if clearFarmTarget then clearFarmTarget() end
                    end
                end
                if _G.ChristmasDeliveries ~= false and runChimneyDeliveryStep(npModel, npPos) then
                    return
                end
                if _G.ChristmasFarmGiftBoxes ~= false and runGiftBoxesAndElvesStep(npModel, npPos) then
                    return
                end
                if _G.ChristmasAutoGacha == true and ((xmas.candyKnown and xmas.candy >= 250) or (xmas.invNilV31 == true and not xmas.candyKnown)) then
                    if tryRollWinterGacha(false) then
                        return
                    end
                end
            else
                if _G.ChristmasAutoGacha == true and ((xmas.candyKnown and xmas.candy >= 250) or (xmas.invNilV31 == true and not xmas.candyKnown)) then
                    if tryRollWinterGacha(false) then
                        return
                    end
                end
            end

            -- Khi bật kèm Tự động farm Kẹo -> đi tuần tra các đảo tìm & đập Hộp Quà kiếm Kẹo!
            if _G.AutoFarmCandy == true then
                stepCandyMobFarm()
                return
            end

            -- Đứng chờ gọn trên cao an toàn ở North Pole đón đợt Quà `:00` tiếp theo (tối thiểu Y=60 tránh chìm biển)
            clearFarmTarget()
            local waitSpot = Vector3.new(npPos.X, math.max((type(npPos.Y) == "number" and npPos.Y or 35) + 28, 60), npPos.Z)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - waitSpot).Magnitude > 55 then
                toTarget(CFrame.new(waitSpot))
            else
                holdWaitHover(waitSpot)
            end
            setXmasStatus("🎄 Đang trực tại North Pole.")
        end

        function EventModule.GetChristmasScanLine(showInactive)
            local phase, nextIn = getHourlyPresentClock()
            if phase == "before" then
                if not showInactive then return nil end
                if nextIn <= 3600 then
                    return "🎄 Lượt quà Noel đầu tiên sau " .. formatClockShort(nextIn)
                end
                return "🎄 Quà theo giờ bắt đầu lúc 12:00 ngày 25/12/2026 (giờ Việt Nam)."
            elseif phase == "ended" then
                return showInactive and "🎄 Lịch quà Noel theo giờ đã kết thúc." or nil
            elseif phase == "unknown" then
                return showInactive and "⏳ Chưa xác định được giờ phát quà Noel." or nil
            end
            if not nextIn then
                return phase == "recent" and "🎁 Đến giờ phát quà Noel lượt cuối."
                    or "🎄 Đã qua lượt quà Noel cuối cùng theo lịch."
            end
            local prefix = phase == "recent" and "🎁 Đến giờ phát quà Noel • " or "🎄 Quà Noel • "
            return prefix .. "Lượt tiếp theo sau " .. formatClockShort(nextIn)
        end

        local refreshingInventory = false
        local poleCheckedAt, poleVisible = -math.huge, false
        function EventModule.GetChristmasStatus(forceRefresh)
            -- Không để đồng hồ và các nút trên giao diện phải đợi phản hồi túi đồ.
            if forceRefresh then
                readChristmasInventory(true)
            elseif not refreshingInventory and (xmas.invAt == 0 or os.clock() - xmas.invAt >= 5) then
                refreshingInventory = true
                task.spawn(function()
                    runFeature("Cập nhật túi đồ Noel", readChristmasInventory)
                    refreshingInventory = false
                end)
            end
            -- Đồng hồ cần cập nhật mỗi giây, còn trạng thái đảo chỉ cần đọc mỗi 5 giây.
            local now = os.clock()
            if forceRefresh or now - poleCheckedAt >= 5 then
                poleVisible = findNorthPoleIsland() ~= nil
                poleCheckedAt = now
            end
            local hourText = EventModule.GetChristmasScanLine(true)
            local festiveText = "Đang tắt"
            if _G.ChristmasAutoGacha then
                local cdRem = getFestiveCooldownRemaining()
                if cdRem > 0 then
                    festiveText = "Hồi lượt 1h: còn " .. formatClockShort(cdRem)
                else
                    festiveText = xmas.festiveStatus or (not xmas.candyKnown and (xmas.invNilV31 and "Sẵn sàng mở Winter26Gacha (v31 ẩn số Kẹo)" or "Chờ số dư Kẹo")
                        or (xmas.candy < 250 and "Chưa đủ 250 Kẹo" or "Sẵn sàng (250 Kẹo · 1h/lượt)"))
                end
            end
            local activeDesc = "Auto Noel và Farm Kẹo đang tắt."
            if _G.AutoChristmasEvent or _G.AutoFarmCandy then
                activeDesc = xmas.status or (_G.AutoChristmasEvent and "Đã bật Auto Noel." or "Đã bật Farm Kẹo.")
            end
            local unixNow = readUnixTime(function() return workspace:GetServerTimeNow() end) or readUnixTime(os.time)
            local eventLine = "Sự kiện Noel 2026: đến 04/01/2027 (Winter Gacha ~15/01)"
            if unixNow then
                if unixNow < EVENT_END then
                    local rem = EVENT_END - unixNow
                    local days = math.floor(rem / 86400)
                    local hrs = math.floor((rem % 86400) / 3600)
                    eventLine = string.format("Sự kiện Noel 2026: còn %dd %dh (hết 04/01/2027)", days, hrs)
                elseif unixNow < GACHA_END then
                    local remG = GACHA_END - unixNow
                    eventLine = string.format("Sự kiện Noel đã hết · Winter Gacha còn ~%dd", math.floor(remG / 86400))
                else
                    eventLine = "Sự kiện Noel 2026 & Winter Gacha đã kết thúc."
                end
            end
            return string.format(
                "%s\n%s\nNorth Pole: %s | Boss Krampus: %s\nKẹo (Candy): %s · Stockings: %d/10 · Ornaments: %d/30\nFestive Gacha: %s\nTrạng thái: %s",
                hourText,
                eventLine,
                poleVisible and "Có mặt ✓" or ("Biển " .. tostring(WorldSea)),
                activeKrampusBoss and "👹 ĐANG MỞ!" or "Chưa mở",
                xmas.candyKnown and tostring(xmas.candy) or ((tonumber(RuntimeEnv.HAOTOOL_SESSION_CANDY_GAINED) or 0) > 0 and ("+" .. tostring(math.floor(RuntimeEnv.HAOTOOL_SESSION_CANDY_GAINED)) .. " (phiên)") or "—"), xmas.stockings, xmas.ornaments,
                festiveText,
                activeDesc
            )
        end

        function EventModule.TeleportToNorthPole()
            task.spawn(function()
                local didClick = clickCompassSleighButton()
                if didClick then
                    notify("🦌 Cực Bắc (North Pole)", "Đã bấm nút hộp quà trên la bàn — chờ xe tuần lộc đưa lên đảo Cực Bắc...", 5)
                    local waitUntil = os.clock() + 12.0
                    while os.clock() < waitUntil and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                        task.wait(0.4)
                        local m = findNorthPoleIsland()
                        if m then return end
                    end
                end
                local npModel, rawPos = findNorthPoleIsland()
                local npPos = safeAboveWaterPos(rawPos, 25)
                local dest = Vector3.new(npPos.X, math.max((type(npPos.Y) == "number" and npPos.Y or 35) + 38, 68), npPos.Z)
                notify("🎄 North Pole (Cực Bắc)", "Đang đưa bạn tới Đảo North Pole...", 4)
                manualTeleportTo(CFrame.new(dest))
                if not npModel then
                    holdWaitHover(dest)
                end
            end)
        end

        function EventModule.RollWinterGachaNow()
            task.spawn(function()
                tryRollWinterGacha(true)
            end)
        end

        function EventModule.IsWinterGachaReady()
            if _G.ChristmasAutoGacha ~= true then return false end
            if getFestiveCooldownRemaining() > 0 then return false end
            readChristmasInventory(false)
            return (xmas.candyKnown and xmas.candy >= 250) or (xmas.invNilV31 == true and not xmas.candyKnown)
        end

        function EventModule.RollWinterGachaIfReady()
            return tryRollWinterGacha(false)
        end

        function EventModule.ResetWinterGachaTimer()
            xmas.nextAutoGachaAt = 0
            xmas.nextAutoGachaUnix = 0
            xmas.gachaCdLoaded = true
            xmas.festiveStatus = nil
        end

        function EventModule.TeleportToScientistU31()
            task.spawn(function()
                if WorldSea ~= 3 then
                    notify("🔬 Mysterious Scientist (U31)", "Mysterious Scientist nâng Skill Tree / Fruit Shards nằm ở Castle on the Sea (Biển 3).", 6)
                    return
                end
                local _, sciPos = findLiveNpcByKeywords({ "mysterious scientist", "awakenings expert" }, SCIENTIST_SEA3_POS)
                notify("🔬 Mysterious Scientist", "Đang bay tới Mysterious Scientist (Castle on the Sea)...", 4)
                manualTeleportTo(CFrame.new(sciPos + Vector3.new(0, 3, 4)))
            end)
        end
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

        activeKrampusBoss = findNamedSpawnBoss({"Krampus"})
        if activeKrampusBoss then
            table.insert(activeList, "👹 Boss Giáng Sinh (U31): Krampus")
            notifyOnce("Krampus", "👹 Boss Krampus (U31)", "Boss Krampus đã mở cổng tại North Pole!")
        end

        if #activeList == 0 then
            cachedEventSummary = "Hiện chưa có sự kiện hiếm nào đang mở tại Biển " .. WorldSea .. "."
        else
            cachedEventSummary = table.concat(activeList, "\n")
        end
        local summary = EventModule.GetSummary()
        if forceNotify then
            notify("Trạng thái sự kiện", summary, 5)
        end
        return summary
    end

    function EventModule.GetWorldSummary()
        return cachedEventSummary
    end

    function EventModule.GetSummary()
        -- Chỉ lưu kết quả quét. Thời gian còn lại phải được tính lại khi hiển thị.
        local line = EventModule.GetChristmasScanLine()
        if line then return cachedEventSummary .. "\n" .. line end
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
        if _G.AutoChristmasEvent then
            return "event_christmas"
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
                or _G.AutoChristmasEvent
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
                or _G.AutoChristmasEvent or _G.AutoFarmCandy
                or _G.AutoEventBoss or _G.AutoPirateRaid or _G.AutoEliteHunter or _G.AutoCakePrince or _G.AutoDoughKing
            local mode = anyEventToggle and getActiveMovementMode() or nil
            local isEventMode = mode == "event_darkbeard" or mode == "event_cursed_captain"
                or mode == "event_awakened_boss" or mode == "event_magnet" or mode == "event_holiday"
                or mode == "event_christmas" or mode == "farm_candy"
                or mode == "event_boss" or mode == "pirate_raid" or mode == "elite_hunter"
                or mode == "cake_prince" or mode == "dough_king"
            task.wait(isEventMode and 0.08 or 0.65)
            if not isEventMode then
                -- Tiết kiệm CPU khi không ở chế độ sự kiện
            elseif mode == "event_christmas" then
                runFeature("Auto Giáng Sinh 2026 (Update 31)", stepChristmasEvent)
            elseif mode == "farm_candy" then
                runFeature("Auto Farm Kẹo (Candy)", stepCandyMobFarm)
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
