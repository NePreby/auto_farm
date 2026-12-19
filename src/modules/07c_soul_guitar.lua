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
            and (force or (now - sgState.lastGcAt) >= 10.0) then
            sgState.lastGcAt = now
            scanGcMaterialsFallback(out)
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

    -- Ải 3: Giải 7 Bảng Mộ Trái / Phải (Placard1..Placard7 — bấm bên nhiều bia mộ hơn cho tới khi bảng chuyển Trắng!)
    local function isPlacardSideWhite(sideObj)
        if not sideObj then return false end
        for _, desc in ipairs(sideObj:GetDescendants()) do
            if desc:IsA("BasePart") then
                local c = desc.Color
                if c.R >= 0.82 and c.G >= 0.82 and c.B >= 0.82 then
                    return true
                end
            elseif desc:IsA("TextLabel") then
                local c = desc.TextColor3
                if c.R >= 0.82 and c.G >= 0.82 and c.B >= 0.82 then
                    return true
                end
            end
        end
        return false
    end

    local function countVisibleParts(obj)
        if not obj then return 0 end
        local n = 0
        for _, desc in ipairs(obj:GetDescendants()) do
            if desc:IsA("BasePart") and desc.Transparency < 0.5 then
                n = n + 1
            end
        end
        return n
    end

    local function stepGraveyardPlacards()
        if not ensureSea(3, "Ải 3: Giải 7 Bảng Mộ Nghĩa Trang") then return end
        setSgStatus("🪦 Ải 3/6: Đang giải 7 Bảng Mộ Trái/Phải tại Nghĩa Trang Haunted Castle...", "sg_stage3_placards")
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - SG_CFG.GRAVEYARD_POS).Magnitude > 140 then
            toTarget(CFrame.new(SG_CFG.GRAVEYARD_POS + Vector3.new(0, 6, 0)), function() return not _G.AutoSoulGuitar end)
            return
        end
        local hc = getHauntedCastleFolder()
        local clickFn = getClickDetectorFnSg()
        if not hc or type(clickFn) ~= "function" then
            task.wait(0.5)
            return
        end

        for i = 1, 7 do
            if not _G.AutoSoulGuitar then return end
            local placard = hc:FindFirstChild("Placard" .. tostring(i))
            if placard then
                local leftSide = placard:FindFirstChild("Left")
                local rightSide = placard:FindFirstChild("Right")
                if leftSide and rightSide then
                    local leftDone = isPlacardSideWhite(leftSide)
                    local rightDone = isPlacardSideWhite(rightSide)
                    if not (leftDone or rightDone) then
                        local leftCnt = countVisibleParts(leftSide)
                        local rightCnt = countVisibleParts(rightSide)
                        local firstSide = (leftCnt >= rightCnt) and leftSide or rightSide
                        local secondSide = (firstSide == leftSide) and rightSide or leftSide
                        local pPart = firstSide:FindFirstChildWhichIsA("BasePart", true)
                        if pPart then
                            toTarget(CFrame.new(pPart.Position + Vector3.new(0, 3, 0)))
                        end
                        local cd1 = firstSide:FindFirstChildWhichIsA("ClickDetector", true)
                        if cd1 then
                            pcall(clickFn, cd1)
                            task.wait(0.28)
                        end
                        if not isPlacardSideWhite(firstSide) then
                            local cd2 = secondSide:FindFirstChildWhichIsA("ClickDetector", true)
                            if cd2 then
                                pcall(clickFn, cd2)
                                task.wait(0.28)
                            end
                        end
                    end
                end
            end
        end
        task.wait(0.45)
        queryPuzzleProgress(true)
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
        refreshSoulGuitarMaterials(force == true)
        local prog = (WorldSea == 3) and queryPuzzleProgress(force == true) or sgState.prog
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
            task.wait(active and 0.08 or 0.65)
            if active then
                runFeature("Auto Soul Guitar", SoulGuitarAuto.Step)
            end
        end
    end)
end)()
