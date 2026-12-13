-- ====== HỆ THỐNG AUTO NÂNG TỘC (RACE V2 / V3 / V4 — MIRAGE GEAR & TRIAL) ======
;(function()
    local ALCHEMIST_POS = Vector3.new(-2779, 73, -3577)
    local AROWE_POS     = Vector3.new(-1924, 15, -1623)
    local SWAN_PIRATE_POS = Vector3.new(1065, 138, 1324)

    -- Tọa độ Sea 3: Temple of Time & Cửa Trial từng tộc
    local TEMPLE_OF_TIME_POS = Vector3.new(28286, 14896, 102)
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
        {Name = "Fajita",  Pos = Vector3.new(-2297, 115, -3946)},
        {Name = "Orbitus", Pos = Vector3.new(-2297, 115, -3946)},
    }

    local raceStatusText = "Chờ bật tính năng nâng tộc"
    local flowerSpotIndex = 1
    local lastAlchemistCheck = 0
    local lastAroweCheck = 0
    local lastRaceAbilityAt = 0
    local lastMirageLookAt = 0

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

    local function invokeCommF(...)
        return safeCommF(...)
    end

    local function activateRaceAbility(force)
        local now = os.clock()
        if not force and now - lastRaceAbilityAt < 5 then return false end
        lastRaceAbilityAt = now
        local fired = false
        pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local commE = remotes and remotes:FindFirstChild("CommE")
            if commE and commE:IsA("RemoteEvent") then
                commE:FireServer("ActivateAbility")
                fired = true
            end
        end)
        -- Bấm thêm phím T nếu đang rảnh (dự phòng kích hoạt V3/V4 Awakening)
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
        if not part or not part:IsA("BasePart") then return end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        if firetouchinterest then
            pcall(function()
                firetouchinterest(hrp, part, 0)
                task.wait(0.05)
                firetouchinterest(hrp, part, 1)
            end)
        end
    end

    local function findSpawnedFlower(flowerName)
        local obj = workspace:FindFirstChild(flowerName)
        if obj and obj:IsA("BasePart") and obj.Transparency < 0.95 then
            return obj
        end
        if obj and obj:IsA("Model") then
            local p = obj:FindFirstChildWhichIsA("BasePart", true)
            if p and p.Transparency < 0.95 then return p end
        end
        return nil
    end

    local function findMirageIsland()
        local map = workspace:FindFirstChild("Map")
        if not map then return nil end
        return map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island")
    end

    local function findMirageHighestPart(mirage)
        if not mirage then return nil end
        local highest = mirage:FindFirstChild("HighestPoint", true)
        if highest and highest:IsA("BasePart") then return highest end
        local bestPart, bestY = nil, -math.huge
        for _, obj in ipairs(mirage:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Position.Y > bestY then
                bestY = obj.Position.Y
                bestPart = obj
            end
        end
        return bestPart
    end

    local function findBlueGear(mirage)
        if not mirage then return nil end
        for _, obj in ipairs(mirage:GetDescendants()) do
            if obj:IsA("BasePart") then
                local low = string.lower(obj.Name)
                if low:find("gear", 1, true)
                    or (obj:IsA("MeshPart") and obj.Material == Enum.Material.Neon and obj.Transparency < 0.9) then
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

    local function stepRaceV2()
        if WorldSea ~= 2 then
            raceStatusText = "Race V2 chỉ làm được tại Biển 2 (Sea 2)."
            return
        end

        local now = os.clock()
        if now - lastAlchemistCheck >= 6 then
            lastAlchemistCheck = now
            local ok, state = invokeCommF("Alchemist", "1")
            if ok and state == -2 then
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(getRaceName()) .. " đã đạt V2!"
                _G.AutoRaceV2 = false
                stopFarmMovement()
                notify("Nâng Tộc V2", raceStatusText, 6)
                return
            end
            invokeCommF("Alchemist", "2")
        end

        local hasF1 = hasItemInInventory("Flower 1")
        local hasF2 = hasItemInInventory("Flower 2")
        local hasF3 = hasItemInInventory("Flower 3")

        if hasF1 and hasF2 and hasF3 then
            raceStatusText = "Đủ 3 Hoa → Đang về Alchemist nâng Race V2..."
            toTarget(CFrame.new(ALCHEMIST_POS))
            local ok, res = invokeCommF("Alchemist", "3")
            if ok then
                task.wait(0.8)
                local _, verify = invokeCommF("Alchemist", "1")
                if verify == -2 then
                    raceStatusText = "🎉 Đã nâng thành công Race V2!"
                    _G.AutoRaceV2 = false
                    stopFarmMovement()
                    notify("Nâng Tộc V2 Thành Công", "Tộc " .. getRaceDisplayName(getRaceName()) .. " đã lên V2!", 7)
                else
                    raceStatusText = "Đã gọi Alchemist trả 3 Hoa (cần đủ 500.000 Beli)."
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
                return
            elseif isNightTime() then
                raceStatusText = "Đang tuần tra điểm Hoa Xanh (ban đêm)..."
                local spot = BLUE_FLOWER_SPOTS[((flowerSpotIndex - 1) % #BLUE_FLOWER_SPOTS) + 1]
                flowerSpotIndex = flowerSpotIndex + 1
                toTarget(CFrame.new(spot))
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
                return
            elseif not isNightTime() then
                raceStatusText = "Đang tuần tra điểm Hoa Đỏ (ban ngày)..."
                local spot = RED_FLOWER_SPOTS[((flowerSpotIndex - 1) % #RED_FLOWER_SPOTS) + 1]
                flowerSpotIndex = flowerSpotIndex + 1
                toTarget(CFrame.new(spot))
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
                toTarget(CFrame.new(SWAN_PIRATE_POS))
            end
            return
        end

        raceStatusText = string.format(
            "Đang chờ chu kỳ ngày/đêm cho Hoa còn thiếu (Xanh:%s Đỏ:%s Vàng:%s)",
            hasF1 and "✓" or "✗", hasF2 and "✓" or "✗", hasF3 and "✓" or "✗"
        )
    end

    local function stepRaceV3()
        if WorldSea ~= 2 then
            raceStatusText = "Race V3 chỉ làm được tại Biển 2 (Sea 2)."
            return
        end

        local race = getRaceName()
        local now = os.clock()
        if now - lastAroweCheck >= 6 then
            lastAroweCheck = now
            local ok, state = invokeCommF("Wenlocktoad", "1")
            if ok and state == -2 then
                raceStatusText = "✅ Tộc " .. getRaceDisplayName(race) .. " đã đạt V3!"
                _G.AutoRaceV3 = false
                stopFarmMovement()
                notify("Nâng Tộc V3", raceStatusText, 6)
                return
            end
            invokeCommF("Wenlocktoad", "2")
            -- Thử trả nhiệm vụ nếu đã đủ điều kiện (cần 2.000.000 Beli)
            local okDone, resDone = invokeCommF("Wenlocktoad", "3")
            if okDone and type(resDone) == "string" and string.lower(resDone):find("congrat", 1, true) then
                raceStatusText = "🎉 Đã nâng thành công Race V3!"
                _G.AutoRaceV3 = false
                stopFarmMovement()
                notify("Nâng Tộc V3 Thành Công", "Tộc " .. getRaceDisplayName(race) .. " đã lên V3!", 7)
                return
            end
        end

        if race == "Mink" then
            -- Nhặt đủ 30 Rương (ưu tiên ChestModels — không quét GetDescendants gây lag)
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
                if part and part.Parent then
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
            else
                raceStatusText = "Mink V3: Đang chờ Rương hồi sinh (có thể đổi server để nhanh hơn)."
            end
        elseif race == "Human" then
            -- Đánh 3 Boss: Diamond, Jeremy, Fajita/Orbitus
            local foundBoss = nil
            local enemies = workspace:FindFirstChild("Enemies")
            if enemies then
                for _, entry in ipairs(V3_HUMAN_BOSSES) do
                    for _, mob in ipairs(enemies:GetChildren()) do
                        local hum = mob:FindFirstChildOfClass("Humanoid")
                        if mobNameMatches(mob.Name, entry.Name) and hum and hum.Health > 0 then
                            foundBoss = mob
                            break
                        end
                    end
                    if foundBoss then break end
                end
            end
            if not foundBoss then
                for _, entry in ipairs(V3_HUMAN_BOSSES) do
                    local rep = ReplicatedStorage:FindFirstChild(entry.Name)
                    if rep and rep:FindFirstChild("HumanoidRootPart") then
                        raceStatusText = "Human V3: Đang bay đến Boss " .. entry.Name .. "..."
                        toTarget(CFrame.new(entry.Pos + Vector3.new(0, 15, 0)))
                        return
                    end
                end
            end
            if foundBoss then
                raceStatusText = "Human V3: Đang đánh Boss " .. foundBoss.Name .. "..."
                engageTarget(foundBoss, foundBoss.Name, _G.SelectWeapon, true)
            else
                raceStatusText = "Human V3: Chưa thấy Diamond/Jeremy/Fajita spawn."
            end
        elseif race == "Fishman" or race == "Shark" then
            local seaBeasts = workspace:FindFirstChild("SeaBeasts")
            local targetSB = nil
            if seaBeasts then
                for _, sb in ipairs(seaBeasts:GetChildren()) do
                    local hum = sb:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        targetSB = sb
                        break
                    end
                end
            end
            if targetSB then
                raceStatusText = "Shark V3: Đang đánh Sea Beast..."
                engageTarget(targetSB, targetSB.Name, _G.SelectWeapon, true)
            else
                raceStatusText = "Shark V3: Chưa có Sea Beast (hãy lái thuyền ra biển để gọi Sea Beast)."
            end
        elseif race == "Cyborg" then
            raceStatusText = "Cyborg V3: Cần cầm/có 1 Trái ác quỷ bất kỳ và 2M Beli — đang thử trả quest Arowe..."
            toTarget(CFrame.new(AROWE_POS))
            invokeCommF("Wenlocktoad", "3")
        else
            raceStatusText = getRaceDisplayName(race) .. " V3: Đang chờ hoàn thành điều kiện hạ người chơi (tự trả quest khi xong)."
        end
    end

    local function stepMirageGear()
        if WorldSea ~= 3 then
            raceStatusText = "Săn Blue Gear (V4) chỉ thực hiện tại Biển 3 (Sea 3)."
            return
        end
        local mirage = findMirageIsland()
        if not mirage then
            raceStatusText = "V4 Mirage: Chưa thấy Mirage Island trong máy chủ."
            return
        end

        local gear = findBlueGear(mirage)
        if gear then
            raceStatusText = "✨ Phát hiện Blue Gear! Đang bay tới nhặt..."
            toTarget(gear.CFrame + Vector3.new(0, 2, 0))
            touchPartSafely(gear)
            notify("Race V4 • Blue Gear", "Đã bay tới vị trí Blue Gear!", 5)
            return
        end

        local highest = findMirageHighestPart(mirage)
        if highest then
            raceStatusText = isFullMoonNow()
                and "🌕 Mirage + Full Moon: Đang lên đỉnh nhìn Trăng & bật Tộc V3 kích Blue Gear..."
                or "🏝️ Mirage đang mở: Đang lên đỉnh cao nhất (chờ Mặt Trăng / kích Tộc V3)..."
            toTarget(highest.CFrame + Vector3.new(0, 8, 0))

            local now = os.clock()
            if now - lastMirageLookAt >= 1.2 then
                lastMirageLookAt = now
                pcall(function()
                    local cam = workspace.CurrentCamera
                    local moonDir = Lighting:GetMoonDirection()
                    if cam and moonDir and moonDir.Magnitude > 0 then
                        local pos = cam.CFrame.Position
                        cam.CFrame = CFrame.lookAt(pos, pos + moonDir * 100)
                    end
                end)
                activateRaceAbility(true)
            end
        end
    end

    local function stepRaceTrial()
        if WorldSea ~= 3 then
            raceStatusText = "Auto Trial V4 chỉ hoạt động tại Biển 3 (Sea 3)."
            return
        end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        -- 1. Kiểm tra nếu đang ở phòng Trial vượt chướng ngại (Mink / Angel) có điểm đích FinishPart
        local map = workspace:FindFirstChild("Map")
        if map then
            for _, obj in ipairs(map:GetDescendants()) do
                if obj:IsA("BasePart") then
                    local low = string.lower(obj.Name)
                    if (low == "finishpart" or low == "endpoint" or low == "trialend")
                        and (obj.Position - hrp.Position).Magnitude <= 1200 then
                        raceStatusText = "Auto Trial: Đang bay thẳng tới đích vượt ải!"
                        toTarget(obj.CFrame + Vector3.new(0, 4, 0))
                        touchPartSafely(obj)
                        return
                    end
                end
            end
        end

        -- 2. Nếu là Trial đánh quái (Human / Shark / Ghoul / Cyborg): tự đánh quái gần nhất trong khu Trial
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
                engageTarget(closest, closest.Name, _G.SelectWeapon, true)
                return
            end
        end

        raceStatusText = "Auto Trial V4: Đang chờ vào phòng Trial (dùng nút Di chuyển tới Cửa Tộc trước giờ Full Moon)."
    end

    function RaceModule.GetRaceDisplay()
        return getRaceDisplayName(getRaceName())
    end

    function RaceModule.GetStatus()
        return "Tộc hiện tại: " .. getRaceDisplayName(getRaceName()) .. "\n" .. raceStatusText
    end

    function RaceModule.ActivateAbility()
        return activateRaceAbility(true)
    end

    function RaceModule.TeleportTo(key)
        task.spawn(function()
            if key == "Alchemist" then
                if WorldSea ~= 2 then notify("Nâng Tộc", "Alchemist ở Biển 2 (Sea 2).", 4); return end
                toTarget(CFrame.new(ALCHEMIST_POS))
                invokeCommF("Alchemist", "1")
                notify("Nâng Tộc V2", "Đã bay tới NPC Alchemist (Green Zone).", 4)
            elseif key == "Arowe" then
                if WorldSea ~= 2 then notify("Nâng Tộc", "Arowe ở Biển 2 (Sea 2).", 4); return end
                toTarget(CFrame.new(AROWE_POS))
                invokeCommF("Wenlocktoad", "1")
                notify("Nâng Tộc V3", "Đã bay tới NPC Arowe.", 4)
            elseif key == "TempleOfTime" then
                if WorldSea ~= 3 then notify("Race V4", "Temple of Time ở Biển 3 (Sea 3).", 4); return end
                invokeCommF("requestEntrance", Vector3.new(28286, 14896, 102))
                task.wait(0.3)
                toTarget(CFrame.new(TEMPLE_OF_TIME_POS))
                notify("Race V4", "Đã di chuyển tới Temple of Time.", 4)
            elseif key == "GreatTree" then
                if WorldSea ~= 3 then notify("Race V4", "Great Tree ở Biển 3 (Sea 3).", 4); return end
                toTarget(CFrame.new(GREAT_TREE_TOP_POS))
                notify("Race V4", "Đã bay lên đỉnh Great Tree.", 4)
            elseif key == "Lever" then
                if WorldSea ~= 3 then notify("Race V4", "Cần gạt (Lever) ở Temple of Time (Sea 3).", 4); return end
                invokeCommF("requestEntrance", Vector3.new(28286, 14896, 102))
                task.wait(0.3)
                toTarget(CFrame.new(LEVER_POS))
                notify("Race V4", "Đã tới vị trí gạt cần (Pull Lever).", 4)
            elseif key == "RaceDoor" then
                if WorldSea ~= 3 then notify("Race V4", "Cửa Trial ở Temple of Time (Sea 3).", 4); return end
                local race = getRaceName()
                local pos = RACE_DOOR_POS[race] or TEMPLE_OF_TIME_POS
                invokeCommF("requestEntrance", Vector3.new(28286, 14896, 102))
                task.wait(0.3)
                toTarget(CFrame.new(pos))
                notify("Race V4", "Đã tới cửa Trial của tộc " .. getRaceDisplayName(race) .. ".", 4)
            elseif key == "MirageTop" then
                local mirage = findMirageIsland()
                local highest = findMirageHighestPart(mirage)
                if highest then
                    toTarget(highest.CFrame + Vector3.new(0, 8, 0))
                    notify("Race V4 • Mirage", "Đã bay lên đỉnh cao nhất Mirage Island.", 4)
                else
                    notify("Race V4 • Mirage", "Hiện chưa có Mirage Island trong server.", 4)
                end
            end
        end)
    end

    function RaceModule.GetPriorityMode()
        if _G.AutoMirageGear and WorldSea == 3 and findMirageIsland() ~= nil then
            return "race_mirage"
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

    -- Vòng tự kích hoạt kỹ năng Tộc V3 / V4 Awakening khi chiến đấu
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(1.5)
            if _G.AutoRaceV3Skill then
                runFeature("Auto Kỹ năng Tộc", function()
                    activateRaceAbility(false)
                end)
            end
        end
    end)
end)()