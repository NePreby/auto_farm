------------------------------------------------------------
-- PHẦN 4: HÀM CỐT LÕI (CORE FUNCTIONS)
------------------------------------------------------------

-- ====== Noclip ======
local setNoclip
;(function()
local noclipConn = nil
local noclipOriginal = setmetatable({}, {__mode = "k"})
local function restoreCharacterCollision()
    for part, canCollide in pairs(noclipOriginal) do
        pcall(function()
            if part and part.Parent then part.CanCollide = canCollide end
        end)
        noclipOriginal[part] = nil
    end
end

local noclipCachedChar = nil
local noclipCachedParts = {}
local noclipLastScan = 0

local function refreshNoclipParts(char)
    table.clear(noclipCachedParts)
    noclipCachedChar = char
    noclipLastScan = os.clock()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            table.insert(noclipCachedParts, part)
        end
    end
end

function setNoclip(state)
    if state then
        if not noclipConn then
            noclipConn = RunService.Stepped:Connect(function()
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then
                    if noclipConn then
                        pcall(function() noclipConn:Disconnect() end)
                        noclipConn = nil
                    end
                    restoreCharacterCollision()
                    return
                end
                local char = Player.Character
                if not char then return end
                local now = os.clock()
                if char ~= noclipCachedChar or (now - noclipLastScan) >= 4.0 then
                    refreshNoclipParts(char)
                end
                for i = 1, #noclipCachedParts do
                    local part = noclipCachedParts[i]
                    if part and part.Parent then
                        if noclipOriginal[part] == nil then
                            noclipOriginal[part] = part.CanCollide
                        end
                        if part.CanCollide then
                            part.CanCollide = false
                        end
                    end
                end
            end)
        end
    else
        if noclipConn then
            noclipConn:Disconnect()
            noclipConn = nil
        end
        noclipCachedChar = nil
        table.clear(noclipCachedParts)
        restoreCharacterCollision()
    end
end
end)()

-- ====== Trạng thái farm: tách di chuyển và chiến đấu ======
local currentTween = nil
local movementSerial = 0
local activeFarmTarget = nil
local activeFruitTarget = nil
local farmState = "idle"
local lastAttackTime = 0
local lastAttackMethod = "Chưa đánh"
local lastCombatMaintenance = 0
local lastEquipCheck = 0
local lastPreparedTarget = nil
local restoreFrozenMobs = function() end
local userPointerActive = false
local sendingVirtualAttack = false
local manualPointerPauseUntil = 0
local equipWeapon
local damageWatchTarget = nil
local damageWatchHealth = nil
local damageWatchStartedAt = 0
local lastConfirmedDamageAt = 0
local lastNetAttackTime = 0
local manualMovementActive = false
local manualMovementPauseUntil = 0
local manualTravelSerial = 0
local skillSequenceBusy = false
local silentAnimator = nil
local silentAnimationConnection = nil
local suppressAttackAnimationUntil = 0

local ACTION_ANIMATION_PRIORITIES = {
    [Enum.AnimationPriority.Action] = true,
    [Enum.AnimationPriority.Action2] = true,
    [Enum.AnimationPriority.Action3] = true,
    [Enum.AnimationPriority.Action4] = true,
}

local function isFactoryCoreActive()
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        local core = enemies:FindFirstChild("Core")
        if core and core:FindFirstChild("Humanoid") and core.Humanoid.Health > 0 then
            return true
        end
    end
    local map = workspace:FindFirstChild("Map")
    local factory = map and map:FindFirstChild("Factory")
    if factory then
        local core = factory:FindFirstChild("Core", true)
        if core and core:FindFirstChild("Humanoid") and core.Humanoid.Health > 0 then
            return true
        end
    end
    for _, child in ipairs(workspace:GetChildren()) do
        if child.Name == "Core" and child:FindFirstChild("Humanoid") and child.Humanoid.Health > 0 then
            return true
        end
    end
    return false
end

local EventModule = {}
local RaceModule = {}
local clearFarmTarget, stopFarmMovement, holdFarmTarget, holdWaitHover, toTarget, manualTeleportTo
local safeEvadingLowHP = false

-- Chỉ một chế độ được quyền di chuyển nhân vật tại một thời điểm (có cache 80ms giảm 10x CPU quét đa vòng).
local function getActiveMovementMode(forceRefresh)
    if type(RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME) == "function" and not RuntimeEnv.HAOTOOL_IS_PLAYER_IN_GAME() then
        return nil
    end
    if manualMovementActive or os.clock() < manualMovementPauseUntil then return "manual" end
    local now = os.clock()
    if not forceRefresh and RuntimeEnv._modeCacheAt and (now - RuntimeEnv._modeCacheAt) < 0.08 then
        return RuntimeEnv._modeCacheVal
    end

    local resolved = nil
    local inRaidNow = type(RuntimeEnv.HAOTOOL_IS_IN_RAID_FN) == "function" and RuntimeEnv.HAOTOOL_IS_IN_RAID_FN() or false
    local dupRaidPending = (RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true) and (WorldSea == 2 or WorldSea == 3)
    -- Đang ở BÊN TRONG khu Đột kích -> ưu tiên hoàn thành Đột kích trước, KHÔNG để Auto Nhặt Trái / Sự kiện kéo văng khỏi Raid!
    if inRaidNow and _G.AutoFarmFragment then
        resolved = "fragment"
    elseif inRaidNow and (_G.AutoRaidFarm or dupRaidPending) then
        resolved = "raid"
    elseif inRaidNow and _G.AutoSoulGuitar then
        resolved = "soul_guitar"
    elseif (RuntimeEnv.HAOTOOL_GACHA_HOLD_UNTIL or 0) > now then
        resolved = "gacha_busy"
    -- Trái đang tồn tại được nhặt trước, sau đó ưu tiên nộp Chìa khóa / Vật phẩm rơi (tránh mất khi chết) -> Raid Trái trùng -> Nhà Máy / Hop Hunt.
    elseif (_G.AutoCollectFruit or _G.ServerHopNoFruit) and activeFruitTarget and activeFruitTarget.Parent then
        resolved = "fruit"
    else
        local specialMode = RuntimeEnv.HAOTOOL_SPECIAL_ITEMS
            and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetPriorityMode
            and RuntimeEnv.HAOTOOL_SPECIAL_ITEMS.GetPriorityMode() or nil
        if specialMode then
            resolved = specialMode
        elseif dupRaidPending then
            resolved = "raid"
        elseif (_G.AutoFactory or (_G.ServerHopNoFruit and _G.FruitHopFactory)) and WorldSea == 2 and isFactoryCoreActive() then
            resolved = "factory"
        else
            local hopHuntMode = (_G.ServerHopNoFruit == true)
                and RuntimeEnv.HAOTOOL_HOP_HUNT
                and RuntimeEnv.HAOTOOL_HOP_HUNT.GetPriorityMode
                and RuntimeEnv.HAOTOOL_HOP_HUNT.GetPriorityMode() or nil
            if hopHuntMode then
                resolved = hopHuntMode
            else
                local eventMode = EventModule.GetPriorityMode and EventModule.GetPriorityMode() or nil
            if eventMode then
                resolved = eventMode
            else
                local raceMode = RaceModule.GetPriorityMode and RaceModule.GetPriorityMode() or nil
                if raceMode then
                    resolved = raceMode
                else
                    local seaHuntMode = RuntimeEnv.HAOTOOL_SEA_HUNT
                        and RuntimeEnv.HAOTOOL_SEA_HUNT.GetPriorityMode
                        and RuntimeEnv.HAOTOOL_SEA_HUNT.GetPriorityMode() or nil
                    if seaHuntMode then
                        resolved = seaHuntMode
                    elseif (_G.AutoSecret3000 or _G.AutoSecret3000DoNow or _G.AutoSecret3000ByMap or (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.IsActive and RuntimeEnv.HAOTOOL_SECRET3000.IsActive()))
                        and (WorldSea == 1 or _G.AutoSecret3000Patrol or _G.AutoSecret3000DoNow) and getPlayerLevel() < 3000 then
                        resolved = "secret3000"
                    elseif _G.AutoSea2Quest and WorldSea == 1 and getPlayerLevel() >= 700 then
                        resolved = "sea2"
                    elseif _G.AutoSea3Quest and WorldSea == 2 and getPlayerLevel() >= 1500 then
                        resolved = "sea3"
                    elseif _G.AutoSaberQuest and WorldSea == 1 and getPlayerLevel() >= 200 then
                        resolved = "saber"
                    elseif _G.AutoFightingStyleQuest then
                        resolved = "fighting_style"
                    elseif _G.AutoSwordQuest then
                        resolved = "sword_quest"
                    elseif _G.AutoSoulGuitar then
                        resolved = "soul_guitar"
                    elseif _G.AutoElectricV1Quest then
                        resolved = "electric_v1"
                    elseif _G.AutoFarmFragment then
                        resolved = "fragment"
                    elseif _G.AutoLawRaid and WorldSea == 2 then
                        resolved = "law_raid"
                    elseif _G.AutoRaid then
                        resolved = "raid"
                    elseif _G.AutoFarmObs then
                        resolved = "obs"
                    elseif _G.AutoFarmSeaBeast and WorldSea ~= 1
                        and type(RuntimeEnv.HAOTOOL_HAS_LIVE_SEA_TARGET) == "function"
                        and RuntimeEnv.HAOTOOL_HAS_LIVE_SEA_TARGET() then
                        resolved = "sea_beast"
                    elseif _G.AutoFarmCandy then
                        resolved = "farm_candy"
                    elseif _G.AutoFarmLevel then
                        resolved = "level"
                    elseif _G.AutoFarmBoss then
                        resolved = "boss"
                    elseif _G.AutoFarmMastery then
                        resolved = "mastery"
                    elseif _G.AutoFarmFruitMastery then
                        resolved = "fruit_mastery"
                    elseif _G.AutoFarmSeaBeast then
                        resolved = "sea_beast"
                    elseif _G.AutoFarmBone then
                        resolved = "bone"
                    elseif _G.AutoRaidFarm then
                        resolved = "raid"
                    elseif _G.AutoFarmChest then
                        resolved = "chest"
                    end
                end
            end
        end
        end
    end

    local prevMode = RuntimeEnv._modeCacheVal
    RuntimeEnv._modeCacheVal = resolved
    RuntimeEnv._modeCacheAt = now
    if prevMode ~= nil and prevMode ~= resolved and clearFarmTarget then
        clearFarmTarget()
    end
    return resolved
