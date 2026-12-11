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
                if char ~= noclipCachedChar or (now - noclipLastScan) >= 1.0 then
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

-- Chỉ một chế độ được quyền di chuyển nhân vật tại một thời điểm.
local function getActiveMovementMode()
    if manualMovementActive or os.clock() < manualMovementPauseUntil then return "manual" end
    -- Trái đang tồn tại được nhặt trước, sau đó tự trả quyền di chuyển cho sự kiện / nâng tộc / farm.
    if _G.AutoCollectFruit and activeFruitTarget and activeFruitTarget.Parent then return "fruit" end
    if _G.AutoFactory and WorldSea == 2 and isFactoryCoreActive() then return "factory" end
    if EventModule.GetPriorityMode then
        local eventMode = EventModule.GetPriorityMode()
        if eventMode then return eventMode end
    end
    if RaceModule.GetPriorityMode then
        local raceMode = RaceModule.GetPriorityMode()
        if raceMode then return raceMode end
    end
    if _G.AutoSaberQuest then return "saber" end
    if _G.AutoFarmLevel then return "level" end
    if _G.AutoFarmBoss then return "boss" end
    if _G.AutoFarmMastery then return "mastery" end
    if _G.AutoFarmSeaBeast then return "sea_beast" end
    if _G.AutoFarmBone then return "bone" end
    if _G.AutoFarmFragment then return "fragment" end
    if _G.AutoRaid and _G.AutoRaidFarm then return "raid" end
    if _G.AutoFarmChest then return "chest" end
    return nil
end

local function modeCanMove(mode)
    return getActiveMovementMode() == mode
end

local clearFarmTarget, stopFarmMovement, holdFarmTarget, toTarget, manualTeleportTo
local safeEvadingLowHP = false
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

local function removeFlightBV()
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if rootPart then
        local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
        if bv then pcall(function() bv:Destroy() end) end
    end
end

function clearFarmTarget()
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

local function getFarmCFrame(targetRoot, humanoid)
    local height = tonumber(_G.FarmHeight) or 5
    local distance = tonumber(_G.FarmDistance) or 0
    if _G.SafetyMode and humanoid and humanoid.MaxHealth > 0 then
        local hpRatio = humanoid.Health / humanoid.MaxHealth
        if hpRatio < 0.25 then
            safeEvadingLowHP = true
        elseif hpRatio >= 0.45 then
            safeEvadingLowHP = false
        end
        if safeEvadingLowHP then
            return CFrame.new(targetRoot.Position + Vector3.new(0, math.max(height + 55, 70), 0))
        end
    else
        safeEvadingLowHP = false
    end
    -- Giữ nhân vật đứng thẳng (không nghiêng trục pitch tránh Humanoid giật/lật hitbox)
    local hoverPos = targetRoot.Position + Vector3.new(0, height, distance)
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
    setNoclip(true)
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
        if farmState ~= "attacking" or not activeFarmTarget then return end
        if not _G.HoldFarmPosition then return end
        if not activeFarmTarget.Parent then
            clearFarmTarget()
            return
        end

        local targetHumanoid = activeFarmTarget:FindFirstChildOfClass("Humanoid")
        local targetRoot = activeFarmTarget:FindFirstChild("HumanoidRootPart")
        local char = Player.Character
        local rootPart = char and char:FindFirstChild("HumanoidRootPart")
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")

        if not targetHumanoid or targetHumanoid.Health <= 0 or not targetRoot
            or not rootPart or not humanoid then
            clearFarmTarget()
            return
        end

        local clampedDt = math.clamp(dt or 0.016, 0.001, 0.08)
        local goalCFrame = getFarmCFrame(targetRoot, humanoid)
        local offset = goalCFrame.Position - rootPart.Position
        local dist = offset.Magnitude

        if dist > 20 then
            -- Bay tiếp cận mượt với tốc độ giới hạn an toàn, tránh nhảy cóc 1 frame
            local approachSpeed = _G.SafetyMode and 265 or 330
            local step = math.min(dist, approachSpeed * clampedDt)
            local nextPos = rootPart.Position + offset.Unit * step
            rootPart.CFrame = CFrame.new(nextPos, targetRoot.Position)
        else
            -- Lơ lửng mượt độc lập theo FPS (30 FPS hay 144 FPS đều êm)
            local alpha = 1 - math.exp(-16 * clampedDt)
            rootPart.CFrame = rootPart.CFrame:Lerp(goalCFrame, alpha)
        end

        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
        humanoid.AutoRotate = false
        humanoid:Move(Vector3.zero, false)
    end)
end)

