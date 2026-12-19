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
        TROPHIES_POS = Vector3.new(-9530.0, 172.0, 6055.0),
        CASTLE_SAFE_POS = Vector3.new(-9516.0, 175.0, 6078.0),
        BASEMENT_FALLBACK_POS = Vector3.new(-9582.0, 145.0, 6188.0),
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
        cachedGardenGrid = nil,
        tabletCalib = nil,
        pipePassIdx = 0,
        stage6Candidates = nil,
        stage6ClickMethod = nil,
        lastStage6ToastAt = 0,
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
        local direct = map:FindFirstChild("Haunted Castle") or map:FindFirstChild("HauntedCastle")
        if direct then return direct end
        for _, ch in ipairs(map:GetChildren()) do
            local ln = string.lower(ch.Name)
            if ln:find("haunted", 1, true) and ln:find("castle", 1, true) then
                return ch
            end
        end
        return nil
    end

    -- Dò tọa độ Sân Vườn (Trophies) và Phòng Tầng Hầm (ColorFloor / Tablet / Weird Machine / Posessed Mummy) TRỰC TIẾP từ map thật!
    local function isCharInWater(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then return false end
        local st = hum:GetState()
        if st == Enum.HumanoidStateType.Swimming then return true end
        if hum.FloorMaterial == Enum.Material.Water then return true end
        return hrp.Position.Y <= 2.8
    end

    local function findBasementMummyAnchor()
        -- Ưu tiên điểm Spawn tĩnh trong _WorldOrigin.EnemySpawns (KHÔNG đuổi theo quái đang chạy loanh quanh!)
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local spawns = wo and wo:FindFirstChild("EnemySpawns")
        if spawns then
            for _, sp in ipairs(spawns:GetChildren()) do
                if mobNameMatches(sp.Name, "Posessed Mummy") or mobNameMatches(sp.Name, "Possessed Mummy") then
                    local bp = sp:IsA("BasePart") and sp or sp:FindFirstChildWhichIsA("BasePart", true)
                    if bp and bp.Position.Y >= 2.0 then
                        return bp.Position
                    end
                end
            end
        end
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if mobNameMatches(mob.Name, "Posessed Mummy") or mobNameMatches(mob.Name, "Possessed Mummy") then
                    local root = mob:FindFirstChild("HumanoidRootPart")
                    if root and root.Position.Y >= 2.0 then
                        return root.Position
                    end
                end
            end
        end
        return nil
    end

    local function extractClickablePartsIn(container, outList, seenMap)
        if not container then return end
        for _, desc in ipairs(container:GetDescendants()) do
            if desc:IsA("ClickDetector") or desc:IsA("ProximityPrompt") then
                local bp = nil
                local cur = desc.Parent
                while cur and cur ~= container do
                    if cur:IsA("BasePart") then bp = cur; break end
                    cur = cur.Parent
                end
                if not bp and desc.Parent and desc.Parent:IsA("Model") then
                    bp = desc.Parent.PrimaryPart or desc.Parent:FindFirstChildWhichIsA("BasePart", true)
                end
                if bp and not seenMap[bp] then
                    seenMap[bp] = true
                    local num = tonumber(string.match(bp.Name, "%d+"))
                        or (desc.Parent and tonumber(string.match(desc.Parent.Name, "%d+")))
                    table.insert(outList, {
                        part = bp,
                        colorPart = bp,
                        cd = desc:IsA("ClickDetector") and desc or nil,
                        pp = desc:IsA("ProximityPrompt") and desc or nil,
                        pos = bp.Position,
                        partNum = num,
                    })
                end
            end
        end
    end

    -- Tìm các ô sàn vuông đổi màu (hỗ trợ đệ quy toàn Map/Workspace, ClickDetector & ProximityPrompt, cả cụm 2×5 hai bên hoặc 1×10!)
    local function findStage6FloorSource(hc)
        local map = workspace:FindFirstChild("Map")
        local lab = (hc and hc:FindFirstChild("LabPuzzle", true))
            or (map and map:FindFirstChild("LabPuzzle", true))
            or workspace:FindFirstChild("LabPuzzle")
        local floorFolder = (lab and lab:FindFirstChild("ColorFloor", true))
            or (hc and hc:FindFirstChild("ColorFloor", true))
            or (map and map:FindFirstChild("ColorFloor", true))
            or workspace:FindFirstChild("ColorFloor")

        local raw = {}
        local seen = {}
        if floorFolder then
            extractClickablePartsIn(floorFolder, raw, seen)
            -- Nếu Part1..Part10 trong ColorFloor chưa có ClickDetector (hoặc chỉ bắt chạm màn hình), vẫn thu thập đủ cả 10 ô!
            if #raw < 10 then
                for i = 1, 10 do
                    local p = floorFolder:FindFirstChild("Part" .. tostring(i), true)
                    local bp = p and (p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart", true))
                    if bp and not seen[bp] then
                        seen[bp] = true
                        local cd = p:FindFirstChildWhichIsA("ClickDetector", true)
                        local pp = p:FindFirstChildWhichIsA("ProximityPrompt", true)
                        table.insert(raw, {
                            part = bp,
                            colorPart = bp,
                            cd = cd,
                            pp = pp,
                            pos = bp.Position,
                            partNum = i,
                        })
                    end
                end
            end
            if #raw >= 5 then
                return raw, floorFolder, lab
            end
        end

        -- Fallback hình học: quét mọi ô sàn phẳng có ClickDetector/ProximityPrompt trong Haunted Castle & các model gần phòng hầm
        local hrpNow = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local anchor = (hrpNow and (hrpNow.Position - SG_CFG.BASEMENT_FALLBACK_POS).Magnitude <= 350 and hrpNow.Position)
            or findBasementMummyAnchor()
            or SG_CFG.BASEMENT_FALLBACK_POS
        local tabletFolder = hc and hc:FindFirstChild("Tablet", true)
        local trophiesFolder = hc and hc:FindFirstChild("Trophies", true)
        local flatCands = {}
        local flatSeen = {}

        local scanRoots = {}
        if hc then table.insert(scanRoots, hc) end
        for _, ch in ipairs(workspace:GetChildren()) do
            if ch ~= map and ch.Name ~= "Enemies" and ch.Name ~= "Characters" and ch.Name ~= "NPCs"
                and ch ~= Player.Character and (ch:IsA("Folder") or ch:IsA("Model")) then
                table.insert(scanRoots, ch)
            end
        end

        for _, rootObj in ipairs(scanRoots) do
            for _, desc in ipairs(rootObj:GetDescendants()) do
                if (desc:IsA("ClickDetector") or desc:IsA("ProximityPrompt"))
                    and (not tabletFolder or not desc:IsDescendantOf(tabletFolder))
                    and (not trophiesFolder or not desc:IsDescendantOf(trophiesFolder)) then
                    local bp = nil
                    local cur = desc.Parent
                    while cur and cur ~= rootObj do
                        if cur:IsA("BasePart") then bp = cur; break end
                        cur = cur.Parent
                    end
                    if not bp and desc.Parent and desc.Parent:IsA("Model") then
                        bp = desc.Parent.PrimaryPart or desc.Parent:FindFirstChildWhichIsA("BasePart", true)
                    end
                    if bp and not flatSeen[bp] then
                        local ln = string.lower(bp.Name)
                        local pn = desc.Parent and string.lower(desc.Parent.Name) or ""
                        if not (ln:find("placard", 1, true) or pn:find("placard", 1, true)
                            or ln:find("segment", 1, true) or pn:find("segment", 1, true)
                            or ln:find("grave", 1, true) or pn:find("grave", 1, true)
                            or ln:find("chest", 1, true) or pn:find("chest", 1, true)
                            or ln:find("door", 1, true) or pn:find("door", 1, true)) then
                            local sz = bp.Size
                            local horizMax = math.max(sz.X, sz.Z)
                            local horizMin = math.min(sz.X, sz.Z)
                            local dx = bp.Position.X - anchor.X
                            local dz = bp.Position.Z - anchor.Z
                            if horizMin >= 2.2 and sz.Y <= horizMax * 0.90 and bp.Position.Y >= -10.0 and (dx * dx + dz * dz) <= 78400 then
                                flatSeen[bp] = true
                                local num = tonumber(string.match(bp.Name, "%d+"))
                                    or (desc.Parent and tonumber(string.match(desc.Parent.Name, "%d+")))
                                table.insert(flatCands, {
                                    part = bp,
                                    colorPart = bp,
                                    cd = desc:IsA("ClickDetector") and desc or nil,
                                    pp = desc:IsA("ProximityPrompt") and desc or nil,
                                    pos = bp.Position,
                                    partNum = num,
                                })
                            end
                        end
                    end
                end
            end
        end

        -- Gom nhóm theo độ cao Y đồng phẳng (sai số <= 2.2 studs) -> ưu tiên cụm đúng 10 ô (hoặc >= 5 ô)!
        local bestGroup = nil
        local bestScore = -1
        for i = 1, #flatCands do
            local refY = flatCands[i].pos.Y
            local grp = {}
            for j = 1, #flatCands do
                if math.abs(flatCands[j].pos.Y - refY) <= 2.2 then
                    table.insert(grp, flatCands[j])
                end
            end
            local score = (#grp == 10) and 1000 or (#grp >= 5 and (500 - math.abs(#grp - 10)) or #grp)
            if score > bestScore then
                bestScore = score
                bestGroup = grp
            end
        end
        if bestGroup and #bestGroup >= 5 then
            local commonParent = bestGroup[1].part.Parent
            return bestGroup, floorFolder or commonParent or hc, lab or hc
        end
        if bestGroup and #bestGroup > #raw then
            raw = bestGroup
        end

        return raw, floorFolder, lab
    end

    local function getColorFloorCenter(hc)
        local raw = findStage6FloorSource(hc)
        if not raw or #raw == 0 then return nil end
        local sx, sy, sz = 0, 0, 0
        for _, entry in ipairs(raw) do
            sx = sx + entry.pos.X
            sy = sy + entry.pos.Y
            sz = sz + entry.pos.Z
        end
        local mean = Vector3.new(sx / #raw, sy / #raw, sz / #raw)
        local bestTile, bestDist = raw[1].part, math.huge
        for _, entry in ipairs(raw) do
            local d = (entry.pos - mean).Magnitude
            if d < bestDist then
                bestDist = d
                bestTile = entry.part
            end
        end
        return Vector3.new(bestTile.Position.X, bestTile.Position.Y + (bestTile.Size.Y * 0.5), bestTile.Position.Z)
    end

    local function isDrySolidFloorUnder(pos)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.IgnoreWater = false
        local ignore = {}
        if Player.Character then table.insert(ignore, Player.Character) end
        params.FilterDescendantsInstances = ignore
        -- Chỉ dò sàn thật cách vị trí đứng tối đa 10 studs phía dưới & cao hơn mặt biển (Y >= 2.0), TUYỆT ĐỐI không bắt đáy biển!
        local castOrigin = Vector3.new(pos.X, math.max(pos.Y + 8, 14), pos.Z)
        local res = workspace:Raycast(castOrigin, Vector3.new(0, -18, 0), params)
        if res and res.Instance and res.Material ~= Enum.Material.Water and res.Position.Y >= 2.0 and math.abs(res.Position.Y - pos.Y) <= 10 then
            return true, res.Position.Y
        end
        return false, nil
    end

    local function resolveLiveGardenPos(hc)
        local trophiesFolder = hc and hc:FindFirstChild("Trophies", true)
        if trophiesFolder then
            local src = trophiesFolder:FindFirstChild("Quest") or trophiesFolder
            local sx, sy, sz, n = 0, 0, 0, 0
            for _, d in ipairs(src:GetDescendants()) do
                if d:IsA("BasePart") and d.Transparency < 0.9 then
                    sx = sx + d.Position.X
                    sy = sy + d.Position.Y
                    sz = sz + d.Position.Z
                    n = n + 1
                end
            end
            if n > 0 then
                return Vector3.new(sx / n, math.max(sy / n + 8.0, 40.0), sz / n), true
            end
        end
        return SG_CFG.TROPHIES_POS, false
    end

    local function resolveLiveBasementPos(hc)
        local floorTop = getColorFloorCenter(hc)
        if floorTop and floorTop.Y >= -5.0 then
            local safeY = math.max(floorTop.Y + 5.8, 7.5)
            return Vector3.new(floorTop.X, safeY, floorTop.Z), floorTop, true
        end
        -- Dự phòng 2: Đọc từ Tablet (đệ quy) kèm kiểm tra sàn khô
        local tablet = hc and hc:FindFirstChild("Tablet", true)
        if tablet then
            local s1 = tablet:FindFirstChild("Segment1", true) or tablet:FindFirstChildWhichIsA("BasePart", true)
            local p1 = s1 and (s1:IsA("BasePart") and s1 or s1:FindFirstChildWhichIsA("BasePart", true))
            if p1 and p1.Position.Y >= 0.0 then
                local dry, fy = isDrySolidFloorUnder(p1.Position)
                local safeY = (dry and fy) and math.max(fy + 5.8, 7.5) or math.max(p1.Position.Y - 1.5, 7.5)
                return Vector3.new(p1.Position.X, safeY, p1.Position.Z), Vector3.new(p1.Position.X, fy or (safeY - 5.0), p1.Position.Z), true
            end
        end
        -- Dự phòng 3: Weird Machine bên trong folder Haunted Castle
        if hc then
            for _, obj in ipairs(hc:GetDescendants()) do
                local ln = string.lower(obj.Name)
                if ln:find("weird", 1, true) and ln:find("machine", 1, true) then
                    local bp = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                    if bp and bp.Position.Y >= -5.0 then
                        local safeY = math.max(bp.Position.Y + 5.5, 7.5)
                        return Vector3.new(bp.Position.X, safeY, bp.Position.Z), bp.Position, true
                    end
                end
            end
        end
        -- Dự phòng 4: Bay tới tâm phòng Tầng Hầm (TREO CAO Y+15 phía trên sàn, TUYỆT ĐỐI KHÔNG đứng lên đầu quái Posessed Mummy!)
        local mummyPos = findBasementMummyAnchor()
        if mummyPos then
            return Vector3.new(mummyPos.X, math.max(mummyPos.Y + 15.0, 18.0), mummyPos.Z), mummyPos, false
        end
        return SG_CFG.BASEMENT_FALLBACK_POS, nil, false
    end

    -- Bay an toàn tuyệt đối chống rơi biển: nhấc khỏi mặt nước trước, lướt ngang trong phòng hầm & khóa treo holdWaitHover tại đích!
    local function flySafeVerticalTo(destPos, earlyStopFn, hoverAtDest)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        local cur = hrp.Position
        local horizDist = Vector3.new(destPos.X - cur.X, 0, destPos.Z - cur.Z).Magnitude
        local safeHighY = math.max(178, cur.Y, destPos.Y + 18)

        -- Nếu đang bị chìm dưới nước hoặc tụt dưới mặt sàn -> nhấc thẳng đứng lên cao trước!
        if isCharInWater(char) then
            local liftY = (destPos.Y >= 80 or horizDist > 85) and safeHighY or math.max(destPos.Y + 2.0, 12.0)
            holdWaitHover(Vector3.new(cur.X, liftY, cur.Z))
            task.wait(0.08)
            hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then return false end
            cur = hrp.Position
            horizDist = Vector3.new(destPos.X - cur.X, 0, destPos.Z - cur.Z).Magnitude
        end

        -- Nếu đã ở cùng cao độ phòng hầm (<= 110 studs, chênh cao <= 24 studs, không ở dưới nước) -> lướt thẳng vào đích!
        if horizDist <= 110 and math.abs(cur.Y - destPos.Y) <= 24 and cur.Y >= 5.0 then
            local okIn = toTarget(CFrame.new(destPos), earlyStopFn)
            if hoverAtDest and okIn then
                holdWaitHover(destPos)
            end
            return okIn
        end

        if cur.Y < destPos.Y - 22 and horizDist > 16 then
            -- Đang ở tầng thấp cần lên cao -> lên thẳng đứng trước rồi mới bay ngang!
            if not toTarget(CFrame.new(cur.X, safeHighY, cur.Z), earlyStopFn) then return false end
            holdWaitHover(Vector3.new(cur.X, safeHighY, cur.Z))
        elseif cur.Y > destPos.Y + 22 and horizDist > 14 then
            -- Đang ở trên cao cần xuống tầng hầm -> bay ngang tới đúng đỉnh đầu phòng hầm, neo giữ rồi mới hạ thẳng đứng!
            if not toTarget(CFrame.new(destPos.X, safeHighY, destPos.Z), earlyStopFn) then return false end
            holdWaitHover(Vector3.new(destPos.X, safeHighY, destPos.Z))
        end

        local ok = toTarget(CFrame.new(destPos), earlyStopFn)
        if hoverAtDest and ok then
            holdWaitHover(destPos)
        end
        return ok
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

    -- Ải 5: Xếp bảng mạch Tầng Hầm (Tablet.Segment1..10 — lưới 2×5) theo hướng 5 Cúp ngoài Vườn (Trophies.Quest)
    -- Đọc đệ quy Trophies.Quest + 10 vị trí lưới 2×5, tự hiệu chuẩn 3 trạng thái (trống/ngang/dọc) trên Segment1 và thử đủ 8 đối xứng 2×5!
    local function getLongestWorldAxis(bp)
        local sz = bp.Size
        local cf = bp.CFrame
        if sz.X >= sz.Y and sz.X >= sz.Z then
            return cf.XVector
        elseif sz.Y >= sz.X and sz.Y >= sz.Z then
            return cf.YVector
        end
        return cf.ZVector
    end

    local function getModelCenterPos(obj)
        if not obj then return nil end
        if obj:IsA("BasePart") then return obj.Position end
        if obj:IsA("Model") then
            local okPivot, piv = pcall(function() return obj:GetPivot() end)
            if okPivot and typeof(piv) == "CFrame" then return piv.Position end
            local p = obj.PrimaryPart or obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
            if p then return p.Position end
        end
        local bp = obj:FindFirstChildWhichIsA("BasePart", true)
        return bp and bp.Position or nil
    end

    local function isBlankSpotName(lowerName)
        return lowerName:find("blank", 1, true) ~= nil
            or lowerName:find("tree", 1, true) ~= nil
            or lowerName:find("empty", 1, true) ~= nil
            or lowerName:find("bush", 1, true) ~= nil
            or lowerName:find("pot", 1, true) ~= nil
            or lowerName:find("pedestal", 1, true) ~= nil
            or lowerName:find("default", 1, true) ~= nil
    end

    local function isActualTrophyObj(obj)
        if not obj then return false end
        local ln = string.lower(obj.Name)
        if isBlankSpotName(ln) then return false end
        if ln:find("trophy", 1, true) ~= nil then return true end
        if obj:IsA("Model") and obj:FindFirstChild("Handle", true) ~= nil then return true end
        local parts = obj:IsA("BasePart") and { obj } or obj:GetDescendants()
        for _, d in ipairs(parts) do
            if d:IsA("BasePart") and d.Transparency < 0.85 then
                local c = d.Color
                if ((c.R + c.G) * 0.5 - c.B) >= 0.22 and c.R >= 0.45 and c.G >= 0.35 then
                    return true
                end
            end
        end
        return false
    end

    local function getTrophyCanonicalPart(trophyObj)
        if trophyObj:IsA("BasePart") then return trophyObj end
        local h = trophyObj:FindFirstChild("Handle", true)
        if h and h:IsA("BasePart") then return h end
        if trophyObj:IsA("Model") and trophyObj.PrimaryPart then return trophyObj.PrimaryPart end
        local bestMesh, bestMeshVol = nil, -1
        local bestAny, bestAnyVol = nil, -1
        for _, d in ipairs(trophyObj:GetDescendants()) do
            if d:IsA("BasePart") and d.Transparency < 0.9 then
                local vol = d.Size.X * d.Size.Y * d.Size.Z
                if d:IsA("MeshPart") and vol > bestMeshVol then
                    bestMeshVol = vol
                    bestMesh = d
                end
                if vol > bestAnyVol then
                    bestAnyVol = vol
                    bestAny = d
                end
            end
        end
        return bestMesh or bestAny
    end

    local function formatGridCompact(g)
        local function sym(s)
            if s == "horiz" then return "—" end
            if s == "vert" then return "|" end
            return "·"
        end
        local r1, r2 = {}, {}
        for c = 1, 5 do
            table.insert(r1, sym(g[1][c]))
            table.insert(r2, sym(g[2][c]))
        end
        return "T[" .. table.concat(r1, "") .. "] B[" .. table.concat(r2, "") .. "]"
    end

    local function findMatchingGardenPedestals(hc, trophiesFolder, trophies)
        if not hc or #trophies == 0 then return {} end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignore = { trophiesFolder }
        if Player.Character then table.insert(ignore, Player.Character) end
        params.FilterDescendantsInstances = ignore

        local refPed = nil
        for _, t in ipairs(trophies) do
            local res = workspace:Raycast(t.Pos + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), params)
            if res and res.Instance and res.Instance:IsA("BasePart") then
                local sz = res.Instance.Size
                if math.max(sz.X, sz.Z) <= 18 and math.max(sz.X, sz.Z) >= 1.5 then
                    refPed = res.Instance
                    break
                end
            end
        end
        if not refPed then return {} end

        local cx, cz = 0, 0
        for _, t in ipairs(trophies) do cx = cx + t.Pos.X; cz = cz + t.Pos.Z end
        cx, cz = cx / #trophies, cz / #trophies

        local refSz = refPed.Size
        local refY = refPed.Position.Y
        local refMat = refPed.Material
        local found = {}
        for _, desc in ipairs(hc:GetDescendants()) do
            if desc:IsA("BasePart") and desc.Material == refMat and desc.Transparency < 0.9
                and not desc:IsDescendantOf(trophiesFolder) then
                local p = desc.Position
                if math.abs(p.Y - refY) <= 2.2 then
                    local dx, dz = p.X - cx, p.Z - cz
                    if (dx * dx + dz * dz) <= 13225 then
                        local sz = desc.Size
                        local matchDirect = math.abs(sz.X - refSz.X) <= 1.2 and math.abs(sz.Y - refSz.Y) <= 1.2 and math.abs(sz.Z - refSz.Z) <= 1.2
                        local matchRot = math.abs(sz.X - refSz.Z) <= 1.2 and math.abs(sz.Y - refSz.Y) <= 1.2 and math.abs(sz.Z - refSz.X) <= 1.2
                        if matchDirect or matchRot then
                            table.insert(found, desc)
                        end
                    end
                end
            end
        end
        return found
    end

    local function readGardenTrophyGrid(hc)
        local trophiesFolder = hc and hc:FindFirstChild("Trophies", true)
        if not trophiesFolder then return nil end

        local trophies = {}
        local trophySet = {}
        local allSpots = {}

        local function addTrophy(obj)
            if not obj or trophySet[obj] then return end
            local pos = getModelCenterPos(obj)
            if not pos then return end
            for _, t in ipairs(trophies) do
                local dx = t.Pos.X - pos.X
                local dz = t.Pos.Z - pos.Z
                if (dx * dx + dz * dz) <= 6.25 then return end
            end
            trophySet[obj] = true
            local rec = {
                Obj = obj,
                Name = obj.Name,
                Pos = pos,
                IsTrophy = true,
            }
            table.insert(trophies, rec)
            table.insert(allSpots, rec)
        end

        local function tryAddBlankSpot(obj)
            if not obj or trophySet[obj] then return end
            local pos = getModelCenterPos(obj)
            if not pos then return end
            for _, sp in ipairs(allSpots) do
                local dx = sp.Pos.X - pos.X
                local dz = sp.Pos.Z - pos.Z
                if (dx * dx + dz * dz) <= 9.0 then return end
            end
            table.insert(allSpots, {
                Obj = obj,
                Name = obj.Name,
                Pos = pos,
                IsTrophy = false,
            })
        end

        -- Ưu tiên 1: Quét thư mục Trophies.Quest (nếu có đúng 5 con không phải Blank/Tree thì nhận đủ cả 5 Cúp!)
        local questSub = trophiesFolder:FindFirstChild("Quest")
        if questSub then
            local qKids = {}
            for _, ch in ipairs(questSub:GetChildren()) do
                if ch:IsA("Model") or ch:IsA("BasePart") then table.insert(qKids, ch) end
            end
            for _, ch in ipairs(qKids) do
                local ln = string.lower(ch.Name)
                if (not isBlankSpotName(ln)) and (#qKids <= 5 or isActualTrophyObj(ch)) then
                    addTrophy(ch)
                else
                    tryAddBlankSpot(ch)
                end
            end
        end

        -- Ưu tiên 2: Quét đệ quy mọi Cúp thật bên trong Trophies
        if #trophies < 5 then
            for _, desc in ipairs(trophiesFolder:GetDescendants()) do
                if desc:IsA("Model") or desc:IsA("BasePart") then
                    local insideCollected = false
                    local anc = desc.Parent
                    while anc and anc ~= trophiesFolder do
                        if trophySet[anc] then insideCollected = true; break end
                        anc = anc.Parent
                    end
                    if not insideCollected and isActualTrophyObj(desc) then
                        addTrophy(desc)
                    end
                end
            end
        end

        if #trophies == 0 then return nil end

        -- Thu thập các ô trống/cây/bệ bên trong Trophies (Default / Blank / sibling)
        for _, ch in ipairs(trophiesFolder:GetChildren()) do
            if ch:IsA("Folder") then
                if ch ~= questSub then
                    for _, sub in ipairs(ch:GetChildren()) do
                        if sub:IsA("Model") or sub:IsA("BasePart") then
                            tryAddBlankSpot(sub)
                        end
                    end
                end
            elseif ch:IsA("Model") or ch:IsA("BasePart") then
                if not trophySet[ch] then
                    tryAddBlankSpot(ch)
                end
            end
        end

        -- Bước 1: Tìm cặp trục vuông góc chuẩn 0.0° (KHÔNG dùng PCA trên 5 điểm lệch -> hết méo trục & hết đè ô mất Cúp!)
        local axisCandidates = { Vector3.new(1, 0, 0) }
        for _, t in ipairs(trophies) do
            local rp = getTrophyCanonicalPart(t.Obj)
            if rp then
                local lv = horizUnitSg(rp.CFrame.LookVector)
                if lv then table.insert(axisCandidates, lv) end
            end
        end
        for i = 1, #trophies do
            for j = i + 1, #trophies do
                local u = horizUnitSg(trophies[j].Pos - trophies[i].Pos)
                if u then table.insert(axisCandidates, u) end
            end
        end

        local bestFrame = nil
        local function evalFrame(colA, rowA)
            local us, vs = {}, {}
            local minU, maxU, minV, maxV = math.huge, -math.huge, math.huge, -math.huge
            for i, t in ipairs(trophies) do
                local u = t.Pos.X * colA.X + t.Pos.Z * colA.Z
                local v = t.Pos.X * rowA.X + t.Pos.Z * rowA.Z
                us[i], vs[i] = u, v
                if u < minU then minU = u end
                if u > maxU then maxU = u end
                if v < minV then minV = v end
                if v > maxV then maxV = v end
            end
            local rowGap = maxV - minV
            local colSpan = maxU - minU
            if rowGap < 3.0 or colSpan < 3.0 then return end
            local rowErr = 0
            for _, v in ipairs(vs) do
                local e = math.min(math.abs(v - minV), math.abs(v - maxV))
                if e > rowErr then rowErr = e end
            end
            local su = {}
            for i = 1, #us do su[i] = us[i] end
            table.sort(su)
            local uCols = {}
            for _, u in ipairs(su) do
                if #uCols == 0 or math.abs(u - uCols[#uCols]) > 2.5 then
                    table.insert(uCols, u)
                else
                    uCols[#uCols] = (uCols[#uCols] + u) * 0.5
                end
            end
            local uSpan = math.max(1, uCols[#uCols] - uCols[1])
            local validSteps = {}
            for _, k in ipairs({ 4, 3, 2 }) do
                local d = uSpan / k
                if d >= 5.0 then
                    local qErr = 0
                    for _, u in ipairs(uCols) do
                        local frac = (u - uCols[1]) / d
                        local e = math.abs(frac - math.floor(frac + 0.5))
                        if e > qErr then qErr = e end
                    end
                    local usedCell = {}
                    local okNoCol = true
                    for i = 1, #trophies do
                        local r = (math.abs(vs[i] - maxV) <= math.abs(vs[i] - minV)) and 1 or 2
                        local c = math.floor(((us[i] - uCols[1]) / d) + 0.5)
                        local key = r * 10 + c
                        if c < 0 or c > 4 or usedCell[key] then
                            okNoCol = false
                            break
                        end
                        usedCell[key] = true
                    end
                    if okNoCol and qErr < 0.14 then
                        table.insert(validSteps, { qErr = qErr, k = k, d = d, uOrigin = uCols[1] })
                    end
                end
            end
            if #validSteps == 0 then return end
            table.sort(validSteps, function(a, b)
                if math.abs(a.qErr - b.qErr) > 0.015 then return a.qErr < b.qErr end
                return a.k > b.k
            end)
            local minQ = validSteps[1].qErr
            local colBonus = (#uCols >= 3) and 0.0 or 40.0
            local spanPen = (#uCols >= 3 or colSpan >= rowGap) and 0.0 or 30.0
            local penalty = rowErr * 10.0 + minQ * 20.0 + colBonus + spanPen
            if (not bestFrame) or penalty < bestFrame.penalty then
                bestFrame = {
                    penalty = penalty,
                    colAxis = colA,
                    rowAxis = rowA,
                    minV = minV,
                    maxV = maxV,
                    rowErr = rowErr,
                    validSteps = validSteps,
                }
            end
        end

        for _, ax in ipairs(axisCandidates) do
            local perp = Vector3.new(-ax.Z, 0, ax.X)
            evalFrame(ax, perp)
            evalFrame(perp, ax)
        end

        local colAxis = (bestFrame and bestFrame.colAxis) or Vector3.new(1, 0, 0)
        local rowAxis = (bestFrame and bestFrame.rowAxis) or Vector3.new(0, 0, 1)

        local cx, cy, cz = 0, 0, 0
        for _, t in ipairs(trophies) do
            cx = cx + t.Pos.X
            cy = cy + t.Pos.Y
            cz = cz + t.Pos.Z
        end
        cx, cy, cz = cx / #trophies, cy / #trophies, cz / #trophies

        local toCastle = horizUnitSg(SG_CFG.GHOST_POS - Vector3.new(cx, cy, cz))
        if toCastle and rowAxis:Dot(toCastle) < 0 then
            rowAxis = -rowAxis
        end
        local rightFromFacing = horizUnitSg(rowAxis:Cross(Vector3.new(0, 1, 0)))
        if rightFromFacing and colAxis:Dot(rightFromFacing) < 0 then
            colAxis = -colAxis
        end

        -- Tìm bệ đá thật nằm ĐÚNG trên 2 đường hàng của 5 Cúp (lọc lệch hàng <= 2.5 studs để không dính vật lạ)
        local tMinV, tMaxV = math.huge, -math.huge
        for _, t in ipairs(trophies) do
            local v = (t.Pos.X - cx) * rowAxis.X + (t.Pos.Z - cz) * rowAxis.Z
            if v < tMinV then tMinV = v end
            if v > tMaxV then tMaxV = v end
        end

        local pedestalCount = 0
        if #allSpots < 10 then
            local peds = findMatchingGardenPedestals(hc, trophiesFolder, trophies)
            local filteredPeds = {}
            for _, ped in ipairs(peds) do
                local v = (ped.Position.X - cx) * rowAxis.X + (ped.Position.Z - cz) * rowAxis.Z
                if math.min(math.abs(v - tMinV), math.abs(v - tMaxV)) <= 2.8 then
                    table.insert(filteredPeds, ped)
                end
            end
            pedestalCount = #filteredPeds
            if #filteredPeds >= 8 and #filteredPeds <= 12 then
                for _, ped in ipairs(filteredPeds) do
                    tryAddBlankSpot(ped)
                end
            end
        end

        -- Đo hướng tay cầm ĐỒNG NHẤT cho cả 5 Cúp (nếu cả 5 đều lệch kích thước >= 0.08 dùng độ rộng 3D, ngược lại đồng nhất LookVector!)
        local allSpanClear = true
        local spanOrients, lookOrients = {}, {}
        for i, t in ipairs(trophies) do
            local parts = t.Obj:IsA("BasePart") and { t.Obj } or t.Obj:GetDescendants()
            local minC, maxC, minR, maxR = math.huge, -math.huge, math.huge, -math.huge
            local anyP = false
            for _, d in ipairs(parts) do
                if d:IsA("BasePart") and d.Transparency < 0.9 then
                    anyP = true
                    local cf = d.CFrame
                    local hx, hy, hz = d.Size.X * 0.5, d.Size.Y * 0.5, d.Size.Z * 0.5
                    local cC = d.Position:Dot(colAxis)
                    local rC = d.Position:Dot(rowAxis)
                    local cH = math.abs(cf.XVector:Dot(colAxis)) * hx + math.abs(cf.YVector:Dot(colAxis)) * hy + math.abs(cf.ZVector:Dot(colAxis)) * hz
                    local rH = math.abs(cf.XVector:Dot(rowAxis)) * hx + math.abs(cf.YVector:Dot(rowAxis)) * hy + math.abs(cf.ZVector:Dot(rowAxis)) * hz
                    if (cC - cH) < minC then minC = cC - cH end
                    if (cC + cH) > maxC then maxC = cC + cH end
                    if (rC - rH) < minR then minR = rC - rH end
                    if (rC + rH) > maxR then maxR = rC + rH end
                end
            end
            if anyP and math.abs((maxC - minC) - (maxR - minR)) >= 0.08 then
                spanOrients[i] = ((maxC - minC) > (maxR - minR)) and "horiz" or "vert"
            else
                allSpanClear = false
            end
            local rp = getTrophyCanonicalPart(t.Obj)
            local lk = (rp and horizUnitSg(rp.CFrame.LookVector)) or Vector3.new(1, 0, 0)
            lookOrients[i] = (math.abs(lk:Dot(colAxis)) >= math.abs(lk:Dot(rowAxis))) and "horiz" or "vert"
        end
        for i, t in ipairs(trophies) do
            t.Orient = allSpanClear and spanOrients[i] or lookOrients[i]
        end

        for _, sp in ipairs(allSpots) do
            sp.U = (sp.Pos.X - cx) * colAxis.X + (sp.Pos.Z - cz) * colAxis.Z
            sp.V = (sp.Pos.X - cx) * rowAxis.X + (sp.Pos.Z - cz) * rowAxis.Z
            if not sp.IsTrophy then sp.Orient = "blank" end
        end

        local baseGrids = {}
        local baseSeen = {}
        local function addBaseGrid(g)
            local nonBlank = 0
            for r = 1, 2 do
                for c = 1, 5 do
                    if g[r][c] ~= "blank" then nonBlank = nonBlank + 1 end
                end
            end
            -- CHỐT BẮT BUỘC: Không bao giờ chấp nhận lưới bị đè ô làm mất Cúp!
            if nonBlank ~= #trophies then return end
            local sig = formatGridCompact(g)
            if not baseSeen[sig] then
                baseSeen[sig] = true
                table.insert(baseGrids, g)
            end
        end

        if #allSpots >= 10 then
            local topRow, botRow = {}, {}
            local vMid = (tMinV + tMaxV) * 0.5
            for _, sp in ipairs(allSpots) do
                if sp.V >= vMid then table.insert(topRow, sp) else table.insert(botRow, sp) end
            end
            if #topRow == 5 and #botRow == 5 then
                table.sort(topRow, function(a, b) return a.U < b.U end)
                table.sort(botRow, function(a, b) return a.U < b.U end)
                local g = {
                    { "blank", "blank", "blank", "blank", "blank" },
                    { "blank", "blank", "blank", "blank", "blank" },
                }
                for c = 1, 5 do
                    g[1][c] = topRow[c].Orient
                    g[2][c] = botRow[c].Orient
                end
                addBaseGrid(g)
            end
        end

        -- Dựng lưới 2×5 chuẩn không va chạm từ các bước cột hợp lệ (proven 500/500 = 100%!)
        local minTU, maxTU = math.huge, -math.huge
        for _, t in ipairs(trophies) do
            if t.U < minTU then minTU = t.U end
            if t.U > maxTU then maxTU = t.U end
        end
        local vMidT = (tMinV + tMaxV) * 0.5
        local stepList = {}
        if bestFrame and bestFrame.validSteps then
            for _, vs in ipairs(bestFrame.validSteps) do
                table.insert(stepList, vs.d)
            end
        end
        if #stepList == 0 then
            local spU = math.max(1, maxTU - minTU)
            stepList = { spU / 4, spU / 3, spU / 2 }
        end

        for _, colStep in ipairs(stepList) do
            if colStep >= 4.0 then
                local spanCols = math.clamp(math.floor(((maxTU - minTU) / colStep) + 0.5) + 1, 1, 5)
                local maxShift = math.max(0, 5 - spanCols)
                for shift = 0, maxShift do
                    local g = {
                        { "blank", "blank", "blank", "blank", "blank" },
                        { "blank", "blank", "blank", "blank", "blank" },
                    }
                    local ok = true
                    for _, t in ipairs(trophies) do
                        local r = (t.V >= vMidT) and 1 or 2
                        local c = math.floor(((t.U - minTU) / colStep) + 0.5) + 1 + shift
                        if c < 1 or c > 5 or g[r][c] ~= "blank" then
                            ok = false
                            break
                        end
                        g[r][c] = t.Orient
                    end
                    if ok then
                        addBaseGrid(g)
                    end
                end
            end
        end

        if #baseGrids == 0 then return nil end

        return {
            baseGrids = baseGrids,
            grid = baseGrids[1],
            trophyCount = #trophies,
            spotCount = #allSpots,
            pedestalCount = pedestalCount,
        }
    end

    local function readTabletGrid(tablet, floorCenter)
        if not tablet then return nil end
        local segs = {}
        for i = 1, 10 do
            local seg = tablet:FindFirstChild("Segment" .. tostring(i))
            if seg then
                local line = seg:FindFirstChild("Line")
                local cd = seg:FindFirstChildWhichIsA("ClickDetector", true)
                local pos = getModelCenterPos(seg)
                if not line or not line:IsA("BasePart") then
                    for _, d in ipairs(seg:GetDescendants()) do
                        if d:IsA("BasePart") and d ~= seg then
                            line = d
                            break
                        end
                    end
                    if not line and seg:IsA("BasePart") then line = seg end
                end
                if pos and cd and line then
                    table.insert(segs, {
                        idx = i,
                        seg = seg,
                        line = line,
                        cd = cd,
                        pos = pos,
                    })
                end
            end
        end
        if #segs < 10 then return nil end

        local cx, cy, cz = 0, 0, 0
        for _, s in ipairs(segs) do
            cx = cx + s.pos.X
            cy = cy + s.pos.Y
            cz = cz + s.pos.Z
        end
        local center = Vector3.new(cx / 10, cy / 10, cz / 10)

        -- Tách 2 hàng theo độ cao Y: 5 ô cao hơn = hàng trên (row 1), 5 ô thấp hơn = hàng dưới (row 2)
        table.sort(segs, function(a, b) return a.pos.Y > b.pos.Y end)
        local topRow, botRow = {}, {}
        for i = 1, 5 do table.insert(topRow, segs[i]) end
        for i = 6, 10 do table.insert(botRow, segs[i]) end

        -- Tìm trục ngang trên mặt tường (wallRight) và pháp tuyến hướng VÀO TRONG PHÒNG (về phía sàn ColorFloor khô ráo!)
        local bestA, bestB, bestD = topRow[1].pos, topRow[5].pos, -1
        for i = 1, 5 do
            for j = i + 1, 5 do
                local d = (topRow[i].pos - topRow[j].pos).Magnitude
                if d > bestD then
                    bestD = d
                    bestA, bestB = topRow[i].pos, topRow[j].pos
                end
            end
        end
        local wallRight = horizUnitSg(bestB - bestA) or Vector3.new(1, 0, 0)
        local wallNormal = horizUnitSg(Vector3.new(-wallRight.Z, 0, wallRight.X)) or Vector3.new(0, 0, 1)
        if floorCenter then
            if (floorCenter - center):Dot(wallNormal) < 0 then
                wallNormal = -wallNormal
            end
        else
            local dryPos = isDrySolidFloorUnder(center + wallNormal * 6.5)
            local dryNeg = isDrySolidFloorUnder(center - wallNormal * 6.5)
            if dryNeg and not dryPos then
                wallNormal = -wallNormal
            elseif not dryPos then
                local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - center):Dot(wallNormal) < 0 then
                    wallNormal = -wallNormal
                end
            end
        end
        -- Khi đứng trước mặt bảng nhìn thẳng vào tường (-wallNormal), bên phải là (-wallNormal) x Up = wallRight
        local expectedRight = horizUnitSg((-wallNormal):Cross(Vector3.new(0, 1, 0)))
        if expectedRight and wallRight:Dot(expectedRight) < 0 then
            wallRight = -wallRight
        end

        table.sort(topRow, function(a, b) return (a.pos - center):Dot(wallRight) < (b.pos - center):Dot(wallRight) end)
        table.sort(botRow, function(a, b) return (a.pos - center):Dot(wallRight) < (b.pos - center):Dot(wallRight) end)

        return {
            grid = { topRow, botRow },
            center = center,
            wallRight = wallRight,
            wallNormal = wallNormal,
        }
    end

    local function readSegmentSample(item, tabletInfo)
        local line = item.line
        local c = line.Color
        local sz = line.Size
        local longVec = getLongestWorldAxis(line)
        return {
            trans = line.Transparency,
            maxDim = math.max(sz.X, sz.Y, sz.Z),
            yellow = (c.R + c.G) * 0.5 - c.B,
            lum = getColorLum(c),
            depth = (line.Position - tabletInfo.center):Dot(tabletInfo.wallNormal),
            vertScore = math.abs(longVec.Y),
            normScore = math.abs(longVec:Dot(tabletInfo.wallNormal)),
        }
    end

    local function readSegmentRawSig(item)
        local line = item.line
        local c = line.Color
        local p = line.Position
        local sz = line.Size
        local lv = line.CFrame.LookVector
        local uv = line.CFrame.UpVector
        return string.format(
            "%.2f|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f",
            line.Transparency, c.R, c.G, c.B, p.X, p.Y, p.Z, sz.X, sz.Y, sz.Z,
            lv.X, lv.Y, lv.Z, uv.X, uv.Y, uv.Z
        )
    end

    local function fireSegClick(cd, clickFn)
        local ok = pcall(clickFn, cd, 0)
        if not ok then pcall(clickFn, cd) end
    end

    -- Chờ server phản hồi thay đổi trạng thái thật của thanh Line (chống bấm đúp / trượt trạng thái khi ping cao 250–500ms!)
    local function clickSegmentAndWaitChange(item, clickFn, timeoutSec)
        local beforeSig = readSegmentRawSig(item)
        fireSegClick(item.cd, clickFn)
        local deadline = os.clock() + (timeoutSec or 1.35)
        while os.clock() < deadline and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(0.05)
            if readSegmentRawSig(item) ~= beforeSig then
                task.wait(0.10)
                return true
            end
        end
        return false
    end

    local function calibrateTabletSegment(tabletInfo, clickFn)
        local item = tabletInfo.grid[1][1]
        local samples = {}
        table.insert(samples, readSegmentSample(item, tabletInfo))
        for _ = 1, 2 do
            if not clickSegmentAndWaitChange(item, clickFn, 1.45) then
                clickSegmentAndWaitChange(item, clickFn, 1.45)
            end
            table.insert(samples, readSegmentSample(item, tabletInfo))
        end
        -- Click lần 3 trả về trạng thái ban đầu (có chờ server phản hồi thật!)
        if not clickSegmentAndWaitChange(item, clickFn, 1.45) then
            clickSegmentAndWaitChange(item, clickFn, 1.45)
        end

        local minTrans, maxTrans = math.huge, -math.huge
        local minDim, maxDim = math.huge, -math.huge
        local minYel, maxYel = math.huge, -math.huge
        local minDep, maxDep = math.huge, -math.huge
        local minNorm, maxNorm = math.huge, -math.huge
        for _, s in ipairs(samples) do
            if s.trans < minTrans then minTrans = s.trans end
            if s.trans > maxTrans then maxTrans = s.trans end
            if s.maxDim < minDim then minDim = s.maxDim end
            if s.maxDim > maxDim then maxDim = s.maxDim end
            if s.yellow < minYel then minYel = s.yellow end
            if s.yellow > maxYel then maxYel = s.yellow end
            if s.depth < minDep then minDep = s.depth end
            if s.depth > maxDep then maxDep = s.depth end
            if s.normScore < minNorm then minNorm = s.normScore end
            if s.normScore > maxNorm then maxNorm = s.normScore end
        end

        if maxTrans >= 0.7 and minTrans <= 0.45 then
            return { mode = "transparency", thresh = (minTrans + maxTrans) * 0.5 }
        elseif maxDim >= 0.4 and minDim <= 0.2 then
            return { mode = "size", thresh = (minDim + maxDim) * 0.5 }
        elseif (maxYel - minYel) >= 0.14 then
            return { mode = "color", thresh = (minYel + maxYel) * 0.5 }
        elseif (maxDep - minDep) >= 0.10 then
            return { mode = "depth", thresh = (minDep + maxDep) * 0.5 }
        elseif maxNorm >= 0.65 and minNorm <= 0.35 then
            return { mode = "normal", thresh = 0.55 }
        end
        return { mode = "transparency", thresh = 0.75 }
    end

    local function classifySegmentCalibrated(item, tabletInfo, calib)
        local s = readSegmentSample(item, tabletInfo)
        local isBlank = false
        if calib.mode == "transparency" then
            isBlank = s.trans >= calib.thresh
        elseif calib.mode == "size" then
            isBlank = s.maxDim <= calib.thresh
        elseif calib.mode == "color" then
            isBlank = s.yellow <= calib.thresh
        elseif calib.mode == "depth" then
            isBlank = s.depth <= calib.thresh
        elseif calib.mode == "normal" then
            isBlank = s.normScore >= calib.thresh
        end
        if isBlank or s.trans >= 0.85 or s.maxDim < 0.1 then
            return "blank"
        end
        return (s.vertScore >= 0.55) and "vert" or "horiz"
    end

    local function setSegmentCalibrated(item, wantedState, tabletInfo, calib, clickFn)
        for _ = 1, 3 do
            if classifySegmentCalibrated(item, tabletInfo, calib) == wantedState then
                return true
            end
            clickSegmentAndWaitChange(item, clickFn, 1.35)
        end
        return classifySegmentCalibrated(item, tabletInfo, calib) == wantedState
    end

    local function readLiveTabletStateGrid(tabletInfo, calib)
        local live = { {}, {} }
        for r = 1, 2 do
            for c = 1, 5 do
                live[r][c] = classifySegmentCalibrated(tabletInfo.grid[r][c], tabletInfo, calib)
            end
        end
        return live
    end

    local TROPHY_SYMMETRIES = {
        { flipR = false, flipC = false, swapHV = false },
        { flipR = false, flipC = false, swapHV = true  },
        { flipR = true,  flipC = true,  swapHV = false },
        { flipR = true,  flipC = true,  swapHV = true  },
        { flipR = false, flipC = true,  swapHV = false },
        { flipR = false, flipC = true,  swapHV = true  },
        { flipR = true,  flipC = false, swapHV = false },
        { flipR = true,  flipC = false, swapHV = true  },
    }

    local function buildStage5CandidateGrids(gardenData)
        local candidates, seen = {}, {}
        local sources = (gardenData and gardenData.baseGrids and #gardenData.baseGrids > 0)
            and gardenData.baseGrids or { gardenData.grid }
        for _, sym in ipairs(TROPHY_SYMMETRIES) do
            for _, g in ipairs(sources) do
                local tg = { {}, {} }
                for r = 1, 2 do
                    local srcR = sym.flipR and (3 - r) or r
                    for c = 1, 5 do
                        local srcC = sym.flipC and (6 - c) or c
                        local w = (g[srcR] and g[srcR][srcC]) or "blank"
                        if sym.swapHV and w ~= "blank" then
                            w = (w == "horiz") and "vert" or "horiz"
                        end
                        tg[r][c] = w
                    end
                end
                local sig = formatGridCompact(tg)
                if not seen[sig] then
                    seen[sig] = true
                    table.insert(candidates, tg)
                end
            end
        end
        return candidates
    end

    local function stepTrophiesAndTablet()
        if not ensureSea(3, "Ải 5: Xếp Bảng Điện Tầng Hầm theo Cúp") then return end
        local hc = getHauntedCastleFolder()
        if not sgState.cachedGardenGrid then
            setSgStatus("🏆 Ải 5/6: Đang bay ra Vườn Haunted Castle quét lưới 2×5 (5 Cúp + 5 ô trống)...", "sg_stage5_garden")
            local gardenPos = resolveLiveGardenPos(hc)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - gardenPos).Magnitude > 45 then
                flySafeVerticalTo(gardenPos, function() return not _G.AutoSoulGuitar end)
                return
            end
            task.wait(0.55)
            hc = getHauntedCastleFolder()
            local scanned = readGardenTrophyGrid(hc)
            if scanned and scanned.trophyCount < 5 then
                task.wait(0.75)
                local scanned2 = readGardenTrophyGrid(getHauntedCastleFolder())
                if scanned2 and scanned2.trophyCount >= scanned.trophyCount then
                    scanned = scanned2
                end
            end
            sgState.cachedGardenGrid = scanned
            if not sgState.cachedGardenGrid then
                task.wait(0.6)
                return
            end
        end

        hc = getHauntedCastleFolder()
        local basementPos, floorCenter, basementStreamed = resolveLiveBasementPos(hc)
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and ((hrp.Position - basementPos).Magnitude > 35 or isCharInWater(Player.Character)) then
            setSgStatus(
                basementStreamed
                    and ("⚡ Ải 5/6: Đã đọc Vườn (" .. formatGridCompact(sgState.cachedGardenGrid.grid) .. ") — đang vào Phòng Tầng Hầm...")
                    or "⚡ Ải 5/6: Đang bay tới Sân Lâu Đài Haunted Castle để tải tọa độ Phòng Tầng Hầm...",
                "sg_stage5_fly_basement"
            )
            flySafeVerticalTo(basementPos, function() return not _G.AutoSoulGuitar end, basementStreamed)
            return
        end

        hc = getHauntedCastleFolder()
        if not basementStreamed then
            basementPos, floorCenter, basementStreamed = resolveLiveBasementPos(hc)
            if basementStreamed and hrp and ((hrp.Position - basementPos).Magnitude > 35 or isCharInWater(Player.Character)) then
                flySafeVerticalTo(basementPos, function() return not _G.AutoSoulGuitar end, true)
                return
            end
        end
        local tablet = hc and hc:FindFirstChild("Tablet", true)
        local clickFn = getClickDetectorFnSg()
        if not tablet or type(clickFn) ~= "function" then
            task.wait(0.5)
            return
        end

        local tabletInfo = readTabletGrid(tablet, floorCenter)
        if not tabletInfo then
            task.wait(0.5)
            return
        end

        -- Luôn đứng hướng VÀO TRONG PHÒNG (về phía sàn ColorFloor khô ráo) và khóa treo holdWaitHover chống rơi xuyên sàn xuống biển!
        local standPos
        if floorCenter then
            local inward = horizUnitSg(floorCenter - tabletInfo.center) or tabletInfo.wallNormal
            local rawIn = tabletInfo.center + inward * 7.5
            local safeY = math.max(floorCenter.Y + 4.8, 8.5)
            standPos = Vector3.new(rawIn.X, safeY, rawIn.Z)
        else
            local rawStand = tabletInfo.center + tabletInfo.wallNormal * 6.5
            local standY = math.max(tabletInfo.center.Y - 1.5, 10.0)
            standPos = Vector3.new(rawStand.X, standY, rawStand.Z)
            local dryOk, dryY = isDrySolidFloorUnder(standPos)
            if dryOk and dryY then
                standPos = Vector3.new(standPos.X, math.max(dryY + 4.8, 8.5), standPos.Z)
            end
        end
        hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and ((hrp.Position - standPos).Magnitude > 9 or math.abs(hrp.Position.Y - standPos.Y) > 3.0 or isCharInWater(Player.Character)) then
            flySafeVerticalTo(standPos, function() return not _G.AutoSoulGuitar end, true)
        end
        holdWaitHover(standPos)
        if isCharInWater(Player.Character) and floorCenter then
            standPos = Vector3.new(floorCenter.X, math.max(floorCenter.Y + 5.2, 9.5), floorCenter.Z)
            holdWaitHover(standPos)
        end

        if not sgState.tabletCalib then
            sgState.tabletCalib = calibrateTabletSegment(tabletInfo, clickFn)
        end
        if not sgState.cachedGardenGrid.candidates then
            sgState.cachedGardenGrid.candidates = buildStage5CandidateGrids(sgState.cachedGardenGrid)
        end
        local candList = sgState.cachedGardenGrid.candidates
        if #candList == 0 then
            sgState.cachedGardenGrid = nil
            return
        end

        sgState.trophySymIdx = (sgState.trophySymIdx % #candList) + 1
        local targetGrid = candList[sgState.trophySymIdx]

        setSgStatus(string.format(
            "⚡ Ải 5/6: Xếp bảng 2×5 (mẫu %d/%d · %d cúp/%d ô · %s) Muốn: %s",
            sgState.trophySymIdx, #candList,
            sgState.cachedGardenGrid.trophyCount, sgState.cachedGardenGrid.spotCount,
            tostring(sgState.tabletCalib.mode), formatGridCompact(targetGrid)
        ), "sg_stage5_tablet")

        -- Bấm đúng trạng thái cho từng ô (chờ server đồng bộ mỗi click) + rà soát lại 1 lượt để không lệch ô nào do ping cao!
        for pass = 1, 2 do
            local allMatched = true
            for r = 1, 2 do
                for c = 1, 5 do
                    if not _G.AutoSoulGuitar or not modeCanMove("soul_guitar") then return end
                    local item = tabletInfo.grid[r][c]
                    if classifySegmentCalibrated(item, tabletInfo, sgState.tabletCalib) ~= targetGrid[r][c] then
                        allMatched = false
                        setSegmentCalibrated(item, targetGrid[r][c], tabletInfo, sgState.tabletCalib, clickFn)
                    end
                end
            end
            if allMatched then break end
            task.wait(0.35)
        end

        local liveStr = formatGridCompact(readLiveTabletStateGrid(tabletInfo, sgState.tabletCalib))
        setSgStatus(string.format(
            "⚡ Ải 5/6: Mẫu %d/%d (%d cúp/%d ô) • Muốn %s | Bảng %s",
            sgState.trophySymIdx, #candList,
            sgState.cachedGardenGrid.trophyCount, sgState.cachedGardenGrid.spotCount,
            formatGridCompact(targetGrid), liveStr
        ))

        task.wait(0.55)
        local progAfter = queryPuzzleProgress(true)
        if progAfter and progAfter.Trophies == true then
            sgState.cachedGardenGrid = nil
            sgState.tabletCalib = nil
            sgState.trophySymIdx = 0
            setSgStatus("✅ Đã giải xong Ải 5/6 (Cúp & Bảng Mạch 2×5)! Chuyển sang Ải 6 (Ống Màu)...", "sg_stage5_done")
        elseif sgState.trophySymIdx == #candList then
            sgState.cachedGardenGrid = nil
            sgState.tabletCalib = nil
        end
    end

    -- Ải 6: Ghép màu 10 ô sàn Tầng Hầm (LabPuzzle.ColorFloor) khớp màu ống nước trên trần/tường (LabPuzzle.Pipes & Tầng Hầm)
    local PIPE_BRICK_MAP = {
        ["Really red"] = "red", ["Bright red"] = "red", ["Crimson"] = "red", ["Persimmon"] = "red", ["Maroon"] = "red", ["Dusty Rose"] = "red",
        ["Really blue"] = "blue", ["Bright blue"] = "blue", ["Electric blue"] = "blue", ["Cyan"] = "blue", ["Lapis"] = "blue", ["Deep blue"] = "blue",
        ["Toothpaste"] = "blue", ["Steel blue"] = "blue", ["Medium blue"] = "blue", ["Dark blue"] = "blue", ["Navy blue"] = "blue",
        ["Lime green"] = "green", ["Bright green"] = "green", ["Camo"] = "green", ["Forest green"] = "green", ["Dark green"] = "green", ["Sea green"] = "green",
        ["Earth green"] = "green", ["Shamrock"] = "green", ["Mint"] = "green", ["Parsley green"] = "green",
        ["Really black"] = "black", ["Black"] = "black", ["Dark stone grey"] = "black", ["Smoky grey"] = "black", ["Medium stone grey"] = "black", ["Fossil"] = "black",
    }

    local function classifyPipeColor(bpOrColor, strictPipe)
        if typeof(bpOrColor) == "Instance" then
            if bpOrColor:IsA("BasePart") then
                local bc = bpOrColor.BrickColor and bpOrColor.BrickColor.Name or ""
                local mapped = PIPE_BRICK_MAP[bc]
                if mapped then
                    if strictPipe and mapped == "black" then return nil end
                    return mapped
                end
                bpOrColor = bpOrColor.Color
            elseif bpOrColor:IsA("Texture") or bpOrColor:IsA("Decal") then
                bpOrColor = bpOrColor.Color3
            elseif bpOrColor:IsA("Light") then
                bpOrColor = bpOrColor.Color
            elseif bpOrColor:IsA("GuiObject") then
                bpOrColor = bpOrColor.BackgroundColor3
            end
        end
        local c = bpOrColor
        if typeof(c) ~= "Color3" then return strictPipe and nil or "black" end
        local hi = math.max(c.R, c.G, c.B)
        local lo = math.min(c.R, c.G, c.B)
        if strictPipe then
            if hi < 0.28 or (hi - lo) < 0.14 then return nil end
            -- Chặn nhầm màu vàng/đồng của chóp trụ & bảng mạch thành đỏ/xanh lá!
            if c.R >= 0.45 and c.G >= 0.35 and c.B < 0.35 and c.G >= c.R * 0.55 then return nil end
            -- Quét ống màu thật: yêu cầu độ bão hòa rõ để loại hoàn toàn ống thép xanh-đen / xám tối!
            if c.R >= 0.45 and (c.R - c.G) >= 0.22 and (c.R - c.B) >= 0.22 and c.G <= c.R * 0.48 then
                return "red"
            end
            if c.G >= 0.40 and (c.G - c.R) >= 0.16 and (c.G - c.B) >= 0.14 and c.R <= c.G * 0.55 then
                return "green"
            end
            if c.B >= 0.45 and (c.B - c.R) >= 0.22 and (c.B - c.G) >= 0.08 and c.R <= c.B * 0.50 then
                return "blue"
            end
            return nil
        end
        -- Phân loại màu Ô SÀN (cho phép xanh lá đậm / đỏ đậm / xanh dương đậm dưới lưới thép!)
        if hi < 0.17 or (hi - lo) < 0.07 then
            return "black"
        end
        if c.R >= 0.24 and c.R > c.G + 0.10 and c.R > c.B + 0.10 then
            return "red"
        end
        if c.G >= 0.19 and c.G > c.R + 0.06 and c.G > c.B + 0.06 then
            return "green"
        end
        if c.B >= 0.22 and c.B > c.R + 0.08 and c.B >= c.G + 0.04 then
            return "blue"
        end
        return "black"
    end

    local WIKI_PIPE_FIXED = { "blue", "black", "red", "black", "green", "black", "blue", "red", "black", "black" }

    local function formatFloorCompact(spatialTiles, colorByTile)
        local out = {}
        for i = 1, #spatialTiles do
            local col = colorByTile[spatialTiles[i].part] or "black"
            if col == "red" then
                out[i] = "R"
            elseif col == "blue" then
                out[i] = "B"
            elseif col == "green" then
                out[i] = "G"
            else
                out[i] = "·"
            end
        end
        return table.concat(out, "")
    end

    local function readLiveFloorCompact(spatialTiles)
        local live = {}
        for _, entry in ipairs(spatialTiles) do
            live[entry.part] = classifyPipeColor(entry.colorPart or entry.part, false)
        end
        return formatFloorCompact(spatialTiles, live)
    end

    local function collectStage6FloorTiles(hc)
        local raw, floorFolder, lab = findStage6FloorSource(hc)
        if not raw or #raw < 5 then return nil, raw and #raw or 0, floorFolder, lab end

        local namedByIdx = {}
        local namedCount = 0
        for _, entry in ipairs(raw) do
            if entry.partNum and entry.partNum >= 1 and entry.partNum <= 10 and not namedByIdx[entry.partNum] then
                namedByIdx[entry.partNum] = entry
                namedCount = namedCount + 1
            end
        end

        local tiles = {}
        if namedCount == 10 then
            for i = 1, 10 do table.insert(tiles, namedByIdx[i]) end
        else
            for i = 1, math.min(#raw, 10) do table.insert(tiles, raw[i]) end
        end

        -- Tìm trục dọc hành lang chuẩn 0.0° (không bị méo đường chéo khi 10 ô xếp thành 2 dãy 5 ô ở 2 bên!)
        local axisCands = { Vector3.new(1, 0, 0), Vector3.new(0, 0, 1) }
        for i = 1, #tiles do
            for j = i + 1, #tiles do
                local d = (tiles[j].pos - tiles[i].pos).Magnitude
                if d >= 4.0 and d <= 32.0 then
                    local u = horizUnitSg(tiles[j].pos - tiles[i].pos)
                    if u then table.insert(axisCands, u) end
                end
            end
        end

        local bestAxis, bestPerp, bestErr = Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), math.huge
        for _, ax in ipairs(axisCands) do
            local perp = Vector3.new(-ax.Z, 0, ax.X)
            local minV, maxV = math.huge, -math.huge
            local minU, maxU = math.huge, -math.huge
            for _, t in ipairs(tiles) do
                local u = t.pos:Dot(ax)
                local v = t.pos:Dot(perp)
                if u < minU then minU = u end
                if u > maxU then maxU = u end
                if v < minV then minV = v end
                if v > maxV then maxV = v end
            end
            local err = 0
            local spanV = maxV - minV
            local spanU = maxU - minU
            for _, t in ipairs(tiles) do
                local v = t.pos:Dot(perp)
                local e = (spanV < 5.0) and math.abs(v - (minV + maxV) * 0.5)
                    or math.min(math.abs(v - minV), math.abs(v - maxV))
                if e > err then err = e end
            end
            -- Ưu tiên trục dọc dài hơn (5 ô dọc hành lang, 2 dãy 2 bên)
            local score = err * 10.0 + ((spanU >= spanV) and 0.0 or 25.0)
            if score < bestErr then
                bestErr = score
                bestAxis = ax
                bestPerp = perp
            end
        end

        local minV, maxV, sumY = math.huge, -math.huge, 0
        for _, entry in ipairs(tiles) do
            entry.u = entry.pos:Dot(bestAxis)
            entry.v = entry.pos:Dot(bestPerp)
            if entry.v < minV then minV = entry.v end
            if entry.v > maxV then maxV = entry.v end
            sumY = sumY + entry.pos.Y
        end

        local rowGap = maxV - minV
        local isTwoSides = (rowGap >= 6.0 and #tiles >= 6)
        local sideA, sideB = {}, {}
        local spatial = {}
        local tilePitch = 10.0
        local vSideA, vSideB = minV, maxV

        if isTwoSides then
            local vMid = (minV + maxV) * 0.5
            local sVA, sVB = 0, 0
            for _, entry in ipairs(tiles) do
                if entry.v <= vMid then
                    entry.side = 1
                    table.insert(sideA, entry)
                    sVA = sVA + entry.v
                else
                    entry.side = 2
                    table.insert(sideB, entry)
                    sVB = sVB + entry.v
                end
            end
            table.sort(sideA, function(a, b) return a.u < b.u end)
            table.sort(sideB, function(a, b) return a.u < b.u end)
            if #sideA > 0 then vSideA = sVA / #sideA end
            if #sideB > 0 then vSideB = sVB / #sideB end
            for _, e in ipairs(sideA) do table.insert(spatial, e) end
            for _, e in ipairs(sideB) do table.insert(spatial, e) end
            local spanA = (#sideA >= 2) and (sideA[#sideA].u - sideA[1].u) / (#sideA - 1) or 0
            local spanB = (#sideB >= 2) and (sideB[#sideB].u - sideB[1].u) / (#sideB - 1) or 0
            tilePitch = math.max(spanA, spanB, 6.0)
        else
            for _, e in ipairs(tiles) do
                e.side = 1
                table.insert(spatial, e)
            end
            table.sort(spatial, function(a, b) return a.u < b.u end)
            sideA = spatial
            local spanU = math.max(1, spatial[#spatial].u - spatial[1].u)
            tilePitch = spanU / math.max(1, #spatial - 1)
            vSideA = (minV + maxV) * 0.5
            vSideB = vSideA
        end

        for i, entry in ipairs(spatial) do entry.spatialIdx = i end

        return {
            spatial = spatial,
            sideA = sideA,
            sideB = sideB,
            isTwoSides = isTwoSides,
            vSideA = vSideA,
            vSideB = vSideB,
            named = (namedCount == 10) and namedByIdx or nil,
            lineAxis = bestAxis,
            perpAxis = bestPerp,
            tilePitch = tilePitch,
            floorY = sumY / #spatial,
            vFloor = (vSideA + vSideB) * 0.5,
        }, #spatial, floorFolder, lab
    end

    local function buildStage6Candidates(hc, lab, floorFolder, tileInfo)
        local candidates = {}
        local seenSig = {}
        local spatial = tileInfo.spatial

        local function pushCandidate(label, colorMap)
            local sig = formatFloorCompact(spatial, colorMap)
            if not seenSig[sig] then
                seenSig[sig] = true
                table.insert(candidates, {
                    label = label,
                    colorByTile = colorMap,
                    sig = sig,
                })
            end
        end

        -- Nguồn 1: Quét ống màu thật ở CẢ 2 BÊN TƯỜNG & TRẦN — ghép riêng tường trái cho dãy trái & tường phải cho dãy phải!
        local pipesFolder = (lab and lab:FindFirstChild("Pipes", true)) or (hc and hc:FindFirstChild("Pipes", true))
        if not pipesFolder and lab then
            for _, ch in ipairs(lab:GetDescendants()) do
                if (ch:IsA("Folder") or ch:IsA("Model")) and string.lower(ch.Name):find("pipe", 1, true) then
                    pipesFolder = ch
                    break
                end
            end
        end

        if pipesFolder and tileInfo.named then
            local namedMap = {}
            local coloredN = 0
            for i = 1, 10 do
                local dp = pipesFolder:FindFirstChild("Part" .. tostring(i), true)
                    or pipesFolder:FindFirstChild("Pipe" .. tostring(i), true)
                local col = "black"
                if dp then
                    local bp = dp:IsA("BasePart") and dp or dp:FindFirstChildWhichIsA("BasePart", true)
                    if bp then
                        col = classifyPipeColor(bp, true) or "black"
                    end
                end
                namedMap[tileInfo.named[i].part] = col
                if col ~= "black" then coloredN = coloredN + 1 end
            end
            if coloredN >= 2 and coloredN <= 8 then
                pushCandidate("Ống theo tên", namedMap)
            end
        end

        local tabletFolder = hc and hc:FindFirstChild("Tablet", true)
        local trophiesFolder = hc and hc:FindFirstChild("Trophies", true)
        local tileSet = {}
        for _, entry in ipairs(spatial) do tileSet[entry.part] = true end

        local minU, maxU = math.huge, -math.huge
        for _, entry in ipairs(spatial) do
            if entry.u < minU then minU = entry.u end
            if entry.u > maxU then maxU = entry.u end
        end

        local function scanPipeContainer(container, isDedicatedPipes)
            if not container then return nil, 0 end
            local votes = {}
            for i = 1, #spatial do votes[i] = { red = 0, blue = 0, green = 0 } end
            local tolU = math.max(2.6, tileInfo.tilePitch * 0.42)
            local uLo, uHi = minU - tolU, maxU + tolU
            for _, desc in ipairs(container:GetDescendants()) do
                if desc:IsA("BasePart") and desc.Transparency < 0.85
                    and (not tileSet[desc])
                    and (not floorFolder or floorFolder == hc or not desc:IsDescendantOf(floorFolder))
                    and (not tabletFolder or not desc:IsDescendantOf(tabletFolder))
                    and (not trophiesFolder or not desc:IsDescendantOf(trophiesFolder)) then
                    local p = desc.Position
                    if p.Y >= (tileInfo.floorY + 0.8) and p.Y <= (tileInfo.floorY + 42.0) then
                        local u = p:Dot(tileInfo.lineAxis)
                        local v = p:Dot(tileInfo.perpAxis)
                        local vDistCenter = math.abs(v - tileInfo.vFloor)
                        if u >= uLo and u <= uHi and vDistCenter <= 95.0 then
                            local sz = desc.Size
                            local thinDim = math.min(sz.X, sz.Y, sz.Z)
                            if isDedicatedPipes or thinDim <= 5.5 then
                                local col = classifyPipeColor(desc, true)
                                if col then
                                    -- Nếu 2 dãy trái/phải: chỉ ghép ống bên nào vào đúng dãy ô bên đó!
                                    local targetSide = nil
                                    local vDistSide = vDistCenter
                                    if tileInfo.isTwoSides then
                                        local dA = math.abs(v - tileInfo.vSideA)
                                        local dB = math.abs(v - tileInfo.vSideB)
                                        if dA <= dB then
                                            targetSide = 1
                                            vDistSide = dA
                                        else
                                            targetSide = 2
                                            vDistSide = dB
                                        end
                                    end
                                    local bestIdx, bestDU = nil, tolU
                                    for i = 1, #spatial do
                                        if (not targetSide) or spatial[i].side == targetSide then
                                            local du = math.abs(u - spatial[i].u)
                                            if du <= bestDU then
                                                bestDU = du
                                                bestIdx = i
                                            end
                                        end
                                    end
                                    if bestIdx then
                                        local lengthScore = math.clamp(math.max(sz.X, sz.Y, sz.Z), 0.5, 24)
                                        local nearBoost = (vDistSide <= 22.0) and 1.5 or 1.0
                                        local alignBoost = 1.0 - (bestDU / (tolU + 0.01)) * 0.5
                                        votes[bestIdx][col] = votes[bestIdx][col] + lengthScore * nearBoost * alignBoost
                                    end
                                end
                            end
                        end
                    end
                end
            end
            local mapRes = {}
            local coloredCount = 0
            for i = 1, #spatial do
                local v = votes[i]
                local winCol, winScore = "black", 0
                for _, cname in ipairs({ "red", "blue", "green" }) do
                    if v[cname] > winScore then
                        winScore = v[cname]
                        winCol = cname
                    end
                end
                mapRes[spatial[i].part] = winCol
                if winCol ~= "black" then coloredCount = coloredCount + 1 end
            end
            if coloredCount >= 2 and coloredCount <= 8 then
                return mapRes, coloredCount
            end
            return nil, 0
        end

        local pipeMap, pipeCount = scanPipeContainer(pipesFolder, true)
        if not pipeMap then
            pipeMap, pipeCount = scanPipeContainer(lab, false)
        end
        if not pipeMap then
            pipeMap, pipeCount = scanPipeContainer(hc, false)
        end
        if pipeMap then
            pushCandidate("Ống 2 bên (" .. tostring(pipeCount) .. " màu)", pipeMap)
        end

        -- Nguồn 2 & 3: Chuỗi chuẩn Wiki Blox Fruits theo tên Part1..10 (Xuôi & Ngược)
        if tileInfo.named then
            local nmFwd, nmRev = {}, {}
            for i = 1, 10 do
                nmFwd[tileInfo.named[i].part] = WIKI_PIPE_FIXED[i] or "black"
                nmRev[tileInfo.named[i].part] = WIKI_PIPE_FIXED[11 - i] or "black"
            end
            pushCandidate("Part1-10 Xuôi", nmFwd)
            pushCandidate("Part1-10 Ngược", nmRev)
        end

        -- Nguồn 4 & 5: Chuỗi chuẩn Wiki áp theo THỨ TỰ KHÔNG GIAN (Xuôi & Ngược)
        local spFwd, spRev = {}, {}
        for i = 1, #spatial do
            spFwd[spatial[i].part] = WIKI_PIPE_FIXED[i] or "black"
            spRev[spatial[i].part] = WIKI_PIPE_FIXED[#spatial + 1 - i] or "black"
        end
        pushCandidate("Wiki Xuôi", spFwd)
        pushCandidate("Wiki Ngược", spRev)

        return candidates
    end

    local function readVisualPropColor(obj)
        if not obj or not obj.Parent then return nil, nil end
        if obj:IsA("BasePart") then return obj.Color, obj.BrickColor end
        if obj:IsA("Texture") or obj:IsA("Decal") then return obj.Color3, nil end
        if obj:IsA("Light") then return obj.Color, nil end
        if obj:IsA("GuiObject") then return obj.BackgroundColor3, nil end
        return nil, nil
    end

    local function tapTileViaScreen(tile)
        local cam = workspace.CurrentCamera
        if not cam or not VirtualInputManager or not tile or not tile.Parent then return false end
        local oldType = cam.CameraType
        local oldCF = cam.CFrame
        -- Chấm lệch cạnh ô (cách tâm 3.2 studs) để tia bấm KHÔNG bị trúng thân nhân vật!
        local aimPt = tile.Position + Vector3.new(math.min(3.2, tile.Size.X * 0.28), tile.Size.Y * 0.5, 0)
        local okTap = pcall(function()
            cam.CameraType = Enum.CameraType.Scriptable
            cam.CFrame = CFrame.new(aimPt + Vector3.new(0, 12.5, 2.5), aimPt)
            RunService.RenderStepped:Wait()
            local vp, onScr = cam:WorldToViewportPoint(aimPt)
            if onScr and vp.Z > 0 then
                local tx, ty = math.floor(vp.X), math.floor(vp.Y)
                pcall(function()
                    VirtualInputManager:SendTouchEvent(1, 0, tx, ty)
                    task.wait(0.05)
                    VirtualInputManager:SendTouchEvent(1, 2, tx, ty)
                end)
                pcall(function()
                    VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 0)
                    task.wait(0.05)
                    VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 0)
                end)
            end
        end)
        pcall(function()
            cam.CFrame = oldCF
            cam.CameraType = oldType
        end)
        return okTap
    end

    local function clickColorTileAndWait(entry, clickFn, promptFn, timeoutSec)
        local tile = entry.part
        -- Theo dõi mọi đối tượng có thể đổi màu của ô (BasePart, Texture, Decal, Light, SurfaceGui Frame)
        local watchObjs = { tile }
        local watchSet = { [tile] = true }
        local function addWatchFrom(root)
            if not root then return end
            for _, d in ipairs(root:GetDescendants()) do
                if (not watchSet[d]) and (d:IsA("BasePart") or d:IsA("Texture") or d:IsA("Decal") or d:IsA("Light") or d:IsA("Frame")) then
                    watchSet[d] = true
                    table.insert(watchObjs, d)
                end
            end
        end
        addWatchFrom(tile)
        if tile.Parent and tile.Parent:IsA("Model") and #tile.Parent:GetChildren() <= 8 then
            addWatchFrom(tile.Parent)
        end

        local function snapshotWatch()
            local cols, bcs = {}, {}
            for i, wo in ipairs(watchObjs) do
                local c, bc = readVisualPropColor(wo)
                cols[i], bcs[i] = c, bc
            end
            return cols, bcs
        end

        local function waitColorDelta(beforeCol, beforeBc, waitSec)
            local deadline = os.clock() + waitSec
            while os.clock() < deadline and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                task.wait(0.05)
                for i, wo in ipairs(watchObjs) do
                    local c, bc = readVisualPropColor(wo)
                    if (c and beforeCol[i] and c ~= beforeCol[i]) or (bc and beforeBc[i] and bc ~= beforeBc[i]) then
                        entry.colorPart = wo
                        task.wait(0.10)
                        return true
                    end
                end
            end
            return false
        end

        local function invokeMethod(methodName)
            if methodName == "cd0" and entry.cd and type(clickFn) == "function" then
                pcall(clickFn, entry.cd, 0)
                return true
            elseif methodName == "cd1" and entry.cd and type(clickFn) == "function" then
                pcall(clickFn, entry.cd)
                pcall(clickFn, entry.cd, 4, "MouseClick")
                return true
            elseif methodName == "pp" and entry.pp and type(promptFn) == "function" then
                pcall(promptFn, entry.pp)
                return true
            elseif methodName == "vim" then
                return tapTileViaScreen(tile)
            end
            return false
        end

        -- Ưu tiên cách bấm đã xác minh đổi màu thành công trước; nếu chưa có hoặc trượt thì tự xoay qua cd0 -> cd1 -> pp -> bấm màn hình (vim)!
        local order = {}
        if sgState.stage6ClickMethod then
            table.insert(order, sgState.stage6ClickMethod)
        end
        for _, m in ipairs({ "cd0", "cd1", "pp", "vim" }) do
            if m ~= sgState.stage6ClickMethod then
                table.insert(order, m)
            end
        end

        local totalTimeout = timeoutSec or 1.25
        for idx, methodName in ipairs(order) do
            local bCol, bBc = snapshotWatch()
            if invokeMethod(methodName) then
                local waitTime = (idx == 1 and sgState.stage6ClickMethod) and totalTimeout or 0.72
                if waitColorDelta(bCol, bBc, waitTime) then
                    sgState.stage6ClickMethod = methodName
                    return true
                end
            end
        end
        return false
    end

    local function stepPipesAndColorFloor()
        if not ensureSea(3, "Ải 6: Ghép màu 10 ô sàn Tầng Hầm") then return end
        local hc = getHauntedCastleFolder()
        local basementPos, _, basementStreamed = resolveLiveBasementPos(hc)
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and ((hrp.Position - basementPos).Magnitude > 45 or isCharInWater(Player.Character)) then
            setSgStatus(
                basementStreamed
                    and string.format("🎨 Ải 6/6: Đang bay xuống Phòng Tầng Hầm ghép 10 ô sàn (Y=%d)...", math.floor(basementPos.Y))
                    or string.format("🎨 Ải 6/6: Đang bay xuống Tầng Hầm Haunted Castle (Y=%d) để tải 10 ô sàn...", math.floor(basementPos.Y)),
                "sg_stage6_fly"
            )
            flySafeVerticalTo(basementPos, function() return not _G.AutoSoulGuitar end, true)
            return
        end

        hc = getHauntedCastleFolder()
        if not basementStreamed then
            basementPos, _, basementStreamed = resolveLiveBasementPos(hc)
            hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if basementStreamed and hrp and ((hrp.Position - basementPos).Magnitude > 45 or isCharInWater(Player.Character)) then
                flySafeVerticalTo(basementPos, function() return not _G.AutoSoulGuitar end, true)
                return
            end
        end
        holdWaitHover(basementPos)

        local clickFn = getClickDetectorFnSg()
        local promptFn = getPromptFnSg()
        local tileInfo, foundTiles, floorFolder, lab = collectStage6FloorTiles(hc)
        if not tileInfo then
            local msg = string.format(
                "🎨 Ải 6/6: Chưa thấy đủ ô sàn (thấy %d · hc=%s · lab=%s · floor=%s · Y=%d)",
                foundTiles or 0,
                hc and "Có" or "Ko",
                lab and "Có" or "Ko",
                floorFolder and "Có" or "Ko",
                hrp and math.floor(hrp.Position.Y) or 0
            )
            setSgStatus(msg)
            if (os.clock() - sgState.lastStage6ToastAt) >= 6.0 then
                sgState.lastStage6ToastAt = os.clock()
                notify("🎨 Ải 6/6 Soul Guitar", msg, 5)
            end
            task.wait(0.55)
            return
        end

        if not sgState.stage6Candidates or #sgState.stage6Candidates == 0 then
            sgState.stage6Candidates = buildStage6Candidates(hc, lab, floorFolder, tileInfo)
            sgState.pipePassIdx = 0
        end
        local candList = sgState.stage6Candidates
        if not candList or #candList == 0 then
            task.wait(0.5)
            return
        end

        sgState.pipePassIdx = (sgState.pipePassIdx % #candList) + 1
        local cand = candList[sgState.pipePassIdx]
        local spatial = tileInfo.spatial

        local startMsg = string.format(
            "🎨 Ải 6/6: Xếp %d ô (%s · Mẫu %d/%d · %s) • Muốn %s",
            #spatial, tileInfo.isTwoSides and "2 bên" or "1 hàng",
            sgState.pipePassIdx, #candList, cand.label, cand.sig
        )
        setSgStatus(startMsg, "sg_stage6_pipes")
        if (os.clock() - sgState.lastStage6ToastAt) >= 5.0 then
            sgState.lastStage6ToastAt = os.clock()
            notify("🎨 Ải 6/6 Soul Guitar", startMsg, 4)
        end

        -- 2 lượt kiểm chứng: bấm đúng màu từng ô thì dừng ngay, không bấm thừa!
        local anyClickChanged = false
        for pass = 1, 2 do
            local allMatched = true
            for i = 1, #spatial do
                if not _G.AutoSoulGuitar or not modeCanMove("soul_guitar") then return end
                local entry = spatial[i]
                local tile = entry.part
                local wanted = cand.colorByTile[tile] or "black"
                if classifyPipeColor(entry.colorPart or tile, false) ~= wanted then
                    allMatched = false
                    local safeTilePos = Vector3.new(tile.Position.X, math.max(tile.Position.Y + (tile.Size.Y * 0.5) + 5.8, 7.5), tile.Position.Z)
                    hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    if hrp and ((hrp.Position - safeTilePos).Magnitude > 14 or math.abs(hrp.Position.Y - safeTilePos.Y) > 3.5 or isCharInWater(Player.Character)) then
                        flySafeVerticalTo(safeTilePos, function() return not _G.AutoSoulGuitar end, true)
                    else
                        holdWaitHover(safeTilePos)
                    end
                    for _ = 1, 5 do
                        if classifyPipeColor(entry.colorPart or tile, false) == wanted then break end
                        if clickColorTileAndWait(entry, clickFn, promptFn, 1.30) then
                            anyClickChanged = true
                        end
                    end
                end
            end
            if allMatched then break end
            task.wait(0.35)
        end

        local liveSig = readLiveFloorCompact(spatial)
        local doneMsg = string.format(
            "🎨 Ải 6/6: Mẫu %d/%d (%s · %s) • Muốn %s | Sàn %s",
            sgState.pipePassIdx, #candList, cand.label,
            tostring(sgState.stage6ClickMethod or (anyClickChanged and "ok" or "no-chg")),
            cand.sig, liveSig
        )
        setSgStatus(doneMsg)
        notify("🎨 Ải 6/6 Soul Guitar", doneMsg, 4)

        task.wait(0.55)
        local progAfter = queryPuzzleProgress(true)
        if progAfter and progAfter.Pipes == true then
            sgState.pipePassIdx = 0
            sgState.stage6Candidates = nil
            sgState.stage6ClickMethod = nil
            setSgStatus("✅ Đã hoàn thành toàn bộ 6/6 Ải Puzzle Soul Guitar! Chuyển sang kiểm tra nguyên liệu & chế tạo...", "sg_stage6_done")
        elseif sgState.pipePassIdx == #candList then
            sgState.stage6Candidates = nil
        end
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
        local hc = getHauntedCastleFolder()
        local basementPos, _, basementStreamed = resolveLiveBasementPos(hc)
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and ((hrp.Position - basementPos).Magnitude > 22 or isCharInWater(Player.Character)) then
            if not silentProbe then
                setSgStatus("🎸 Đủ 6 Ải & Nguyên Liệu! Đang vào Tầng Hầm chế tạo Soul Guitar...", "sg_craft")
            end
            flySafeVerticalTo(basementPos, function() return not _G.AutoSoulGuitar end, basementStreamed)
            return false
        end
        if not basementStreamed then return false end
        if (os.clock() - sgState.lastBuyTryAt) < 2.5 then return false end
        sgState.lastBuyTryAt = os.clock()
        holdWaitHover(basementPos)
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
        sgState.cachedGardenGrid = nil
        sgState.tabletCalib = nil
        sgState.trophySymIdx = 0
        sgState.pipePassIdx = 0
        sgState.stage6Candidates = nil
        sgState.stage6ClickMethod = nil
        sgState.lastStage6ToastAt = 0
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

        -- Chốt cứu hộ tức thì: nếu nhân vật bị tụt xuống nước ở Biển 3 -> nhấc ngay lên mặt sàn khô (không giật xa > 90 studs)!
        if WorldSea == 3 and isCharInWater(Player.Character) then
            local rNow = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if rNow then
                local hcNow = getHauntedCastleFolder()
                local safeBase, _, loadedBase = resolveLiveBasementPos(hcNow)
                if loadedBase and (rNow.Position - safeBase).Magnitude <= 90 then
                    holdWaitHover(safeBase)
                else
                    holdWaitHover(Vector3.new(rNow.Position.X, math.max(rNow.Position.Y + 28, 45), rNow.Position.Z))
                end
            end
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
            local liveBase, _, baseLoaded = resolveLiveBasementPos(getHauntedCastleFolder())
            if baseLoaded and hrp and (hrp.Position - liveBase).Magnitude <= 80 then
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