end

local function modeCanMove(mode)
    return getActiveMovementMode() == mode
end

;(function()
local function isPointerInput(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local userPointerActiveAt = 0
trackConnection(UserInputService.InputBegan:Connect(function(input)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if sendingVirtualAttack or not isPointerInput(input) then return end
    userPointerActive = true
    userPointerActiveAt = os.clock()
    -- Tự mở khóa nếu Android/Mobile không bắn InputEnded (tránh kẹt vĩnh viễn khóa đánh!)
    task.delay(1.2, function()
        if userPointerActive and (os.clock() - userPointerActiveAt) >= 1.15 then
            userPointerActive = false
        end
    end)
end))

trackConnection(UserInputService.InputEnded:Connect(function(input)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if sendingVirtualAttack or not isPointerInput(input) then return end
    userPointerActive = false
    manualPointerPauseUntil = os.clock() + 0.15
end))

local waitHoverCFrame = nil
local function removeFlightBV()
    waitHoverCFrame = nil
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if rootPart then
        local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
        if bv then pcall(function() bv:Destroy() end) end
        local wbv = rootPart:FindFirstChild("HAOTOOL_WaitHoverBV")
        if wbv then pcall(function() wbv:Destroy() end) end
    end
end

-- Khóa nhân vật ĐỨNG IM tuyệt đối ngay tại bãi quái đang chờ hồi sinh (không bay đi đâu, không trôi, không rơi biển)
function holdWaitHover(safePos)
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end

    local anchorCF
    if typeof(safePos) == "CFrame" then
        anchorCF = safePos
    elseif typeof(safePos) == "Vector3" then
        anchorCF = CFrame.new(safePos)
    else
        anchorCF = CFrame.new(rootPart.Position)
    end

    waitHoverCFrame = anchorCF
    farmState = "waiting"

    local wbv = rootPart:FindFirstChild("HAOTOOL_WaitHoverBV")
    if not wbv then
        wbv = Instance.new("BodyVelocity")
        wbv.Name = "HAOTOOL_WaitHoverBV"
        wbv.Parent = rootPart
    end
    wbv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
    wbv.Velocity = Vector3.zero

    rootPart.CFrame = anchorCF
    rootPart.AssemblyLinearVelocity = Vector3.zero
    rootPart.AssemblyAngularVelocity = Vector3.zero
end

function clearFarmTarget()
    RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING = false
    RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING = false
    RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE = false
    RuntimeEnv.HAOTOOL_BOSS_CLOSE_RETRY = false
    RuntimeEnv.HAOTOOL_BOSS_SNAP_DODGE = false
    RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE = "none"
    RuntimeEnv.HAOTOOL_BOSS_DODGE_REASON = ""
    if type(RuntimeEnv.HAOTOOL_RESET_BOSS_DODGE) == "function" then
        RuntimeEnv.HAOTOOL_RESET_BOSS_DODGE()
    end
    local wasAttacking = farmState == "attacking"
    local hadTarget = activeFarmTarget ~= nil
    activeFarmTarget = nil
    if wasAttacking then
        farmState = "idle"
        setNoclip(false)
        removeFlightBV()
    end
    if wasAttacking or hadTarget then
        restoreFrozenMobs()
        lastPreparedTarget = nil
    end

    local char = Player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.AutoRotate = true
    end
end

function stopFarmMovement()
    movementSerial = movementSerial + 1
    if currentTween then
        pcall(function() currentTween:Cancel() end)
        currentTween = nil
    end
    clearFarmTarget()
    restoreFrozenMobs()
    farmState = "idle"
    setNoclip(false)
    removeFlightBV()
end

local function isBossHoverTarget(targetModel, targetHum)
    if not targetModel then return false end
    local name = tostring(targetModel.Name or "")
    if name:find("[Boss]", 1, true) or name:find("[Raid Boss]", 1, true) or name:find("[Trùm", 1, true) then
        return true
    end
    if targetHum then
        -- Quái thường Sea 3 (Lv 2000–2725 như Grand Devotee) có ~16.000–30.000 HP; chỉ tính Boss theo HP khi >= 65.000 HP!
        if targetHum.MaxHealth >= 65000 then return true end
        local dName = tostring(targetHum.DisplayName or "")
        if dName:find("[Boss]", 1, true) or dName:find("[Raid Boss]", 1, true) or dName:find("[Trùm", 1, true) then
            return true
        end
    else
        local hpVal = targetModel:FindFirstChild("Health")
        if hpVal and (hpVal:IsA("NumberValue") or hpVal:IsA("IntValue")) and (tonumber(hpVal.Value) or 0) >= 35000 then
            return true
        end
    end
    local low = string.lower(name)
    if low:find("indra", 1, true) or low:find("jeremy", 1, true) or low:find("don swan", 1, true)
        or low:find("order", 1, true) or low:find("darkbeard", 1, true) or low:find("cursed captain", 1, true)
        or low:find("hydra leader", 1, true) or low:find("island empress", 1, true) or low:find("cake queen", 1, true)
        or low:find("dough king", 1, true) or low:find("cake prince", 1, true) or low:find("soul reaper", 1, true)
        or low:find("tyrant", 1, true) or low:find("seabeast", 1, true) or low:find("sea beast", 1, true)
        or low:find("terrorshark", 1, true) or low:find("terror shark", 1, true) or low:find("cá mập kinh hoàng", 1, true)
        or low:find("leviathan", 1, true) or low:find("ice admiral", 1, true) or low:find("saber expert", 1, true)
        or low:find("fajita", 1, true) or low:find("orbitus", 1, true) or low:find("longma", 1, true) or low:find("beautiful pirate", 1, true)
        or low:find("captain elephant", 1, true) or low:find("cursed skeleton", 1, true)
        or low:find("diablo", 1, true) or low:find("deandre", 1, true) or low:find("urban", 1, true) then
        return true
    end
    return false
end

local evaluateBossDodgeState
do
    local seenHazardSpawnAt = setmetatable({}, { __mode = "k" })
    local trackedBossRef = nil
    local bossEngageAt = 0
    local bossSkillEvadeUntil = 0
    local bossEvadeReason = ""
    local lastHazardScanAt = 0
    local nextPullDodgeAt = 0
    local hpTrackChar = nil
    local hpWindowVal = nil
    local hpWindowAt = 0

    local IGNORED_HAZARD_KEYWORDS = {
        "foam", "locations", "playerspawns", "enemyspawns", "safezones",
        "damage", "counter", "indicator", "slash", "spark", "trail",
        "afterimage", "soru", "geppo", "cloud", "rain", "drop", "sound",
        "wave", "splash", "ripple", "wake", "sea", "rock", "fog", "mist",
        "lightning", "thunder", "bolt", "storm", "bubble", "smoke", "dust",
        "debris", "ring", "aura", "wind", "leaf", "petals", "snow", "water",
    }

    local function isIgnoredHazardName(rawName)
        local low = string.lower(tostring(rawName or ""))
        for i = 1, #IGNORED_HAZARD_KEYWORDS do
            if low:find(IGNORED_HAZARD_KEYWORDS[i], 1, true) then
                return true
            end
        end
        return false
    end

    local function extractHazardPart(obj)
        if obj:IsA("BasePart") then
            return obj
        elseif obj:IsA("Model") then
            return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
        end
        return nil
    end

    local function seedContainerChildren(folder, now)
        if not folder then return end
        for _, obj in ipairs(folder:GetChildren()) do
            local prev = seenHazardSpawnAt[obj]
            if not (type(prev) == "number" and prev > 0 and (now - prev) <= 2.2) then
                seenHazardSpawnAt[obj] = -1
            end
        end
    end

    local function scanContainerForBossAoe(folder, now, charPos, bossPos, selfCastRecent)
        if not folder then return false end
        local minHazardSize = selfCastRecent and 38 or 28
        for _, obj in ipairs(folder:GetChildren()) do
            local ts = seenHazardSpawnAt[obj]
            if ts == nil then
                ts = now
                seenHazardSpawnAt[obj] = now
            end
            if ts > 0 and (now - ts) <= 2.2 then
                if isIgnoredHazardName(obj.Name) then
                    seenHazardSpawnAt[obj] = -1
                else
                    local part = extractHazardPart(obj)
                    if part and part.Parent and part.Transparency < 0.92 then
                        local sz = part.Size
                        local maxDim = math.max(sz.X, sz.Y, sz.Z)
                        local minDim = math.min(sz.X, sz.Y, sz.Z)
                        -- Chỉ bắt khối cầu/trụ AOE thật sự dày (>= 3.5 studs cả 3 chiều) đang trùm trực tiếp lên nhân vật (bỏ qua sóng biển/mặt phẳng/hiệu ứng nhỏ)
                        if maxDim >= minHazardSize and minDim >= 3.5 then
                            local dChar = (part.Position - charPos).Magnitude
                            local dBoss = (part.Position - bossPos).Magnitude
                            local dangerRadius = math.clamp(maxDim * 0.55 + 6, 22, 46)
                            if dChar <= dangerRadius and dBoss <= 34 then
                                seenHazardSpawnAt[obj] = -2
                                return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end

    RuntimeEnv.HAOTOOL_RESET_BOSS_DODGE = function()
        trackedBossRef = nil
        bossSkillEvadeUntil = 0
        bossEvadeReason = ""
    end

    evaluateBossDodgeState = function(targetModel, targetRoot, humanoid, baseHeight)
        local now = os.clock()
        if not targetRoot then
            return { active = false, mode = "none", snap = false, reason = "" }
        end

        local char = Player.Character
        local charRoot = char and char:FindFirstChild("HumanoidRootPart")
        local hum = humanoid or (char and char:FindFirstChildOfClass("Humanoid"))
        local targetHum = targetModel and targetModel:FindFirstChildOfClass("Humanoid") or nil
        local isBoss = isBossHoverTarget(targetModel, targetHum)
        local bossDodgeOn = (_G.AutoDodgeBoss ~= false)
        local activeMode = RuntimeEnv._modeCacheVal
        local onSeaMode = (activeMode == "sea_hunt" or activeMode == "sea_beast")

        if char ~= hpTrackChar then
            hpTrackChar = char
            hpWindowVal = hum and hum.Health or nil
            hpWindowAt = now
            safeEvadingLowHP = false
            bossSkillEvadeUntil = 0
        end

        -- 1. Khiên sinh tồn HP nguy cấp (< 22% rút nhanh, hồi lên 40% vào đánh lại ngay — không treo trên trời)
        local lowHpShieldOn = bossDodgeOn and (isBoss or onSeaMode)
        if hum and hum.MaxHealth > 0 then
            local curHp = hum.Health
            local maxHp = hum.MaxHealth
            local hpRatio = curHp / maxHp

            if lowHpShieldOn then
                if hpRatio < 0.22 then
                    safeEvadingLowHP = true
                elseif hpRatio >= 0.40 then
                    safeEvadingLowHP = false
                end
            else
                safeEvadingLowHP = false
            end

            -- Phản xạ thoát nhanh khi thực sự dính chiêu nặng (>= 8% MaxHP trong 0.35s) — không chặn M1 khi đang tìm tầm đánh!
            if bossDodgeOn and isBoss then
                if not hpWindowVal or curHp > hpWindowVal or (now - hpWindowAt) > 0.35 then
                    hpWindowVal = curHp
                    hpWindowAt = now
                elseif (hpWindowVal - curHp) / maxHp >= 0.08 then
                    hpWindowVal = curHp
                    hpWindowAt = now
                    RuntimeEnv.HAOTOOL_TRIGGER_KEN_DODGE = true
                    if onSeaMode or (RuntimeEnv.HAOTOOL_BOSS_CLOSE_STAGE or 0) == 0 then
                        bossSkillEvadeUntil = math.max(bossSkillEvadeUntil, now + (onSeaMode and 1.05 or 0.55))
                        bossEvadeReason = "Thoát sát thương chiêu Boss"
                    end
                end
            end
        else
            safeEvadingLowHP = false
        end

        -- 2. Quét khối cầu AOE / xoáy nước CHỈ cho Sự Kiện Biển (Sea Beast / Terrorshark / Tàu biển — dùng chiêu xa),
        -- TUYỆT ĐỐI KHÔNG kích hoạt bay vòng r=42 trên Boss đất liền (vòm Gravity Orbitus / khói / băng làm kẹt bay vòng ngoài tầm M1!)
        if bossDodgeOn and isBoss and onSeaMode and charRoot then
            if targetModel ~= trackedBossRef then
                trackedBossRef = targetModel
                bossEngageAt = now
                bossSkillEvadeUntil = 0
                seedContainerChildren(workspace:FindFirstChild("_WorldOrigin"), now)
                seedContainerChildren(workspace:FindFirstChild("Effects"), now)
            end

            local bPos = targetRoot.Position
            local cPos = charRoot.Position
            local dist3D = (bPos - cPos).Magnitude

            if (now - bossEngageAt) >= 0.85 and dist3D < 11.0 and cPos.Y < (bPos.Y + 12)
                and RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING ~= true
                and now >= nextPullDodgeAt then
                nextPullDodgeAt = now + 2.20
                bossSkillEvadeUntil = math.max(bossSkillEvadeUntil, now + 1.05)
                bossEvadeReason = "Thoát xoáy hút của Boss biển"
            end

            if (now - lastHazardScanAt) >= 0.08 then
                lastHazardScanAt = now
                local selfCastRecent = (now - (RuntimeEnv.HAOTOOL_LAST_SELF_SKILL_AT or 0)) <= 0.65
                local hitOrigin = scanContainerForBossAoe(workspace:FindFirstChild("_WorldOrigin"), now, cPos, bPos, selfCastRecent)
                local hitEffects = (not hitOrigin) and scanContainerForBossAoe(workspace:FindFirstChild("Effects"), now, cPos, bPos, selfCastRecent)
                if hitOrigin or hitEffects then
                    bossSkillEvadeUntil = math.max(bossSkillEvadeUntil, now + 1.05)
                    bossEvadeReason = "Né vùng AOE chiêu Boss biển"
                end
            end
        elseif targetModel ~= trackedBossRef then
            trackedBossRef = targetModel
            bossEngageAt = now
            bossSkillEvadeUntil = 0
        end

        local tPos = targetRoot.Position
        local inCursedShipInterior = (WorldSea == 2 and tPos.Z > 25000)
        local hBase = math.clamp(tonumber(baseHeight) or 19, 12, 24)
        if inCursedShipInterior then
            hBase = math.min(hBase, 11)
        end
        local overWater = (not inCursedShipInterior) and (onSeaMode or (WorldSea ~= 1 and tPos.Y < 26))

        -- Né sinh tồn khi HP nguy cấp (< 22%): rút ngang ngắn rồi quay lại đánh ngay khi hồi 40%
        if safeEvadingLowHP then
            local angle = now * 1.9
            local r = isBoss and 34 or 24
            local y = math.clamp(tPos.Y + hBase + 16, overWater and 36 or (tPos.Y + 28), tPos.Y + 42)
            if inCursedShipInterior then
                r = math.min(r, 15)
                y = math.min(y, tPos.Y + 13, 193)
            end
            local pos = Vector3.new(tPos.X + math.cos(angle) * r, y, tPos.Z + math.sin(angle) * r)
            return {
                active = true,
                mode = "low_hp",
                position = pos,
                cframe = CFrame.new(pos),
                lookCFrame = CFrame.lookAt(pos, tPos),
                snap = true,
                reason = "Lùi vòng hồi máu (HP < 22%)",
            }
        end

        if bossDodgeOn and isBoss and now < bossSkillEvadeUntil then
            local angle = now * 2.4
            -- Boss đất liền lách gọn r=13 / y=+20 (khoảng cách 3D ~23.8 studs — VẪN TRONG TẦM M1 đánh trúng Boss!); Boss biển r=40
            local r = onSeaMode and 40 or 13
            local y = onSeaMode
                and math.clamp(tPos.Y + hBase + 10, overWater and 30 or (tPos.Y + 28), tPos.Y + 40)
                or (tPos.Y + 20)
            if inCursedShipInterior then
                r = math.min(r, 11)
                y = math.min(y, tPos.Y + 13, 193)
            end
            local pos = Vector3.new(tPos.X + math.cos(angle) * r, y, tPos.Z + math.sin(angle) * r)
            return {
                active = true,
                mode = "skill_evade",
                position = pos,
                cframe = CFrame.new(pos),
                lookCFrame = CFrame.lookAt(pos, tPos),
                snap = onSeaMode == true,
                reason = (bossEvadeReason ~= "" and bossEvadeReason or "Đang né chiêu Boss"),
            }
        end

        -- Boss đất liền: KHÔNG bay xoay tròn quanh Boss (gây lệch tầm đánh M1) — giữ cố định đúng đỉnh đầu Boss trong vùng đánh ngọt!
        return { active = false, mode = "none", snap = false, reason = "" }
    end

    RuntimeEnv.HAOTOOL_GET_BOSS_DODGE_STATE = evaluateBossDodgeState
end

local function getFarmCFrame(targetRoot, humanoid, targetModel, targetHumanoid)
    local height = tonumber(_G.FarmHeight) or 24
    local distance = tonumber(_G.FarmDistance) or 0
    -- Quái thường đứng cao ~24 studs; Boss/Elite Boss giữ đúng vùng ngọt 22–28 studs (trong tầm duyệt RE/RegisterHit server Update 30)
    -- Nếu 1.8s chưa dính sát thương Boss -> tự hạ xuống 18 studs để bảo đảm đánh trúng 100%!
    local isBoss = isBossHoverTarget(targetModel, targetHumanoid)
    local inCursedShipInterior = (WorldSea == 2 and targetRoot.Position.Z > 25000)
    local effectiveHeight
    if isBoss then
        local closeStage = tonumber(RuntimeEnv.HAOTOOL_BOSS_CLOSE_STAGE) or (RuntimeEnv.HAOTOOL_BOSS_CLOSE_RETRY == true and 1 or 0)
        if closeStage >= 2 then
            effectiveHeight = 11.5
        elseif closeStage == 1 then
            effectiveHeight = 14.5
        else
            -- Vùng đánh ngọt 17–19.5 studs ngay trên đầu Boss: đủ cao để Boss không đánh trúng tay, đồng thời 100% trong tầm duyệt M1 Update 30!
            effectiveHeight = math.clamp(height, 17, 19.5)
        end
    else
        effectiveHeight = height
    end
    if inCursedShipInterior then
        effectiveHeight = math.min(effectiveHeight, 11.5)
    end

    local dodgeState = evaluateBossDodgeState(targetModel, targetRoot, humanoid, effectiveHeight)
    RuntimeEnv.HAOTOOL_BOSS_SNAP_DODGE = (dodgeState.snap == true)
    RuntimeEnv.HAOTOOL_BOSS_DODGE_MODE = dodgeState.mode
    RuntimeEnv.HAOTOOL_BOSS_DODGE_REASON = dodgeState.reason

    if dodgeState.mode == "low_hp" or dodgeState.mode == "skill_evade" then
        return dodgeState.cframe
    end

    -- Khi đang kết liễu bằng chiêu Trái Ác Quỷ:
    -- Trái cận chiến/lướt (Portal Z, Dark, Rubber, Leopard, Kitsune...) hạ thấp xuống ngang tầm quái để lướt xuyên cụm quái trúng 100%!
    if RuntimeEnv.HAOTOOL_FRUIT_MASTERY_FINISHING == true then
        if RuntimeEnv.HAOTOOL_FRUIT_SKILL_CLOSE == true then
            local castPos = targetRoot.Position + Vector3.new(0, 2.8, 6.2)
            return CFrame.lookAt(castPos, targetRoot.Position)
        end
        local aimHeight = math.clamp(effectiveHeight, 12, 18)
        local aimDist = math.max(6, math.min(distance > 0 and distance or 7, 12))
        local hoverPos = targetRoot.Position + Vector3.new(0, aimHeight, aimDist)
        return CFrame.lookAt(hoverPos, targetRoot.Position)
    end

    if dodgeState.mode == "strafe" and dodgeState.cframe then
        return dodgeState.cframe
    end

    -- Giữ nhân vật đứng thẳng (không nghiêng trục pitch tránh Humanoid giật/lật hitbox)
    local hoverPos = targetRoot.Position + Vector3.new(0, effectiveHeight, distance)
    if inCursedShipInterior then
        hoverPos = Vector3.new(hoverPos.X, math.min(hoverPos.Y, targetRoot.Position.Y + 13, 193), hoverPos.Z)
    end
    local activeMode = RuntimeEnv._modeCacheVal
    if activeMode == "sea_hunt" or activeMode == "sea_beast" then
        hoverPos = Vector3.new(hoverPos.X, math.max(hoverPos.Y, 18), hoverPos.Z)
    end
    return CFrame.new(hoverPos)
end

function holdFarmTarget(target)
    if not target or not target.Parent then
        clearFarmTarget()
        return
    end

    movementSerial = movementSerial + 1
    if currentTween then
        pcall(function() currentTween:Cancel() end)
        currentTween = nil
    end

    activeFarmTarget = target
    farmState = "attacking"
    waitHoverCFrame = nil
    setNoclip(true)

    -- Giữ lực nâng chống trọng lực ngay trong lúc đánh để nhân vật KHÔNG bị rơi xuống rồi kéo giật lên lại
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if rootPart then
        local wbv = rootPart:FindFirstChild("HAOTOOL_WaitHoverBV")
        if wbv then pcall(function() wbv:Destroy() end) end
        local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
        if not bv then
            bv = Instance.new("BodyVelocity")
            bv.Name = "HAOTOOL_FlightBV"
            bv.Parent = rootPart
        end
        bv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
        bv.Velocity = Vector3.zero
    end
end

-- Di chuyển tiếp cận mượt theo tốc độ giới hạn an toàn (dt-based), không giật/snap gây rubberband.
local farmHeartbeatConn
farmHeartbeatConn = RunService.Heartbeat:Connect(function(dt)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then
        if farmHeartbeatConn then
            pcall(function() farmHeartbeatConn:Disconnect() end)
            farmHeartbeatConn = nil
        end
        removeFlightBV()
        return
    end
    pcall(function()
        if farmState == "moving" then
            local char = Player.Character
            local rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if rootPart then
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero
            end
            return
        end
        if farmState == "waiting" and waitHoverCFrame then
            if getActiveMovementMode() == nil then
                farmState = "idle"
                removeFlightBV()
                return
            end
            local char = Player.Character
            local rootPart = char and char:FindFirstChild("HumanoidRootPart")
            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
            if rootPart and humanoid and humanoid.Health > 0 then
                rootPart.CFrame = waitHoverCFrame
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero
                humanoid:Move(Vector3.zero, false)
            end
            return
        end
        if farmState ~= "attacking" or not activeFarmTarget then return end
        local curMode = RuntimeEnv._modeCacheVal
        local forceSeaHover = (curMode == "sea_hunt" or curMode == "sea_beast")
        if (not _G.HoldFarmPosition) and (not forceSeaHover) then return end
        if not activeFarmTarget.Parent then
            clearFarmTarget()
            return
        end
        local ghostTbl = RuntimeEnv.HAOTOOL_GHOST_MOBS
        if type(ghostTbl) == "table" and ghostTbl[activeFarmTarget] and os.clock() < ghostTbl[activeFarmTarget] then
            clearFarmTarget()
            return
        end

        local targetHumanoid = activeFarmTarget:FindFirstChildOfClass("Humanoid")
        local targetRoot = activeFarmTarget:FindFirstChild("HumanoidRootPart")
            or activeFarmTarget:FindFirstChild("RootPart")
            or activeFarmTarget:FindFirstChild("Hitbox")
            or activeFarmTarget.PrimaryPart
            or activeFarmTarget:FindFirstChildWhichIsA("BasePart")
        local char = Player.Character
        local rootPart = char and char:FindFirstChild("HumanoidRootPart")
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")

        if not targetHumanoid or targetHumanoid.Health <= 0 or not targetRoot
            or not rootPart or not humanoid then
            clearFarmTarget()
            return
        end

        -- Trong 0.38s lúc tung chiêu Trái (đặc biệt chiêu lướt như Portal Z): thả tự do trục X/Z để chiêu lướt xuyên qua cụm quái gây đủ sát thương!
        if RuntimeEnv.HAOTOOL_FRUIT_SKILL_CASTING == true then
            local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
            if bv and bv:IsA("BodyVelocity") then
                bv.MaxForce = Vector3.new(0, 900000000, 0)
                bv.Velocity = Vector3.zero
            end
            return
        else
            local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
            if bv and bv:IsA("BodyVelocity") and bv.MaxForce.X < 10000000 then
                bv.MaxForce = Vector3.new(900000000, 900000000, 900000000)
                bv.Velocity = Vector3.zero
            end
        end

        local clampedDt = math.clamp(dt or 0.016, 0.001, 0.08)
        local goalCFrame = getFarmCFrame(targetRoot, humanoid, activeFarmTarget, targetHumanoid)
        if RuntimeEnv.HAOTOOL_BOSS_SNAP_DODGE == true then
            -- Bật thoát tức thì khỏi xoáy hút / vùng nổ AOE của Boss (không bị lực hút giữ chân trong khung hình nào!)
            rootPart.CFrame = goalCFrame
        else
            local offset = goalCFrame.Position - rootPart.Position
            local dist = offset.Magnitude

            if dist > 20 then
                -- Bay tiếp cận mượt thẳng trục đứng (không nghiêng thân gây lệch/vượt quá quái!)
                local approachSpeed = _G.SafetyMode and 265 or 330
                local step = math.min(dist, approachSpeed * clampedDt)
                local nextPos = rootPart.Position + offset.Unit * step
                rootPart.CFrame = CFrame.new(nextPos)
            else
                -- Lơ lửng chính xác / lách vòng mượt trên đỉnh quái hoặc Boss
                local alpha = 1 - math.exp(-26 * clampedDt)
                rootPart.CFrame = rootPart.CFrame:Lerp(goalCFrame, alpha)
            end
        end

        local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
        if not bv then
            bv = Instance.new("BodyVelocity")
            bv.Name = "HAOTOOL_FlightBV"
            bv.Parent = rootPart
        end
        bv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
        bv.Velocity = Vector3.zero

        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
        humanoid.AutoRotate = false
        humanoid:Move(Vector3.zero, false)
    end)
end)

-- ====== Bay tới mục tiêu bằng vòng kín Heartbeat (không dùng TweenService → KHÔNG giật tăng dần / KHÔNG rubberband) ======
local LONG_TRAVEL_DISTANCE = 450
local MIN_SAFE_CRUISE_Y = 140
local SAFE_CRUISE_CLEARANCE = 45
local currentTweenTargetPos = nil

-- Tự động xử lý 2 chiều VÀO / RA Thuyền Ma (Cursed Ship — Biển 2):
-- Vào: bay ra ngoài Thuyền Ma (-6508, 89, -132) -> vào cửa xuống khoang trong (Z > 25000)
-- Ra: bay ra cửa khoang trong (923, 127, 32852) -> ra cửa ngoài Thuyền Ma rồi mới bay về đảo!
local CURSED_SHIP_OUTSIDE_POS = Vector3.new(-6508.558, 89.035, -132.839)
local CURSED_SHIP_INSIDE_DOOR_POS = Vector3.new(923.213, 126.976, 32852.832)
local cursedShipTransitioning = false
local SUBMARINE_TIKI_POS = Vector3.new(-16269.704, 25.229, 1373.660)
local submergedTransitioning = false
local sea3PortalTransitioning = false

local SEA3_PORTAL_NODES = {
    { id = "castle",  name = "Castle on the Sea", group = "indra",  pos = Vector3.new(-5075.509, 314.515, -3150.022) },
    { id = "mansion", name = "Mansion",           group = "indra",  pos = Vector3.new(-12471.169, 374.940, -7551.677) },
    { id = "hydra",   name = "Hydra Island",      group = "indra",  pos = Vector3.new(5749.0, 612.0, -276.0) },
    { id = "tiki",    name = "Tiki Outpost",      group = "tyrant", pos = Vector3.new(-16813.44, 58.52, 304.87), scanFolder = { "TikiOutpost", "Tiki Outpost" } },
}

local function getSea3PortalState()
    if type(RuntimeEnv.HAOTOOL_SEA3_PORTAL_STATE) ~= "table" then
        RuntimeEnv.HAOTOOL_SEA3_PORTAL_STATE = {
            status = {},
            fails = {},
            retryAt = {},
            livePos = {},
            lastSuccessAt = 0,
            lastAttemptAt = 0,
        }
    end
    return RuntimeEnv.HAOTOOL_SEA3_PORTAL_STATE
end

RuntimeEnv.HAOTOOL_RESET_SEA3_PORTALS = function()
    local st = getSea3PortalState()
    table.clear(st.fails)
    table.clear(st.retryAt)
    table.clear(st.livePos)
    st.lastAttemptAt = 0
end

local function isSea3NormalCoord(pos)
    if not pos then return false end
    if pos.Y < -1000 or pos.Y > 2500 then return false end
    if math.abs(pos.X) > 20000 or math.abs(pos.Z) > 16000 then return false end
    return true
end

local function findLiveSea3PortalPos(portal, st)
    if not portal.scanFolder then return nil end
    local cached = st.livePos[portal.id]
    if typeof(cached) == "Vector3" then return cached end
    local map = workspace:FindFirstChild("Map")
    if not map then return nil end
    local bestPos, bestDist = nil, 900
    for _, folderName in ipairs(portal.scanFolder) do
        local folder = map:FindFirstChild(folderName)
        if folder then
            for _, desc in ipairs(folder:GetDescendants()) do
                if desc:IsA("BasePart") then
                    local nm = string.lower(desc.Name)
                    if nm:find("portal", 1, true) or nm:find("entrance", 1, true) or nm:find("teleport", 1, true) then
                        local d = (desc.Position - portal.pos).Magnitude
                        if d > 18 and d < bestDist then
                            bestDist = d
                            bestPos = desc.Position
                        end
                    end
                end
            end
        end
    end
    if bestPos then
        st.livePos[portal.id] = bestPos
    end
    return bestPos
end

local function tryInvokeSingleSea3Portal(portalPos, startPos, targetPos, directDist)
    safeCommF("requestEntrance", portalPos)
    local deadline = os.clock() + 0.62
    while os.clock() < deadline and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local c = Player.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if not r or (h and h.Health <= 0) then return false, nil end
        local np = r.Position
        if (np - portalPos).Magnitude <= 500 then
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            return true, np
        end
        local jumped = (np - startPos).Magnitude
        local newRem = (targetPos - np).Magnitude
        if jumped >= 1400 and (newRem + 1000) < directDist then
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            return true, np
        end
        task.wait(0.06)
    end
    return false, nil
end

local function tryUseBestSea3Portal(rootPart, targetPos, earlyStopCheck)
    if WorldSea ~= 3 or _G.UseSea3Portals == false or sea3PortalTransitioning then return false end
    if not rootPart or not targetPos then return false end
    local curMode = RuntimeEnv._modeCacheVal
    if curMode == "sea_hunt" or curMode == "sea_beast" then return false end
    if type(RuntimeEnv.HAOTOOL_IS_IN_RAID_FN) == "function" and RuntimeEnv.HAOTOOL_IS_IN_RAID_FN() then return false end

    local startPos = rootPart.Position
    if (not isSea3NormalCoord(startPos)) or (not isSea3NormalCoord(targetPos)) then return false end

    local directDist = (targetPos - startPos).Magnitude
    if directDist < 2200 then return false end

    local st = getSea3PortalState()
    local now = os.clock()
    if (now - (st.lastSuccessAt or 0)) < 1.0 then return false end
    if (now - (st.lastAttemptAt or 0)) < 0.35 then return false end

    local candidates = {}
    for _, portal in ipairs(SEA3_PORTAL_NODES) do
        local retryAt = st.retryAt[portal.id] or 0
        if now >= retryAt then
            local remDist = (targetPos - portal.pos).Magnitude
            local distFromMe = (portal.pos - startPos).Magnitude
            if distFromMe > 650 and (remDist + 1600) < directDist then
                local isUnlocked = (st.status[portal.id] == "unlocked") and 1 or 0
                table.insert(candidates, {
                    portal = portal,
                    remDist = remDist,
                    unlocked = isUnlocked,
                    saved = directDist - remDist,
                })
            end
        end
    end
    if #candidates == 0 then return false end

    -- Ưu tiên cổng rút ngắn nhiều nhất (nếu chênh lệch < 800 studs thì ưu tiên cổng đã xác minh mở khóa!)
    table.sort(candidates, function(a, b)
        if math.abs(a.remDist - b.remDist) <= 800 and a.unlocked ~= b.unlocked then
            return a.unlocked > b.unlocked
        end
        return a.remDist < b.remDist
    end)

    sea3PortalTransitioning = true
    local warped = false
    for _, cand in ipairs(candidates) do
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
        if type(earlyStopCheck) == "function" then
            local okStop, shouldStop = pcall(earlyStopCheck)
            if okStop and shouldStop == true then break end
        end
        local portal = cand.portal
        st.lastAttemptAt = os.clock()
        local okWarp = tryInvokeSingleSea3Portal(portal.pos, startPos, targetPos, directDist)
        if (not okWarp) and portal.scanFolder then
            local altPos = findLiveSea3PortalPos(portal, st)
            if altPos then
                okWarp = tryInvokeSingleSea3Portal(altPos, startPos, targetPos, directDist)
            end
        end
        if okWarp then
            st.status[portal.id] = "unlocked"
            st.fails[portal.id] = 0
            st.retryAt[portal.id] = 0
            st.lastSuccessAt = os.clock()
            warped = true
            task.wait(0.14)
            break
        else
            local f = (st.fails[portal.id] or 0) + 1
            st.fails[portal.id] = f
            if st.status[portal.id] == "unlocked" then
                st.retryAt[portal.id] = os.clock() + 8.0
            else
                st.retryAt[portal.id] = os.clock() + ((f >= 2) and 300.0 or 90.0)
            end
            task.wait(0.12)
        end
    end
    sea3PortalTransitioning = false
    return warped
end

local function getSubmarineSpeakRemote()
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    return (net and net:FindFirstChild("RF/SubmarineWorkerSpeak"))
        or (remotes and remotes:FindFirstChild("RF/SubmarineWorkerSpeak"))
        or (net and net:FindFirstChild("SubmarineWorkerSpeak"))
end

local function isInsideCursedShipPos(pos)
    return WorldSea == 2 and pos ~= nil and pos.Z > 25000
end

local function touchCursedShipDoor(nearPos)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local map = workspace:FindFirstChild("Map")
    if not hrp or not map then return end
    for _, folderName in ipairs({"GhostShip", "GhostShipInterior", "Cursed Ship", "CursedShip"}) do
        local folder = map:FindFirstChild(folderName)
        if folder then
            for _, obj in ipairs(folder:GetDescendants()) do
                if obj:IsA("BasePart") and (obj.Position - nearPos).Magnitude <= 90 then
                    local tt = obj:FindFirstChildOfClass("TouchTransmitter")
                    if tt then
                        if type(firetouchinterest) == "function" then
                            pcall(function()
                                firetouchinterest(hrp, obj, 0)
                                task.wait(0.1)
                                firetouchinterest(hrp, obj, 1)
                            end)
                        end
                        pcall(function()
                            hrp.CFrame = obj.CFrame * CFrame.new(0, 1.5, 0)
                            hrp.AssemblyLinearVelocity = Vector3.zero
                        end)
                        return
                    end
                end
            end
        end
    end
end

function toTarget(targetCFrame, earlyStopCheck)
    if typeof(targetCFrame) == "Vector3" then targetCFrame = CFrame.new(targetCFrame) end
    if typeof(targetCFrame) ~= "CFrame" then return false end

    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not rootPart then return false end
    if humanoid and humanoid.Sit then
        pcall(function() humanoid.Sit = false end)
    end

    local targetPos = targetCFrame.Position

    -- Xử lý tự động VÀO / RA Thuyền Ma (Biển 2) trước khi bay tiếp
    if WorldSea == 2 and not cursedShipTransitioning then
        local meInside = isInsideCursedShipPos(rootPart.Position)
        local targetInside = isInsideCursedShipPos(targetPos)
        if (not meInside) and targetInside then
            -- Đang ở ngoài biển, cần vào trong khoang Thuyền Ma -> Update 30 yêu cầu đứng sát vỏ Thuyền Ma (-6508, 89, -132) mới cho vào khoang!
            cursedShipTransitioning = true
            if (rootPart.Position - CURSED_SHIP_OUTSIDE_POS).Magnitude <= 120 then
                safeCommF("requestEntrance", CURSED_SHIP_INSIDE_DOOR_POS)
                local tFast = os.clock()
                while os.clock() - tFast < 0.25 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    local c = Player.Character
                    local h = c and c:FindFirstChildOfClass("Humanoid")
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    if (h and h.Health <= 0) or (r and isInsideCursedShipPos(r.Position)) then break end
                    task.wait(0.08)
                end
            end
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if rootPart and not isInsideCursedShipPos(rootPart.Position) then
                local arrivedShip = true
                if (rootPart.Position - CURSED_SHIP_OUTSIDE_POS).Magnitude > 65 then
                    arrivedShip = toTarget(CFrame.new(CURSED_SHIP_OUTSIDE_POS), earlyStopCheck)
                end
                if arrivedShip then
                    task.wait(0.2)
                    safeCommF("requestEntrance", CURSED_SHIP_INSIDE_DOOR_POS)
                    touchCursedShipDoor(CURSED_SHIP_OUTSIDE_POS)
                    local t0 = os.clock()
                    while os.clock() - t0 < 1.6 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                        local c = Player.Character
                        local h = c and c:FindFirstChildOfClass("Humanoid")
                        local r = c and c:FindFirstChild("HumanoidRootPart")
                        if (h and h.Health <= 0) or (r and isInsideCursedShipPos(r.Position)) then break end
                        task.wait(0.1)
                    end
                end
            end
            cursedShipTransitioning = false
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if not rootPart or not isInsideCursedShipPos(rootPart.Position) then return false end
        elseif meInside and (not targetInside) then
            -- Đang ở trong khoang Thuyền Ma, cần đi ra ngoài biển -> tới cửa khoang trong (923, 127, 32852) rồi thoát ra ngoài!
            cursedShipTransitioning = true
            if (rootPart.Position - CURSED_SHIP_INSIDE_DOOR_POS).Magnitude <= 90 then
                safeCommF("requestEntrance", CURSED_SHIP_OUTSIDE_POS)
                local tFastOut = os.clock()
                while os.clock() - tFastOut < 0.25 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    local c = Player.Character
                    local h = c and c:FindFirstChildOfClass("Humanoid")
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    if (h and h.Health <= 0) or (r and not isInsideCursedShipPos(r.Position)) then break end
                    task.wait(0.08)
                end
            end
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if rootPart and isInsideCursedShipPos(rootPart.Position) then
                local arrivedDoor = true
                if (rootPart.Position - CURSED_SHIP_INSIDE_DOOR_POS).Magnitude > 45 then
                    arrivedDoor = toTarget(CFrame.new(CURSED_SHIP_INSIDE_DOOR_POS), earlyStopCheck)
                end
                if arrivedDoor then
                    task.wait(0.2)
                    safeCommF("requestEntrance", CURSED_SHIP_OUTSIDE_POS)
                    touchCursedShipDoor(CURSED_SHIP_INSIDE_DOOR_POS)
                    local t0 = os.clock()
                    while os.clock() - t0 < 1.6 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                        local c = Player.Character
                        local h = c and c:FindFirstChildOfClass("Humanoid")
                        local r = c and c:FindFirstChild("HumanoidRootPart")
                        if (h and h.Health <= 0) or (r and not isInsideCursedShipPos(r.Position)) then break end
                        task.wait(0.1)
                    end
                end
            end
            cursedShipTransitioning = false
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if not rootPart or isInsideCursedShipPos(rootPart.Position) then return false end
        end
    end

    -- Xử lý tự động 2 chiều XUỐNG / LÊN Đảo Ngầm (Submerged Island — Biển 3, Y ≈ -2000):
    -- Tuyệt đối KHÔNG bay xuyên mặt biển xuống Y=-2000 (chết trong đáy biển) và KHÔNG bay xuyên trần hang lên mặt biển!
    if WorldSea == 3 and not submergedTransitioning then
        local meSubmerged = rootPart.Position.Y < -1000
        local targetSubmerged = targetPos.Y < -1000
        if (not meSubmerged) and targetSubmerged then
            submergedTransitioning = true
            local arrivedSub = true
            if (rootPart.Position - SUBMARINE_TIKI_POS).Magnitude > 50 then
                arrivedSub = toTarget(CFrame.new(SUBMARINE_TIKI_POS), earlyStopCheck)
            end
            if arrivedSub then
                task.wait(0.35)
                local subRem = getSubmarineSpeakRemote()
                if subRem then
                    pcall(function() subRem:InvokeServer("TravelToSubmergedIsland") end)
                end
                local t0 = os.clock()
                while os.clock() - t0 < 7.0 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    local c = Player.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    if r and r.Position.Y < -1000 then break end
                    task.wait(0.2)
                end
            end
            submergedTransitioning = false
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if not rootPart or rootPart.Position.Y >= -1000 then return false end
        elseif meSubmerged and (not targetSubmerged) then
            submergedTransitioning = true
            local subRem = getSubmarineSpeakRemote()
            if subRem then
                pcall(function() subRem:InvokeServer("TravelToTikiOutpost") end)
            end
            local t0 = os.clock()
            while os.clock() - t0 < 2.2 and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                local c = Player.Character
                local r = c and c:FindFirstChild("HumanoidRootPart")
                if r and r.Position.Y > -500 then break end
                task.wait(0.15)
            end
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if rootPart and rootPart.Position.Y <= -500 then
                safeCommF("requestEntrance", Vector3.new(-5075.509, 314.515, -3150.022))
                task.wait(0.8)
            end
            submergedTransitioning = false
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            if not rootPart then return false end
        end
    end

    -- Tối ưu di chuyển Sea 3: tự chọn cổng đã mở gần đích nhất (Castle / Mansion / Hydra / Tiki Outpost) trước khi bay!
    if WorldSea == 3 and not sea3PortalTransitioning then
        if tryUseBestSea3Portal(rootPart, targetPos, earlyStopCheck) then
            char = Player.Character
            rootPart = char and char:FindFirstChild("HumanoidRootPart")
            humanoid = char and char:FindFirstChildOfClass("Humanoid")
            if not char or not rootPart then return false end
            if type(earlyStopCheck) == "function" then
                local okStop, shouldStop = pcall(earlyStopCheck)
                if okStop and shouldStop == true then
                    return true
                end
            end
        end
    end

    local distance = (rootPart.Position - targetPos).Magnitude

    if distance <= 4 then
        rootPart.CFrame = CFrame.new(targetPos)
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
        farmState = "idle"
        setNoclip(false)
        removeFlightBV()
        return true
    end

    -- Nếu đang bay tới cùng điểm đích (< 8 studs), chờ chuyến bay hiện tại hoàn tất
    if farmState == "moving" and currentTweenTargetPos and (currentTweenTargetPos - targetPos).Magnitude < 8 then
        return true
    end

    movementSerial = movementSerial + 1
    local requestId = movementSerial
    clearFarmTarget()
    waitHoverCFrame = nil
    do
        local wbv = rootPart:FindFirstChild("HAOTOOL_WaitHoverBV")
        if wbv then pcall(function() wbv:Destroy() end) end
    end
    farmState = "moving"
    currentTween = nil
    currentTweenTargetPos = targetPos

    -- Tốc độ an toàn 220 studs/s (SafetyMode) / 285 studs/s (tắt SafetyMode) tránh server kéo lùi
    local speed = _G.SafetyMode and 220 or 285

    local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "HAOTOOL_FlightBV"
        bv.Parent = rootPart
    end
    bv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
    bv.Velocity = Vector3.zero

    local startPos = rootPart.Position
    local isCursedShipIndoor = (WorldSea == 2 and startPos.Z > 25000 and targetPos.Z > 25000)

    local earlyStopped = false
    local lastEarlyCheckAt = 0
    local function flyStepTo(goalPos, arriveRadius, timeoutSec)
        local deadline = os.clock() + (timeoutSec or 45)
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken
            and requestId == movementSerial
            and rootPart.Parent do
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return false end
            if os.clock() > deadline then return false end

            local dt = RunService.Heartbeat:Wait()
            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or requestId ~= movementSerial or not rootPart.Parent then
                return false
            end

            -- Nếu đang bay tới bãi chờ mà quái nhiệm vụ ĐÃ xuất hiện -> dừng ngay giữa đường để đánh, KHÔNG bay vượt quá bãi!
            if type(earlyStopCheck) == "function" then
                local now = os.clock()
                if (now - lastEarlyCheckAt) >= 0.12 then
                    lastEarlyCheckAt = now
                    local okStop, shouldStop = pcall(earlyStopCheck)
                    if okStop and shouldStop == true then
                        earlyStopped = true
                        rootPart.AssemblyLinearVelocity = Vector3.zero
                        rootPart.AssemblyAngularVelocity = Vector3.zero
                        return true
                    end
                end
            end

            local curPos = rootPart.Position
            local offset = goalPos - curPos
            local dist = offset.Magnitude
            if dist <= arriveRadius then
                local finalPos = isCursedShipIndoor and Vector3.new(goalPos.X, math.clamp(goalPos.Y, 38, 193), goalPos.Z) or goalPos
                rootPart.CFrame = CFrame.new(finalPos)
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero
                return true
            end

            -- Luôn tiến từ vị trí THỰC TẾ hiện tại với bước tối đa speed*dt và giảm tốc khi gần đích -> DỪNG ĐÚNG TỌA ĐỘ, KHÔNG ĐI QUÁ!
            local clampedDt = math.clamp(dt or 0.016, 0.001, 0.05)
            local step = math.min(dist, speed * clampedDt)
            local nextPos = curPos + offset.Unit * step
            if isCursedShipIndoor then
                nextPos = Vector3.new(nextPos.X, math.clamp(nextPos.Y, 38, 193), nextPos.Z)
            end
            rootPart.CFrame = CFrame.new(nextPos)
            rootPart.AssemblyLinearVelocity = Vector3.zero
            rootPart.AssemblyAngularVelocity = Vector3.zero
        end
        return false
    end

    setNoclip(true)

    local horizDist = Vector3.new(targetPos.X - startPos.X, 0, targetPos.Z - startPos.Z).Magnitude
    local arrived = true

    if horizDist >= LONG_TRAVEL_DISTANCE and not isCursedShipIndoor then
        local isUndergroundTravel = (startPos.Y < -500 and targetPos.Y < -500)
        local cruiseY
        if isUndergroundTravel then
            -- Bay nội bộ bên trong Đảo Ngầm (Submerged Island, Y ≈ -2150..-1950):
            -- TUYỆT ĐỐI KHÔNG nâng lên MIN_SAFE_CRUISE_Y (+140 trên mặt biển) gây văng lên mặt nước / chết lặp vô hạn!
            cruiseY = math.min(-1750, math.max(startPos.Y + 35, targetPos.Y + 35))
        else
            cruiseY = math.max(
                MIN_SAFE_CRUISE_Y,
                startPos.Y + SAFE_CRUISE_CLEARANCE,
                targetPos.Y + SAFE_CRUISE_CLEARANCE
            )
        end
        local estTime = math.max(25, (horizDist / speed) * 2.5 + 10)
        -- 1. Nâng độ cao an toàn khỏi mặt nước/chướng ngại (hoặc nâng nhẹ 35 studs trong hang Đảo Ngầm)
        arrived = flyStepTo(Vector3.new(startPos.X, cruiseY, startPos.Z), 8, 12)
        -- 2. Lướt ngang mượt tới đúng trên đầu điểm đích
        if arrived and not earlyStopped then
            arrived = flyStepTo(Vector3.new(targetPos.X, cruiseY, targetPos.Z), 10, estTime)
        end
    end

    -- 3. Hạ cánh chính xác xuống ĐÚNG điểm đích (sai số <= 4 studs, không đi quá, không đi lệch!)
    if arrived and not earlyStopped then
        local finalTimeout = isCursedShipIndoor and math.max(20, (horizDist / speed) * 2.2 + 8) or 18
        arrived = flyStepTo(targetPos, 4, finalTimeout)
    end

    if requestId ~= movementSerial then
        if bv and bv.Parent then bv:Destroy() end
        return false
    end

    if farmState == "moving" then farmState = "idle" end
    setNoclip(false)
    if arrived and not earlyStopped and horizDist >= LONG_TRAVEL_DISTANCE then
        task.wait(0.15)
    end
    if requestId == movementSerial then
        if bv and bv.Parent then bv:Destroy() end
        currentTweenTargetPos = nil
    end

    if earlyStopped then return true end
    return arrived and rootPart.Parent ~= nil and (rootPart.Position - targetPos).Magnitude <= 25
end

-- Dịch chuyển thủ công có quyền ưu tiên, không bị vòng farm hoặc supervisor hủy tween giữa đường.
function manualTeleportTo(targetCFrame)
    if typeof(targetCFrame) == "Vector3" then targetCFrame = CFrame.new(targetCFrame) end
    if typeof(targetCFrame) ~= "CFrame" then return false end

    manualTravelSerial = manualTravelSerial + 1
    local travelId = manualTravelSerial
    manualMovementActive = true
    manualMovementPauseUntil = os.clock() + 2
    stopFarmMovement()

    local arrived = toTarget(targetCFrame)
    if travelId == manualTravelSerial then
        manualMovementActive = false
        manualMovementPauseUntil = os.clock() + 2
    end
    return arrived
end
end)()
