------------------------------------------------------------
-- PHẦN 5B: AUTO NHIỆM VỤ LẤY KIẾM & SONG KIẾM (YAMA, TUSHITA, CDK, TTK, RENGOKU, BOSS SWORDS)
------------------------------------------------------------

;(function()
    local SwordAuto = {}

    local SWORD_OPTIONS = {
        { Id = "CDK_Full",       Label = "⚔️ Song Kiếm CDK Trọn Gói (Yama + Tushita + 350 Mas + 6 Ải)" },
        { Id = "Yama",           Label = "🗡️ Yama (30 Elite Hunter + Rút Kiếm Thác Hydra — Biển 3)" },
        { Id = "Tushita",        Label = "✨ Tushita (5 Đuốc Thánh + Boss Longma — Biển 3)" },
        { Id = "CDK_Trials",     Label = "🔥 Chỉ chạy 6 Ải & Boss Song Kiếm CDK (Đã có Yama + Tushita)" },
        { Id = "TTK_Full",       Label = "⚔️ Tam Kiếm TTK (Shisui + Saddi + Wando 300 Mas — Biển 2)" },
        { Id = "Rengoku",        Label = "🔥 Rengoku (Chìa Khóa Ẩn Ice Admiral -> Rương Bí Mật — Biển 2)" },
        { Id = "Saber",          Label = "⚡ Saber (Chuỗi Saber Puzzle — Biển 1)" },
        { Id = "Twin Hooks",     Label = "🪝 Twin Hooks — Song Móc (Boss Captain Elephant — Biển 3)" },
        { Id = "Canvander",      Label = "🌹 Canvander (Boss Beautiful Pirate — Biển 3)" },
        { Id = "Buddy Sword",    Label = "🍰 Buddy Sword (Boss Cake Queen — Biển 3)" },
        { Id = "Spikey Trident", Label = "🔱 Spikey Trident (Cake Prince / Dough King — Biển 3)" },
        { Id = "Dragon Trident", Label = "🐉 Dragon Trident (Boss Tide Keeper — Biển 2)" },
        { Id = "Pole (1st Form)", Label = "⚡ Pole V1 (Boss Thunder God — Biển 1)" },
    }

    local BOSS_SWORD_CONFIG = {
        ["Twin Hooks"]     = { Sea = 3, Boss = "Captain Elephant",    Pos = Vector3.new(-13376, 409, -8545) },
        ["Canvander"]      = { Sea = 3, Boss = "Beautiful Pirate",    Pos = Vector3.new(5284, 22, -110) },
        ["Buddy Sword"]    = { Sea = 3, Boss = "Cake Queen",          Pos = Vector3.new(-710, 382, -11011) },
        ["Spikey Trident"] = { Sea = 3, Boss = "Cake Prince",         AltBoss = "Dough King", Pos = Vector3.new(-2021, 45, -12028) },
        ["Dragon Trident"] = { Sea = 2, Boss = "Tide Keeper",         Pos = Vector3.new(-3795, 105, -11421) },
        ["Pole (1st Form)"] = { Sea = 1, Boss = "Thunder God",        Pos = Vector3.new(-7895, 5547, -381) },
    }

    local ELITE_BOSSES = { "Diablo", "Deandre", "Urban" }
    local TUSHITA_TORCH_FALLBACKS = {
        Vector3.new(-10752, 417, -9366),
        Vector3.new(-11672, 334, -9474),
        Vector3.new(-12132, 521, -10655),
        Vector3.new(-13336, 486, -6985),
        Vector3.new(-13489, 332, -7925),
    }

    local SEA3_BOAT_DEALER_SPOTS = {
        { Name = "Port Town",         Pos = Vector3.new(-456, 7, 5402) },
        { Name = "Floating Turtle",   Pos = Vector3.new(-10474, 332, -8491) },
        { Name = "Castle on the Sea", Pos = Vector3.new(-5074, 315, -3150) },
    }

    local SEA3_HAZE_ISLANDS = {
        { Name = "Port Town",         Pos = Vector3.new(-290, 44, 5368) },
        { Name = "Hydra Island",      Pos = Vector3.new(5749, 611, -276) },
        { Name = "Great Tree",        Pos = Vector3.new(2681, 1682, -7190) },
        { Name = "Floating Turtle",   Pos = Vector3.new(-12548, 337, -7481) },
        { Name = "Castle on the Sea", Pos = Vector3.new(-5074, 315, -3150) },
        { Name = "Haunted Castle",    Pos = Vector3.new(-9516, 172, 5765) },
        { Name = "Sea of Treats",     Pos = Vector3.new(-2021, 38, -12028) },
        { Name = "Tiki Outpost",      Pos = Vector3.new(-16220, 9, 439) },
    }

    local TTK_DEALER_SPOTS = {
        Vector3.new(-384, 73, 256),
        Vector3.new(-2174, 38, -4269),
        Vector3.new(-1103, 13, 1427),
        Vector3.new(-3023, 317, -10287),
        Vector3.new(6148, 294, -6741),
        Vector3.new(1347, 37, -1325),
    }

    local statusText = "Chờ bật Tự động làm nhiệm vụ lấy Kiếm / Song Kiếm."
    local lastStageKey = nil
    local lastInvScanAt = 0
    local cachedSwordMap = {}
    local lastSeaTravelAt = 0
    local lastHopAt = 0
    local lastLoadItemAt = {}
    local lastDealerProbeAt = 0
    local dealerSpotIdx = 1
    local hazeSpotIdx = 1
    local boatDealerIdx = 1
    local swordCampIdx = 1
    local swordCampEmptySince = 0
    local swordLastCampSwitchAt = 0
    local lastCdkProgressAt = 0
    local cachedGoodStep = nil
    local cachedEvilStep = nil
    local eliteCountCache = 0
    local lastEliteCheckAt = 0

    local function setStatus(msg, stageKey)
        statusText = tostring(msg or "")
        RuntimeEnv.HAOTOOL_SWORD_STATUS = statusText
        if stageKey and stageKey ~= lastStageKey then
            lastStageKey = stageKey
            notify("⚔️ Auto Nhiệm Vụ Kiếm", statusText, 5)
        end
    end

    local function refreshSwordInventory(force)
        local now = os.clock()
        if (not force) and (now - lastInvScanAt) < 3.0 then
            return cachedSwordMap
        end
        lastInvScanAt = now
        local map = {}
        local ok, inv = safeCommF("getInventory")
        if ok and type(inv) == "table" then
            for _, item in ipairs(inv) do
                if type(item) == "table" and item.Name then
                    local nm = tostring(item.Name)
                    map[string.lower(nm)] = {
                        Name = nm,
                        Mastery = tonumber(item.Mastery) or 0,
                        Count = tonumber(item.Count) or 1,
                    }
                end
            end
        end
        for _, cont in ipairs({ Player.Character, Player:FindFirstChild("Backpack") }) do
            if cont then
                for _, child in ipairs(cont:GetChildren()) do
                    if child:IsA("Tool") then
                        local key = string.lower(child.Name)
                        local lvVal = child:FindFirstChild("Level")
                        local mas = tonumber(lvVal and lvVal.Value) or (map[key] and map[key].Mastery) or 0
                        map[key] = {
                            Name = child.Name,
                            Mastery = mas,
                            Count = 1,
                            Tool = child,
                        }
                    end
                end
            end
        end
        cachedSwordMap = map
        return map
    end

    local function getOwnedSwordInfo(swordName, force)
        local map = refreshSwordInventory(force)
        return map[string.lower(swordName)]
    end

    local function findToolByKeywords(keywords)
        for _, cont in ipairs({ Player.Character, Player:FindFirstChild("Backpack") }) do
            if cont then
                for _, child in ipairs(cont:GetChildren()) do
                    if child:IsA("Tool") then
                        local raw = string.lower(tostring(child.Name or "") .. " " .. tostring(child.ToolTip or ""))
                        for _, kw in ipairs(keywords) do
                            if raw:find(kw, 1, true) then
                                return child
                            end
                        end
                    end
                end
            end
        end
        return nil
    end

    local function ensureSwordLoadedAndEquipped(swordName)
        local low = string.lower(swordName)
        local tool = findToolByKeywords({ low })
        if not tool then
            local now = os.clock()
            if (now - (lastLoadItemAt[low] or 0)) >= 4.0 then
                lastLoadItemAt[low] = now
                safeCommF("LoadItem", swordName)
                task.wait(0.25)
            end
            tool = findToolByKeywords({ low })
        end
        if tool then
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hum and tool.Parent ~= char then
                pcall(function() hum:EquipTool(tool) end)
            end
            return true, tool
        end
        return false, nil
    end

    local function findEntityInWorld(names)
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                local lm = string.lower(mob.Name)
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local hrp = mob:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and hrp then
                    for _, target in ipairs(names) do
                        if lm:find(string.lower(target), 1, true) then
                            return mob, false
                        end
                    end
                end
            end
        end
        for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
            local lm = string.lower(obj.Name)
            for _, target in ipairs(names) do
                if lm:find(string.lower(target), 1, true) then
                    local hum = obj:FindFirstChildOfClass("Humanoid")
                    if not hum or hum.Health > 0 then
                        return obj, true
                    end
                end
            end
        end
        return nil, false
    end

    local function triggerPromptOrClick(inst)
        if not inst then return end
        local pFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
            or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
        local cFn = (type(fireclickdetector) == "function" and fireclickdetector)
            or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
        pcall(function()
            if inst:IsA("ProximityPrompt") and pFn then
                pFn(inst)
            elseif inst:IsA("ClickDetector") and cFn then
                cFn(inst)
            else
                for _, d in ipairs(inst:GetDescendants()) do
                    if d:IsA("ProximityPrompt") and pFn then
                        pFn(d)
                    elseif d:IsA("ClickDetector") and cFn then
                        cFn(d)
                    end
                end
            end
        end)
    end

    local function touchPartWithCharacter(part, fallbackPos, equipTool)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hrp then return false end
        local dest = (part and part.Position) or fallbackPos
        if (hrp.Position - dest).Magnitude > 14 then
            toTarget(CFrame.new(dest + Vector3.new(0, 2.5, 0)))
            return false
        end
        stopFarmMovement()
        if equipTool and hum and equipTool.Parent ~= char then
            pcall(function() hum:EquipTool(equipTool) end)
            task.wait(0.15)
        end
        pcall(function() hrp.CFrame = CFrame.new(dest + Vector3.new(0, 1.5, 0)) end)
        if part and firetouchinterest then
            local handle = equipTool and equipTool:FindFirstChild("Handle")
            pcall(function()
                firetouchinterest(hrp, part, 0)
                if handle and handle:IsA("BasePart") then firetouchinterest(handle, part, 0) end
            end)
            task.wait(0.15)
            pcall(function()
                firetouchinterest(hrp, part, 1)
                if handle and handle:IsA("BasePart") then firetouchinterest(handle, part, 1) end
            end)
        end
        if part then triggerPromptOrClick(part) end
        task.wait(0.25)
        return true
    end

    local function grindWithSwordStep(swordName, banner)
        if swordName then
            ensureSwordLoadedAndEquipped(swordName)
        end
        local lv = getPlayerLevel()
        local quest = getQuestData(lv)
        if not quest then
            local nearMob = findMob("", true)
            if nearMob then
                setStatus(banner .. " • Đang đánh " .. tostring(nearMob.Name))
                engageTarget(nearMob, nearMob.Name, "Sword")
            end
            return
        end

        QuestTracker.TrackCombatProgress(quest)
        local expectedSig = questSignature(quest)
        if hasActiveQuest() and acceptedQuestSignature ~= nil and acceptedQuestSignature ~= expectedSig then
            clearFarmTarget()
            abandonQuest()
            acceptedQuestSignature = nil
            task.wait(0.25)
            return
        end
        if not hasActiveQuest() then
            setStatus(banner .. " • Đang nhận NV " .. tostring(quest.MobName) .. "...")
            if not startQuest(quest) then return end
        end

        local isSub = (quest.Travel == "Submerged")
        if isSub then
            local ch = Player.Character
            local rp = ch and ch:FindFirstChild("HumanoidRootPart")
            if rp and rp.Position.Y > -1000 then
                ensureQuestArea(quest)
                return
            end
        end

        local liveNpcAnchor = WorldResolver.LastQuestNpcPos or quest.QuestNpc
        local liveMobPos = WorldResolver.GetLiveMobAnchor(quest.MobName, quest.MobPosition, isSub, quest.Island, liveNpcAnchor) or quest.MobPosition
        local targetMob = findMob(quest.MobName, false, liveMobPos) or findMob(quest.MobName, false)
        if targetMob then
            swordCampEmptySince = 0
            setStatus(banner .. " • Đang đánh " .. tostring(targetMob.Name) .. QuestTracker.GetProgressText())
            engageTarget(targetMob, targetMob.Name, "Sword")
            return
        end

        clearFarmTarget()
        if not ensureQuestArea(quest) then return end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local waitLift = math.max(10, tonumber(_G.FarmHeight) or 16)
        local clusters = WorldResolver.GetMobSpawnClusters(quest.MobName, isSub, liveNpcAnchor)
        if #clusters >= 2 then
            local now = os.clock()
            if swordCampEmptySince == 0 then swordCampEmptySince = now end
            if (now - swordCampEmptySince) >= 0.45 and (now - swordLastCampSwitchAt) >= 1.5 then
                for step = 1, #clusters do
                    local idx = ((swordCampIdx + step - 1) % #clusters) + 1
                    local cand = clusters[idx]
                    if Vector3.new(hrp.Position.X - cand.X, 0, hrp.Position.Z - cand.Z).Magnitude >= 95 then
                        swordCampIdx = idx
                        swordLastCampSwitchAt = now
                        swordCampEmptySince = 0
                        local safeCamp = WorldResolver.EnsureSafeAboveWater(cand, isSub, waitLift)
                        toTarget(CFrame.new(safeCamp), function()
                            return (not _G.AutoSwordQuest) or (findMob(quest.MobName, false) ~= nil)
                        end)
                        return
                    end
                end
            end
        end

        local safeWait = WorldResolver.EnsureSafeAboveWater(liveMobPos, isSub, waitLift)
        if (hrp.Position - safeWait).Magnitude > 30 then
            toTarget(CFrame.new(safeWait), function()
                return (not _G.AutoSwordQuest) or (findMob(quest.MobName, false, liveMobPos) ~= nil)
            end)
        else
            holdWaitHover(safeWait)
        end
    end

    local function ensureSeaForSword(targetSea, reason)
        local lv = getPlayerLevel()
        if targetSea == 2 and lv < 700 then
            grindWithSwordStep(nil, string.format("Cần Lv.700 sang Biển 2 (%s • hiện Lv.%d)", reason, lv))
            return false
        elseif targetSea == 3 and lv < 1500 then
            grindWithSwordStep(nil, string.format("Cần Lv.1500 sang Biển 3 (%s • hiện Lv.%d)", reason, lv))
            return false
        end
        if WorldSea == targetSea then return true end
        setStatus(string.format("🌊 Đang chuyển sang Biển %d để %s...", targetSea, reason), "sea_" .. tostring(targetSea))
        if (os.clock() - lastSeaTravelAt) >= 12 then
            lastSeaTravelAt = os.clock()
            saveTeleportState()
            local cmd = (targetSea == 1 and "TravelMain") or (targetSea == 2 and "TravelDressrosa") or "TravelZou"
            safeCommF(cmd)
        end
        return false
    end

    local function maybeHopForBoss(reasonMsg)
        if not _G.AutoSwordHopBoss then return false end
        local now = os.clock()
        if (now - lastHopAt) < 40 then return false end
        lastHopAt = now
        setStatus("🔄 " .. reasonMsg .. " — Đang đổi server tìm lại...", "hop_" .. tostring(math.floor(now)))
        saveTeleportState()
        serverHop(true, _G.LowServerMaxPlayers)
        return true
    end

    -- ====== 1. YAMA (30 Elite Hunter + Thác Hydra) ======
    local ELITE_CAT_FALLBACK_POS = Vector3.new(-5419.0, 314.0, -2801.0)
    local ELITE_PATROL_ISLANDS = {
        { Name = "Floating Turtle", Pos = Vector3.new(-12548, 337, -7481), Portal = Vector3.new(-12463, 374, -7549), AltPos = Vector3.new(-10900, 332, -8700) },
        { Name = "Hydra Island",    Pos = Vector3.new(5300, 610, -450),    Portal = Vector3.new(5749, 612, -276),    AltPos = Vector3.new(5560, 610, 260) },
        { Name = "Great Tree",      Pos = Vector3.new(2350, 72, -6450),    AltPos = Vector3.new(2850, 72, -7200) },
        { Name = "Port Town",       Pos = Vector3.new(-290, 44, 5368),     AltPos = Vector3.new(-600, 44, 5850) },
    }
    local lastEliteCatTalkAt = 0
    local elitePatrolIdx = 1
    local eliteHintIslandName = nil

    local function getEliteProgressCount(force)
        local now = os.clock()
        if (not force) and (now - lastEliteCheckAt) < 8.0 then
            return eliteCountCache
        end
        lastEliteCheckAt = now
        local ok, res = safeCommF("EliteHunter", "Progress")
        if ok and type(res) == "string" then
            local num = tonumber(res:match("(%d+)"))
            if num then eliteCountCache = num end
        elseif ok and type(res) == "number" then
            eliteCountCache = math.floor(res)
        end
        return eliteCountCache
    end

    local function hasEliteHunterQuestOnHud()
        local qText = string.lower(tostring(getActiveQuestText() or ""))
        if qText == "" then return false, nil end
        for _, name in ipairs(ELITE_BOSSES) do
            if qText:find(string.lower(name), 1, true) then
                return true, name
            end
        end
        if qText:find("elite", 1, true) or qText:find("tinh nhuệ", 1, true)
            or qText:find("tinh nhue", 1, true) or qText:find("tinh anh", 1, true) then
            return true, nil
        end
        return false, nil
    end

    local function getModelWorldPosSafe(model)
        if not model then return nil end
        local p = model:FindFirstChild("HumanoidRootPart")
            or model:FindFirstChild("UpperTorso")
            or model:FindFirstChild("Torso")
            or model:FindFirstChild("Head")
            or (model:IsA("Model") and model.PrimaryPart)
            or model:FindFirstChildWhichIsA("BasePart")
        if p and p.Position and p.Position.Magnitude > 50 then
            return p.Position
        end
        local okP, cf = pcall(function() return model:GetPivot() end)
        if okP and cf and cf.Position and cf.Position.Magnitude > 50 then
            return cf.Position
        end
        return nil
    end

    local function parseEliteIslandHint(rawText)
        if type(rawText) ~= "string" or rawText == "" then return nil end
        local low = string.lower(rawText)
        if low:find("turtle", 1, true) or low:find("rùa", 1, true) then return "Floating Turtle" end
        if low:find("hydra", 1, true) then return "Hydra Island" end
        if low:find("great tree", 1, true) or low:find("đại thụ", 1, true) or low:find("cây lớn", 1, true) then return "Great Tree" end
        if low:find("port town", 1, true) or low:find("thị trấn cảng", 1, true) or low:find("cảng", 1, true) then return "Port Town" end
        return nil
    end

    local function findEliteCatNpc()
        local roots = { workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }
        for _, root in ipairs(roots) do
            if root then
                for _, npc in ipairs(root:GetChildren()) do
                    local ln = string.lower(npc.Name)
                    if ln:find("elite hunter", 1, true) or ln:find("thợ săn tinh nhuệ", 1, true) then
                        local part = npc:FindFirstChild("HumanoidRootPart")
                            or npc:FindFirstChild("Head")
                            or (npc:IsA("Model") and npc.PrimaryPart)
                            or npc:FindFirstChildWhichIsA("BasePart")
                        if part then return npc, part end
                    end
                end
            end
        end
        return nil, nil
    end

    local function acceptEliteQuestFromCatNpc(progress)
        -- Bước 1: Nếu đang mang nhiệm vụ thường khác (VD: Grand Devotee / Tín đồ vĩ đại) -> HỦY NV cũ trước!
        local curQText = getActiveQuestText()
        if curQText ~= "" or hasClassicQuestGuiVisible() then
            local isEliteQ = hasEliteHunterQuestOnHud()
            if isEliteQ then return true end
            setStatus(string.format("🐱 Yama (%d/30 Elite) • Đang hủy nhiệm vụ cũ để nhận NV Mèo Thợ Săn Tinh Nhuệ...", progress))
            abandonQuest()
            acceptedQuestSignature = nil
            task.wait(0.35)
        end

        -- Bước 2: Bay thẳng tới chỗ con Mèo (Elite Hunter — Castle on the Sea) trước khi nhận nhiệm vụ!
        local catNpc, catPart = findEliteCatNpc()
        local catPos = (catPart and catPart.Position) or ELITE_CAT_FALLBACK_POS
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end

        if (hrp.Position - catPos).Magnitude > 18 then
            setStatus(string.format("🐱 Yama (%d/30 Elite) • Đang bay tới Mèo Thợ Săn Tinh Nhuệ (Castle on the Sea) nhận nhiệm vụ...", progress), "yama_cat_npc")
            if (hrp.Position - catPos).Magnitude > 2600 then
                safeCommF("requestEntrance", Vector3.new(-5075.509, 314.515, -3150.022))
                task.wait(0.6)
            end
            toTarget(CFrame.new(catPos + Vector3.new(0, 2.5, 4.0)))
            return false
        end

        stopFarmMovement()
        local now = os.clock()
        if (now - lastEliteCatTalkAt) < 2.2 then
            return hasEliteHunterQuestOnHud()
        end
        lastEliteCatTalkAt = now

        -- Bước 3: Gọi remote EliteHunter + đọc tên đảo gợi ý (nếu có) + tương tác thoại với con Mèo
        setStatus(string.format("🐱 Yama (%d/30 Elite) • Đang nói chuyện với Mèo Thợ Săn Tinh Nhuệ nhận nhiệm vụ Boss...", progress))
        local _, catReply = safeCommF("EliteHunter")
        local hint = parseEliteIslandHint(catReply)
        if hint then eliteHintIslandName = hint end
        task.wait(0.4)
        if hasEliteHunterQuestOnHud() then
            return true
        end

        catNpc, catPart = findEliteCatNpc()
        if catNpc then triggerPromptOrClick(catNpc) end
        local fireSig = getgenv and getgenv().firesignal
        local gc = getconnections or (getgenv and getgenv().getconnections)
        local pgui = Player:FindFirstChildOfClass("PlayerGui")
        local mainG = pgui and pgui:FindFirstChild("Main")
        local dlg = mainG and mainG:FindFirstChild("Dialogue")
        if dlg and dlg.Visible then
            -- Đọc dòng thoại xem Mèo báo Boss đang ở đảo nào (Port Town / Hydra / Great Tree / Floating Turtle)
            for _, d in ipairs(dlg:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible then
                    local h = parseEliteIslandHint(d.Text)
                    if h then eliteHintIslandName = h end
                end
            end
            local kws = { "yeah", "yes", "sure", "accept", "ok", "có", "đồng ý", "chấp nhận", "nhận" }
            for _ = 1, 3 do
                if not dlg.Visible then break end
                local clicked = false
                for _, optName in ipairs({ "Option1", "Option2" }) do
                    local btn = dlg:FindFirstChild(optName) or dlg:FindFirstChild(optName, true)
                    if btn and btn:IsA("GuiButton") and btn.Visible then
                        local bt = string.lower(tostring(btn.Text or ""))
                        local okKw = (optName == "Option1")
                        for _, w in ipairs(kws) do
                            if bt:find(w, 1, true) then okKw = true; break end
                        end
                        if okKw then
                            if type(gc) == "function" then
                                for _, sigName in ipairs({ "Activated", "MouseButton1Click" }) do
                                    local sig = btn[sigName]
                                    if sig then
                                        for _, cn in ipairs(gc(sig)) do
                                            if cn and type(cn.Fire) == "function" then pcall(function() cn:Fire() end) end
                                        end
                                    end
                                end
                            elseif type(fireSig) == "function" then
                                pcall(fireSig, btn.Activated)
                                pcall(fireSig, btn.MouseButton1Click)
                            end
                            clicked = true
                            break
                        end
                    end
                end
                if not clicked then break end
                task.wait(0.25)
            end
        end
        task.wait(0.35)
        return hasEliteHunterQuestOnHud()
    end

    local function runYamaStep()
        if getOwnedSwordInfo("Yama", false) then return true end
        if not ensureSeaForSword(3, "lấy kiếm Yama") then return false end

        local progress = getEliteProgressCount(false)
        if progress < 30 then
            -- BẮT BUỘC: Luôn tới chỗ con Mèo (Thợ săn tinh nhuệ) nhận xong nhiệm vụ Boss Elite trên bảng NV rồi MỚI bay đi đánh!
            local hasEliteQ, assignedBossName = hasEliteHunterQuestOnHud()
            if not hasEliteQ then
                eliteHintIslandName = nil
                local gotQuest = acceptEliteQuestFromCatNpc(progress)
                if not gotQuest then
                    local anyBoss = findEntityInWorld(ELITE_BOSSES)
                    if not anyBoss then
                        clearFarmTarget()
                        setStatus(string.format("🐱 Yama (%d/30 Elite) • Chưa có Boss Elite mới (đứng chờ tại Mèo Thợ Săn Tinh Nhuệ)...", progress))
                        maybeHopForBoss("Chưa có Boss Elite tại Mèo Thợ Săn Tinh Nhuệ")
                    end
                    return false
                end
                hasEliteQ, assignedBossName = hasEliteHunterQuestOnHud()
            end

            local searchList = assignedBossName and { assignedBossName } or ELITE_BOSSES
            local eliteBoss, inRS = findEntityInWorld(searchList)
            if not eliteBoss and assignedBossName then
                eliteBoss, inRS = findEntityInWorld(ELITE_BOSSES)
            end

            -- 1. Boss đã stream vào workspace.Enemies -> đánh thẳng ngay lập tức!
            if eliteBoss and not inRS then
                setStatus(string.format("🗡️ Yama (%d/30 Elite) • Đang đánh %s", progress, eliteBoss.Name))
                engageTarget(eliteBoss, eliteBoss.Name, _G.SelectWeapon)
                return false
            end

            -- 2. Boss đang ở ReplicatedStorage (chưa stream vào vùng nhân vật) -> đọc tọa độ thực (HRP/Pivot) và bay tới đảo đó!
            if eliteBoss and inRS then
                local bossPos = getModelWorldPosSafe(eliteBoss)
                if bossPos and (bossPos - ELITE_CAT_FALLBACK_POS).Magnitude > 120 then
                    setStatus(string.format("🗡️ Yama (%d/30 Elite) • Đang bay tới vị trí %s...", progress, eliteBoss.Name))
                    toTarget(CFrame.new(bossPos + Vector3.new(0, 18, 0)), function()
                        local live, stillRS = findEntityInWorld(searchList)
                        return (not _G.AutoSwordQuest) or (live ~= nil and not stillRS)
                    end)
                    return false
                end
            end

            -- 3. Kiểm tra la bàn nhiệm vụ của game (Compass Quest Marker) nếu đang chỉ vị trí Boss!
            local compassPos = WorldResolver and WorldResolver.GetCompassQuestTargetPos and WorldResolver.GetCompassQuestTargetPos(nil) or nil
            if compassPos and (compassPos - ELITE_CAT_FALLBACK_POS).Magnitude > 150 then
                setStatus(string.format("🧭 Yama (%d/30 Elite) • Đang bay theo dấu nhiệm vụ tìm %s...", progress, tostring(assignedBossName or "Boss Elite")))
                toTarget(CFrame.new(compassPos + Vector3.new(0, 22, 0)), function()
                    local live, stillRS = findEntityInWorld(searchList)
                    return (not _G.AutoSwordQuest) or (live ~= nil and not stillRS)
                end)
                return false
            end

            -- 4. StreamingEnabled ẩn hoàn toàn Boss ở xa -> TỰ ĐỘNG tuần tra đúng 4 đảo spawn Boss Elite (ưu tiên đảo con Mèo vừa gợi ý), vừa chạm tầm stream là đánh ngay!
            local island = nil
            if eliteHintIslandName then
                for _, isl in ipairs(ELITE_PATROL_ISLANDS) do
                    if isl.Name == eliteHintIslandName then
                        island = isl
                        break
                    end
                end
            end
            if not island then
                island = ELITE_PATROL_ISLANDS[elitePatrolIdx]
            end

            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and island then
                setStatus(string.format("🔍 Yama (%d/30 Elite) • Đã nhận NV %s -> Đang rà đảo %s...", progress, tostring(assignedBossName or "Boss Elite"), island.Name))
                if island.Portal and (hrp.Position - island.Pos).Magnitude > 2800 then
                    safeCommF("requestEntrance", island.Portal)
                    task.wait(0.65)
                end
                local stopIfFound = function()
                    local live, stillRS = findEntityInWorld(searchList)
                    return (not _G.AutoSwordQuest) or (live ~= nil and not stillRS)
                end
                toTarget(CFrame.new(island.Pos + Vector3.new(0, 24, 0)), stopIfFound)
                local live1, rs1 = findEntityInWorld(searchList)
                if live1 and not rs1 then return false end
                if island.AltPos then
                    toTarget(CFrame.new(island.AltPos + Vector3.new(0, 24, 0)), stopIfFound)
                end
                if eliteHintIslandName == island.Name then
                    eliteHintIslandName = nil
                end
                elitePatrolIdx = (elitePatrolIdx % #ELITE_PATROL_ISLANDS) + 1
                getEliteProgressCount(true)
            end
            return false
        end

        -- Đủ >= 30 Elite: vào phòng bí mật sau thác nước Hydra Island dọn Ghost & rút Yama
        local roomPos = Vector3.new(5230, 6, 1110)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - roomPos).Magnitude > 140 then
            setStatus("🗡️ Yama (30/30 Elite) • Đang bay tới phòng thác nước Hydra Island...", "yama_room")
            if (hrp.Position - roomPos).Magnitude > 2600 then
                safeCommF("requestEntrance", Vector3.new(5749, 612, -276))
                task.wait(0.6)
            end
            toTarget(CFrame.new(roomPos))
            return false
        end

        local ghostMob = findEntityInWorld({ "Ghost" })
        if ghostMob and ghostMob.Parent == workspace:FindFirstChild("Enemies") then
            local gRoot = ghostMob:FindFirstChild("HumanoidRootPart")
            if gRoot and (gRoot.Position - roomPos).Magnitude <= 140 then
                setStatus("🗡️ Yama • Đang dọn Ghost canh phòng kiếm...")
                engageTarget(ghostMob, ghostMob.Name, _G.SelectWeapon)
                return false
            end
        end

        local mapFolder = workspace:FindFirstChild("Map")
        local waterfall = mapFolder and mapFolder:FindFirstChild("Waterfall")
        local katanaBox = waterfall and waterfall:FindFirstChild("SealedKatanaHitbox")
        setStatus("🗡️ Yama • Đang rút kiếm Yama tại Thác nước Hydra...", "yama_pull")
        touchPartWithCharacter(katanaBox, Vector3.new(5230, 8, 1115), nil)
        if katanaBox then
            for _ = 1, 4 do
                triggerPromptOrClick(katanaBox)
                task.wait(0.2)
            end
        end
        if getOwnedSwordInfo("Yama", true) then
            setStatus("🗡️ Đã lấy thành công kiếm Yama!", "yama_done")
            return true
        end
        return false
    end

    -- ====== 2. TUSHITA (5 Đuốc Thánh + Longma) & BỘ KIỂM TRA CỬA PHÒNG BOSS ĐÃ MỞ CHƯA ======
    RuntimeEnv.HAOTOOL_LOCKED_BOSSES = RuntimeEnv.HAOTOOL_LOCKED_BOSSES or {}
    local tushitaDoorCache = nil
    local tushitaDoorCheckedAt = -math.huge
    local flamingoCache = nil
    local flamingoCheckedAt = -math.huge
    local saberRelicCache = nil
    local saberRelicCheckedAt = -math.huge
    local iceKeyCache = nil
    local iceKeyCheckedAt = -math.huge
    local longmaEngageAt = 0
    local longmaStartHp = nil

    local BOSS_LOCK_NOTIF_KEYWORDS = {
        "not unlocked", "haven't unlocked", "have not unlocked", "locked",
        "chưa mở", "chua mo", "chưa được mở", "chua duoc mo",
        "cannot attack", "không thể tấn công", "khong the tan cong",
        "can't damage", "không thể gây sát thương", "must unlock",
    }

    local function hasRecentBossLockedNotification()
        local pgui = Player:FindFirstChildOfClass("PlayerGui")
        local notif = pgui and pgui:FindFirstChild("Notifications")
        if not notif then return false end
        for _, desc in ipairs(notif:GetDescendants()) do
            if desc:IsA("TextLabel") and desc.Visible then
                local txt = tostring(desc.Text or "")
                if #txt >= 4 then
                    local low = string.lower(txt)
                    for i = 1, #BOSS_LOCK_NOTIF_KEYWORDS do
                        if low:find(BOSS_LOCK_NOTIF_KEYWORDS[i], 1, true) then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end
    RuntimeEnv.HAOTOOL_HAS_BOSS_LOCK_NOTIF_FN = hasRecentBossLockedNotification

    local function isTushitaPhysicalDoorClosed()
        local mapFolder = workspace:FindFirstChild("Map")
        local turtle = mapFolder and mapFolder:FindFirstChild("Turtle")
        if not turtle then return false end
        local doorCenter = Vector3.new(-10239, 336, -9385)
        for _, desc in ipairs(turtle:GetDescendants()) do
            if desc:IsA("BasePart") and desc.CanCollide == true and desc.Transparency < 0.75 then
                local ln = string.lower(desc.Name)
                if (ln:find("door", 1, true) or ln:find("gate", 1, true) or ln:find("tushita", 1, true) or ln:find("wall", 1, true))
                    and desc.Size.Magnitude >= 8
                    and (desc.Position - doorCenter).Magnitude <= 140 then
                    return true
                end
            end
        end
        return false
    end

    local function checkTushitaDoorUnlocked(force)
        if getPlayerLevel() < 2000 then
            return false, "Cần đạt Cấp 2000+ để mở cửa phòng Boss Longma (Tushita)."
        end
        if getOwnedSwordInfo("Tushita", false) ~= nil then
            RuntimeEnv.HAOTOOL_LOCKED_BOSSES["longma"] = nil
            tushitaDoorCache = true
            return true, nil
        end
        if RuntimeEnv.HAOTOOL_LOCKED_BOSSES["longma"] == true and not force then
            return false, "Phòng Boss Longma đang khóa — cần thắp đủ 5 Đuốc Thánh (Holy Torch khi có rip_indra)."
        end
        local now = os.clock()
        if (not force) and tushitaDoorCache ~= nil and (now - tushitaDoorCheckedAt) < 12 then
            return tushitaDoorCache, (tushitaDoorCache == false and "Phòng Boss Longma chưa mở khóa (chưa thắp 5 Đuốc Thánh Tushita)." or nil)
        end
        tushitaDoorCheckedAt = now

        local okT, resT = safeCommF("TushitaProgress", "Torch")
        if (not okT) or resT == nil then
            okT, resT = safeCommF("TushitaProgress")
        end
        if okT and resT ~= nil then
            if type(resT) == "table" then
                if resT.OpenedDoor == true or resT.Door == true or resT.Completed == true or resT.KilledLongma == true or resT.Longma == true then
                    tushitaDoorCache = true
                    RuntimeEnv.HAOTOOL_LOCKED_BOSSES["longma"] = nil
                    return true, nil
                end
                if type(resT.Torches) == "table" then
                    local lit = 0
                    for i = 1, 5 do
                        local v = resT.Torches[i] or resT.Torches[tostring(i)] or resT.Torches["Torch" .. tostring(i)]
                        if v == true or v == 1 then lit = lit + 1 end
                    end
                    if lit >= 5 then
                        tushitaDoorCache = true
                        RuntimeEnv.HAOTOOL_LOCKED_BOSSES["longma"] = nil
                        return true, nil
                    end
                    tushitaDoorCache = false
                    return false, string.format("Chưa mở phòng Longma (mới thắp %d/5 Đuốc Thánh Tushita).", lit)
                end
                if resT.OpenedDoor == false or resT.Door == false then
                    tushitaDoorCache = false
                    return false, "Phòng Boss Longma chưa mở khóa (chưa thắp đủ 5 Đuốc Thánh Tushita)."
                end
            elseif resT == 1 or resT == true then
                tushitaDoorCache = true
                RuntimeEnv.HAOTOOL_LOCKED_BOSSES["longma"] = nil
                return true, nil
            elseif resT == 0 or resT == false then
                tushitaDoorCache = false
                return false, "Phòng Boss Longma chưa mở khóa (chưa thắp đủ 5 Đuốc Thánh Tushita)."
            end
        end

        if isTushitaPhysicalDoorClosed() then
            tushitaDoorCache = false
            return false, "Cửa đá phòng Boss Longma vẫn đang đóng (chưa thắp 5 Đuốc Thánh Tushita)."
        end

        tushitaDoorCache = "unknown"
        return "unknown", nil
    end

    local function markBossLockState(bossName, isUnlocked)
        local low = string.lower(tostring(bossName or ""))
        if low == "" then return end
        if low:find("longma", 1, true) then low = "longma"
        elseif low:find("don swan", 1, true) then low = "don swan"
        elseif low:find("saber expert", 1, true) then low = "saber expert"
        elseif low:find("beautiful pirate", 1, true) then low = "beautiful pirate"
        end
        if isUnlocked == true then
            RuntimeEnv.HAOTOOL_LOCKED_BOSSES[low] = nil
            if low == "longma" then
                tushitaDoorCache = true
                tushitaDoorCheckedAt = os.clock()
            end
        else
            RuntimeEnv.HAOTOOL_LOCKED_BOSSES[low] = true
            if low == "longma" then
                tushitaDoorCache = false
                tushitaDoorCheckedAt = os.clock()
            end
        end
    end
    RuntimeEnv.HAOTOOL_MARK_BOSS_LOCK_STATE = markBossLockState

    local function isBossUnlockedForPlayer(bossName, strictConfirmedOnly)
        local low = string.lower(tostring(bossName or ""))
        if low == "" then return true, nil end
        if RuntimeEnv.HAOTOOL_LOCKED_BOSSES[low] == true then
            return false, "Phòng Boss " .. tostring(bossName) .. " chưa mở khóa hoặc miễn nhiễm sát thương."
        end

        if low:find("longma", 1, true) then
            local st, reason = checkTushitaDoorUnlocked(false)
            if st == true then return true, nil end
            if st == false then return false, reason end
            if strictConfirmedOnly == true then
                return false, "Chưa xác nhận mở cửa 5 Đuốc Thánh Tushita (bỏ qua Longma để không bị kẹt phòng khóa)."
            end
            return true, nil
        end

        if low:find("don swan", 1, true) then
            local now = os.clock()
            if flamingoCache == nil or (now - flamingoCheckedAt) >= 15 then
                flamingoCheckedAt = now
                local okU, resU = safeCommF("GetUnlockables")
                if okU and type(resU) == "table" then
                    flamingoCache = (resU.FlamingoAccess == true)
                end
            end
            if flamingoCache ~= true then
                return false, "Chưa đưa Trái ≥ 1M Beli cho Trevor (Mansion) để mở phòng Don Swan."
            end
            return true, nil
        end

        if low:find("beautiful pirate", 1, true) then
            if getPlayerLevel() < 1950 then
                return false, "Cần đạt Cấp 1950+ để vào lãnh địa Beautiful Pirate."
            end
            return true, nil
        end

        if low:find("saber expert", 1, true) then
            if getPlayerLevel() < 200 then
                return false, "Cần Cấp 200+ & hoàn thành Saber Puzzle để đánh Saber Expert."
            end
            local now = os.clock()
            if saberRelicCache == nil or (now - saberRelicCheckedAt) >= 15 then
                saberRelicCheckedAt = now
                local okP, resP = safeCommF("ProQuestProgress")
                if okP and type(resP) == "table" then
                    saberRelicCache = (resP.UsedRelic == true)
                end
            end
            if saberRelicCache == false then
                return false, "Chưa mở cửa phòng Shanks bằng Relic (Saber Puzzle)."
            end
            return true, nil
        end

        if WorldSea == 1 and low:find("ice admiral", 1, true) and not low:find("awakened", 1, true) then
            if getPlayerLevel() < 700 then
                return false, "Cần Cấp 700+ & Chìa khóa Detective mở cửa hang Ice Admiral."
            end
            local now = os.clock()
            if iceKeyCache == nil or (now - iceKeyCheckedAt) >= 15 then
                iceKeyCheckedAt = now
                local okD, resD = safeCommF("DressrosaQuestProgress")
                if okD and type(resD) == "table" then
                    iceKeyCache = (resD.UsedKey == true)
                end
            end
            if iceKeyCache == false then
                return false, "Chưa dùng Chìa khóa Detective mở cửa hang Ice Admiral."
            end
            return true, nil
        end

        return true, nil
    end
    RuntimeEnv.HAOTOOL_IS_BOSS_UNLOCKED_FN = isBossUnlockedForPlayer

    local function findTushitaTorchPart(idx)
        local mapFolder = workspace:FindFirstChild("Map")
        local turtle = mapFolder and mapFolder:FindFirstChild("Turtle")
        local torches = turtle and turtle:FindFirstChild("QuestTorches")
        local tObj = torches and torches:FindFirstChild("Torch" .. tostring(idx))
        if tObj then
            if tObj:IsA("BasePart") then return tObj end
            return tObj:FindFirstChildWhichIsA("BasePart", true)
        end
        return nil
    end

    local function runTushitaStep()
        if getOwnedSwordInfo("Tushita", false) then return true end
        if not ensureSeaForSword(3, "lấy kiếm Tushita") then return false end

        local holyTorch = findToolByKeywords({ "holy torch", "đuốc thánh", "duoc thanh" })
        if holyTorch then
            for i = 1, 5 do
                local tPart = findTushitaTorchPart(i)
                local alreadyLit = false
                if tPart then
                    local f = tPart:FindFirstChild("Particles") or tPart:FindFirstChildWhichIsA("Fire", true) or tPart:FindFirstChildWhichIsA("PointLight", true)
                    if f and ((f:IsA("ParticleEmitter") and f.Enabled) or (f:IsA("Fire") and f.Enabled) or (f:IsA("PointLight") and f.Enabled)) then
                        alreadyLit = true
                    end
                end
                if not alreadyLit then
                    setStatus(string.format("✨ Tushita • Đang thắp Đuốc Thánh %d/5 trên Floating Turtle...", i), "tushita_torch_" .. tostring(i))
                    touchPartWithCharacter(tPart, TUSHITA_TORCH_FALLBACKS[i], holyTorch)
                    return false
                end
            end
            markBossLockState("Longma", true)
        end

        -- CHỈ bay vào đánh Boss Longma khi đã xác nhận mở cửa 5 Đuốc Thánh (TUYỆT ĐỐI không xuyên tường vào phòng khóa rồi đứng im!)
        local doorState, lockReason = checkTushitaDoorUnlocked(false)
        if doorState ~= false then
            local longma, inRS = findEntityInWorld({ "Longma" })
            if longma then
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local canTryLongma = (doorState == true)
                    or (hrp ~= nil and (hrp.Position - Vector3.new(-10239, 332, -9450)).Magnitude <= 260)
                if canTryLongma then
                    setStatus("✨ Tushita • Đang đánh Boss Longma lấy kiếm Tushita!", "tushita_longma")
                    if inRS then
                        longmaEngageAt = 0
                        longmaStartHp = nil
                        toTarget(CFrame.new(-10239, 332, -9450))
                    else
                        local lHum = longma:FindFirstChildOfClass("Humanoid")
                        local lRoot = longma:FindFirstChild("HumanoidRootPart")
                        local now = os.clock()
                        if hrp and lRoot and lHum and lHum.Health > 0 and (hrp.Position - lRoot.Position).Magnitude <= 42 then
                            if longmaEngageAt == 0 then
                                longmaEngageAt = now
                                longmaStartHp = lHum.Health
                            elseif longmaStartHp and lHum.Health < longmaStartHp - 1 then
                                markBossLockState("Longma", true)
                                longmaStartHp = lHum.Health
                                longmaEngageAt = now
                            else
                                local zeroSec = now - longmaEngageAt
                                local lockMsg = hasRecentBossLockedNotification()
                                if (lockMsg and zeroSec >= 1.5) or zeroSec >= 5.5 then
                                    -- Đánh sát 5.5s mà Longma không tụt 1 máu nào -> cửa 5 Đuốc Thánh chưa mở! Thoát hang ngay!
                                    markBossLockState("Longma", false)
                                    longmaEngageAt = 0
                                    longmaStartHp = nil
                                    clearFarmTarget()
                                    notify("🔒 Phòng Longma chưa mở khóa!", "Chưa thắp đủ 5 Đuốc Thánh (Holy Torch khi có rip_indra) nên không thể đánh Longma — đang tự rút ra chờ rip_indra!", 8)
                                    toTarget(CFrame.new(-5074, 315, -3150))
                                    return false
                                end
                            end
                        end
                        engageTarget(longma, longma.Name, _G.SelectWeapon)
                    end
                    return false
                end
            end
        end

        longmaEngageAt = 0
        longmaStartHp = nil

        local indra = findEntityInWorld({ "rip_indra" })
        if indra then
            setStatus("✨ Tushita • Phát hiện rip_indra! Đang bay qua cổng bí mật sau thác nước Hydra lấy Holy Torch...", "tushita_portal")
            local portalPos = Vector3.new(5714, 38, 250)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - portalPos).Magnitude > 2600 then
                safeCommF("requestEntrance", Vector3.new(5749, 612, -276))
                task.wait(0.6)
            end
            toTarget(CFrame.new(portalPos))
            return false
        end

        clearFarmTarget()
        setStatus(doorState == false
            and ("✨ Tushita • " .. tostring(lockReason or "Phòng Longma đang khóa") .. " → Đang chờ Boss rip_indra để lấy Holy Torch...")
            or "✨ Tushita • Đang chờ Boss rip_indra xuất hiện (để mở cổng thác nước Hydra) hoặc Boss Longma...")
        if not maybeHopForBoss("Chưa có rip_indra cho NV Tushita") then
            local waitPos = Vector3.new(-5074, 315, -3150)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - waitPos).Magnitude > 60 then
                toTarget(CFrame.new(waitPos))
            else
                holdWaitHover(waitPos)
            end
        end
        return false
    end

    -- ====== 3. RENGOKU (Biển 2 — Hidden Key -> Rương bí mật Ice Castle) ======
    local function runRengokuStep()
        if getOwnedSwordInfo("Rengoku", false) then return true end
        if not ensureSeaForSword(2, "lấy kiếm Rengoku") then return false end

        local hiddenKey = findToolByKeywords({ "hidden key", "chìa khóa ẩn", "chia khoa an" })
        if hiddenKey then
            setStatus("🔥 Rengoku • Đã có Hidden Key! Đang bay mở rương bí mật sau sảnh Ice Castle...", "rengoku_chest")
            touchPartWithCharacter(nil, Vector3.new(6571, 299, -6967), hiddenKey)
            if getOwnedSwordInfo("Rengoku", true) then
                setStatus("🔥 Đã mở rương và lấy thành công kiếm Rengoku!", "rengoku_done")
                return true
            end
            return false
        end

        local boss, inRS = findEntityInWorld({ "Awakened Ice Admiral" })
        if boss then
            setStatus("🔥 Rengoku • Đang đánh Awakened Ice Admiral săn Hidden Key...")
            if inRS then
                toTarget(CFrame.new(6407, 340, -6891))
            else
                engageTarget(boss, boss.Name, _G.SelectWeapon)
            end
            return false
        end

        -- Nếu không bật đổi server thì đánh quái Ice Castle (Arctic Warrior / Snow Lurker) cũng có tỉ lệ rớt Hidden Key
        if not maybeHopForBoss("Chưa có Awakened Ice Admiral cho NV Rengoku") then
            local mob = findEntityInWorld({ "Arctic Warrior", "Snow Lurker" })
            if mob and mob.Parent == workspace:FindFirstChild("Enemies") then
                setStatus("🔥 Rengoku • Đang farm quái Ice Castle chờ Ice Admiral & săn Hidden Key...")
                engageTarget(mob, mob.Name, _G.SelectWeapon)
            else
                toTarget(CFrame.new(6407, 340, -6891))
            end
        end
        return false
    end

    -- ====== 4. TRUE TRIPLE KATANA (Tam Kiếm — Shisui + Saddi + Wando 300 Mastery + Mysterious Man) ======
    local function runTtkStep()
        if getOwnedSwordInfo("True Triple Katana", false) then return true end
        if not ensureSeaForSword(2, "lấy Tam Kiếm True Triple Katana") then return false end

        local needSwords = { "Shisui", "Saddi", "Wando" }
        local missing = {}
        local needMas = nil
        for _, sw in ipairs(needSwords) do
            local info = getOwnedSwordInfo(sw, false)
            if not info then
                table.insert(missing, sw)
            elseif (info.Mastery or 0) < 300 and not needMas then
                needMas = { Name = sw, Mastery = info.Mastery or 0 }
            end
        end

        if #missing > 0 then
            local beli = getPlayerBeli()
            if beli < 2000000 then
                grindWithSwordStep(nil, string.format("⚔️ TTK • Cần 2,000,000 Beli mua %s (hiện %d)", missing[1], beli))
                return false
            end

            local now = os.clock()
            if (now - lastDealerProbeAt) >= 4.0 then
                lastDealerProbeAt = now
                local _, s1 = safeCommF("LegendarySwordDealer", "1")
                if type(s1) == "string" then
                    local low = string.lower(s1)
                    for _, sw in ipairs(missing) do
                        if low:find(string.lower(sw), 1, true) then
                            setStatus("⚔️ TTK • Phát hiện Legendary Sword Dealer bán " .. sw .. "! Đang mua ngay...", "ttk_buy_" .. sw)
                            safeCommF("LegendarySwordDealer", "2")
                            task.wait(0.35)
                            refreshSwordInventory(true)
                            return false
                        end
                    end
                end
            end

            -- Kiểm tra NPC Legendary Sword Dealer trực tiếp tại các điểm spawn Biển 2
            local foundNpcPart = nil
            local npcsFolder = workspace:FindFirstChild("NPCs")
            if npcsFolder then
                for _, npc in ipairs(npcsFolder:GetChildren()) do
                    if string.lower(npc.Name):find("legendary sword dealer", 1, true) then
                        foundNpcPart = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart", true)
                        break
                    end
                end
            end
            if foundNpcPart then
                setStatus("⚔️ TTK • Đang bay tới Legendary Sword Dealer mua " .. table.concat(missing, ", ") .. "...")
                if touchPartWithCharacter(foundNpcPart, foundNpcPart.Position, nil) then
                    safeCommF("LegendarySwordDealer", "1")
                    safeCommF("LegendarySwordDealer", "2")
                    refreshSwordInventory(true)
                end
                return false
            end

            setStatus(string.format("⚔️ TTK • Đang tìm Legendary Sword Dealer (còn thiếu: %s)...", table.concat(missing, ", ")))
            if not maybeHopForBoss("Chưa gặp Legendary Sword Dealer cho TTK") then
                local spot = TTK_DEALER_SPOTS[dealerSpotIdx]
                local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - spot).Magnitude > 30 then
                    toTarget(CFrame.new(spot + Vector3.new(0, 6, 0)))
                else
                    dealerSpotIdx = (dealerSpotIdx % #TTK_DEALER_SPOTS) + 1
                    task.wait(0.8)
                end
            end
            return false
        end

        if needMas then
            grindWithSwordStep(needMas.Name, string.format("⚔️ TTK • Cày Thông thạo %s (%d/300)", needMas.Name, needMas.Mastery))
            return false
        end

        if getPlayerBeli() < 2000000 then
            grindWithSwordStep(nil, string.format("⚔️ TTK • Đủ 3 kiếm 300 Mastery! Cày đủ 2,000,000 Beli (hiện %d)", getPlayerBeli()))
            return false
        end

        setStatus("⚔️ TTK • Đủ điều kiện! Đang bay lên đỉnh cây đậu Green Zone gặp Mysterious Man mua True Triple Katana...", "ttk_final")
        local manPos = Vector3.new(-3023, 317, -10287)
        local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - manPos).Magnitude > 22 then
            toTarget(CFrame.new(manPos))
            return false
        end
        stopFarmMovement()
        safeCommF("MysteriousMan", "1")
        task.wait(0.25)
        safeCommF("MysteriousMan", "2")
        task.wait(0.4)
        if getOwnedSwordInfo("True Triple Katana", true) then
            setStatus("⚔️ Đã mua thành công Tam Kiếm True Triple Katana!", "ttk_done")
            return true
        end
        return false
    end

    -- ====== 5. BOSS DROP SWORDS (Twin Hooks, Canvander, Buddy Sword, Spikey Trident, Dragon Trident, Pole V1) ======
    local function runBossSwordStep(swordName)
        if getOwnedSwordInfo(swordName, false) then return true end
        local cfg = BOSS_SWORD_CONFIG[swordName]
        if not cfg then return false end
        if not ensureSeaForSword(cfg.Sea, "săn kiếm " .. swordName) then return false end

        local names = cfg.AltBoss and { cfg.Boss, cfg.AltBoss } or { cfg.Boss }
        local boss, inRS = findEntityInWorld(names)
        if boss then
            setStatus(string.format("⚔️ %s • Đang đánh Boss %s...", swordName, boss.Name))
            if inRS then
                local bRoot = boss:FindFirstChild("HumanoidRootPart")
                toTarget(CFrame.new((bRoot and bRoot.Position or cfg.Pos) + Vector3.new(0, 14, 0)))
            else
                engageTarget(boss, boss.Name, _G.SelectWeapon)
            end
            return false
        end

        clearFarmTarget()
        setStatus(string.format("⚔️ %s • Chờ Boss %s hồi sinh...", swordName, cfg.Boss))
        if not maybeHopForBoss("Chưa có Boss " .. cfg.Boss .. " (" .. swordName .. ")") then
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - cfg.Pos).Magnitude > 45 then
                toTarget(CFrame.new(cfg.Pos + Vector3.new(0, 16, 0)))
            else
                holdWaitHover(cfg.Pos + Vector3.new(0, 16, 0))
            end
        end
        return false
    end

    -- ====== 6. CURSED DUAL KATANA (SONG KIẾM CDK — 6 ẢI + BOSS CUỐI) ======
    local function findDimensionFolder()
        local mapFolder = workspace:FindFirstChild("Map")
        if not mapFolder then return nil, nil end
        local dimA = mapFolder:FindFirstChild("HeavenlyDimension")
        if dimA then return dimA, "Heaven" end
        local dimB = mapFolder:FindFirstChild("HellDimension")
        if dimB then return dimB, "Underworld" end
        return nil, nil
    end

    local function runDimensionClearStep(dimFolder, dimLabel)
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end

        -- Kiểm tra xem nhân vật có đang thực sự ở trong khu vực chiều không gian này không
        local refPart = dimFolder:FindFirstChild("Exit") or dimFolder:FindFirstChild("Torch1") or dimFolder:FindFirstChildWhichIsA("BasePart", true)
        if not refPart or (hrp.Position - refPart.Position).Magnitude > 1400 then
            return false
        end

        -- 1. Dọn quái trong chiều không gian trước
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local mRoot = mob:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and mRoot and (mRoot.Position - refPart.Position).Magnitude <= 900 then
                    setStatus(string.format("🔥 CDK (%s) • Đang dọn %s...", dimLabel, mob.Name))
                    engageTarget(mob, mob.Name, _G.SelectWeapon)
                    return true
                end
            end
        end

        -- 2. Thắp 3 ngọn đuốc Torch1..Torch3
        for i = 1, 3 do
            local torch = dimFolder:FindFirstChild("Torch" .. tostring(i))
            if torch then
                local tPart = torch:IsA("BasePart") and torch or torch:FindFirstChildWhichIsA("BasePart", true)
                local lit = false
                if tPart then
                    local pp = tPart:FindFirstChildOfClass("ProximityPrompt")
                    if pp and not pp.Enabled then lit = true end
                    local f = tPart:FindFirstChildWhichIsA("Fire", true) or tPart:FindFirstChildWhichIsA("PointLight", true)
                    if f and f.Enabled then lit = true end
                end
                if tPart and not lit then
                    setStatus(string.format("🔥 CDK (%s) • Đang thắp Đuốc %d/3...", dimLabel, i))
                    touchPartWithCharacter(tPart, tPart.Position, nil)
                    return true
                end
            end
        end

        -- 3. Bước qua cổng Exit hoàn tất chiều không gian
        local exitObj = dimFolder:FindFirstChild("Exit")
        local exitPart = exitObj and (exitObj:IsA("BasePart") and exitObj or exitObj:FindFirstChildWhichIsA("BasePart", true))
        if exitPart then
            setStatus(string.format("🔥 CDK (%s) • Đang đi qua cổng Exit nhận mảnh Alucard...", dimLabel))
            touchPartWithCharacter(exitPart, exitPart.Position, nil)
            return true
        end
        return true
    end

    local function getCdkProgress(force)
        local now = os.clock()
        if (not force) and (now - lastCdkProgressAt) < 5.0 and cachedGoodStep ~= nil and cachedEvilStep ~= nil then
            return cachedGoodStep, cachedEvilStep
        end
        lastCdkProgressAt = now
        local ok1, res1 = safeCommF("CDKQuest", "Progress", "Good")
        local ok2, res2 = safeCommF("CDKQuest", "Progress", "Evil")
        if ok1 and type(res1) == "table" then
            cachedGoodStep = tonumber(res1.Good) or tonumber(res1[1]) or cachedGoodStep or 0
            cachedEvilStep = tonumber(res1.Evil) or tonumber(res1[2]) or cachedEvilStep or 0
        else
            if ok1 and type(res1) == "number" then cachedGoodStep = res1 end
            if ok2 and type(res2) == "number" then cachedEvilStep = res2 end
        end
        return cachedGoodStep or 0, cachedEvilStep or 0
    end

    local function findHazeMarkedMob()
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local hrp = mob:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and hrp then
                    if mob:FindFirstChild("HazeESP") or hrp:FindFirstChild("HazeESP") then
                        return mob
                    end
                    for _, desc in ipairs(mob:GetDescendants()) do
                        if desc:IsA("BillboardGui") or desc:IsA("Highlight") then
                            local ln = string.lower(desc.Name)
                            if ln:find("haze", 1, true) or ln:find("quest", 1, true) then
                                return mob
                            end
                        end
                    end
                end
            end
        end
        return nil
    end

    local function runCdkTrialsStep(requireSwordsFirst)
        if getOwnedSwordInfo("Cursed Dual Katana", false) then
            setStatus("⚔️ Đã sở hữu Song Kiếm Cursed Dual Katana (CDK)!", "cdk_done")
            return true
        end
        if not ensureSeaForSword(3, "làm chuỗi Song Kiếm Cursed Dual Katana") then return false end

        -- Bước 0: Nếu đang ở chế độ Trọn Gói -> tự lấy Yama và Tushita trước
        local yamaInfo = getOwnedSwordInfo("Yama", false)
        local tushitaInfo = getOwnedSwordInfo("Tushita", false)
        if requireSwordsFirst then
            if not yamaInfo then
                runYamaStep()
                return false
            end
            if not tushitaInfo then
                runTushitaStep()
                return false
            end
        elseif (not yamaInfo) or (not tushitaInfo) then
            setStatus(string.format("⚔️ CDK • Cần có đủ Yama (%s) & Tushita (%s) trước! Hãy chọn chế độ 'Song Kiếm CDK Trọn Gói'.", yamaInfo and "Có" or "Thiếu", tushitaInfo and "Có" or "Thiếu"))
            return false
        end

        -- Bước 1: Kiểm tra Cấp 2200+ & Thông thạo 350+ cho cả Yama và Tushita
        local lv = getPlayerLevel()
        if lv < 2200 then
            grindWithSwordStep(yamaInfo.Mastery < 350 and "Yama" or "Tushita", string.format("⚔️ CDK • Cày lên Lv.2200 (hiện Lv.%d)", lv))
            return false
        end
        if (yamaInfo.Mastery or 0) < 350 then
            grindWithSwordStep("Yama", string.format("⚔️ CDK • Cày Thông thạo Yama (%d/350)", yamaInfo.Mastery or 0))
            return false
        end
        if (tushitaInfo.Mastery or 0) < 350 then
            grindWithSwordStep("Tushita", string.format("⚔️ CDK • Cày Thông thạo Tushita (%d/350)", tushitaInfo.Mastery or 0))
            return false
        end

        -- Bước 2: Nếu đang ở bên trong chiều không gian (Trial 3 Tushita / Trial 3 Yama) -> dọn 3 đuốc & cổng Exit ngay
        local dimFolder, dimLabel = findDimensionFolder()
        if dimFolder and runDimensionClearStep(dimFolder, dimLabel) then
            return false
        end

        -- Bước 3: Kiểm tra nếu Cursed Skeleton Boss cuối đã spawn trong hầm mộ -> dùng Yama/Tushita đánh ngay
        local finalBoss, finalInRS = findEntityInWorld({ "Cursed Skeleton Boss" })
        if finalBoss then
            ensureSwordLoadedAndEquipped("Yama")
            setStatus("⚔️ CDK (TRẬN CUỐI) • Đang đánh Cursed Skeleton Boss mở Song Kiếm CDK!", "cdk_final_boss")
            if finalInRS then
                toTarget(CFrame.new(-12133, 578, -6707))
            else
                engageTarget(finalBoss, finalBoss.Name, "Sword")
            end
            return false
        end

        -- Bước 4: Mở cửa hầm mộ Crypt Master (Floating Turtle) & đọc tiến độ 6 Ải
        local goodStep, evilStep = getCdkProgress(false)
        safeCommF("CDKQuest", "OpenDoor")
        safeCommF("CDKQuest", "OpenDoor", true)

        -- Kiểm tra tổng mảnh Alucard Fragment trong kho
        local alucardInfo = getOwnedSwordInfo("Alucard Fragment", false)
        local fragCount = alucardInfo and (alucardInfo.Count or 0) or 0
        if fragCount >= 6 or (goodStep >= 4 and evilStep >= 4) then
            setStatus("⚔️ CDK (6/6 Mảnh Alucard) • Đang tới bệ thờ hầm mộ triệu hồi Cursed Skeleton Boss!", "cdk_pedestal")
            local mapFolder = workspace:FindFirstChild("Map")
            local turtle = mapFolder and mapFolder:FindFirstChild("Turtle")
            local cursed = turtle and turtle:FindFirstChild("Cursed")
            local ped3 = cursed and (cursed:FindFirstChild("Pedestal3") or cursed:FindFirstChildWhichIsA("BasePart", true))
            touchPartWithCharacter(ped3, Vector3.new(-12133, 578, -6707), nil)
            safeCommF("CDKQuest", "OpenDoor", true)
            return false
        end

        -- ====== 3 ẢI TUSHITA (Good: 0 -> 3) ======
        if goodStep < 3 then
            ensureSwordLoadedAndEquipped("Tushita")
            if goodStep == 0 then
                safeCommF("CDKQuest", "StartTrial", "Good")
                local spot = SEA3_BOAT_DEALER_SPOTS[boatDealerIdx]
                setStatus(string.format("✨ CDK [Tushita 1/3 — Dock Legend] • Gặp Boat Dealer tại %s (%d/3)...", spot.Name, boatDealerIdx))
                local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - spot.Pos).Magnitude > 22 then
                    toTarget(CFrame.new(spot.Pos + Vector3.new(0, 4, 0)))
                    return false
                end
                local npcs = workspace:FindFirstChild("NPCs")
                if npcs then
                    for _, npc in ipairs(npcs:GetChildren()) do
                        if string.lower(npc.Name):find("boat dealer", 1, true) then
                            safeCommF("CDKQuest", "BoatQuest", npc)
                            safeCommF("CDKQuest", "BoatQuest", npc, "Check")
                        end
                    end
                end
                boatDealerIdx = (boatDealerIdx % #SEA3_BOAT_DEALER_SPOTS) + 1
                getCdkProgress(true)
                return false
            elseif goodStep == 1 then
                safeCommF("CDKQuest", "StartTrial", "Good")
                local castlePos = Vector3.new(-5543, 314, -2964)
                local enemies = workspace:FindFirstChild("Enemies")
                local raidMob = nil
                if enemies then
                    for _, mob in ipairs(enemies:GetChildren()) do
                        local hum = mob:FindFirstChildOfClass("Humanoid")
                        local mr = mob:FindFirstChild("HumanoidRootPart")
                        if hum and hum.Health > 0 and mr and (mr.Position - castlePos).Magnitude <= 850 then
                            raidMob = mob
                            break
                        end
                    end
                end
                if raidMob then
                    setStatus("✨ CDK [Tushita 2/3 — Sense of Duty] • Đang đánh Pirate Raid tại Castle on the Sea: " .. raidMob.Name)
                    engageTarget(raidMob, raidMob.Name, "Sword")
                else
                    setStatus("✨ CDK [Tushita 2/3 — Sense of Duty] • Đang chờ Pirate Raid tại Castle on the Sea...")
                    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                    if hrp and (hrp.Position - castlePos).Magnitude > 50 then
                        toTarget(CFrame.new(castlePos))
                    else
                        holdWaitHover(castlePos)
                    end
                end
                return false
            else
                safeCommF("CDKQuest", "StartTrial", "Good")
                local queen, qInRS = findEntityInWorld({ "Cake Queen" })
                if queen then
                    setStatus("✨ CDK [Tushita 3/3 — Soulless] • Đang đánh Cake Queen để vào chiều không gian Thiên Đàng...")
                    if qInRS then
                        toTarget(CFrame.new(-710, 382, -11011))
                    else
                        engageTarget(queen, queen.Name, "Sword")
                    end
                else
                    setStatus("✨ CDK [Tushita 3/3 — Soulless] • Chờ Cake Queen hồi sinh tại Ice Cream Land...")
                    if not maybeHopForBoss("Chưa có Cake Queen cho CDK Tushita 3/3") then
                        toTarget(CFrame.new(-710, 382, -11011))
                    end
                end
                return false
            end
        end

        -- ====== 3 ẢI YAMA (Evil: 0 -> 3) ======
        ensureSwordLoadedAndEquipped("Yama")
        if evilStep == 0 then
            safeCommF("CDKQuest", "StartTrial", "Evil")
            local mob = findMob("", true)
            if mob then
                local mRoot = mob:FindFirstChild("HumanoidRootPart")
                if mRoot then
                    setStatus("🗡️ CDK [Yama 1/3] • Đang cầm Yama hứng sát thương từ " .. mob.Name .. " để tích điểm ải...")
                    toTarget(CFrame.new(mRoot.Position + Vector3.new(0, 1.5, 2.5)))
                end
            else
                toTarget(CFrame.new(-12548, 337, -7481))
            end
            return false
        elseif evilStep == 1 then
            safeCommF("CDKQuest", "StartTrial", "Evil")
            local marked = findHazeMarkedMob()
            if marked then
                setStatus("🗡️ CDK [Yama 2/3 — Haze] • Đang hạ quái có dấu tím: " .. marked.Name)
                engageTarget(marked, marked.Name, "Sword")
                return false
            end
            -- Duyệt qua danh sách đảo trong QuestHaze nếu có, fallback tuần tra các đảo Sea 3
            local qHaze = Player:FindFirstChild("QuestHaze")
            local targetIslandPos = nil
            local targetIslandName = nil
            if qHaze then
                for _, item in ipairs(qHaze:GetChildren()) do
                    if tonumber(item.Value) and tonumber(item.Value) > 0 then
                        local lname = string.lower(item.Name)
                        for _, isl in ipairs(SEA3_HAZE_ISLANDS) do
                            if lname:find(string.lower(isl.Name):sub(1, 5), 1, true) then
                                targetIslandPos = isl.Pos
                                targetIslandName = isl.Name
                                break
                            end
                        end
                        if targetIslandPos then break end
                    end
                end
            end
            if not targetIslandPos then
                local isl = SEA3_HAZE_ISLANDS[hazeSpotIdx]
                targetIslandPos = isl.Pos
                targetIslandName = isl.Name
            end
            setStatus("🗡️ CDK [Yama 2/3 — Haze] • Đang quét quái dấu tím tại " .. tostring(targetIslandName) .. "...")
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - targetIslandPos).Magnitude > 65 then
                toTarget(CFrame.new(targetIslandPos + Vector3.new(0, 20, 0)))
            else
                hazeSpotIdx = (hazeSpotIdx % #SEA3_HAZE_ISLANDS) + 1
                task.wait(0.6)
            end
            return false
        else
            safeCommF("CDKQuest", "StartTrial", "Evil")
            local sr, srInRS = findEntityInWorld({ "Soul Reaper" })
            if sr then
                setStatus("🗡️ CDK [Yama 3/3] • Đang tiếp cận Soul Reaper để bước vào chiều không gian thử thách...")
                local srRoot = sr:FindFirstChild("HumanoidRootPart")
                local dest = (srRoot and srRoot.Position) or Vector3.new(-9516, 316, 6691)
                if srInRS then
                    toTarget(CFrame.new(dest + Vector3.new(0, 8, 0)))
                else
                    toTarget(CFrame.new(dest + Vector3.new(0, 1.5, 2.0)))
                end
                return false
            end
            -- Nếu đang giữ Hallow Essence -> tự mang triệu hồi Soul Reaper ngay
            local hallow = findToolByKeywords({ "hallow essence", "tinh chất linh thiêng", "linh thiêng" })
            if hallow then
                setStatus("🗡️ CDK [Yama 3/3] • Có Tinh Chất Linh Thiêng -> đang bay tới Bệ thờ Haunted Castle triệu hồi Soul Reaper!")
                touchPartWithCharacter(nil, Vector3.new(-8932.32, 146.83, 6062.55), hallow)
                return false
            end
            setStatus("🗡️ CDK [Yama 3/3] • Chờ Soul Reaper xuất hiện (hoặc bật Random Xương kiếm Tinh Chất Linh Thiêng)...")
            if not maybeHopForBoss("Chưa có Soul Reaper cho CDK Yama 3/3") then
                toTarget(CFrame.new(-9516, 172, 6078))
            end
            return false
        end
    end

    -- ====== API CÔNG KHAI ======
    SwordAuto.GetOptionLabels = function()
        local out = {}
        for _, opt in ipairs(SWORD_OPTIONS) do
            table.insert(out, opt.Label)
        end
        return out
    end

    SwordAuto.GetOptionId = function(labelOrId)
        for _, opt in ipairs(SWORD_OPTIONS) do
            if opt.Id == labelOrId or opt.Label == labelOrId then
                return opt.Id
            end
        end
        return "CDK_Full"
    end

    SwordAuto.GetOptionLabel = function(idOrLabel)
        for _, opt in ipairs(SWORD_OPTIONS) do
            if opt.Id == idOrLabel or opt.Label == idOrLabel then
                return opt.Label
            end
        end
        return SWORD_OPTIONS[1].Label
    end

    SwordAuto.GetStatus = function()
        return statusText
    end

    local function formatSwordSummaryFromMap(map)
        local function fmtSw(nm, reqMas)
            local info = map[string.lower(nm)]
            if not info then return nm .. ": Chưa có" end
            if reqMas then
                return string.format("%s: Có (%d/%d)", nm, info.Mastery or 0, reqMas)
            end
            return string.format("%s: Có (Mas %d)", nm, info.Mastery or 0)
        end
        local line1 = string.format("Song Kiếm CDK: %s | %s | %s",
            map["cursed dual katana"] and "ĐÃ CÓ ✅" or "Chưa có",
            fmtSw("Yama", 350),
            fmtSw("Tushita", 350)
        )
        local line2 = string.format("Tam Kiếm TTK: %s | Rengoku: %s | Saber: %s",
            map["true triple katana"] and "ĐÃ CÓ ✅" or "Chưa có",
            map["rengoku"] and "Có ✅" or "Chưa",
            map["saber"] and "Có ✅" or "Chưa"
        )
        return line1 .. "\n" .. line2 .. "\nTrạng thái: " .. statusText
    end

    SwordAuto.GetCachedSummaryText = function()
        -- Đọc nhanh từ bộ nhớ đệm + Balo/Nhân vật (KHÔNG gọi safeCommF đồng bộ làm khựng UI!)
        local map = {}
        for k, v in pairs(cachedSwordMap) do map[k] = v end
        for _, cont in ipairs({ Player.Character, Player:FindFirstChildOfClass("Backpack") }) do
            if cont then
                for _, child in ipairs(cont:GetChildren()) do
                    if child:IsA("Tool") then
                        local key = string.lower(child.Name)
                        local lvVal = child:FindFirstChild("Level")
                        local mas = tonumber(lvVal and lvVal.Value) or (map[key] and map[key].Mastery) or 0
                        map[key] = { Name = child.Name, Mastery = mas, Count = 1, Tool = child }
                    end
                end
            end
        end
        return formatSwordSummaryFromMap(map)
    end

    SwordAuto.GetLiveSummaryText = function()
        local map = refreshSwordInventory(false)
        return formatSwordSummaryFromMap(map)
    end

    SwordAuto.PrepareStart = function()
        lastStageKey = nil
        lastInvScanAt = 0
        lastCdkProgressAt = 0
        lastEliteCheckAt = 0
        refreshSwordInventory(true)
        setStatus("Đang kiểm tra kho kiếm và tiến độ mục tiêu: " .. SwordAuto.GetOptionLabel(_G.SelectedSwordAuto))
    end

    SwordAuto.Step = function()
        if not _G.AutoSwordQuest or not modeCanMove("sword_quest") then return end
        local targetId = SwordAuto.GetOptionId(_G.SelectedSwordAuto)
        local done = false

        if targetId == "CDK_Full" then
            done = runCdkTrialsStep(true)
        elseif targetId == "CDK_Trials" then
            done = runCdkTrialsStep(false)
        elseif targetId == "Yama" then
            done = runYamaStep()
        elseif targetId == "Tushita" then
            done = runTushitaStep()
        elseif targetId == "TTK_Full" then
            done = runTtkStep()
        elseif targetId == "Rengoku" then
            done = runRengokuStep()
        elseif targetId == "Saber" then
            if getOwnedSwordInfo("Saber", false) then
                done = true
            elseif ensureSeaForSword(1, "làm Saber Puzzle") then
                if getPlayerLevel() < 200 then
                    grindWithSwordStep(nil, string.format("⚡ Saber • Cần đạt Lv.200 (hiện Lv.%d)", getPlayerLevel()))
                else
                    _G.AutoSaberQuest = true
                    RuntimeEnv._modeCacheAt = 0
                    if SaberQuest and SaberQuest.PrepareStart then SaberQuest.PrepareStart() end
                    setStatus("⚡ Saber • Đã tự động kích hoạt chuỗi Saber Puzzle Biển 1!", "saber_handoff")
                end
            end
        elseif BOSS_SWORD_CONFIG[targetId] then
            done = runBossSwordStep(targetId)
        end

        if done then
            _G.AutoSwordQuest = false
            clearFarmTarget()
            stopFarmMovement()
            setStatus("✅ HOÀN THÀNH mục tiêu: " .. SwordAuto.GetOptionLabel(targetId), "done_" .. targetId)
            if type(SwordAuto._onUiSync) == "function" then
                pcall(SwordAuto._onUiSync)
            end
        end
    end

    RuntimeEnv.HAOTOOL_SWORD_QUESTS = SwordAuto
end)()
