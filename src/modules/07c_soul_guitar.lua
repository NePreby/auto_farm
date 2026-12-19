------------------------------------------------------------
-- PHẦN 5C: AUTO LẤY SÚNG HUYỀN THOẠI SOUL GUITAR / SKULL GUITAR (BIỂN 3 · HAUNTED CASTLE)
------------------------------------------------------------

;(function()
    local SoulGuitarAuto = {}

    local SG_CFG = {
        GRAVESTONE_POS = Vector3.new(-8654.3, 141.5, 6167.5),
        SWAMP_CENTER = Vector3.new(-10171.8, 138.6, 5935.0),
        GRAVEYARD_POS = Vector3.new(-8761.0, 142.5, 6161.0),
        GHOST_POS = Vector3.new(-9755.6, 271.1, 6291.1),
        TROPHIES_POS = Vector3.new(-9530.0, 145.0, 6055.0),
        BASEMENT_POS = Vector3.new(-9553.5, 8.5, 6135.2),
        HAUNTED_BONE_CAMPS = {
            Vector3.new(-8761.3, 164.8, 6161.2),
            Vector3.new(-10144.1, 138.6, 6243.4),
            Vector3.new(-9506.4, 176.1, 6172.3),
            Vector3.new(-9582.1, 142.0, 6188.4),
        },
        BONE_MOBS = { "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy" },
        CURSED_SHIP_ENTRANCE = Vector3.new(923.212, 126.976, 32852.832),
        CURSED_SHIP_MOBS = { "Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer" },
        CURSED_SHIP_CAMPS = {
            Vector3.new(1212.0, 150.8, 33059.2),
            Vector3.new(919.5, 43.5, 32780.0),
            Vector3.new(919.4, 129.6, 33436.0),
            Vector3.new(1036.0, 181.4, 33315.7),
        },
        DARKBEARD_ALTAR_POS = Vector3.new(3779.0, 15.0, -3498.0),
        DARKBEARD_BOSS_POS = Vector3.new(3876.0, 28.0, -3820.0),
        SEA2_CHEST_SPOTS = {
            Vector3.new(-384, 75, 297),
            Vector3.new(-1250, 50, 1600),
            Vector3.new(1065, 138, 1324),
            Vector3.new(-2440, 75, -3216),
            Vector3.new(-5497, 50, -795),
            Vector3.new(610, 405, -5372),
            Vector3.new(-6064, 25, -4903),
            Vector3.new(5668, 35, -6486),
            Vector3.new(-3054, 240, -10142),
        },
    }

    local sgState = {
        status = "Chờ bật Auto lấy Soul Guitar / Skull Guitar (Biển 3).",
        lastStageKey = nil,
        owned = false,
        progAt = 0,
        prog = nil,
        progChecked = false,
        matAt = 0,
        lastGcAt = 0,
        bones = 0,
        ectoplasm = 0,
        darkFragments = 0,
        fragments = 0,
        lastTravelAt = 0,
        lastHopAt = 0,
        lastPrayAt = 0,
        lastGhostAt = 0,
        lastBuyTryAt = 0,
        trophySymIdx = 0,
        cachedGardenSlots = nil,
        placardSolver = nil,
        boneCampIdx = 1,
        ectoCampIdx = 1,
        sea2ChestIdx = 1,
        raidEmptySince = 0,
        wasInRaid = false,
        ignoredChests = setmetatable({}, { __mode = "k" }),
    }

    local function normVi(raw)
        if type(raw) ~= "string" then return "" end
        local fn = RuntimeEnv.HAOTOOL_STRIP_VI_FN
        if type(fn) == "function" then return fn(raw) end
        return string.lower(raw)
    end

    local function setSgStatus(msg, stageKey)
        sgState.status = tostring(msg or "")
        RuntimeEnv.HAOTOOL_SOUL_GUITAR_STATUS = sgState.status
        if stageKey and stageKey ~= sgState.lastStageKey then
            sgState.lastStageKey = stageKey
            notify("🎸 Auto Soul Guitar", sgState.status, 6)
        end
    end

    local function isSoulGuitarName(raw)
        local n = normVi(raw)
        return n:find("soul guitar", 1, true) ~= nil
            or n:find("skull guitar", 1, true) ~= nil
            or n:find("soulguitar", 1, true) ~= nil
            or n:find("skullguitar", 1, true) ~= nil
            or n:find("dan so", 1, true) ~= nil
            or n:find("dan linh hon", 1, true) ~= nil
            or n:find("dan xuong", 1, true) ~= nil
    end

    local function getClickDetectorFnSg()
        if type(fireclickdetector) == "function" then return fireclickdetector end
        if getgenv and type(getgenv().fireclickdetector) == "function" then return getgenv().fireclickdetector end
        if type(_G.fireclickdetector) == "function" then return _G.fireclickdetector end
        return nil
    end

    local function getPromptFnSg()
        if type(fireproximityprompt) == "function" then return fireproximityprompt end
        if getgenv and type(getgenv().fireproximityprompt) == "function" then return getgenv().fireproximityprompt end
        if type(_G.fireproximityprompt) == "function" then return _G.fireproximityprompt end
        return nil
    end

    local function getTouchFnSg()
        if type(firetouchinterest) == "function" then return firetouchinterest end
        if getgenv and type(getgenv().firetouchinterest) == "function" then return getgenv().firetouchinterest end
        if type(_G.firetouchinterest) == "function" then return _G.firetouchinterest end
        return nil
    end

    local function clickDialogueOpt1()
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

    local function isFullMoonNow()
        local ok, res = pcall(function()
            local sky = Lighting:FindFirstChildOfClass("Sky")
            if not sky then return false end
            return tostring(sky.MoonTextureId or ""):find("9709149431", 1, true) ~= nil
        end)
        return ok and res == true
    end

    local function isNightNow()
        local ct = tonumber(Lighting.ClockTime) or 12
        return ct >= 18 or ct < 5.5
    end

    local function scanMaterialsDeep(tbl, depth, visited, out)
        if type(tbl) ~= "table" or depth <= 0 or visited[tbl] then return end
        visited[tbl] = true
        for k, v in pairs(tbl) do
            if type(k) == "string" and type(v) == "number" then
                local kn = normVi(k)
                if (kn == "bones" or kn == "bone" or kn == "xuong") and v <= 99999 then
                    out.bones = math.max(out.bones, math.floor(v))
                elseif (kn:find("ectoplasm", 1, true) or kn:find("ngoai chat", 1, true)) and v <= 99999 then
                    out.ectoplasm = math.max(out.ectoplasm, math.floor(v))
                elseif (kn:find("dark fragment", 1, true) or kn:find("darkfragment", 1, true) or kn:find("manh bong toi", 1, true) or kn:find("manh toi", 1, true)) and v <= 9999 then
                    out.darkFragments = math.max(out.darkFragments, math.floor(v))
                end
            elseif type(v) == "table" then
                local parts = {}
                if type(k) == "string" then table.insert(parts, k) end
                for _, f in ipairs({ "Name", "name", "DisplayName", "OriginalName", "ItemName", "Id" }) do
                    local fv = rawget(v, f)
                    if type(fv) == "string" and fv ~= "" then table.insert(parts, fv) end
                end
                local n = normVi(table.concat(parts, " "))
                if isSoulGuitarName(n) then
                    out.owned = true
                end
                local rawCnt = rawget(v, "Count") or rawget(v, "count") or rawget(v, "Amount") or rawget(v, "Quantity") or rawget(v, "Value")
                local cnt = (rawCnt ~= nil) and (tonumber(rawCnt) or 0) or 1
                local itemType = normVi(tostring(rawget(v, "Type") or rawget(v, "type") or ""))
                if itemType ~= "blox fruit" and itemType ~= "sword" and itemType ~= "gun" then
                    if n == "bones" or n == "bone" or n == "xuong" or (itemType == "material" and n:find("bone", 1, true)) then
                        out.bones = math.max(out.bones, math.floor(cnt))
                    elseif n:find("ectoplasm", 1, true) or n:find("ngoai chat", 1, true) then
                        out.ectoplasm = math.max(out.ectoplasm, math.floor(cnt))
                    elseif n:find("dark fragment", 1, true) or n:find("darkfragment", 1, true) or n:find("manh bong toi", 1, true) or n:find("manh toi", 1, true) then
                        out.darkFragments = math.max(out.darkFragments, math.floor(cnt))
                    end
                end
                if depth > 1 then
                    scanMaterialsDeep(v, depth - 1, visited, out)
                end
            end
        end
    end

    local function scanGcMaterialsFallback(out)
        if type(getgc) ~= "function" then return end
        pcall(function()
            local objs = getgc(true)
            if type(objs) ~= "table" then return end
            for i = 1, #objs do
                local t = objs[i]
                if type(t) == "table" then
                    local nm = rawget(t, "Name") or rawget(t, "DisplayName") or rawget(t, "OriginalName") or rawget(t, "ItemName")
                    if type(nm) == "string" then
                        local hasMeta = rawget(t, "Type") ~= nil or rawget(t, "Rarity") ~= nil
                            or rawget(t, "Texture") ~= nil or rawget(t, "Icon") ~= nil
                            or rawget(t, "Mastery") ~= nil or rawget(t, "Category") ~= nil
                        if hasMeta then
                            local norm = normVi(nm)
                            if isSoulGuitarName(norm) then
                                out.owned = true
                            end
                            local rc = rawget(t, "Count") or rawget(t, "Amount") or rawget(t, "Quantity") or rawget(t, "Value")
                            if type(rc) == "number" and rc >= 1 and rc <= 99999 then
                                if norm == "bones" or norm == "bone" or norm == "xuong" then
                                    out.bones = math.max(out.bones, math.floor(rc))
                                elseif norm:find("ectoplasm", 1, true) or norm:find("ngoai chat", 1, true) then
                                    out.ectoplasm = math.max(out.ectoplasm, math.floor(rc))
                                elseif norm:find("dark fragment", 1, true) or norm:find("darkfragment", 1, true) or norm:find("manh bong toi", 1, true) or norm:find("manh toi", 1, true) then
                                    out.darkFragments = math.max(out.darkFragments, math.floor(rc))
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    local function refreshSoulGuitarMaterials(force)
        local now = os.clock()
        local data = Player:FindFirstChild("Data")
        local fragsVal = data and data:FindFirstChild("Fragments")
        sgState.fragments = tonumber(fragsVal and fragsVal.Value) or 0

        for _, cont in ipairs({ Player.Character, Player:FindFirstChildOfClass("Backpack") }) do
            if cont then
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") and isSoulGuitarName(item.Name) then
                        sgState.owned = true
                    end
                end
            end
        end

        if (not force) and (now - sgState.matAt) < 4.0 then
            return sgState
        end
        sgState.matAt = now

        local out = { owned = sgState.owned, bones = 0, ectoplasm = 0, darkFragments = 0 }

        local okB, bVal = safeCommF("Bones", "Check")
        if okB and type(bVal) == "number" then
            out.bones = math.max(out.bones, math.floor(bVal))
        end
        local okE, eVal = safeCommF("Ectoplasm", "Check")
        if okE and type(eVal) == "number" then
            out.ectoplasm = math.max(out.ectoplasm, math.floor(eVal))
        end

        local okInv, inv = safeCommF("getInventory")
        if okInv and type(inv) == "table" then
            scanMaterialsDeep(inv, 4, {}, out)
        end
        local okWep, weps = safeCommF("getInventoryWeapons")
        if okWep and type(weps) == "table" then
            scanMaterialsDeep(weps, 3, {}, out)
        end

        if (out.ectoplasm == 0 or out.darkFragments == 0 or out.bones == 0)
            and (_G.AutoSoulGuitar == true or force == true)
            and _G.MultiAccMode ~= true
            and (now - sgState.lastGcAt) >= 90.0 then
            local memNow = (RuntimeEnv.HAOTOOL_PERF and RuntimeEnv.HAOTOOL_PERF.GetMemoryMb and RuntimeEnv.HAOTOOL_PERF.GetMemoryMb()) or 0
            if memNow < 520 then
                sgState.lastGcAt = now
                scanGcMaterialsFallback(out)
            end
        end

        sgState.owned = out.owned
        sgState.bones = out.bones
        sgState.ectoplasm = out.ectoplasm
        sgState.darkFragments = out.darkFragments
        return sgState
    end

    local function queryPuzzleProgress(force)
        local now = os.clock()
        if (not force) and sgState.progChecked and (now - sgState.progAt) < 2.2 then
            return sgState.prog
        end
        local ok, res = safeCommF("GuitarPuzzleProgress", "Check")
        if ok then
            sgState.progAt = now
            sgState.progChecked = true
            sgState.prog = (type(res) == "table") and res or nil
        end
        return sgState.prog
    end

    local function getHauntedCastleFolder()
        local map = workspace:FindFirstChild("Map")
        if not map then return nil end
        return map:FindFirstChild("Haunted Castle") or map:FindFirstChild("HauntedCastle")
    end

    local function ensureSea(targetSea, reason)
        if WorldSea == targetSea then return true end
        setSgStatus("🌊 Đang chuyển sang Biển " .. tostring(targetSea) .. " (" .. tostring(reason) .. ")...")
        if (os.clock() - sgState.lastTravelAt) >= 8.0 then
            sgState.lastTravelAt = os.clock()
            if targetSea == 3 then
                safeCommF("TravelZou")
            elseif targetSea == 2 then
                safeCommF("TravelDressrosa")
            end
        end
        return false
    end

    local function findAliveMobInList(nameList)
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return nil end
        local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local best, bestDist = nil, math.huge
        for _, mob in ipairs(enemies:GetChildren()) do
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local root = mob:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and root then
                for _, nm in ipairs(nameList) do
                    if mobNameMatches(mob.Name, nm) then
                        local d = myRoot and (myRoot.Position - root.Position).Magnitude or 0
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

    local function stepFarmBonesSea3(labelPrefix)
        if not ensureSea(3, "cày 500 Xương Haunted Castle") then return end
        setSgStatus(string.format("%s (%d/500 Xương)...", labelPrefix or "🦴 Đang cày Xương tại Haunted Castle", sgState.bones))
        local mob = findAliveMobInList(SG_CFG.BONE_MOBS)
        if mob then
            engageTarget(mob, mob.Name, _G.SelectWeapon, false)
            return
        end
        clearFarmTarget()
        sgState.boneCampIdx = (sgState.boneCampIdx % #SG_CFG.HAUNTED_BONE_CAMPS) + 1
        toTarget(CFrame.new(SG_CFG.HAUNTED_BONE_CAMPS[sgState.boneCampIdx]), function()
            return (not _G.AutoSoulGuitar) or (findAliveMobInList(SG_CFG.BONE_MOBS) ~= nil)
        end)
    end

    -- Ải 1: Cầu nguyện Bia Mộ vào Đêm Trăng Tròn (Full Moon)
    local function stepPrayFullMoon()
        if not ensureSea(3, "Ải 1: Cầu nguyện Bia Mộ Full Moon") then return end
        local fm = isFullMoonNow()
        local night = isNightNow()
        if fm and night then
            setSgStatus("🌕 Ải 1/6: Đêm Trăng Tròn! Đang bay tới Bia Mộ Haunted Castle cầu nguyện...", "sg_stage1_pray")
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - SG_CFG.GRAVESTONE_POS).Magnitude > 14 then
                toTarget(CFrame.new(SG_CFG.GRAVESTONE_POS + Vector3.new(0, 2, 3)), function() return not _G.AutoSoulGuitar end)
                return
            end
            if (os.clock() - sgState.lastPrayAt) < 2.2 then return end
            sgState.lastPrayAt = os.clock()
            stopFarmMovement()
            safeCommF("gravestoneEvent", 2)
            task.wait(0.3)
            safeCommF("gravestoneEvent", 2, true)
            clickDialogueOpt1()
            task.wait(0.45)
            clickDialogueOpt1()
            queryPuzzleProgress(true)
            return
        end

        if fm and not night then
            if sgState.bones < 500 then
                stepFarmBonesSea3("🌕 Ải 1/6: Phòng có Full Moon hôm nay! Tranh thủ cày Xương chờ 18:00 tối")
            else
                local waitPos = SG_CFG.GRAVESTONE_POS + Vector3.new(0, 28, 0)
                local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if not hrp or (hrp.Position - waitPos).Magnitude > 45 then
                    toTarget(CFrame.new(waitPos))
                else
                    holdWaitHover(waitPos)
                end
                setSgStatus("🌕 Ải 1/6: Phòng có Full Moon hôm nay — đang chờ 18:00 tối để Cầu Mộ bắt đầu Puzzle...")
            end
            return
        end

        if _G.SoulGuitarAutoHopFullMoon == true then
            if (os.clock() - sgState.lastHopAt) >= 7.0 then
                sgState.lastHopAt = os.clock()
                setSgStatus("🌕 Ải 1/6: Chưa có Trăng Tròn — đang tự Hop Server tìm Full Moon...", "sg_hop_fm")
                if type(serverHop) == "function" then serverHop(false) end
            end
            return
        end

        if sgState.bones < 500 then
            stepFarmBonesSea3("⏳ Ải 1/6: Chờ Full Moon (bật 'Tự Hop tìm Full Moon' để nhảy phòng) · Tranh thủ cày Xương")
        else
            local waitPos = SG_CFG.GRAVESTONE_POS + Vector3.new(0, 28, 0)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp or (hrp.Position - waitPos).Magnitude > 45 then
                toTarget(CFrame.new(waitPos))
            else
                holdWaitHover(waitPos)
            end
            setSgStatus("⏳ Ải 1/6: Đã đủ 500 Xương — đang chờ Đêm Trăng Tròn (Full Moon) tại Haunted Castle...")
        end
    end

    -- Ải 2: Hạ cùng lúc 6 Living Zombie tại Đầm Lầy Máu (gom tụ 1 điểm & luôn đánh con nhiều máu nhất để chết đồng loạt!)
    local function stepSwampSixZombies()
        if not ensureSea(3, "Ải 2: Hạ 6 Living Zombie cùng lúc") then return end
        local enemies = workspace:FindFirstChild("Enemies")
        local zombies = {}
        local highestHpMob = nil
        local highestHp = -1
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if mobNameMatches(mob.Name, "Living Zombie") then
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    local root = mob:FindFirstChild("HumanoidRootPart")
                    if hum and hum.Health > 0 and root and (root.Position - SG_CFG.SWAMP_CENTER).Magnitude <= 650 then
                        table.insert(zombies, { Mob = mob, Hum = hum, Root = root })
                        if hum.Health > highestHp then
                            highestHp = hum.Health
                            highestHpMob = mob
                        end
                    end
                end
            end
        end

        if #zombies == 0 then
            clearFarmTarget()
            setSgStatus("🧟 Ải 2/6: Đang bay ra Đầm Lầy Máu chờ 6 Living Zombie xuất hiện...", "sg_stage2_wait")
            local hoverPos = SG_CFG.SWAMP_CENTER + Vector3.new(0, 22, 0)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp or (hrp.Position - hoverPos).Magnitude > 40 then
                toTarget(CFrame.new(hoverPos), function() return not _G.AutoSoulGuitar end)
            else
                holdWaitHover(hoverPos)
            end
            return
        end

        -- Gom toàn bộ Living Zombie vào 1 điểm cố định để mọi đòn M1 lan đều & rút máu đồng bộ cả 6 con!
        for _, z in ipairs(zombies) do
            pcall(function()
                z.Root.CFrame = CFrame.new(SG_CFG.SWAMP_CENTER)
                z.Root.AssemblyLinearVelocity = Vector3.zero
                z.Root.CanCollide = false
                z.Hum.WalkSpeed = 0
                z.Hum.JumpPower = 0
            end)
        end

        setSgStatus(string.format("🧟 Ải 2/6: Đang gom & rút máu đồng đều %d/6 Living Zombie để hạ cùng lúc!", #zombies), "sg_stage2_kill")
        if highestHpMob then
            engageTarget(highestHpMob, "Living Zombie", _G.SelectWeapon, false)
        end
    end

    -- Ải 3: Giải 7 Bảng Mộ Trái / Phải (Placard1..Placard7)
    -- Sửa triệt để: đếm bia mộ/thánh giá 3D thật (bỏ mô đất/hàng rào/cây/bảng), tự sửa bảng bấm sai, và quét Gray-code 7-bit theo độ tin cậy để đảm bảo luôn qua Ải 3!
    local WHITE_BRICK_COLORS = {
        ["Institutional white"] = true,
        ["Pearl"] = true,
        ["White"] = true,
        ["Lily white"] = true,
        ["Ghost grey"] = true,
        ["Phosph. white"] = true,
        ["Quill grey"] = true,
    }

    local GRAVE_EXCLUDE_KW = {
        "soil", "dirt", "mud", "grass", "floor", "ground", "road", "path",
        "sidewalk", "pave", "curb", "fence", "gate", "iron", "rail", "pillar",
        "wall", "roof", "castle", "house", "building", "tree", "leaf", "leaves",
        "foliage", "bush", "branch", "trunk", "bark", "lamp", "lantern", "light",
        "torch", "candle", "flower", "vine", "statue", "arch", "step", "stair",
        "water", "placard", "sign", "board", "post",
    }

    local GRAVE_NAME_KW = {
        "grave", "tomb", "headstone", "cross", "rip", "coffin", "casket",
        "marker", "memorial",
    }

    local NON_GRAVE_MATERIALS = {
        [Enum.Material.Grass] = true,
        [Enum.Material.LeafyGrass] = true,
        [Enum.Material.Ground] = true,
        [Enum.Material.Mud] = true,
        [Enum.Material.Sand] = true,
        [Enum.Material.Snow] = true,
        [Enum.Material.Water] = true,
        [Enum.Material.Neon] = true,
        [Enum.Material.Glass] = true,
        [Enum.Material.Metal] = true,
        [Enum.Material.CorrodedMetal] = true,
        [Enum.Material.DiamondPlate] = true,
        [Enum.Material.Foil] = true,
    }

    local function horizUnitSg(v)
        local hv = Vector3.new(v.X, 0, v.Z)
        if hv.Magnitude < 0.001 then return nil end
        return hv.Unit
    end

    local function isBrightGrayColor3(c)
        if typeof(c) ~= "Color3" then return false end
        local maxC = math.max(c.R, c.G, c.B)
        local minC = math.min(c.R, c.G, c.B)
        local lum = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
        return lum >= 0.72 and (maxC - minC) <= 0.22
    end

    local function getColorLum(c)
        if typeof(c) ~= "Color3" then return 0 end
        return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
    end

    local function getPartWorldYBounds(bp)
        local cf = bp.CFrame
        local sz = bp.Size
        local halfY = 0.5 * (math.abs(cf.XVector.Y) * sz.X + math.abs(cf.YVector.Y) * sz.Y + math.abs(cf.ZVector.Y) * sz.Z)
        local py = bp.Position.Y
        return py - halfY, py + halfY
    end

    local function getPlacardBoardPart(sideObj)
        if not sideObj then return nil end
        local cd = sideObj:FindFirstChildWhichIsA("ClickDetector", true)
        if cd and cd.Parent and cd.Parent:IsA("BasePart") and cd.Parent.Transparency < 0.85 then
            return cd.Parent
        end
        if sideObj:IsA("BasePart") and sideObj.Transparency < 0.85 then
            return sideObj
        end
        local bestPart, bestArea = nil, -1
        for _, desc in ipairs(sideObj:GetDescendants()) do
            if desc:IsA("BasePart") and desc.Transparency < 0.85 then
                local sz = desc.Size
                local area = sz.X * sz.Y + sz.Y * sz.Z + sz.X * sz.Z
                if area > bestArea then
                    bestArea = area
                    bestPart = desc
                end
            end
        end
        return bestPart
    end

    local function isPlacardSideWhite(sideObj)
        if not sideObj then return false end
        local board = getPlacardBoardPart(sideObj)
        if board then
            local bcName = board.BrickColor and board.BrickColor.Name or ""
            if WHITE_BRICK_COLORS[bcName] or isBrightGrayColor3(board.Color) then
                return true
            end
        end
        for _, desc in ipairs(sideObj:GetDescendants()) do
            if desc:IsA("Frame") and desc.Parent and desc.Parent:IsA("SurfaceGui")
                and desc.BackgroundTransparency < 0.6 and isBrightGrayColor3(desc.BackgroundColor3) then
                return true
            elseif desc:IsA("BasePart") and desc ~= board and desc.Transparency < 0.85 then
                local sz = desc.Size
                if (sz.X * sz.Y + sz.Y * sz.Z + sz.X * sz.Z) >= 1.2 then
                    local bcName = desc.BrickColor and desc.BrickColor.Name or ""
                    if WHITE_BRICK_COLORS[bcName] or isBrightGrayColor3(desc.Color) then
                        return true
                    end
                end
            end
        end
        return false
    end

    local function readSideVisualSig(sideObj)
        local board = getPlacardBoardPart(sideObj)
        if not board then return "none", 0 end
        local c = board.Color
        local bc = board.BrickColor and board.BrickColor.Name or ""
        local fStr = ""
        local fLum = getColorLum(c)
        for _, desc in ipairs(sideObj:GetDescendants()) do
            if desc:IsA("Frame") and desc.Parent and desc.Parent:IsA("SurfaceGui") and desc.BackgroundTransparency < 0.6 then
                local fc = desc.BackgroundColor3
                fStr = fStr .. string.format("|%.2f,%.2f,%.2f", fc.R, fc.G, fc.B)
                fLum = math.max(fLum, getColorLum(fc))
            end
        end
        return string.format("%s|%.2f,%.2f,%.2f|%.2f|%s%s", bc, c.R, c.G, c.B, board.Transparency, tostring(board.Material), fStr), fLum
    end

    local function getObjectPosSg(obj)
        if not obj then return nil end
        local board = getPlacardBoardPart(obj)
        if board then return board.Position end
        if obj:IsA("BasePart") then return obj.Position end
        if obj:IsA("Model") then
            local p = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
            if p then return p.Position end
        end
        return nil
    end

    local function findSideChild(placard, sideName)
        local direct = placard:FindFirstChild(sideName)
        if direct then return direct end
        local target = string.lower(sideName)
        for _, ch in ipairs(placard:GetChildren()) do
            if string.lower(ch.Name) == target then return ch end
        end
        return nil
    end

    local function collectPlacardRows(hc)
        local rows = {}
        for i = 1, 7 do
            local placard = hc:FindFirstChild("Placard" .. tostring(i))
            if placard then
                local leftObj = findSideChild(placard, "Left")
                local rightObj = findSideChild(placard, "Right")
                if leftObj and rightObj then
                    local leftPos = getObjectPosSg(leftObj)
                    local rightPos = getObjectPosSg(rightObj)
                    local leftCd = leftObj:FindFirstChildWhichIsA("ClickDetector", true)
                    local rightCd = rightObj:FindFirstChildWhichIsA("ClickDetector", true)
                    if leftPos and rightPos and leftCd and rightCd then
                        table.insert(rows, {
                            idx = i,
                            placard = placard,
                            leftObj = leftObj,
                            rightObj = rightObj,
                            leftPos = leftPos,
                            rightPos = rightPos,
                            leftPart = getPlacardBoardPart(leftObj),
                            rightPart = getPlacardBoardPart(rightObj),
                            leftCd = leftCd,
                            rightCd = rightCd,
                            mid = (leftPos + rightPos) * 0.5,
                            leftGraves = 0,
                            rightGraves = 0,
                            diff = 0,
                            predBit = 0,
                        })
                    end
                end
            end
        end
        table.sort(rows, function(a, b) return a.idx < b.idx end)
        return rows
    end

    local function containsAnyKw(lowerStr, kwList)
        for _, kw in ipairs(kwList) do
            if lowerStr:find(kw, 1, true) then return true end
        end
        return false
    end

    local function isInsideExcludedAncestry(inst, hc)
        local cur = inst
        while cur and cur ~= hc and cur ~= workspace do
            local nm = string.lower(cur.Name)
            if nm:sub(1, 7) == "placard" or nm == "trophies" or nm == "tablet" or nm == "labpuzzle"
                or nm == "npcs" or nm == "enemies" then
                return true
            end
            cur = cur.Parent
        end
        return false
    end

    local function hasGraveKeywordUp(inst, hc)
        local cur = inst
        while cur and cur ~= hc and cur ~= workspace do
            local nm = string.lower(cur.Name)
            if not (nm:find("graveyard", 1, true) or nm:find("cemetery", 1, true)) then
                if containsAnyKw(nm, GRAVE_NAME_KW) then
                    local isPluralFolder = (nm == "graves" or nm == "gravestones" or nm == "tombstones" or nm == "tombs")
                    return true, (not isPluralFolder) and cur or nil
                end
            end
            cur = cur.Parent
        end
        return false, nil
    end

    local function hasExcludeKeywordUp(inst, hc)
        local cur = inst
        while cur and cur ~= hc and cur ~= workspace do
            local nm = string.lower(cur.Name)
            if containsAnyKw(nm, GRAVE_EXCLUDE_KW) and not containsAnyKw(nm, GRAVE_NAME_KW) then
                return true
            end
            cur = cur.Parent
        end
        return false
    end

    local function clusterGraveParts(partList)
        local clusters = {}
        local visited = {}
        local n = #partList
        for i = 1, n do
            if not visited[i] then
                visited[i] = true
                local queue = { i }
                local qHead = 1
                local sumX, sumZ, cnt = 0, 0, 0
                local minX, maxX = math.huge, -math.huge
                local minZ, maxZ = math.huge, -math.huge
                local minY, maxY = math.huge, -math.huge
                while qHead <= #queue do
                    local cur = partList[queue[qHead]]
                    qHead = qHead + 1
                    cnt = cnt + 1
                    sumX = sumX + cur.pos.X
                    sumZ = sumZ + cur.pos.Z
                    if cur.pos.X < minX then minX = cur.pos.X end
                    if cur.pos.X > maxX then maxX = cur.pos.X end
                    if cur.pos.Z < minZ then minZ = cur.pos.Z end
                    if cur.pos.Z > maxZ then maxZ = cur.pos.Z end
                    if cur.botY < minY then minY = cur.botY end
                    if cur.topY > maxY then maxY = cur.topY end
                    for j = 1, n do
                        if not visited[j] then
                            local nxt = partList[j]
                            local dx = cur.pos.X - nxt.pos.X
                            local dz = cur.pos.Z - nxt.pos.Z
                            local sameModel = (cur.model ~= nil and cur.model == nxt.model and (dx * dx + dz * dz) <= 9.0)
                            if sameModel or (dx * dx + dz * dz) <= 5.29 then
                                visited[j] = true
                                table.insert(queue, j)
                            end
                        end
                    end
                end
                local cHeight = maxY - minY
                local cSpanXZ = math.max(maxX - minX, maxZ - minZ)
                if cHeight >= 1.35 and cHeight <= 6.8 and cSpanXZ <= 7.5 then
                    table.insert(clusters, {
                        pos = Vector3.new(sumX / cnt, (minY + maxY) * 0.5, sumZ / cnt),
                        height = cHeight,
                        parts = cnt,
                    })
                end
            end
        end
        return clusters
    end

    local function countGravesForPlacards(hc, rows)
        if not hc or #rows < 2 then return 0, false end

        local roadAxis = horizUnitSg(rows[#rows].mid - rows[1].mid)
        if not roadAxis then return 0, false end

        local minRoad, maxRoad, sumBaseY, sumPairDist = math.huge, -math.huge, 0, 0
        local origin = rows[1].mid
        local projs = {}
        for i, r in ipairs(rows) do
            local pr = (r.mid - origin):Dot(roadAxis)
            table.insert(projs, pr)
            if pr < minRoad then minRoad = pr end
            if pr > maxRoad then maxRoad = pr end
            sumBaseY = sumBaseY + r.mid.Y
            sumPairDist = sumPairDist + (r.leftPos - r.rightPos).Magnitude
        end
        table.sort(projs)
        local gaps = {}
        for i = 2, #projs do
            local g = projs[i] - projs[i - 1]
            if g > 2 then table.insert(gaps, g) end
        end
        table.sort(gaps)
        local rowSpacing = (#gaps > 0) and math.clamp(gaps[math.floor((#gaps + 1) * 0.5)], 8, 30) or 14
        local baseY = sumBaseY / #rows
        local avgPairDist = sumPairDist / #rows
        local acrossRoad = avgPairDist >= 8
        local perpAxis = Vector3.new(-roadAxis.Z, 0, roadAxis.X)

        local namedParts, geomParts = {}, {}
        for _, desc in ipairs(hc:GetDescendants()) do
            if desc:IsA("BasePart") and desc.Transparency < 0.85 and not isInsideExcludedAncestry(desc, hc) then
                local pos = desc.Position
                local pr = (pos - origin):Dot(roadAxis)
                if pr >= (minRoad - rowSpacing * 0.65) and pr <= (maxRoad + rowSpacing * 0.65)
                    and pos.Y >= (baseY - 6) and pos.Y <= (baseY + 12) then
                    local perpDist = math.abs((pos - origin):Dot(perpAxis))
                    if perpDist <= 95 then
                        local botY, topY = getPartWorldYBounds(desc)
                        local sz = desc.Size
                        local horizMax = math.max(sz.X, sz.Z)
                        local height = topY - botY
                        local isNamed, namedOwner = hasGraveKeywordUp(desc, hc)
                        local isExcl = hasExcludeKeywordUp(desc, hc)
                        local entry = {
                            pos = pos,
                            botY = botY,
                            topY = topY,
                            model = namedOwner or (desc.Parent and desc.Parent:IsA("Model") and desc.Parent ~= hc and desc.Parent or nil),
                        }
                        if isNamed and (not isExcl) and (not NON_GRAVE_MATERIALS[desc.Material])
                            and horizMax <= 9.5 and height <= 9.5 and height >= 0.4 then
                            local isLowSoil = (height < 1.1 and topY <= baseY + 0.8 and desc.Color.R > desc.Color.B + 0.07)
                            if not isLowSoil then
                                table.insert(namedParts, entry)
                            end
                        elseif (not isExcl) and (not NON_GRAVE_MATERIALS[desc.Material])
                            and horizMax <= 9.5 and height <= 9.5 and height >= 0.4 then
                            local lum = getColorLum(desc.Color)
                            local isLowSoil = (height < 1.3 and topY <= baseY + 0.9 and desc.Color.R > desc.Color.B + 0.07)
                            local isThinFenceBar = (height >= 3.5 and math.min(sz.X, sz.Z) < 0.45 and lum < 0.22)
                            if (not isLowSoil) and (not isThinFenceBar) then
                                table.insert(geomParts, entry)
                            end
                        end
                    end
                end
            end
        end

        local usedNamed = (#namedParts >= 10)
        local clusters = clusterGraveParts(usedNamed and namedParts or geomParts)

        for _, r in ipairs(rows) do
            r.leftGraves = 0
            r.rightGraves = 0
        end

        local sameFenceForward = perpAxis
        if not acrossRoad then
            local posCnt, negCnt = 0, 0
            for _, cl in ipairs(clusters) do
                local d = (cl.pos - origin):Dot(perpAxis)
                if d > 1.5 then posCnt = posCnt + 1 elseif d < -1.5 then negCnt = negCnt + 1 end
            end
            if negCnt > posCnt then sameFenceForward = -perpAxis end
        end

        local counted = 0
        for _, cl in ipairs(clusters) do
            local bestRow, bestRoadErr = nil, rowSpacing * 0.48
            for _, r in ipairs(rows) do
                local err = math.abs((cl.pos - r.mid):Dot(roadAxis))
                if err < bestRoadErr then
                    bestRoadErr = err
                    bestRow = r
                end
            end
            if bestRow then
                if acrossRoad then
                    local sideDirL = horizUnitSg(bestRow.leftPos - bestRow.rightPos)
                    if sideDirL then
                        local dLeft = (cl.pos - bestRow.leftPos):Dot(sideDirL)
                        local dRight = (cl.pos - bestRow.rightPos):Dot(-sideDirL)
                        if dLeft >= 1.5 and dLeft <= 75 then
                            bestRow.leftGraves = bestRow.leftGraves + 1
                            counted = counted + 1
                        elseif dRight >= 1.5 and dRight <= 75 then
                            bestRow.rightGraves = bestRow.rightGraves + 1
                            counted = counted + 1
                        end
                    end
                else
                    local fwd = (cl.pos - bestRow.mid):Dot(sameFenceForward)
                    if fwd >= 1.5 and fwd <= 75 then
                        local lrSign = ((bestRow.leftPos - bestRow.rightPos):Dot(roadAxis) >= 0) and 1 or -1
                        local off = (cl.pos - bestRow.mid):Dot(roadAxis) * lrSign
                        if off >= 0 then
                            bestRow.leftGraves = bestRow.leftGraves + 1
                        else
                            bestRow.rightGraves = bestRow.rightGraves + 1
                        end
                        counted = counted + 1
                    end
                end
            end
        end

        for _, r in ipairs(rows) do
            r.diff = math.abs(r.leftGraves - r.rightGraves)
            r.predBit = (r.rightGraves > r.leftGraves) and 1 or 0
        end
        return counted, usedNamed
    end

    local function xorInt7(a, b)
        local res, bitVal = 0, 1
        for _ = 1, 7 do
            local ab = a % 2
            local bb = b % 2
            if ab ~= bb then res = res + bitVal end
            a = math.floor(a * 0.5)
            b = math.floor(b * 0.5)
            bitVal = bitVal * 2
        end
        return res
    end

    local function getBit7(mask, zeroIdx)
        return math.floor(mask / (2 ^ zeroIdx)) % 2
    end

    local function buildPlacardCandidateQueue(rows)
        local predMask = 0
        local order = {}
        for i = 1, #rows do
            local r = rows[i]
            if r.predBit == 1 then predMask = predMask + (2 ^ (i - 1)) end
            table.insert(order, { pos = i, diff = r.diff, idx = r.idx })
        end
        -- Độ tin cậy thấp nhất (chênh lệch mộ ít / hòa) đứng trước để Gray code đảo ngay từ những bước đầu tiên!
        table.sort(order, function(a, b)
            if a.diff ~= b.diff then return a.diff < b.diff end
            return a.idx < b.idx
        end)

        local queue, seen = {}, {}
        local function pushMask(m)
            if m >= 0 and m < 128 and not seen[m] then
                seen[m] = true
                table.insert(queue, m)
            end
        end

        local allFlip = (2 ^ #rows) - 1
        pushMask(predMask)
        pushMask(xorInt7(predMask, allFlip))
        if #rows == 7 then
            pushMask(104) -- L,L,L,R,L,R,R
            pushMask(23)  -- R,R,R,L,R,L,L
            pushMask(11)  -- R,R,L,R,L,L,L
            pushMask(116) -- L,L,R,L,R,R,R
        end

        local total = 2 ^ #rows
        for k = 0, total - 1 do
            local g = xorInt7(k, math.floor(k * 0.5))
            local mapped = predMask
            for oIdx = 1, #order do
                if getBit7(g, oIdx - 1) == 1 then
                    local rowBit = 2 ^ (order[oIdx].pos - 1)
                    mapped = xorInt7(mapped, rowBit)
                end
            end
            pushMask(mapped)
        end
        return queue, predMask
    end

    local function moveNearPlacardPart(bp, cd, forceCloser)
        if not bp then return end
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local maxDist = forceCloser and 11 or math.clamp(((cd and cd.MaxActivationDistance) or 32) - 6, 10, 24)
        if (hrp.Position - bp.Position).Magnitude > maxDist then
            toTarget(CFrame.new(bp.Position + Vector3.new(0, 3, 0)), function() return not _G.AutoSoulGuitar end)
        end
    end

    local function clickSideOnce(sideObj, sidePart, cd, clickFn, forceCloser)
        if not cd then return false, false end
        moveNearPlacardPart(sidePart, cd, forceCloser)
        local sigBefore, lumBefore = readSideVisualSig(sideObj)
        local ok = pcall(clickFn, cd, 0)
        if not ok then pcall(clickFn, cd) end
        task.wait(0.18)
        local sigAfter, lumAfter = readSideVisualSig(sideObj)
        return (sigAfter ~= sigBefore), (lumAfter > lumBefore + 0.15)
    end

    local function applyPlacardRowBit(row, wantBit, clickFn, solver)
        local wantObj = (wantBit == 1) and row.rightObj or row.leftObj
        local wantPart = (wantBit == 1) and row.rightPart or row.leftPart
        local wantCd = (wantBit == 1) and row.rightCd or row.leftCd
        local otherObj = (wantBit == 1) and row.leftObj or row.rightObj
        local otherPart = (wantBit == 1) and row.leftPart or row.rightPart
        local otherCd = (wantBit == 1) and row.leftCd or row.rightCd

        local wantWhite = isPlacardSideWhite(wantObj)
        local otherWhite = isPlacardSideWhite(otherObj)

        if solver.visualReliable and wantWhite and (not otherWhite) then
            solver.assumedBits[row.idx] = wantBit
            return false
        end
        if (not solver.visualReliable) and solver.assumedBits[row.idx] == wantBit then
            return false
        end

        local didClick = false
        if not wantWhite then
            local changed = clickSideOnce(wantObj, wantPart, wantCd, clickFn, solver.forceCloser)
            didClick = true
            if changed then
                solver.visualHits = solver.visualHits + 1
                solver.visualReliable = true
            else
                solver.visualMisses = solver.visualMisses + 1
                if solver.visualMisses >= 2 and solver.visualHits == 0 then
                    solver.visualReliable = false
                end
            end
            wantWhite = isPlacardSideWhite(wantObj)
            if (not wantWhite) and (not changed) and solver.visualReliable then
                local changedRetry = clickSideOnce(wantObj, wantPart, wantCd, clickFn, true)
                if changedRetry then solver.visualHits = solver.visualHits + 1 end
            end
        end

        otherWhite = isPlacardSideWhite(otherObj)
        if solver.visualReliable and otherWhite then
            if solver.exclusive == nil then
                solver.exclusive = false
            end
            clickSideOnce(otherObj, otherPart, otherCd, clickFn, solver.forceCloser)
            didClick = true
        elseif didClick and solver.exclusive == nil then
            solver.exclusive = true
        end

        solver.assumedBits[row.idx] = wantBit
        return didClick
    end

    local function stepGraveyardPlacards()
        if not ensureSea(3, "Ải 3: Giải 7 Bảng Mộ Nghĩa Trang") then return end
        local hc = getHauntedCastleFolder()
        local clickFn = getClickDetectorFnSg()
        if not hc or type(clickFn) ~= "function" then
            setSgStatus("🪦 Ải 3/6: Đang chờ bản đồ Nghĩa Trang Haunted Castle tải...", "sg_stage3_load")
            task.wait(0.45)
            return
        end

        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - SG_CFG.GRAVEYARD_POS).Magnitude > 140 then
            setSgStatus("🪦 Ải 3/6: Đang bay về Nghĩa Trang Haunted Castle giải 7 Bảng Mộ...", "sg_stage3_fly")
            toTarget(CFrame.new(SG_CFG.GRAVEYARD_POS + Vector3.new(0, 6, 0)), function() return not _G.AutoSoulGuitar end)
            return
        end

        local solver = sgState.placardSolver
        if not solver or solver.hc ~= hc then
            local rows = collectPlacardRows(hc)
            if #rows < 2 then
                setSgStatus("🪦 Ải 3/6: Đang tới gần hàng 7 bảng mộ để tải đầy đủ vật thể...", "sg_stage3_wait_rows")
                toTarget(CFrame.new(SG_CFG.GRAVEYARD_POS + Vector3.new(0, 5, 0)), function() return not _G.AutoSoulGuitar end)
                task.wait(0.35)
                return
            end
            local centerPos = rows[math.floor((#rows + 1) * 0.5)].mid
            if hrp and (hrp.Position - centerPos).Magnitude > 48 then
                toTarget(CFrame.new(centerPos + Vector3.new(0, 4, 0)), function() return not _G.AutoSoulGuitar end)
            end
            task.wait(0.25)
            local graveTotal, usedNamed = countGravesForPlacards(hc, rows)
            local queue, predMask = buildPlacardCandidateQueue(rows)
            local summaryParts = {}
            for _, r in ipairs(rows) do
                table.insert(summaryParts, string.format("%d:%d-%d", r.idx, r.leftGraves, r.rightGraves))
            end
            solver = {
                hc = hc,
                rows = rows,
                queue = queue,
                predMask = predMask,
                stepIdx = 1,
                graveTotal = graveTotal,
                usedNamed = usedNamed,
                summary = table.concat(summaryParts, " "),
                exclusive = nil,
                visualReliable = true,
                visualHits = 0,
                visualMisses = 0,
                forceCloser = false,
                assumedBits = {},
                pass = 1,
            }
            for _, r in ipairs(rows) do
                local lw = isPlacardSideWhite(r.leftObj)
                local rw = isPlacardSideWhite(r.rightObj)
                if rw and not lw then solver.assumedBits[r.idx] = 1
                elseif lw and not rw then solver.assumedBits[r.idx] = 0
                else solver.assumedBits[r.idx] = -1 end
            end
            sgState.placardSolver = solver
        end

        if solver.stepIdx > #solver.queue then
            solver.pass = solver.pass + 1
            solver.stepIdx = 1
            solver.forceCloser = true
            solver.visualReliable = true
            solver.visualHits = 0
            solver.visualMisses = 0
            local graveTotal, usedNamed = countGravesForPlacards(hc, solver.rows)
            solver.graveTotal = graveTotal
            solver.usedNamed = usedNamed
            local sp = {}
            for _, r in ipairs(solver.rows) do
                table.insert(sp, string.format("%d:%d-%d", r.idx, r.leftGraves, r.rightGraves))
            end
            solver.summary = table.concat(sp, " ")
            solver.queue, solver.predMask = buildPlacardCandidateQueue(solver.rows)
            setSgStatus(string.format(
                "🪦 Ải 3/6: Quét lại vòng %d (áp sát bảng · đếm được %d bia mộ · %s)...",
                solver.pass, solver.graveTotal, solver.summary
            ), "sg_stage3_retry_" .. tostring(solver.pass))
            task.wait(0.3)
            return
        end

        local mask = solver.queue[solver.stepIdx]
        local totalCandidates = #solver.queue
        local label
        if solver.stepIdx == 1 then
            label = string.format("đếm %d bia mộ thật (%s)", solver.graveTotal, solver.summary)
        elseif solver.stepIdx == 2 then
            label = "đảo chiều Trái/Phải"
        else
            label = string.format("tự hiệu chỉnh %d/%d", solver.stepIdx, totalCandidates)
        end
        setSgStatus(string.format("🪦 Ải 3/6: Đang giải 7 Bảng Mộ [%s]...", label), "sg_stage3_placards")

        local anyClicked = false
        for i = 1, #solver.rows do
            if not _G.AutoSoulGuitar or not modeCanMove("soul_guitar") then return end
            local r = solver.rows[i]
            local wantBit = getBit7(mask, i - 1)
            if applyPlacardRowBit(r, wantBit, clickFn, solver) then
                anyClicked = true
            end
        end

        solver.stepIdx = solver.stepIdx + 1
        task.wait(anyClicked and 0.22 or 0.08)
        local progAfter = queryPuzzleProgress(true)
        if progAfter and progAfter.Gravestones == true then
            sgState.placardSolver = nil
            setSgStatus("✅ Đã giải xong Ải 3/6 (7 Bảng Mộ Nghĩa Trang)! Chuẩn bị lên gặp Hồn Ma...", "sg_stage3_done")
        end
    end

    -- Ải 4: Nói chuyện với NPC Hồn Ma (Ghost) bên trong Lâu Đài
    local function stepGhostNpc()
        if not ensureSea(3, "Ải 4: Nói chuyện NPC Hồn Ma (Ghost)") then return end
        setSgStatus("👻 Ải 4/6: Đang bay lên phòng Hồn Ma (Ghost) nói chuyện mở khóa Tầng Hầm...", "sg_stage4_ghost")
        local ghostPos = SG_CFG.GHOST_POS
        local ghostNpc = nil
        local npcs = workspace:FindFirstChild("NPCs")
        if npcs then
            for _, npc in ipairs(npcs:GetChildren()) do
                if normVi(npc.Name):find("ghost", 1, true) then
                    local p = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart", true)
                    if p and (p.Position - SG_CFG.GHOST_POS).Magnitude <= 120 then
                        ghostNpc = npc
                        ghostPos = p.Position
                        break
                    end
                end
            end
        end
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - ghostPos).Magnitude > 14 then
            toTarget(CFrame.new(ghostPos + Vector3.new(0, 2, 3)), function() return not _G.AutoSoulGuitar end)
            return
        end
        if (os.clock() - sgState.lastGhostAt) < 2.2 then return end
        sgState.lastGhostAt = os.clock()
        stopFarmMovement()
        safeCommF("GuitarPuzzleProgress", "Ghost")
        if ghostNpc then
            local pp = ghostNpc:FindFirstChildWhichIsA("ProximityPrompt", true)
            local pFn = getPromptFnSg()
            if pp and type(pFn) == "function" then
                pcall(pFn, pp)
                task.wait(0.25)
            end
        end
        clickDialogueOpt1()
        task.wait(0.45)
        queryPuzzleProgress(true)
    end

    -- Ải 5: Xếp bảng mạch Tầng Hầm (Tablet.Segment1..10) theo hướng Cúp ngoài Vườn (Trophies)
    local function readGardenTrophySlots(hc)
        local trophiesFolder = hc and hc:FindFirstChild("Trophies")
        if not trophiesFolder then return nil end

        local entries = {}
        for _, child in ipairs(trophiesFolder:GetChildren()) do
            local p = child:IsA("BasePart") and child
                or (child:IsA("Model") and (child.PrimaryPart or child:FindFirstChild("Handle") or child:FindFirstChildWhichIsA("BasePart", true)))
                or child:FindFirstChildWhichIsA("BasePart", true)
            if p then
                local ln = string.lower(child.Name)
                local handle = child:FindFirstChild("Handle", true)
                local isTrophy = ln:find("trophy", 1, true) ~= nil or handle ~= nil
                local refPart = (handle and handle:IsA("BasePart") and handle) or p
                local yaw = math.abs(refPart.Orientation.Y) % 180
                local orient = (yaw >= 45 and yaw <= 135) and "horiz" or "vert"
                table.insert(entries, {
                    Name = child.Name,
                    Pos = p.Position,
                    IsTrophy = isTrophy,
                    Orient = isTrophy and orient or "blank",
                    IdxNum = tonumber(child.Name:match("(%d+)")) or 999,
                })
            end
        end
        if #entries == 0 then return nil end

        -- Sắp xếp 10 vị trí dọc theo trục chính của hàng cúp ngoài vườn
        local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
        for _, e in ipairs(entries) do
            if e.Pos.X < minX then minX = e.Pos.X end
            if e.Pos.X > maxX then maxX = e.Pos.X end
            if e.Pos.Z < minZ then minZ = e.Pos.Z end
            if e.Pos.Z > maxZ then maxZ = e.Pos.Z end
        end
        local useX = (maxX - minX) >= (maxZ - minZ)
        local lo = useX and minX or minZ
        local hi = useX and maxX or maxZ

        local slots = {}
        for i = 1, 10 do slots[i] = "blank" end

        if #entries >= 10 then
            table.sort(entries, function(a, b)
                if useX then return a.Pos.X < b.Pos.X end
                return a.Pos.Z < b.Pos.Z
            end)
            for i = 1, 10 do
                slots[i] = entries[i].Orient
            end
        else
            local span = math.max(1, hi - lo)
            for _, e in ipairs(entries) do
                if e.IsTrophy then
                    local coord = useX and e.Pos.X or e.Pos.Z
                    local idx = math.clamp(math.floor(((coord - lo) / span) * 9 + 0.5) + 1, 1, 10)
                    slots[idx] = e.Orient
                end
            end
        end
        return slots
    end

    local function classifySegmentState(seg)
        local line = seg and seg:FindFirstChild("Line")
        if not line or not line:IsA("BasePart") then return "blank" end
        if line.Transparency >= 0.9 or line.Size.Magnitude < 0.1 then
            return "blank"
        end
        -- Trên bảng Tablet Haunted Castle, thanh Line khi ẩn (blank) có Position thụt vào sau mặt bảng hoặc Transparency cao; khi hiện xoay Z ~ 0° (dọc) hoặc ±90° (ngang)
        local rz = math.abs(line.Rotation.Z) % 180
        if rz >= 45 and rz <= 135 then
            return "horiz"
        end
        return "vert"
    end

    local function setSegmentToWanted(seg, wantedState, clickFn)
        if not seg then return end
        local cd = seg:FindFirstChildWhichIsA("ClickDetector", true)
        if not cd then return end
        local line = seg:FindFirstChild("Line")
        local segBase = seg:IsA("BasePart") and seg or seg:FindFirstChildWhichIsA("BasePart")

        local function isBlankNow()
            if not line or not line:IsA("BasePart") then return true end
            if line.Transparency >= 0.9 then return true end
            if segBase and segBase ~= line and (line.Position - segBase.Position).Magnitude > 0.45 then
                -- Một số bản map đẩy Line ra phía sau mặt bảng khi Blank
                return false
            end
            return false
        end

        local function readStateNow()
            if isBlankNow() then return "blank" end
            return classifySegmentState(seg)
        end

        for _ = 1, 4 do
            local cur = readStateNow()
            if cur == wantedState then return end
            pcall(clickFn, cd)
            task.wait(0.22)
        end
    end

    local function stepTrophiesAndTablet()
        if not ensureSea(3, "Ải 5: Xếp Bảng Điện Tầng Hầm theo Cúp") then return end
        local hc = getHauntedCastleFolder()
        if not sgState.cachedGardenSlots then
            setSgStatus("🏆 Ải 5/6: Đang bay ra Vườn Haunted Castle quét hướng 5 chiếc Cúp...", "sg_stage5_garden")
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - SG_CFG.TROPHIES_POS).Magnitude > 45 then
                toTarget(CFrame.new(SG_CFG.TROPHIES_POS), function() return not _G.AutoSoulGuitar end)
                return
            end
            task.wait(0.5)
            hc = getHauntedCastleFolder()
            sgState.cachedGardenSlots = readGardenTrophySlots(hc)
            if not sgState.cachedGardenSlots then
                task.wait(0.6)
                return
            end
        end

        setSgStatus("⚡ Ải 5/6: Đang xuống Tầng Hầm xếp bảng mạch Tablet (10 ô) theo hướng Cúp...", "sg_stage5_tablet")
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - SG_CFG.BASEMENT_POS).Magnitude > 35 then
            toTarget(CFrame.new(SG_CFG.BASEMENT_POS), function() return not _G.AutoSoulGuitar end)
            return
        end

        hc = getHauntedCastleFolder()
        local tablet = hc and hc:FindFirstChild("Tablet")
        local clickFn = getClickDetectorFnSg()
        if not tablet or type(clickFn) ~= "function" then
            task.wait(0.5)
            return
        end

        -- Thử lần lượt 4 phép đối xứng duy nhất (xuôi/ngược x dọc/ngang) để luôn khớp 100% góc tọa độ server!
        sgState.trophySymIdx = (sgState.trophySymIdx % 4) + 1
        local reverseOrder = (sgState.trophySymIdx == 3 or sgState.trophySymIdx == 4)
        local swapAxes = (sgState.trophySymIdx == 2 or sgState.trophySymIdx == 4)

        for segIdx = 1, 10 do
            if not _G.AutoSoulGuitar then return end
            local srcIdx = reverseOrder and (11 - segIdx) or segIdx
            local wanted = sgState.cachedGardenSlots[srcIdx] or "blank"
            if swapAxes and wanted ~= "blank" then
                wanted = (wanted == "horiz") and "vert" or "horiz"
            end
            local seg = tablet:FindFirstChild("Segment" .. tostring(segIdx))
            if seg then
                setSegmentToWanted(seg, wanted, clickFn)
            end
        end

        task.wait(0.55)
        local progAfter = queryPuzzleProgress(true)
        if progAfter and progAfter.Trophies == true then
            sgState.cachedGardenSlots = nil
            sgState.trophySymIdx = 0
        elseif sgState.trophySymIdx == 4 then
            -- Quét lại Vườn nếu cả 4 đối xứng chưa khớp
            sgState.cachedGardenSlots = nil
        end
    end

    -- Ải 6: Ghép màu 10 ô sàn Tầng Hầm (LabPuzzle.ColorFloor Part1..10) khớp màu ống nước trên trần/tường (LabPuzzle.Pipes)
    local function classifyPipeColor(c)
        if typeof(c) ~= "Color3" then return "black" end
        if c.R < 0.25 and c.G < 0.25 and c.B < 0.25 then return "black" end
        if c.R > c.G + 0.14 and c.R > c.B + 0.14 then return "red" end
        if c.G > c.R + 0.09 and c.G > c.B + 0.08 then return "green" end
        if c.B > c.R + 0.10 and c.B > c.G + 0.05 then return "blue" end
        return "black"
    end

    local function stepPipesAndColorFloor()
        if not ensureSea(3, "Ải 6: Ghép màu 10 ô sàn Tầng Hầm") then return end
        setSgStatus("🎨 Ải 6/6: Đang đọc màu ống nước trên trần & bấm 10 ô sàn Tầng Hầm...", "sg_stage6_pipes")
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - SG_CFG.BASEMENT_POS).Magnitude > 35 then
            toTarget(CFrame.new(SG_CFG.BASEMENT_POS), function() return not _G.AutoSoulGuitar end)
            return
        end

        local hc = getHauntedCastleFolder()
        local lab = hc and hc:FindFirstChild("LabPuzzle")
        local clickFn = getClickDetectorFnSg()
        if not lab or type(clickFn) ~= "function" then
            task.wait(0.5)
            return
        end

        local floorFolder = lab:FindFirstChild("ColorFloor")
        local floorModel = (floorFolder and floorFolder:FindFirstChild("Model")) or floorFolder
        local pipesFolder = lab:FindFirstChild("Pipes")
        if not floorModel then
            task.wait(0.5)
            return
        end

        local tiles = {}
        for i = 1, 10 do
            local tPart = floorModel:FindFirstChild("Part" .. tostring(i), true)
            if tPart and tPart:IsA("BasePart") then
                tiles[i] = tPart
            end
        end
        if not tiles[1] or not tiles[10] then
            task.wait(0.5)
            return
        end

        local diffVec = tiles[10].Position - tiles[1].Position
        local totalLen = math.max(1, diffVec.Magnitude)
        local axis = diffVec.Unit
        local stepLen = totalLen / 9

        local targetColors = {}
        for i = 1, 10 do targetColors[i] = "black" end

        if pipesFolder then
            -- Ưu tiên 1: Nếu ống nước đặt tên trùng Part1..Part10 / Pipe1..Pipe10
            local namedMatched = 0
            for i = 1, 10 do
                local directPipe = pipesFolder:FindFirstChild("Part" .. tostring(i), true)
                    or pipesFolder:FindFirstChild("Pipe" .. tostring(i), true)
                if directPipe then
                    local bp = directPipe:IsA("BasePart") and directPipe or directPipe:FindFirstChildWhichIsA("BasePart", true)
                    if bp then
                        local col = classifyPipeColor(bp.Color)
                        if col ~= "black" then
                            targetColors[i] = col
                            namedMatched = namedMatched + 1
                        end
                    end
                end
            end
            -- Ưu tiên 2: Chiếu không gian 3D mọi đoạn ống có màu (Đỏ / Xanh Dương / Xanh Lá) xuống đúng hàng ô sàn bên dưới
            if namedMatched == 0 then
                for _, desc in ipairs(pipesFolder:GetDescendants()) do
                    if desc:IsA("BasePart") and desc.Transparency < 0.8 then
                        local col = classifyPipeColor(desc.Color)
                        if col ~= "black" then
                            local bestIdx, bestProj = nil, stepLen * 0.49
                            for i = 1, 10 do
                                local tPart = tiles[i]
                                if tPart then
                                    local proj = math.abs((desc.Position - tPart.Position):Dot(axis))
                                    if proj < bestProj then
                                        bestProj = proj
                                        bestIdx = i
                                    end
                                end
                            end
                            if bestIdx then
                                targetColors[bestIdx] = col
                            end
                        end
                    end
                end
            end
        end

        for i = 1, 10 do
            if not _G.AutoSoulGuitar then return end
            local tile = tiles[i]
            local wanted = targetColors[i]
            local cd = tile and tile:FindFirstChildWhichIsA("ClickDetector", true)
            if tile and cd then
                for _ = 1, 5 do
                    if classifyPipeColor(tile.Color) == wanted then break end
                    pcall(clickFn, cd)
                    task.wait(0.24)
                end
            end
        end

        task.wait(0.6)
        queryPuzzleProgress(true)
    end

    -- Bước 7A: Cày đủ 5.000 Fragments bằng Đột kích (Raid Đảo 1 -> 5)
    local function stepFarmFragmentsRaid()
        if WorldSea == 1 then
            ensureSea(3, "chạy Raid kiếm 5.000 Fragments")
            return
        end
        local inRaidNow = isInRaid and isInRaid() or false
        if sgState.wasInRaid and not inRaidNow then
            sgState.wasInRaid = false
            sgState.raidEmptySince = 0
            clearFarmTarget()
            stopFarmMovement()
            if type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
                pcall(RuntimeEnv.HAOTOOL_RESET_RAID_FN)
            end
            refreshSoulGuitarMaterials(true)
            task.wait(1.5)
            return
        end
        if not inRaidNow then
            sgState.raidEmptySince = 0
            setSgStatus(string.format("💎 Đã xong 6 Ải Puzzle! Đang vào Raid cày Fragments (%d/5.000)...", sgState.fragments), "sg_mat_frag")
            if startSelectedRaid then
                startSelectedRaid(false)
            end
            return
        end
        sgState.wasInRaid = true
        local mob = type(RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN) == "function" and RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN() or nil
        if mob then
            sgState.raidEmptySince = 0
            setSgStatus(string.format("💎 Đang dọn Đột kích lấy Fragments (%d/5.000) • %s", sgState.fragments, tostring(mob.Name)))
            engageTarget(mob, mob.Name, _G.SelectWeapon, false)
        else
            clearFarmTarget()
            local now = os.clock()
            if sgState.raidEmptySince == 0 then sgState.raidEmptySince = now end
            local nextCF, nextIdx = getNextRaidIslandCFrame and getNextRaidIslandCFrame(now - sgState.raidEmptySince) or nil, nil
            if nextCF then
                setSgStatus(string.format("💎 Đang chuyển Đảo %s trong Raid (%d/5.000 Fragments)...", tostring(nextIdx or "?"), sgState.fragments))
                local safePos = nextCF.Position + Vector3.new(0, 48, 0)
                local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if not hrp or (hrp.Position - safePos).Magnitude > 55 then
                    toTarget(CFrame.new(safePos), function()
                        local found = type(RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN) == "function" and RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN() ~= nil
                        return (not _G.AutoSoulGuitar) or (not isInRaid()) or found
                    end)
                    sgState.raidEmptySince = os.clock()
                else
                    holdWaitHover(safePos)
                end
            end
        end
    end

    -- Bước 7B: Sang Biển 2 vào Thuyền Ma cày 250 Ectoplasm
    local function stepFarmEctoplasmSea2()
        if not ensureSea(2, "cày 250 Ectoplasm tại Thuyền Ma") then return end
        setSgStatus(string.format("👻 Đang cày Ectoplasm trên Thuyền Ma Biển 2 (%d/250)...", sgState.ectoplasm), "sg_mat_ecto")
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and hrp.Position.Z <= 25000 then
            clearFarmTarget()
            toTarget(CFrame.new(SG_CFG.CURSED_SHIP_ENTRANCE), function() return not _G.AutoSoulGuitar end)
            return
        end
        local mob = findAliveMobInList(SG_CFG.CURSED_SHIP_MOBS)
        if mob then
            engageTarget(mob, mob.Name, _G.SelectWeapon, false)
            return
        end
        clearFarmTarget()
        sgState.ectoCampIdx = (sgState.ectoCampIdx % #SG_CFG.CURSED_SHIP_CAMPS) + 1
        toTarget(CFrame.new(SG_CFG.CURSED_SHIP_CAMPS[sgState.ectoCampIdx]), function()
            return (not _G.AutoSoulGuitar) or (findAliveMobInList(SG_CFG.CURSED_SHIP_MOBS) ~= nil)
        end)
    end

    -- Bước 7C: Sang Biển 2 săn Darkbeard (Râu Đen) lấy 1 Dark Fragment
    local function findFistToolSg()
        for _, cont in ipairs({ Player.Character, Player:FindFirstChildOfClass("Backpack") }) do
            if cont then
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") then
                        local n = normVi(item.Name)
                        if n:find("fist of darkness", 1, true) or n:find("nam dam bong toi", 1, true) or n:find("nam dam den", 1, true) then
                            return item
                        end
                    end
                end
            end
        end
        return nil
    end

    local function stepFarmDarkFragmentSea2()
        if not ensureSea(2, "săn Râu Đen lấy 1 Dark Fragment") then return end

        local db = findBoss("Darkbeard", true)
        if db then
            setSgStatus("☠️ Phát hiện Râu Đen (Darkbeard) — đang bay đánh lấy 1 Dark Fragment!", "sg_mat_db_fight")
            if db.Parent == ReplicatedStorage then
                local r = db:FindFirstChild("HumanoidRootPart")
                toTarget(CFrame.new((r and r.Position or SG_CFG.DARKBEARD_BOSS_POS) + Vector3.new(0, 14, 0)))
            else
                engageTarget(db, db.Name, _G.SelectWeapon, true)
            end
            return
        end

        local fist = findFistToolSg()
        if fist then
            setSgStatus("☠️ Đang mang Fist of Darkness ra Dark Arena triệu hồi Râu Đen lấy Dark Fragment!", "sg_mat_db_summon")
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - SG_CFG.DARKBEARD_ALTAR_POS).Magnitude > 14 then
                toTarget(CFrame.new(SG_CFG.DARKBEARD_ALTAR_POS + Vector3.new(0, 2, 0)))
                return
            end
            stopFarmMovement()
            pcall(function()
                RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 5
                local c = Player.Character
                local h = c and c:FindFirstChildOfClass("Humanoid")
                if h and fist.Parent ~= c then
                    pcall(function() h:EquipTool(fist) end)
                    task.wait(0.25)
                end
                local r = c and c:FindFirstChild("HumanoidRootPart")
                if r then
                    r.CFrame = CFrame.new(SG_CFG.DARKBEARD_ALTAR_POS + Vector3.new(0, 1.5, 0))
                    r.AssemblyLinearVelocity = Vector3.zero
                end
                task.wait(0.45)
            end)
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
            return
        end

        -- Tìm Rương Biển 2 săn Fist of Darkness (hoặc chờ Darkbeard spawn)
        local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local bestChest, bestDist = nil, math.huge
        if myRoot then
            local cm = workspace:FindFirstChild("ChestModels")
            local sources = cm and { cm, workspace } or { workspace }
            for _, src in ipairs(sources) do
                for _, obj in ipairs(src:GetChildren()) do
                    if (not sgState.ignoredChests[obj]) and string.lower(obj.Name):find("chest", 1, true) then
                        local p = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                        if p and p:IsA("BasePart") and p.Transparency < 1 then
                            local d = (p.Position - myRoot.Position).Magnitude
                            if d < bestDist then
                                bestDist = d
                                bestChest = p
                            end
                        end
                    end
                end
            end
        end

        if bestChest then
            setSgStatus(string.format("☠️ Cần 1 Dark Fragment (Râu Đen) — đang quét Rương Biển 2 săn Fist of Darkness (%dm)...", math.floor(bestDist)), "sg_mat_db_chest")
            toTarget(bestChest.CFrame + Vector3.new(0, 2, 0), function()
                return (not _G.AutoSoulGuitar) or (not bestChest.Parent) or (findBoss("Darkbeard", true) ~= nil)
            end)
            if bestChest.Parent then
                local touchFn = getTouchFnSg()
                if type(touchFn) == "function" then
                    pcall(function()
                        local r = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                        if r then
                            touchFn(r, bestChest, 0)
                            task.wait(0.06)
                            if r.Parent and bestChest.Parent then touchFn(r, bestChest, 1) end
                        end
                    end)
                end
                task.wait(0.18)
                if bestChest.Parent then sgState.ignoredChests[bestChest] = true end
            end
        else
            sgState.sea2ChestIdx = (sgState.sea2ChestIdx % #SG_CFG.SEA2_CHEST_SPOTS) + 1
            setSgStatus("☠️ Cần 1 Dark Fragment — đang tuần tra đảo Biển 2 tìm Rương & Râu Đen (" .. sgState.sea2ChestIdx .. "/" .. #SG_CFG.SEA2_CHEST_SPOTS .. ")...")
            toTarget(CFrame.new(SG_CFG.SEA2_CHEST_SPOTS[sgState.sea2ChestIdx]), function()
                return (not _G.AutoSoulGuitar) or (findBoss("Darkbeard", true) ~= nil)
            end)
        end
    end

    -- Bước cuối: Chế tạo Soul Guitar / Skull Guitar tại Cỗ Máy Kì Lạ (Weird Machine — Tầng Hầm Haunted Castle)
    local function stepCraftSoulGuitar(silentProbe)
        if not ensureSea(3, "chế tạo Soul Guitar tại Tầng Hầm Haunted Castle") then return false end
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - SG_CFG.BASEMENT_POS).Magnitude > 22 then
            if not silentProbe then
                setSgStatus("🎸 Đủ 6 Ải & Nguyên Liệu! Đang bay xuống Tầng Hầm chế tạo Soul Guitar...", "sg_craft")
            end
            toTarget(CFrame.new(SG_CFG.BASEMENT_POS), function() return not _G.AutoSoulGuitar end)
            return false
        end
        if (os.clock() - sgState.lastBuyTryAt) < 2.5 then return false end
        sgState.lastBuyTryAt = os.clock()
        stopFarmMovement()
        safeCommF("soulGuitarBuy", true)
        task.wait(0.25)
        safeCommF("soulGuitarBuy")
        clickDialogueOpt1()
        task.wait(0.5)
        refreshSoulGuitarMaterials(true)
        return sgState.owned == true
    end

    SoulGuitarAuto.GetStatus = function()
        return sgState.status
    end

    SoulGuitarAuto.GetGuideText = function()
        return table.concat({
            "🎸 HƯỚNG DẪN CÁCH LẤY SOUL GUITAR (SKULL GUITAR) Ở BIỂN 3:",
            "• Điều kiện: Đạt Cấp ≥ 2300 tại Biển 3 (Haunted Castle).",
            "• 6 Ải Puzzle (lưu vĩnh viễn từng ải):",
            "  1. Đêm Trăng Tròn (Full Moon): Tới Bia Mộ Haunted Castle bấm Cầu Nguyện (Pray).",
            "  2. Đầm Lầy Máu: Hạ đồng loạt cả 6 con Living Zombie cùng lúc.",
            "  3. Nghĩa Trang: Bấm 7 bảng Trái/Phải về phía có nhiều bia mộ hơn (chuyển Trắng).",
            "  4. Lâu Đài: Lên phòng nói chuyện với NPC Hồn Ma (Ghost).",
            "  5. Vườn → Tầng Hầm: Nhìn hướng tay cầm 5 chiếc Cúp (cây = để trống) xếp bảng mạch.",
            "  6. Tầng Hầm: Bấm 10 ô sàn trùng màu ống nước trên trần (không có ống = Đen).",
            "• Nguyên liệu chế tạo tại Cỗ Máy Tầng Hầm:",
            "  500 Xương (Bones) + 250 Ectoplasm (Biển 2) + 1 Dark Fragment (Râu Đen Biển 2) + 5.000 Fragments.",
        }, "\n")
    end

    SoulGuitarAuto.GetLiveSummaryText = function(force)
        if force == true or _G.AutoSoulGuitar == true or sgState.matAt == 0 then
            refreshSoulGuitarMaterials(force == true)
        end
        local prog = (WorldSea == 3 and (force == true or _G.AutoSoulGuitar == true or not sgState.progChecked))
            and queryPuzzleProgress(force == true) or sgState.prog
        if sgState.owned then
            return "✅ ĐÃ SỞ HỮU SOUL GUITAR (SKULL GUITAR)!\nTrạng thái: Hoàn thành."
        end
        local function mark(done) return done and "✅" or "⬜" end
        local p1 = prog ~= nil
        local p2 = prog and prog.Swamp == true
        local p3 = prog and prog.Gravestones == true
        local p4 = prog and prog.Ghost == true
        local p5 = prog and prog.Trophies == true
        local p6 = prog and prog.Pipes == true
        local puzzleLine = string.format(
            "6 Ải Puzzle: %s1.Mộ FM · %s2.6 Zombie · %s3.Bảng Mộ · %s4.Hồn Ma · %s5.Cúp · %s6.Ống Màu",
            mark(p1), mark(p2), mark(p3), mark(p4), mark(p5), mark(p6)
        )
        local matLine = string.format(
            "Nguyên liệu: Xương %d/500 · Ectoplasm %d/250 · Dark Frag %d/1 · Frags %d/5000",
            sgState.bones, sgState.ectoplasm, sgState.darkFragments, sgState.fragments
        )
        local lvLine = string.format("Cấp độ: Lv.%d/2300 • Trăng Tròn: %s", getPlayerLevel(), isFullMoonNow() and "🌕 CÓ!" or "Chưa")
        return lvLine .. "\n" .. puzzleLine .. "\n" .. matLine .. "\nTrạng thái: " .. tostring(sgState.status)
    end

    SoulGuitarAuto.PrepareStart = function()
        sgState.lastStageKey = nil
        sgState.progAt = 0
        sgState.matAt = 0
        sgState.cachedGardenSlots = nil
        sgState.trophySymIdx = 0
        sgState.placardSolver = nil
        refreshSoulGuitarMaterials(true)
        if WorldSea == 3 then queryPuzzleProgress(true) end
        setSgStatus("🎸 Đang kiểm tra cấp độ, 6 ải Puzzle & nguyên liệu Soul Guitar...")
    end

    SoulGuitarAuto.Step = function()
        if not _G.AutoSoulGuitar or not modeCanMove("soul_guitar") then return end

        refreshSoulGuitarMaterials(false)
        if sgState.owned then
            _G.AutoSoulGuitar = false
            clearFarmTarget()
            stopFarmMovement()
            setSgStatus("✅ ĐÃ SỞ HỮU SÚNG SOUL GUITAR (SKULL GUITAR)!", "sg_done")
            if type(SoulGuitarAuto._onUiSync) == "function" then
                pcall(SoulGuitarAuto._onUiSync)
            end
            return
        end

        local lv = getPlayerLevel()
        if lv < 2300 then
            setSgStatus("⚠️ Cần đạt Cấp 2300 để mở nhiệm vụ Soul Guitar tại Biển 3 (hiện tại Lv." .. lv .. ").", "sg_low_lv")
            return
        end

        -- Nếu đang chạy dở trong Raid cày 5.000 Fragments -> hoàn thành Raid trước!
        if isInRaid and isInRaid() then
            stepFarmFragmentsRaid()
            return
        end

        -- Giai đoạn 1: Kiểm tra & giải xong cả 6 Ải Puzzle tại Biển 3 Haunted Castle (lưu vĩnh viễn!)
        local allPuzzlesDone = sgState.prog ~= nil
            and sgState.prog.Swamp == true
            and sgState.prog.Gravestones == true
            and sgState.prog.Ghost == true
            and sgState.prog.Trophies == true
            and sgState.prog.Pipes == true

        if not allPuzzlesDone then
            if not ensureSea(3, "giải 6 Ải Puzzle Soul Guitar") then return end
            local prog = queryPuzzleProgress(false)
            if not prog then
                stepPrayFullMoon()
                return
            elseif prog.Swamp ~= true then
                stepSwampSixZombies()
                return
            elseif prog.Gravestones ~= true then
                stepGraveyardPlacards()
                return
            elseif prog.Ghost ~= true then
                stepGhostNpc()
                return
            elseif prog.Trophies ~= true then
                stepTrophiesAndTablet()
                return
            elseif prog.Pipes ~= true then
                stepPipesAndColorFloor()
                return
            end
        end

        -- Giai đoạn 2: Đã xong cả 6 Ải! Kiểm tra nguyên liệu & chế tạo tại Weird Machine
        local hasAllMats = sgState.bones >= 500
            and sgState.ectoplasm >= 250
            and sgState.darkFragments >= 1
            and sgState.fragments >= 5000

        if hasAllMats then
            if stepCraftSoulGuitar(false) then
                _G.AutoSoulGuitar = false
                clearFarmTarget()
                stopFarmMovement()
                setSgStatus("🎉 CHẾ TẠO THÀNH CÔNG SOUL GUITAR (SKULL GUITAR)!", "sg_crafted_done")
                if type(SoulGuitarAuto._onUiSync) == "function" then
                    pcall(SoulGuitarAuto._onUiSync)
                end
            end
            return
        end

        -- Thử mua nhanh 1 lần nếu đang ở Biển 3 (đề phòng server có đủ nguyên liệu trước khi client sync)
        if WorldSea == 3 and (os.clock() - sgState.lastBuyTryAt) >= 20 then
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - SG_CFG.BASEMENT_POS).Magnitude <= 80 then
                if stepCraftSoulGuitar(true) then return end
            end
        end

        if _G.SoulGuitarAutoMaterials ~= true then
            setSgStatus(string.format(
                "✅ Đã xong 6/6 Ải Puzzle! Còn thiếu nguyên liệu: Xương %d/500 · Ectoplasm %d/250 · Dark Frag %d/1 · Frags %d/5000 (bật 'Tự cày Nguyên Liệu' để farm tự động).",
                sgState.bones, sgState.ectoplasm, sgState.darkFragments, sgState.fragments
            ), "sg_wait_mats")
            return
        end

        if sgState.bones < 500 then
            stepFarmBonesSea3("🦴 Đã xong 6 Ải Puzzle! Đang cày 500 Xương tại Haunted Castle")
        elseif sgState.fragments < 5000 then
            stepFarmFragmentsRaid()
        elseif sgState.ectoplasm < 250 then
            stepFarmEctoplasmSea2()
        elseif sgState.darkFragments < 1 then
            stepFarmDarkFragmentSea2()
        end
    end

    RuntimeEnv.HAOTOOL_SOUL_GUITAR = SoulGuitarAuto

    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local active = _G.AutoSoulGuitar == true and modeCanMove("soul_guitar")
            local waitSec = active and (_G.MultiAccMode and 0.10 or 0.08) or (_G.AutoSoulGuitar and 0.65 or 2.0)
            task.wait(waitSec)
            if active then
                runFeature("Auto Soul Guitar", SoulGuitarAuto.Step)
            end
        end
    end)
end)()
