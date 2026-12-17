-- ====== HỆ THỐNG AUTO NÂNG TỘC (RACE V1 → V2 → V3 → V4 — MIRAGE GEAR & TRIAL) ======
;(function()
    local ALCHEMIST_POS   = Vector3.new(-2779, 73, -3577)
    local AROWE_POS       = Vector3.new(-1981, 125, -75)
    local SWAN_PIRATE_POS = Vector3.new(1065, 138, 1324)

    -- Tọa độ Sea 3: Temple of Time, Cần gạt (Lever) & Cửa Trial từng tộc
    local TEMPLE_OF_TIME_POS = Vector3.new(28286.355, 14895.301, 102.624)
    local LEVER_POS          = Vector3.new(28575, 14937, 72)
    local GREAT_TREE_TOP_POS = Vector3.new(3028, 2281, -7325)
    local RACE_DOOR_POS = {
        Human   = Vector3.new(29221, 14890, -205),
        Mink    = Vector3.new(29012, 14890, -380),
        Fishman = Vector3.new(28224, 14890, -210),
        Shark   = Vector3.new(28224, 14890, -210),
        Skypiea = Vector3.new(28960, 14919, 235),
        Angel   = Vector3.new(28960, 14919, 235),
        Cyborg  = Vector3.new(28492, 14895, -422),
        Ghoul   = Vector3.new(28674, 14890, 445),
    }

    -- Các điểm spawn Hoa Xanh (ban đêm) và Hoa Đỏ (ban ngày) tại Sea 2
    local BLUE_FLOWER_SPOTS = {
        Vector3.new(-5415, 48, -721),   -- Graveyard
        Vector3.new(-5784, 5, -245),    -- Graveyard góc 2
        Vector3.new(5222, 38, 4088),    -- Cave Island
        Vector3.new(4933, 5, 4050),     -- Cave Island bãi
        Vector3.new(4816, 8, 2863),     -- Usoap's Island
    }
    local RED_FLOWER_SPOTS = {
        Vector3.new(-356, 73, 1983),    -- Swan Mansion
        Vector3.new(-1007, 73, 1656),   -- Kingdom of Rose
        Vector3.new(-2448, 73, -3210),  -- Green Zone
        Vector3.new(636, 73, 1018),     -- Khu vực Factory / Cafe
        Vector3.new(-1880, 198, -460),  -- Đồi Diamond
    }

    local V3_HUMAN_BOSSES = {
        {Name = "Diamond", Pos = Vector3.new(-1736, 198, -236)},
        {Name = "Jeremy",  Pos = Vector3.new(2007, 449, 853)},
        {Name = "Orbitus", Pos = Vector3.new(-2085, 75, -4208)},
    }

    -- Lộ trình tuần tra 12 khu đảo Biển 2 để tải rương (StreamingEnabled) cho nhiệm vụ Mink / Rabbit V3 (30 Rương)
    local SEA2_CHEST_PATROL_SPOTS = {
        Vector3.new(-380, 75, 290),      -- Cafe / Kingdom of Rose
        Vector3.new(-420, 75, 1830),     -- Dock / Area 1
        Vector3.new(-1730, 200, -230),   -- Đồi Diamond / Arowe
        Vector3.new(1050, 140, 1320),    -- Swan Pirates / Factory
        Vector3.new(-390, 335, 620),     -- Swan Mansion
        Vector3.new(-1850, 45, 1370),    -- Colosseum
        Vector3.new(-2448, 75, -3210),   -- Green Zone
        Vector3.new(-5415, 50, -720),    -- Graveyard
        Vector3.new(610, 405, -5370),    -- Snow Mountain
        Vector3.new(-5920, 20, -5030),   -- Hot and Cold
        Vector3.new(5480, 30, -6230),    -- Ice Castle
        Vector3.new(-3050, 240, -10190), -- Forgotten Island
    }

    local CHEAP_CYBORG_FRUITS = {
        "rocket", "spin", "blade", "chop", "spring", "bomb",
        "smoke", "spike", "flame", "eagle", "falcon", "ice", "sand", "dark",
    }

    local TRIAL_FOLDER_NAMES = {
        "MinkTrial", "SkyTrial", "FishmanTrial", "HumanTrial", "CyborgTrial", "GhoulTrial",
    }

    local raceStatusText = "Chờ bật tính năng nâng tộc"
    local flowerSpotIndex = 1
    local lastAlchemistCheck = 0
    local cachedAlchemistState = nil
    local lastAroweCheck = 0
    local cachedAroweState = nil
    local lastTierProbeAt = 0
    local lastSeaTravelAt = 0
    local v3TurnInAt = 0
    local minkPatrolIndex = 1
    local minkChestsCollected = 0
    local humanPatrolIndex = 1
    local humanLastBossRef = nil
    local sharkWasFighting = false
    local pvpLastTargetRef = nil
    local lastRaceAbilityAt = 0
    local lastAwakeningAt = 0
    local lastMirageLookAt = 0
    local lastRaceWarnAt = 0
    local lastTrialScanAt = 0
    local cachedTrialFinish = nil
    local cachedTrialKind = nil
    local lastInvScanAt = 0
    local cachedHasMirrorFractal = nil
    local chestFailCounts = setmetatable({}, {__mode = "k"})
    local ignoredRaceChests = setmetatable({}, {__mode = "k"})
    local blueGearNotified = false

    local function getRaceName()
        local data = getPlayerData()
        local raceVal = data and data:FindFirstChild("Race")
        if raceVal and tostring(raceVal.Value) ~= "" then
            return tostring(raceVal.Value)
        end
        return "Không rõ"
    end

    local function getRaceDisplayName(raw)
        local map = {
            Human   = "Human (Người)",
            Mink    = "Mink (Thỏ)",
            Rabbit  = "Mink (Thỏ)",
            Fishman = "Shark (Người cá)",
            Shark   = "Shark (Người cá)",
            Skypiea = "Angel (Thiên thần)",
            Angel   = "Angel (Thiên thần)",
            Cyborg  = "Cyborg (Người máy)",
            Ghoul   = "Ghoul (Quỷ)",
            Draco   = "Draco (Rồng)",
        }
        return map[raw] or raw
    end

    local function hasItemInInventory(itemName)
        local backpack = Player:FindFirstChild("Backpack")
        local char = Player.Character
        if backpack and backpack:FindFirstChild(itemName) then return true end
        if char and char:FindFirstChild(itemName) then return true end
        return false
    end

    local function hasAwakeningTool()
        return hasItemInInventory("Awakening")
    end

    local function checkHasMirrorFractal(force)
        local now = os.clock()
        if not force and cachedHasMirrorFractal ~= nil and (now - lastInvScanAt) < 12 then
            return cachedHasMirrorFractal
        end
        lastInvScanAt = now
        local found = false
        local ok, inv = safeCommF("getInventory")
        if ok and type(inv) == "table" then
            for _, entry in pairs(inv) do
                local name = type(entry) == "table" and tostring(entry.Name or entry.name or "") or tostring(entry or "")
                if string.lower(name):find("mirror fractal", 1, true) then
                    found = true
                    break
                end
            end
        end
        cachedHasMirrorFractal = found
        return found
    end

    local function detectRaceTierLabel(forceProbe)
        if hasAwakeningTool() then
            return "V4"
        end
        local anyRaceOn = _G.AutoRaceV2 or _G.AutoRaceV3 or _G.AutoCyborgRace or _G.AutoMirageGear or _G.AutoRaceTrial
        local now = os.clock()
        if forceProbe or (anyRaceOn and (now - lastTierProbeAt >= 20)) then
            lastTierProbeAt = now
            local okW, stW = safeCommF("Wenlocktoad", "1")
            if okW then cachedAroweState = stW end
            local okA, stA = safeCommF("Alchemist", "1")
            if okA then cachedAlchemistState = stA end
        end
        if cachedAroweState == -2 then return "V3" end
        if cachedAlchemistState == -2 then return "V2" end
        return (cachedAroweState == nil and cachedAlchemistState == nil) and "V1+" or "V1"
    end

    local function invokeCommF(...)
        return safeCommF(...)
    end

    local function resolveLiveNpcPos(npcName, fallbackPos)
        if WorldResolver and WorldResolver.FindExactNamedNpcPos then
            local live = WorldResolver.FindExactNamedNpcPos({npcName}, fallbackPos, 3000)
            if live then return live end
        end
        return fallbackPos
    end

    local function activateRaceAbility(force)
        local now = os.clock()
        local fired = false

        -- 1. Kích hoạt biến hình Race V4 (Awakening) khi thanh RaceEnergy đầy
        local char = Player.Character
        local energyVal = char and char:FindFirstChild("RaceEnergy")
        local transformedVal = char and char:FindFirstChild("RaceTransformed")
        local canAwaken = energyVal and energyVal:IsA("NumberValue") and energyVal.Value >= 1
            and (not transformedVal or not transformedVal.Value)
        if canAwaken and (force or (now - lastAwakeningAt) >= 2.0) then
            lastAwakeningAt = now
            local bp = Player:FindFirstChildOfClass("Backpack")
            local awkTool = (char and char:FindFirstChild("Awakening")) or (bp and bp:FindFirstChild("Awakening"))
            if awkTool then
                local rf = awkTool:FindFirstChild("RemoteFunction") or awkTool:FindFirstChildWhichIsA("RemoteFunction", true)
                if rf then
                    pcall(function() rf:InvokeServer(true) end)
                    fired = true
                end
            end
            if not UserInputService:GetFocusedTextBox() then
                pcall(function()
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Y, false, game)
                    task.wait(0.04)
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Y, false, game)
                    fired = true
                end)
            end
        end

        -- 2. Kích hoạt kỹ năng Tộc V3 (CommE + dự phòng phím T)
        if not force and (now - lastRaceAbilityAt) < 5 then
            return fired
        end
        lastRaceAbilityAt = now
        pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local commE = remotes and remotes:FindFirstChild("CommE")
            if commE and commE:IsA("RemoteEvent") then
                commE:FireServer("ActivateAbility")
                fired = true
            end
        end)
        if not UserInputService:GetFocusedTextBox() then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.T, false, game)
                task.wait(0.04)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.T, false, game)
                fired = true
            end)
        end
        return fired
    end

    local function touchPartSafely(targetObj)
        if not targetObj or not targetObj.Parent then return end
        local part = nil
        if targetObj:IsA("BasePart") then
            part = targetObj
        elseif targetObj:IsA("Model") then
            for _, ch in ipairs(targetObj:GetDescendants()) do
                if ch:IsA("BasePart") and ch:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                    part = ch
                    break
                end
            end
            part = part or targetObj.PrimaryPart or targetObj:FindFirstChildWhichIsA("BasePart", true)
        end
        if not part or not part:IsA("BasePart") or not part.Parent then return end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp or part:IsDescendantOf(char) then return end

        local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
            or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
            or (type(_G.firetouchinterest) == "function" and _G.firetouchinterest)
        local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
            or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
            or (type(_G.fireproximityprompt) == "function" and _G.fireproximityprompt)
        local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
            or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
            or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)

        pcall(function()
            hrp.CFrame = part.CFrame
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        local pp = part:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pp and type(promptFn) == "function" then
            pcall(function() promptFn(pp) end)
        end
        local cd = part:FindFirstChildWhichIsA("ClickDetector", true)
        if cd and type(clickFn) == "function" then
            pcall(function() clickFn(cd) end)
        end
        if type(touchFn) == "function" and part:FindFirstChildOfClass("TouchTransmitter") ~= nil then
            pcall(function()
                touchFn(hrp, part, 0)
                task.wait(0.05)
                if part.Parent and hrp.Parent and not part:IsDescendantOf(char)
                    and part:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                    touchFn(hrp, part, 1)
                end
            end)
        end
    end

    local function findSpawnedFlower(flowerName)
        local obj = workspace:FindFirstChild(flowerName)
        if not obj then return nil end
        if obj:IsA("BasePart") and obj.Transparency < 0.95 then
            return obj
        end
        if obj:IsA("Model") or obj:IsA("Tool") then
            local p = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
            if p and p:IsA("BasePart") and p.Transparency < 0.95 then
                return p
            end
        end
        return nil
    end

    -- Hỗ trợ cả StreamingEnabled: tìm Mirage trong workspace.Map lẫn _WorldOrigin.Locations!
    local function findMirageIsland()
        local map = workspace:FindFirstChild("Map")
        if map then
            local m = map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island")
            if m then return m, nil end
        end
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local locs = origin and origin:FindFirstChild("Locations")
        local loc = locs and (locs:FindFirstChild("Mirage Island") or locs:FindFirstChild("MysticIsland"))
        if loc then
            local pos = loc:IsA("BasePart") and loc.Position
                or (loc:IsA("Model") and (loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)) and (loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)).Position)
            if pos then
                return nil, pos
            end
        end
        return nil, nil
    end

    local function findMirageHighestPart(mirage)
        if not mirage then return nil end
        local highest = mirage:FindFirstChild("HighestPoint", true)
        if highest and highest:IsA("BasePart") then return highest end
        local bestPart, bestY = nil, -math.huge
        for _, obj in ipairs(mirage:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Position.Y > bestY and obj.Size.X >= 4 and obj.Size.Z >= 4 then
                bestY = obj.Position.Y
                bestPart = obj
            end
        end
        return bestPart
    end

    -- CHỈ nhận diện Blue Gear khi thực sự HIỆN HÌNH (Transparency < 0.5) — tránh khóa nhầm BlueGear tàng hình (Transparency == 1) trước khi cộng hưởng Mặt Trăng!
    local function findBlueGear(mirage)
        if not mirage then return nil end
        for _, obj in ipairs(mirage:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Transparency < 0.5 then
                local low = string.lower(obj.Name)
                if low:find("gear", 1, true) then
                    return obj
                end
                if obj:IsA("MeshPart") and obj.Material == Enum.Material.Neon
                    and obj.Color.B >= 0.65 and obj.Color.R <= 0.45
                    and obj.Size.Magnitude <= 14 then
                    return obj
                end
            end
        end
        return nil
    end

    local function isNightTime()
        local clock = Lighting.ClockTime or 12
        return clock >= 18 or clock <= 5.5
    end

    local function isFullMoonNow()
        local ok, res = pcall(function()
            local sky = Lighting:FindFirstChildOfClass("Sky")
            if not sky then return false end
            return tostring(sky.MoonTextureId or ""):find("9709149431") ~= nil
        end)
        return ok and res == true
    end

    -- Tiện ích rút & cầm trái rẻ nhất (≤ 500k Beli, tuyệt đối không đụng trái ≥ 1M!) cho nhiệm vụ Cyborg V3
    local function prepareCheapFruitForCyborgV3()
        local function isCheapName(raw)
            local low = string.lower(tostring(raw or ""))
            for _, kw in ipairs(CHEAP_CYBORG_FRUITS) do
                if low:find(kw, 1, true) then return true end
            end
            return false
        end
        local function findHeldCheap()
            local bp = Player:FindFirstChildOfClass("Backpack")
            for _, cont in ipairs({Player.Character, bp}) do
                if cont then
                    for _, item in ipairs(cont:GetChildren()) do
                        if item:IsA("Tool") and (item:FindFirstChild("EatRemote") or string.lower(item.Name):find("fruit", 1, true)) then
                            if isCheapName(item.Name) then
                                return item
                            end
                        end
                    end
                end
            end
            return nil
        end

        local held = findHeldCheap()
        if held then
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
            return held
        end

        local ok, inv = safeCommF("getInventory")
        if ok and type(inv) == "table" then
            for _, kw in ipairs(CHEAP_CYBORG_FRUITS) do
                for _, entry in pairs(inv) do
                    if type(entry) == "table" and (not entry.Type or entry.Type == "Blox Fruit") then
                        local cnt = tonumber(entry.Count)
                        if (not cnt or cnt > 0) and string.lower(tostring(entry.Name or "")):find(kw, 1, true) then
                            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
                            safeCommF("LoadFruit", entry.Name)
                            task.wait(0.6)
                            local loaded = findHeldCheap()
                            if loaded then return loaded end
                        end
                    end
                end
            end
        end
        return nil
    end

    local function stepRaceV2()
        local race = getRaceName()
        if race == "Draco" then
            raceStatusText = "Tộc Draco (Rồng) không dùng Alchemist V2 — hãy nâng tại Dragon Wizard (Hydra Dojo Sea 3)."
            _G.AutoRaceV2 = false
            stopFarmMovement()
            notify("🐉 Nâng Tộc Draco", raceStatusText, 7)
            return
        end
        if getPlayerLevel() < 850 then
            raceStatusText = "Cần đạt cấp 850+ và hoàn thành nhiệm vụ Bartilo (Colosseum) để nâng Race V2."
            return
        end
        if WorldSea ~= 2 then
            local now = os.clock()
            raceStatusText = "Race V2 ở Biển 2 — đang tự động chuyển sang Biển 2 gặp Alchemist..."
            if (now - lastSeaTravelAt) >= 12 then
                lastSeaTravelAt = now
                if saveTeleportState then pcall(saveTeleportState) end
                notify("Nâng Tộc V2", "Đang tự động chuyển sang Biển 2 (Dressrosa) để làm Race V2...", 6)
                invokeCommF("TravelDressrosa")
            end
            return
        end

        local now = os.clock()
        if now - lastAlchemistCheck >= 5 then
            lastAlchemistCheck = now
            local ok, state = invokeCommF("Alchemist", "1")
            if ok then cachedAlchemistState = state end
            if ok and state == -2 then
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V2!"
                _G.AutoRaceV2 = false
                stopFarmMovement()
                notify("Nâng Tộc V2", raceStatusText, 6)
                return
            end
            if state == 0 or state == nil then
                invokeCommF("Alchemist", "2")
                task.wait(0.35)
                local okAfter, stAfter = invokeCommF("Alchemist", "1")
                if okAfter then cachedAlchemistState = stAfter end
                if stAfter == 0 and (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    raceStatusText = "Alchemist chưa nhận quest — hãy hoàn thành NV Bartilo (Colosseum) trước!"
                    notify("⚠️ Chưa mở khóa NV Race V2", raceStatusText, 7)
                    return
                end
            end
        end

        local hasF1 = hasItemInInventory("Flower 1")
        local hasF2 = hasItemInInventory("Flower 2")
        local hasF3 = hasItemInInventory("Flower 3")

        if hasF1 and hasF2 and hasF3 then
            local beli = getPlayerBeli()
            if beli < 500000 then
                raceStatusText = "Đã đủ 3 Hoa nhưng thiếu 500.000 Beli (hiện có " .. tostring(beli) .. " Beli)."
                if (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    notify("⚠️ Race V2 — Thiếu Beli", raceStatusText, 6)
                end
                stopFarmMovement()
                return
            end
            raceStatusText = "Đủ 3 Hoa → Đang về Alchemist nâng Race V2 (500k Beli)..."
            local alcPos = resolveLiveNpcPos("Alchemist", ALCHEMIST_POS)
            toTarget(CFrame.new(alcPos + Vector3.new(0, 3, 0)))
            local ok = invokeCommF("Alchemist", "3")
            if ok then
                task.wait(0.8)
                local _, verify = invokeCommF("Alchemist", "1")
                cachedAlchemistState = verify
                if verify == -2 then
                    raceStatusText = "🎉 Đã nâng thành công Race V2!"
                    _G.AutoRaceV2 = false
                    stopFarmMovement()
                    notify("Nâng Tộc V2 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V2!", 7)
                else
                    raceStatusText = "Đã gửi trả 3 Hoa tại Alchemist — đang chờ xác nhận..."
                end
            end
            return
        end

        -- 1. Nhặt Hoa Xanh (Flower 1 — chỉ xuất hiện ban đêm)
        if not hasF1 then
            local f1 = findSpawnedFlower("Flower1")
            if f1 then
                raceStatusText = "Đang bay nhặt Hoa Xanh (Flower 1)..."
                toTarget(f1.CFrame + Vector3.new(0, 2, 0))
                touchPartSafely(f1)
                task.wait(0.25)
                return
            elseif isNightTime() then
                raceStatusText = "Đang tuần tra điểm Hoa Xanh ban đêm (" .. (((flowerSpotIndex - 1) % #BLUE_FLOWER_SPOTS) + 1) .. "/" .. #BLUE_FLOWER_SPOTS .. ")..."
                local spot = BLUE_FLOWER_SPOTS[((flowerSpotIndex - 1) % #BLUE_FLOWER_SPOTS) + 1]
                flowerSpotIndex = flowerSpotIndex + 1
                toTarget(CFrame.new(spot), function()
                    return (not _G.AutoRaceV2) or (findSpawnedFlower("Flower1") ~= nil)
                end)
                task.wait(0.45)
                return
            end
        end

        -- 2. Nhặt Hoa Đỏ (Flower 2 — xuất hiện ban ngày)
        if not hasF2 then
            local f2 = findSpawnedFlower("Flower2")
            if f2 then
                raceStatusText = "Đang bay nhặt Hoa Đỏ (Flower 2)..."
                toTarget(f2.CFrame + Vector3.new(0, 2, 0))
                touchPartSafely(f2)
                task.wait(0.25)
                return
            elseif not isNightTime() then
                raceStatusText = "Đang tuần tra điểm Hoa Đỏ ban ngày (" .. (((flowerSpotIndex - 1) % #RED_FLOWER_SPOTS) + 1) .. "/" .. #RED_FLOWER_SPOTS .. ")..."
                local spot = RED_FLOWER_SPOTS[((flowerSpotIndex - 1) % #RED_FLOWER_SPOTS) + 1]
                flowerSpotIndex = flowerSpotIndex + 1
                toTarget(CFrame.new(spot), function()
                    return (not _G.AutoRaceV2) or (findSpawnedFlower("Flower2") ~= nil)
                end)
                task.wait(0.45)
                return
            end
        end

        -- 3. Farm Hoa Vàng (Flower 3 — đánh Swan Pirate rơi ra)
        if not hasF3 then
            local mob = findMob("Swan Pirate", false)
            if mob then
                raceStatusText = "Đang đánh Swan Pirate tìm Hoa Vàng (Flower 3)..."
                engageTarget(mob, "Swan Pirate", _G.SelectWeapon, false)
            else
                raceStatusText = "Đang bay đến khu Swan Pirate tìm Hoa Vàng..."
                toTarget(CFrame.new(SWAN_PIRATE_POS), function()
                    return (not _G.AutoRaceV2) or (findMob("Swan Pirate", false) ~= nil)
                end)
            end
            return
        end

        raceStatusText = string.format(
            "Đang chờ chu kỳ ngày/đêm cho Hoa còn thiếu (Xanh:%s Đỏ:%s Vàng:%s)",
            hasF1 and "✓" or "✗", hasF2 and "✓" or "✗", hasF3 and "✓" or "✗"
        )
    end

    local function findNearestSea2Chest(hrp)
        local targetChest, bestDist = nil, math.huge
        local function checkChestObj(obj)
            local part = nil
            if obj:IsA("BasePart") and string.lower(obj.Name):find("chest", 1, true) then
                part = obj
            elseif obj:IsA("Model") and string.lower(obj.Name):find("chest", 1, true) then
                for _, ch in ipairs(obj:GetDescendants()) do
                    if ch:IsA("BasePart") and ch:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                        part = ch
                        break
                    end
                end
                part = part or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
            end
            if part and part.Parent and not ignoredRaceChests[part] then
                local d = hrp and (part.Position - hrp.Position).Magnitude or 0
                if d < bestDist then
                    bestDist = d
                    targetChest = part
                end
            end
        end
        local chestFolder = workspace:FindFirstChild("ChestModels")
        if chestFolder then
            for _, obj in ipairs(chestFolder:GetChildren()) do checkChestObj(obj) end
        end
        if not targetChest then
            for _, obj in ipairs(workspace:GetChildren()) do checkChestObj(obj) end
        end
        return targetChest, bestDist
    end

    local function findEligiblePvpTargetForV3(requireAngelRace)
        local myChar = Player.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return nil, 0 end
        local bestPlayer, bestChar, bestRoot, bestDist = nil, nil, nil, math.huge
        local totalMatchingRace = 0

        for _, other in ipairs(Players:GetPlayers()) do
            if other ~= Player then
                local otherData = other:FindFirstChild("Data")
                local otherRaceVal = otherData and otherData:FindFirstChild("Race")
                local otherRace = otherRaceVal and tostring(otherRaceVal.Value or "") or ""
                local raceOk = (not requireAngelRace) or (otherRace == "Skypiea" or otherRace == "Angel")
                if raceOk then
                    totalMatchingRace = totalMatchingRace + 1
                    local oChar = other.Character
                    local oHum = oChar and oChar:FindFirstChildOfClass("Humanoid")
                    local oRoot = oChar and oChar:FindFirstChild("HumanoidRootPart")
                    local hasFF = oChar and oChar:FindFirstChildOfClass("ForceField") ~= nil
                    local inSafe = other:GetAttribute("InSafeZone") == true
                        or (oChar and oChar:GetAttribute("InSafeZone") == true)
                    local pvpOff = other:GetAttribute("PvpDisabled") == true
                        or (oChar and oChar:GetAttribute("PvpDisabled") == true)
                    if oHum and oHum.Health > 0 and oRoot and (not hasFF) and (not inSafe) and (not pvpOff) then
                        local d = (oRoot.Position - myRoot.Position).Magnitude
                        if d < bestDist then
                            bestDist = d
                            bestPlayer = other
                            bestChar = oChar
                            bestRoot = oRoot
                        end
                    end
                end
            end
        end
        return bestPlayer, totalMatchingRace, bestChar, bestRoot, bestDist
    end

    local function attemptCompleteRaceV3(race, flyToAroweIfNeeded)
        if getPlayerBeli() < 2000000 then
            raceStatusText = "Đã xong NV V3 nhưng thiếu 2.000.000 Beli (hiện có " .. tostring(getPlayerBeli()) .. " Beli)!"
            return false, "no_beli"
        end
        local okDone, resDone = invokeCommF("Wenlocktoad", "3")
        local lowRes = type(resDone) == "string" and string.lower(resDone) or ""
        if okDone and (lowRes:find("congrat", 1, true) or lowRes:find("unlock", 1, true) or lowRes:find("evolved", 1, true)) then
            cachedAroweState = -2
            raceStatusText = "🎉 Đã nâng thành công Race V3!"
            _G.AutoRaceV3 = false
            stopFarmMovement()
            notify("Nâng Tộc V3 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V3!", 7)
            return true, "done"
        end
        local _, verify3 = invokeCommF("Wenlocktoad", "1")
        if verify3 ~= nil then cachedAroweState = verify3 end
        if verify3 == -2 then
            raceStatusText = "🎉 Đã nâng thành công Race V3!"
            _G.AutoRaceV3 = false
            stopFarmMovement()
            notify("Nâng Tộc V3 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V3!", 7)
            return true, "done"
        end
        if flyToAroweIfNeeded then
            raceStatusText = "Đã hoàn thành điều kiện V3 → Đang bay về Arowe trả NV (2M Beli)..."
            local arowePos = resolveLiveNpcPos("Arowe", AROWE_POS)
            toTarget(CFrame.new(arowePos + Vector3.new(0, 3, 0)))
            task.wait(0.25)
            invokeCommF("Wenlocktoad", "3")
            task.wait(0.45)
            local _, verifyNear = invokeCommF("Wenlocktoad", "1")
            if verifyNear ~= nil then cachedAroweState = verifyNear end
            if verifyNear == -2 then
                raceStatusText = "🎉 Đã nâng thành công Race V3!"
                _G.AutoRaceV3 = false
                stopFarmMovement()
                notify("Nâng Tộc V3 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V3!", 7)
                return true, "done"
            end
        end
        return false, "pending"
    end

    local function stepRaceV3()
        local race = getRaceName()
        if race == "Draco" then
            raceStatusText = "Tộc Draco (Rồng) nâng V3 tại Dragon Wizard (Hydra Dojo Biển 3), không dùng Arowe."
            _G.AutoRaceV3 = false
            stopFarmMovement()
            notify("🐉 Nâng Tộc Draco", raceStatusText, 7)
            return
        end
        if getPlayerLevel() < 1000 then
            raceStatusText = "Cần đạt cấp 1000+, đã có Race V2 và đã hạ Don Swan để nhận NV Race V3."
            return
        end

        local now = os.clock()
        -- Nếu đang ở Biển 1 hoặc Biển 3: kiểm tra nhanh xem đã có V3/V4 chưa, nếu chưa -> tự chuyển sang Biển 2 gặp Arowe!
        if WorldSea ~= 2 then
            if hasAwakeningTool() then
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V4 (đã qua V3)!"
                _G.AutoRaceV3 = false
                stopFarmMovement()
                notify("Nâng Tộc V3", raceStatusText, 6)
                return
            end
            local okCheck, stCheck = invokeCommF("Wenlocktoad", "1")
            if okCheck and stCheck == -2 then
                cachedAroweState = -2
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V3!"
                _G.AutoRaceV3 = false
                stopFarmMovement()
                notify("Nâng Tộc V3", raceStatusText, 6)
                return
            end
            raceStatusText = "Race V3 làm tại Biển 2 (Arowe) — đang tự động chuyển sang Biển 2..."
            if (now - lastSeaTravelAt) >= 12 then
                lastSeaTravelAt = now
                if saveTeleportState then pcall(saveTeleportState) end
                notify("Nâng Tộc V3", "Đang ở Biển " .. tostring(WorldSea) .. " — tự chuyển sang Biển 2 gặp Arowe nâng V3...", 6)
                invokeCommF("TravelDressrosa")
            end
            return
        end

        -- Bước 1: Kiểm tra trực tiếp trạng thái Arowe (Wenlocktoad) — KHÔNG để lỗi kiểm tra Alchemist khóa sớm!
        if (now - lastAroweCheck) >= 3.5 then
            lastAroweCheck = now
            local okW, state = invokeCommF("Wenlocktoad", "1")
            if okW then cachedAroweState = state end

            if okW and state == -2 then
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V3!"
                _G.AutoRaceV3 = false
                stopFarmMovement()
                notify("Nâng Tộc V3", raceStatusText, 6)
                return
            end

            -- Đã xong điều kiện (state == 2) -> trả nhiệm vụ ngay!
            if state == 2 then
                local done, reason = attemptCompleteRaceV3(race, true)
                if done then return end
                if reason == "no_beli" and (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    notify("⚠️ Race V3 — Thiếu 2M Beli", raceStatusText, 6)
                    stopFarmMovement()
                end
                return
            end

            -- Chưa nhận quest (state ~= 1): thử nhận từ xa trước, nếu chưa ăn -> bay thẳng tới phòng ẩn Arowe để nhận!
            if state ~= 1 then
                invokeCommF("Wenlocktoad", "2")
                task.wait(0.35)
                local okAfter, stAfter = invokeCommF("Wenlocktoad", "1")
                if okAfter then cachedAroweState = stAfter end

                if cachedAroweState ~= 1 and cachedAroweState ~= 2 and cachedAroweState ~= -2 then
                    raceStatusText = "Đang bay tới phòng ẩn Arowe (đồi Diamond) để nhận NV Race V3..."
                    local arowePos = resolveLiveNpcPos("Arowe", AROWE_POS)
                    toTarget(CFrame.new(arowePos + Vector3.new(0, 3, 0)))
                    task.wait(0.25)
                    invokeCommF("Wenlocktoad", "1")
                    task.wait(0.20)
                    invokeCommF("Wenlocktoad", "2")
                    task.wait(0.35)
                    local okNear, stNear = invokeCommF("Wenlocktoad", "1")
                    if okNear then cachedAroweState = stNear end
                end

                if cachedAroweState == -2 then
                    raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V3!"
                    _G.AutoRaceV3 = false
                    stopFarmMovement()
                    notify("Nâng Tộc V3", raceStatusText, 6)
                    return
                elseif cachedAroweState == 2 then
                    attemptCompleteRaceV3(race, true)
                    return
                elseif cachedAroweState ~= 1 then
                    -- Chẩn đoán chính xác nguyên nhân Arowe chưa giao NV (thiếu V2 hay chưa hạ Don Swan)
                    local okV2, stV2 = invokeCommF("Alchemist", "1")
                    if okV2 then cachedAlchemistState = stV2 end
                    if okV2 and (stV2 == 0 or stV2 == 1) then
                        raceStatusText = "Chưa đạt Race V2 — hãy bật Tự nâng Tộc V2 (Alchemist) trước khi làm V3!"
                    else
                        local okZ, resZ = invokeCommF("ZQuestProgress", "Check")
                        if okZ and resZ == 0 then
                            raceStatusText = "Arowe yêu cầu hạ Boss Don Swan (Mansion) trước khi nhận NV Race V3!"
                        else
                            raceStatusText = "Arowe chưa giao NV V3 (trạng thái: " .. tostring(cachedAroweState) .. ") — kiểm tra đã có V2 & đã hạ Don Swan chưa."
                        end
                    end
                    if (now - lastRaceWarnAt) >= 15 then
                        lastRaceWarnAt = now
                        notify("⚠️ Chưa mở khóa NV Race V3", raceStatusText, 7)
                    end
                    return
                end
            end

            -- Đang làm (state == 1): định kỳ thử nộp nhanh phòng trường hợp server vừa ghi nhận xong điều kiện
            if cachedAroweState == 1 and getPlayerBeli() >= 2000000 and (now - v3TurnInAt) >= 10 then
                v3TurnInAt = now
                local done = attemptCompleteRaceV3(race, false)
                if done then return end
            end
        end

        -- Khóa an toàn: chỉ chạy nhiệm vụ tộc khi đã thực sự nhận quest Arowe (state == 1)
        if cachedAroweState ~= 1 then
            return
        end

        -- Bước 2: Thực thi đúng yêu cầu của từng Tộc tại Biển 2
        if race == "Mink" or race == "Rabbit" then
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end

            local targetChest, bestDist = findNearestSea2Chest(hrp)
            if targetChest then
                raceStatusText = string.format("Mink V3: Đang nhặt Rương (%dm · đã nhặt %d)...", math.floor(bestDist), minkChestsCollected)
                toTarget(targetChest.CFrame + Vector3.new(0, 2, 0), function()
                    return (not _G.AutoRaceV3) or (not targetChest.Parent)
                end)
                if targetChest.Parent then
                    touchPartSafely(targetChest)
                    task.wait(0.22)
                end
                if not targetChest.Parent then
                    minkChestsCollected = minkChestsCollected + 1
                    lastAroweCheck = 0
                else
                    local f = (chestFailCounts[targetChest] or 0) + 1
                    chestFailCounts[targetChest] = f
                    if f >= 3 then ignoredRaceChests[targetChest] = true end
                end
            else
                -- Tuần tra lần lượt 12 đảo Biển 2 để StreamingEnabled tải rương mới liên tục tới khi đủ 30 Rương!
                local idx = ((minkPatrolIndex - 1) % #SEA2_CHEST_PATROL_SPOTS) + 1
                local spot = SEA2_CHEST_PATROL_SPOTS[idx]
                minkPatrolIndex = minkPatrolIndex + 1
                raceStatusText = string.format("Mink V3: Tuần tra tìm Rương đảo %d/%d (đã nhặt %d)...", idx, #SEA2_CHEST_PATROL_SPOTS, minkChestsCollected)
                toTarget(CFrame.new(spot), function()
                    if not _G.AutoRaceV3 then return true end
                    local c = Player.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    return r ~= nil and findNearestSea2Chest(r) ~= nil
                end)
                task.wait(0.30)
            end
        elseif race == "Human" then
            if humanLastBossRef then
                local hHum = humanLastBossRef.Parent and humanLastBossRef:FindFirstChildOfClass("Humanoid")
                if (not humanLastBossRef.Parent) or (not hHum) or hHum.Health <= 0 then
                    humanLastBossRef = nil
                    lastAroweCheck = 0
                end
            end

            for _, entry in ipairs(V3_HUMAN_BOSSES) do
                local boss = findBoss(entry.Name, true)
                if boss then
                    if boss.Parent == ReplicatedStorage then
                        local bRoot = boss:FindFirstChild("HumanoidRootPart")
                        local pos = (bRoot and bRoot.Position) or entry.Pos
                        raceStatusText = "Human V3: Đang bay đến Boss " .. entry.Name .. "..."
                        toTarget(CFrame.new(pos + Vector3.new(0, 18, 0)), function()
                            return (not _G.AutoRaceV3) or (findBoss(entry.Name, false) ~= nil)
                        end)
                    else
                        humanLastBossRef = boss
                        raceStatusText = "Human V3: Đang đánh Boss " .. boss.Name .. "..."
                        engageTarget(boss, boss.Name, _G.SelectWeapon, false)
                    end
                    return
                end
            end

            -- Chưa thấy 3 Boss trong bộ nhớ -> tuần tra qua 3 bãi Diamond / Jeremy / Orbitus để tải vùng spawn!
            clearFarmTarget()
            local idx = ((humanPatrolIndex - 1) % #V3_HUMAN_BOSSES) + 1
            local targetEntry = V3_HUMAN_BOSSES[idx]
            humanPatrolIndex = humanPatrolIndex + 1
            raceStatusText = "Human V3: Kiểm tra bãi Boss " .. targetEntry.Name .. " (" .. idx .. "/3)..."
            toTarget(CFrame.new(targetEntry.Pos + Vector3.new(0, 26, 0)), function()
                if not _G.AutoRaceV3 then return true end
                for _, e in ipairs(V3_HUMAN_BOSSES) do
                    if findBoss(e.Name, false) ~= nil then return true end
                end
                return false
            end)
            task.wait(0.45)
        elseif race == "Fishman" or race == "Shark" then
            local seaBeasts = workspace:FindFirstChild("SeaBeasts")
            local targetSB, sbRoot = nil, nil
            if seaBeasts then
                for _, sb in ipairs(seaBeasts:GetChildren()) do
                    local alive = (type(RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE) == "function" and RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE(sb))
                    local root = sb:FindFirstChild("HumanoidRootPart") or sb.PrimaryPart or sb:FindFirstChildWhichIsA("BasePart")
                    if alive and root then
                        targetSB = sb
                        sbRoot = root
                        break
                    end
                end
            end
            if targetSB and sbRoot then
                sharkWasFighting = true
                local lastSkill = tostring(RuntimeEnv.HAOTOOL_SEABEAST_LAST_SKILL or "Full chiêu")
                raceStatusText = "Shark V3: Đang đánh Sea Beast (" .. lastSkill .. ")..."
                if type(RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST) == "function" then
                    RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST(targetSB, sbRoot)
                end
            else
                if sharkWasFighting then
                    sharkWasFighting = false
                    lastAroweCheck = 0
                    raceStatusText = "Shark V3: Đã hạ Sea Beast — đang kiểm tra trả NV Arowe..."
                    return
                end
                -- Tự mua thuyền tại bến Biển 2, lên ghế lái và tuần tra biển rộng gọi Sea Beast!
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.StepSea2BeastHunt then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.StepSea2BeastHunt()
                    raceStatusText = tostring(RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS or "Shark V3: Đang lái thuyền Biển 2 triệu hồi Sea Beast...")
                else
                    clearFarmTarget()
                    raceStatusText = "Shark V3: Chưa có Sea Beast (đang chờ triệu hồi trên Biển 2)."
                end
            end
        elseif race == "Cyborg" then
            -- Cyborg V3: tự rút trái rẻ ≤ 500k (KHÔNG đụng trái ≥ 1M), cầm trên tay, bay tới Arowe nộp + mua 2M Beli!
            local cheapTool = prepareCheapFruitForCyborgV3()
            if not cheapTool then
                raceStatusText = "Cyborg V3: Không có trái rẻ ≤ 500k trong túi/balo (bảo vệ trái ≥ 1M) — hãy cầm 1 trái rác rồi thử lại."
                if (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    notify("⚠️ Cyborg V3 — Cần Trái rác", raceStatusText, 7)
                end
                return
            end
            raceStatusText = "Cyborg V3: Đang mang " .. cheapTool.Name .. " về nộp cho Arowe (2M Beli)..."
            local arowePos = resolveLiveNpcPos("Arowe", AROWE_POS)
            toTarget(CFrame.new(arowePos + Vector3.new(0, 3, 0)))
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and cheapTool.Parent ~= char then
                pcall(function() hum:EquipTool(cheapTool) end)
                task.wait(0.25)
            end
            attemptCompleteRaceV3(race, false)
            task.wait(0.5)
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
        elseif race == "Skypiea" or race == "Angel" or race == "Ghoul" then
            local needAngel = (race == "Skypiea" or race == "Angel")
            if pvpLastTargetRef then
                local pChar = pvpLastTargetRef.Character
                local pHum = pChar and pChar:FindFirstChildOfClass("Humanoid")
                if (not pvpLastTargetRef.Parent) or (not pHum) or pHum.Health <= 0 then
                    pvpLastTargetRef = nil
                    lastAroweCheck = 0
                end
            end
            local targetPlayer, totalMatch, tChar, tRoot, tDist = findEligiblePvpTargetForV3(needAngel)
            if targetPlayer and tChar and tRoot then
                pvpLastTargetRef = targetPlayer
                if tDist > 55 then
                    raceStatusText = string.format("%s V3: Đang áp sát mục tiêu PvP %s (%dm)...", needAngel and "Angel" or "Ghoul", targetPlayer.Name, math.floor(tDist))
                    toTarget(CFrame.new(tRoot.Position + Vector3.new(0, 14, 0)), function()
                        return (not _G.AutoRaceV3) or (not tRoot.Parent)
                    end)
                else
                    raceStatusText = string.format("%s V3: Đang giao tranh PvP với %s...", needAngel and "Angel" or "Ghoul", targetPlayer.Name)
                    engageTarget(tChar, targetPlayer.Name, _G.SelectWeapon, true, true)
                end
            else
                clearFarmTarget()
                if needAngel then
                    raceStatusText = string.format("Angel V3: Hiện có %d người tộc Angel (0 người bật PvP ngoài vùng an toàn) — chờ hoặc đổi server.", totalMatch)
                else
                    raceStatusText = "Ghoul V3: Chưa có người chơi bật PvP ngoài vùng an toàn (cần hạ 5 người — tự trả NV khi đủ)."
                end
            end
        else
            raceStatusText = getRaceDisplayName(race) .. " V3: Đang chờ hoàn thành điều kiện tộc (tự trả quest khi xong)."
        end
    end

    local function stepMirageGear()
        local race = getRaceName()
        if race == "Draco" then
            raceStatusText = "Tộc Draco V4 mở khóa qua Prehistoric Island & Dragon Tether, không dùng Mirage Blue Gear."
            _G.AutoMirageGear = false
            stopFarmMovement()
            return
        end
        if WorldSea ~= 3 then
            raceStatusText = "Săn Blue Gear (V4) chỉ thực hiện tại Biển 3 (Sea 3)."
            return
        end

        local mirage, mirageLocPos = findMirageIsland()
        if not mirage and not mirageLocPos then
            blueGearNotified = false
            raceStatusText = "V4 Mirage: Chưa thấy Mirage Island trong máy chủ."
            return
        end

        if not checkHasMirrorFractal(false) and (os.clock() - lastRaceWarnAt) >= 20 then
            lastRaceWarnAt = os.clock()
            notify("⚠️ Mirage V4 — Thiếu Mirror Fractal", "Cần có Mirror Fractal (hạ Dough King) & đã gặp Sealed King mới kích sáng được Blue Gear!", 7)
        end

        -- Nếu Mirage chỉ mới hiện trong _WorldOrigin.Locations (chưa stream vào Map) -> bay lại gần để Roblox tải đảo!
        if not mirage and mirageLocPos then
            raceStatusText = "🏝️ Phát hiện Mirage Island từ xa! Đang bay tới tải đảo..."
            toTarget(CFrame.new(mirageLocPos + Vector3.new(0, 220, 0)), function()
                local m = findMirageIsland()
                return (not _G.AutoMirageGear) or (m ~= nil)
            end)
            return
        end

        -- 1. Chỉ nhặt Blue Gear khi ĐÃ HIỆN HÌNH (Transparency < 0.5)
        local gear = findBlueGear(mirage)
        if gear then
            raceStatusText = "✨ ĐÃ THẤY BLUE GEAR! Đang bay tới nhặt ngay..."
            toTarget(gear.CFrame + Vector3.new(0, 2, 0))
            touchPartSafely(gear)
            if not blueGearNotified then
                blueGearNotified = true
                notify("✨ Race V4 • Blue Gear", "Đã bay tới chạm & nhặt Blue Gear! Hãy vào Temple of Time gạt cần (Pull Lever).", 8)
            end
            return
        end

        -- 2. Chưa thấy Blue Gear -> Lên đỉnh cao nhất Mirage, đợi ban đêm, nhìn thẳng Mặt Trăng & kích Tộc V3!
        local highest = findMirageHighestPart(mirage)
        if highest then
            local standPos = highest.Position + Vector3.new(0, 6, 0)
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - standPos).Magnitude > 22 then
                raceStatusText = "🏝️ Mirage đang mở: Đang bay lên đỉnh cao nhất..."
                toTarget(CFrame.new(standPos), function()
                    return (not _G.AutoMirageGear) or (findBlueGear(mirage) ~= nil)
                end)
                return
            end
            holdWaitHover(standPos)

            if isNightTime() then
                raceStatusText = isFullMoonNow()
                    and "🌕 Mirage + Full Moon: Đang khóa camera nhìn Trăng & bật Tộc V3 kích sáng Blue Gear..."
                    or "🌙 Mirage Ban Đêm: Đang nhìn Trăng & bật Tộc V3 kích cộng hưởng Mirror Fractal..."
                pcall(function()
                    local cam = workspace.CurrentCamera
                    local moonDir = Lighting:GetMoonDirection()
                    if cam and moonDir and moonDir.Magnitude > 0 then
                        local pos = cam.CFrame.Position
                        cam.CFrame = CFrame.lookAt(pos, pos + moonDir * 100)
                    end
                end)
                local now = os.clock()
                if now - lastMirageLookAt >= 2.0 then
                    lastMirageLookAt = now
                    activateRaceAbility(true)
                end
            else
                raceStatusText = "🏝️ Đã đứng trên đỉnh Mirage — đang chờ trời tối để nhìn Trăng kích Blue Gear..."
            end
        end
    end

    -- Quét ĐÚNG thư mục Trial cụ thể (KHÔNG quét workspace.Map:GetDescendants() gây lag 1 FPS!)
    local function detectActiveTrialRoom(hrp)
        local now = os.clock()
        if cachedTrialFinish and cachedTrialFinish.Parent and (now - lastTrialScanAt) < 1.0 then
            if (cachedTrialFinish.Position - hrp.Position).Magnitude <= 1400 then
                return cachedTrialKind, cachedTrialFinish
            end
        end
        lastTrialScanAt = now
        cachedTrialKind, cachedTrialFinish = nil, nil

        local map = workspace:FindFirstChild("Map")
        if not map then return nil, nil end

        -- 1. Kiểm tra các phòng Trial đích đến (MinkTrial / SkyTrial)
        for _, folderName in ipairs({"MinkTrial", "SkyTrial"}) do
            local folder = map:FindFirstChild(folderName)
            if folder then
                local finish = folder:FindFirstChild("FinishPart", true)
                    or folder:FindFirstChild("Ceiling", true)
                    or folder:FindFirstChild("EndPoint", true)
                if finish and finish:IsA("BasePart") and (finish.Position - hrp.Position).Magnitude <= 1400 then
                    cachedTrialKind, cachedTrialFinish = folderName, finish
                    return folderName, finish
                end
            end
        end

        -- 2. Kiểm tra phòng CyborgTrial (né bom trên cao)
        local cyborgFolder = map:FindFirstChild("CyborgTrial")
        if cyborgFolder then
            local ref = cyborgFolder:FindFirstChildWhichIsA("BasePart", true)
            if ref and (ref.Position - hrp.Position).Magnitude <= 700 then
                cachedTrialKind, cachedTrialFinish = "CyborgTrial", ref
                return "CyborgTrial", ref
            end
        end

        return nil, nil
    end

    local function stepRaceTrial()
        if WorldSea ~= 3 then
            raceStatusText = "Auto Trial V4 chỉ hoạt động tại Biển 3 (Sea 3)."
            return
        end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local race = getRaceName()
        local trialKind, trialPart = detectActiveTrialRoom(hrp)

        -- 1. Phòng Trial vượt ải (Mink / Angel): bay thẳng tới FinishPart chạm đích
        if (trialKind == "MinkTrial" or trialKind == "SkyTrial") and trialPart then
            raceStatusText = "Auto Trial (" .. trialKind .. "): Đang bay thẳng tới đích vượt ải!"
            toTarget(trialPart.CFrame + Vector3.new(0, 3, 0))
            touchPartSafely(trialPart)
            return
        end

        -- 2. Phòng Cyborg Trial: bay lơ lửng cao né toàn bộ bom rơi!
        if trialKind == "CyborgTrial" and trialPart then
            local safeBombPos = Vector3.new(trialPart.Position.X, trialPart.Position.Y + 65, trialPart.Position.Z)
            raceStatusText = "Auto Trial (Cyborg): Đang bay cao né bom an toàn..."
            if (hrp.Position - safeBombPos).Magnitude > 25 then
                toTarget(CFrame.new(safeBombPos))
            else
                holdWaitHover(safeBombPos)
            end
            return
        end

        -- 3. Phòng Shark (Fishman) Trial: tiêu diệt Sea Beast trong phòng Trial bằng full chiêu đa vũ khí
        if race == "Fishman" or race == "Shark" then
            local seaBeasts = workspace:FindFirstChild("SeaBeasts")
            if seaBeasts then
                for _, sb in ipairs(seaBeasts:GetChildren()) do
                    local root = sb:FindFirstChild("HumanoidRootPart") or sb.PrimaryPart or sb:FindFirstChildWhichIsA("BasePart")
                    local alive = (type(RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE) == "function" and RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE(sb))
                    if alive and root and (root.Position - hrp.Position).Magnitude <= 1200 then
                        local lastSkill = tostring(RuntimeEnv.HAOTOOL_SEABEAST_LAST_SKILL or "Full chiêu")
                        raceStatusText = "Auto Trial (Shark): Đang đánh Trial Sea Beast (" .. lastSkill .. ")..."
                        if type(RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST) == "function" then
                            RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST(sb, root)
                        end
                        return
                    end
                end
            end
        end

        -- 4. Phòng Trial đánh quái (Human / Ghoul): tự đánh quái gần nhất trong bán kính 700 studs
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            local closest, bestDist = nil, 700
            for _, mob in ipairs(enemies:GetChildren()) do
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local root = mob:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and root then
                    local d = (root.Position - hrp.Position).Magnitude
                    if d < bestDist then
                        bestDist = d
                        closest = mob
                    end
                end
            end
            if closest then
                raceStatusText = "Auto Trial: Đang tiêu diệt " .. closest.Name .. "..."
                engageTarget(closest, closest.Name, _G.SelectWeapon, false)
                return
            end
        end

        clearFarmTarget()
        raceStatusText = isFullMoonNow()
            and "🌕 Full Moon! Đứng trước Cửa Trial đúng Tộc & bấm kích hoạt Tộc V3 để mở phòng Trial!"
            or "Auto Trial V4: Đang chờ vào phòng Trial (dùng nút Di chuyển tới Cửa Tộc trước giờ Full Moon)."
    end

    -- ====== HỆ THỐNG TỰ KIẾM KEY RÂU ĐEN (FIST OF DARKNESS) & TỰ SĂN TỘC CYBORG TRỌN GÓI (BIỂN 2) ======
    local stepFistOfDarkness, stepCyborgUnlock, checkCyborgFistStatus, resetCyborgFistState
    do
        local HOT_COLD_LAB_POS    = Vector3.new(-6438.735, 250.645, -4501.507)
        local CYBORG_SECRET_POS   = Vector3.new(-6214, 16, -5048)
        local DARK_ARENA_PED_POS  = Vector3.new(3780, 16, -3499)
        local DARKBEARD_SPAWN_POS = Vector3.new(3876, 28, -3820)
        local CAFE_SAFE_HOVER_POS = Vector3.new(-380, 130, 290)

        local FIST_KEYWORDS = { "fist of darkness", "nắm đấm bóng tối", "nam dam bong toi", "nắm đấm đen" }
        local CORE_KEYWORDS = { "core brain", "lõi não", "loi nao" }

        local fistPatrolIdx = 1
        local fistSweepStartIdx = 1
        local fistSweepSteps = 0
        local fistSweepDoneAt = 0
        local fistFoundNotified = false
        local fistDarkbeardSummoned = false
        local lastCyborgTrainerCheckAt = 0
        local cyborgRoomUnlocked = false
        local lastCyborgWarnAt = 0
        local lastCyborgClickAt = 0
        local huntIgnoredFruits = setmetatable({}, { __mode = "k" })
        local huntFruitFails = setmetatable({}, { __mode = "k" })

        local function getFragmentsCount()
            local data = getPlayerData()
            local f = data and data:FindFirstChild("Fragments")
            return f and tonumber(f.Value) or 0
        end

        local function findBagToolByKeywords(keywords)
            local char = Player.Character
            local bp = Player:FindFirstChildOfClass("Backpack")
            for _, cont in ipairs({ char, bp }) do
                if cont then
                    for _, item in ipairs(cont:GetChildren()) do
                        if item:IsA("Tool") then
                            local low = string.lower(tostring(item.Name or ""))
                            for _, kw in ipairs(keywords) do
                                if low:find(kw, 1, true) then
                                    return item
                                end
                            end
                        end
                    end
                end
            end
            return nil
        end

        local function findCollectableFruitForHunt()
            if type(getSpawnedFruits) ~= "function" or type(getFruitHandle) ~= "function" then
                return nil, nil, math.huge
            end
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local bestFruit, bestHandle, bestDist = nil, nil, math.huge
            for _, fruit in ipairs(getSpawnedFruits(false)) do
                if fruit and fruit.Parent and not huntIgnoredFruits[fruit] then
                    local handle = getFruitHandle(fruit)
                    if handle and handle:IsDescendantOf(workspace) then
                        local d = hrp and (handle.Position - hrp.Position).Magnitude or 0
                        if d < bestDist then
                            bestDist = d
                            bestFruit = fruit
                            bestHandle = handle
                        end
                    end
                end
            end
            return bestFruit, bestHandle, bestDist
        end

        local function collectAndStoreSpawnedFruitStep(prefix)
            if not (_G.CyborgCollectFruit ~= false or _G.AutoCollectFruit == true) then
                return false
            end
            -- Bảo vệ Fist of Darkness / Core Brain: nếu đang cầm trên người thì ưu tiên nạp máy ngay, không rẽ đi nhặt trái!
            if findBagToolByKeywords(FIST_KEYWORDS) or findBagToolByKeywords(CORE_KEYWORDS) then
                return false
            end

            local fruit, handle, dist = findCollectableFruitForHunt()
            if not fruit or not handle then return false end

            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hrp or not hum then return false end

            -- Bật khỏi ghế thuyền nếu đang ngồi trên thuyền săn Sea Beast
            if hum.Sit or hum.SeatPart ~= nil then
                pcall(function()
                    local sp = hum.SeatPart
                    local sw = sp and sp:FindFirstChild("SeatWeld")
                    if sw then sw:Destroy() end
                    hum.Sit = false
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                    hrp.CFrame = hrp.CFrame + Vector3.new(0, 22, 0)
                end)
                task.wait(0.08)
            end

            -- Nếu đang sát mặt nước/dưới nước -> nổi thẳng lên cao trước khi bay tới Trái
            if hrp.Position.Y < 4 and handle.Position.Y > 6 then
                toTarget(CFrame.new(hrp.Position.X, 26, hrp.Position.Z))
            end

            local fruitName = tostring(fruit.Name or "Blox Fruit")
            local isPickedFn = RuntimeEnv.HAOTOOL_IS_FRUIT_PICKED_OR_GONE
            local function isGone()
                if type(isPickedFn) == "function" and isPickedFn(fruit) then return true end
                if not fruit.Parent then return true end
                return getFruitHandle(fruit) == nil
            end

            raceStatusText = string.format("%s • 🍎 Phát hiện %s (%dm) — đang bay nhặt & cất kho...", prefix, fruitName, math.floor(dist))
            toTarget(CFrame.new(handle.Position + Vector3.new(0, 1.5, 0)), function()
                return (not (_G.AutoCyborgRace or _G.AutoFistOfDarkness)) or isGone()
            end)

            local pickedUp = isGone()
            if not pickedUp then
                task.wait(0.08)
                pickedUp = isGone() or (type(touchFruit) == "function" and touchFruit(fruit))
            end

            if pickedUp or isGone() then
                notify("🍎 Đã nhặt Trái khi săn", fruitName .. " — đang cất an toàn vào Kho...", 4)
                if dismissFruitPromptDialog then dismissFruitPromptDialog() end
                -- Đợi 0.50s chống crash Delta X (RightGrip settle) + hết cửa sổ yên tĩnh kho nếu vừa hop phòng
                task.wait(0.50)
                local waitQuietEnd = math.min(os.clock() + 5.0, RuntimeEnv.HAOTOOL_INV_QUIET_UNTIL or 0)
                while os.clock() < waitQuietEnd and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    task.wait(0.20)
                end
                if dismissFruitPromptDialog then dismissFruitPromptDialog() end
                if FruitStorage and FruitStorage.StoreNow then
                    pcall(function() FruitStorage.StoreNow(false) end)
                end
                task.wait(0.25)
                -- Nếu trái bị trùng kho không cất được -> bỏ cầm xuống Balo để tránh chạm nhầm hộp thoại ăn trái
                pcall(function()
                    local cNow = Player.Character
                    local hNow = cNow and cNow:FindFirstChildOfClass("Humanoid")
                    local eq = cNow and cNow:FindFirstChildOfClass("Tool")
                    if eq and hNow then
                        local ln = string.lower(tostring(eq.Name or ""))
                        if eq:FindFirstChild("EatRemote") or ln:find("fruit", 1, true) or ln:find("trái", 1, true) then
                            hNow:UnequipTools()
                        end
                    end
                end)
                return true
            end

            local fails = (huntFruitFails[fruit] or 0) + 1
            huntFruitFails[fruit] = fails
            if fails >= 3 then
                huntIgnoredFruits[fruit] = true
            end
            return true
        end

        local function hasLawMicrochipInBag()
            local char = Player.Character
            local bp = Player:FindFirstChildOfClass("Backpack")
            for _, cont in ipairs({ char, bp }) do
                if cont then
                    for _, item in ipairs(cont:GetChildren()) do
                        if item:IsA("Tool") then
                            local low = string.lower(tostring(item.Name or ""))
                            if low == "microchip" or (low:find("microchip", 1, true) and not low:find("special", 1, true)) then
                                return true
                            end
                        end
                    end
                end
            end
            return false
        end

        local function findHotColdOrderButton()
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
                part = btnMain and btnMain:IsA("BasePart") and btnMain or raidSummon:FindFirstChildWhichIsA("BasePart", true)
            end
            return detector, part
        end

        local function insertToolIntoOrderMachine(toolObj, labelText)
            local now = os.clock()
            if (now - lastCyborgClickAt) < 1.5 then return false end
            lastCyborgClickAt = now

            local detector, btnPart = findHotColdOrderButton()
            if not detector then
                raceStatusText = labelText .. " — đang bay tới Phòng Lab Hot & Cold..."
                toTarget(CFrame.new(HOT_COLD_LAB_POS), function()
                    return (not _G.AutoCyborgRace) or (findHotColdOrderButton() ~= nil)
                end)
                task.wait(0.45)
                detector, btnPart = findHotColdOrderButton()
            end

            if not detector then
                raceStatusText = labelText .. " — chưa thấy nút RaidSummon tại Hot & Cold Lab."
                return false
            end

            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if btnPart and btnPart:IsA("BasePart") and hrp and (hrp.Position - btnPart.Position).Magnitude > 14 then
                raceStatusText = labelText .. " — đang áp sát máy Order..."
                toTarget(btnPart.CFrame * CFrame.new(0, 2, 0))
                task.wait(0.2)
            end

            if toolObj and toolObj.Parent and hum and toolObj.Parent ~= char then
                pcall(function() hum:EquipTool(toolObj) end)
                task.wait(0.25)
            end

            local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
                or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
                or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)
            if type(clickFn) == "function" then
                pcall(function() clickFn(detector) end)
                task.wait(0.65)
                return true
            end
            return false
        end

        local function findDarkArenaPedestal()
            local map = workspace:FindFirstChild("Map")
            if map then
                for _, folderName in ipairs({ "DarkbeardArena", "Dark Arena" }) do
                    local f = map:FindFirstChild(folderName)
                    if f then
                        for _, desc in ipairs(f:GetDescendants()) do
                            if desc:IsA("BasePart") then
                                local ln = string.lower(desc.Name)
                                if ln:find("pedestal", 1, true) or ln:find("altar", 1, true) or ln:find("summon", 1, true) or desc:FindFirstChildOfClass("TouchTransmitter") ~= nil then
                                    if (desc.Position - DARK_ARENA_PED_POS).Magnitude <= 350 then
                                        return desc
                                    end
                                end
                            end
                        end
                    end
                end
            end
            return nil
        end

        local function runFistHuntStep(prefix, allowHop, forceChestHop)
            local fistTool = findBagToolByKeywords(FIST_KEYWORDS)
            if fistTool then
                return "has_fist", fistTool
            end

            -- Ưu tiên nhặt & cất ngay mọi Trái Ác Quỷ xuất hiện trên bản đồ trước khi tiếp tục quét rương / đổi server!
            if collectAndStoreSpawnedFruitStep(prefix) then
                return "fruit", nil
            end

            local method = tostring(_G.FistHuntMethod or "Hybrid (Quét Rương 1 vòng → Săn Sea Beast Biển 2)")
            local isChestHop = (forceChestHop == true) or method:find("Server Hop", 1, true) or method:find("Đổi server", 1, true)
            local isSeaBeastOnly = (not forceChestHop) and method:find("Sea Beast", 1, true) and not method:find("Hybrid", 1, true)
            local now = os.clock()

            -- Chế độ Hybrid: quét xong 1 vòng 12 đảo Biển 2 (tốn ~45s để bắt rương 4h nếu server đã già) -> chuyển sang lái thuyền săn Sea Beast liên tục (quét lại rương mỗi 15 phút)!
            local useSeaBeastPhase = isSeaBeastOnly
                or ((not isChestHop) and fistSweepDoneAt > 0 and (now - fistSweepDoneAt) < 900)

            if useSeaBeastPhase then
                if RuntimeEnv.HAOTOOL_SEA_HUNT and RuntimeEnv.HAOTOOL_SEA_HUNT.StepSea2BeastHunt then
                    RuntimeEnv.HAOTOOL_SEA_HUNT.StepSea2BeastHunt()
                    raceStatusText = prefix .. " • " .. tostring(RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS or "Đang săn Sea Beast Biển 2...")
                else
                    raceStatusText = prefix .. " • Đang tìm Sea Beast Biển 2..."
                end
                return "hunting_sb", nil
            end

            -- Pha quét Rương toàn bộ 12 đảo Biển 2
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return "no_char", nil end

            local targetChest, bestDist = findNearestSea2Chest(hrp)
            if targetChest then
                raceStatusText = string.format("%s • Đang nhặt Rương (%dm)...", prefix, math.floor(bestDist))
                toTarget(targetChest.CFrame + Vector3.new(0, 2, 0), function()
                    return (not (_G.AutoFistOfDarkness or _G.AutoCyborgRace)) or (not targetChest.Parent)
                end)
                if targetChest.Parent then
                    touchPartSafely(targetChest)
                    task.wait(0.22)
                end
                if findBagToolByKeywords(FIST_KEYWORDS) then
                    return "has_fist", findBagToolByKeywords(FIST_KEYWORDS)
                end
                if targetChest.Parent then
                    local f = (chestFailCounts[targetChest] or 0) + 1
                    chestFailCounts[targetChest] = f
                    if f >= 3 then ignoredRaceChests[targetChest] = true end
                end
                return "chest", nil
            end

            local idx = ((fistPatrolIdx - 1) % #SEA2_CHEST_PATROL_SPOTS) + 1
            local spot = SEA2_CHEST_PATROL_SPOTS[idx]
            fistPatrolIdx = fistPatrolIdx + 1
            fistSweepSteps = fistSweepSteps + 1

            raceStatusText = string.format("%s • Quét Rương đảo %d/%d...", prefix, idx, #SEA2_CHEST_PATROL_SPOTS)
            toTarget(CFrame.new(spot), function()
                if not (_G.AutoFistOfDarkness or _G.AutoCyborgRace) then return true end
                if findBagToolByKeywords(FIST_KEYWORDS) then return true end
                if (_G.CyborgCollectFruit ~= false or _G.AutoCollectFruit == true) and findCollectableFruitForHunt() ~= nil then
                    return true
                end
                local c = Player.Character
                local r = c and c:FindFirstChild("HumanoidRootPart")
                return r ~= nil and findNearestSea2Chest(r) ~= nil
            end)
            task.wait(0.25)

            if fistSweepSteps >= #SEA2_CHEST_PATROL_SPOTS then
                fistSweepSteps = 0
                fistSweepDoneAt = os.clock()
                if isChestHop and allowHop and (not findBagToolByKeywords(FIST_KEYWORDS)) then
                    -- Kiểm tra lần cuối & nhặt sạch toàn bộ Trái Ác Quỷ còn trên bản đồ rồi cất vào Kho TRƯỚC khi Hop Server!
                    for _ = 1, 4 do
                        if not (_G.AutoFistOfDarkness or _G.AutoCyborgRace) then return "stopped", nil end
                        if findBagToolByKeywords(FIST_KEYWORDS) then
                            return "has_fist", findBagToolByKeywords(FIST_KEYWORDS)
                        end
                        if not collectAndStoreSpawnedFruitStep(prefix) then
                            break
                        end
                    end
                    if FruitStorage and FruitStorage.StoreNow then
                        pcall(function() FruitStorage.StoreNow(false) end)
                        task.wait(0.35)
                    end
                    if (_G.AutoFistOfDarkness or _G.AutoCyborgRace) and (not findBagToolByKeywords(FIST_KEYWORDS)) then
                        raceStatusText = prefix .. " • Đã quét sạch 12 đảo Biển 2 chưa thấy Fist — đang Hop Server mới..."
                        notify("🔄 Đổi Server quét Rương", prefix .. " • Đã quét xong 12 đảo Biển 2, đang nhảy phòng mới...", 4)
                        task.wait(0.8)
                        if type(serverHop) == "function" then
                            serverHop(false)
                        end
                    end
                end
            end
            return "patrol", nil
        end

        stepFistOfDarkness = function()
            if getPlayerLevel() < 700 then
                raceStatusText = "Key Râu Đen (Fist of Darkness) chỉ có tại Biển 2 — cần cấp 700+."
                return
            end
            local now = os.clock()
            if WorldSea ~= 2 then
                raceStatusText = "Key Râu Đen ở Biển 2 — đang tự động chuyển sang Biển 2..."
                if (now - lastSeaTravelAt) >= 12 then
                    lastSeaTravelAt = now
                    if saveTeleportState then pcall(saveTeleportState) end
                    notify("☠️ Kiếm Key Râu Đen", "Đang tự động chuyển sang Biển 2 (Dressrosa) để săn Fist of Darkness...", 6)
                    invokeCommF("TravelDressrosa")
                end
                return
            end

            -- Nếu vừa triệu hồi Râu Đen -> đánh hạ Râu Đen ngay!
            if fistDarkbeardSummoned then
                local dbBoss = findBoss("Darkbeard", true)
                if dbBoss then
                    if dbBoss.Parent == ReplicatedStorage then
                        local bRoot = dbBoss:FindFirstChild("HumanoidRootPart")
                        toTarget(CFrame.new(((bRoot and bRoot.Position) or DARKBEARD_SPAWN_POS) + Vector3.new(0, 18, 0)))
                    else
                        raceStatusText = "☠️ Đang tiêu diệt Boss Râu Đen (Darkbeard) vừa triệu hồi..."
                        engageTarget(dbBoss, dbBoss.Name, _G.SelectWeapon, true)
                    end
                    return
                else
                    fistDarkbeardSummoned = false
                    fistFoundNotified = false
                end
            end

            local fistTool = findBagToolByKeywords(FIST_KEYWORDS)
            if fistTool then
                if not fistFoundNotified then
                    fistFoundNotified = true
                    notify("☠️ ĐÃ CÓ KEY RÂU ĐEN (FIST OF DARKNESS)!", "Đã nhận được Fist of Darkness trong Balo!", 10)
                end

                if _G.AutoSummonDarkbeardWithFist == true then
                    raceStatusText = "☠️ Đang mang Fist of Darkness tới Dark Arena triệu hồi Râu Đen..."
                    local ped = findDarkArenaPedestal()
                    local pedPos = (ped and ped.Position) or DARK_ARENA_PED_POS
                    local char = Player.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if hrp and (hrp.Position - pedPos).Magnitude > 14 then
                        toTarget(CFrame.new(pedPos + Vector3.new(0, 3, 0)))
                        return
                    end
                    if hum and fistTool.Parent ~= char then
                        pcall(function() hum:EquipTool(fistTool) end)
                        task.wait(0.25)
                    end
                    if ped then
                        touchPartSafely(ped)
                    else
                        pcall(function()
                            if hrp then hrp.CFrame = CFrame.new(pedPos + Vector3.new(0, 1.5, 0)) end
                        end)
                    end
                    task.wait(0.6)
                    if (not findBagToolByKeywords(FIST_KEYWORDS)) or findBoss("Darkbeard", true) ~= nil then
                        fistDarkbeardSummoned = true
                        notify("☠️ ĐÃ TRIỆU HỒI RÂU ĐEN!", "Đã đặt Key tại Dark Arena — đang bay vào hạ Darkbeard!", 8)
                    end
                    return
                end

                -- Giữ an toàn Fist of Darkness (bay cao trên Cafe & tắt tự động săn để tránh chết/đổi server làm mất Key!)
                raceStatusText = "✅ ĐÃ CÓ KEY RÂU ĐEN (Fist of Darkness) — đang treo an toàn trên Cafe!"
                toTarget(CFrame.new(CAFE_SAFE_HOVER_POS))
                holdWaitHover(CAFE_SAFE_HOVER_POS)
                _G.AutoFistOfDarkness = false
                if Fluent and Fluent.Options and Fluent.Options.AutoFistOfDarknessToggle and Fluent.Options.AutoFistOfDarknessToggle.SetValue then
                    pcall(function() Fluent.Options.AutoFistOfDarknessToggle:SetValue(false) end)
                end
                return
            end

            fistFoundNotified = false
            runFistHuntStep("Key Râu Đen", true)
        end

        stepCyborgUnlock = function()
            local race = getRaceName()
            if race == "Cyborg" then
                raceStatusText = "🎉 Bạn đã sở hữu Tộc Cyborg!"
                _G.AutoCyborgRace = false
                stopFarmMovement()
                notify("🤖 Tộc Cyborg", "Chúc mừng! Bạn đã mở khóa & đổi sang Tộc Cyborg thành công!", 8)
                return
            end

            if getPlayerLevel() < 700 then
                raceStatusText = "Săn Tộc Cyborg chỉ làm tại Biển 2 — cần cấp 700+."
                return
            end

            local now = os.clock()
            if WorldSea ~= 2 then
                raceStatusText = "Săn Tộc Cyborg ở Biển 2 (Hot & Cold) — đang tự động chuyển sang Biển 2..."
                if (now - lastSeaTravelAt) >= 12 then
                    lastSeaTravelAt = now
                    if saveTeleportState then pcall(saveTeleportState) end
                    notify("🤖 Săn Tộc Cyborg", "Đang tự động chuyển sang Biển 2 (Dressrosa) để làm chuỗi mở khóa Cyborg...", 6)
                    invokeCommF("TravelDressrosa")
                end
                return
            end

            -- Bước 0: Kiểm tra CyborgTrainer xem cửa bí mật đã mở sẵn từ trước chưa
            if (not cyborgRoomUnlocked) and (now - lastCyborgTrainerCheckAt) >= 10 then
                lastCyborgTrainerCheckAt = now
                local okC, resC = invokeCommF("CyborgTrainer", "Check")
                if okC then
                    local lowC = type(resC) == "string" and string.lower(resC) or ""
                    if resC == 1 or resC == 2 or resC == true or lowC:find("2,500", 1, true) or lowC:find("cyborg", 1, true) or lowC:find("fragment", 1, true) then
                        cyborgRoomUnlocked = true
                    end
                end
            end

            -- Bước cuối: Cửa bí mật đã mở -> mua Tộc Cyborg (2.500 Fragments)!
            if cyborgRoomUnlocked then
                local frags = getFragmentsCount()
                if frags < 2500 then
                    raceStatusText = string.format("🤖 Cửa bí mật Cyborg đã mở! Cần 2.500 Fragments để mua Tộc (hiện có %d Fragments).", frags)
                    if (now - lastCyborgWarnAt) >= 15 then
                        lastCyborgWarnAt = now
                        notify("🤖 Tộc Cyborg — Thiếu Fragments", raceStatusText, 7)
                    end
                    stopFarmMovement()
                    return
                end
                raceStatusText = "🤖 Đang tới phòng bí mật Hot & Cold mua Tộc Cyborg (2.500 Fragments)..."
                toTarget(CFrame.new(CYBORG_SECRET_POS))
                task.wait(0.35)
                invokeCommF("CyborgTrainer", "Check")
                task.wait(0.2)
                invokeCommF("CyborgTrainer", "Buy")
                task.wait(0.6)
                if getRaceName() == "Cyborg" then
                    raceStatusText = "🎉 ĐÃ MỞ KHÓA & ĐỔI SANG TỘC CYBORG THÀNH CÔNG!"
                    _G.AutoCyborgRace = false
                    stopFarmMovement()
                    notify("🤖 ĐÃ CÓ TỘC CYBORG!", "Chúc mừng bạn đã mua thành công Tộc Người Máy (Cyborg)!", 10)
                end
                return
            end

            -- Bước 3: Nếu đang có Core Brain trong Balo -> nạp ngay vào máy Order để mở cửa bí mật!
            local coreTool = findBagToolByKeywords(CORE_KEYWORDS)
            if coreTool then
                raceStatusText = "🧠 Đã có Core Brain → Đang mang vào máy Hot & Cold mở cửa bí mật Cyborg..."
                insertToolIntoOrderMachine(coreTool, "🧠 Nạp Core Brain")
                task.wait(0.5)
                if not findBagToolByKeywords(CORE_KEYWORDS) then
                    cyborgRoomUnlocked = true
                    _G.CyborgFistInserted = true
                    notify("🧠 ĐÃ NẠP CORE BRAIN!", "Cửa cầu thang bí mật Cyborg đã mở — đang tự mua Tộc Cyborg (2.500 Fragments)!", 9)
                end
                return
            end

            -- Bước 1: Chưa nạp Fist of Darkness vào máy Order
            if _G.CyborgFistInserted ~= true then
                local fistTool = findBagToolByKeywords(FIST_KEYWORDS)
                if fistTool then
                    raceStatusText = "☠️ Đã có Fist of Darkness → Đang nạp vào máy Order (Hot & Cold)..."
                    insertToolIntoOrderMachine(fistTool, "☠️ Nạp Fist of Darkness")
                    task.wait(0.5)
                    if not findBagToolByKeywords(FIST_KEYWORDS) then
                        _G.CyborgFistInserted = true
                        if Fluent and Fluent.Options and Fluent.Options.CyborgFistInsertedToggle and Fluent.Options.CyborgFistInsertedToggle.SetValue then
                            pcall(function() Fluent.Options.CyborgFistInsertedToggle:SetValue(true) end)
                        end
                        notify("⚡ ĐÃ NẠP FIST OF DARKNESS!", "Đã lưu vĩnh viễn vào máy Order! Đang tự chuyển sang Raid Law săn Core Brain!", 9)
                    end
                    return
                end

                -- Chưa có Fist of Darkness -> chạy bộ săn Fist (mặc định quét Rương 12 đảo + Hop Server + nhặt Trái nếu bật!)
                local doChestHop = (_G.CyborgChestHop == true)
                runFistHuntStep("🤖 Cyborg [Bước 1/3: Kiếm Fist]", doChestHop, doChestHop)
                return
            end

            -- Bước 2: Đã nạp Fist of Darkness -> tự Raid Law (Order Boss) liên tục tới khi rơi Core Brain!
            local frags = getFragmentsCount()
            local orderAlive = findBoss("Order", true) ~= nil
            if (not orderAlive) and collectAndStoreSpawnedFruitStep("🤖 Cyborg") then
                return
            end
            if (not orderAlive) and (not hasLawMicrochipInBag()) and frags < 1000 then
                raceStatusText = string.format("🤖 Cyborg [Bước 2/3: Raid Law] — Cần ≥ 1.000 Fragments mua Chip (hiện có %d Fragments).", frags)
                if (now - lastCyborgWarnAt) >= 15 then
                    lastCyborgWarnAt = now
                    notify("🤖 Săn Cyborg — Thiếu Fragments", raceStatusText, 7)
                end
                stopFarmMovement()
                return
            end

            raceStatusText = orderAlive
                and "🤖 Cyborg [Bước 2/3]: Đang tiêu diệt Boss Order (Law Raid) săn Core Brain..."
                or "🤖 Cyborg [Bước 2/3]: Đang mua Chip & triệu hồi Boss Order (1.000 Fragments)..."
            if type(stepLawRaid) == "function" then
                stepLawRaid(false)
            end
        end

        checkCyborgFistStatus = function()
            local fist = findBagToolByKeywords(FIST_KEYWORDS) ~= nil
            local core = findBagToolByKeywords(CORE_KEYWORDS) ~= nil
            local frags = getFragmentsCount()
            local roomStr = cyborgRoomUnlocked and "Đã mở ✓" or "Chưa kiểm tra/chưa mở"
            if WorldSea == 2 and not cyborgRoomUnlocked then
                local okC, resC = invokeCommF("CyborgTrainer", "Check")
                if okC and (resC == 1 or resC == 2 or resC == true) then
                    cyborgRoomUnlocked = true
                    roomStr = "Đã mở ✓"
                end
            end
            return string.format(
                "Tộc hiện tại: %s | Fragments: %d\nFist of Darkness (Key Râu Đen): %s\nĐã nạp Fist vào máy Order: %s\nCore Brain: %s | Phòng bí mật Cyborg: %s\nTrạng thái: %s",
                getRaceDisplayName(getRaceName()),
                frags,
                fist and "Đang giữ trong Balo ✓" or "Chưa có ✗",
                _G.CyborgFistInserted == true and "Đã nạp ✓" or "Chưa nạp",
                core and "Đang giữ trong Balo ✓" or "Chưa có ✗",
                roomStr,
                raceStatusText
            )
        end

        resetCyborgFistState = function()
            fistSweepSteps = 0
            fistSweepDoneAt = 0
            fistFoundNotified = false
            fistDarkbeardSummoned = false
            lastCyborgTrainerCheckAt = 0
            lastCyborgWarnAt = 0
        end
    end

    function RaceModule.GetRaceDisplay()
        return getRaceDisplayName(getRaceName())
    end

    function RaceModule.CheckFullStatus()
        local race = getRaceName()
        local tier = detectRaceTierLabel(true)
        local mirror = WorldSea == 3 and (checkHasMirrorFractal(true) and "Có ✓" or "Chưa có ✗") or "N/A"
        local mObj, mPos = findMirageIsland()
        local mirageStr = (mObj or mPos) and "Đang xuất hiện ✓" or "Không có"
        local moonStr = isFullMoonNow() and "🌕 FULL MOON!" or (isNightTime() and "🌙 Ban đêm" or "☀️ Ban ngày")
        return string.format(
            "Tộc: %s [%s]\nThời gian: %s | Mirage: %s\nMirror Fractal: %s | Beli: %s\nTrạng thái: %s",
            getRaceDisplayName(race), tier, moonStr, mirageStr, mirror, tostring(getPlayerBeli()), raceStatusText
        )
    end

    function RaceModule.GetShortStatus()
        return raceStatusText
    end

    function RaceModule.ResetProbe()
        lastAroweCheck = 0
        lastAlchemistCheck = 0
        lastRaceWarnAt = 0
        lastSeaTravelAt = 0
        v3TurnInAt = 0
        if resetCyborgFistState then resetCyborgFistState() end
    end

    function RaceModule.CheckCyborgFistStatus()
        if checkCyborgFistStatus then
            return checkCyborgFistStatus()
        end
        return raceStatusText
    end

    function RaceModule.GetStatus()
        local tier = detectRaceTierLabel(false)
        local moonTag = isFullMoonNow() and " • 🌕 FULL MOON" or ""
        return "Tộc hiện tại: " .. getRaceDisplayName(getRaceName()) .. " [" .. tier .. "]" .. moonTag .. "\n" .. raceStatusText
    end

    function RaceModule.ActivateAbility()
        return activateRaceAbility(true)
    end

    function RaceModule.TeleportTo(key)
        task.spawn(function()
            if key == "Alchemist" then
                if WorldSea ~= 2 then notify("Nâng Tộc", "Alchemist ở Biển 2 (Sea 2).", 4); return end
                local pos = resolveLiveNpcPos("Alchemist", ALCHEMIST_POS)
                manualTeleportTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
                invokeCommF("Alchemist", "1")
                notify("Nâng Tộc V2", "Đã bay tới NPC Alchemist (Green Zone).", 4)
            elseif key == "Arowe" then
                if WorldSea ~= 2 then notify("Nâng Tộc", "Arowe ở Biển 2 (Sea 2).", 4); return end
                local pos = resolveLiveNpcPos("Arowe", AROWE_POS)
                manualTeleportTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
                invokeCommF("Wenlocktoad", "1")
                notify("Nâng Tộc V3", "Đã bay tới NPC Arowe (phòng ẩn đồi Diamond).", 4)
            elseif key == "TempleOfTime" then
                if WorldSea ~= 3 then notify("Race V4", "Temple of Time ở Biển 3 (Sea 3).", 4); return end
                invokeCommF("requestEntrance", TEMPLE_OF_TIME_POS)
                task.wait(0.45)
                manualTeleportTo(CFrame.new(TEMPLE_OF_TIME_POS))
                notify("Race V4", "Đã di chuyển tới Temple of Time.", 4)
            elseif key == "GreatTree" then
                if WorldSea ~= 3 then notify("Race V4", "Great Tree ở Biển 3 (Sea 3).", 4); return end
                manualTeleportTo(CFrame.new(GREAT_TREE_TOP_POS))
                notify("Race V4", "Đã bay lên đỉnh Great Tree.", 4)
            elseif key == "Lever" then
                if WorldSea ~= 3 then notify("Race V4", "Cần gạt (Lever) ở Temple of Time (Sea 3).", 4); return end
                invokeCommF("requestEntrance", TEMPLE_OF_TIME_POS)
                task.wait(0.45)
                manualTeleportTo(CFrame.new(LEVER_POS))
                -- Thử tự tương tác với Lever tại Temple of Time nếu đã có Blue Gear
                local map = workspace:FindFirstChild("Map")
                local tot = map and map:FindFirstChild("Temple of Time")
                local lever = tot and (tot:FindFirstChild("Lever", true) or tot:FindFirstChild("PullLever", true))
                if lever then
                    local lp = lever:IsA("BasePart") and lever or lever:FindFirstChildWhichIsA("BasePart", true)
                    if lp then touchPartSafely(lp) end
                end
                notify("Race V4", "Đã tới vị trí Cần Gạt (Pull Lever) tại Temple of Time.", 5)
            elseif key == "RaceDoor" then
                if WorldSea ~= 3 then notify("Race V4", "Cửa Trial ở Temple of Time (Sea 3).", 4); return end
                local race = getRaceName()
                local pos = RACE_DOOR_POS[race] or TEMPLE_OF_TIME_POS
                invokeCommF("requestEntrance", TEMPLE_OF_TIME_POS)
                task.wait(0.45)
                manualTeleportTo(CFrame.new(pos))
                notify("Race V4", "Đã tới cửa Trial của tộc " .. getRaceDisplayName(race) .. ".", 4)
            elseif key == "MirageTop" then
                local mirage, mirageLocPos = findMirageIsland()
                if not mirage and mirageLocPos then
                    manualTeleportTo(CFrame.new(mirageLocPos + Vector3.new(0, 220, 0)))
                    task.wait(0.8)
                    mirage = findMirageIsland()
                end
                local highest = findMirageHighestPart(mirage)
                if highest then
                    manualTeleportTo(highest.CFrame + Vector3.new(0, 8, 0))
                    notify("Race V4 • Mirage", "Đã bay lên đỉnh cao nhất Mirage Island.", 4)
                else
                    notify("Race V4 • Mirage", "Hiện chưa có Mirage Island trong server.", 4)
                end
            end
        end)
    end

    function RaceModule.GetPriorityMode()
        if _G.AutoMirageGear and WorldSea == 3 then
            local mObj, mPos = findMirageIsland()
            if mObj ~= nil or mPos ~= nil then
                return "race_mirage"
            end
        end
        if _G.AutoRaceTrial and WorldSea == 3 then
            return "race_trial"
        end
        if _G.AutoCyborgRace then
            return "race_cyborg"
        end
        if _G.AutoFistOfDarkness then
            return "fist_darkness"
        end
        if _G.AutoRaceV2 then
            return "race_v2"
        end
        if _G.AutoRaceV3 then
            return "race_v3"
        end
        return nil
    end

    -- Vòng thực thi Auto Nâng Tộc V2 / V3 / V4 / Cyborg / Kiếm Key Râu Đen (ngủ 0.75s khi tắt hết)
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local anyRaceToggle = _G.AutoMirageGear or _G.AutoRaceTrial or _G.AutoCyborgRace or _G.AutoFistOfDarkness or _G.AutoRaceV2 or _G.AutoRaceV3
            local mode = anyRaceToggle and getActiveMovementMode() or nil
            local isRaceMode = mode == "race_mirage" or mode == "race_trial"
                or mode == "race_cyborg" or mode == "fist_darkness"
                or mode == "race_v2" or mode == "race_v3"
            task.wait(isRaceMode and 0.12 or 0.75)
            if mode == "race_mirage" then
                runFeature("Auto Mirage Gear", stepMirageGear)
            elseif mode == "race_trial" then
                runFeature("Auto Race Trial", stepRaceTrial)
            elseif mode == "race_cyborg" then
                runFeature("Auto Săn Tộc Cyborg", stepCyborgUnlock)
            elseif mode == "fist_darkness" then
                runFeature("Auto Kiếm Key Râu Đen", stepFistOfDarkness)
            elseif mode == "race_v2" then
                runFeature("Auto Race V2", stepRaceV2)
            elseif mode == "race_v3" then
                runFeature("Auto Race V3", stepRaceV3)
            end
        end
    end)

    -- Vòng tự kích hoạt kỹ năng Tộc V3 & Biến hình Awakening V4 khi đầy thanh năng lượng
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(_G.AutoRaceV3Skill and 1.2 or 2.0)
            if _G.AutoRaceV3Skill then
                runFeature("Auto Kỹ năng Tộc", function()
                    activateRaceAbility(false)
                end)
            end
        end
    end)
end)()
