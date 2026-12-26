-- ====== Haki (Buso & Observation) + Combat Core ======
local isObservationActive, activateObservation, checkHaki, dismissFruitPromptDialog, restoreAttackAnimationWeights, attack, useSkills, normalizeMobName, mobNameMatches, engageTarget
;(function()
local lastBusoAttempt = 0
local lastObservationAttempt = 0

local function isPhysicalFruitTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if tool:FindFirstChild("EatRemote") then return true end
    local low = string.lower(tool.Name or "")
    if string.find(low, "fruit", 1, true) or string.find(low, "trái", 1, true) then
        return true
    end
    return false
end

local NON_COMBAT_UTILITY_KEYWORDS = {
    "khăn cổ", "khan co", "pale scarf",
    "lõi năng lượng", "loi nang luong", "energy core",
    "thức tỉnh", "thuc tinh", "awakening",
    "nhanh nhẹn", "nhanh nhen", "agility",
    "cơ thể nước", "co the nuoc", "water body",
    "máu thiên thần", "mau thien than", "heavenly blood",
    "giác quan", "giac quan", "heightened senses", "instinct",
    "last resort", "ancient",
    "chìa khóa", "chia khoa", " key", "key ",
    "đuốc", "duoc", "torch",
    "chén thánh", "chen thanh", "chalice",
    "tinh chất", "tinh chat", "essence",
    "nắm đấm", "nam dam", "fist of darkness",
    "lõi não", "loi nao", "core brain",
    "microchip", "thánh tích", "thanh tich", "relic", "shard",
    "flower", "cup", "orb", "present", "gift", "stocking", "ornament", "hộp quà", "hop qua", "tất giáng sinh",
}

local function matchesAnyToolKw(str, list)
    for i = 1, #list do
        if string.find(str, list[i], 1, true) ~= nil then
            return true
        end
    end
    return false
end

local function isNonCombatUtilityTool(tool)
    if not tool or not tool:IsA("Tool") then return true end
    local n = tostring(tool.Name or "")
    local ln = string.lower(n)
    local lt = string.lower(tostring(tool.ToolTip or ""))
    if ln == "tool" or ln == "" then return true end
    if matchesAnyToolKw(ln, NON_COMBAT_UTILITY_KEYWORDS) then return true end
    -- Mọi vũ khí thật trong Blox Fruits đều có ToolTip (Melee/Cận chiến/Sword/Kiếm/Gun/Súng/Blox Fruit/Trái...) HOẶC chứa IntValue "Level" / LeftClickRemote!
    local hasWeaponMeta = (lt ~= "")
        or (tool:FindFirstChild("Level") ~= nil)
        or (tool:FindFirstChild("LeftClickRemote") ~= nil)
        or (ln == "combat") or (ln == "chiến đấu") or (ln == "chien dau")
    return not hasWeaponMeta
end

function dismissFruitPromptDialog()
    local closed = false
    pcall(function()
        local pg = Player:FindFirstChild("PlayerGui")
        local mainGui = pg and pg:FindFirstChild("Main")
        local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
        if not dlg or not dlg.Visible then return end

        -- CHỈ đóng đúng bảng hỏi trái vật lý cầm trên tay ("Bạn muốn làm gì với Trái Blox này?" / Eat+Drop)
        -- TUYỆT ĐỐI KHÔNG đóng hộp thoại NPC như Blox Fruit Dealer / Gacha / Bartilo / Trevor!
        local hasPromptQuestion = false
        local hasEatBtn = false
        local hasDropBtn = false
        local isNpcShopDialogue = false
        for _, obj in ipairs(dlg:GetDescendants()) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                local low = string.lower(obj.Text or "")
                if string.find(low, "dealer", 1, true)
                    or string.find(low, "người bán", 1, true)
                    or string.find(low, "gacha", 1, true)
                    or string.find(low, "cửa hàng", 1, true)
                    or string.find(low, "stock", 1, true)
                    or string.find(low, "shop", 1, true)
                    or string.find(low, "ngẫu nhiên", 1, true)
                    or string.find(low, "random", 1, true)
                    or string.find(low, "tặng quà", 1, true)
                    or string.find(low, "tang qua", 1, true)
                    or string.find(low, "lưu trữ", 1, true)
                    or string.find(low, "present", 1, true)
                    or string.find(low, "gift", 1, true) then
                    isNpcShopDialogue = true
                    break
                end
                if string.find(low, "muốn làm gì", 1, true)
                    or string.find(low, "what would you like to do", 1, true) then
                    hasPromptQuestion = true
                elseif low == "ăn" or low == "eat" then
                    hasEatBtn = true
                elseif low == "thả" or low == "drop" then
                    hasDropBtn = true
                end
            end
        end
        if isNpcShopDialogue or not (hasPromptQuestion or (hasEatBtn and hasDropBtn)) then return end

        -- TUYỆT ĐỐI KHÔNG bấm Ăn (Option1) hoặc Thả (Option2) — chỉ đóng bằng Cancel / Bỏ qua!
        local cancelBtn = dlg:FindFirstChild("Cancel", true)
        if not cancelBtn then
            for _, obj in ipairs(dlg:GetDescendants()) do
                if obj:IsA("TextButton") then
                    local low = string.lower(obj.Text or "")
                    if string.find(low, "bỏ qua", 1, true) or string.find(low, "cancel", 1, true) or string.find(low, "nevermind", 1, true) then
                        cancelBtn = obj
                        break
                    end
                end
            end
        end
        -- Không gọi firesignal kép lên nút của Dialogue trên Mobile/Delta X để tránh lỗi bộ nhớ C++ khi UI tự hủy
        dlg.Visible = false
        closed = true
    end)
    return closed
end

function isObservationActive()
    local active = false
    pcall(function()
        local char = Player.Character
        if char then
            if char:GetAttribute("Observing") == true
                or char:GetAttribute("Instinct") == true
                or char:GetAttribute("Ken") == true
                or char:FindFirstChild("Ken")
                or char:FindFirstChild("Observation")
                or char:FindFirstChild("Instinct") then
                active = true
                return
            end
        end
        local pg = Player:FindFirstChild("PlayerGui")
        if pg then
            local sg = pg:FindFirstChild("ScreenGui")
            local img = sg and sg:FindFirstChild("ImageLabel")
            if img and img:IsA("ImageLabel") and img.Visible and (img.ImageTransparency or 0) < 0.98 then
                active = true
                return
            end
        end
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("ColorCorrectionEffect") and child.Enabled then
                local low = string.lower(child.Name)
                if low:find("ken", 1, true) or low:find("instinct", 1, true) or low:find("obs", 1, true) then
                    active = true
                    return
                end
            end
        end
    end)
    return active
end

function activateObservation(force)
    local now = os.clock()
    local activeNow = isObservationActive()
    local minInterval = activeNow and 4.0 or 1.2
    if not force and now - lastObservationAttempt < minInterval then return false end
    lastObservationAttempt = now

    return runFeature("Observation", function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commE = remotes and remotes:FindFirstChild("CommE")
        local ken = remotes and remotes:FindFirstChild("Ken")
        -- Blox Fruits hiện đại (Update 20–30): CommE:FireServer("Ken", true) bật Haki Quan Sát 1 chiều (không bị tắt nhầm!)
        if commE and commE:IsA("RemoteEvent") then
            commE:FireServer("Ken", true)
            return true
        end
        if ken and ken:IsA("RemoteEvent") then
            ken:FireServer(true)
            return true
        end
        -- Chỉ dùng phím E dự phòng khi không tìm thấy Remote VÀ Haki Quan Sát đang tắt (tránh bấm E tắt ngược!)
        if not isObservationActive() and not userPointerActive and not UserInputService:GetFocusedTextBox() then
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
            task.wait(0.05)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            return true
        end
        return false
    end)
end

function checkHaki()
    if type(RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME) == "function" and not RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME() then
        return
    end
    local char = Player.Character
    if not char then return end
    local now = os.clock()

    if _G.AutoHaki and not char:FindFirstChild("HasBuso") and now - lastBusoAttempt >= 1 then
        lastBusoAttempt = now
        runFeature("Buso Haki", function()
            safeCommF("Buso")
        end)
    end

    if _G.AutoKen or _G.AutoObsV2 then
        activateObservation(false)
    end
end

-- Hệ thống đánh tự động ngầm 100% (Không click màn hình, trúng 100% sát thương)
local combatControllerCache = nil
local lastCombatControllerResolve = 0

local function findAttackController(value, depth, visited)
    if type(value) ~= "table" then return nil end
    visited = visited or {}
    if visited[value] then return nil end
    visited[value] = true

    local direct = rawget(value, "activeController")
    if type(direct) == "table"
        and (type(rawget(direct, "attack")) == "function"
            or type(rawget(direct, "Attack")) == "function") then
        return direct
    end
    if type(rawget(value, "attack")) == "function"
        or type(rawget(value, "Attack")) == "function" then
        return value
    end
    if depth <= 0 then return nil end

    local found = nil
    pcall(function()
        for _, nested in pairs(value) do
            found = findAttackController(nested, depth - 1, visited)
            if found then break end
        end
    end)
    return found
end

local function findControllerInFunction(fn)
    if type(fn) ~= "function" then return nil end
    local found = nil
    local bulkGetter = getupvalues or (debug and debug.getupvalues)
    if type(bulkGetter) == "function" then
        pcall(function()
            found = findAttackController(bulkGetter(fn), 3, {})
        end)
        if found then return found end
    end

    local singleGetter = getupvalue or (debug and debug.getupvalue)
    if type(singleGetter) == "function" then
        for index = 1, 30 do
            local ok, first, second = pcall(singleGetter, fn, index)
            if not ok then break end
            local value = second ~= nil and second or first
            if value == nil then break end
            found = findAttackController(value, 3, {})
            if found then return found end
        end
    end
    return nil
end

local function findControllerFromGC()
    if type(getgc) ~= "function" then return nil end
    local ok, objects = pcall(getgc, true)
    if not ok or type(objects) ~= "table" then return nil end

    for _, value in ipairs(objects) do
        if type(value) == "table" then
            local direct = rawget(value, "activeController")
            if type(direct) == "table"
                and (type(rawget(direct, "attack")) == "function"
                    or type(rawget(direct, "Attack")) == "function") then
                return direct
            end

            local attackFn = rawget(value, "attack") or rawget(value, "Attack")
            if type(attackFn) == "function"
                and (rawget(value, "timeToNextAttack") ~= nil
                    or rawget(value, "hitboxMagnitude") ~= nil
                    or rawget(value, "attacking") ~= nil) then
                return value
            end
        end
    end
    return nil
end

local cachedRegisterAttack, cachedRegisterHit = nil, nil
local combatControllerExhausted = false
local function resolveCombatController(force)
    if combatControllerCache
        and (type(combatControllerCache.attack) == "function"
            or type(combatControllerCache.Attack) == "function") then
        return combatControllerCache
    end

    -- Blox Fruits Update 24–30 dùng đường Net (RE/RegisterAttack + RE/RegisterHit):
    -- TUYỆT ĐỐI KHÔNG quét getgc(true) mỗi 25s (nguyên nhân chính gây đứng hình 1 giây & tràn RAM văng game trên Android/Delta!)
    if cachedRegisterAttack and cachedRegisterHit then
        return nil
    end
    if combatControllerExhausted and not force then
        return nil
    end
    combatControllerExhausted = true

    local controller = nil
    local playerScripts = Player:FindFirstChild("PlayerScripts")
    local combatModule = playerScripts and playerScripts:FindFirstChild("CombatFramework", true)
    if combatModule and combatModule:IsA("ModuleScript") then
        local ok, framework = pcall(require, combatModule)
        if ok then
            controller = findAttackController(framework, 4, {})
                or findControllerInFunction(framework)
        end
    end
    if controller then combatControllerCache = controller end
    return controller
end

-- Chỉ làm trong suốt animation đánh thường, không Stop track để marker damage vẫn được xử lý.
local function bindSilentAnimationWatcher(humanoid)
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if not animator then return false end
    if animator == silentAnimator and silentAnimationConnection then return true end

    if silentAnimationConnection then
        pcall(function() silentAnimationConnection:Disconnect() end)
        silentAnimationConnection = nil
    end

    silentAnimator = animator
    silentAnimationConnection = animator.AnimationPlayed:Connect(function(track)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        task.defer(function()
            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
            if not _G.NoAttackAnimation or skillSequenceBusy then return end
            if os.clock() > suppressAttackAnimationUntil then return end
            if not ACTION_ANIMATION_PRIORITIES[track.Priority] then return end
            pcall(function() track:AdjustWeight(0, 0) end)
        end)
    end)
    return true
end

local function armSilentAttack(humanoid)
    if not _G.NoAttackAnimation or skillSequenceBusy then return end
    if bindSilentAnimationWatcher(humanoid) then
        suppressAttackAnimationUntil = os.clock() + 0.18
    end
end

function restoreAttackAnimationWeights()
    suppressAttackAnimationUntil = 0
    local animator = silentAnimator
    if not animator or not animator.Parent then return end
    pcall(function()
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            if ACTION_ANIMATION_PRIORITIES[track.Priority] then
                track:AdjustWeight(1, 0.05)
            end
        end
    end)
end

-- Cache RemoteEvent & SendHitsToServer chuẩn Blox Fruits (Update 24–30)
local cachedSendHitsFn = nil
local lastNetResolveTime = 0
local lastSendHitsScanAt = 0
local sendHitsScanCount = 0

local function resolveSendHitsFunction()
    if type(cachedSendHitsFn) == "function" then return cachedSendHitsFn end
    -- Chỉ kiểm tra getrenv()._G.SendHitsToServer (O(1), 0 lag — KHÔNG quét getgc gây đứng hình 1s / tràn RAM!)
    if type(getrenv) == "function" then
        local ok, renv = pcall(getrenv)
        if ok and type(renv) == "table" and type(renv._G) == "table" then
            local fn = rawget(renv._G, "SendHitsToServer")
            if type(fn) == "function" then
                cachedSendHitsFn = fn
                return fn
            end
        end
    end
    return nil
end

-- Chọn tọa độ chạm/click an toàn nằm ngoài khung Menu & ngoài nút di chuyển Mobile
local function getSafeScreenTapPoint(size)
    local candidates = {
        {math.floor(size.X * 0.68), math.floor(size.Y * 0.28)},
        {math.floor(size.X * 0.12), math.floor(size.Y * 0.22)},
        {math.floor(size.X * 0.88), math.floor(size.Y * 0.22)},
        {math.floor(size.X * 0.50), math.floor(size.Y * 0.10)},
        {18, math.floor(size.Y * 0.30)},
    }
    local win = RuntimeEnv.HAOTOOL_WINDOW
    local root = nil
    local menuVisible = false
    pcall(function()
        root = win and win.Root
        menuVisible = (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true) and root ~= nil and root.Visible == true
    end)
    if not menuVisible then
        return candidates[1][1], candidates[1][2]
    end
    local okBounds, pos, sz = pcall(function()
        return root.AbsolutePosition, root.AbsoluteSize
    end)
    if not okBounds or not pos or not sz then
        return nil, nil
    end
    for _, pt in ipairs(candidates) do
        local x, y = pt[1], pt[2]
        local insideMenu = x >= (pos.X - 6) and x <= (pos.X + sz.X + 6)
            and y >= (pos.Y - 6) and y <= (pos.Y + sz.Y + 6)
        if not insideMenu then
            return x, y
        end
    end
    return nil, nil
end

local function resolveNetAttackRemotes()
    if cachedRegisterAttack and cachedRegisterAttack.Parent
        and cachedRegisterHit and cachedRegisterHit.Parent then
        return cachedRegisterAttack, cachedRegisterHit
    end
    local now = os.clock()
    if now - lastNetResolveTime < 1.5 then
        return cachedRegisterAttack, cachedRegisterHit
    end
    lastNetResolveTime = now

    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    if net then
        local ra = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
        local rh = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
        if ra and ra:IsA("RemoteEvent") and rh and rh:IsA("RemoteEvent") then
            cachedRegisterAttack = ra
            cachedRegisterHit = rh
        end
    end
    if (not cachedRegisterAttack or not cachedRegisterHit) and modules then
        for _, obj in ipairs(modules:GetDescendants()) do
            if obj:IsA("RemoteEvent") then
                if obj.Name == "RE/RegisterAttack" or obj.Name == "RegisterAttack" then
                    cachedRegisterAttack = obj
                elseif obj.Name == "RE/RegisterHit" or obj.Name == "RegisterHit" then
                    cachedRegisterHit = obj
                end
            end
        end
    end
    return cachedRegisterAttack, cachedRegisterHit
end

local customRigMobCache = setmetatable({}, {__mode = "k"})
local function isSeaOrCustomRigMob(mob)
    if not mob or not mob.Parent then return false end
    local cached = customRigMobCache[mob]
    if cached ~= nil then return cached end
    local low = string.lower(tostring(mob.Name or ""))
    local isCustom = false
    if low:find("piranha", 1, true) or low:find("shark", 1, true) or low:find("terrorshark", 1, true)
        or low:find("terror shark", 1, true) or low:find("seabeast", 1, true) or low:find("sea beast", 1, true)
        or low:find("leviathan", 1, true) or low:find("fish crew", 1, true) or low:find("haunted crew", 1, true)
        or low:find("frozen watcher", 1, true) or low:find("golem", 1, true) or low:find("brigade", 1, true)
        or low:find("ghost ship", 1, true) or low:find("ghostship", 1, true) or low:find("fishboat", 1, true) then
        isCustom = true
    else
        for _, ch in ipairs(mob:GetChildren()) do
            if ch:IsA("MeshPart") and ch.Transparency < 0.85 then
                isCustom = true
                break
            end
        end
    end
    customRigMobCache[mob] = isCustom
    return isCustom
end

local function getMobRootPart(mob)
    if not mob then return nil end
    return mob:FindFirstChild("HumanoidRootPart")
        or mob:FindFirstChild("RootPart")
        or mob:FindFirstChild("Hitbox")
        or mob:FindFirstChild("Torso")
        or mob:FindFirstChild("UpperTorso")
        or mob.PrimaryPart
        or mob:FindFirstChildWhichIsA("BasePart")
end

local function collectNetHitTargets(primaryTarget, charRoot, maxRange, maxTargets)
    local hitTargets = {}
    local seen = {}
    local primaryPart = nil
    local cap = maxTargets or 8

    local function tryAddEnemy(mob)
        if not mob or seen[mob] or not mob.Parent then return end
        local hum = mob:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local part = nil
        if isSeaOrCustomRigMob(mob) then
            part = getMobRootPart(mob)
        else
            part = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("Head") or getMobRootPart(mob)
        end
        if not part or not part:IsA("BasePart") then return end
        if charRoot and (part.Position - charRoot.Position).Magnitude > maxRange then return end
        seen[mob] = true
        if not primaryPart then primaryPart = part end
        table.insert(hitTargets, {mob, part})
    end

    tryAddEnemy(primaryTarget)

    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        for _, mob in ipairs(enemiesFolder:GetChildren()) do
            if #hitTargets >= cap then break end
            tryAddEnemy(mob)
        end
    end

    return primaryPart, hitTargets
end

-- Ưu tiên bộ điều khiển chiến đấu thật + Net RE/RegisterHit chuẩn Update 24–30 (không chặn luồng bằng task.wait).
local nextAttackJitter = 0
local virtualTapBusy = false
local lastVirtualTapAt = 0
local bringAnchorTarget = nil
local bringAnchorCFrame = nil
local activeBringName = nil
local lastBringRunAt = 0
RuntimeEnv.HAOTOOL_GHOST_MOBS = setmetatable({}, {__mode = "k"})

local bossEntityCache = setmetatable({}, {__mode = "k"})
local lastDismissPromptAt = 0

local function isBossEntity(mob)
    if not mob or not mob.Parent then return false end
    local cached = bossEntityCache[mob]
    if cached ~= nil then return cached end
    local name = tostring(mob.Name or "")
    local humForTag = mob:FindFirstChildOfClass("Humanoid")
    local dispTag = humForTag and tostring(humForTag.DisplayName or "") or ""
    local result = false
    if name:find("[Boss]", 1, true) or name:find("[Raid Boss]", 1, true) or name:find("[Trùm", 1, true)
        or dispTag:find("[Boss]", 1, true) or dispTag:find("[Raid Boss]", 1, true) or dispTag:find("[Trùm", 1, true) then
        result = true
    else
        local low = string.lower(name)
        if low:find("indra", 1, true) or low:find("jeremy", 1, true) or low:find("don swan", 1, true)
            or low:find("order", 1, true) or low:find("darkbeard", 1, true) or low:find("cursed captain", 1, true)
            or low:find("ice admiral", 1, true) or low:find("saber expert", 1, true) or low:find("fajita", 1, true)
            or low:find("diablo", 1, true) or low:find("deandre", 1, true) or low:find("urban", 1, true)
            or low:find("longma", 1, true) or low:find("cake queen", 1, true) or low:find("beautiful pirate", 1, true)
            or low:find("captain elephant", 1, true) or low:find("island empress", 1, true) or low:find("hydra leader", 1, true)
            or low:find("soul reaper", 1, true) or low:find("dough king", 1, true) or low:find("cake prince", 1, true)
            or low:find("tyrant", 1, true) or low:find("cursed skeleton", 1, true) or low:find("terrorshark", 1, true)
            or low:find("terror shark", 1, true) or low:find("cá mập kinh hoàng", 1, true)
            or low:find("seabeast", 1, true) or low:find("sea beast", 1, true) or low:find("leviathan", 1, true) then
            result = true
        else
            local bossTable = WorldSea == 1 and BossesSea1 or (WorldSea == 2 and BossesSea2 or BossesSea3)
            if type(bossTable) == "table" then
                for _, entry in ipairs(bossTable) do
                    local bLow = string.lower(tostring(entry.Name or ""))
                    if bLow ~= "" and (low == bLow or low:find(bLow, 1, true)) then
                        result = true
                        break
                    end
                end
            end
            if not result then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                -- Quái thường Sea 3 (Lv 2000–2725, VD: Grand Devotee ~28.765 HP) KHÔNG phải Boss!
                -- Chỉ nhận diện Boss theo MaxHealth khi >= 65.000 HP để BringMob & FreezeMob hoạt động đầy đủ trên Đảo Ngầm!
                if hum and hum.MaxHealth >= 65000 then
                    result = true
                end
            end
        end
    end
    bossEntityCache[mob] = result
    return result
end

local function isValidAliveMob(mob)
    if not mob or not mob.Parent then return false end
    local isBoss = isBossEntity(mob)
    if not isBoss then
        local ghostUntil = RuntimeEnv.HAOTOOL_GHOST_MOBS[mob]
        if ghostUntil and os.clock() < ghostUntil then return false end
    end
    local hum = mob:FindFirstChildOfClass("Humanoid")
    local root = getMobRootPart(mob)
    if not hum or hum.Health <= 0 or not root then return false end
    local okState, st = pcall(function() return hum:GetState() end)
    if okState and st == Enum.HumanoidStateType.Dead then return false end
    -- Không áp dụng lọc Head/Torso ẩn lên Boss hoặc Quái biển/custom MeshPart (tránh mất khóa khi Boss dùng chiêu tàng hình/custom rig!)
    if (not isBoss) and (not isSeaOrCustomRigMob(mob)) then
        local head = mob:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            if head.Transparency >= 0.95 then return false end
            local maxHeadGap = isBoss and 36 or 16
            if (head.Position - root.Position).Magnitude >= maxHeadGap then return false end
        end
        local torso = mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Torso")
        if torso and torso:IsA("BasePart") and torso.Transparency >= 0.95 then return false end
    end
    return true
end

function attack()
    if type(RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME) == "function" and not RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME() then
        return false
    end
    local now = os.clock()
    if now < (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0) or now < (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) then
        return false
    end
    local delay = math.clamp(tonumber(_G.AttackDelay) or 0.03, 0.01, 0.50)
    if _G.SafetyMode then
        delay = math.max(delay, 0.04) + nextAttackJitter
    end
    if now - lastAttackTime < delay then return false end
    lastAttackTime = now
    nextAttackJitter = _G.SafetyMode and (math.random(4, 12) * 0.001) or 0
    -- Tự động bật khỏi ghế thuyền / ghế ngồi trước khi vào giao tranh (tránh bị khóa đòn đánh khi còn dính SeatWeld!)
    local myChar = Player.Character
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if myHum and (myHum.Sit or myHum.SeatPart ~= nil) then
        pcall(function()
            local sp = myHum.SeatPart
            local sw = sp and sp:FindFirstChild("SeatWeld")
            if sw then sw:Destroy() end
            myHum.Sit = false
            myHum:ChangeState(Enum.HumanoidStateType.Jumping)
            if myRoot then
                myRoot.CFrame = myRoot.CFrame + Vector3.new(0, 22, 0)
            end
        end)
    end

    checkHaki()

    if RuntimeEnv.HAOTOOL_TRIGGER_KEN_DODGE == true then
        RuntimeEnv.HAOTOOL_TRIGGER_KEN_DODGE = false
        if _G.AutoKen then
            pcall(activateObservation, false)
        end
    end

    if safeEvadingLowHP then
        lastAttackMethod = "Đang né (máu thấp)"
        return false
    end

    local target = activeFarmTarget
    local targetHumanoid = target and target:FindFirstChildOfClass("Humanoid")
    local targetRoot = target and getMobRootPart(target)
    if target ~= damageWatchTarget then
        damageWatchTarget = target
        damageWatchHealth = targetHumanoid and targetHumanoid.Health or nil
        damageWatchStartedAt = now
        lastConfirmedDamageAt = 0
    elseif targetHumanoid and damageWatchHealth and targetHumanoid.Health < damageWatchHealth then
        lastConfirmedDamageAt = now
    end
    if targetHumanoid then damageWatchHealth = targetHumanoid.Health end
    local noDamageFor = lastConfirmedDamageAt > 0
        and (now - lastConfirmedDamageAt) or (now - damageWatchStartedAt)

    local char = Player.Character
    if not char then return false end
    local charRoot = char:FindFirstChild("HumanoidRootPart")
    if targetRoot and charRoot and (targetRoot.Position - charRoot.Position).Magnitude > 75 then
        lastAttackMethod = (RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE == "skill_evade")
            and "Đang né chiêu Boss"
            or "Đang bay áp sát mục tiêu"
        return false
    end

    -- Chống kẹt quái ảo / xác chết desync (CHỈ áp dụng cho quái thường; TUYỆT ĐỐI không bỏ qua Boss/Elite Boss!)
    local targetIsBoss = target and isBossEntity(target) or false
    if targetIsBoss then
        -- Nếu đánh Boss > 1.2s chưa nhảy sát thương -> tự hạ xuống 14.5 studs; > 2.6s hạ xuống 11.5 studs bảo đảm trúng 100%!
        RuntimeEnv.HAOTOOL_BOSS_CLOSE_STAGE = (noDamageFor >= 2.6 and 2) or (noDamageFor >= 1.2 and 1) or 0
        RuntimeEnv.HAOTOOL_BOSS_CLOSE_RETRY = (noDamageFor >= 1.2)
    else
        RuntimeEnv.HAOTOOL_BOSS_CLOSE_STAGE = 0
        RuntimeEnv.HAOTOOL_BOSS_CLOSE_RETRY = false
    end
    local targetIsCustomSea = target and isSeaOrCustomRigMob(target) or false
    if target and (not isValidAliveMob(target) or ((not targetIsBoss) and (not targetIsCustomSea) and targetRoot and charRoot and (targetRoot.Position - charRoot.Position).Magnitude <= 55 and noDamageFor >= 4.5)) then
        if target and (not targetIsBoss) and (not targetIsCustomSea) then
            RuntimeEnv.HAOTOOL_GHOST_MOBS[target] = now + 25
        end
        clearFarmTarget()
        bringAnchorTarget = nil
        bringAnchorCFrame = nil
        lastAttackMethod = "Bỏ qua quái ảo / xác chết"
        return false
    end

    local humanoid = char:FindFirstChildOfClass("Humanoid")
    armSilentAttack(humanoid)
    if now - lastDismissPromptAt >= 0.45 then
        lastDismissPromptAt = now
        dismissFruitPromptDialog()
    end
    if now < (RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL or 0) then
        return false
    end
    local tool = char:FindFirstChildOfClass("Tool")
    -- TUYỆT ĐỐI không kích hoạt trái vật lý; chờ 0.55s cho FruitStorage cất kho xong rồi mới bỏ cầm để tránh xung đột RightGrip gây văng game!
    if tool and isPhysicalFruitTool(tool) then
        local seenAt = RuntimeEnv._physFruitHeldAt
        if not seenAt or RuntimeEnv._physFruitHeldRef ~= tool then
            RuntimeEnv._physFruitHeldRef = tool
            RuntimeEnv._physFruitHeldAt = now
            return false
        end
        if (now - seenAt) < 0.55 or now < (RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL or 0) then
            return false
        end
        if humanoid then pcall(function() humanoid:UnequipTools() end) end
        return false
    end
    if (not tool or isNonCombatUtilityTool(tool)) and equipWeapon then
        equipWeapon(_G.SelectWeapon or "Melee")
        tool = char:FindFirstChildOfClass("Tool")
    end
    -- Nếu đang đánh thường Boss/quái (không phải pha kết liễu chiêu Trái) mà trên tay là Portal (không có M1) -> tự đổi sang Melee/Sword để gây sát thương!
    if tool and (not RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING) and not isPhysicalFruitTool(tool) then
        local ln = string.lower(tool.Name)
        if ln:find("portal", 1, true) or ln:find("cổng", 1, true) then
            equipWeapon("Melee")
            tool = char:FindFirstChildOfClass("Tool")
        end
    end
    if not tool or isPhysicalFruitTool(tool) or isNonCombatUtilityTool(tool) then
        lastAttackMethod = "Không tìm thấy vũ khí hợp lệ trong Balo"
        return false
    end

    local methods = {}

    -- 1. Đường Net đánh AOE nhanh chuẩn Blox Fruits v24–v30 (đánh toàn bộ quái đã gom cùng lúc)
    local netCooldown = _G.SafetyMode and math.max(delay, 0.045) or math.max(delay, 0.015)
    if now - lastNetAttackTime >= netCooldown then
        local registerAttack, registerHit = resolveNetAttackRemotes()
        local sendHitsFn = resolveSendHitsFunction()
        if registerAttack and (sendHitsFn or registerHit) then
            local netRange = _G.SafetyMode and 70 or 85
            local netCap = _G.SafetyMode and 12 or 20
            local primaryPart, hitTargets = collectNetHitTargets(target, charRoot, netRange, netCap)
            if primaryPart and #hitTargets > 0 then
                lastNetAttackTime = now
                local firedSendHits = false
                if sendHitsFn then
                    local okSH = pcall(function()
                        registerAttack:FireServer(0)
                        sendHitsFn(primaryPart, hitTargets)
                    end)
                    if okSH then
                        firedSendHits = true
                        table.insert(methods, "SendHits(" .. #hitTargets .. ")")
                    else
                        cachedSendHitsFn = nil
                    end
                end
                if not firedSendHits and registerHit then
                    local netOk = pcall(function()
                        registerAttack:FireServer(0)
                        registerHit:FireServer(primaryPart, hitTargets)
                    end)
                    if netOk then table.insert(methods, "NetHit(" .. #hitTargets .. ")") end
                end
            end
        end
    end

    -- 2. Bộ điều khiển chiến đấu (CombatFramework nếu bản game còn hỗ trợ)
    local controller = resolveCombatController(false)
    if controller then
        local controllerOk = pcall(function()
            controller.attacking = false
            controller.blocking = false
            controller.timeToNextAttack = 0
            controller.timeToNextBlock = 0
            controller.hitboxMagnitude = math.max(tonumber(controller.hitboxMagnitude) or 0, 75)
            local controllerAttack = controller.attack or controller.Attack
            if type(controllerAttack) == "function" then controllerAttack(controller) end
        end)
        if controllerOk then
            table.insert(methods, "Controller")
        else
            combatControllerCache = nil
        end
    end

    -- 3. Kích hoạt Tool trực tiếp + LeftClickRemote (cho vũ khí/trái mới)
    local toolOk = pcall(function() tool:Activate() end)
    if toolOk then table.insert(methods, "Tool") end

    local leftClickRemote = tool:FindFirstChild("LeftClickRemote")
    if leftClickRemote and leftClickRemote:IsA("RemoteEvent") and targetRoot then
        local leftClickOk = pcall(function()
            local direction = targetRoot.Position - char:GetPivot().Position
            if direction.Magnitude > 0 then direction = direction.Unit end
            leftClickRemote:FireServer(direction, 1)
        end)
        if leftClickOk then table.insert(methods, "ToolRemote") end
    end

    -- 4. VirtualUser + VIM Touch/Click: TUYỆT ĐỐI KHÔNG BẮN KHI MENU ĐANG MỞ (kiểm tra cả cờ lẫn Window.Root.Visible!)
    local menuIsOpen = (type(RuntimeEnv.HAOTOOL_IS_MENU_OPEN) == "function" and RuntimeEnv.HAOTOOL_IS_MENU_OPEN())
        or (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true)
    local menuClosedAt = tonumber(RuntimeEnv.HAOTOOL_MENU_CLOSED_AT) or 0
    local menuSafelyHidden = (not menuIsOpen) and ((now - menuClosedAt) >= 0.45)
    local alreadyDamaging = lastConfirmedDamageAt > 0 and (now - lastConfirmedDamageAt) < 0.85
    if menuSafelyHidden and not alreadyDamaging and not virtualTapBusy and (now - lastVirtualTapAt) >= 0.12
        and not userPointerActive and now >= manualPointerPauseUntil
        and not UserInputService:GetFocusedTextBox() then
        virtualTapBusy = true
        lastVirtualTapAt = now
        local needTapFallback = noDamageFor >= 0.35
        task.spawn(function()
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
                or os.clock() < (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0)
                or os.clock() < (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) then
                virtualTapBusy = false
                return
            end
            sendingVirtualAttack = true
            RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
            pcall(function()
                local camera = workspace.CurrentCamera
                local cameraCFrame = camera and camera.CFrame or CFrame.new()
                VirtualUser:Button1Down(Vector2.new(0, 0), cameraCFrame)
                task.wait(0.01)
                VirtualUser:Button1Up(Vector2.new(0, 0), cameraCFrame)
            end)
            if needTapFallback and RuntimeEnv.HAOTOOL_MENU_VISIBLE ~= true
                and os.clock() >= (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0)
                and os.clock() >= (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) then
                local camera = workspace.CurrentCamera
                local size = camera and camera.ViewportSize or Vector2.new(800, 600)
                local tx, ty = math.floor(size.X * 0.68), math.floor(size.Y * 0.28)
                pcall(function()
                    if UserInputService.TouchEnabled then
                        VirtualInputManager:SendTouchEvent(1, 0, tx, ty)
                        task.wait(0.015)
                        VirtualInputManager:SendTouchEvent(1, 2, tx, ty)
                    else
                        VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 0)
                        task.wait(0.01)
                        VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 0)
                    end
                end)
            end
            RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
            sendingVirtualAttack = false
            virtualTapBusy = false
        end)
        table.insert(methods, needTapFallback and (UserInputService.TouchEnabled and "Touch" or "VIM") or "VU")
    end

    local damageState = lastConfirmedDamageAt > 0 and now - lastConfirmedDamageAt < 1
        and "Damage OK" or string.format("chờ damage %.1fs", noDamageFor)
    lastAttackMethod = damageState .. " • " .. (#methods > 0 and table.concat(methods, "+") or "không có đường đánh")
    return #methods > 0
end-- ====== Auto Skill (dùng Z, X, C, V) ======
local lastSkillTime = 0
function useSkills(_force)
    -- Luôn tôn trọng công tắc "Tự dùng kỹ năng" trong Menu: tắt = chỉ đánh thường M1 kể cả với Boss!
    if not _G.AutoSkill then return end
    if skillSequenceBusy or userPointerActive or os.clock() < manualPointerPauseUntil
        or UserInputService:GetFocusedTextBox() then return end

    local cooldown = math.max(0.5, tonumber(_G.SkillCooldown) or 1.5)
    if os.clock() - lastSkillTime < cooldown then return end
    lastSkillTime = os.clock()
    skillSequenceBusy = true

    task.spawn(function()
        runFeature("Auto Skill", function()
            local keys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V}
            for _, key in ipairs(keys) do
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                if userPointerActive or UserInputService:GetFocusedTextBox() then break end
                RuntimeEnv.HAOTOOL_LAST_SELF_SKILL_AT = os.clock()
                VirtualInputManager:SendKeyEvent(true, key, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, key, false, game)
                task.wait(0.12)
            end
        end)
        skillSequenceBusy = false
    end)
end

-- ====== Nhận diện chuẩn Tool vũ khí & Trái Ác Quỷ (hỗ trợ đầy đủ Tiếng Anh + Tiếng Việt Update 30, loại trừ Tool phụ trợ!) ======
local VN_MELEE_KEYWORDS = {
    "chiến đấu", "chien dau", "chân đen", "chan den", "bước chân tối", "buoc chan toi", "hắc cước", "hac cuoc",
    "điện", "dien", "karate người cá", "karate nguoi ca", "kung fu nước", "kung fu nuoc",
    "hơi thở rồng", "hoi tho rong", "vuốt rồng", "vuot rong", "long trảo", "long trao",
    "siêu nhân", "sieu nhan", "tử cước", "tu cuoc", "bước chân tử thần", "buoc chan tu than",
    "lôi trảo", "loi trao", "móng vuốt điện", "mong vuot dien",
    "thần quyền", "than quyen", "thần nhân", "than nhan", "huyết thuật", "huyet thuat", "nghệ thuật máu", "nghe thuat mau",
}

local VN_SWORD_KEYWORDS = {
    "kiếm", "kiem", "đao", "dao", "lưỡi kiếm", "luoi kiem", "lưỡi hái", "luoi hai",
    "đinh ba", "dinh ba", "cưa cá mập", "cua ca map", "gậy trọng lực", "gay trong luc", "gậy linh hồn", "gay linh hon",
    "song kiếm", "song kiem", "tam kiếm", "tam kiem", "song móc", "song moc", "móc đôi", "moc doi",
    "đèn cáo", "den cao", "mỏ neo", "mo neo", "chùy", "chuy", "ống sắt", "ong sat", "dao găm", "dao gam",
    "trường kiếm", "truong kiem", "tàn kiếm", "tan kiem",
}

local VN_GUN_KEYWORDS = {
    "súng", "sung", "ná", "na ", "đại bác", "dai bac", "pháo", "phao",
    "cung", "đàn", "dan ", "guitar", "bazooka", "kabucha", "rifle", "slingshot", "flintlock", "musket", "cannon", "bow",
}

local function isMeleeToolObj(tool)
    if not tool or not tool:IsA("Tool") or isPhysicalFruitTool(tool) or isNonCombatUtilityTool(tool) then return false end
    local n = tostring(tool.Name or "")
    local t = tostring(tool.ToolTip or "")
    local ln, lt = string.lower(n), string.lower(t)
    if lt == "melee" or lt:find("melee", 1, true) ~= nil
        or lt:find("cận chiến", 1, true) ~= nil or lt:find("can chien", 1, true) ~= nil
        or lt:find("võ", 1, true) ~= nil then
        return true
    end
    if table.find(MeleeNames, n) ~= nil or ln == "combat"
        or ln:find("combat", 1, true) ~= nil or ln:find("style", 1, true) ~= nil then
        return true
    end
    return matchesAnyToolKw(ln, VN_MELEE_KEYWORDS)
end

local function isSwordToolObj(tool)
    if not tool or not tool:IsA("Tool") or isPhysicalFruitTool(tool) or isNonCombatUtilityTool(tool) then return false end
    local n = tostring(tool.Name or "")
    local t = tostring(tool.ToolTip or "")
    local ln, lt = string.lower(n), string.lower(t)
    if lt == "sword" or lt:find("sword", 1, true) ~= nil
        or lt:find("kiếm", 1, true) ~= nil or lt:find("kiem", 1, true) ~= nil then
        return true
    end
    if table.find(SwordNames, n) ~= nil or ln:find("sword", 1, true) ~= nil
        or ln:find("blade", 1, true) ~= nil or ln:find("katana", 1, true) ~= nil then
        return true
    end
    return matchesAnyToolKw(ln, VN_SWORD_KEYWORDS)
end

local function isGunToolObj(tool)
    if not tool or not tool:IsA("Tool") or isPhysicalFruitTool(tool) or isNonCombatUtilityTool(tool) then return false end
    local n = tostring(tool.Name or "")
    local t = tostring(tool.ToolTip or "")
    local ln, lt = string.lower(n), string.lower(t)
    if lt == "gun" or lt:find("gun", 1, true) ~= nil
        or lt:find("súng", 1, true) ~= nil or lt:find("sung", 1, true) ~= nil then
        return true
    end
    if table.find(GunNames, n) ~= nil then
        return true
    end
    return matchesAnyToolKw(ln, VN_GUN_KEYWORDS)
end

local function isBloxFruitPowerTool(tool)
    if not tool or not tool:IsA("Tool") or isPhysicalFruitTool(tool) or isNonCombatUtilityTool(tool) then return false end
    local tTip = tostring(tool.ToolTip or "")
    local lowTip = string.lower(tTip)
    if tTip == "Blox Fruit" or lowTip:find("blox fruit", 1, true) ~= nil
        or lowTip:find("trái blox", 1, true) ~= nil or lowTip:find("trai blox", 1, true) ~= nil
        or lowTip:find("trái ác quỷ", 1, true) ~= nil or lowTip:find("trai ac quy", 1, true) ~= nil then
        return true
    end
    if isMeleeToolObj(tool) or isSwordToolObj(tool) or isGunToolObj(tool) then
        return false
    end
    -- Mọi vũ khí Trái Ác Quỷ đã ăn trong Blox Fruits đều chứa IntValue/NumberValue "Level" (Thông thạo)
    if tool:FindFirstChild("Level") then
        return true
    end
    return false
end

local function isPortalFruitTool(tool)
    if not tool then return false end
    local ln = string.lower(tostring(tool.Name or ""))
    return ln:find("portal", 1, true) ~= nil or ln:find("cổng không gian", 1, true) ~= nil or ln:find("cong khong gian", 1, true) ~= nil
end

local function isUsableM1CombatTool(tool)
    if not tool or not tool:IsA("Tool") or isPhysicalFruitTool(tool) or isNonCombatUtilityTool(tool) then
        return false
    end
    if isMeleeToolObj(tool) or isSwordToolObj(tool) then
        return true
    end
    if isBloxFruitPowerTool(tool) and not isPortalFruitTool(tool) then
        return true
    end
    return false
end

local function findBloxFruitPowerTool()
    local char = Player.Character
    if char then
        local eq = char:FindFirstChildOfClass("Tool")
        if eq and isBloxFruitPowerTool(eq) then return eq, true end
    end
    local bp = Player:FindFirstChild("Backpack")
    if bp then
        for _, tool in ipairs(bp:GetChildren()) do
            if isBloxFruitPowerTool(tool) then
                return tool, false
            end
        end
    end
    return nil, false
end
RuntimeEnv.HAOTOOL_FIND_FRUIT_TOOL = findBloxFruitPowerTool

-- ====== Trang bị vũ khí theo loại (hỗ trợ Tiếng Việt/Tiếng Anh & CHỐNG đổi qua lại mỗi 0.5s!) ======
equipWeapon = function(weaponType)
    if os.clock() < (RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL or 0) then return end
    pcall(function()
        local char = Player.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local backpack = Player:FindFirstChild("Backpack")
        if not char or not humanoid then return end

        weaponType = weaponType or _G.SelectWeapon or "Melee"

        -- Nếu nhân vật đã cầm đúng loại vũ khí trên tay (KHÔNG BAO GIỜ chấp nhận trái vật lý hay Tool phụ trợ!)
        local equipped = char:FindFirstChildOfClass("Tool")
        if equipped and not isPhysicalFruitTool(equipped) and not isNonCombatUtilityTool(equipped) then
            local isMatch = false
            if weaponType == "Melee" and isMeleeToolObj(equipped) then isMatch = true end
            if weaponType == "Sword" and isSwordToolObj(equipped) then isMatch = true end
            if weaponType == "Gun" and isGunToolObj(equipped) then isMatch = true end
            if weaponType == "Blox Fruit" and isBloxFruitPowerTool(equipped) then isMatch = true end
            if isMatch then return end
        elseif equipped and (isPhysicalFruitTool(equipped) or isNonCombatUtilityTool(equipped)) then
            pcall(function() humanoid:UnequipTools() end)
            equipped = nil
        end

        -- Tìm trong Backpack vũ khí khớp với loại được chọn (bỏ qua hoàn toàn trái vật lý & Tool phụ trợ!)
        if backpack then
            for _, tool in ipairs(backpack:GetChildren()) do
                if tool:IsA("Tool") and not isPhysicalFruitTool(tool) and not isNonCombatUtilityTool(tool) then
                    local match = false
                    if weaponType == "Melee" and isMeleeToolObj(tool) then match = true end
                    if weaponType == "Sword" and isSwordToolObj(tool) then match = true end
                    if weaponType == "Gun" and isGunToolObj(tool) then match = true end
                    if weaponType == "Blox Fruit" and isBloxFruitPowerTool(tool) then match = true end

                    if match then
                        humanoid:EquipTool(tool)
                        return
                    end
                end
            end

            -- Nếu yêu cầu Blox Fruit nhưng chưa ăn trái nào thì không tự chuyển về Melee/Sword
            if weaponType == "Blox Fruit" then return end

            -- QUAN TRỌNG: Nếu đang cầm sẵn 1 vũ khí M1 hợp lệ (Cận chiến / Kiếm) mà không tìm thấy loại phụ -> GIỮ NGUYÊN, TUYỆT ĐỐI KHÔNG đổi qua lại mỗi 0.5s!
            if equipped and isUsableM1CombatTool(equipped) then
                return
            end

            -- Fallback theo thứ tự ưu tiên chặt: Melee -> Sword -> vũ khí thật có Level (KHÔNG BAO GIỜ cầm Tool / Khăn / Lõi Năng Lượng!)
            for _, tool in ipairs(backpack:GetChildren()) do
                if isMeleeToolObj(tool) then
                    humanoid:EquipTool(tool)
                    return
                end
            end
            for _, tool in ipairs(backpack:GetChildren()) do
                if isSwordToolObj(tool) then
                    humanoid:EquipTool(tool)
                    return
                end
            end
            for _, tool in ipairs(backpack:GetChildren()) do
                if isUsableM1CombatTool(tool) then
                    humanoid:EquipTool(tool)
                    return
                end
            end
        end
    end)
end

-- Chuẩn hóa tên model (có cache O(1) giới hạn dung lượng để chạy nhiều giờ không phình RAM)
local normalizedNameCache = {}
local normalizedNameCount = 0
function normalizeMobName(name)
    local key = tostring(name or "")
    local cached = normalizedNameCache[key]
    if cached ~= nil then return cached end
    if normalizedNameCount >= 320 then
        table.clear(normalizedNameCache)
        normalizedNameCount = 0
    end
    local normalized = string.lower(key)
    normalized = normalized:gsub("%s*%[lv%.?%s*%d+%]%s*", "")
    normalized = normalized:gsub("%s*%[cấp%.?%s*%d+%]%s*", "")
    normalized = normalized:gsub("%s*%[cap%.?%s*%d+%]%s*", "")
    normalized = normalized:gsub("%s*%[raid boss%]%s*", "")
    normalized = normalized:gsub("%s*%[boss%]%s*", "")
    normalized = normalized:gsub("^the%s+", "")
    normalized = normalized:gsub("^%s+", ""):gsub("%s+$", "")
    normalized = normalized:gsub("%s+", " ")
    normalizedNameCache[key] = normalized
    normalizedNameCount = normalizedNameCount + 1
    return normalized
end
RuntimeEnv.HAOTOOL_TRIM_NAME_CACHE = function()
    table.clear(normalizedNameCache)
    normalizedNameCount = 0
end

function mobNameMatches(actualName, wantedName)
    if not actualName or not wantedName or wantedName == "" then return false end
    return normalizeMobName(actualName) == normalizeMobName(wantedName)
end


-- ====== Khóa và gom quái có thể hoàn nguyên (tối ưu 0 lag vật lý) ======
local frozenMobStates = setmetatable({}, {__mode = "k"})
local lastSimRadiusAt = 0

local function grantSimulationRadius()
    local now = os.clock()
    if now - lastSimRadiusAt < 0.75 then return end
    lastSimRadiusAt = now
    pcall(function()
        if sethiddenproperty then
            sethiddenproperty(Player, "MaxSimulationRadius", math.huge)
            sethiddenproperty(Player, "SimulationRadius", math.huge)
        elseif setsimulationradius then
            setsimulationradius(math.huge, math.huge)
        end
    end)
end

local function freezeMob(mob)
    if not mob or not mob.Parent then return end
    -- Boss và nhân vật người chơi dùng vật lý phía server: tuyệt đối KHÔNG khóa WalkSpeed/ghi đè hitbox của họ!
    if isBossEntity(mob) or Players:GetPlayerFromCharacter(mob) ~= nil then return end

    local humanoid = mob:FindFirstChildOfClass("Humanoid")
    local rootPart = mob:FindFirstChild("HumanoidRootPart")
    if not humanoid or not rootPart or humanoid.Health <= 0 then return end

    if not frozenMobStates[mob] then
        frozenMobStates[mob] = {
            WalkSpeed = humanoid.WalkSpeed,
            JumpPower = humanoid.JumpPower,
            AutoRotate = humanoid.AutoRotate,
            PlatformStand = humanoid.PlatformStand,
            Anchored = rootPart.Anchored,
            CanCollide = rootPart.CanCollide,
            Size = rootPart.Size,
        }
    end

    if rootPart.CanCollide then rootPart.CanCollide = false end
    rootPart.AssemblyLinearVelocity = Vector3.zero
    rootPart.AssemblyAngularVelocity = Vector3.zero

    -- Chỉ ghi lại Size khi thực sự khác (tránh dựng lại vật lý broadphase mỗi frame gây lag)
    local farmHeight = math.abs(tonumber(_G.FarmHeight) or 24)
    local hitboxLimit = _G.SafetyMode and 22 or 60
    local hitboxSize = math.clamp(tonumber(_G.HitboxSize) or 14, 4, hitboxLimit)
    local verticalSize = math.clamp(farmHeight * 2.5 + 24, hitboxSize, 100)
    local desiredSize = Vector3.new(hitboxSize, verticalSize, hitboxSize)
    if rootPart.Size ~= desiredSize then
        rootPart.Size = desiredSize
    end

    if _G.FreezeTarget then
        if humanoid.WalkSpeed ~= 0 then humanoid.WalkSpeed = 0 end
        if humanoid.JumpPower ~= 0 then humanoid.JumpPower = 0 end
        if humanoid.AutoRotate then humanoid.AutoRotate = false end
        if humanoid.PlatformStand then humanoid.PlatformStand = false end
        if rootPart.Anchored then rootPart.Anchored = false end
    end
end

restoreFrozenMobs = function()
    for mob, state in pairs(frozenMobStates) do
        pcall(function()
            if mob and mob.Parent then
                local humanoid = mob:FindFirstChildOfClass("Humanoid")
                local rootPart = mob:FindFirstChild("HumanoidRootPart")
                if humanoid then
                    humanoid.WalkSpeed = state.WalkSpeed
                    humanoid.JumpPower = state.JumpPower
                    humanoid.AutoRotate = state.AutoRotate
                    humanoid.PlatformStand = state.PlatformStand
                end
                if rootPart then
                    rootPart.CanCollide = state.CanCollide
                    rootPart.Anchored = state.Anchored
                    rootPart.Size = state.Size
                end
            end
        end)
        frozenMobStates[mob] = nil
    end
end

local function bringMobsNear(targetName, centerCFrame, force)
    if not _G.BringMob then return end
    local now = os.clock()
    -- 10 lần/giây đủ giữ quái dính chặt & giảm 60% tải ghi CFrame vật lý trên điện thoại!
    if not force and (now - lastBringRunAt) < 0.10 then return end
    lastBringRunAt = now
    pcall(function()
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return end
        grantSimulationRadius()

        local radiusLimit = _G.SafetyMode and 550 or 1000
        local radius = math.clamp(tonumber(_G.BringRadius) or 420, 50, radiusLimit)
        local primaryName = activeFarmTarget and activeFarmTarget.Name or targetName
        local wantedNorm = normalizeMobName(targetName or primaryName)
        local primaryNorm = normalizeMobName(primaryName)
        local charRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        local centerPos = centerCFrame.Position
        local playerPos = charRoot and charRoot.Position or centerPos

        for _, mob in ipairs(enemies:GetChildren()) do
            if isValidAliveMob(mob) and not isBossEntity(mob) then
                local humanoid = mob:FindFirstChildOfClass("Humanoid")
                local rootPart = getMobRootPart(mob)
                local mobNorm = normalizeMobName(mob.Name)
                local matched = (mob == activeFarmTarget)
                    or (wantedNorm ~= "" and (mobNorm == wantedNorm or mobNorm:find(wantedNorm, 1, true)))
                    or (primaryNorm ~= "" and (mobNorm == primaryNorm or mobNorm:find(primaryNorm, 1, true)))
                if matched and humanoid and rootPart then
                    local distToAnchor = (rootPart.Position - centerPos).Magnitude
                    local distToPlayer = (rootPart.Position - playerPos).Magnitude
                    if distToAnchor <= radius or distToPlayer <= radius or mob == activeFarmTarget then
                        freezeMob(mob)
                        if distToAnchor > 2.5 then
                            rootPart.CFrame = centerCFrame
                            rootPart.AssemblyLinearVelocity = Vector3.zero
                            rootPart.AssemblyAngularVelocity = Vector3.zero
                        end
                    end
                end
            end
        end
    end)
end

function engageTarget(target, targetName, weaponType, forceSkills, skipFruitFinish)
    if not target or not target.Parent then
        clearFarmTarget()
        bringAnchorTarget = nil
        bringAnchorCFrame = nil
        activeBringName = nil
        return false
    end

    -- Tự động bật khỏi ghế thuyền / ghế ngồi trước khi vào giao tranh (tránh bị khóa đòn đánh khi còn dính SeatWeld!)
    local myChar = Player.Character
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if myHum and (myHum.Sit or myHum.SeatPart ~= nil) then
        pcall(function()
            local sp = myHum.SeatPart
            local sw = sp and sp:FindFirstChild("SeatWeld")
            if sw then sw:Destroy() end
            myHum.Sit = false
            myHum:ChangeState(Enum.HumanoidStateType.Jumping)
            if myRoot then
                myRoot.CFrame = myRoot.CFrame + Vector3.new(0, 22, 0)
            end
        end)
    end

    checkHaki()

    local humanoid = target:FindFirstChildOfClass("Humanoid")
    local targetRoot = getMobRootPart(target)
    if not isValidAliveMob(target) or not humanoid or not targetRoot then
        clearFarmTarget()
        bringAnchorTarget = nil
        bringAnchorCFrame = nil
        activeBringName = nil
        return false
    end

    holdFarmTarget(target)

    local isNewTarget = (target ~= bringAnchorTarget or not bringAnchorCFrame)
    if isNewTarget then
        bringAnchorTarget = target
        -- Nếu gom quái đang bật, chọn điểm neo tại vị trí mục tiêu (và luôn đồng bộ nếu quái bị đẩy lệch)
        bringAnchorCFrame = CFrame.new(targetRoot.Position)
    elseif (targetRoot.Position - bringAnchorCFrame.Position).Magnitude > 140 then
        bringAnchorCFrame = CFrame.new(targetRoot.Position)
    end
    activeBringName = targetName or target.Name

    local now = os.clock()
    if isNewTarget or now - lastCombatMaintenance >= 0.12 then
        freezeMob(target)
        bringMobsNear(activeBringName, bringAnchorCFrame, isNewTarget)
        lastPreparedTarget = target
        lastCombatMaintenance = now
    end

    local curModeNow = getActiveMovementMode and getActiveMovementMode() or nil
    local fruitFinishAllowedHere = (_G.FruitFinisherUniversal == true)
        and curModeNow ~= "fighting_style" and curModeNow ~= "sword_quest" and curModeNow ~= "obs"

    if (not skipFruitFinish) and fruitFinishAllowedHere
        and type(RuntimeEnv.HAOTOOL_FRUIT_FINISH_STEP) == "function" then
        if RuntimeEnv.HAOTOOL_FRUIT_FINISH_STEP(target, weaponType or _G.SelectWeapon) then
            return true
        end
        -- Khi đang ở Pha 1 rút máu của chế độ kết liễu Trái: giới hạn 1 đòn/0.22s để không đánh lố giết chết quái bằng Melee/Kiếm!
        local nowHit = os.clock()
        if (nowHit - (RuntimeEnv._lastFruitPrepHitAt or 0)) < 0.22 then
            return true
        end
        RuntimeEnv._lastFruitPrepHitAt = nowHit
    elseif (not skipFruitFinish) and curModeNow ~= "fruit_mastery" then
        -- Đảm bảo cờ kết liễu Trái cũ KHÔNG BAO GIỜ bị dính sang Auto Kiếm / Elite Boss / Võ / Farm Boss!
        RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
        RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = false
        RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = false
    end

    -- Khóa cứng: chỉ chặn Melee/Kiếm khi thực sự đang ở chế độ Farm Level Trái / Kết liễu Trái hợp lệ!
    if RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING == true and (curModeNow == "fruit_mastery" or fruitFinishAllowedHere) then
        return true
    end

    if now - lastEquipCheck >= 0.5 then
        local desiredWep = weaponType or _G.SelectWeapon
        if desiredWep == "Blox Fruit" and not RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING then
            local fTool = findBloxFruitPowerTool and findBloxFruitPowerTool() or nil
            local fLow = fTool and string.lower(tostring(fTool.Name or "")) or ""
            if fLow:find("portal", 1, true) or fLow:find("cổng", 1, true) then
                desiredWep = "Melee"
            end
        end
        equipWeapon(desiredWep)
        lastEquipCheck = now
    end

    attack()
    if not (_G.AutoFarmFruitMastery == true or _G.FruitFinisherUniversal == true) then
        useSkills(forceSkills)
    end
    return true
end

-- Tấn công vật thể / đạo cụ không có Humanoid (Hộp Quà Noel, Shrine, Gas Conduit, Khối băng...)
do
    local lastPropHitAt = 0
    local lastPropSkillAt = 0
    local propComboStep = 1

    RuntimeEnv.HAOTOOL_ATTACK_PROP = function(ownerInst, aimPart, preferredWeapon, allowSkills)
        if type(RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME) == "function" and not RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME() then
            return false
        end
        local now = os.clock()
        if now < (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0)
            or now < (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0)
            or now < (RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL or 0) then
            return false
        end

        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hum or hum.Health <= 0 or not hrp then return false end

        if hum.Sit or hum.SeatPart ~= nil then
            pcall(function()
                local sp = hum.SeatPart
                local sw = sp and sp:FindFirstChild("SeatWeld")
                if sw then sw:Destroy() end
                hum.Sit = false
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end)
        end

        local part = (aimPart and aimPart:IsA("BasePart") and aimPart.Parent) and aimPart or getMobRootPart(ownerInst)
        if not part or not part.Parent then return false end

        clearFarmTarget()
        farmState = "idle"
        setNoclip(true)

        local wbv = hrp:FindFirstChild("HAOTOOL_WaitHoverBV")
        if wbv then pcall(function() wbv:Destroy() end) end
        local bv = hrp:FindFirstChild("HAOTOOL_FlightBV")
        if not bv then
            bv = Instance.new("BodyVelocity")
            bv.Name = "HAOTOOL_FlightBV"
            bv.Parent = hrp
        end
        bv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
        bv.Velocity = Vector3.zero

        local aimPos = part.Position + Vector3.new(0, math.min(1.8, math.max(0.4, part.Size.Y * 0.25)), 0)
        local reach = math.clamp(math.min(part.Size.X, part.Size.Z) * 0.5 + 2.0, 2.5, 4.2)
        local offset = Vector3.new(hrp.Position.X - part.Position.X, 0, hrp.Position.Z - part.Position.Z)
        local horizDir = offset.Magnitude > 0.25 and offset.Unit or Vector3.new(0, 0, 1)
        local standPos = Vector3.new(
            part.Position.X + horizDir.X * reach,
            math.max(aimPos.Y, part.Position.Y + 0.8),
            part.Position.Z + horizDir.Z * reach
        )
        hrp.CFrame = CFrame.lookAt(standPos, aimPos)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero

        checkHaki()
        local desiredWep = preferredWeapon or _G.SelectWeapon or "Melee"
        if desiredWep == "Blox Fruit" then
            local fTool = findBloxFruitPowerTool and findBloxFruitPowerTool() or nil
            local fLow = fTool and string.lower(tostring(fTool.Name or "")) or ""
            if fLow:find("portal", 1, true) or fLow:find("cổng", 1, true) then
                desiredWep = "Melee"
            end
        end
        equipWeapon(desiredWep)
        local tool = char:FindFirstChildOfClass("Tool")
        if not tool or isPhysicalFruitTool(tool) or isNonCombatUtilityTool(tool) then
            equipWeapon("Melee")
            tool = char:FindFirstChildOfClass("Tool")
        end
        if not tool or isPhysicalFruitTool(tool) or isNonCombatUtilityTool(tool) then
            return false
        end

        armSilentAttack(hum)
        pcall(function() tool:Activate() end)
        local lcr = tool:FindFirstChild("LeftClickRemote")
        if lcr and lcr:IsA("RemoteEvent") then
            local dv = part.Position - hrp.Position
            local unit = dv.Magnitude > 0.01 and dv.Unit or Vector3.new(0, 0, -1)
            pcall(function() lcr:FireServer(unit, propComboStep) end)
            propComboStep = (propComboStep % 4) + 1
        end

        local netCooldown = _G.SafetyMode and 0.08 or 0.05
        if (now - lastPropHitAt) >= netCooldown then
            lastPropHitAt = now
            local registerAttack, registerHit = resolveNetAttackRemotes()
            local sendHitsFn = resolveSendHitsFunction()
            if registerAttack and (sendHitsFn or registerHit) then
                local hitList = { { ownerInst or part, part } }
                if ownerInst and ownerInst ~= part then
                    for _, desc in ipairs(ownerInst:GetDescendants()) do
                        if desc:IsA("BasePart") and desc ~= part and #hitList < 8 then
                            table.insert(hitList, { ownerInst, desc })
                        end
                    end
                end
                pcall(function()
                    registerAttack:FireServer(0)
                    if sendHitsFn then
                        sendHitsFn(part, hitList)
                    elseif registerHit then
                        registerHit:FireServer(part, hitList)
                    end
                end)
            end
        end

        local tFn = (type(firetouchinterest) == "function" and firetouchinterest)
            or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
        if type(tFn) == "function" and part:FindFirstChildOfClass("TouchTransmitter") ~= nil then
            local limb = tool:FindFirstChild("Handle") or char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm") or hrp
            pcall(function()
                tFn(limb, part, 0)
                if limb ~= hrp then tFn(hrp, part, 0) end
                tFn(limb, part, 1)
                if limb ~= hrp then tFn(hrp, part, 1) end
            end)
        end

        local menuIsOpen = (type(RuntimeEnv.HAOTOOL_IS_MENU_OPEN) == "function" and RuntimeEnv.HAOTOOL_IS_MENU_OPEN())
            or (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true)
        if (not menuIsOpen) and ((now - (tonumber(RuntimeEnv.HAOTOOL_MENU_CLOSED_AT) or 0)) >= 0.45)
            and (not virtualTapBusy) and ((now - lastVirtualTapAt) >= 0.14)
            and not userPointerActive and now >= manualPointerPauseUntil
            and not UserInputService:GetFocusedTextBox() then
            virtualTapBusy = true
            lastVirtualTapAt = now
            task.spawn(function()
                sendingVirtualAttack = true
                RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
                pcall(function()
                    local cam = workspace.CurrentCamera
                    local cf = cam and cam.CFrame or CFrame.new()
                    VirtualUser:Button1Down(Vector2.new(0, 0), cf)
                    task.wait(0.01)
                    VirtualUser:Button1Up(Vector2.new(0, 0), cf)
                    local size = cam and cam.ViewportSize or Vector2.new(800, 600)
                    local tx, ty = math.floor(size.X * 0.68), math.floor(size.Y * 0.28)
                    if UserInputService.TouchEnabled then
                        VirtualInputManager:SendTouchEvent(1, 0, tx, ty)
                        task.wait(0.015)
                        VirtualInputManager:SendTouchEvent(1, 2, tx, ty)
                    else
                        VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 0)
                        task.wait(0.01)
                        VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 0)
                    end
                end)
                RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
                sendingVirtualAttack = false
                virtualTapBusy = false
            end)
        end

        if allowSkills and _G.AutoSkill and (now - lastPropSkillAt) >= 1.1 then
            lastPropSkillAt = now
            pcall(useSkills, true)
        end
        return true
    end