-- ====== Bay tới mục tiêu (Tween) mượt mà ổn định qua đảo/biển, tự hủy khi chuyển sang đánh ======
local LONG_TRAVEL_DISTANCE = 500
local MIN_SAFE_CRUISE_Y = 160
local SAFE_CRUISE_CLEARANCE = 60
local currentTweenTargetPos = nil

function toTarget(targetCFrame)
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
    local currentPos = rootPart.Position
    local distance = (currentPos - targetPos).Magnitude

    if distance < 15 then
        if currentTween then
            pcall(function() currentTween:Cancel() end)
            currentTween = nil
        end
        rootPart.CFrame = targetCFrame
        rootPart.AssemblyLinearVelocity = Vector3.zero
        farmState = "idle"
        setNoclip(false)
        removeFlightBV()
        return true
    end

    -- Nếu đang tween tới điểm gần tương tự (dưới 10 studs), giữ nguyên tween để di chuyển mượt không bị khựng
    if currentTween and currentTweenTargetPos and (currentTweenTargetPos - targetPos).Magnitude < 10 then
        return true
    end

    movementSerial = movementSerial + 1
    local requestId = movementSerial
    clearFarmTarget()
    farmState = "moving"

    if currentTween then
        pcall(function() currentTween:Cancel() end)
        currentTween = nil
    end

    currentTweenTargetPos = targetPos
    -- Tốc độ bay an toàn 240 studs/s khi bật SafetyMode (tránh bị server giật lùi về đảo cũ khi ping cao)
    local speed = _G.SafetyMode and 240 or 310

    -- Giữ BodyVelocity cả 3 trục để sóng biển / va chạm không đẩy lệch nhân vật khi bay xa
    local bv = rootPart:FindFirstChild("HAOTOOL_FlightBV")
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "HAOTOOL_FlightBV"
        bv.Parent = rootPart
    end
    bv.MaxForce = Vector3.new(9e8, 9e8, 9e8)
    bv.Velocity = Vector3.zero

    local function tweenSegment(segmentCFrame)
        if requestId ~= movementSerial or not rootPart.Parent then return false end

        local segmentDistance = (rootPart.Position - segmentCFrame.Position).Magnitude
        if segmentDistance < 15 then
            rootPart.CFrame = segmentCFrame
            rootPart.AssemblyLinearVelocity = Vector3.zero
            return true
        end

        local tween = TweenService:Create(
            rootPart,
            TweenInfo.new(segmentDistance / speed, Enum.EasingStyle.Linear),
            {CFrame = segmentCFrame}
        )
        currentTween = tween
        local tweenDone = false
        task.spawn(function()
            while not tweenDone do
                task.wait(0.15)
                local h = char and char:FindFirstChildOfClass("Humanoid")
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken
                    or requestId ~= movementSerial
                    or not rootPart.Parent
                    or (h and h.Health <= 0) then
                    pcall(function() tween:Cancel() end)
                    break
                end
            end
        end)
        tween:Play()
        local playbackState = tween.Completed:Wait()
        tweenDone = true

        if currentTween == tween then currentTween = nil end
        if requestId ~= movementSerial or playbackState == Enum.PlaybackState.Cancelled then return false end
        return (rootPart.Position - segmentCFrame.Position).Magnitude <= 25
    end

    setNoclip(true)

    local startPosition = rootPart.Position
    local horizontalOffset = Vector3.new(
        targetPos.X - startPosition.X,
        0,
        targetPos.Z - startPosition.Z
    )

    if horizontalOffset.Magnitude >= LONG_TRAVEL_DISTANCE then
        local cruiseY = math.max(
            MIN_SAFE_CRUISE_Y,
            startPosition.Y + SAFE_CRUISE_CLEARANCE,
            targetPos.Y + SAFE_CRUISE_CLEARANCE
        )
        local liftCFrame = CFrame.new(startPosition.X, cruiseY, startPosition.Z)
        local cruiseCFrame = CFrame.new(targetPos.X, cruiseY, targetPos.Z)

        if not tweenSegment(liftCFrame) or not tweenSegment(cruiseCFrame) then
            if requestId == movementSerial then
                farmState = "idle"
                setNoclip(false)
                if bv then bv:Destroy() end
            end
            return false
        end
    end

    local arrived = tweenSegment(targetCFrame)
    if requestId ~= movementSerial then
        if bv then bv:Destroy() end
        return false
    end

    if farmState == "moving" then farmState = "idle" end
    setNoclip(false)
    if bv then bv:Destroy() end
    currentTweenTargetPos = nil

    -- Nếu vừa bay đường dài sang đảo mới, chờ 0.35s để Roblox stream đủ quái/NPC trên đảo mới
    if arrived and horizontalOffset.Magnitude >= LONG_TRAVEL_DISTANCE then
        task.wait(0.35)
    end

    return arrived and (rootPart.Position - targetPos).Magnitude <= 35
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
