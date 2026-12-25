------------------------------------------------------------
-- PHẦN 6C: HỆ THỐNG SĂN BIỂN, ĐẢO BÍ ẨN, KITSUNE, ĐẢO TIỀN SỬ & SEA BEAST (FULL UPDATE 30)
------------------------------------------------------------

;(function()
    local SeaHunt = {}

    local TIKI_BOAT_DEALER_POS = Vector3.new(-16927, 9, 433)
    local SEA2_BOAT_DEALER_POS = Vector3.new(-12, 10, 2948)

    local DANGER_OPTIONS = {
        { Id = 1, Label = "Danger 1 (Biển gần — Sea Beast / Tàu Hải Tặc)",             Pos = Vector3.new(-21500, 18, 500) },
        { Id = 2, Label = "Danger 2 (Piranha / Shark / Terrorshark)",                  Pos = Vector3.new(-24500, 18, 500) },
        { Id = 3, Label = "Danger 3 (Terrorshark / Ghost Ship / Rumbling Waters)",     Pos = Vector3.new(-28000, 18, 500) },
        { Id = 4, Label = "Danger 4 (Tỉ lệ cao Terrorshark / Mirage)",                 Pos = Vector3.new(-32000, 18, 500) },
        { Id = 5, Label = "Danger 5 (Biển sâu — Mirage / Terrorshark / Sea Beast)",    Pos = Vector3.new(-36500, 18, 500) },
        { Id = 6, Label = "Danger 6 (??? — Mirage / Kitsune / Tiền Sử / Leviathan)",   Pos = Vector3.new(-42000, 18, 500) },
    }

    local BOAT_OPTIONS = {
        "Guardian", "Miracle", "Beast Hunter", "Sentinel",
        "PirateGrandBrigade", "PirateBrigade", "Lantern", "Sleigh", "Dinghy",
    }

    local BOAT_FALLBACK_CHAIN = { "Guardian", "PirateBrigade", "PirateSloop", "Dinghy" }

    local SEA_MOB_KEYWORDS = { "piranha", "shark", "fish crew", "haunted crew", "frozen watcher", "sea soldier" }
    local SHIP_RAID_KEYWORDS = { "piratebrigade", "pirate brigade", "pirategrandbrigade", "ghost ship", "ghostship", "haunted ship", "fishboat" }

    local seaStatusText = "Chờ bật Săn Biển / Săn Đảo Bí Ẩn / Sea Beast (Biển 2 & Biển 3)"
    RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS = seaStatusText

    local notifiedIslands = {}
    local ignoredMirageChests = setmetatable({}, { __mode = "k" })
    local lastBuyBoatAt = 0
    local patrolSign = 1
    local lastPatrolFlipAt = 0
    local lastPortalAlertAt = 0
    local lastIslandScanAt = 0

    -- Bộ đệm vật lý thuyền + né đá ngầm / vòm đá (chống kẹt thuyền & chống mất máu thuyền 100%)
    local cachedBoatModel = nil
    local cachedBoatScanAt = 0
    local cachedBoatParts = {}
    local cachedBoatOrigCollide = setmetatable({}, { __mode = "k" })
    local cachedBoatOrigTouch = setmetatable({}, { __mode = "k" })
    local cachedBoatOrigBpForce = setmetatable({}, { __mode = "k" })
    local cachedBoatBodyPositions = {}
    local cachedBoatBodyGyros = {}
    local cachedBoatBodyVelocities = {}
    local lastStuckCheckAt = 0
    local lastStuckCheckPos = nil
    local unstuckLiftUntil = 0
    local dodgeSideSign = 1
    local smoothedHeadingDir = nil
    local smoothedBoatY = 21
    local lastDrivenBoat = nil
    local cachedBoatOrigSeatDisabled = setmetatable({}, { __mode = "k" })
    local ignoredBuggedSeaMobs = setmetatable({}, { __mode = "k" })
    local seaCombatTracker = { ref = nil, lastHp = 0, lastDropAt = 0, startedAt = 0 }
    local reboardAttempts = 0
    local cachedIslands = {
        mirage = nil, miragePos = nil,
        kitsune = nil, kitsunePos = nil,
        prehistoric = nil, prehistoricPos = nil,
        frozen = nil, frozenPos = nil,
        dungeon = nil, dungeonPos = nil,
    }
    local ignoredDungeonDrops = setmetatable({}, { __mode = "k" })
    local lastDungeonGateTryAt = 0

    local function setSeaStatus(msg)
        seaStatusText = tostring(msg or "")
        RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS = seaStatusText
    end

    local function notifyIslandOnce(key, title, msg)
        local now = os.clock()
        if (now - (notifiedIslands[key] or 0)) >= 120 then
            notifiedIslands[key] = now
            notify(title, msg, 9)
        end
    end

    local function getDangerTargetEntry()
        local sel = tostring(_G.SeaDangerLevel or "")
        for _, opt in ipairs(DANGER_OPTIONS) do
            if tostring(opt.Id) == sel or opt.Label == sel or sel:find("Danger " .. tostring(opt.Id), 1, true) then
                return opt
            end
        end
        return DANGER_OPTIONS[6]
    end

    local function getModelCenterPos(obj)
        if not obj then return nil end
        if obj:IsA("BasePart") then return obj.Position end
        if obj:IsA("Model") then
            local p = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
            if p then return p.Position end
            local okP, cf = pcall(function() return obj:GetPivot() end)
            if okP and cf then return cf.Position end
        end
        return nil
    end

    local function findLocationMarkerPos(keywords)
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local locs = origin and origin:FindFirstChild("Locations")
        if not locs then return nil end
        for _, child in ipairs(locs:GetChildren()) do
            local ln = string.lower(child.Name)
            for _, kw in ipairs(keywords) do
                if ln:find(kw, 1, true) then
                    local pos = getModelCenterPos(child)
                    if pos then return pos end
                end
            end
        end
        return nil
    end

    local function findMapIslandByNames(mapNames, locKeywords)
        local map = workspace:FindFirstChild("Map")
        local model = nil
        if map then
            for _, nm in ipairs(mapNames) do
                local m = map:FindFirstChild(nm)
                if m then
                    model = m
                    break
                end
            end
        end
        local pos = model and getModelCenterPos(model) or nil
        if not pos and locKeywords then
            pos = findLocationMarkerPos(locKeywords)
        end
        return model, pos
    end

    local function scanSpecialSeaIslands(force)
        local now = os.clock()
        if (not force) and (now - lastIslandScanAt) < 2.5 then
            return cachedIslands
        end
        lastIslandScanAt = now
        if WorldSea ~= 3 then
            cachedIslands.mirage, cachedIslands.miragePos = nil, nil
            cachedIslands.kitsune, cachedIslands.kitsunePos = nil, nil
            cachedIslands.prehistoric, cachedIslands.prehistoricPos = nil, nil
            cachedIslands.frozen, cachedIslands.frozenPos = nil, nil
            cachedIslands.dungeon, cachedIslands.dungeonPos = nil, nil
            return cachedIslands
        end

        cachedIslands.mirage, cachedIslands.miragePos = findMapIslandByNames(
            { "MysticIsland", "MirageIsland", "Mirage Island" },
            { "mirage", "mystic" }
        )
        cachedIslands.kitsune, cachedIslands.kitsunePos = findMapIslandByNames(
            { "KitsuneIsland", "Kitsune Island" },
            { "kitsune" }
        )
        cachedIslands.prehistoric, cachedIslands.prehistoricPos = findMapIslandByNames(
            { "PrehistoricIsland", "Prehistoric Island" },
            { "prehistoric", "volcano" }
        )
        cachedIslands.frozen, cachedIslands.frozenPos = findMapIslandByNames(
            { "FrozenDimension", "Frozen Dimension" },
            { "frozen dimension", "leviathan" }
        )
        cachedIslands.dungeon, cachedIslands.dungeonPos = findMapIslandByNames(
            { "SeaDungeon", "Sea Dungeon", "SeaLair", "Sea Lair", "DungeonLair", "DungeonIsland" },
            { "sea dungeon", "sea lair", "dungeon", "lair" }
        )

        if _G.EventNotifier ~= false then
            if cachedIslands.mirage or cachedIslands.miragePos then
                notifyIslandOnce("mirage", "🏝️ ĐẢO BÍ ẨN (MIRAGE ISLAND)!", "Phát hiện Đảo Bí Ẩn (Mirage Island) trên Biển 3! Có thể tìm Advanced Dealer, Rương & Blue Gear V4.")
            end
            if cachedIslands.kitsune or cachedIslands.kitsunePos then
                notifyIslandOnce("kitsune", "🦊 ĐẢO KITSUNE XUẤT HIỆN!", "Phát hiện Kitsune Island trên Biển 3! Nhanh tay thu thập Azure Embers đổi vật phẩm Kitsune.")
            end
            if cachedIslands.prehistoric or cachedIslands.prehistoricPos then
                notifyIslandOnce("prehistoric", "🌋 ĐẢO TIỀN SỬ (PREHISTORIC ISLAND)!", "Phát hiện Đảo Tiền Sử (Volcano Event) trên Biển 3! Bảo vệ di tích, bịt khe dung nham & nhặt Dragon Egg.")
            end
            if cachedIslands.frozen or cachedIslands.frozenPos then
                notifyIslandOnce("frozen", "❄️ ĐẢO BĂNG LEVIATHAN (FROZEN DIMENSION)!", "Phát hiện Frozen Dimension tại Danger 6 Biển 3!")
            end
            if cachedIslands.dungeon or cachedIslands.dungeonPos then
                notifyIslandOnce("dungeon", "🏰 HẦM NGỤC BIỂN — SEA DUNGEON (U31)!", "Phát hiện Sea Dungeon / Lair! Cày Fruit Shards Xanh Lá / Xanh Dương & Relics.")
            end
        end

        return cachedIslands
    end

    local function firePromptOrClickOn(inst)
        if not inst then return end
        local pFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
            or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
        local cFn = (type(fireclickdetector) == "function" and fireclickdetector)
            or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
        pcall(function()
            if inst:IsA("ProximityPrompt") and pFn then
                local oldH = inst.HoldDuration
                inst.HoldDuration = 0
                pFn(inst)
                inst.HoldDuration = oldH
            elseif inst:IsA("ClickDetector") and cFn then
                cFn(inst)
            else
                for _, d in ipairs(inst:GetDescendants()) do
                    if d:IsA("ProximityPrompt") and pFn then
                        local oldH = d.HoldDuration
                        d.HoldDuration = 0
                        pFn(d)
                        d.HoldDuration = oldH
                    elseif d:IsA("ClickDetector") and cFn then
                        cFn(d)
                    end
                end
            end
        end)
    end

    local function checkAliveSeaEntity(obj)
        if type(RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE) == "function" then
            return RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE(obj)
        end
        local hum = obj and obj:FindFirstChildOfClass("Humanoid")
        local hpVal = obj and obj:FindFirstChild("Health")
        if hpVal and (hpVal:IsA("NumberValue") or hpVal:IsA("IntValue")) then
            return (tonumber(hpVal.Value) or 0) > 0
        end
        return (hum and hum.Health > 0) == true
    end

    -- ====== QUÉT MỤC TIÊU BIỂN (SEA BEAST / TERRORSHARK / PIRANHA-SHARK / SHIP RAID / LEVIATHAN) ======
    local function findAliveSeaTarget()
        local char = Player.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local myPos = myRoot and myRoot.Position or nil

        -- 1. Terrorshark (ưu tiên cực cao khi bật AutoHuntTerrorshark)
        if _G.AutoHuntTerrorshark then
            local enemies = workspace:FindFirstChild("Enemies")
            if enemies then
                local bestTS, bestTSRoot, bestTSDist = nil, nil, 3500
                for _, mob in ipairs(enemies:GetChildren()) do
                    local ln = string.lower(mob.Name)
                    if ln:find("terrorshark", 1, true) or ln:find("terror shark", 1, true) then
                        local hum = mob:FindFirstChildOfClass("Humanoid")
                        local root = mob:FindFirstChild("HumanoidRootPart") or mob.PrimaryPart or mob:FindFirstChildWhichIsA("BasePart")
                        if hum and hum.Health > 0 and root then
                            local d = myPos and (root.Position - myPos).Magnitude or 0
                            if d < bestTSDist then
                                bestTSDist = d
                                bestTS = mob
                                bestTSRoot = root
                            end
                        end
                    end
                end
                if bestTS and bestTSRoot then
                    return "terrorshark", bestTS, bestTSRoot
                end
            end
        end

        -- 2. Sea Beast / Leviathan (workspace.SeaBeasts, workspace.Enemies & top-level workspace)
        if _G.AutoHuntSeaBeast or _G.AutoFarmSeaBeast or _G.AutoFrozenDimension then
            local sbFolder = workspace:FindFirstChild("SeaBeasts")
            local enemiesFolder = workspace:FindFirstChild("Enemies")
            local containers = {}
            if sbFolder then table.insert(containers, sbFolder) end
            if enemiesFolder then table.insert(containers, enemiesFolder) end
            table.insert(containers, workspace)

            local bestSB, bestRoot, bestDist = nil, nil, math.huge
            for _, cont in ipairs(containers) do
                for _, obj in ipairs(cont:GetChildren()) do
                    if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
                        local ln = string.lower(obj.Name)
                        local isSB = ln:find("seabeast", 1, true) or ln:find("sea beast", 1, true)
                        local isLev = _G.AutoFrozenDimension and ln:find("leviathan", 1, true)
                        if (isSB or isLev) and checkAliveSeaEntity(obj) then
                            local root = obj:FindFirstChild("HumanoidRootPart")
                                or obj:FindFirstChild("Hitbox")
                                or obj:FindFirstChild("RootPart")
                                or obj.PrimaryPart
                                or obj:FindFirstChildWhichIsA("BasePart")
                            if root then
                                local d = myPos and (root.Position - myPos).Magnitude or 0
                                if d < bestDist then
                                    bestDist = d
                                    bestSB = obj
                                    bestRoot = root
                                end
                            end
                        end
                    end
                end
            end
            if bestSB and bestRoot then
                return "seabeast", bestSB, bestRoot
            end
        end

        -- 3. Quái biển nhỏ (Piranha, Shark, Fish Crew, Haunted Crew, và mọi quái xuất hiện giữa đại dương — tránh cắn chìm thuyền)
        if _G.AutoHuntSeaMobs then
            local nowScan = os.clock()
            local inOpenOcean = myPos ~= nil and (
                (WorldSea == 3 and myPos.X < -18600)
                or (WorldSea == 2 and myPos.Z > 4600)
            )
            local bestM, bestR, bestD = nil, nil, math.huge
            for _, cont in ipairs({ workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("SeaEvents") }) do
                if cont then
                    for _, mob in ipairs(cont:GetChildren()) do
                        local ignoreUntil = ignoredBuggedSeaMobs[mob]
                        if mob:IsA("Model") and (not ignoreUntil or nowScan >= ignoreUntil) and not Players:GetPlayerFromCharacter(mob) then
                            local ln = string.lower(mob.Name)
                            local isTS = ln:find("terrorshark", 1, true) or ln:find("terror shark", 1, true)
                            local isSB = ln:find("seabeast", 1, true) or ln:find("sea beast", 1, true) or ln:find("leviathan", 1, true)
                            local isShip = false
                            for _, skw in ipairs(SHIP_RAID_KEYWORDS) do
                                if ln:find(skw, 1, true) then isShip = true; break end
                            end
                            if (not isTS) and (not isSB) and (not isShip) then
                                local hit = inOpenOcean
                                if not hit then
                                    for _, kw in ipairs(SEA_MOB_KEYWORDS) do
                                        if ln:find(kw, 1, true) then hit = true; break end
                                    end
                                end
                                if hit then
                                    local hum = mob:FindFirstChildOfClass("Humanoid")
                                    local root = mob:FindFirstChild("HumanoidRootPart")
                                        or mob:FindFirstChild("RootPart")
                                        or mob:FindFirstChild("Hitbox")
                                        or mob.PrimaryPart
                                        or mob:FindFirstChildWhichIsA("BasePart")
                                    if hum and hum.Health > 0 and root then
                                        local d = myPos and (root.Position - myPos).Magnitude or 0
                                        if d <= 1500 and d < bestD then
                                            bestD = d
                                            bestM = mob
                                            bestR = root
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
            if bestM and bestR then
                return "seamob", bestM, bestR
            end
        end

        -- 4. Tàu Hải Tặc Biển / Tàu Ma (Pirate Brigade / Grand Brigade / Ghost Ship / FishBoat)
        -- Lưu ý: Tàu địch NPC vẫn có ObjectValue "Owner" với Owner.Value == nil, nên chỉ bỏ qua khi Owner.Value khác nil/rỗng!
        if _G.AutoHuntShipRaid then
            local bestShip, bestShipRoot, bestShipDist = nil, nil, 3500
            for _, cont in ipairs({ workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("Boats") }) do
                if cont then
                    for _, ship in ipairs(cont:GetChildren()) do
                        if ship:IsA("Model") then
                            local owner = ship:FindFirstChild("Owner")
                            local isPlayerOwned = owner and (
                                (owner:IsA("ObjectValue") and owner.Value ~= nil)
                                or (owner:IsA("StringValue") and owner.Value ~= "")
                            )
                            if not isPlayerOwned then
                                local ln = string.lower(ship.Name)
                                local matched = false
                                for _, kw in ipairs(SHIP_RAID_KEYWORDS) do
                                    if ln:find(kw, 1, true) then matched = true; break end
                                end
                                if matched and checkAliveSeaEntity(ship) then
                                    local root = ship:FindFirstChild("HumanoidRootPart") or ship:FindFirstChild("Engine") or ship.PrimaryPart or ship:FindFirstChildWhichIsA("BasePart")
                                    if root then
                                        local d = myPos and (root.Position - myPos).Magnitude or 0
                                        if d < bestShipDist then
                                            bestShipDist = d
                                            bestShip = ship
                                            bestShipRoot = root
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
            if bestShip and bestShipRoot then
                return "ship", bestShip, bestShipRoot
            end
        end

        return nil, nil, nil
    end

    -- ====== QUẢN LÝ THUYỀN & LÁI THUYỀN RA VÙNG DANGER 1–6 ======
    local function isAliveBoatModel(m)
        if not m or not m.Parent then return false end
        local hp = m:FindFirstChild("Health")
        local bHum = m:FindFirstChildOfClass("Humanoid")
        return (not hp or (tonumber(hp.Value) or 0) > 0) and (not bHum or bHum.Health > 0)
    end

    local function findMyBoat()
        local boats = workspace:FindFirstChild("Boats")
        if not boats then return nil, nil end
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        -- CHỈ nhận ghế lái chính VehicleSeat và đi ngược lên đúng Model tàu gốc trực thuộc workspace.Boats (TUYỆT ĐỐI KHÔNG nhận nhầm ghế Đại Bác Cannon.Seat!)
        if hum and hum.SeatPart and hum.SeatPart:IsDescendantOf(boats) then
            local topBoat = hum.SeatPart
            while topBoat.Parent and topBoat.Parent ~= boats do
                topBoat = topBoat.Parent
            end
            if topBoat:IsA("Model") and isAliveBoatModel(topBoat) then
                local vSeat = hum.SeatPart:IsA("VehicleSeat") and hum.SeatPart or topBoat:FindFirstChildWhichIsA("VehicleSeat", true)
                if vSeat then
                    lastDrivenBoat = topBoat
                    return topBoat, vSeat
                end
            end
        end
        for _, boat in ipairs(boats:GetChildren()) do
            if boat:IsA("Model") then
                local owner = boat:FindFirstChild("Owner")
                local isMine = false
                if owner then
                    if owner:IsA("ObjectValue") and owner.Value == Player then isMine = true end
                    if owner:IsA("StringValue") and (owner.Value == Player.Name or owner.Value == tostring(Player.UserId)) then isMine = true end
                end
                if isMine and isAliveBoatModel(boat) then
                    local seat = boat:FindFirstChildWhichIsA("VehicleSeat", true)
                    if seat then
                        lastDrivenBoat = boat
                        return boat, seat
                    end
                end
            end
        end
        -- Dự phòng: nếu vừa nhảy khỏi thuyền đi ké / thuyền chưa gắn Owner để đánh cá mập, lên lại đúng thuyền đó!
        if lastDrivenBoat and lastDrivenBoat.Parent == boats and isAliveBoatModel(lastDrivenBoat) then
            local seat = lastDrivenBoat:FindFirstChildWhichIsA("VehicleSeat", true)
            if seat and (not seat.Occupant or seat.Occupant == hum) then
                return lastDrivenBoat, seat
            end
        end
        return nil, nil
    end

    local function findBoatDealerPos()
        local fallback = (WorldSea == 3) and TIKI_BOAT_DEALER_POS or SEA2_BOAT_DEALER_POS
        local npcs = workspace:FindFirstChild("NPCs")
        if npcs then
            local bestPos, bestDist = nil, 2500
            for _, npc in ipairs(npcs:GetChildren()) do
                local ln = string.lower(npc.Name)
                if ln:find("boat dealer", 1, true) then
                    local p = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart", true)
                    if p then
                        local d = (p.Position - fallback).Magnitude
                        if d < bestDist then
                            bestDist = d
                            bestPos = p.Position
                        end
                    end
                end
            end
            if bestPos then return bestPos end
        end
        return fallback
    end

    local function spawnNewBoatAtDock(forceNow)
        local now = os.clock()
        if (not forceNow) and (now - lastBuyBoatAt) < 8.0 then return false end
        local dealerPos = findBoatDealerPos()
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end

        if (hrp.Position - dealerPos).Magnitude > 35 then
            setSeaStatus(string.format("🚤 Đang bay tới bến thuyền (%s) mua thuyền %s...", WorldSea == 3 and "Tiki Outpost" or "Biển 2", tostring(_G.SelectedBoatName or "Guardian")))
            toTarget(CFrame.new(dealerPos + Vector3.new(0, 4, 4)))
            return false
        end

        stopFarmMovement()
        lastBuyBoatAt = os.clock()
        local chosen = tostring(_G.SelectedBoatName or "Guardian")
        local tryList = { chosen }
        for _, fb in ipairs(BOAT_FALLBACK_CHAIN) do
            if fb ~= chosen then table.insert(tryList, fb) end
        end

        for _, bName in ipairs(tryList) do
            safeCommF("BuyBoat", bName)
            task.wait(0.45)
            local b = findMyBoat()
            if b then
                setSeaStatus("🚤 Đã triệu hồi thuyền: " .. tostring(b.Name))
                return true
            end
        end
        setSeaStatus("⚠️ Chưa triệu hồi được thuyền tại bến (kiểm tra Beli hoặc đổi loại thuyền khác trong Menu).")
        return false
    end

    local function refreshBoatPhysicsCache(boat, seat)
        local now = os.clock()
        if boat == cachedBoatModel and (now - cachedBoatScanAt) < 1.5 and #cachedBoatParts > 0 then
            return
        end
        cachedBoatModel = boat
        cachedBoatScanAt = now
        table.clear(cachedBoatParts)
        table.clear(cachedBoatBodyPositions)
        table.clear(cachedBoatBodyGyros)
        table.clear(cachedBoatBodyVelocities)
        if not boat then return end

        for _, desc in ipairs(boat:GetDescendants()) do
            if desc:IsA("BasePart") then
                table.insert(cachedBoatParts, desc)
                if cachedBoatOrigCollide[desc] == nil then
                    cachedBoatOrigCollide[desc] = desc.CanCollide
                end
                if cachedBoatOrigTouch[desc] == nil then
                    cachedBoatOrigTouch[desc] = desc.CanTouch
                end
                -- Vô hiệu hóa toàn bộ ghế Đại Bác / ghế phụ (Seat thường, KHÔNG phải VehicleSeat) để nhân vật không bao giờ bị hút ngồi nhầm vào pháo trên boong tàu!
                if desc:IsA("Seat") and desc ~= seat then
                    if cachedBoatOrigSeatDisabled[desc] == nil then
                        cachedBoatOrigSeatDisabled[desc] = desc.Disabled
                    end
                    pcall(function()
                        desc.Disabled = true
                        desc.CanTouch = false
                    end)
                end
            elseif desc:IsA("BodyPosition") then
                table.insert(cachedBoatBodyPositions, desc)
                if cachedBoatOrigBpForce[desc] == nil then
                    cachedBoatOrigBpForce[desc] = desc.MaxForce
                end
            elseif desc:IsA("BodyGyro") then
                table.insert(cachedBoatBodyGyros, desc)
            elseif desc:IsA("BodyVelocity") then
                table.insert(cachedBoatBodyVelocities, desc)
            end
        end
    end

    local function restoreBoatPhysics()
        for part, origCol in pairs(cachedBoatOrigCollide) do
            if part and part.Parent then
                pcall(function() part.CanCollide = origCol end)
            end
        end
        for part, origTouch in pairs(cachedBoatOrigTouch) do
            if part and part.Parent then
                pcall(function() part.CanTouch = origTouch end)
            end
        end
        for bp, origForce in pairs(cachedBoatOrigBpForce) do
            if bp and bp.Parent then
                pcall(function() bp.MaxForce = origForce end)
            end
        end
        for s, origDis in pairs(cachedBoatOrigSeatDisabled) do
            if s and s.Parent then
                pcall(function() s.Disabled = origDis end)
            end
        end
        cachedBoatModel = nil
        table.clear(cachedBoatParts)
        table.clear(cachedBoatBodyPositions)
        table.clear(cachedBoatBodyGyros)
        table.clear(cachedBoatBodyVelocities)
        lastStuckCheckPos = nil
        smoothedHeadingDir = nil
    end
    SeaHunt.RestoreBoatPhysics = restoreBoatPhysics

    local DODGE_ANGLES_DEG = { 0, 28, -28, 55, -55, 85, -85 }

    local function rotateFlatDir(dirXZ, deg)
        local rad = math.rad(deg)
        local c, s = math.cos(rad), math.sin(rad)
        return Vector3.new(dirXZ.X * c - dirXZ.Z * s, 0, dirXZ.X * s + dirXZ.Z * c)
    end

    local function buildSeaObstacleRayParams(boat)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.IgnoreWater = true
        local exclude = { boat }
        if Player.Character then table.insert(exclude, Player.Character) end
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then table.insert(exclude, enemies) end
        local sb = workspace:FindFirstChild("SeaBeasts")
        if sb then table.insert(exclude, sb) end
        local boats = workspace:FindFirstChild("Boats")
        if boats then table.insert(exclude, boats) end
        params.FilterDescendantsInstances = exclude
        return params
    end

    local function chooseObstacleFreeHeading(boat, curPos, desiredDirXZ)
        local params = buildSeaObstacleRayParams(boat)
        local probeDist = 210
        local bestDir = desiredDirXZ
        local bestClearance = -1
        local frontHitDist = probeDist + 1

        for idx, baseDeg in ipairs(DODGE_ANGLES_DEG) do
            local deg = (idx == 1) and 0 or (baseDeg * dodgeSideSign)
            local candDir = rotateFlatDir(desiredDirXZ, deg)
            local hitLow = Workspace:Raycast(Vector3.new(curPos.X, 22, curPos.Z), candDir * probeDist, params)
            local hitMid = Workspace:Raycast(Vector3.new(curPos.X, 42, curPos.Z), candDir * probeDist, params)

            local dLow = hitLow and (hitLow.Position - Vector3.new(curPos.X, 22, curPos.Z)).Magnitude or (probeDist + 1)
            local dMid = hitMid and (hitMid.Position - Vector3.new(curPos.X, 42, curPos.Z)).Magnitude or (probeDist + 1)
            local clearance = math.min(dLow, dMid)

            if idx == 1 then
                frontHitDist = clearance
                if clearance > probeDist then
                    return desiredDirXZ, false, 21
                end
            end

            -- Ưu tiên hướng trống trải nhất và ít lệch góc nhất
            local anglePenalty = math.abs(deg) * 0.45
            local score = clearance - anglePenalty
            if score > bestClearance then
                bestClearance = score
                bestDir = candDir
            end
        end

        -- Kiểm tra xem bên dưới/trước mũi thuyền gần (<= 85 studs) có vòm đá/đá ngầm chắn không để nâng nhẹ độ cao lướt qua
        local needLift = frontHitDist < 90
        local rockUnder = Workspace:Raycast(Vector3.new(curPos.X, 110, curPos.Z), Vector3.new(0, -98, 0), params)
        local targetY = 21
        if os.clock() < unstuckLiftUntil then
            targetY = 76
        elseif rockUnder then
            targetY = math.clamp(rockUnder.Position.Y + 18, 26, 82)
        elseif needLift then
            targetY = 64
        end
        return bestDir, true, targetY
    end

    local function steerBoatToPos(boat, seat, goalPos)
        if not boat or not seat or not boat.Parent or not seat.Parent then return end
        refreshBoatPhysicsCache(boat, seat)

        -- Tắt va chạm vật lý & sát thương va đá trên thân thuyền (giữ nguyên CanTouch trên ghế lái VehicleSeat)
        for _, p in ipairs(cachedBoatParts) do
            if p and p.Parent then
                if p.CanCollide then p.CanCollide = false end
                if p ~= seat and p.CanTouch then p.CanTouch = false end
            end
        end

        local speed = math.clamp(tonumber(_G.SeaBoatSpeed) or 220, 80, 350)
        local curSeatCF = seat.CFrame
        local curPos = curSeatCF.Position
        local flatDelta = Vector3.new(goalPos.X - curPos.X, 0, goalPos.Z - curPos.Z)
        local flatDist = flatDelta.Magnitude
        if flatDist <= 18 then return end

        local now = os.clock()
        local desiredDir = flatDelta.Unit

        -- Bộ giám sát chống kẹt tự động: nếu sau 1.4s thuyền dịch chuyển < 26 studs -> tự lách ngang + nâng cao vượt chướng ngại ngay!
        if not lastStuckCheckPos then
            lastStuckCheckPos = Vector3.new(curPos.X, 0, curPos.Z)
            lastStuckCheckAt = now
        elseif (now - lastStuckCheckAt) >= 1.4 then
            local moved2D = (Vector3.new(curPos.X, 0, curPos.Z) - lastStuckCheckPos).Magnitude
            lastStuckCheckPos = Vector3.new(curPos.X, 0, curPos.Z)
            lastStuckCheckAt = now
            if moved2D < 26 and flatDist > 45 then
                dodgeSideSign = -dodgeSideSign
                unstuckLiftUntil = now + 2.4
                smoothedBoatY = math.max(smoothedBoatY, 68)
            end
        end

        local steerDir, avoidingRock, desiredY = chooseObstacleFreeHeading(boat, curPos, desiredDir)
        if smoothedHeadingDir then
            local blended = smoothedHeadingDir:Lerp(steerDir, avoidingRock and 0.45 or 0.30)
            if blended.Magnitude > 0.01 then
                steerDir = blended.Unit
            end
        end
        smoothedHeadingDir = steerDir
        smoothedBoatY = smoothedBoatY + (desiredY - smoothedBoatY) * (desiredY > smoothedBoatY and 0.38 or 0.18)

        local stepXZ = math.min(flatDist, speed * 0.08)
        local nextPos = Vector3.new(
            curPos.X + steerDir.X * stepXZ,
            smoothedBoatY,
            curPos.Z + steerDir.Z * stepXZ
        )

        pcall(function()
            local lookGoal = nextPos + steerDir * 25
            local nextSeatCF = CFrame.lookAt(nextPos, lookGoal)

            -- Dịch chuyển toàn khối Model thuyền theo đúng ma trận lệch của ghế lái (hoạt động chuẩn kể cả khi boat.PrimaryPart == nil!)
            local modelPivot = boat:GetPivot()
            local seatToPivot = curSeatCF:Inverse() * modelPivot
            local nextPivotCF = nextSeatCF * seatToPivot
            boat:PivotTo(nextPivotCF)

            -- Đồng bộ toàn bộ BodyPosition / BodyGyro / BodyVelocity bên trong thuyền để không kéo ngược thuyền vào đá!
            for _, bp in ipairs(cachedBoatBodyPositions) do
                if bp and bp.Parent then
                    bp.Position = nextPos
                    if smoothedBoatY > 26 then
                        bp.MaxForce = Vector3.zero
                    elseif cachedBoatOrigBpForce[bp] then
                        bp.MaxForce = cachedBoatOrigBpForce[bp]
                    end
                end
            end
            for _, bg in ipairs(cachedBoatBodyGyros) do
                if bg and bg.Parent then
                    bg.CFrame = nextSeatCF
                end
            end
            for _, bv in ipairs(cachedBoatBodyVelocities) do
                if bv and bv.Parent then
                    bv.Velocity = Vector3.zero
                end
            end
            for _, p in ipairs(cachedBoatParts) do
                if p and p.Parent then
                    p.AssemblyLinearVelocity = Vector3.zero
                    p.AssemblyAngularVelocity = Vector3.zero
                end
            end
        end)
    end

    local function unseatFromBoatIfNeeded()
        lastStuckCheckPos = nil
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hum and (hum.Sit or hum.SeatPart ~= nil) then
            pcall(function()
                local sp = hum.SeatPart
                local sw = sp and sp:FindFirstChild("SeatWeld")
                if sw then sw:Destroy() end
                hum.Sit = false
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                if hrp then
                    hrp.CFrame = hrp.CFrame + Vector3.new(0, 22, 0)
                end
            end)
            task.wait(0.08)
        end
    end

    -- ====== XỬ LÝ 4 ĐẢO BIỂN ĐẶC BIỆT UPDATE 30 ======
    local function stepMirageIsland(mirageModel, miragePos)
        unseatFromBoatIfNeeded()
        if not mirageModel and miragePos then
            setSeaStatus("🏝️ Phát hiện Đảo Bí Ẩn (Mirage Island)! Đang bay tới tải đảo...")
            toTarget(CFrame.new(miragePos + Vector3.new(0, 180, 0)), function()
                local isl = scanSpecialSeaIslands(true)
                return (not _G.AutoMirageIsland) or (isl.mirage ~= nil)
            end)
            return
        end

        -- 1. Nếu bật nhặt rương Mirage -> quét và nhặt sạch Rương Fragment/Beli trên đảo Mirage!
        if _G.AutoMirageChest and mirageModel then
            local mCenter = getModelCenterPos(mirageModel) or miragePos
            local bestChest, bestDist = nil, math.huge
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            local function checkChest(obj)
                local part = nil
                if obj:IsA("BasePart") and string.lower(obj.Name):find("chest", 1, true) then
                    part = obj
                elseif obj:IsA("Model") and string.lower(obj.Name):find("chest", 1, true) then
                    part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                end
                if part and part.Parent and not ignoredMirageChests[part] then
                    if not mCenter or (part.Position - mCenter).Magnitude <= 1400 then
                        local d = hrp and (part.Position - hrp.Position).Magnitude or 0
                        if d < bestDist then
                            bestDist = d
                            bestChest = part
                        end
                    end
                end
            end
            local chestFolder = workspace:FindFirstChild("ChestModels")
            if chestFolder then
                for _, c in ipairs(chestFolder:GetChildren()) do checkChest(c) end
            end
            for _, c in ipairs(mirageModel:GetDescendants()) do
                if c:IsA("BasePart") and string.lower(c.Name):find("chest", 1, true) then
                    checkChest(c)
                end
            end
            if bestChest then
                setSeaStatus(string.format("🏝️ Đảo Bí Ẩn (Mirage) • Đang nhặt Rương (%dm)...", math.floor(bestDist)))
                toTarget(CFrame.new(bestChest.Position + Vector3.new(0, 3, 0)))
                local ch = Player.Character
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                if r and firetouchinterest and bestChest.Parent
                    and not bestChest:IsDescendantOf(ch)
                    and bestChest:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                    pcall(function()
                        firetouchinterest(r, bestChest, 0)
                        task.wait(0.08)
                        if bestChest.Parent and r.Parent and bestChest:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                            firetouchinterest(r, bestChest, 1)
                        end
                    end)
                end
                task.wait(0.25)
                if bestChest.Parent then ignoredMirageChests[bestChest] = true end
                return
            end
        end

        -- 2. Tìm Advanced Fruit Dealer trên Mirage Island & báo Stock
        local advDealerPos = nil
        local npcs = workspace:FindFirstChild("NPCs")
        if npcs then
            for _, npc in ipairs(npcs:GetChildren()) do
                if string.lower(npc.Name):find("advanced", 1, true) then
                    local p = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart", true)
                    if p then advDealerPos = p.Position; break end
                end
            end
        end
        local anchor = advDealerPos or (miragePos and (miragePos + Vector3.new(0, 120, 0)))
        if anchor then
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - anchor).Magnitude > 30 then
                setSeaStatus(advDealerPos and "🏝️ Đảo Bí Ẩn (Mirage) • Đang bay tới Advanced Fruit Dealer..." or "🏝️ Đang giữ vị trí trên Đảo Bí Ẩn (Mirage Island)...")
                toTarget(CFrame.new(anchor + Vector3.new(0, 6, 0)))
            else
                holdWaitHover(anchor + Vector3.new(0, 6, 0))
                setSeaStatus(advDealerPos and "🏝️ Đã tới Advanced Fruit Dealer trên Mirage! (Mở Tab 05 để xem/mua Stock Mirage)" or "🏝️ Đang đứng trên Đảo Bí Ẩn (Mirage Island) — đã dọn Rương.")
            end
        end
    end

    local function stepKitsuneIsland(kitModel, kitPos)
        unseatFromBoatIfNeeded()
        if not kitModel and kitPos then
            setSeaStatus("🦊 Phát hiện Đảo Kitsune! Đang bay tới đảo...")
            toTarget(CFrame.new(kitPos + Vector3.new(0, 140, 0)), function()
                local isl = scanSpecialSeaIslands(true)
                return (not _G.AutoKitsuneIsland) or (isl.kitsune ~= nil)
            end)
            return
        end

        -- 1. Tìm Azure Embers đang bay quanh Đảo Kitsune
        local emberPart, bestDist = nil, math.huge
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local function scanForEmbers(container)
            if not container then return end
            for _, obj in ipairs(container:GetChildren()) do
                local ln = string.lower(obj.Name)
                if ln:find("ember", 1, true) or ln:find("azure", 1, true) then
                    local p = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                    if p and p.Parent then
                        local d = hrp and (p.Position - hrp.Position).Magnitude or 0
                        if d < bestDist then
                            bestDist = d
                            emberPart = p
                        end
                    end
                end
            end
        end
        scanForEmbers(workspace)
        scanForEmbers(workspace:FindFirstChild("Effects"))
        if kitModel then scanForEmbers(kitModel) end

        if emberPart then
            setSeaStatus(string.format("🦊 Đảo Kitsune • Đang bay gom Azure Ember (%dm)...", math.floor(bestDist)))
            toTarget(CFrame.new(emberPart.Position))
            local r = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if r and firetouchinterest and emberPart.Parent
                and emberPart:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                pcall(function()
                    firetouchinterest(r, emberPart, 0)
                    task.wait(0.06)
                    if emberPart.Parent and r.Parent and emberPart:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                        firetouchinterest(r, emberPart, 1)
                    end
                end)
            end
            return
        end

        -- 2. Chưa có Ember -> tới Kitsune Shrine kích hoạt sự kiện / đổi Azure Embers
        local shrinePart = nil
        if kitModel then
            local shrine = kitModel:FindFirstChild("ShrineActive", true) or kitModel:FindFirstChild("KitsuneStatue", true)
            if shrine then
                shrinePart = shrine:IsA("BasePart") and shrine or shrine:FindFirstChildWhichIsA("BasePart", true)
            end
        end
        local shrinePos = (shrinePart and shrinePart.Position) or kitPos
        if shrinePos then
            if hrp and (hrp.Position - shrinePos).Magnitude > 22 then
                setSeaStatus("🦊 Đảo Kitsune • Đang tới Đền Kitsune (Kitsune Shrine)...")
                toTarget(CFrame.new(shrinePos + Vector3.new(0, 6, 4)))
            else
                holdWaitHover(shrinePos + Vector3.new(0, 6, 4))
                if shrinePart then firePromptOrClickOn(shrinePart.Parent or shrinePart) end
                setSeaStatus("🦊 Đảo Kitsune • Đang đứng tại Kitsune Shrine chờ/đổi Azure Embers...")
            end
        end
    end

    local function stepPrehistoricIsland(preModel, prePos)
        unseatFromBoatIfNeeded()
        if not preModel and prePos then
            setSeaStatus("🌋 Phát hiện Đảo Tiền Sử (Prehistoric Island)! Đang bay tới...")
            toTarget(CFrame.new(prePos + Vector3.new(0, 150, 0)), function()
                local isl = scanSpecialSeaIslands(true)
                return (not _G.AutoPrehistoricIsland) or (isl.prehistoric ~= nil)
            end)
            return
        end

        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local core = preModel and (preModel:FindFirstChild("Core") or preModel) or nil

        -- 1. Nhặt Dragon Egg / Dinosaur Bone ngay khi xuất hiện (phần thưởng cuối Volcano Event!)
        if core then
            for _, desc in ipairs(core:GetDescendants()) do
                local ln = string.lower(desc.Name)
                if ln:find("dragonegg", 1, true) or ln:find("dragon egg", 1, true) or ln:find("dinobone", 1, true) or ln:find("dinosaur", 1, true) then
                    local p = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
                    if p and p.Parent and p.Transparency < 0.95 then
                        setSeaStatus("🥚 Đảo Tiền Sử • Phát hiện Trứng Rồng / Xương Khủng Long! Đang nhặt ngay...")
                        toTarget(CFrame.new(p.Position + Vector3.new(0, 3, 0)))
                        firePromptOrClickOn(desc)
                        if hrp and firetouchinterest and p.Parent
                            and p:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                            pcall(function()
                                firetouchinterest(hrp, p, 0)
                                task.wait(0.08)
                                if p.Parent and hrp.Parent and p:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                                    firetouchinterest(hrp, p, 1)
                                end
                            end)
                        end
                        return
                    end
                end
            end
        end

        -- 2. Bịt khe dung nham (LavaCrack) để giảm áp suất Núi lửa (Volcano Pressure)
        if core then
            local cracksFolder = core:FindFirstChild("LavaCracks", true) or core:FindFirstChild("Cracks", true)
            if cracksFolder then
                for _, crack in ipairs(cracksFolder:GetChildren()) do
                    local pp = crack:FindFirstChildWhichIsA("ProximityPrompt", true)
                    local hpVal = crack:FindFirstChild("Health") or crack:FindFirstChild("HP")
                    local activeCrack = (pp and pp.Enabled) or (hpVal and tonumber(hpVal.Value) and tonumber(hpVal.Value) > 0)
                    if activeCrack then
                        local p = crack:IsA("BasePart") and crack or crack:FindFirstChildWhichIsA("BasePart", true)
                        if p then
                            setSeaStatus("🌋 Đảo Tiền Sử • Đang bịt khe dung nham hạ áp suất Núi lửa...")
                            toTarget(CFrame.new(p.Position + Vector3.new(0, 4, 0)))
                            firePromptOrClickOn(crack)
                            attack()
                            return
                        end
                    end
                end
            end
        end

        -- 3. Diệt Lava Golem bảo vệ Di tích (Ancient Relic)
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                local ln = string.lower(mob.Name)
                if ln:find("lava golem", 1, true) or ln:find("golem", 1, true) then
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    local mRoot = mob:FindFirstChild("HumanoidRootPart")
                    if hum and hum.Health > 0 and mRoot then
                        setSeaStatus("🌋 Đảo Tiền Sử • Đang diệt Lava Golem bảo vệ Di tích...")
                        engageTarget(mob, mob.Name, _G.SelectWeapon)
                        return
                    end
                end
            end
        end

        -- 4. Kích hoạt Volcano Skull / Ancient Relic để khởi động sự kiện
        local relicPart = nil
        if core then
            local skull = core:FindFirstChild("VolcanoSkull", true) or core:FindFirstChild("AncientRelic", true) or core:FindFirstChild("Relic", true)
            if skull then
                relicPart = skull:IsA("BasePart") and skull or skull:FindFirstChildWhichIsA("BasePart", true)
            end
        end
        local anchor = (relicPart and relicPart.Position) or prePos
        if anchor then
            if hrp and (hrp.Position - anchor).Magnitude > 22 then
                setSeaStatus("🌋 Đảo Tiền Sử • Đang bay tới Di tích Núi lửa (Ancient Relic)...")
                toTarget(CFrame.new(anchor + Vector3.new(0, 8, 4)))
            else
                holdWaitHover(anchor + Vector3.new(0, 8, 4))
                if relicPart then firePromptOrClickOn(relicPart.Parent or relicPart) end
                setSeaStatus("🌋 Đảo Tiền Sử • Đang giữ vị trí bảo vệ Di tích & chờ khe dung nham / Lava Golem...")
            end
        end
    end

    -- ====== SEA DUNGEON / LAIR (UPDATE 31 — FRUIT SHARDS XANH LÁ / XANH DƯƠNG / PRISMATIC & RELICS) ======
    local DUNGEON_BOSS_NAMES = { "ancient beast", "kitsune lord", "gas knight", "zero", "lucien", "mirror" }

    local function findAliveDungeonMob(refPos, maxDist)
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies or not refPos then return nil, false end
        local pNameLow = string.lower(Player.Name)
        local bestMob, bestDist, bestIsBoss = nil, maxDist or 1200, false
        for _, mob in ipairs(enemies:GetChildren()) do
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local mRoot = mob:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and mRoot then
                local d = (mRoot.Position - refPos).Magnitude
                if d <= (maxDist or 1200) then
                    local ln = string.lower(mob.Name)
                    local isBoss = ln:find(pNameLow, 1, true) ~= nil
                    if not isBoss then
                        for _, bkw in ipairs(DUNGEON_BOSS_NAMES) do
                            if ln:find(bkw, 1, true) then isBoss = true; break end
                        end
                    end
                    if isBoss or (not bestIsBoss and d < bestDist) then
                        if isBoss and not bestIsBoss then
                            bestDist = d
                            bestMob = mob
                            bestIsBoss = true
                        elseif (isBoss == bestIsBoss) and d < bestDist then
                            bestDist = d
                            bestMob = mob
                        end
                    end
                end
            end
        end
        return bestMob, bestIsBoss
    end

    local function findLiveDungeonBossAnywhere(hrp)
        if not hrp then return nil end
        local mob, isBoss = findAliveDungeonMob(hrp.Position, 1600)
        return isBoss and mob or nil
    end

    local function stepSeaDungeon(dungeonModel, dungeonPos)
        unseatFromBoatIfNeeded()
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local activeMob = findLiveDungeonBossAnywhere(hrp)
        if (not dungeonModel) and dungeonPos and not activeMob then
            setSeaStatus("🏰 Phát hiện Sea Dungeon / Lair (U31)! Đang bay tới tải hầm ngục...")
            toTarget(CFrame.new(dungeonPos + Vector3.new(0, 120, 0)), function()
                local isl = scanSpecialSeaIslands(true)
                return (not _G.AutoSeaDungeon) or (isl.dungeon ~= nil) or (findLiveDungeonBossAnywhere(hrp) ~= nil)
            end)
            return
        end

        local arenaRef = dungeonModel
        local centerPos = dungeonPos or (activeMob and activeMob:FindFirstChild("HumanoidRootPart") and activeMob.HumanoidRootPart.Position) or hrp.Position

        -- 1. Nhặt Fruit Shards / Relics / Chest rơi sau khi dọn ải hoặc hạ Boss Dungeon
        if arenaRef then
            for _, desc in ipairs(arenaRef:GetDescendants()) do
                if (desc:IsA("BasePart") or desc:IsA("Model")) and not ignoredDungeonDrops[desc] then
                    local ln = string.lower(desc.Name)
                    if ln:find("shard", 1, true) or ln:find("relic", 1, true) or ln:find("chest", 1, true) then
                        local bp = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
                        if bp and bp.Transparency < 0.95 and (bp.Position - hrp.Position).Magnitude <= 1400 then
                            local hasPickup = desc:FindFirstChildOfClass("TouchTransmitter")
                                or desc:FindFirstChildWhichIsA("TouchTransmitter", true)
                                or desc:FindFirstChildWhichIsA("ProximityPrompt", true)
                                or desc:FindFirstChildWhichIsA("ClickDetector", true)
                            if hasPickup then
                                setSeaStatus("💎 Sea Dungeon • Đang nhặt Fruit Shard / Relic (" .. tostring(desc.Name) .. ")...")
                                toTarget(CFrame.new(bp.Position + Vector3.new(0, 3, 0)))
                                firePromptOrClickOn(desc)
                                if firetouchinterest and bp.Parent and bp:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                                    pcall(function()
                                        firetouchinterest(hrp, bp, 0)
                                        task.wait(0.06)
                                        if bp.Parent and hrp.Parent then firetouchinterest(hrp, bp, 1) end
                                    end)
                                end
                                task.wait(0.25)
                                if desc.Parent then ignoredDungeonDrops[desc] = true end
                                return
                            end
                        end
                    end
                end
            end

            -- 2. Phá Shrine (Kitsune Lord) hoặc Gas Conduit (Gas Knight) để ngăn Boss hồi máu / bất tử!
            for _, desc in ipairs(arenaRef:GetDescendants()) do
                if desc:IsA("Model") or desc:IsA("BasePart") then
                    local ln = string.lower(desc.Name)
                    if ln:find("shrine", 1, true) or ln:find("conduit", 1, true) or ln:find("pipe", 1, true) then
                        local dHum = desc:FindFirstChildOfClass("Humanoid")
                        local dHp = desc:FindFirstChild("Health") or desc:FindFirstChild("HP")
                        local isDestroyable = (dHum and dHum.Health > 0) or (dHp and tonumber(dHp.Value) and tonumber(dHp.Value) > 0)
                        if isDestroyable then
                            local bp = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
                            if bp then
                                setSeaStatus("⛩️ Sea Dungeon • Đang phá " .. tostring(desc.Name) .. " (chặn hồi máu Boss)...")
                                RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
                                engageTarget(desc, desc.Name, _G.SelectWeapon, false)
                                return
                            end
                        end
                    end
                end
            end
        end

        -- 3. Chiến đấu với Quái / Boss Gương / Boss chính (Lucien · Kitsune Lord · Gas Knight · Zero · Ancient Beast)
        local mob, isBoss = findAliveDungeonMob(centerPos, 1500)
        if not mob then
            mob, isBoss = findAliveDungeonMob(hrp.Position, 1500)
        end
        if mob then
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
            setSeaStatus((isBoss and "👑 Sea Dungeon Boss: " or "⚔️ Sea Dungeon: ") .. "Đang hạ " .. tostring(mob.Name) .. "...")
            engageTarget(mob, mob.Name, _G.SelectWeapon, isBoss)
            return
        end

        -- 4. Tìm Cổng vào / Cửa Mirror Dungeon (bật mẹo tháo Kiếm & Súng trước khi chạm cổng gọi Bản Sao Gương!)
        if arenaRef then
            local now = os.clock()
            for _, desc in ipairs(arenaRef:GetDescendants()) do
                if desc:IsA("BasePart") or desc:IsA("Model") then
                    local ln = string.lower(desc.Name)
                    if ln:find("gate", 1, true) or ln:find("door", 1, true) or ln:find("portal", 1, true) or ln:find("mirror", 1, true) or ln:find("entrance", 1, true) then
                        local hasTrig = desc:FindFirstChildOfClass("TouchTransmitter")
                            or desc:FindFirstChildWhichIsA("TouchTransmitter", true)
                            or desc:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if hasTrig then
                            local bp = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
                            if bp and bp.Transparency < 0.98 and (now - lastDungeonGateTryAt) >= 4.0 then
                                if _G.DungeonUnequipForMirror ~= false then
                                    setSeaStatus("🪞 Sea Dungeon • Đang tháo Kiếm/Súng trước cổng Mirror & kích hoạt ải...")
                                    RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 3.5
                                    local h = char:FindFirstChildOfClass("Humanoid")
                                    if h then pcall(function() h:UnequipTools() end) end
                                else
                                    setSeaStatus("🏰 Sea Dungeon • Đang vào cổng hầm ngục...")
                                end
                                toTarget(CFrame.new(bp.Position + Vector3.new(0, 2.5, 0)))
                                lastDungeonGateTryAt = os.clock()
                                firePromptOrClickOn(desc)
                                if firetouchinterest and bp.Parent and bp:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                                    pcall(function()
                                        firetouchinterest(hrp, bp, 0)
                                        task.wait(0.08)
                                        if bp.Parent and hrp.Parent then firetouchinterest(hrp, bp, 1) end
                                    end)
                                end
                                task.wait(0.6)
                                RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
                                return
                            end
                        end
                    end
                end
            end
        end

        RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
        if (hrp.Position - centerPos).Magnitude > 35 then
            setSeaStatus("🏰 Sea Dungeon • Đang tiến vào khu vực chính hầm ngục...")
            toTarget(CFrame.new(centerPos + Vector3.new(0, 20, 0)))
        else
            holdWaitHover(centerPos + Vector3.new(0, 20, 0))
            setSeaStatus("🏰 Sea Dungeon • Đang chờ đợt quái / phần thưởng kế tiếp...")
        end
    end

    -- ====== XỬ LÝ CHIẾN ĐẤU VỚI MỤC TIÊU BIỂN ======
    local function stepSeaCombat(kind, target, targetRoot)
        reboardAttempts = 0
        -- Nếu nhân vật đang dính ghế lái hoặc ghế pháo Đại Bác trên tàu -> gỡ SeatWeld & nhấc hẳn lên không trung ngay!
        unseatFromBoatIfNeeded()

        -- Giữ khóa ghế pháo trên thuyền hiện tại (nếu có) trong suốt lúc đánh quái biển
        local myBoat, mySeat = findMyBoat()
        if myBoat and mySeat then
            refreshBoatPhysicsCache(myBoat, mySeat)
        end

        if kind == "seabeast" then
            if type(RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST) == "function" then
                RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST(target, targetRoot)
            end
            local dMode = RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE
            if dMode == "skill_evade" or dMode == "low_hp" then
                setSeaStatus("⚡ " .. tostring(RuntimeEnv.HAOTOOL_BOSS_DODGE_REASON or "Đang né chiêu Boss") .. " · " .. tostring(target.Name))
            else
                local lastSkill = tostring(RuntimeEnv.HAOTOOL_SEABEAST_LAST_SKILL or "Trái / Võ / Kiếm / Súng")
                setSeaStatus("Đang đánh " .. tostring(target.Name) .. " · Xoay full chiêu (" .. lastSkill .. ")")
            end
            return
        end

        if kind == "ship" then
            local lastSkill = tostring(RuntimeEnv.HAOTOOL_SEABEAST_LAST_SKILL or "Full chiêu")
            setSeaStatus("Đang đánh tàu " .. tostring(target.Name) .. " · " .. lastSkill)
            if type(RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST) == "function" then
                RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST(target, targetRoot, {
                    allowM1 = true,
                    hoverHeight = 20,
                    orbitRadius = 14,
                })
            end
            return
        end

        -- Terrorshark / Shark / Piranha / Fish Crew / Haunted Crew:
        -- Chủ động bay trực tiếp lên trên đầu quái biển + đánh M1 tốc độ cao + tự bồi thêm full chiêu nếu sau 1.2s chưa tụt máu!
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local targetHum = target:FindFirstChildOfClass("Humanoid")
        if not hrp or not targetRoot or not targetRoot.Parent or not targetHum or targetHum.Health <= 0 then
            clearFarmTarget()
            return
        end

        local now = os.clock()
        if seaCombatTracker.ref ~= target then
            seaCombatTracker.ref = target
            seaCombatTracker.lastHp = targetHum.Health
            seaCombatTracker.lastDropAt = now
            seaCombatTracker.startedAt = now
        elseif targetHum.Health < seaCombatTracker.lastHp then
            seaCombatTracker.lastHp = targetHum.Health
            seaCombatTracker.lastDropAt = now
        end

        local noDropSecs = now - seaCombatTracker.lastDropAt
        -- Chống kẹt vĩnh viễn vào quái biển lag/desync: nếu quái nhỏ (Shark/Piranha) bị đánh cả M1 + Chiêu suốt 12s mà không mất 1 giọt máu -> bỏ qua 35s để lên thuyền đi tiếp!
        if kind == "seamob" and noDropSecs >= 12.0 then
            ignoredBuggedSeaMobs[target] = now + 35.0
            seaCombatTracker.ref = nil
            clearFarmTarget()
            setSeaStatus("Bỏ qua quái biển lỗi không nhận sát thương, quay lại thuyền...")
            return
        end

        local tPos = targetRoot.Position
        local myHum = char:FindFirstChildOfClass("Humanoid")
        local dodgeFn = RuntimeEnv.HAOTOOL_GET_BOSS_DODGE_STATE
        local ds = (type(dodgeFn) == "function") and dodgeFn(target, targetRoot, myHum, kind == "terrorshark" and 24 or 20) or nil
        if ds and (ds.mode == "low_hp" or (kind == "terrorshark" and ds.mode == "skill_evade")) and ds.lookCFrame then
            setNoclip(true)
            holdWaitHover(ds.lookCFrame)
            setSeaStatus("⚡ " .. tostring(ds.reason or "Đang né chiêu Boss") .. " (" .. tostring(target.Name) .. ")...")
            return
        end

        local hoverPos = (kind == "terrorshark" and ds and ds.mode == "strafe" and ds.position)
            or Vector3.new(tPos.X, math.max(tPos.Y + (kind == "terrorshark" and 24 or 20), 22), tPos.Z)
        local distToHover = (hrp.Position - hoverPos).Magnitude

        if distToHover > 65 then
            setSeaStatus(string.format("Đang bay tới diệt %s (%dm)...", tostring(target.Name), math.floor(distToHover)))
            toTarget(CFrame.new(hoverPos), function()
                return (not _G.AutoSailSeaEvent)
                    or (not target.Parent)
                    or (targetHum.Health <= 0)
                    or (hrp.Parent and (hrp.Position - targetRoot.Position).Magnitude <= 38)
            end)
            return
        end

        -- Nếu sau 1.2s đòn M1 chưa rút máu (do cá lặn sâu hoặc đang cầm vũ khí tầm hẹp) -> tự xả kết hợp cả M1 + Full Chiêu đa vũ khí!
        if noDropSecs >= 1.2 and type(RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST) == "function" then
            RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST(target, targetRoot, {
                allowM1 = true,
                hoverHeight = (kind == "terrorshark") and 24 or 19,
                orbitRadius = (kind == "terrorshark") and 15 or 8,
            })
            local dMode = RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE
            if dMode == "skill_evade" or dMode == "low_hp" then
                setSeaStatus("⚡ " .. tostring(RuntimeEnv.HAOTOOL_BOSS_DODGE_REASON or "Đang né chiêu Boss") .. " · " .. tostring(target.Name))
            else
                local lastSkill = tostring(RuntimeEnv.HAOTOOL_SEABEAST_LAST_SKILL or "Full chiêu")
                setSeaStatus(string.format("Đang diệt %s · M1 + %s", tostring(target.Name), lastSkill))
            end
            return
        end

        setSeaStatus("Đang diệt " .. tostring(target.Name) .. "...")
        local okEngage = engageTarget(target, target.Name, _G.SelectWeapon, false, true)
        -- Bảo đảm nhân vật luôn nổi lơ lửng ngay trên đầu cá mập kể cả khi tắt HoldFarmPosition!
        if (not okEngage) or (not _G.HoldFarmPosition) or hrp.Position.Y < 18 then
            holdWaitHover(CFrame.lookAt(hoverPos, tPos))
            attack()
        end
    end

    -- ====== BƯỚC CHÍNH SĂN BIỂN ======
    local function isAnySeaHuntActive()
        return _G.AutoSailSeaEvent == true
            or _G.AutoMirageIsland == true
            or _G.AutoKitsuneIsland == true
            or _G.AutoPrehistoricIsland == true
            or _G.AutoFrozenDimension == true
            or _G.AutoSeaDungeon == true
    end

    SeaHunt.GetPriorityMode = function()
        if WorldSea == 1 then return nil end
        local isl = scanSpecialSeaIslands(false)
        if _G.AutoSeaDungeon then
            if isl.dungeon or isl.dungeonPos then
                return "sea_dungeon"
            end
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if findLiveDungeonBossAnywhere(hrp) ~= nil then
                return "sea_dungeon"
            end
        end
        if _G.AutoPrehistoricIsland and (isl.prehistoric or isl.prehistoricPos) then
            return "sea_prehistoric"
        end
        if _G.AutoKitsuneIsland and (isl.kitsune or isl.kitsunePos) then
            return "sea_kitsune"
        end
        if _G.AutoMirageIsland and (isl.mirage or isl.miragePos) then
            return "sea_mirage"
        end
        if _G.AutoFrozenDimension and (isl.frozen or isl.frozenPos) then
            return "sea_frozen"
        end
        if _G.AutoSailSeaEvent then
            return "sea_hunt"
        end
        return nil
    end

    SeaHunt.Step = function()
        if WorldSea == 1 then
            if os.clock() - lastPortalAlertAt >= 15 then
                lastPortalAlertAt = os.clock()
                notify("🌊 Săn Biển", "Săn Biển, Sea Beast, Đảo Bí Ẩn / Kitsune / Tiền Sử / Sea Dungeon chỉ hoạt động tại Biển 2 và Biển 3.", 5)
            end
            return
        end

        local isl = scanSpecialSeaIslands(false)

        -- Ưu tiên 1: Sea Dungeon (U31) & Các Đảo Biển đặc biệt (Tiền Sử -> Kitsune -> Bí Ẩn Mirage -> Băng Frozen)
        if _G.AutoSeaDungeon then
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if isl.dungeon or isl.dungeonPos or findLiveDungeonBossAnywhere(hrp) ~= nil then
                stepSeaDungeon(isl.dungeon, isl.dungeonPos)
                return
            end
        end
        if _G.AutoPrehistoricIsland and (isl.prehistoric or isl.prehistoricPos) then
            stepPrehistoricIsland(isl.prehistoric, isl.prehistoricPos)
            return
        end
        if _G.AutoKitsuneIsland and (isl.kitsune or isl.kitsunePos) then
            stepKitsuneIsland(isl.kitsune, isl.kitsunePos)
            return
        end
        if _G.AutoMirageIsland and (isl.mirage or isl.miragePos) then
            stepMirageIsland(isl.mirage, isl.miragePos)
            return
        end
        if _G.AutoFrozenDimension and (isl.frozen or isl.frozenPos) then
            local kind, target, tRoot = findAliveSeaTarget()
            if kind == "seabeast" and target and tRoot then
                stepSeaCombat(kind, target, tRoot)
                return
            end
            local fPos = isl.frozenPos or (isl.frozen and getModelCenterPos(isl.frozen))
            if fPos then
                setSeaStatus("❄️ Đã phát hiện Frozen Dimension (Leviathan)! Đang neo gần đảo băng...")
                toTarget(CFrame.new(fPos + Vector3.new(0, 60, 0)))
            end
            return
        end

        if not _G.AutoSailSeaEvent then return end

        -- Ưu tiên 2: Nếu gặp Sea Beast / Terrorshark / Piranha / Tàu Hải Tặc -> nhảy xuống xử lý sạch rồi lên thuyền đi tiếp!
        local targetKind, targetObj, targetRoot = findAliveSeaTarget()
        if targetKind and targetObj and targetRoot then
            stepSeaCombat(targetKind, targetObj, targetRoot)
            return
        end

        clearFarmTarget()

        -- Ưu tiên 3: Kiểm tra thuyền -> chưa có thì bay về bến Tiki Outpost (Sea 3) / Dressrosa (Sea 2) mua & lên thuyền
        local boat, seat = findMyBoat()
        if not boat or not seat then
            spawnNewBoatAtDock(false)
            return
        end

        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then return end

        if hum.SeatPart ~= seat then
            -- Nếu đang ngồi nhầm ghế pháo phụ trên tàu -> bật ra ngay trước khi ngồi vào ghế lái VehicleSeat!
            if hum.Sit or hum.SeatPart ~= nil then
                unseatFromBoatIfNeeded()
            end
            if (hrp.Position - seat.Position).Magnitude > 18 then
                setSeaStatus("Đang bay về ghế lái thuyền " .. tostring(boat.Name) .. "...")
                toTarget(CFrame.new(seat.Position + Vector3.new(0, 5, 0)))
                return
            end
            stopFarmMovement()
            reboardAttempts = reboardAttempts + 1
            pcall(function()
                seat.Disabled = false
                seat.CanTouch = true
                -- Mỗi 3 nhịp nếu VehicleSeat còn cooldown chưa hút ngồi -> nhấc nhẹ lên 12 studs rồi thả chạm lại để kích hoạt cảm biến ghế lái trên Client!
                if reboardAttempts % 3 == 0 then
                    hrp.CFrame = seat.CFrame + Vector3.new(0, 12, 0)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    task.wait(0.14)
                end
                hrp.CFrame = seat.CFrame * CFrame.new(0, 1.2, 0)
                hrp.AssemblyLinearVelocity = Vector3.new(0, -14, 0)
                hrp.AssemblyAngularVelocity = Vector3.zero
                if firetouchinterest and seat:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                    firetouchinterest(hrp, seat, 0)
                    task.wait(0.04)
                    if seat.Parent and hrp.Parent and seat:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                        firetouchinterest(hrp, seat, 1)
                    end
                end
            end)
            task.wait(0.28)
            return
        end
        reboardAttempts = 0

        -- Ưu tiên 4: Lái thuyền êm tới đúng vùng Sea Danger Level 1–6 (Sea 3) hoặc vùng biển rộng phía Nam (Sea 2)
        local danger = getDangerTargetEntry()
        local boatRoot = seat or boat.PrimaryPart
        local bPos = boatRoot.Position

        if WorldSea == 3 then
            -- Nếu vừa rời bến Tiki Outpost (X > -18100), đi qua cửa biển thoáng (-18400, 21, 420) trước để thoát hẳn vòm đá & bến cảng
            if bPos.X > -18100 then
                local harborExit = Vector3.new(-18450, 21, 420)
                setSeaStatus(string.format("Đang lái %s rời bến Tiki ra biển lớn...", tostring(boat.Name)))
                steerBoatToPos(boat, seat, harborExit)
                return
            end

            local baseGoal = danger.Pos
            local distToZone = Vector3.new(bPos.X - baseGoal.X, 0, bPos.Z - baseGoal.Z).Magnitude
            if distToZone > 1800 then
                setSeaStatus(string.format("Đang lái %s tiến ra vùng Danger %d (%dm)...", tostring(boat.Name), danger.Id, math.floor(distToZone)))
                steerBoatToPos(boat, seat, baseGoal)
            else
                local now = os.clock()
                if (now - lastPatrolFlipAt) >= 18 then
                    lastPatrolFlipAt = now
                    patrolSign = -patrolSign
                end
                local cruiseGoal = Vector3.new(baseGoal.X, 21, baseGoal.Z + (1400 * patrolSign))
                setSeaStatus(string.format("Đang tuần tra Danger %d bằng %s (tự né đá ngầm)...", danger.Id, tostring(boat.Name)))
                steerBoatToPos(boat, seat, cruiseGoal)
            end
        else
            -- Biển 2: Bến thuyền (-12, 10, 2948) hướng ra vùng biển thoáng phía Nam (+Z = 5600..7600), không băng ngược qua đất liền Kingdom of Rose!
            local sea2CenterZ = 6500
            if bPos.Z < 4800 then
                local sea2OpenGoal = Vector3.new(0, 21, sea2CenterZ)
                setSeaStatus(string.format("Đang lái %s ra vùng biển rộng Biển 2...", tostring(boat.Name)))
                steerBoatToPos(boat, seat, sea2OpenGoal)
            else
                local now = os.clock()
                if (now - lastPatrolFlipAt) >= 18 then
                    lastPatrolFlipAt = now
                    patrolSign = -patrolSign
                end
                local cruiseGoal = Vector3.new(1800 * patrolSign, 21, sea2CenterZ + (700 * patrolSign))
                setSeaStatus(string.format("Đang tuần tra Biển 2 bằng %s (tự né đá ngầm)...", tostring(boat.Name)))
                steerBoatToPos(boat, seat, cruiseGoal)
            end
        end
    end

    -- ====== API CÔNG KHAI & NÚT 1 CHẠM ======
    SeaHunt.GetDangerLabels = function()
        local out = {}
        for _, opt in ipairs(DANGER_OPTIONS) do table.insert(out, opt.Label) end
        return out
    end

    SeaHunt.GetBoatOptions = function()
        return BOAT_OPTIONS
    end

    SeaHunt.GetStatus = function()
        return seaStatusText
    end

    SeaHunt.GetLiveRadarSummary = function()
        if WorldSea == 1 then
            return "Biển 1 không có Sự kiện Biển — hãy sang Biển 2 hoặc Biển 3 để Săn Biển / Sea Dungeon / Fruit Shards."
        end
        local isl = scanSpecialSeaIslands(false)
        local tags = {}
        if isl.dungeon or isl.dungeonPos then table.insert(tags, "🏰 Sea Dungeon (U31)") end
        if isl.mirage or isl.miragePos then table.insert(tags, "🏝️ Đảo Bí Ẩn (Mirage)") end
        if isl.kitsune or isl.kitsunePos then table.insert(tags, "🦊 Đảo Kitsune") end
        if isl.prehistoric or isl.prehistoricPos then table.insert(tags, "🌋 Đảo Tiền Sử") end
        if isl.frozen or isl.frozenPos then table.insert(tags, "❄️ Frozen Dimension") end
        local kind, tObj = findAliveSeaTarget()
        if kind and tObj then
            table.insert(tags, "⚔️ " .. tostring(tObj.Name))
        end
        local eqFruit = (type(RuntimeEnv.HAOTOOL_FIND_FRUIT_TOOL) == "function") and RuntimeEnv.HAOTOOL_FIND_FRUIT_TOOL() or nil
        local shardHint = "U31 Fruit Shards (" .. tostring(eqFruit and eqFruit.Name or "chưa có Trái") .. "): Sea Beast=Orange · Ship=Yellow · Dungeon=Green/Blue"
        local radarLine = #tags > 0
            and ("Đang xuất hiện: " .. table.concat(tags, " • "))
            or "Chưa phát hiện Đảo / Dungeon đặc biệt quanh khu vực."
        return radarLine .. "\n" .. shardHint .. "\nTrạng thái: " .. seaStatusText
    end

    SeaHunt.TeleportToSpecialIsland = function(which)
        if WorldSea ~= 3 then
            notify("🌊 Đảo & Dungeon (U31)", "Mirage / Kitsune / Đảo Tiền Sử / Frozen / Sea Dungeon chỉ xuất hiện tại Biển 3.", 5)
            return
        end
        local isl = scanSpecialSeaIslands(true)
        local pos = nil
        local title = ""
        if which == "dungeon" then
            pos = isl.dungeonPos or (isl.dungeon and getModelCenterPos(isl.dungeon))
            title = "🏰 Sea Dungeon / Lair (U31)"
        elseif which == "mirage" then
            pos = isl.miragePos or (isl.mirage and getModelCenterPos(isl.mirage))
            title = "🏝️ Đảo Bí Ẩn (Mirage Island)"
        elseif which == "kitsune" then
            pos = isl.kitsunePos or (isl.kitsune and getModelCenterPos(isl.kitsune))
            title = "🦊 Đảo Kitsune"
        elseif which == "prehistoric" then
            pos = isl.prehistoricPos or (isl.prehistoric and getModelCenterPos(isl.prehistoric))
            title = "🌋 Đảo Tiền Sử (Prehistoric Island)"
        elseif which == "frozen" then
            pos = isl.frozenPos or (isl.frozen and getModelCenterPos(isl.frozen))
            title = "❄️ Frozen Dimension (Leviathan)"
        end
        if not pos then
            notify(title, "Hiện chưa xuất hiện trong máy chủ này! Hãy bật 'Tự lái thuyền Săn Biển (Danger 6)' để triệu hồi.", 6)
            return
        end
        notify(title, "Đang bay thẳng tới địa điểm...", 4)
        manualTeleportTo(CFrame.new(pos + Vector3.new(0, 120, 0)))
    end

    SeaHunt.SpawnBoatNow = function()
        if WorldSea == 1 then
            notify("🚤 Triệu hồi Thuyền", "Chức năng Săn Biển ưu tiên Biển 2 & Biển 3 (Tiki Outpost).", 5)
            return
        end
        spawnNewBoatAtDock(true)
    end

    SeaHunt.StepSea2BeastHunt = function()
        if WorldSea ~= 2 then return "wrong_sea" end
        -- Ưu tiên diệt Sea Beast ngay nếu đang xuất hiện trên Biển 2
        local seaBeasts = workspace:FindFirstChild("SeaBeasts")
        if seaBeasts then
            for _, sb in ipairs(seaBeasts:GetChildren()) do
                local alive = (type(RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE) == "function" and RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE(sb))
                local root = sb:FindFirstChild("HumanoidRootPart") or sb.PrimaryPart or sb:FindFirstChildWhichIsA("BasePart")
                if alive and root then
                    stepSeaCombat("seabeast", sb, root)
                    return "combat"
                end
            end
        end

        clearFarmTarget()
        local boat, seat = findMyBoat()
        if not boat or not seat then
            spawnNewBoatAtDock(false)
            return "spawning_boat"
        end

        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then return "no_char" end

        if hum.SeatPart ~= seat then
            if hum.Sit or hum.SeatPart ~= nil then
                unseatFromBoatIfNeeded()
            end
            if (hrp.Position - seat.Position).Magnitude > 18 then
                setSeaStatus("Shark V3: Đang bay về ghế lái thuyền " .. tostring(boat.Name) .. "...")
                toTarget(CFrame.new(seat.Position + Vector3.new(0, 5, 0)))
                return "boarding"
            end
            stopFarmMovement()
            reboardAttempts = reboardAttempts + 1
            pcall(function()
                seat.Disabled = false
                seat.CanTouch = true
                if reboardAttempts % 3 == 0 then
                    hrp.CFrame = seat.CFrame + Vector3.new(0, 12, 0)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    task.wait(0.14)
                end
                hrp.CFrame = seat.CFrame * CFrame.new(0, 1.2, 0)
                hrp.AssemblyLinearVelocity = Vector3.new(0, -14, 0)
                hrp.AssemblyAngularVelocity = Vector3.zero
                if firetouchinterest and seat:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                    firetouchinterest(hrp, seat, 0)
                    task.wait(0.04)
                    if seat.Parent and hrp.Parent and seat:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                        firetouchinterest(hrp, seat, 1)
                    end
                end
            end)
            task.wait(0.28)
            return "boarding"
        end
        reboardAttempts = 0

        local boatRoot = seat or boat.PrimaryPart
        local bPos = boatRoot.Position
        local sea2CenterZ = 6500
        if bPos.Z < 4800 then
            setSeaStatus("Shark V3: Đang lái " .. tostring(boat.Name) .. " ra vùng biển rộng Biển 2 tìm Sea Beast...")
            steerBoatToPos(boat, seat, Vector3.new(0, 21, sea2CenterZ))
        else
            local now = os.clock()
            if (now - lastPatrolFlipAt) >= 18 then
                lastPatrolFlipAt = now
                patrolSign = -patrolSign
            end
            local cruiseGoal = Vector3.new(1800 * patrolSign, 21, sea2CenterZ + (700 * patrolSign))
            setSeaStatus("Shark V3: Đang tuần tra Biển 2 triệu hồi Sea Beast...")
            steerBoatToPos(boat, seat, cruiseGoal)
        end
        return "sailing"
    end

    -- Helper cho Race V4: tự mua thuyền tại bến Tiki Outpost (Biển 3) và tuần tra vùng Danger 5/6 để gọi Đảo Bí Ẩn (Mirage Island)
    SeaHunt.StepSea3MirageHunt = function()
        if WorldSea ~= 3 then return "wrong_sea" end
        local isl = scanSpecialSeaIslands(false)
        if isl.mirage or isl.miragePos then
            return "mirage_found", isl.mirage, isl.miragePos
        end

        local targetKind, targetObj, targetRoot = findAliveSeaTarget()
        if targetKind and targetObj and targetRoot then
            stepSeaCombat(targetKind, targetObj, targetRoot)
            return "fighting"
        end
        clearFarmTarget()

        local boat, seat = findMyBoat()
        if not boat or not seat then
            spawnNewBoatAtDock(false)
            return "spawning_boat"
        end

        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then return "no_char" end

        if hum.SeatPart ~= seat then
            if hum.Sit or hum.SeatPart ~= nil then
                unseatFromBoatIfNeeded()
            end
            if (hrp.Position - seat.Position).Magnitude > 18 then
                setSeaStatus("Mirage V4: Đang bay về ghế lái thuyền " .. tostring(boat.Name) .. "...")
                toTarget(CFrame.new(seat.Position + Vector3.new(0, 5, 0)))
                return "boarding"
            end
            stopFarmMovement()
            reboardAttempts = reboardAttempts + 1
            pcall(function()
                seat.Disabled = false
                seat.CanTouch = true
                if reboardAttempts % 3 == 0 then
                    hrp.CFrame = seat.CFrame + Vector3.new(0, 12, 0)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    task.wait(0.14)
                end
                hrp.CFrame = seat.CFrame * CFrame.new(0, 1.2, 0)
                hrp.AssemblyLinearVelocity = Vector3.new(0, -14, 0)
                hrp.AssemblyAngularVelocity = Vector3.zero
                if firetouchinterest and seat:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                    firetouchinterest(hrp, seat, 0)
                    task.wait(0.04)
                    if seat.Parent and hrp.Parent and seat:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                        firetouchinterest(hrp, seat, 1)
                    end
                end
            end)
            task.wait(0.28)
            return "boarding"
        end
        reboardAttempts = 0

        local boatRoot = seat or boat.PrimaryPart
        local bPos = boatRoot.Position
        if bPos.X > -18100 then
            setSeaStatus("Mirage V4: Đang lái " .. tostring(boat.Name) .. " rời bến Tiki ra biển sâu Danger 5–6...")
            steerBoatToPos(boat, seat, Vector3.new(-18450, 21, 420))
        elseif bPos.X > -35500 then
            setSeaStatus("Mirage V4: Đang tiến ra vùng biển Danger 5–6 tìm Mirage Island...")
            steerBoatToPos(boat, seat, Vector3.new(-37500, 21, 500))
        else
            local now = os.clock()
            if (now - lastPatrolFlipAt) >= 18 then
                lastPatrolFlipAt = now
                patrolSign = -patrolSign
            end
            setSeaStatus("Mirage V4: Đang tuần tra Danger 5–6 gọi Đảo Bí Ẩn (Mirage Island)...")
            steerBoatToPos(boat, seat, Vector3.new(-38500, 21, 500 + (2200 * patrolSign)))
        end
        return "sailing"
    end

    RuntimeEnv.HAOTOOL_SEA_HUNT = SeaHunt

    -- Vòng lặp nền Săn Biển (tự ngủ tiết kiệm CPU khi tắt toàn bộ công tắc Săn Biển)
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local active = isAnySeaHuntActive()
            local mode = active and getActiveMovementMode() or nil
            local isSeaMode = mode == "sea_hunt" or mode == "sea_dungeon" or mode == "sea_mirage" or mode == "sea_kitsune" or mode == "sea_prehistoric" or mode == "sea_frozen"
            task.wait(isSeaMode and 0.08 or (active and 0.8 or 2.5))
            if isSeaMode then
                runFeature("Săn Biển Update 31", SeaHunt.Step)
            else
                if cachedBoatModel ~= nil then
                    pcall(restoreBoatPhysics)
                end
                if active then
                    scanSpecialSeaIslands(false)
                end
            end
        end
    end)
end)()