end

-- Vòng Fast Attack + Gom Quái tối ưu FPS (nhẹ CPU, không spam GC/vật lý)
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if farmState == "attacking" and activeFarmTarget and activeFarmTarget.Parent then
            local targetRoot = getMobRootPart(activeFarmTarget)
            local targetHum = activeFarmTarget:FindFirstChildOfClass("Humanoid")
            if targetRoot and targetHum and targetHum.Health > 0 then
                if _G.BringMob and bringAnchorCFrame then
                    bringMobsNear(activeBringName or activeFarmTarget.Name, bringAnchorCFrame, false)
                end
                -- Chỉ khóa Fast Attack nền bằng Melee/Kiếm khi THỰC SỰ đang trong chế độ Farm Level Trái hoặc Kết liễu Trái hợp lệ (KHÔNG khóa Auto Kiếm / Võ / Elite Boss)!
                local bgMode = getActiveMovementMode and getActiveMovementMode() or nil
                local fruitComboActive = (bgMode == "fruit_mastery")
                    or ((_G.FruitFinisherUniversal == true) and bgMode ~= "fighting_style" and bgMode ~= "sword_quest" and bgMode ~= "obs")
                if RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING == true then
                    if _G.FruitMasteryAllowM1 == true then
                        local ch = Player.Character
                        local eq = ch and ch:FindFirstChildOfClass("Tool")
                        if eq and isBloxFruitPowerTool(eq) then
                            local ln = string.lower(eq.Name)
                            if (not ln:find("portal", 1, true)) and (not ln:find("cổng", 1, true)) then
                                attack()
                            end
                        end
                    end
                elseif not fruitComboActive then
                    attack()
                end
            end
            task.wait(_G.SafetyMode and 0.06 or 0.045)
        else
            task.wait(0.35)
        end
    end
