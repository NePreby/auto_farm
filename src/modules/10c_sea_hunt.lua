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

    local SEA_MOB_KEYWORDS = { "piranha", "shark", "fish crew", "haunted crew" }
    local SHIP_RAID_KEYWORDS = { "piratebrigade", "pirate brigade", "pirategrandbrigade", "ghost ship", "ghostship", "haunted ship", "fishboat" }

    local seaStatusText = "Chờ bật Săn Biển / Săn Đảo Bí Ẩn / Sea Beast (Biển 2 & Biển 3)"
    RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS = seaStatusText

    local notifiedIslands = {}
    local ignoredMirageChests = setmetatable({}, { __mode = "k" })
    local lastBuyBoatAt = 0
    local lastSkillCycleAt = 0
    local skillKeyIdx = 1
    local seaWeaponIdx = 1
    local patrolSign = 1
    local lastPatrolFlipAt = 0
    local lastPortalAlertAt = 0
    local lastIslandScanAt = 0
    local cachedIslands = {
        mirage = nil, miragePos = nil,
        kitsune = nil, kitsunePos = nil,
        prehistoric = nil, prehistoricPos = nil,
        frozen = nil, frozenPos = nil,
    }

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

    -- ====== KỸ NĂNG ĐÁNH SEA BEAST / TÀU HẢI TẶC / LEVIATHAN (Sea Beast chỉ ăn sát thương kỹ năng Z/X/C/V!) ======
    local SEA_SKILL_KEYS = { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V }
    local SEA_SKILL_WEAPONS = { "Melee", "Sword", "Blox Fruit", "Gun" }

    local function castSeaSkillsAt(targetPos)
        local now = os.clock()
        if (now - lastSkillCycleAt) < 0.35 then return end
        lastSkillCycleAt = now

        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hrp then return end

        local wType = SEA_SKILL_WEAPONS[seaWeaponIdx]
        equipWeapon(wType)
        local eq = char:FindFirstChildOfClass("Tool")
        if eq then
            local ln = string.lower(eq.Name)
            -- Tránh dùng Portal [C] khi đang đánh Sea Beast (mở bảng dịch chuyển rời khỏi biển!)
            local keyCode = SEA_SKILL_KEYS[skillKeyIdx]
            if (ln:find("portal", 1, true) or ln:find("cổng", 1, true)) and keyCode == Enum.KeyCode.C then
                skillKeyIdx = (skillKeyIdx % #SEA_SKILL_KEYS) + 1
                keyCode = SEA_SKILL_KEYS[skillKeyIdx]
            end

            pcall(function()
                hrp.CFrame = CFrame.lookAt(hrp.Position, targetPos)
                local cam = Workspace.CurrentCamera
                if cam then
                    cam.CFrame = CFrame.lookAt(hrp.Position + Vector3.new(0, 6, 10), targetPos)
                end
                VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
            end)
            task.wait(0.14)
            pcall(function()
                VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
            end)
        end

        skillKeyIdx = skillKeyIdx + 1
        if skillKeyIdx > #SEA_SKILL_KEYS then
            skillKeyIdx = 1
            seaWeaponIdx = (seaWeaponIdx % #SEA_SKILL_WEAPONS) + 1
        end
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
                for _, mob in ipairs(enemies:GetChildren()) do
                    local ln = string.lower(mob.Name)
                    if ln:find("terrorshark", 1, true) or ln:find("terror shark", 1, true) then
                        local hum = mob:FindFirstChildOfClass("Humanoid")
                        local root = mob:FindFirstChild("HumanoidRootPart") or mob.PrimaryPart
                        if hum and hum.Health > 0 and root then
                            return "terrorshark", mob, root
                        end
                    end
                end
            end
        end

        -- 2. Sea Beast / Leviathan (workspace.SeaBeasts & workspace.Enemies)
        if _G.AutoHuntSeaBeast or _G.AutoFarmSeaBeast or _G.AutoFrozenDimension then
            local sbFolder = workspace:FindFirstChild("SeaBeasts")
            local containers = sbFolder and { sbFolder, workspace:FindFirstChild("Enemies") } or { workspace:FindFirstChild("Enemies") }
            local bestSB, bestRoot, bestDist = nil, nil, math.huge
            for _, cont in ipairs(containers) do
                if cont then
                    for _, obj in ipairs(cont:GetChildren()) do
                        if obj:IsA("Model") then
                            local ln = string.lower(obj.Name)
                            local isSB = ln:find("seabeast", 1, true) or ln:find("sea beast", 1, true)
                            local isLev = _G.AutoFrozenDimension and ln:find("leviathan", 1, true)
                            if isSB or isLev then
                                local hum = obj:FindFirstChildOfClass("Humanoid")
                                local hpVal = obj:FindFirstChild("Health")
                                local alive = (hum and hum.Health > 0) or (hpVal and hpVal:IsA("NumberValue") and hpVal.Value > 0)
                                local root = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                                if alive and root then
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
            end
            if bestSB and bestRoot then
                return "seabeast", bestSB, bestRoot
            end
        end

        -- 3. Quái biển nhỏ (Piranha, Shark, Fish Crew, Haunted Crew — tránh cắn chìm thuyền)
        if _G.AutoHuntSeaMobs then
            local enemies = workspace:FindFirstChild("Enemies")
            if enemies then
                local bestM, bestR, bestD = nil, nil, math.huge
                for _, mob in ipairs(enemies:GetChildren()) do
                    if mob:IsA("Model") then
                        local ln = string.lower(mob.Name)
                        local hit = false
                        for _, kw in ipairs(SEA_MOB_KEYWORDS) do
                            if ln:find(kw, 1, true) then hit = true; break end
                        end
                        if hit and not ln:find("terrorshark", 1, true) then
                            local hum = mob:FindFirstChildOfClass("Humanoid")
                            local root = mob:FindFirstChild("HumanoidRootPart") or mob.PrimaryPart
                            if hum and hum.Health > 0 and root then
                                local d = myPos and (root.Position - myPos).Magnitude or 0
                                if d <= 900 and d < bestD then
                                    bestD = d
                                    bestM = mob
                                    bestR = root
                                end
                            end
                        end
                    end
                end
                if bestM and bestR then
                    return "seamob", bestM, bestR
                end
            end
        end

        -- 4. Tàu Hải Tặc Biển / Tàu Ma (Pirate Brigade / Grand Brigade / Ghost Ship)
        if _G.AutoHuntShipRaid then
            for _, cont in ipairs({ workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("Boats") }) do
                if cont then
                    for _, ship in ipairs(cont:GetChildren()) do
                        if ship:IsA("Model") then
                            local owner = ship:FindFirstChild("Owner")
                            if not owner then
                                local ln = string.lower(ship.Name)
                                local matched = false
                                for _, kw in ipairs(SHIP_RAID_KEYWORDS) do
                                    if ln:find(kw, 1, true) then matched = true; break end
                                end
                                if matched then
                                    local hum = ship:FindFirstChildOfClass("Humanoid")
                                    local hpVal = ship:FindFirstChild("Health")
                                    local alive = (hum and hum.Health > 0) or (hpVal and hpVal:IsA("NumberValue") and hpVal.Value > 0)
                                    local root = ship:FindFirstChild("HumanoidRootPart") or ship:FindFirstChild("Engine") or ship.PrimaryPart or ship:FindFirstChildWhichIsA("BasePart")
                                    if alive and root then
                                        return "ship", ship, root
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        return nil, nil, nil
    end

    -- ====== QUẢN LÝ THUYỀN & LÁI THUYỀN RA VÙNG DANGER 1–6 ======
    local function findMyBoat()
        local boats = workspace:FindFirstChild("Boats")
        if not boats then return nil, nil end
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.SeatPart and hum.SeatPart:IsDescendantOf(boats) then
            local m = hum.SeatPart:FindFirstAncestorOfClass("Model")
            if m then
                local hp = m:FindFirstChild("Health")
                local bHum = m:FindFirstChildOfClass("Humanoid")
                local alive = (not hp or hp.Value > 0) and (not bHum or bHum.Health > 0)
                if alive then return m, hum.SeatPart end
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
                if isMine then
                    local hp = boat:FindFirstChild("Health")
                    local bHum = boat:FindFirstChildOfClass("Humanoid")
                    local alive = (not hp or hp.Value > 0) and (not bHum or bHum.Health > 0)
                    local seat = boat:FindFirstChildWhichIsA("VehicleSeat", true)
                    if alive and seat then
                        return boat, seat
                    end
                end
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

    local function steerBoatToPos(boat, seat, goalPos)
        local speed = math.clamp(tonumber(_G.SeaBoatSpeed) or 220, 80, 350)
        local root = boat.PrimaryPart or seat
        if not root then return end
        local curPos = root.Position
        local flatGoal = Vector3.new(goalPos.X, 18, goalPos.Z)
        local offset = flatGoal - curPos
        local dist = offset.Magnitude
        if dist <= 18 then return end

        local step = math.min(dist, speed * 0.08)
        local nextPos = curPos + offset.Unit * step
        pcall(function()
            local lookGoal = Vector3.new(flatGoal.X, nextPos.Y, flatGoal.Z)
            local nextCF = CFrame.lookAt(nextPos, lookGoal)
            if boat.PrimaryPart then
                boat:PivotTo(nextCF)
            else
                seat.CFrame = nextCF
            end
            for _, p in ipairs(boat:GetDescendants()) do
                if p:IsA("BasePart") then
                    p.AssemblyLinearVelocity = Vector3.zero
                    p.AssemblyAngularVelocity = Vector3.zero
                end
            end
        end)
    end

    local function unseatFromBoatIfNeeded()
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Sit then
            pcall(function() hum.Sit = false end)
            task.wait(0.1)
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
                if r and firetouchinterest and bestChest.Parent then
                    pcall(function()
                        firetouchinterest(r, bestChest, 0)
                        task.wait(0.1)
                        firetouchinterest(r, bestChest, 1)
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
            if r and firetouchinterest and emberPart.Parent then
                pcall(function()
                    firetouchinterest(r, emberPart, 0)
                    task.wait(0.08)
                    firetouchinterest(r, emberPart, 1)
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
                        if hrp and firetouchinterest then
                            pcall(function()
                                firetouchinterest(hrp, p, 0)
                                task.wait(0.1)
                                firetouchinterest(hrp, p, 1)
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

    -- ====== XỬ LÝ CHIẾN ĐẤU VỚI MỤC TIÊU BIỂN ======
    local function stepSeaCombat(kind, target, targetRoot)
        unseatFromBoatIfNeeded()
        if kind == "seabeast" then
            setSeaStatus("🐉 Đang săn " .. tostring(target.Name) .. " (Tự xoay kỹ năng Z/X/C/V)...")
            local hoverPos = Vector3.new(targetRoot.Position.X, math.max(targetRoot.Position.Y + 34, 42), targetRoot.Position.Z + 12)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - hoverPos).Magnitude > 26 then
                toTarget(CFrame.new(hoverPos), function()
                    return (not (_G.AutoHuntSeaBeast or _G.AutoFarmSeaBeast or _G.AutoSailSeaEvent)) or (not target.Parent)
                end)
            else
                holdWaitHover(hoverPos)
                castSeaSkillsAt(targetRoot.Position)
            end
            return
        end

        if kind == "ship" then
            setSeaStatus("🏴‍☠️ Đang đánh tàu " .. tostring(target.Name) .. "...")
            local hoverPos = Vector3.new(targetRoot.Position.X, math.max(targetRoot.Position.Y + 26, 30), targetRoot.Position.Z)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - hoverPos).Magnitude > 24 then
                toTarget(CFrame.new(hoverPos))
            else
                holdWaitHover(hoverPos)
                castSeaSkillsAt(targetRoot.Position)
                attack()
            end
            return
        end

        -- Terrorshark / Shark / Piranha / Fish Crew / Haunted Crew
        setSeaStatus(string.format("%s Đang săn %s...", kind == "terrorshark" and "🦈" or "🐟", tostring(target.Name)))
        engageTarget(target, target.Name, _G.SelectWeapon, false)
    end

    -- ====== BƯỚC CHÍNH SĂN BIỂN ======
    local function isAnySeaHuntActive()
        return _G.AutoSailSeaEvent == true
            or _G.AutoMirageIsland == true
            or _G.AutoKitsuneIsland == true
            or _G.AutoPrehistoricIsland == true
            or _G.AutoFrozenDimension == true
    end

    SeaHunt.GetPriorityMode = function()
        if WorldSea == 1 then return nil end
        local isl = scanSpecialSeaIslands(false)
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
                notify("🌊 Săn Biển", "Săn Biển, Sea Beast, Đảo Bí Ẩn / Kitsune / Tiền Sử chỉ hoạt động tại Biển 2 và Biển 3.", 5)
            end
            return
        end

        local isl = scanSpecialSeaIslands(false)

        -- Ưu tiên 1: Các Đảo Biển đặc biệt (Tiền Sử -> Kitsune -> Bí Ẩn Mirage -> Băng Frozen)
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
            if (hrp.Position - seat.Position).Magnitude > 16 then
                setSeaStatus("🚤 Đang bay lên ghế lái thuyền " .. tostring(boat.Name) .. "...")
                toTarget(CFrame.new(seat.Position + Vector3.new(0, 4, 0)))
                return
            end
            stopFarmMovement()
            pcall(function()
                hrp.CFrame = seat.CFrame + Vector3.new(0, 1.5, 0)
                seat:Sit(hum)
            end)
            task.wait(0.25)
            return
        end

        -- Ưu tiên 4: Lái thuyền êm tới đúng vùng Sea Danger Level 1–6 (Sea 3) hoặc tuần tra biển rộng (Sea 2)
        local danger = getDangerTargetEntry()
        local baseGoal = (WorldSea == 3) and danger.Pos or Vector3.new(1200 * patrolSign, 18, -1800 * patrolSign)
        local boatRoot = boat.PrimaryPart or seat
        local distToZone = Vector3.new(boatRoot.Position.X - baseGoal.X, 0, boatRoot.Position.Z - baseGoal.Z).Magnitude

        if WorldSea == 3 and distToZone > 1800 then
            setSeaStatus(string.format("⛵ Đang lái %s tiến ra vùng Danger %d (%dm nữa)...", tostring(boat.Name), danger.Id, math.floor(distToZone)))
            steerBoatToPos(boat, seat, baseGoal)
        else
            local now = os.clock()
            if (now - lastPatrolFlipAt) >= 18 then
                lastPatrolFlipAt = now
                patrolSign = -patrolSign
            end
            local cruiseGoal = (WorldSea == 3)
                and Vector3.new(baseGoal.X, 18, baseGoal.Z + (1400 * patrolSign))
                or Vector3.new(2200 * patrolSign, 18, -1600 * patrolSign)
            setSeaStatus(string.format("🌊 Đang tuần tra %s bằng %s (chờ Sea Beast / Terrorshark / Mirage / Kitsune / Tiền Sử)...", WorldSea == 3 and ("Danger " .. tostring(danger.Id)) or "Biển 2", tostring(boat.Name)))
            steerBoatToPos(boat, seat, cruiseGoal)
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
            return "Biển 1 không có Sự kiện Biển — hãy sang Biển 2 hoặc Biển 3 để Săn Biển / Đảo Bí Ẩn / Sea Beast."
        end
        local isl = scanSpecialSeaIslands(false)
        local tags = {}
        if isl.mirage or isl.miragePos then table.insert(tags, "🏝️ Đảo Bí Ẩn (Mirage)") end
        if isl.kitsune or isl.kitsunePos then table.insert(tags, "🦊 Đảo Kitsune") end
        if isl.prehistoric or isl.prehistoricPos then table.insert(tags, "🌋 Đảo Tiền Sử") end
        if isl.frozen or isl.frozenPos then table.insert(tags, "❄️ Frozen Dimension") end
        local kind, tObj = findAliveSeaTarget()
        if kind and tObj then
            table.insert(tags, "⚔️ " .. tostring(tObj.Name))
        end
        local radarLine = #tags > 0
            and ("Đang xuất hiện: " .. table.concat(tags, " • "))
            or "Chưa phát hiện Đảo đặc biệt / Quái biển quanh khu vực."
        return radarLine .. "\nTrạng thái: " .. seaStatusText
    end

    SeaHunt.TeleportToSpecialIsland = function(which)
        if WorldSea ~= 3 then
            notify("🌊 Đảo Biển Đặc Biệt", "Mirage / Kitsune / Đảo Tiền Sử / Frozen Dimension chỉ xuất hiện tại Biển 3.", 5)
            return
        end
        local isl = scanSpecialSeaIslands(true)
        local pos = nil
        local title = ""
        if which == "mirage" then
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
        notify(title, "Đang bay thẳng tới đảo...", 4)
        manualTeleportTo(CFrame.new(pos + Vector3.new(0, 140, 0)))
    end

    SeaHunt.SpawnBoatNow = function()
        if WorldSea == 1 then
            notify("🚤 Triệu hồi Thuyền", "Chức năng Săn Biển ưu tiên Biển 2 & Biển 3 (Tiki Outpost).", 5)
            return
        end
        spawnNewBoatAtDock(true)
    end

    RuntimeEnv.HAOTOOL_SEA_HUNT = SeaHunt

    -- Vòng lặp nền Săn Biển (tự ngủ tiết kiệm CPU khi tắt toàn bộ công tắc Săn Biển)
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local active = isAnySeaHuntActive()
            local mode = active and getActiveMovementMode() or nil
            local isSeaMode = mode == "sea_hunt" or mode == "sea_mirage" or mode == "sea_kitsune" or mode == "sea_prehistoric" or mode == "sea_frozen"
            task.wait(isSeaMode and 0.08 or (active and 0.8 or 2.5))
            if isSeaMode then
                runFeature("Săn Biển Update 30", SeaHunt.Step)
            elseif active then
                scanSpecialSeaIslands(false)
            end
        end
    end)
end)()
