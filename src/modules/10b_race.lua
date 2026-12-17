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
        if forceProbe or (os.clock() - lastAroweCheck >= 15) then
            local okW, stW = safeCommF("Wenlocktoad", "1")
            if okW then cachedAroweState = stW end
            local okA, stA = safeCommF("Alchemist", "1")
            if okA then cachedAlchemistState = stA end
        end
        if cachedAroweState == -2 then return "V3" end
        if cachedAlchemistState == -2 then return "V2" end
        return "V1"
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

    local function touchPartSafely(part)
        if not part or not part:IsA("BasePart") or not part.Parent then return end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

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
        if type(touchFn) == "function" then
            pcall(function()
                touchFn(hrp, part, 0)
                task.wait(0.05)
                touchFn(hrp, part, 1)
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
        if WorldSea ~= 2 then
            raceStatusText = "Race V2 chỉ làm được tại Biển 2 (Sea 2 — Green Zone)."
            return
        end
        if getPlayerLevel() < 850 then
            raceStatusText = "Cần đạt cấp 850+ và hoàn thành nhiệm vụ Bartilo (Colosseum) để nâng Race V2."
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

    local function stepRaceV3()
        local race = getRaceName()
        if race == "Draco" then
            raceStatusText = "Tộc Draco (Rồng) nâng V3 tại Dragon Wizard (Hydra Dojo Sea 3), không dùng Arowe."
            _G.AutoRaceV3 = false
            stopFarmMovement()
            notify("🐉 Nâng Tộc Draco", raceStatusText, 7)
            return
        end
        if WorldSea ~= 2 then
            raceStatusText = "Race V3 chỉ làm được tại Biển 2 (Sea 2 — Arowe)."
            return
        end
        if getPlayerLevel() < 1000 then
            raceStatusText = "Cần đạt cấp 1000+, đã có Race V2 và đã hạ Don Swan để nhận NV Race V3."
            return
        end

        local now = os.clock()
        if now - lastAroweCheck >= 5 then
            lastAroweCheck = now
            -- Kiểm tra đã có V2 chưa
            local okV2, stV2 = invokeCommF("Alchemist", "1")
            if okV2 then cachedAlchemistState = stV2 end
            if okV2 and stV2 ~= -2 then
                raceStatusText = "Chưa đạt Race V2 — hãy hoàn thành Tự động nâng Tộc V2 trước!"
                if (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    notify("⚠️ Race V3 — Cần Race V2", raceStatusText, 6)
                end
                return
            end

            local ok, state = invokeCommF("Wenlocktoad", "1")
            if ok then cachedAroweState = state end
            if ok and state == -2 then
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V3!"
                _G.AutoRaceV3 = false
                stopFarmMovement()
                notify("Nâng Tộc V3", raceStatusText, 6)
                return
            end

            if state == 0 or state == nil then
                invokeCommF("Wenlocktoad", "2")
                task.wait(0.35)
                local okAfter, stAfter = invokeCommF("Wenlocktoad", "1")
                if okAfter then cachedAroweState = stAfter end
                if stAfter == 0 and (now - lastRaceWarnAt) >= 15 then
                    lastRaceWarnAt = now
                    raceStatusText = "Arowe chưa giao NV V3 — kiểm tra đã hạ Don Swan (Mansion) và Lv 1000+ chưa!"
                    notify("⚠️ Chưa mở khóa NV Race V3", raceStatusText, 7)
                    return
                end
            end

            -- Nếu đã xong điều kiện (state == 2 hoặc thử trả quest khi đủ 2M Beli)
            if getPlayerBeli() >= 2000000 then
                local okDone, resDone = invokeCommF("Wenlocktoad", "3")
                local lowRes = type(resDone) == "string" and string.lower(resDone) or ""
                if okDone and (lowRes:find("congrat", 1, true) or lowRes:find("unlock", 1, true)) then
                    raceStatusText = "🎉 Đã nâng thành công Race V3!"
                    _G.AutoRaceV3 = false
                    stopFarmMovement()
                    notify("Nâng Tộc V3 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V3!", 7)
                    return
                end
                local _, verify3 = invokeCommF("Wenlocktoad", "1")
                cachedAroweState = verify3
                if verify3 == -2 then
                    raceStatusText = "🎉 Đã nâng thành công Race V3!"
                    _G.AutoRaceV3 = false
                    stopFarmMovement()
                    notify("Nâng Tộc V3 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V3!", 7)
                    return
                end
            elseif cachedAroweState == 2 and (now - lastRaceWarnAt) >= 15 then
                lastRaceWarnAt = now
                raceStatusText = "Đã xong NV V3 nhưng thiếu 2.000.000 Beli (hiện có " .. tostring(getPlayerBeli()) .. " Beli)!"
                notify("⚠️ Race V3 — Thiếu 2M Beli", raceStatusText, 6)
                stopFarmMovement()
                return
            end
        end

        if race == "Mink" then
            -- Nhặt đủ 30 Rương (ưu tiên ChestModels, bỏ qua rương lỗi kẹt sau 3 lần thử)
            local targetChest, bestDist = nil, math.huge
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local function checkChestObj(obj)
                local part = nil
                if obj:IsA("BasePart") and string.lower(obj.Name):find("chest", 1, true) then
                    part = obj
                elseif obj:IsA("Model") and string.lower(obj.Name):find("chest", 1, true) then
                    part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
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
            if targetChest then
                raceStatusText = "Mink V3: Đang bay nhặt Rương (" .. math.floor(bestDist) .. "m)..."
                toTarget(targetChest.CFrame + Vector3.new(0, 2, 0))
                touchPartSafely(targetChest)
                task.wait(0.25)
                if targetChest.Parent then
                    local f = (chestFailCounts[targetChest] or 0) + 1
                    chestFailCounts[targetChest] = f
                    if f >= 3 then ignoredRaceChests[targetChest] = true end
                end
            else
                raceStatusText = "Mink V3: Đang chờ Rương hồi sinh (có thể đổi server để nhặt đủ 30 Rương nhanh hơn)."
            end
        elseif race == "Human" then
            -- Đánh 3 Boss: Diamond, Jeremy, Orbitus (Fajita) — dùng findBoss hỗ trợ cả ReplicatedStorage & alias!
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
                        raceStatusText = "Human V3: Đang đánh Boss " .. boss.Name .. "..."
                        engageTarget(boss, boss.Name, _G.SelectWeapon, false)
                    end
                    return
                end
            end
            clearFarmTarget()
            raceStatusText = "Human V3: Chưa thấy Diamond / Jeremy / Orbitus spawn (có thể đổi server)."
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
                local lastSkill = tostring(RuntimeEnv.HAOTOOL_SEABEAST_LAST_SKILL or "Full chiêu")
                raceStatusText = "Shark V3: Đang đánh Sea Beast (" .. lastSkill .. ")..."
                if type(RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST) == "function" then
                    RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST(targetSB, sbRoot)
                end
            else
                clearFarmTarget()
                raceStatusText = "Shark V3: Chưa có Sea Beast (hãy bật Săn biển hoặc lái thuyền ra biển để triệu hồi)."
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
            invokeCommF("Wenlocktoad", "3")
            task.wait(0.6)
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
        elseif race == "Skypiea" or race == "Angel" then
            raceStatusText = "Angel V3: Cần tự hạ 1 người chơi khác cùng tộc Angel (hệ thống tự trả quest khi xong + đủ 2M Beli)."
        elseif race == "Ghoul" then
            raceStatusText = "Ghoul V3: Cần tự hạ 5 người chơi (hệ thống tự trả quest khi xong + đủ 2M Beli)."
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
        if _G.AutoRaceV2 and WorldSea == 2 then
            return "race_v2"
        end
        if _G.AutoRaceV3 and WorldSea == 2 then
            return "race_v3"
        end
        return nil
    end

    -- Vòng thực thi Auto Nâng Tộc V2 / V3 / V4 (ngủ 0.75s khi tắt tất cả công tắc Tộc)
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local anyRaceToggle = _G.AutoMirageGear or _G.AutoRaceTrial or _G.AutoRaceV2 or _G.AutoRaceV3
            local mode = anyRaceToggle and getActiveMovementMode() or nil
            local isRaceMode = mode == "race_mirage" or mode == "race_trial" or mode == "race_v2" or mode == "race_v3"
            task.wait(isRaceMode and 0.12 or 0.75)
            if mode == "race_mirage" then
                runFeature("Auto Mirage Gear", stepMirageGear)
            elseif mode == "race_trial" then
                runFeature("Auto Race Trial", stepRaceTrial)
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