end)

-- ====== BỘ ĐÁNH SEA BEAST / LEVIATHAN / TÀU BIỂN BẰNG FULL CHIÊU ĐA VŨ KHÍ (TRÁI + VÕ + KIẾM + SÚNG) ======
do
    local SB_KEY_DEFS = {
        Z = Enum.KeyCode.Z,
        X = Enum.KeyCode.X,
        C = Enum.KeyCode.C,
        V = Enum.KeyCode.V,
        F = Enum.KeyCode.F,
    }
    local SB_CATEGORY_KEYS = {
        fruit = { "Z", "X", "C", "V", "F" },
        melee = { "Z", "X", "C" },
        sword = { "Z", "X" },
        gun   = { "Z", "X" },
    }
    local PURE_FLIGHT_OR_SKIP_F = {
        "portal", "cổng", "light", "ánh sáng", "flame", "lửa", "smoke", "khói",
        "spin", "quay", "rocket", "tên lửa", "kilo", "chop", "tách", "blade",
        "spring", "lò xo", "falcon", "eagle", "đại bàng", "phoenix", "phượng hoàng",
        "love", "tình yêu", "spirit", "linh hồn", "diamond", "kim cương",
        "rubber", "cao su", "sand", "cát", "ghost", "revive", "bóng ma", "ice", "băng",
    }

    local sbToolRotIdx = 1
    local sbLearnedMinMas = {}
    local sbFallbackKeyCd = {}
    local sbLastBuddhaZAt = 0
    local sbBusyCasting = false

    local function isSeaBeastEntityAlive(model)
        if not model or not model.Parent then return false end
        local hpVal = model:FindFirstChild("Health")
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hpVal and (hpVal:IsA("NumberValue") or hpVal:IsA("IntValue")) then
            local hv = tonumber(hpVal.Value) or 0
            if hv <= 0 then return false end
            if hum and hum.MaxHealth > 100 and hum.Health <= 0 then return false end
            return true
        end
        if hum then
            return hum.Health > 0
        end
        return false
    end
    RuntimeEnv.HAOTOOL_IS_SEABEAST_ALIVE = isSeaBeastEntityAlive

    local function resolveSeaBeastHitPart(model, fallbackRoot)
        if not model then return fallbackRoot end
        for _, partName in ipairs({ "HumanoidRootPart", "Hitbox", "RootPart", "Torso", "UpperTorso", "Engine" }) do
            local p = model:FindFirstChild(partName)
            if p and p:IsA("BasePart") then return p end
        end
        if model.PrimaryPart then return model.PrimaryPart end
        local bestPart, bestVol = nil, -1
        for _, ch in ipairs(model:GetChildren()) do
            if ch:IsA("BasePart") and ch.Position.Y >= -15 then
                local vol = ch.Size.X * ch.Size.Y * ch.Size.Z
                if vol > bestVol then
                    bestVol = vol
                    bestPart = ch
                end
            end
        end
        return bestPart or fallbackRoot or model:FindFirstChildWhichIsA("BasePart", true)
    end

    local function isSeaCategoryEnabled(category)
        if category == "fruit" then return _G.SeaUseFruit ~= false end
        if category == "melee" then return _G.SeaUseMelee ~= false end
        if category == "sword" then return _G.SeaUseSword ~= false end
        if category == "gun" then return _G.SeaUseGun ~= false end
        return true
    end

    local function isSeaSkillAllowedByConfig(category, keyLetter)
        if not isSeaCategoryEnabled(category) then return false end
        if category == "fruit" then
            if keyLetter == "F" then return _G.SeaFruitF == true end
            return _G["SeaFruit" .. keyLetter] ~= false
        elseif category == "melee" then
            return _G["SeaMelee" .. keyLetter] ~= false
        elseif category == "sword" then
            return _G["SeaSword" .. keyLetter] ~= false
        elseif category == "gun" then
            return _G["SeaGun" .. keyLetter] ~= false
        end
        return true
    end

    local function computeSeaBeastOrbitPose(hitPart, opts, targetModel)
        local rawPos = hitPart.Position
        local aimPos = Vector3.new(rawPos.X, math.max(rawPos.Y + 6, 14), rawPos.Z)
        local radius = (opts and tonumber(opts.orbitRadius)) or 22
        local height = (opts and tonumber(opts.hoverHeight)) or 22
        if type(RuntimeEnv.HAOTOOL_GET_BOSS_DODGE_STATE) == "function" then
            local ch = Player.Character
            local hm = ch and ch:FindFirstChildOfClass("Humanoid")
            local ds = RuntimeEnv.HAOTOOL_GET_BOSS_DODGE_STATE(targetModel or hitPart.Parent, hitPart, hm, height)
            if ds then
                RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE = ds.mode
                RuntimeEnv.HAOTOOL_BOSS_DODGE_REASON = ds.reason
                if (ds.mode == "low_hp" or ds.mode == "skill_evade") and ds.position then
                    return ds.position, aimPos, CFrame.lookAt(ds.position, aimPos)
                end
            end
        end
        local angle = os.clock() * 1.25
        local hoverPos = Vector3.new(
            aimPos.X + math.cos(angle) * radius,
            math.max(aimPos.Y + height, 30),
            aimPos.Z + math.sin(angle) * radius
        )
        return hoverPos, aimPos, CFrame.lookAt(hoverPos, aimPos)
    end

    local function shouldSkipSkillOnSeaBeast(toolName, category, keyLetter, char)
        if not isSeaSkillAllowedByConfig(category, keyLetter) then
            return true
        end
        local low = string.lower(tostring(toolName or ""))
        if category == "fruit" then
            -- C của Trái Portal mở giao diện dịch chuyển đảo nên luôn chặn khi đánh biển
            if (low:find("portal", 1, true) or low:find("cổng", 1, true)) and keyLetter == "C" then
                return true
            end
            if (low:find("buddha", 1, true) or low:find("phật", 1, true)) and keyLetter == "Z" then
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local alreadyGiant = (hrp and hrp.Size.Y > 5) or (char and char:GetAttribute("Buddha") == true)
                if alreadyGiant or (os.clock() - sbLastBuddhaZAt) < 8.0 then
                    return true
                end
            end
        end
        return false
    end

    local function collectCharacterCombatTools()
        local char = Player.Character
        local bp = Player:FindFirstChild("Backpack")
        local buckets = { fruit = {}, melee = {}, sword = {}, gun = {} }
        local seen = {}

        local function consider(container)
            if not container then return end
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") and not seen[t] and not isPhysicalFruitTool(t) then
                    seen[t] = true
                    if isBloxFruitPowerTool(t) then
                        if isSeaCategoryEnabled("fruit") then
                            table.insert(buckets.fruit, { Tool = t, Category = "fruit" })
                        end
                    elseif isMeleeToolObj(t) then
                        if isSeaCategoryEnabled("melee") then
                            table.insert(buckets.melee, { Tool = t, Category = "melee" })
                        end
                    elseif isSwordToolObj(t) then
                        if isSeaCategoryEnabled("sword") then
                            table.insert(buckets.sword, { Tool = t, Category = "sword" })
                        end
                    elseif isGunToolObj(t) then
                        if isSeaCategoryEnabled("gun") then
                            table.insert(buckets.gun, { Tool = t, Category = "gun" })
                        end
                    end
                end
            end
        end

        consider(char)
        consider(bp)

        local ordered = {}
        for _, cat in ipairs({ "fruit", "melee", "sword", "gun" }) do
            for _, entry in ipairs(buckets[cat]) do
                table.insert(ordered, entry)
            end
        end
        return ordered
    end

    local function findSkillsFrameForTool(toolName)
        local pgui = Player:FindFirstChildOfClass("PlayerGui")
        local mainG = pgui and pgui:FindFirstChild("Main")
        local skillsG = mainG and mainG:FindFirstChild("Skills")
        if not skillsG then return nil, nil end

        local exact = skillsG:FindFirstChild(toolName)
        if exact then return exact, skillsG end
        local low = string.lower(tostring(toolName or ""))
        for _, ch in ipairs(skillsG:GetChildren()) do
            if string.lower(ch.Name) == low then
                return ch, skillsG
            end
        end
        for _, ch in ipairs(skillsG:GetChildren()) do
            if ch:IsA("GuiObject") and ch.Visible and ch.Name ~= "Container" and ch.Name ~= "Title" and ch:FindFirstChild("Z") then
                return ch, skillsG
            end
        end
        return nil, skillsG
    end

    local function readToolMasteryLevel(tool, skillsG)
        local lv = tool:FindFirstChild("Level")
        if lv and tonumber(lv.Value) and tonumber(lv.Value) > 0 then
            return tonumber(lv.Value)
        end
        local attr = tool:GetAttribute("Mastery") or tool:GetAttribute("Level")
        if tonumber(attr) and tonumber(attr) > 0 then
            return tonumber(attr)
        end
        if skillsG then
            for _, desc in ipairs(skillsG:GetDescendants()) do
                if desc:IsA("TextLabel") and desc.Visible then
                    local txt = tostring(desc.Text or "")
                    local low = string.lower(txt)
                    if (low:find("thông thạo", 1, true) or low:find("mastery", 1, true))
                        and not low:find("thông thạo.", 1, true) and not low:find("mastery.", 1, true) then
                        local num = tonumber(txt:match("(%d+)"))
                        if num and num >= 1 then return num end
                    end
                end
            end
        end
        return 0
    end

    local function readSlotReqMastery(slot)
        for _, desc in ipairs(slot:GetDescendants()) do
            if desc:IsA("TextLabel") then
                local txt = tostring(desc.Text or "")
                local low = string.lower(txt)
                if low:find("mastery", 1, true) or low:find("thông thạo", 1, true) or low:find("mas", 1, true) then
                    local num = tonumber(txt:match("(%d+)"))
                    if num then return num end
                end
            end
        end
        return nil
    end

    local function recordLockedMasteryFromNotif(toolName, keyLetter)
        local pgui = Player:FindFirstChildOfClass("PlayerGui")
        local notifFolder = pgui and pgui:FindFirstChild("Notifications")
        if not notifFolder then return end
        for _, desc in ipairs(notifFolder:GetDescendants()) do
            if desc:IsA("TextLabel") and desc.Visible then
                local txt = tostring(desc.Text or "")
                local low = string.lower(txt)
                if low:find("chưa được mở khóa", 1, true)
                    or low:find("not unlocked", 1, true)
                    or low:find("yêu cầu điểm thông thạo", 1, true)
                    or low:find("requires mastery", 1, true) then
                    local req = tonumber(txt:match("(%d+)"))
                    if req and req > 1 then
                        sbLearnedMinMas[toolName .. ":" .. keyLetter] = req
                        return
                    end
                end
            end
        end
    end

    local function findMobileSlotUseButton(slot)
        if not slot then return nil end
        local fallbackBtn = slot:IsA("GuiButton") and slot or nil
        for _, desc in ipairs(slot:GetDescendants()) do
            if desc:IsA("GuiButton") and desc.Visible then
                local ln = string.lower(desc.Name)
                local lt = desc:IsA("TextButton") and string.lower(tostring(desc.Text or "")) or ""
                if ln:find("use", 1, true) or ln:find("mobile", 1, true) or lt == "dùng" or lt == "use" then
                    return desc
                end
                if not fallbackBtn then fallbackBtn = desc end
            end
        end
        return fallbackBtn
    end

    local function isWeaponSkillReady(skillsFrame, toolName, category, keyLetter, currentMas)
        local cacheKey = toolName .. ":" .. keyLetter
        local learnedReq = sbLearnedMinMas[cacheKey]
        if learnedReq and currentMas > 0 and currentMas < learnedReq then
            return false, nil
        end

        if not skillsFrame then
            local now = os.clock()
            if (now - (sbFallbackKeyCd[cacheKey] or 0)) < 2.2 then
                return false, nil
            end
            if category == "fruit" and keyLetter == "F" then
                return false, nil
            end
            return true, nil
        end

        local slot = skillsFrame:FindFirstChild(keyLetter)
        if not slot then return false, nil end
        if slot:IsA("GuiObject") and not slot.Visible then return false, nil end

        local reqMas = readSlotReqMastery(slot)
        if reqMas and currentMas > 0 and currentMas < reqMas then
            sbLearnedMinMas[cacheKey] = reqMas
            return false, nil
        end

        if not (category == "fruit" and keyLetter == "Z") then
            local titleObj = slot:FindFirstChild("Title")
            if titleObj and titleObj:IsA("TextLabel") and (titleObj.TextTransparency or 0) > 0.45 then
                return false, nil
            end
            local lockImg = slot:FindFirstChild("Locked") or slot:FindFirstChild("Lock")
            if lockImg and lockImg:IsA("GuiObject") and lockImg.Visible then
                return false, nil
            end
        end

        local cdBar = slot:FindFirstChild("Cooldown")
        if cdBar and cdBar:IsA("GuiObject") and cdBar.Visible and (cdBar.BackgroundTransparency or 0) < 0.95 then
            if cdBar.AbsoluteSize.X > 4 and cdBar.AbsoluteSize.Y > 4 then
                return false, nil
            end
        end

        return true, findMobileSlotUseButton(slot)
    end

    local function triggerSingleSeaBeastSkill(toolName, keyLetter, guiBtn, targetModel, hitPart, opts)
        local keyCode = SB_KEY_DEFS[keyLetter]
        if not keyCode then return false end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end

        local hoverPos, aimPos, hoverCF = computeSeaBeastOrbitPose(hitPart, opts, targetModel)
        holdWaitHover(hoverCF)

        pcall(function()
            local cam = Workspace.CurrentCamera
            if cam then cam.CFrame = hoverCF end
        end)

        local tappedPos = nil
        RuntimeEnv.HAOTOOL_LAST_SELF_SKILL_AT = os.clock()
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, keyCode, false, game)

            if guiBtn and guiBtn.Parent then
                local gc = getconnections or (getgenv and getgenv().getconnections)
                local fireSig = getgenv and getgenv().firesignal
                if type(gc) == "function" then
                    for _, sigName in ipairs({ "MouseButton1Down", "Activated", "MouseButton1Click", "TouchTap" }) do
                        local sig = guiBtn[sigName]
                        if sig then
                            for _, cn in ipairs(gc(sig)) do
                                if cn and type(cn.Fire) == "function" then pcall(function() cn:Fire() end) end
                            end
                        end
                    end
                elseif type(fireSig) == "function" then
                    pcall(fireSig, guiBtn.MouseButton1Down)
                    pcall(fireSig, guiBtn.Activated)
                end

                if UserInputService.TouchEnabled and RuntimeEnv.HAOTOOL_MENU_VISIBLE ~= true
                    and os.clock() >= (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0)
                    and os.clock() >= (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0)
                    and guiBtn.Visible and guiBtn.AbsoluteSize.X > 6 and guiBtn.AbsoluteSize.Y > 6 then
                    local insetY = 36
                    pcall(function()
                        local gs = game:GetService("GuiService")
                        local tl = gs and gs:GetGuiInset()
                        if tl then insetY = tl.Y end
                    end)
                    local cx = math.floor(guiBtn.AbsolutePosition.X + guiBtn.AbsoluteSize.X * 0.5)
                    local cy = math.floor(guiBtn.AbsolutePosition.Y + guiBtn.AbsoluteSize.Y * 0.5 + insetY)
                    tappedPos = { cx, cy }
                    RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
                    pcall(function()
                        VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                    end)
                    RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
                end
            end
        end)

        task.wait(0.08)
        if hitPart and hitPart.Parent and isSeaBeastEntityAlive(targetModel) then
            local _, _, midCF = computeSeaBeastOrbitPose(hitPart, opts, targetModel)
            holdWaitHover(midCF)
            pcall(function()
                local cam = Workspace.CurrentCamera
                if cam then cam.CFrame = midCF end
            end)
        end
        task.wait(0.08)

        pcall(function()
            VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
            if tappedPos then
                RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
                pcall(function()
                    VirtualInputManager:SendMouseButtonEvent(tappedPos[1], tappedPos[2], 0, false, game, 1)
                end)
                RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
            end
            if guiBtn and guiBtn.Parent then
                local gc = getconnections or (getgenv and getgenv().getconnections)
                local fireSig = getgenv and getgenv().firesignal
                if type(gc) == "function" and guiBtn.MouseButton1Up then
                    for _, cn in ipairs(gc(guiBtn.MouseButton1Up)) do
                        if cn and type(cn.Fire) == "function" then pcall(function() cn:Fire() end) end
                    end
                elseif type(fireSig) == "function" and guiBtn.MouseButton1Up then
                    pcall(fireSig, guiBtn.MouseButton1Up)
                end
            end
        end)

        sbFallbackKeyCd[toolName .. ":" .. keyLetter] = os.clock()
        local lowT = string.lower(toolName)
        if (lowT:find("buddha", 1, true) or lowT:find("phật", 1, true)) and keyLetter == "Z" then
            sbLastBuddhaZAt = os.clock()
        end
        RuntimeEnv.HAOTOOL_SEABEAST_LAST_SKILL = toolName .. " [" .. keyLetter .. "]"
        recordLockedMasteryFromNotif(toolName, keyLetter)
        return true
    end

    RuntimeEnv.HAOTOOL_ENGAGE_SEABEAST = function(targetModel, targetRoot, opts)
        if not isSeaBeastEntityAlive(targetModel) then
            return false
        end

        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hum or not hrp or hum.Health <= 0 then
            return false
        end

        if activeFarmTarget then
            clearFarmTarget()
        end
        if hum.Sit or hum.SeatPart ~= nil then
            pcall(function()
                local sp = hum.SeatPart
                local sw = sp and sp:FindFirstChild("SeatWeld")
                if sw then sw:Destroy() end
                hum.Sit = false
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                hrp.CFrame = hrp.CFrame + Vector3.new(0, 24, 0)
            end)
            task.wait(0.08)
        end

        checkHaki()

        local hitPart = resolveSeaBeastHitPart(targetModel, targetRoot)
        if not hitPart or not hitPart.Parent then
            return false
        end

        local hoverPos, _, hoverCF = computeSeaBeastOrbitPose(hitPart, opts, targetModel)
        local dodgeActiveNow = (RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE == "low_hp" or RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE == "skill_evade")
        local dist3D = (hrp.Position - hoverPos).Magnitude
        local horizDist = Vector3.new(hrp.Position.X - hitPart.Position.X, 0, hrp.Position.Z - hitPart.Position.Z).Magnitude

        if (not dodgeActiveNow) and (horizDist > 75 or dist3D > 68) then
            toTarget(CFrame.new(hoverPos), function()
                return (not isSeaBeastEntityAlive(targetModel))
                    or (hrp.Parent and (hrp.Position - hitPart.Position).Magnitude <= 52)
            end)
            return true
        end

        setNoclip(true)
        holdWaitHover(hoverCF)

        if RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE == "low_hp" or sbBusyCasting then
            return true
        end

        local tools = collectCharacterCombatTools()
        if #tools == 0 then
            if opts and opts.allowM1 and isSeaBeastEntityAlive(targetModel) then
                attack()
            end
            return true
        end

        if sbToolRotIdx > #tools or sbToolRotIdx < 1 then
            sbToolRotIdx = 1
        end
        local picked = tools[sbToolRotIdx]
        sbToolRotIdx = (sbToolRotIdx % #tools) + 1

        local tool = picked.Tool
        local category = picked.Category
        if not tool or not tool.Parent then
            return true
        end

        sbBusyCasting = true
        pcall(function()
            if tool.Parent ~= char then
                hum:EquipTool(tool)
                local t0 = os.clock()
                while tool.Parent ~= char and (os.clock() - t0) < 0.22 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    task.wait(0.03)
                end
                task.wait(0.06)
            end

            if tool.Parent ~= char or not isSeaBeastEntityAlive(targetModel) then
                return
            end

            local skillsFrame, skillsG = findSkillsFrameForTool(tool.Name)
            local currentMas = readToolMasteryLevel(tool, skillsG)
            if category == "fruit" and currentMas <= 0 then
                currentMas = 1
            end

            local keys = SB_CATEGORY_KEYS[category] or { "Z", "X" }
            local firedCount = 0
            for _, keyLetter in ipairs(keys) do
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or not isSeaBeastEntityAlive(targetModel) then
                    break
                end
                if not shouldSkipSkillOnSeaBeast(tool.Name, category, keyLetter, char) then
                    skillsFrame, skillsG = findSkillsFrameForTool(tool.Name)
                    local ready, guiBtn = isWeaponSkillReady(skillsFrame, tool.Name, category, keyLetter, currentMas)
                    if ready then
                        if triggerSingleSeaBeastSkill(tool.Name, keyLetter, guiBtn, targetModel, hitPart, opts) then
                            firedCount = firedCount + 1
                            task.wait(0.10)
                        end
                    end
                end
            end

            if opts and opts.allowM1 and isSeaBeastEntityAlive(targetModel) then
                attack()
            elseif firedCount == 0 and isSeaBeastEntityAlive(targetModel) then
                local _, _, latestCF = computeSeaBeastOrbitPose(hitPart, opts, targetModel)
                holdWaitHover(latestCF)
            end
        end)
        sbBusyCasting = false
        return true
    end
end
end)()